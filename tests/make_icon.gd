extends SceneTree
## Genera el ícono del juego (cara de Lalito) en 512 × 512.
## Uso: godot --path . -s tests/make_icon.gd  (necesita pantalla o xvfb)
const Abuelo = preload("res://scripts/abuelo.gd")
const OUT := "res://icon.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.own_world_3d = true
	root.add_child(sv)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.72, 0.98)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 0.8
	sv.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-8, 0, 0)
	fill.light_energy = 0.5
	sv.add_child(fill)

	var lalito = Abuelo.new()
	lalito.mode = "idle"
	sv.add_child(lalito)

	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 0.95, 2.0)
	sv.add_child(cam)
	cam.look_at(Vector3(0, 0.88, 0))
	cam.current = true

	for i in 20:
		await process_frame
	# Ojos abiertos y pose quieta
	for e in lalito._eyes:
		e.scale = Vector3.ONE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(ProjectSettings.globalize_path(OUT))
	print("icono guardado")
	quit()
