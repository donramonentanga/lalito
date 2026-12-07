extends RefCounted
## Lógica pura del modo Bloques (sin gráficos), para poder probarla aparte.
## Tablero de 8 × 8. Cada pieza es una lista de celdas Vector2i(columna, fila).

const SIZE := 8          # columnas (ancho del tablero)
var ROWS := 8            # filas: el modo Bloques las ajusta al alto de la pantalla

const SHAPES := [
	# 1 a 5 en línea
	[Vector2i(0, 0)],
	[Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(0, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4)],
	# Cuadrados y rectángulos
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	# Esquinas pequeñas
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	# L y J
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)],
	[Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1)],
	# T
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)],
	# S y Z
	[Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)],
	[Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)],
	# L grande 3 × 3
	[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(0, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2)],
	[Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
]

var grid: PackedInt32Array   # -1 = vacío; otro valor = índice de color
var streak := 0              # jugadas seguidas que limpian líneas
var score := 0


func _init() -> void:
	reset()


## Cambia el número de filas (se usa antes de empezar la partida).
func set_rows(rows: int) -> void:
	ROWS = rows
	reset()


func reset() -> void:
	grid = PackedInt32Array()
	grid.resize(SIZE * ROWS)
	grid.fill(-1)
	streak = 0
	score = 0


func get_cell(c: int, r: int) -> int:
	return grid[r * SIZE + c]


static func shape_size(shape: Array) -> Vector2i:
	var w := 0
	var h := 0
	for p: Vector2i in shape:
		w = maxi(w, p.x + 1)
		h = maxi(h, p.y + 1)
	return Vector2i(w, h)


func can_place(shape: Array, c: int, r: int) -> bool:
	for p: Vector2i in shape:
		var x := c + p.x
		var y := r + p.y
		if x < 0 or y < 0 or x >= SIZE or y >= ROWS:
			return false
		if grid[y * SIZE + x] != -1:
			return false
	return true


## Gira la forma 90° en el sentido del reloj (columna a la derecha, fila hacia abajo).
static func rotate_shape(shape: Array) -> Array:
	var h := shape_size(shape).y
	var out := []
	for p: Vector2i in shape:
		out.append(Vector2i(h - 1 - p.y, p.x))
	return out


## true si la pieza cabe en alguna parte en cualquiera de sus 4 giros.
func fits_any_rotation(shape: Array) -> bool:
	var s := shape
	for k in 4:
		if fits_anywhere(s):
			return true
		s = rotate_shape(s)
	return false


func fits_anywhere(shape: Array) -> bool:
	for r in ROWS:
		for c in SIZE:
			if can_place(shape, c, r):
				return true
	return false


## Filas y columnas llenas en este momento.
func _full_lines() -> Array:
	var rows: Array[int] = []
	var cols: Array[int] = []
	for y in ROWS:
		var full := true
		for x in SIZE:
			if grid[y * SIZE + x] == -1:
				full = false
				break
		if full:
			rows.append(y)
	for x in SIZE:
		var full := true
		for y in ROWS:
			if grid[y * SIZE + x] == -1:
				full = false
				break
		if full:
			cols.append(x)
	return [rows, cols]


## Hace caer los bloques de cada columna hasta el fondo (la última fila),
## para que no queden "flotando" después de limpiar una línea.
## Devuelve los movimientos como pares [desde, hasta] (Vector2i columna, fila).
func apply_gravity() -> Array:
	var moves := []
	for x in SIZE:
		var w := ROWS - 1
		for y in range(ROWS - 1, -1, -1):
			var v := grid[y * SIZE + x]
			if v == -1:
				continue
			if y != w:
				grid[w * SIZE + x] = v
				grid[y * SIZE + x] = -1
				moves.append([Vector2i(x, y), Vector2i(x, w)])
			w -= 1
	return moves


## Fila donde aterriza la pieza si se suelta en (c, r): baja entera, sin
## romperse, hasta que choca con el fondo o con otro bloque (como al dejarla caer).
func drop_row(shape: Array, c: int, r: int) -> int:
	if not can_place(shape, c, r):
		return -1
	var y := r
	while can_place(shape, c, y + 1):
		y += 1
	return y


## Coloca la pieza (ya en su fila de aterrizaje) y limpia filas y columnas completas.
## Después de limpiar, los bloques de arriba caen al fondo; si al caer se
## completan más líneas, también se limpian (cascada).
## Devuelve {rows, cols, cleared, points, streak, lines, steps}; cada paso de
## steps es {rows, cols, cleared, moves} en el orden en que ocurre.
func place(shape: Array, c: int, r: int, color: int) -> Dictionary:
	for p: Vector2i in shape:
		grid[(r + p.y) * SIZE + (c + p.x)] = color
	var steps := []
	var all_cleared: Array[Vector2i] = []
	var total_lines := 0
	var line_points := 0
	var cascade := 0
	while true:
		var full: Array = _full_lines()
		var rows: Array[int] = full[0]
		var cols: Array[int] = full[1]
		var n := rows.size() + cols.size()
		if n == 0:
			break
		var cleared: Array[Vector2i] = []
		var seen := {}
		for y in rows:
			for x in SIZE:
				var k := Vector2i(x, y)
				if not seen.has(k):
					seen[k] = true
					cleared.append(k)
		for x in cols:
			for y in ROWS:
				var k := Vector2i(x, y)
				if not seen.has(k):
					seen[k] = true
					cleared.append(k)
		for k in cleared:
			grid[k.y * SIZE + k.x] = -1
		all_cleared.append_array(cleared)
		total_lines += n
		# 1 línea = 80, 2 = 320, 3 = 720…; cada cascada suma 50 % más
		line_points += int(80 * n * n * (1.0 + 0.5 * cascade))
		cascade += 1
		var moves := apply_gravity()
		steps.append({"rows": rows, "cols": cols, "cleared": cleared, "moves": moves})
		if moves.is_empty():
			break
	var points := shape.size()
	if total_lines > 0:
		streak += 1
		# la racha suma 20 % por jugada seguida que limpia
		points += int(line_points * (1.0 + 0.2 * (streak - 1)))
	else:
		streak = 0
	if is_empty():
		points += 300  # tablero limpio
	score += points
	var first_rows: Array = steps[0].rows if steps.size() > 0 else []
	var first_cols: Array = steps[0].cols if steps.size() > 0 else []
	return {"rows": first_rows, "cols": first_cols, "cleared": all_cleared, "points": points,
		"streak": streak, "lines": total_lines, "steps": steps, "cascades": steps.size()}


## Celdas ya ocupadas que se limpiarían si la pieza se colocara ahí.
func preview_clear(shape: Array, c: int, r: int) -> Array[Vector2i]:
	var g := grid.duplicate()
	for p: Vector2i in shape:
		g[(r + p.y) * SIZE + (c + p.x)] = 99
	var out: Array[Vector2i] = []
	for y in ROWS:
		var full := true
		for x in SIZE:
			if g[y * SIZE + x] == -1:
				full = false
				break
		if full:
			for x in SIZE:
				out.append(Vector2i(x, y))
	for x in SIZE:
		var full := true
		for y in ROWS:
			if g[y * SIZE + x] == -1:
				full = false
				break
		if full:
			for y in ROWS:
				out.append(Vector2i(x, y))
	return out


func is_empty() -> bool:
	for v in grid:
		if v != -1:
			return false
	return true


## Tres piezas al azar; se intenta que al menos una quepa en el tablero.
func random_set(rng: RandomNumberGenerator) -> Array:
	var best: Array = []
	for attempt in 30:
		var set_ := []
		for i in 3:
			set_.append(SHAPES[rng.randi_range(0, SHAPES.size() - 1)])
		best = set_
		for s in set_:
			if fits_any_rotation(s):
				return set_
	return best


## true si ninguna de las piezas disponibles cabe, ni siquiera girándola.
func is_game_over(pieces: Array) -> bool:
	for s in pieces:
		if s != null and fits_any_rotation(s):
			return false
	return true
