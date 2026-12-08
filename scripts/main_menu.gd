extends Control
## Menú principal de Lalito: paisaje en 3D, título, botones grandes de cada modo,
## récords, sonido y la sección de logros (próximamente).

const Mk = preload("res://scripts/mk.gd")
const Abuelo = preload("res://scripts/abuelo.gd")
const Jungle = preload("res://scripts/jungle.gd")
const Critters = preload("res://scripts/critters.gd")
const Icons = preload("res://scripts/ui_icons.gd")

const BLOCKS_SCENE := "res://scenes/blocks.tscn"
const RHYTHM_SCENE := "res://scenes/rhythm.tscn"
const ORANGE := Color("#FF941F")
const BLUE := Color("#2875F5")
const WOOD := Color("#8A5A24")

var _tuanis
var _time := 0.0
var _sound_icon
var _bg_cam: Camera3D
var _gap: Control
var _clouds: Array[Node3D] = []
var _toast: Label
var _bold: FontVariation


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 1.1

	# Fondo: paisaje de selva en 3D con Lalito saludando
	var bgc := SubViewportContainer.new()
	bgc.stretch = true
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bgc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	bgc.add_child(sv)
	_build_landscape(sv)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 18)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# Encabezado: título grande y cinta con el lema
	var title := Label.new()
	title.text = "LALITO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _bold)
	title.add_theme_font_size_override("font_size", 128)
	title.add_theme_color_override("font_color", Color("#FFD84D"))
	title.add_theme_color_override("font_outline_color", Color("#164A80"))
	title.add_theme_constant_override("outline_size", 26)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.15, 0.3, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var ribbon := PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", _box(Color("#3FA535"), 22, 4, Color("#1F6B1A")))
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lema := _text("¡Un mundo de diversión te espera!", 30, Color.WHITE, Color("#1F6B1A"), 8)
	ribbon.add_child(lema)
	col.add_child(_centered(ribbon))

	# Espacio libre: ahí se ve Lalito, que está en el paisaje del fondo
	var gap := Control.new()
	_gap = gap
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.custom_minimum_size = Vector2(0, 260)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	# Botones grandes de los modos
	col.add_child(_mode_button("BLOQUES", ORANGE, "cubes", "Récord: %d" % GameData.best_blocks, BLOCKS_SCENE))
	var rtxt := "Mejor avance: %d %%" % GameData.best_rhythm
	if GameData.rhythm_completed:
		rtxt = "¡Nivel completado!"
	col.add_child(_mode_button("RITMO", BLUE, "music", rtxt, RHYTHM_SCENE))

	# Logros (próximamente)
	var logros := Button.new()
	logros.custom_minimum_size = Vector2(0, 96)
	_style_button(logros, WOOD, 30)
	var lrow := HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override("separation", 16)
	lrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	lrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lrow.add_child(Icons.Icon.new("trophy", Color.WHITE, Vector2(62, 62)))
	lrow.add_child(_text("Tus aventuras y logros", 36, Color.WHITE, WOOD.darkened(0.5), 8))
	logros.add_child(lrow)
	logros.pressed.connect(func(): _show_toast("¡Muy pronto: medallas y logros de Lalito!"))
	col.add_child(logros)

	col.add_child(_text("mauricioarro@gmail.com", 22, Color(1, 1, 1, 0.85), Color(0.1, 0.25, 0.1), 5))

	# Botón de sonido (arriba a la derecha)
	var snd := Button.new()
	snd.custom_minimum_size = Vector2(92, 92)
	snd.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	snd.offset_left = -118
	snd.offset_right = -24
	snd.offset_top = 24
	snd.offset_bottom = 116
	_style_button(snd, BLUE, 46)
	_sound_icon = Icons.Icon.new("speaker", Color.WHITE, Vector2(60, 60))
	_sound_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sound_icon.offset_left = 16
	_sound_icon.offset_top = 14
	_sound_icon.offset_right = -16
	_sound_icon.offset_bottom = -18
	snd.add_child(_sound_icon)
	snd.pressed.connect(func():
		GameData.toggle_sound()
		_update_sound())
	add_child(snd)
	_update_sound()

	# Aviso flotante
	_toast = _text("", 30, Color.WHITE, Color(0.1, 0.1, 0.2), 10)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 330
	_toast.offset_left = -330
	_toast.offset_right = 330
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_stylebox_override("normal", _box(Color(0.1, 0.2, 0.45, 0.9), 24, 3, Color(1, 0.85, 0.3)))
	_toast.modulate.a = 0.0
	add_child(_toast)


## Botón grande de un modo: ícono, nombre, insignia con el récord y flecha de jugar.
func _mode_button(title: String, color: Color, icon: String, record: String, scene: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 176)
	_style_button(b, color, 44)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 22
	row.offset_right = -22
	row.offset_top = 12
	row.offset_bottom = -18
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(Icons.Icon.new(icon, Color.WHITE, Vector2(130, 130)))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid)
	var t := _text(title, 64, Color.WHITE, color.darkened(0.55), 14)
	t.add_theme_font_override("font", _bold)
	mid.add_child(t)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _box(Color(0.35, 0.2, 0.08, 0.75), 20, 0, Color.TRANSPARENT))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override("separation", 8)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(Icons.Icon.new("star", Color.WHITE, Vector2(34, 34)))
	prow.add_child(_text(record, 26, Color.WHITE, Color(0, 0, 0, 0.6), 4))
	pill.add_child(prow)
	mid.add_child(_centered(pill))
	row.add_child(Icons.Icon.new("play", color, Vector2(92, 92)))
	b.pressed.connect(_change_scene.bind(scene))
	return b


## Estilo de botón: redondeado, borde claro, borde de abajo oscuro y sombra.
func _style_button(b: Button, color: Color, radius: int) -> void:
	var normal := _box(color, radius, 5, color.lightened(0.45))
	normal.border_width_bottom = 12
	normal.border_color = color.darkened(0.3)
	normal.shadow_color = Color(0, 0, 0, 0.3)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 5)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.1)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.1)
	pressed.border_width_bottom = 5
	pressed.shadow_size = 1
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _box(color: Color, radius: int, border: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	return sb


func _text(t: String, size: int, color: Color, outline_color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline_color)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Cambia de escena solo si existe (idea tomada del código de referencia).
func _change_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("No existe la escena: " + path)
		return
	get_tree().change_scene_to_file(path)


func _show_toast(msg: String) -> void:
	_toast.text = msg
	var tw := _toast.create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.8)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _build_landscape(sv: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.52, 0.95)
	sm.sky_horizon_color = Color(0.75, 0.9, 1.0)
	sm.ground_horizon_color = Color(0.75, 0.9, 1.0)
	sm.ground_bottom_color = Color(0.3, 0.55, 0.25)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.8, 0.95)
	env.ambient_light_energy = 0.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.78, 0.92)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 25, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sv.add_child(sun)
	# Luz suave de frente para que la cara de Lalito no quede en sombra
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 0, 0)
	fill.light_energy = 0.45
	sv.add_child(fill)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 58
	sv.add_child(cam)
	cam.position = Vector3(0, 1.2, 7.5)
	cam.look_at_from_position(cam.position, Vector3(0, -2.6, 0))
	_bg_cam = cam

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var floor_y := -1.05
	# Pasto, río y orillas
	sv.add_child(Mk.box(Vector3(80, 0.2, 60), Color(0.28, 0.58, 0.2), Vector3(0, floor_y - 0.1, -10)))
	sv.add_child(Mk.box(Vector3(80, 0.05, 3.0), Color(0.3, 0.7, 0.9), Vector3(0, floor_y + 0.02, -5.5)))
	# Árboles alrededor (sin tapar a Lalito)
	for x in [-8.5, -7.0, -2.2, 3.2, 6.2, 7.6]:
		var z := rng.randf_range(-2.5, -9.0)
		var pick := rng.randi_range(0, 3)
		var p := Vector3(x + rng.randf_range(-0.4, 0.4), floor_y, z)
		if pick == 0:
			sv.add_child(Jungle.flat_tree(p, rng))
		elif pick == 1:
			sv.add_child(Mk.palm(p, rng.randf_range(3.4, 4.6), rng.randf_range(-0.2, 0.2)))
		else:
			sv.add_child(Jungle.round_tree(p, rng))
	for x in [-9.0, -7.5, -1.5, 1.8, 8.5, 10.0]:
		sv.add_child(Jungle.round_tree(Vector3(x, floor_y, rng.randf_range(-12, -18)), rng))
	# Arbustos, flores y piedras al frente
	for x in [-3.4, -2.2, 2.3, 3.5, -4.2, 4.3]:
		sv.add_child(Jungle.bush(Vector3(x, floor_y, rng.randf_range(-1.2, 1.2)), rng))
	for x in [-1.6, -1.1, 1.2, 1.7, -2.8, 2.9]:
		sv.add_child(Jungle.flower(Vector3(x, floor_y, rng.randf_range(0.2, 1.4)), rng))
	sv.add_child(Jungle.rock(Vector3(2.6, floor_y + 0.1, 1.8), rng))
	# Cascada, montañas y nubes
	sv.add_child(Jungle.waterfall(Vector3(-5.0, floor_y, -16), 7.0))
	for i in 7:
		var x := -30.0 + i * 10.0
		sv.add_child(Jungle.mountain(Vector3(x, floor_y, rng.randf_range(-40, -46)), rng.randf_range(12, 18), 0.2))
		sv.add_child(Jungle.mountain(Vector3(x + 5, floor_y, rng.randf_range(-58, -66)), rng.randf_range(18, 26), 0.6))
	for i in 5:
		var cl := Jungle.cloud(Vector3(-24.0 + i * 11.0, rng.randf_range(9, 13), rng.randf_range(-30, -36)), rng)
		sv.add_child(cl)
		_clouds.append(cl)
	# Bandada de pájaros cruzando el cielo
	for i in 4:
		var bird := Critters.Bird.new(Color(0.15, 0.15, 0.22), 1.6)
		bird.base_y = 4.6 + (i % 2) * 0.6
		bird.position = Vector3(-18.0 + i * 1.4, bird.base_y, -18.0 - i * 0.8)
		bird.speed = 2.2
		bird.x_min = -22.0
		bird.x_max = 22.0
		sv.add_child(bird)
	# Mariposas de colores cerca de las flores
	var colors := [Color(1.0, 0.6, 0.1), Color(0.3, 0.6, 1.0), Color(1.0, 0.85, 0.2), Color(0.9, 0.3, 0.7)]
	var spots := [Vector3(-2.4, floor_y + 0.9, 0.6), Vector3(2.5, floor_y + 1.0, 0.8), Vector3(-1.2, floor_y + 1.4, -1.5), Vector3(1.4, floor_y + 1.6, -2.0)]
	for i in 4:
		var bf := Critters.Butterfly.new(colors[i])
		bf.scale = Vector3.ONE * 2.3
		bf.center = spots[i]
		bf.radius = 0.8
		sv.add_child(bf)

	# Arcoíris al fondo
	var bands := [Color(0.95, 0.25, 0.25), Color(1.0, 0.6, 0.15), Color(1.0, 0.9, 0.25), Color(0.35, 0.8, 0.3), Color(0.3, 0.6, 1.0), Color(0.55, 0.35, 0.9)]
	for i in bands.size():
		var tor := TorusMesh.new()
		tor.inner_radius = 15.0 - i * 0.7
		tor.outer_radius = 15.7 - i * 0.7
		tor.rings = 64
		var arc := MeshInstance3D.new()
		arc.mesh = tor
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(bands[i].r, bands[i].g, bands[i].b, 0.55)
		arc.material_override = m
		arc.rotation.x = PI * 0.5
		arc.position = Vector3(3.0, floor_y - 2.0, -34.0)
		sv.add_child(arc)
	# Casita con techo rojo y cerca de madera
	var house := Node3D.new()
	house.position = Vector3(-4.4, floor_y, -7.0)
	house.rotation.y = 0.35
	sv.add_child(house)
	house.add_child(Mk.box(Vector3(2.6, 1.8, 2.1), Color(0.96, 0.9, 0.74), Vector3(0, 0.9, 0)))
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(3.1, 1.3, 2.5)
	var roof := Mk.mesh(roof_mesh, Color(0.86, 0.2, 0.15), Vector3(0, 2.45, 0))
	house.add_child(roof)
	house.add_child(Mk.box(Vector3(0.35, 0.9, 0.35), Color(0.6, 0.3, 0.2), Vector3(0.8, 2.9, -0.3)))
	house.add_child(Mk.box(Vector3(0.6, 1.0, 0.05), Color(0.5, 0.3, 0.15), Vector3(0, 0.5, 1.06)))
	for wx in [-0.85, 0.85]:
		house.add_child(Mk.box(Vector3(0.5, 0.45, 0.05), Color(0.6, 0.85, 1.0), Vector3(wx, 1.15, 1.06)))
	var wood := Color(0.62, 0.4, 0.22)
	for k in 9:
		sv.add_child(Mk.box(Vector3(0.12, 0.7, 0.12), wood, Vector3(-7.0 + k * 0.6, floor_y + 0.35, -4.3)))
	for yy in [0.25, 0.5]:
		sv.add_child(Mk.box(Vector3(5.0, 0.08, 0.06), wood, Vector3(-4.6, floor_y + yy, -4.3)))
	# Puente de madera sobre el río
	var bridge := Node3D.new()
	bridge.position = Vector3(4.6, floor_y, -5.5)
	sv.add_child(bridge)
	for k in 7:
		bridge.add_child(Mk.box(Vector3(1.6, 0.1, 0.45), wood.lightened(0.05 * (k % 2)), Vector3(0, 0.25 + sin(k / 6.0 * PI) * 0.25, -1.5 + k * 0.5)))
	for sx in [-0.8, 0.8]:
		bridge.add_child(Mk.box(Vector3(0.08, 0.08, 3.4), wood.darkened(0.2), Vector3(sx, 0.8, 0)))
		for k in 4:
			bridge.add_child(Mk.box(Vector3(0.1, 0.7, 0.1), wood.darkened(0.2), Vector3(sx, 0.45 + sin(k / 3.0 * PI) * 0.2, -1.5 + k * 1.0)))

	# Lalito, con un bloque y una púa como pistas de los dos modos
	_tuanis = Abuelo.new()
	_tuanis.scale = Vector3.ONE * 2.5
	_tuanis.position = Vector3(0, floor_y, 0)
	_tuanis.waving = true
	sv.add_child(_tuanis)
	var block := Mk.box(Vector3(0.7, 0.7, 0.7), Color(0.92, 0.22, 0.22), Vector3(-1.9, floor_y + 0.35, 0.3))
	block.rotation.y = 0.5
	sv.add_child(block)
	sv.add_child(Mk.cylinder(0.0, 0.35, 0.8, Color(1.0, 0.78, 0.12), Vector3(1.9, floor_y + 0.4, 0.3)))


func _centered(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.add_child(c)
	return cc


func _update_sound() -> void:
	_sound_icon.muted = not GameData.sound_on
	_sound_icon.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _tuanis != null:
		_tuanis.rotation.y = sin(_time * 0.8) * 0.35
		_center_lalito()
	for cl in _clouds:
		cl.position.x += delta * 0.6
		if cl.position.x > 32.0:
			cl.position.x = -32.0


## Mueve la cámara del fondo para que Lalito quede justo en el espacio libre
## entre el título y los botones, en cualquier tamaño de pantalla.
func _center_lalito() -> void:
	if _bg_cam == null or _gap == null or not _gap.is_inside_tree():
		return
	var target := _gap.get_global_rect().get_center().y
	var p := _bg_cam.unproject_position(_tuanis.global_position + Vector3(0, 1.15, 0))
	var err := p.y - target
	if absf(err) > 1.0:
		_bg_cam.v_offset -= err * 0.002


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
