extends RefCounted
## Logros y estrellas de Lalito (lógica pura, sin gráficos, para poder probarla).
## Los logros se calculan a partir de los récords y las estadísticas guardadas,
## así no hace falta guardar cada logro por separado.

const LIST := [
	{"id": "primer_paso", "title": "Primer paso", "desc": "Juega una partida de Bloques"},
	{"id": "primera_linea", "title": "Primera línea", "desc": "Limpia una fila o columna"},
	{"id": "combo_doble", "title": "Combo doble", "desc": "Limpia 2 líneas en una jugada"},
	{"id": "cascada", "title": "Cascada", "desc": "Haz que una caída limpie otra línea"},
	{"id": "constructor", "title": "Constructor", "desc": "Logra 1000 puntos en Bloques"},
	{"id": "maestro", "title": "Maestro de bloques", "desc": "Logra 5000 puntos en Bloques"},
	{"id": "primer_salto", "title": "Primer salto", "desc": "Juega un intento de Ritmo"},
	{"id": "medio_camino", "title": "A medio camino", "desc": "Llega al 50 % en Ritmo"},
	{"id": "meta", "title": "¡Meta!", "desc": "Completa el nivel de Ritmo"},
	{"id": "perseverante", "title": "Perseverante", "desc": "Haz 25 intentos en Ritmo"},
]

## Puntos de Bloques y porcentaje de Ritmo para ganar 1, 2 y 3 estrellas.
const BLOCK_STARS := [500, 2000, 5000]
const RHYTHM_STARS := [33, 66, 100]


## d = {best_blocks, best_rhythm, rhythm_completed, rhythm_attempts, stats{...}}
static func is_unlocked(id: String, d: Dictionary) -> bool:
	var st: Dictionary = d.get("stats", {})
	match id:
		"primer_paso": return st.get("blocks_games", 0) >= 1
		"primera_linea": return st.get("lines", 0) >= 1
		"combo_doble": return st.get("best_combo", 0) >= 2
		"cascada": return st.get("cascades", 0) >= 1
		"constructor": return d.get("best_blocks", 0) >= 1000
		"maestro": return d.get("best_blocks", 0) >= 5000
		"primer_salto": return d.get("rhythm_attempts", 0) >= 1
		"medio_camino": return d.get("best_rhythm", 0) >= 50
		"meta": return d.get("rhythm_completed", false)
		"perseverante": return d.get("rhythm_attempts", 0) >= 25
	return false


static func unlocked_ids(d: Dictionary) -> Array:
	var out := []
	for a in LIST:
		if is_unlocked(a.id, d):
			out.append(a.id)
	return out


static func stars(value: int, thresholds: Array) -> int:
	var n := 0
	for t in thresholds:
		if value >= t:
			n += 1
	return n


static func block_stars(d: Dictionary) -> int:
	return stars(d.get("best_blocks", 0), BLOCK_STARS)


static func rhythm_stars(d: Dictionary) -> int:
	return stars(d.get("best_rhythm", 0), RHYTHM_STARS)


## Progreso general de 0 a 100: logros + estrellas.
static func progress(d: Dictionary) -> int:
	var total := LIST.size() + BLOCK_STARS.size() + RHYTHM_STARS.size()
	var got := unlocked_ids(d).size() + block_stars(d) + rhythm_stars(d)
	return int(round(100.0 * got / total))


static func title_of(id: String) -> String:
	for a in LIST:
		if a.id == id:
			return a.title
	return id
