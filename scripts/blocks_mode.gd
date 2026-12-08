extends Node3D
## Modo Bloques: rompecabezas de 8 columnas (8 a 16 filas según la pantalla) con fondo azul de neón y bloques de colores.
## Se arrastran piezas desde la bandeja; las filas y columnas llenas se limpian.

const Mk = preload("res://scripts/mk.gd")
const Synth = preload("res://scripts/synth.gd")
const Logic = preload("res://scripts/blocks_logic.gd")
const Hud = preload("res://scripts/hud.gd")
const Neon = preload("res://scripts/neon.gd")

const SIZE := 8
const CELL := 1.0
const BLOCK_SIZE := Vector3(0.9, 0.5, 0.9)
const TRAY_X := [-2.95, 0.0, 2.95]
const TRAY_SCALE := 0.72               # escala máxima de las piezas en la bandeja
const DRAG_Y := 1.0
const DRAG_OFFSET := Vector3(0, 0, -2.2)   # la pieza va por encima del dedo
const TAP_SLOP := 18.0                      # píxeles: menos que esto es un toque (girar)
const COLORS := Neon.PALETTE

var logic := Logic.new()
var rng := RandomNumberGenerator.new()
var camera: Camera3D
var hud
var block_nodes: Array = []          # 64 nodos (o null)
var pieces: Array = [null, null, null]       # formas en la bandeja
var piece_colors: Array = [0, 0, 0]
var piece_nodes: Array = [null, null, null]
var drag_idx := -1
var press_pos := Vector2.ZERO
var moved := false
var ghost_nodes: Array[MeshInstance3D] = []
var ghost_cell = null                # Vector2i o null (donde aterriza)
var drag_row := 0                    # fila bajo el dedo al soltar (de ahí cae)
var highlighted: Array[Vector2i] = []
var game_over := false
var rows := 8                        # filas del tablero (según el alto de la pantalla)
var tray_z := 6.5
var neon_border: Array[MeshInstance3D] = []
var _time := 0.0
var slot_nodes: Array[MeshInstance3D] = []   # ranuras de la bandeja
var _record_shown := false
var _hint_on := false

var sfx_pick: AudioStreamPlayer
var sfx_rotate: AudioStreamPlayer
var sfx_place: AudioStreamPlayer
var sfx_clear: AudioStreamPlayer
var sfx_over: AudioStreamPlayer


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	_choose_rows()
	block_nodes.resize(SIZE * rows)
	_build_scene()
	_build_audio()
	hud = Hud.new()
	add_child(hud)
	hud.setup("blocks")
	hud.restart_requested.connect(GameData.reload_scene)
	hud.menu_requested.connect(GameData.change_scene.bind("res://scenes/main_menu.tscn"))
	hud.pause_changed.connect(_on_pause)
	_update_hud()
	_refill_tray()
	# Pista breve en la parte alta del tablero (al inicio está vacía)
	_hint_on = true
	hud.show_hint("Toca para girar · Arrastra para colocar", _header_px() + 24)
	get_tree().create_timer(7.0, false).timeout.connect(_hide_hint)


func _hide_hint() -> void:
	if _hint_on and is_instance_valid(hud):
		_hint_on = false
		hud.hide_hint()


## Al pausar con una pieza en la mano, vuelve a la bandeja (no se pierde nada).
func _on_pause(paused: bool) -> void:
	if paused and drag_idx != -1:
		var i := drag_idx
		drag_idx = -1
		_return_to_tray(i)
		ghost_cell = null
		_update_ghost()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null:
		hud.toggle_pause()


# ------------------------------------------------------------------ Escena

func _build_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Neon.BLUE_BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.65, 1.0)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -25, 0)
	sun.light_color = Color(0.9, 0.85, 1.0)
	add_child(sun)

	# Cámara desde arriba, sin perspectiva: el tablero ocupa todo el ancho
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.rotation_degrees = Vector3(-90, 0, 0)
	add_child(camera)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

	# Piso con cuadrícula luminosa y resplandor detrás del tablero
	var floor_ := Neon.grid_floor(90.0, 45.0, Neon.BLUE_BG, Neon.BLUE_LINE)
	floor_.position = Vector3(0, -0.6, 0)
	add_child(floor_)
	var halo := Neon.glow_disc(9.0, Color(0.2, 0.5, 1.0))
	halo.position = Vector3(0, -0.55, 0)
	add_child(halo)
	var halo2 := Neon.glow_disc(4.5, Color(0.3, 0.7, 1.0))
	halo2.position = Vector3(0, -0.55, tray_z)
	add_child(halo2)

	# Tablero oscuro con borde de neón
	# Base más oscura y casillas un poco más claras: se distinguen mejor de las piezas
	add_child(Mk.box(Vector3(8.7, 0.4, rows + 0.7), Color(0.01, 0.03, 0.16), Vector3(0, -0.2, 0)))
	for r in rows:
		for c in SIZE:
			var shade := 1.0 if (r + c) % 2 == 0 else 0.9
			var tile := Mk.box(Vector3(0.9, 0.04, 0.9), Color(0.08 * shade, 0.2 * shade, 0.55 * shade), _cell_pos(c, r, 0.02))
			add_child(tile)
	_add_neon_frame(Vector3(0, 0, 0), 8.9, rows + 0.9)
	# Bandeja
	add_child(Mk.box(Vector3(8.7, 0.25, 2.8), Color(0.01, 0.03, 0.16), Vector3(0, -0.35, tray_z)))
	_add_neon_frame(Vector3(0, -0.22, tray_z), 8.9, 3.0)
	# Una ranura por pieza: se ve claro qué se puede tomar
	for i in 3:
		var slot := Neon.light_box(Vector3(2.75, 0.05, 2.45), SLOT_COLOR)
		slot.position = Vector3(TRAY_X[i], -0.2, tray_z)
		add_child(slot)
		slot_nodes.append(slot)

	# Fantasmas (vista previa de dónde cae la pieza)
	for i in 9:
		var g := Neon.light_box(Vector3(0.88, 0.1, 0.88), Color(0.8, 0.9, 1.0), 0.45)
		g.visible = false
		add_child(g)
		ghost_nodes.append(g)


const VIEW_W := 9.25
const SLOT_COLOR := Color(0.06, 0.16, 0.45)
const SLOT_ON := Color(0.14, 0.34, 0.85)


## Alto del encabezado (puntos, récord y pausa) más el margen seguro, en píxeles.
func _header_px() -> float:
	return Hud.BAR_H + GameData.safe_insets().x + 8.0


## Margen de abajo (barra de gestos del teléfono).
func _bottom_px() -> float:
	return GameData.safe_insets().y + 14.0


## Elige cuántas filas tiene el tablero para que llene el alto de la pantalla
## (8 columnas siempre; de 8 a 16 filas según el celular).
func _choose_rows() -> void:
	var vp := get_viewport().get_visible_rect().size
	var ppu := vp.x / VIEW_W                  # píxeles por unidad
	var avail := (vp.y - _header_px() - _bottom_px()) / ppu - 3.0 - 0.3 - 0.9 - 0.4
	rows = clampi(int(floor(avail)), 8, 16)
	logic.set_rows(rows)
	tray_z = (rows + 0.9) * 0.5 + 0.3 + 1.5


## Ajusta la cámara: tablero y bandeja a todo lo ancho, debajo del marcador.
func _fit_camera() -> void:
	var vp := get_viewport().get_visible_rect().size
	var hud_px := _header_px()              # el tablero empieza debajo del encabezado
	var z_top := -(rows + 0.9) * 0.5 - 0.05 # borde de arriba del tablero
	var z_bottom := tray_z + 1.6            # borde de abajo de la bandeja
	var content_h := z_bottom - z_top
	var size := VIEW_W                      # ancho visible: el tablero llena la pantalla
	var avail_px := maxf(vp.y - hud_px - _bottom_px(), 100.0)
	if content_h * vp.x / avail_px > size:
		size = content_h * vp.x / avail_px  # pantalla baja: se achica para que quepa
	camera.size = size
	var wpp := size / vp.x                  # unidades del mundo por píxel
	var visible_h := vp.y * wpp
	var extra := maxf(0.0, visible_h - (hud_px + _bottom_px()) * wpp - content_h)
	var screen_top := z_top - hud_px * wpp - extra * 0.5
	camera.position = Vector3(0, 30.0, screen_top + visible_h * 0.5)


## Marco de neón (4 barras brillantes) alrededor de un rectángulo.
func _add_neon_frame(center: Vector3, w: float, d: float) -> void:
	var t := 0.12
	var col := Color(Neon.BLUE_NEON.r * 1.6, Neon.BLUE_NEON.g * 1.6, Neon.BLUE_NEON.b * 1.6)
	for spec in [[Vector3(w + t, t, t), Vector3(0, 0.05, -d * 0.5)], [Vector3(w + t, t, t), Vector3(0, 0.05, d * 0.5)],
			[Vector3(t, t, d + t), Vector3(-w * 0.5, 0.05, 0)], [Vector3(t, t, d + t), Vector3(w * 0.5, 0.05, 0)]]:
		var bar := Neon.light_box(spec[0], col)
		bar.position = center + spec[1]
		add_child(bar)
		neon_border.append(bar)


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
	return Vector3((c - 3.5) * CELL, y, (r - (rows - 1) * 0.5) * CELL)


func _make_block(color: Color) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = Neon.block_mesh(color)
	mi.material_override = Neon.block_material()
	mi.position.y = 0.0
	n.add_child(mi)
	return n


## Pone el mismo material a todos los bloques de un nodo.
func _set_material(node: Node, mat: Material) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			child.material_override = mat
		else:
			_set_material(child, mat)


## Enciende (brillo fuerte) o apaga todos los bloques de un nodo.
func _set_hot(node: Node, hot: bool) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			child.material_override = Neon.block_material(hot)
		else:
			_set_hot(child, hot)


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
		node.scale = Vector3.ONE * _tray_scale(pieces[i])
		node.position = Vector3(TRAY_X[i] + 12.0, 0.2, tray_z)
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
	node.scale = Vector3.ONE * _tray_scale(pieces[i])
	node.position = _tray_pos(i)
	node.rotation.y = PI * 0.5
	var tw := node.create_tween()
	tw.tween_property(node, "rotation:y", 0.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	piece_nodes[i] = node
	sfx_rotate.play()
	_slot_light(i, false)
	GameData.vibrate(10)


func _tray_pos(i: int) -> Vector3:
	return Vector3(TRAY_X[i], 0.2, tray_z)


## Escala para que cualquier pieza (hasta 5 de largo) quepa en su ranura.
func _tray_scale(shape: Array) -> float:
	var sz := Logic.shape_size(shape)
	return minf(TRAY_SCALE, 2.3 / float(maxi(sz.x, sz.y)))


## Enciende o apaga la ranura de la bandeja.
func _slot_light(i: int, on: bool) -> void:
	if i < 0 or i >= slot_nodes.size():
		return
	(slot_nodes[i].material_override as StandardMaterial3D).albedo_color = SLOT_ON if on else SLOT_COLOR


## Devuelve una pieza a su ranura con una pequeña animación.
func _return_to_tray(i: int) -> void:
	var node: Node3D = piece_nodes[i]
	if node == null:
		return
	_set_hot(node, false)
	_slot_light(i, false)
	var tw := node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "position", _tray_pos(i), 0.18)
	tw.tween_property(node, "scale", Vector3.ONE * _tray_scale(pieces[i]), 0.18)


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
		var d := Vector2(p.x - TRAY_X[i], p.z - tray_z).length()
		if d < best_d:
			best_d = d
			best = i
	if best == -1:
		return
	drag_idx = best
	press_pos = pos
	moved = false
	# Respuesta inmediata al tocar: la pieza se levanta y su ranura se ilumina
	sfx_pick.play()
	_slot_light(best, true)
	var node: Node3D = piece_nodes[best]
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector3.ONE * _tray_scale(pieces[best]) * 1.15, 0.06)


## Si el dedo se mueve más de unos píxeles, el toque se vuelve arrastre.
func _move_drag(pos: Vector2) -> void:
	var node: Node3D = piece_nodes[drag_idx]
	if not moved:
		if (pos - press_pos).length() < TAP_SLOP:
			return
		moved = true
		_set_hot(node, true)
		var tw := node.create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.08)
	var p := _screen_to_plane(pos, DRAG_Y) + DRAG_OFFSET
	p.y = DRAG_Y
	node.position = p
	var shape: Array = pieces[drag_idx]
	var sz := Logic.shape_size(shape)
	var col := int(round(p.x - (sz.x - 1) * 0.5 + 3.5))
	var row := int(round(p.z - (sz.y - 1) * 0.5 + (rows - 1) * 0.5))
	# La pieza cae hasta el fondo: la vista previa muestra dónde aterriza
	var land := logic.drop_row(shape, col, row)
	drag_row = row
	if land >= 0:
		ghost_cell = Vector2i(col, land)
		_set_hot(node, true)
	else:
		ghost_cell = null
		# Sobre el tablero pero sin lugar: la pieza se tiñe de rojo
		if p.z < (rows + 0.9) * 0.5:
			_set_material(node, Neon.block_material_invalid())
		else:
			_set_hot(node, true)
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
			_set_hot(n, false)
	highlighted = []
	for k in cells:
		var n = block_nodes[k.y * SIZE + k.x]
		if n != null:
			n.position.y = 0.4
			_set_hot(n, true)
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
	_set_hot(node, false)
	_slot_light(i, false)
	if ghost_cell == null:
		_return_to_tray(i)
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
		var target := _cell_pos(cell.x + p.x, cell.y + p.y)
		# Cae desde donde la soltó el dedo hasta el fondo (o hasta chocar)
		var from_row := mini(drag_row, cell.y)
		b.position = _cell_pos(cell.x + p.x, from_row + p.y, 0.6)
		add_child(b)
		_set_hot(b, true)
		var tw := b.create_tween()
		var fall_t := 0.08 + 0.035 * (cell.y - from_row)
		tw.tween_property(b, "position", target, fall_t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(b, "scale", Vector3(1.12, 0.7, 1.12), 0.05)
		tw.tween_property(b, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_set_hot.bind(b, false)).set_delay(0.05)
		_light_trail(target, color)
		block_nodes[(cell.y + p.y) * SIZE + (cell.x + p.x)] = b
	sfx_place.play()
	GameData.vibrate(20)
	_hide_hint()

	var res: Dictionary = logic.place(shape, cell.x, cell.y, piece_colors[i])
	var center := _cell_pos(cell.x, cell.y, 1.0)
	if res.lines > 0:
		# Cada paso: se limpian las líneas y luego caen los bloques de arriba
		var t := 0.0
		for step in res.steps:
			_clear_cells(step.cleared, center, t)
			_line_beams(step.rows, step.cols, t)
			_fall_blocks(step.moves, t + 0.32)
			if t > 0.0:
				get_tree().create_timer(t, false).timeout.connect(sfx_clear.play)
			t += 0.6
		if res.lines >= 2:
			_shake(0.25 + 0.1 * res.lines)
		sfx_clear.play()
		GameData.vibrate(45)
		if res.cascades >= 2:
			Mk.float_text(self, "¡Cascada x%d!" % res.cascades, Vector3(0, 1.5, 1.0), Color(1.0, 0.7, 0.3), 140)
		Mk.float_text(self, "+%d" % res.points, center, Color(1, 0.95, 0.4))
		if res.lines >= 2:
			Mk.float_text(self, "¡Combo x%d!" % res.lines, Vector3(0, 1.5, -1.0), Color(0.5, 1, 0.6), 140)
		elif res.streak >= 2:
			Mk.float_text(self, "Racha x%d" % res.streak, Vector3(0, 1.5, -1.0), Color(0.6, 0.85, 1.0), 120)
		GameData.record_blocks_move(res.lines, res.cascades)
		_announce_achievements()
	_update_hud()

	if pieces[0] == null and pieces[1] == null and pieces[2] == null:
		_refill_tray()
	if logic.is_game_over(pieces):
		_end_game()


func _clear_cells(cells: Array, origin: Vector3, start := 0.0) -> void:
	for k: Vector2i in cells:
		var idx := k.y * SIZE + k.x
		var n = block_nodes[idx]
		block_nodes[idx] = null
		if n == null:
			continue
		var node := n as Node3D
		var delay := (node.position - origin).length() * 0.02 + 0.08
		# Destello blanco y luego estallido en pedacitos
		var mi := node.get_child(0) as MeshInstance3D
		var tw := node.create_tween()
		tw.tween_interval(start)
		tw.tween_callback(func(): mi.material_override = Neon.flash_material())
		tw.tween_property(node, "scale", Vector3.ONE * 1.2, 0.08).set_delay(delay)
		tw.tween_callback(_burst.bind(node.position, (node.get_child(0) as MeshInstance3D).mesh))
		tw.tween_property(node, "scale", Vector3.ZERO, 0.12)
		tw.tween_callback(node.queue_free)
	highlighted = []


## Los bloques que quedaron arriba caen hasta el fondo de su columna.
func _fall_blocks(moves: Array, start: float) -> void:
	for mv in moves:
		var a: Vector2i = mv[0]
		var b: Vector2i = mv[1]
		var n = block_nodes[a.y * SIZE + a.x]
		block_nodes[a.y * SIZE + a.x] = null
		block_nodes[b.y * SIZE + b.x] = n
		if n == null:
			continue
		var node := n as Node3D
		var target := _cell_pos(b.x, b.y)
		var dur := 0.08 + 0.04 * (b.y - a.y)
		var tw := node.create_tween()
		tw.tween_interval(start)
		tw.tween_property(node, "position", target, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(node, "scale", Vector3(1.1, 0.8, 1.1), 0.05)
		tw.tween_property(node, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pedacitos brillantes que salen volando desde un bloque.
func _burst(pos: Vector3, mesh: Mesh) -> void:
	for k in 4:
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.material_override = Neon.block_material(true)
		bit.position = pos
		bit.scale = Vector3.ONE * 0.28
		add_child(bit)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.6, 1.6), randf_range(-1, 1)).normalized()
		var dist := randf_range(1.0, 2.2)
		var tw := bit.create_tween()
		tw.set_parallel(true)
		tw.tween_property(bit, "position", pos + dir * dist, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(bit, "rotation", Vector3(randf() * 6, randf() * 6, randf() * 6), 0.45)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.45).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(bit.queue_free)


## Estela de luz sobre un bloque que cae (como en la referencia).
func _light_trail(pos: Vector3, color: Color) -> void:
	var trail := Neon.light_box(Vector3(0.86, 1.6, 0.86), color.lightened(0.4), 0.35)
	trail.position = pos + Vector3(0, 1.0, 0)
	add_child(trail)
	var tw := trail.create_tween()
	tw.set_parallel(true)
	tw.tween_property(trail, "scale:y", 0.05, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_property(trail, "position:y", pos.y + 0.2, 0.3).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(trail.queue_free)


## Haz de luz que barre las filas y columnas que se limpian.
func _line_beams(row_list: Array, cols: Array, start := 0.0) -> void:
	if start > 0.0:
		get_tree().create_timer(start, false).timeout.connect(_line_beams.bind(row_list, cols, 0.0))
		return
	for r in row_list:
		_beam(Vector3(0, 0.55, (r - (rows - 1) * 0.5) * CELL), Vector3(8.6, 0.12, 0.95))
	for c in cols:
		_beam(Vector3((c - 3.5) * CELL, 0.55, 0), Vector3(0.95, 0.12, rows + 0.6))


func _beam(pos: Vector3, size: Vector3) -> void:
	var beam := Neon.light_box(size, Color(1.6, 1.3, 2.0), 0.9)
	beam.position = pos
	add_child(beam)
	var thin := Vector3(1, 1, 0.1) if size.x > size.z else Vector3(0.1, 1, 1)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale", thin, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(beam.queue_free)


## Temblor de cámara en los combos.
func _shake(strength: float) -> void:
	var base := camera.position
	var tw := camera.create_tween()
	for k in 6:
		var off := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * strength * (1.0 - k / 6.0)
		tw.tween_property(camera, "position", base + off, 0.035)
	tw.tween_property(camera, "position", base, 0.05)


func _process(delta: float) -> void:
	_time += delta
	# Las piezas de la bandeja flotan suavemente y el borde de neón late
	for i in 3:
		if piece_nodes[i] != null and i != drag_idx:
			(piece_nodes[i] as Node3D).position.y = 0.2 + sin(_time * 2.4 + i * 1.3) * 0.06
	var pulse := 1.3 + 0.35 * sin(_time * 3.0)
	for bar in neon_border:
		(bar.material_override as StandardMaterial3D).albedo_color = Color(Neon.BLUE_NEON.r * pulse, Neon.BLUE_NEON.g * pulse, Neon.BLUE_NEON.b * pulse)


func _update_hud() -> void:
	hud.set_score_value(logic.score)
	hud.set_info("Récord %d" % maxi(GameData.best_blocks, logic.score))
	if not _record_shown and GameData.best_blocks > 0 and logic.score > GameData.best_blocks:
		_record_shown = true
		hud.record_beaten()


## Muestra en el tablero los logros recién ganados.
func _announce_achievements() -> void:
	var k := 0
	for t in GameData.pop_new_achievements():
		Mk.float_text(self, "¡Logro: %s!" % t, Vector3(0, 1.8, -2.0 + k * 1.2), Color(1.0, 0.85, 0.25), 120)
		k += 1


func _end_game() -> void:
	game_over = true
	sfx_over.play()
	hud.set_message("¡Sin espacio!")
	var record: bool = GameData.submit_blocks(logic.score)
	_announce_achievements()
	await get_tree().create_timer(1.3, false).timeout
	hud.set_message("")
	hud.show_game_over("¡Sin espacio!", "%d puntos" % logic.score,
		"¡Nuevo récord!" if record else "Récord: %d" % GameData.best_blocks)
