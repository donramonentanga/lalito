extends SceneTree
## Captura de pantalla de Bloques a mitad de partida (solo para revisar el aspecto).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var b = load("res://scenes/blocks.tscn").instantiate()
	root.add_child(b)
	for i in 20:
		await process_frame
	b.rng.seed = 3
	var n := 0
	while n < 6:
		var placed := false
		for i in 3:
			var s = b.pieces[i]
			if s == null or placed:
				continue
			for r in range(b.rows - 1, -1, -1):
				for c in 8:
					if not placed and b.logic.can_place(s, c, r):
						b._place(i, Vector2i(c, b.logic.drop_row(s, c, r)))
						placed = true
		n += 1
		for k in 40:
			await process_frame
	# arrastrar una pieza a medio camino
	var cam: Camera3D = b.camera
	for i in 3:
		if b.pieces[i] != null:
			b._try_pick(cam.unproject_position(b._tray_pos(i)))
			b._move_drag(cam.unproject_position(Vector3(0.5, 1, 2.0) - b.DRAG_OFFSET))
			break
	for k in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("/home/claude/shots/b_720x1280.png")
	quit()
