extends Control
## Menú principal: elegir modo, ver récords, sonido y créditos.

const Mk = preload("res://scripts/mk.gd")
const Abuelo = preload("res://scripts/abuelo.gd")

var _tuanis
var _time := 0.0
var _sound_btn: Button


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# Fondo con degradado
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.06, 0.26))
	grad.set_color(1, Color(0.08, 0.32, 0.88))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# Cuadrícula de neón en la mitad de abajo
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for k in 64:
		for w in 2:
			img.set_pixel(k, w, Color(0.45, 0.8, 1.0, 0.35))
			img.set_pixel(w, k, Color(0.45, 0.8, 1.0, 0.35))
	var grid := TextureRect.new()
	grid.texture = ImageTexture.create_from_image(img)
	grid.stretch_mode = TextureRect.STRETCH_TILE
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.anchor_top = 0.55
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)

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

	# Vista 3D del abuelo
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(0, 300)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(svc)
	col.add_child(Mk.label("¡Hola! Soy Lalito", 34, Color(1.0, 0.85, 0.3), 8))
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	svc.add_child(sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.7, 0.9)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	sv.add_child(light)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.05, 4.2)
	cam.fov = 40
	sv.add_child(cam)
	_tuanis = Abuelo.new()
	_tuanis.scale = Vector3.ONE * 1.9
	_tuanis.position = Vector3(0, -1.05, 0)
	_tuanis.waving = true
	sv.add_child(_tuanis)
	var block := Mk.box(Vector3(0.7, 0.7, 0.7), Color(0.92, 0.22, 0.22), Vector3(-1.6, -0.7, -0.4))
	block.rotation.y = 0.5
	sv.add_child(block)
	var spike := Mk.cylinder(0.0, 0.35, 0.8, Color(1.0, 0.78, 0.12), Vector3(1.6, -0.65, -0.4))
	sv.add_child(spike)

	var b1 := Mk.button("Bloques", Color(1.0, 0.5, 0.18), 48)
	b1.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/blocks.tscn"))
	col.add_child(_centered(b1))
	col.add_child(Mk.label("Rompecabezas · Récord %d" % GameData.best_blocks, 28, Color(1, 1, 1, 0.9), 6))

	var b2 := Mk.button("Ritmo", Color(0.28, 0.72, 0.3), 48)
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
