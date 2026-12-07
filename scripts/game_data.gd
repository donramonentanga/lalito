extends Node
## Datos globales (autoload "GameData"): récords, intentos y opciones.
## Se guardan en user://tuanis_save.cfg

const SAVE_PATH := "user://tuanis_save.cfg"

var best_blocks := 0          # mejor puntuación en modo Bloques
var best_rhythm := 0          # mejor porcentaje alcanzado en modo Ritmo (0-100)
var rhythm_attempts := 0      # intentos totales en modo Ritmo
var rhythm_completed := false # si ya terminó el nivel de Ritmo
var sound_on := true

var _music_cache: AudioStreamWAV = null


func _ready() -> void:
	load_data()
	_apply_sound()
	# Solo para pruebas: TUANIS_SHOT=ruta.png guarda una captura y cierra el juego.
	if OS.has_environment("TUANIS_SHOT"):
		_take_shot.call_deferred(OS.get_environment("TUANIS_SHOT"), int(OS.get_environment("TUANIS_SHOT_FRAMES")) if OS.has_environment("TUANIS_SHOT_FRAMES") else 120)


func _take_shot(path: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	best_blocks = cfg.get_value("records", "best_blocks", 0)
	best_rhythm = cfg.get_value("records", "best_rhythm", 0)
	rhythm_attempts = cfg.get_value("records", "rhythm_attempts", 0)
	rhythm_completed = cfg.get_value("records", "rhythm_completed", false)
	sound_on = cfg.get_value("options", "sound_on", true)


func save_data() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_blocks", best_blocks)
	cfg.set_value("records", "best_rhythm", best_rhythm)
	cfg.set_value("records", "rhythm_attempts", rhythm_attempts)
	cfg.set_value("records", "rhythm_completed", rhythm_completed)
	cfg.set_value("options", "sound_on", sound_on)
	cfg.save(SAVE_PATH)


## Devuelve true si la puntuación es un récord nuevo.
func submit_blocks(score: int) -> bool:
	if score > best_blocks:
		best_blocks = score
		save_data()
		return true
	return false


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


## La música del modo Ritmo se genera una sola vez por sesión.
func get_music() -> AudioStreamWAV:
	if _music_cache == null:
		_music_cache = preload("res://scripts/synth.gd").make_music_loop()
	return _music_cache
