extends Control
## Menú principal: elegir modo, ver récords, sonido y créditos.

const Mk = preload("res://scripts/mk.gd")
const Abuelo = preload("res://scripts/abuelo.gd")
const Jungle = preload("res://scripts/jungle.gd")
const Critters = preload("res://scripts/critters.gd")

var _tuanis
var _time := 0.0
var _sound_btn: Button
var _bg_cam: Camera3D
var _gap: Control
var _clouds: Array[Node3D] = []


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)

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
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	col.add_child(Mk.label("Tuanis Ball 3D", 84, Color(1.0, 0.82, 0.2), 16))

	# Espacio libre: ahí se ve Lalito, que está en el paisaje del fondo
	var gap := Control.new()
	_gap = gap
	gap.custom_minimum_size = Vector2(0, 330)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	col.add_child(Mk.label("¡Hola! Soy Lalito", 34, Color(1.0, 0.85, 0.3), 10))

	var b1 := Mk.button("Bloques", Color(1.0, 0.5, 0.18), 48)
	b1.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/blocks.tscn"))
	col.add_child(_centered(b1))
	col.add_child(Mk.label("Rompecabezas · Récord %d" % GameData.best_blocks, 28, Color(1, 1, 1, 0.9), 6))

	var b2 := Mk.button("Ritmo", Color(0.25, 0.45, 0.95), 48)
	b2.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/rhythm.tscn"))
	col.add_child(_centered(b2))
	var rtxt := "Saltos y música · Mejor %d %%" % GameData.best_rhythm
	if GameData.rhythm_completed:
		rtxt = "Saltos y música · ¡Completado!"
	col.add_child(Mk.label(rtxt, 28, Color(1, 1, 1, 0.9), 6))

	_sound_btn = Mk.button("", Color(0.05, 0.16, 0.5, 0.9), 30, Vector2(300, 80))
	_sound_btn.pressed.connect(func():
		GameData.toggle_sound()
		_update_sound())
	_update_sound()
	col.add_child(_centered(_sound_btn))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)
	col.add_child(Mk.label("Ing. Mauricio Araya", 28, Color(1, 1, 1, 0.95), 6))
	col.add_child(Mk.label("mauricioarro@gmail.com", 24, Color(1, 1, 1, 0.8), 6))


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
	for x in [-6.5, -4.6, -3.0, 3.2, 4.8, 6.6]:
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

	# Lalito, con un bloque y una púa como pistas de los dos modos
	_tuanis = Abuelo.new()
	_tuanis.scale = Vector3.ONE * 2.1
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
	_sound_btn.text = "Sonido: Sí" if GameData.sound_on else "Sonido: No"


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
