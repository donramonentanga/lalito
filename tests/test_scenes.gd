extends SceneTree
## Prueba de humo de las escenas:  godot --headless -s res://tests/test_scenes.gd
## Juega Bloques solo hasta que no quepan piezas y deja correr Ritmo con
## choques y reinicios, para detectar errores en tiempo de ejecución.

var errors_before := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("Escena Bloques")
	var blocks = load("res://scenes/blocks.tscn").instantiate()
	root.add_child(blocks)
	for i in 30:
		await process_frame
	# Arrastre simulado: tomar la pieza 1 de la bandeja y soltarla en el centro
	var cam: Camera3D = blocks.camera
	# Toque corto = girar
	var antes: Array = blocks.pieces[0]
	blocks._try_pick(cam.unproject_position(blocks._tray_pos(0)))
	blocks._drop()
	var girada: bool = blocks.pieces[0] == blocks.Logic.rotate_shape(antes)
	print("  toque gira la pieza: %s" % girada)
	blocks._try_pick(cam.unproject_position(blocks._tray_pos(1)))
	var picked: bool = blocks.drag_idx == 1
	var first: Array = blocks.pieces[1]
	var sz = blocks.Logic.shape_size(first)
	var center: Vector3 = Vector3((sz.x - 1) * 0.5 - 1.0, blocks.DRAG_Y, (sz.y - 1) * 0.5 - 1.0) - blocks.DRAG_OFFSET
	center.y = blocks.DRAG_Y
	blocks._move_drag(cam.unproject_position(center))
	var ghost_ok: bool = blocks.ghost_cell != null
	blocks._drop()
	print("  arrastre: tomó=%s, vista previa=%s, colocada=%s" % [picked, ghost_ok, blocks.pieces[1] == null])
	var moves := 0
	while not blocks.game_over and moves < 400:
		var placed := false
		for i in 3:
			var shape = blocks.pieces[i]
			if shape == null:
				continue
			for r in blocks.rows:
				for c in 8:
					if not placed and blocks.logic.can_place(shape, c, r):
						blocks._place(i, Vector2i(c, blocks.logic.drop_row(shape, c, r)))
						placed = true
			if placed:
				break
		if not placed:
			# Ninguna cabe tal como está: girar la primera que quepa girada
			for i in 3:
				if blocks.pieces[i] != null and blocks.logic.fits_any_rotation(blocks.pieces[i]):
					blocks._rotate_piece(i)
					break
		moves += 1
		for k in 3:
			await process_frame
	print("  jugadas: %d, puntos: %d, fin: %s" % [moves, blocks.logic.score, blocks.game_over])
	for i in 200:
		await process_frame
	blocks.queue_free()
	await process_frame

	print("Escena Ritmo")
	var rhythm = load("res://scenes/rhythm.tscn").instantiate()
	root.add_child(rhythm)
	for i in 1200:
		await physics_frame
	print("  intentos: %d, estado: %s, x: %.1f" % [rhythm.attempt, rhythm.state, rhythm.sim.x])
	rhythm.queue_free()
	await process_frame
	print("Menú principal y logros")
	for path in ["res://scenes/main_menu.tscn", "res://scenes/achievements.tscn"]:
		var sc = load(path).instantiate()
		root.add_child(sc)
		for i in 90:
			await process_frame
		print("  abre bien: %s" % path)
		sc.queue_free()
		await process_frame
	for path in ["res://scenes/blocks.tscn", "res://scenes/rhythm.tscn", "res://scenes/achievements.tscn", "res://scenes/main_menu.tscn"]:
		print("  escena existe: %s %s" % [path, ResourceLoader.exists(path)])
	print("FIN PRUEBA ESCENAS")
	quit()
