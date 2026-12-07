extends RefCounted
## Física pura del modo Ritmo (sin gráficos), igual en el juego y en las pruebas.
##
## El nivel es una cuadrícula de columnas de 1 unidad. Tres filas de texto:
##   row2: objetos a altura 2 · row1: altura 1 · row0: sobre el suelo
## Símbolos: "." vacío · "#" bloque sólido · "^" púa · "_" (solo row0) hueco sin suelo
## Tuanis avanza solo hacia +X; el jugador solo decide cuándo saltar.

const SPEED := 8.6        # unidades por segundo (≈ 4 columnas por tiempo a 128 BPM)
const GRAVITY := 46.0
const JUMP_V := 13.8
const HALF_W := 0.4
const HEIGHT := 0.8
const START_X := 2.0

var rows: Array[String] = ["", "", ""]
var length := 0

var x := START_X
var y := 0.0
var vy := 0.0
var grounded := true
var dead := false
var finished := false
var just_landed := false
var just_jumped := false


func setup(level_rows: Array) -> void:
	rows = [level_rows[0], level_rows[1], level_rows[2]]
	length = rows[0].length()
	reset()


func reset() -> void:
	x = START_X
	y = 0.0
	vy = 0.0
	grounded = true
	dead = false
	finished = false


func copy_state() -> Array:
	return [x, y, vy, grounded, dead, finished]


func set_state(s: Array) -> void:
	x = s[0]; y = s[1]; vy = s[2]; grounded = s[3]; dead = s[4]; finished = s[5]


func char_at(i: int, level: int) -> String:
	if i < 0 or i >= length:
		return "."
	return rows[level][i]


func has_floor(i: int) -> bool:
	if i >= length + 10:
		return false
	return char_at(i, 0) != "_"


func progress() -> float:
	return clampf((x - START_X) / float(length - START_X), 0.0, 1.0)


func step(dt: float, want_jump: bool) -> void:
	if dead or finished:
		return
	just_landed = false
	just_jumped = false
	if grounded and want_jump:
		vy = JUMP_V
		grounded = false
		just_jumped = true
	var was_grounded := grounded
	vy -= GRAVITY * dt
	var prev_y := y
	x += SPEED * dt
	y += vy * dt
	grounded = false

	var i0 := int(floor(x - HALF_W))
	var i1 := int(floor(x + HALF_W - 0.0001))
	var probe := 0.03 if vy <= 0.0 else 0.0
	for i in range(i0, i1 + 1):
		var boxes: Array[float] = []   # pares (abajo, arriba)
		if has_floor(i):
			boxes.append_array([-1.0, 0.0])
		for lv in 3:
			if char_at(i, lv) == "#":
				boxes.append_array([float(lv), float(lv + 1)])
		var b := 0
		while b < boxes.size():
			var bottom := boxes[b]
			var top := boxes[b + 1]
			b += 2
			if y - probe < top and y + HEIGHT > bottom:
				if prev_y >= top - 0.06 and vy <= 0.0:
					y = top
					vy = 0.0
					grounded = true
				else:
					dead = true
					return
		# Púas: caja pequeña en el centro de la columna
		for lv in 3:
			if char_at(i, lv) == "^":
				var sx0 := i + 0.3
				var sx1 := i + 0.7
				if x + HALF_W > sx0 and x - HALF_W < sx1 and y < lv + 0.45 and y + HEIGHT > lv:
					dead = true
					return
	if grounded and not was_grounded:
		just_landed = true
	if y < -4.0:
		dead = true
	if x > length + 1.0:
		finished = true
