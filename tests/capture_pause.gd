extends SceneTree
## Captura del panel de pausa de Ritmo (solo para revisar el aspecto).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var r = load("res://scenes/rhythm.tscn").instantiate()
	root.add_child(r)
	for i in 120:
		await process_frame
	r.hud.toggle_pause()
	for i in 30:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/claude/shots/pausa.png")
	quit()
