extends Node3D
## Modo Bloques: rompecabezas de 8 × 8 en una playa.
## Se arrastran piezas desde la bandeja; las filas y columnas llenas se limpian.

const Mk = preload("res://scripts/mk.gd")
const Synth = preload("res://scripts/synth.gd")
const Logic = preload("res://scripts/blocks_logic.gd")
const Tuanis = preload("res://scripts/tuanis.gd")
const Hud = preload("res://scripts/hud.gd")

const SIZE := 8
const CELL := 1.0
const BLOCK_SIZE := Vector3(0.9, 0.5, 0.9)
const TRAY_Z := 6.5
const TRAY_X := [-3.0, 0.0, 3.0]
const TRAY_SCALE := 0.6
const DRAG_Y := 1.0
const DRAG_OFFSET := Vector3(0, 0, -2.2)   # la pieza va por encima del dedo
const TAP_SLOP := 18.0                      # píxeles: menos que esto es un toque (girar)
const COLORS := [
	Color(0.96, 0.33, 0.33), Color(1.0, 0.6, 0.2), Color(1.0, 0.85, 0.25),
	Color(0.4, 0.82, 0.35), Color(0.25, 0.8, 0.9), Color(0.33, 0.5, 0.98),
	Color(0.7, 0.42, 0.95),
]

var logic := Logic.new()
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var hud
var tuanis
var block_nodes: Array = []          # 64 nodos (o null)
var pieces: Array = [null, null, null]       # formas en la bandeja
var piece_colors: Array = [0, 0, 0]
var piece_nodes: Array = [null, null, null]
var drag_idx := -1
var press_pos := Vector2.ZERO
var moved := false
var ghost_nodes: Array[MeshInstance3D] = []
var ghost_cell = null                # Vector2i o null
var highlighted: Array[Vector2i] = []
var game_over := false

var sfx_pick: AudioStreamPlayer
var sfx_rotate: AudioStreamPlayer
var sfx_place: AudioStreamPlayer
var sfx_clear: AudioStreamPlayer
var sfx_over: AudioStreamPlayer


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	block_nodes.resize(SIZE * SIZE)
	_build_scene()
	_build_audio()
	hud = Hud.new()
	add_child(hud)
	hud.restart_requested.connect(func(): get_tree().reload_current_scene())
	hud.menu_requested.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	_update_hud()
	_refill_tray()
	hud.set_message("Toca una pieza para girarla y arrástrala al tablero")
	get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(hud): hud.set_message(""))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null:
		hud.toggle_pause()


# ------------------------------------------------------------------ Escena

func _build_scene() -> void:
	var env := Mk.world(self, Color(0.22, 0.5, 0.92), Color(0.78, 0.9, 1.0), Color(0.85, 0.78, 0.6), Vector3(-60, -25, 0))

	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 46.0
	add_child(camera)
	camera.position = Vector3(0, 17.0, 6.0)
	camera.look_at(Vector3(0, 0, 0.0))

	# Arena y mar
	add_child(Mk.box(Vector3(60, 0.4, 44), Color(0.76, 0.6, 0.38), Vector3(0, -0.6, 4)))
	add_child(Mk.box(Vector3(80, 0.2, 40), Color(0.12, 0.6, 0.86), Vector3(0, -0.55, -38)))
	add_child(Mk.box(Vector3(80, 0.21, 1.2), Color(0.95, 0.98, 1.0), Vector3(0, -0.5, -18.4)))

	# Palmeras alrededor
	for p in [Vector3(-6.8, -0.4, -6.0), Vector3(6.9, -0.4, -4.5), Vector3(-7.2, -0.4, 2.0),
			Vector3(7.4, -0.4, 3.5), Vector3(-6.5, -0.4, 9.5), Vector3(6.6, -0.4, 10.5)]:
		add_child(Mk.palm(p, randf_range(3.0, 4.2), randf_range(-0.2, 0.2)))

	# Tablero de madera
	add_child(Mk.box(Vector3(8.9, 0.5, 8.9), Color(0.55, 0.36, 0.2), Vector3(0, -0.25, 0)))
	add_child(Mk.box(Vector3(9.3, 0.3, 9.3), Color(0.42, 0.26, 0.14), Vector3(0, -0.42, 0)))
	for r in SIZE:
		for c in SIZE:
			var shade := 0.33 if (r + c) % 2 == 0 else 0.3
			add_child(Mk.box(Vector3(0.94, 0.04, 0.94), Color(shade * 0.75, shade * 0.5, shade * 0.95), _cell_pos(c, r, 0.02)))

	# Bandeja
	add_child(Mk.box(Vector3(9.6, 0.25, 2.8), Color(0.62, 0.42, 0.26), Vector3(0, -0.35, TRAY_Z)))

	# Tuanis mira el tablero desde arriba
	tuanis = Tuanis.new(0.85)
	add_child(tuanis)
	tuanis.position = Vector3(-3.3, 0.45, -5.6)
	tuanis.rotation_degrees = Vector3(-45, 0, 0)

	# Fantasmas (vista previa de dónde cae la pieza)
	for i in 9:
		var g := Mk.box(Vector3(0.9, 0.12, 0.9), Color(1, 1, 1, 0.5), Vector3.ZERO)
		g.visible = false
		add_child(g)
		ghost_nodes.append(g)


func _build_audio() -> void:
	sfx_pick = _player(Synth.tone(500, 700, 0.06, "tri", 0.35))
	sfx_rotate = _player(Synth.tone(700, 900, 0.05, "sine", 0.3))
	sfx_place = _player(Synth.tone(240, 150, 0.1, "square", 0.3))
	sfx_clear = _player(Synth.chime([659.25, 783.99, 987.77, 1318.5], 0.06, 0.5))
	sfx_over = _player(Synth.chime([523.25, 440.0, 349.23, 261.63], 0.14, 0.5))


func _player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p


func _cell_pos(c: int, r: int, y := 0.28) -> Vector3:
	return Vector3((c - 3.5) * CELL, y, (r - 3.5) * CELL)


func _make_block(color: Color) -> Node3D:
	var n := Node3D.new()
	n.add_child(Mk.box(BLOCK_SIZE, color))
	var cap := Mk.box(Vector3(0.66, 0.06, 0.66), color.lightened(0.3), Vector3(0, 0.27, 0))
	n.add_child(cap)
	return n


func _make_piece_node(shape: Array, color: Color) -> Node3D:
	var n := Node3D.new()
	var sz := Logic.shape_size(shape)
	for p: Vector2i in shape:
		var b := _make_block(color)
		b.position = Vector3(p.x - (sz.x - 1) * 0.5, 0, p.y - (sz.y - 1) * 0.5)
		n.add_child(b)
	return n


# ------------------------------------------------------------------ Bandeja

func _refill_tray() -> void:
	var set_ := logic.random_set(rng)
	for i in 3:
		pieces[i] = set_[i]
		piece_colors[i] = rng.randi_range(0, COLORS.size() - 1)
		var node := _make_piece_node(pieces[i], COLORS[piece_colors[i]])
		add_child(node)
		node.scale = Vector3.ONE * TRAY_SCALE
		node.position = Vector3(TRAY_X[i] + 12.0, 0.2, TRAY_Z)
		var tw := node.create_tween()
		tw.tween_property(node, "position:x", TRAY_X[i], 0.35).set_delay(i * 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		piece_nodes[i] = node


## Un toque gira la pieza 90° en el sentido del reloj.
func _rotate_piece(i: int) -> void:
	if pieces[i] == null:
		return
	pieces[i] = Logic.rotate_shape(pieces[i])
	(piece_nodes[i] as Node3D).queue_free()
	var node := _make_piece_node(pieces[i], COLORS[piece_colors[i]])
	add_child(node)
	node.scale = Vector3.ONE * TRAY_SCALE
	node.position = _tray_pos(i)
	node.rotation.y = PI * 0.5
	var tw := node.create_tween()
	tw.tween_property(node, "rotation:y", 0.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	piece_nodes[i] = node
	sfx_rotate.play()


func _tray_pos(i: int) -> Vector3:
	return Vector3(TRAY_X[i], 0.2, TRAY_Z)


# ------------------------------------------------------------------ Entrada

func _unhandled_input(event: InputEvent) -> void:
	if game_over or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_try_pick(event.position)
		else:
			_drop()
	elif event is InputEventScreenDrag and drag_idx != -1:
		_move_drag(event.position)


func _screen_to_plane(pos: Vector2, y: float) -> Vector3:
	var origin := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	if absf(dir.y) < 0.0001:
		return origin
	var t := (y - origin.y) / dir.y
	return origin + dir * t


func _try_pick(pos: Vector2) -> void:
	var p := _screen_to_plane(pos, 0.2)
	var best := -1
	var best_d := 1.9
	for i in 3:
		if pieces[i] == null:
			continue
		var d := Vector2(p.x - TRAY_X[i], p.z - TRAY_Z).length()
		if d < best_d:
			best_d = d
			best = i
	if best == -1:
		return
	drag_idx = best
	press_pos = pos
	moved = false


## Si el dedo se mueve más de unos píxeles, el toque se vuelve arrastre.
func _move_drag(pos: Vector2) -> void:
	var node: Node3D = piece_nodes[drag_idx]
	if not moved:
		if (pos - press_pos).length() < TAP_SLOP:
			return
		moved = true
		sfx_pick.play()
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.08)
	var p := _screen_to_plane(pos, DRAG_Y) + DRAG_OFFSET
	p.y = DRAG_Y
	node.position = p
	var shape: Array = pieces[drag_idx]
	var sz := Logic.shape_size(shape)
	var col := int(round(p.x - (sz.x - 1) * 0.5 + 3.5))
	var row := int(round(p.z - (sz.y - 1) * 0.5 + 3.5))
	if logic.can_place(shape, col, row):
		ghost_cell = Vector2i(col, row)
	else:
		ghost_cell = null
	_update_ghost()


func _update_ghost() -> void:
	for g in ghost_nodes:
		g.visible = false
	_set_highlight([])
	if ghost_cell == null or drag_idx == -1:
		return
	var shape: Array = pieces[drag_idx]
	var cell: Vector2i = ghost_cell
	for k in shape.size():
		var p: Vector2i = shape[k]
		var g := ghost_nodes[k]
		g.visible = true
		g.position = _cell_pos(cell.x + p.x, cell.y + p.y, 0.1)
	_set_highlight(logic.preview_clear(shape, cell.x, cell.y))


## Resalta los bloques que se limpiarían (como aviso al jugador).
func _set_highlight(cells: Array[Vector2i]) -> void:
	for k in highlighted:
		var n = block_nodes[k.y * SIZE + k.x]
		if n != null:
			n.position.y = 0.28
	highlighted = []
	for k in cells:
		var n = block_nodes[k.y * SIZE + k.x]
		if n != null:
			n.position.y = 0.45
			highlighted.append(k)


func _drop() -> void:
	if drag_idx == -1:
		return
	var i := drag_idx
	drag_idx = -1
	if not moved:
		_rotate_piece(i)
		return
	var node: Node3D = piece_nodes[i]
	if ghost_cell == null:
		var tw := node.create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "position", _tray_pos(i), 0.18)
		tw.tween_property(node, "scale", Vector3.ONE * TRAY_SCALE, 0.18)
		_update_ghost()
		return
	var cell: Vector2i = ghost_cell
	ghost_cell = null
	_update_ghost()
	_place(i, cell)


# ------------------------------------------------------------------ Jugada

func _place(i: int, cell: Vector2i) -> void:
	var shape: Array = pieces[i]
	var color: Color = COLORS[piece_colors[i]]
	(piece_nodes[i] as Node3D).queue_free()
	piece_nodes[i] = null
	pieces[i] = null
	for p: Vector2i in shape:
		var b := _make_block(color)
		b.position = _cell_pos(cell.x + p.x, cell.y + p.y, 0.6)
		add_child(b)
		var tw := b.create_tween()
		tw.tween_property(b, "position:y", 0.28, 0.12).set_ease(Tween.EASE_IN)
		block_nodes[(cell.y + p.y) * SIZE + (cell.x + p.x)] = b
	sfx_place.play()

	var res: Dictionary = logic.place(shape, cell.x, cell.y, piece_colors[i])
	var center := _cell_pos(cell.x, cell.y, 1.0)
	if res.lines > 0:
		_clear_cells(res.cleared, center)
		sfx_clear.play()
		tuanis.cheer()
		Mk.float_text(self, "+%d" % res.points, center, Color(1, 0.95, 0.4))
		if res.lines >= 2:
			Mk.float_text(self, "¡Combo x%d!" % res.lines, Vector3(0, 1.5, -1.0), Color(0.5, 1, 0.6), 140)
		elif res.streak >= 2:
			Mk.float_text(self, "Racha x%d" % res.streak, Vector3(0, 1.5, -1.0), Color(0.6, 0.85, 1.0), 120)
	_update_hud()

	if pieces[0] == null and pieces[1] == null and pieces[2] == null:
		_refill_tray()
	if logic.is_game_over(pieces):
		_end_game()


func _clear_cells(cells: Array, origin: Vector3) -> void:
	for k: Vector2i in cells:
		var idx := k.y * SIZE + k.x
		var n = block_nodes[idx]
		block_nodes[idx] = null
		if n == null:
			continue
		var node := n as Node3D
		var delay := (node.position - origin).length() * 0.025
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector3.ONE * 1.25, 0.08).set_delay(delay)
		tw.parallel().tween_property(node, "position:y", 1.0, 0.08).set_delay(delay)
		tw.tween_property(node, "scale", Vector3.ZERO, 0.18)
		tw.parallel().tween_property(node, "rotation:y", PI, 0.18)
		tw.tween_callback(node.queue_free)
	highlighted = []


func _update_hud() -> void:
	hud.set_score("%d" % logic.score)
	hud.set_info("Récord %d" % maxi(GameData.best_blocks, logic.score))


func _end_game() -> void:
	game_over = true
	tuanis.set_mood("sad")
	sfx_over.play()
	hud.set_message("¡Sin espacio!")
	var record: bool = GameData.submit_blocks(logic.score)
	await get_tree().create_timer(1.3).timeout
	hud.set_message("")
	hud.show_game_over("¡Sin espacio!", "%d puntos" % logic.score,
		"¡Nuevo récord!" if record else "Récord: %d" % GameData.best_blocks)
