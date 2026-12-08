extends SceneTree
## Pruebas sin pantalla:  godot --headless -s res://tests/test_logic.gd
## 1) Lógica de Bloques. 2) Que el nivel de Ritmo se pueda terminar
##    (búsqueda de todas las secuencias de saltos posibles, cuadro a cuadro).

const Logic = preload("res://scripts/blocks_logic.gd")
const Sim = preload("res://scripts/rhythm_sim.gd")
const Level = preload("res://scripts/rhythm_level.gd")
const Ach = preload("res://scripts/achievements_data.gd")

var failures := 0


func _init() -> void:
	test_blocks()
	test_rhythm()
	test_achievements()
	print("RESULTADO: %s" % ("OK" if failures == 0 else "%d FALLOS" % failures))
	quit(1 if failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  ", msg)
	else:
		failures += 1
		print("  FALLO ", msg)


func test_blocks() -> void:
	print("Bloques")
	var L := Logic.new()
	var i4: Array = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	check(L.can_place(i4, 0, 0), "cabe una I4 en la esquina")
	check(not L.can_place(i4, 5, 0), "no cabe fuera del tablero")
	L.place(i4, 0, 0, 1)
	check(not L.can_place(i4, 0, 0), "no cabe encima de otra")
	var res: Dictionary = L.place(i4, 4, 0, 2)
	check(res.lines == 1 and res.rows == [0], "fila completa se limpia")
	check(L.is_empty(), "tablero queda vacío tras limpiar")
	check(res.points == 4 + 80 + 300, "puntos: 4 celdas + 80 línea + 300 tablero limpio (%d)" % res.points)
	# Fila y columna a la vez
	L.reset()
	for c in 7:
		L.place([Vector2i(0, 0)], c + 1, 0, 0)
	for r in 7:
		L.place([Vector2i(0, 0)], 0, r + 1, 0)
	res = L.place([Vector2i(0, 0)], 0, 0, 0)
	check(res.lines == 2 and res.cleared.size() == 15, "fila y columna juntas: 15 celdas")
	# Fin de juego
	L.reset()
	for r in 8:
		for c in 8:
			if (r + c) % 2 == 0:
				L.grid[r * 8 + c] = 0
	check(L.is_game_over([[Vector2i(0, 0), Vector2i(1, 0)], null, null]), "sin espacio para un dominó en tablero ajedrezado")
	check(not L.is_game_over([[Vector2i(0, 0)]]), "una pieza de 1 sí cabe")
	# Gravedad: al limpiar la fila de abajo, un bloque suelto de arriba cae al fondo
	L.reset()
	L.place([Vector2i(0, 0)], 2, 1, 3)
	for c in 8:
		if c != 5:
			L.place([Vector2i(0, 0)], c, 7, 0)
	res = L.place([Vector2i(0, 0)], 5, 7, 0)
	check(res.lines == 1, "se limpia la fila de abajo")
	check(L.get_cell(2, 1) == -1 and L.get_cell(2, 7) == 3, "el bloque de arriba cayó al fondo")
	check(res.steps.size() == 1 and res.steps[0].moves.size() == 1, "un movimiento de caída registrado")
	# Cascada: al caer se completa otra fila
	L.reset()
	for c in 7:
		L.grid[6 * 8 + c] = 1           # fila 6 casi llena (falta la columna 7)
	L.grid[2 * 8 + 7] = 2               # bloque suelto en la columna 7, arriba
	for c in 7:
		L.grid[7 * 8 + c] = 1           # fila 7 casi llena (falta la columna 7)
	res = L.place([Vector2i(0, 0)], 7, 7, 1)
	check(res.cascades == 2 and res.lines == 2, "cascada: la caída completa otra fila (%d pasos, %d líneas)" % [res.cascades, res.lines])
	check(L.is_empty(), "tras la cascada el tablero queda vacío")
	# Soltar una pieza: baja entera hasta el fondo o hasta chocar
	L.reset()
	var dom: Array = [Vector2i(0, 0), Vector2i(1, 0)]
	check(L.drop_row(dom, 3, 0) == 7, "una pieza soltada arriba cae hasta la última fila")
	L.grid[7 * 8 + 4] = 1
	check(L.drop_row(dom, 3, 0) == 6, "se detiene encima de un bloque")
	# Tablero más alto (8 columnas × 11 filas)
	L.set_rows(11)
	check(L.grid.size() == 88, "tablero de 8 × 11")
	check(L.can_place([Vector2i(0, 0)], 0, 10) and not L.can_place([Vector2i(0, 0)], 0, 11), "límites con 11 filas")
	for r in 10:
		L.grid[r * 8 + 4] = 1
	res = L.place([Vector2i(0, 0)], 4, 10, 1)
	check(res.lines == 1 and res.cleared.size() == 11, "una columna de 11 se limpia al completarla")
	L.set_rows(8)
	# Girar piezas
	var dom_h: Array = [Vector2i(0, 0), Vector2i(1, 0)]
	var rot: Array = Logic.rotate_shape(dom_h)
	check(Logic.shape_size(rot) == Vector2i(1, 2), "un dominó horizontal girado queda vertical")
	var ele: Array = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]
	var r4: Array = ele
	for k in 4:
		r4 = Logic.rotate_shape(r4)
	r4.sort()
	var ele_sorted := ele.duplicate()
	ele_sorted.sort()
	check(r4 == ele_sorted, "4 giros devuelven la forma original")
	# Solo cabe girada: tablero lleno salvo una columna vertical de 2 celdas
	L.reset()
	L.grid.fill(0)
	L.grid[0 * 8 + 3] = -1
	L.grid[1 * 8 + 3] = -1
	check(not L.fits_anywhere(dom_h), "el dominó horizontal no cabe sin girar")
	check(not L.is_game_over([dom_h]), "no es fin del juego si cabe girándola")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	L.reset()
	check(L.random_set(rng).size() == 3, "la bandeja trae 3 piezas")
	var ok_shapes := true
	for s in Logic.SHAPES:
		var sz := Logic.shape_size(s)
		if sz.x > 5 or sz.y > 5:
			ok_shapes = false
	check(ok_shapes, "las %d formas miden 5 × 5 o menos" % Logic.SHAPES.size())


func test_achievements() -> void:
	print("Logros")
	var empty := {"best_blocks": 0, "best_rhythm": 0, "rhythm_completed": false, "rhythm_attempts": 0, "stats": {}}
	check(Ach.unlocked_ids(empty).is_empty(), "sin jugar no hay logros")
	check(Ach.progress(empty) == 0, "progreso 0 %")
	var full := {"best_blocks": 6000, "best_rhythm": 100, "rhythm_completed": true, "rhythm_attempts": 30,
		"stats": {"blocks_games": 3, "lines": 20, "best_combo": 3, "cascades": 1}}
	check(Ach.unlocked_ids(full).size() == Ach.LIST.size(), "todo desbloqueado con récords altos")
	check(Ach.block_stars(full) == 3 and Ach.rhythm_stars(full) == 3, "3 + 3 estrellas")
	check(Ach.progress(full) == 100, "progreso 100 %")
	var mid := {"best_blocks": 1200, "best_rhythm": 40, "rhythm_completed": false, "rhythm_attempts": 2, "stats": {"blocks_games": 1, "lines": 1}}
	var ids := Ach.unlocked_ids(mid)
	check(ids.has("constructor") and not ids.has("maestro") and ids.has("primer_salto") and not ids.has("medio_camino"), "logros intermedios correctos (%s)" % str(ids))
	check(Ach.block_stars(mid) == 1 and Ach.rhythm_stars(mid) == 1, "1 estrella en cada modo")


func test_rhythm() -> void:
	print("Ritmo")
	var rows := Level.build()
	check(rows[0].length() == rows[1].length() and rows[1].length() == rows[2].length(), "las 3 filas miden igual (%d columnas)" % rows[0].length())
	var sim := Sim.new()
	sim.setup(rows)
	# Sin saltar debe morir
	for f in 20000:
		sim.step(1.0 / 120.0, false)
		if sim.dead or sim.finished:
			break
	check(sim.dead, "sin saltar, Tuanis choca (en x=%.1f)" % sim.x)

	# Búsqueda en anchura: en cada cuadro en el suelo, saltar o no saltar.
	# Con "paso" > 1 solo se permite decidir cada N cuadros: si aun así se termina,
	# el nivel no exige precisión de un solo cuadro.
	for paso in [1, 6, 12]:
		var r := _solve(sim, paso)
		check(r[0], "se puede terminar decidiendo cada %d cuadros de 1/120 s (llegó a x=%.1f de %d, %.1f s)" % [paso, r[1], sim.length, r[2]])


func _solve(sim, paso: int) -> Array:
	sim.reset()
	var states := [sim.copy_state()]
	var frames := 0
	var max_x := 0.0
	var finished := false
	while states.size() > 0 and frames < 20000:
		var next := {}
		var can_decide := frames % paso == 0
		for s in states:
			for jump in ([false, true] if (s[3] and can_decide) else [false]):
				sim.set_state(s)
				sim.step(1.0 / 120.0, jump)
				if sim.dead:
					continue
				if sim.finished:
					finished = true
				max_x = maxf(max_x, sim.x)
				var key := "%d|%d|%d" % [int(sim.y * 200), int(sim.vy * 20), int(sim.grounded)]
				next[key] = sim.copy_state()
		states = next.values()
		frames += 1
		if finished:
			break
	return [finished, max_x, frames / 120.0]
