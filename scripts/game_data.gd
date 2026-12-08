extends Node
## Datos globales (autoload "GameData"): récords, estadísticas, logros, opciones,
## sonido de clic y transición suave entre escenas.
## Todo se guarda en user://tuanis_save.cfg (funciona sin internet).

const SAVE_PATH := "user://tuanis_save.cfg"
const Achievements = preload("res://scripts/achievements_data.gd")
const Synth = preload("res://scripts/synth.gd")

var best_blocks := 0          # mejor puntuación en modo Bloques
var best_rhythm := 0          # mejor porcentaje alcanzado en modo Ritmo (0-100)
var rhythm_attempts := 0      # intentos totales en modo Ritmo
var rhythm_completed := false # si ya terminó el nivel de Ritmo
var sound_on := true
## Estadísticas para los logros
var stats := {"blocks_games": 0, "lines": 0, "best_combo": 0, "cascades": 0}
## Logros ya anunciados al jugador (para avisar solo una vez)
var announced: Array = []

var _music_cache: AudioStreamWAV = null
var _click: AudioStreamPlayer
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _loading: Label
var _changing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_data()
	_apply_sound()
	_build_fade()
	_click = AudioStreamPlayer.new()
	_click.stream = Synth.tone(620, 880, 0.05, "tri", 0.3)
	add_child(_click)
	# Solo para pruebas: TUANIS_SHOT=ruta.png guarda una captura y cierra el juego.
	if OS.has_environment("TUANIS_SHOT"):
		_take_shot.call_deferred(OS.get_environment("TUANIS_SHOT"), int(OS.get_environment("TUANIS_SHOT_FRAMES")) if OS.has_environment("TUANIS_SHOT_FRAMES") else 120)


func _take_shot(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


# ------------------------------------------------------------------ Guardado

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_blocks = cfg.get_value("records", "best_blocks", 0)
	best_rhythm = cfg.get_value("records", "best_rhythm", 0)
	rhythm_attempts = cfg.get_value("records", "rhythm_attempts", 0)
	rhythm_completed = cfg.get_value("records", "rhythm_completed", false)
	sound_on = cfg.get_value("options", "sound_on", true)
	var st: Dictionary = cfg.get_value("stats", "values", {})
	for k in stats.keys():
		stats[k] = st.get(k, stats[k])
	announced = cfg.get_value("stats", "announced", [])


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_blocks", best_blocks)
	cfg.set_value("records", "best_rhythm", best_rhythm)
	cfg.set_value("records", "rhythm_attempts", rhythm_attempts)
	cfg.set_value("records", "rhythm_completed", rhythm_completed)
	cfg.set_value("options", "sound_on", sound_on)
	cfg.set_value("stats", "values", stats)
	cfg.set_value("stats", "announced", announced)
	cfg.save(SAVE_PATH)


## Borra récords, estadísticas y logros (desde Configuración). El sonido se mantiene.
func reset_progress() -> void:
	best_blocks = 0
	best_rhythm = 0
	rhythm_attempts = 0
	rhythm_completed = false
	stats = {"blocks_games": 0, "lines": 0, "best_combo": 0, "cascades": 0}
	announced = []
	save_data()


# ------------------------------------------------------------------ Récords

## Devuelve true si la puntuación es un récord nuevo.
func submit_blocks(score: int) -> bool:
	stats.blocks_games += 1
	var record := score > best_blocks
	if record:
		best_blocks = score
	save_data()
	return record


## Devuelve true si el porcentaje es un récord nuevo.
func submit_rhythm(percent: int, completed: bool) -> bool:
	var is_record := percent > best_rhythm
	best_rhythm = maxi(best_rhythm, percent)
	if completed:
		rhythm_completed = true
	save_data()
	return is_record


func add_attempt() -> void:
	rhythm_attempts += 1


## Cuenta una jugada de Bloques que limpió líneas (para los logros).
func record_blocks_move(lines: int, cascades: int) -> void:
	if lines <= 0:
		return
	stats.lines += lines
	stats.best_combo = maxi(stats.best_combo, lines)
	if cascades >= 2:
		stats.cascades += 1
	save_data()


# ------------------------------------------------------------------ Logros

func achievement_data() -> Dictionary:
	return {"best_blocks": best_blocks, "best_rhythm": best_rhythm,
		"rhythm_completed": rhythm_completed, "rhythm_attempts": rhythm_attempts, "stats": stats}


## Logros recién desbloqueados que aún no se anunciaron (devuelve sus títulos).
func pop_new_achievements() -> Array:
	var out := []
	for id in Achievements.unlocked_ids(achievement_data()):
		if not announced.has(id):
			announced.append(id)
			out.append(Achievements.title_of(id))
	if not out.is_empty():
		save_data()
	return out


# ------------------------------------------------------------------ Pantalla

## Márgenes seguros (barra de estado arriba, barra de gestos abajo) en píxeles
## del lienzo: x = arriba, y = abajo. Solo en teléfonos; en web y PC es 0.
func safe_insets() -> Vector2:
	if not OS.get_name() in ["Android", "iOS"]:
		return Vector2.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 0 or safe.size.y <= 0:
		return Vector2.ZERO
	var k := get_viewport().get_visible_rect().size.y / float(win.y)
	return Vector2(safe.position.y * k, maxf(0.0, (win.y - safe.end.y) * k))


## Vibración corta en el teléfono (no hace nada en web ni PC).
func vibrate(ms := 25) -> void:
	if OS.get_name() in ["Android", "iOS"]:
		Input.vibrate_handheld(ms)


# ------------------------------------------------------------------ Sonido

## Gira la pantalla solo en teléfonos (en la web y en la computadora no se puede).
func set_orientation(landscape: bool) -> void:
	if OS.get_name() in ["Android", "iOS"]:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE if landscape else DisplayServer.SCREEN_PORTRAIT)


func toggle_sound() -> void:
	sound_on = not sound_on
	_apply_sound()
	save_data()


func _apply_sound() -> void:
	AudioServer.set_bus_mute(0, not sound_on)


func click() -> void:
	if _click != null:
		_click.play()


## La música del modo Ritmo se genera una sola vez por sesión.
func get_music() -> AudioStreamWAV:
	if _music_cache == null:
		_music_cache = Synth.make_music_loop()
	return _music_cache


# ------------------------------------------------------------------ Transiciones

func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.03, 0.08, 0.2, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	_loading = Label.new()
	_loading.text = "Cargando…"
	_loading.add_theme_font_size_override("font_size", 40)
	_loading.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	_loading.set_anchors_preset(Control.PRESET_CENTER)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_loading.grow_vertical = Control.GROW_DIRECTION_BOTH
	_loading.modulate.a = 0.0
	_fade_layer.add_child(_loading)


## Cambia de escena con un fundido suave. Si la escena no existe, avisa y no hace nada.
func change_scene(path: String) -> void:
	if _changing:
		return
	if not ResourceLoader.exists(path):
		push_error("No existe la escena: " + path)
		return
	_changing = true
	get_tree().paused = false
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	tw.tween_property(_loading, "modulate:a", 1.0, 0.25)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(_fade, "color:a", 0.0, 0.3)
	tw2.tween_property(_loading, "modulate:a", 0.0, 0.2)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_changing = false


func reload_scene() -> void:
	var cur := get_tree().current_scene
	if cur != null:
		change_scene(cur.scene_file_path)
