extends SceneTree
## Captura de Ritmo a mitad del nivel (solo para revisar el aspecto).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var r = load("res://scenes/rhythm.tscn").instantiate()
	root.add_child(r)
	for i in 60:
		await process_frame
	r.state = "captura"
	r.sim.x = 104.0
	r.sim.y = 1.0
	r._sync_visuals(0.0)
	for i in 20:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/claude/shots/ritmo_azul.png")
	quit()
