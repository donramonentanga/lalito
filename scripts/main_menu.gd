extends Control
## Menú principal de Lalito: paisaje en 3D, título, tarjetas grandes de cada modo
## con íconos 3D y récords, logros, sonido y configuración.

const Mk = preload("res://scripts/mk.gd")
const Abuelo = preload("res://scripts/abuelo.gd")
const Jungle = preload("res://scripts/jungle.gd")
const Critters = preload("res://scripts/critters.gd")
const Icons = preload("res://scripts/ui_icons.gd")
const Neon = preload("res://scripts/neon.gd")

const BLOCKS_SCENE := "res://scenes/blocks.tscn"
const RHYTHM_SCENE := "res://scenes/rhythm.tscn"
const ACHIEVEMENTS_SCENE := "res://scenes/achievements.tscn"
const ORANGE := Color("#FF941F")
const BLUE := Color("#2875F5")
const WOOD := Color("#8A5A24")
const VERSION := "0.2"

var _tuanis
var _time := 0.0
var _sound_icon
var _bg_cam: Camera3D
var _gap: Control
var _clouds: Array[Node3D] = []
var _toast: Label
var _bold: FontVariation
var _spinners: Array[Node3D] = []      # piezas 3D de los íconos que giran
var _bobbers: Array[Node3D] = []       # notas 3D que flotan
var _wave_t := 2.8                     # segundos de saludo al abrir
var _busy := false                     # true mientras se abre un modo
var _settings: Control
var _settings_sound: Button
var _reset_btn: Button
var _reset_armed := false


func _ready() -> void:
	GameData.set_orientation(false)
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 1.1
	var inset := _safe_insets()

	# Fondo: paisaje de selva en 3D con Lalito saludando
	var bgc := SubViewportContainer.new()
	bgc.stretch = true
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bgc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	bgc.add_child(sv)
	_build_landscape(sv)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	margin.add_theme_constant_override("margin_top", int(34 + inset.x))
	margin.add_theme_constant_override("margin_bottom", int(30 + inset.y))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# Encabezado: título y cinta con el lema
	var title := Label.new()
	title.text = "LALITO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _bold)
	title.add_theme_font_size_override("font_size", 112)
	title.add_theme_color_override("font_color", Color("#FFD84D"))
	title.add_theme_color_override("font_outline_color", Color("#164A80"))
	title.add_theme_constant_override("outline_size", 24)
	title.add_theme_color_override("font_shadow_color", Color(0.05, 0.15, 0.3, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 4)
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var ribbon := PanelContainer.new()
	ribbon.add_theme_stylebox_override("panel", _box(Color("#3FA535"), 22, 4, Color("#1F6B1A")))
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(_text("¡Un mundo de diversión te espera!", 30, Color.WHITE, Color("#1F6B1A"), 8))
	col.add_child(_centered(ribbon))

	# Espacio libre: ahí se ve Lalito, que está en el paisaje del fondo
	var gap := Control.new()
	_gap = gap
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.custom_minimum_size = Vector2(0, 250)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	# Tarjetas de los modos
	var b_info := _record_pill("Récord: %d" % GameData.best_blocks, -1)
	col.add_child(_mode_card("BLOQUES", "Piensa, combina y gana", ORANGE, _icon_blocks(), b_info, BLOCKS_SCENE, "cheer"))
	var r_text := "¡Completado!" if GameData.rhythm_completed else "Avance: %d %%" % GameData.best_rhythm
	var r_info := _record_pill(r_text, GameData.best_rhythm)
	col.add_child(_mode_card("RITMO", "Salta al ritmo de la música", BLUE, _icon_rhythm(), r_info, RHYTHM_SCENE, "dance"))

	# Trofeos y logros
	var logros := Button.new()
	logros.custom_minimum_size = Vector2(0, 100)
	_style_button(logros, WOOD, 30)
	var lrow := HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override("separation", 16)
	lrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	lrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lrow.add_child(Icons.Icon.new("trophy", Color.WHITE, Vector2(62, 62)))
	var got := GameData.Achievements.unlocked_ids(GameData.achievement_data()).size()
	lrow.add_child(_text("Tus aventuras y logros  %d/%d" % [got, GameData.Achievements.LIST.size()], 34, Color.WHITE, WOOD.darkened(0.5), 8))
	logros.add_child(lrow)
	_add_press_feedback(logros)
	logros.pressed.connect(func():
		if _busy:
			return
		GameData.click()
		_busy = true
		GameData.change_scene(ACHIEVEMENTS_SCENE))
	col.add_child(logros)

	# Botones redondos arriba: configuración (izquierda) y sonido (derecha)
	var cfg := _round_button("gear", BLUE, true, inset.x)
	cfg.pressed.connect(func():
		GameData.click()
		_open_settings(true))
	var snd := _round_button("speaker", BLUE, false, inset.x)
	_sound_icon = snd.get_child(0)
	snd.pressed.connect(func():
		GameData.toggle_sound()
		GameData.click()
		_update_sound())
	_update_sound()

	# Aviso flotante
	_toast = _text("", 30, Color.WHITE, Color(0.1, 0.1, 0.2), 10)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 330 + inset.x
	_toast.offset_left = -330
	_toast.offset_right = 330
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_theme_stylebox_override("normal", _box(Color(0.1, 0.2, 0.45, 0.9), 24, 3, Color(1, 0.85, 0.3)))
	_toast.modulate.a = 0.0
	add_child(_toast)

	_build_settings()


## Márgenes seguros (barra de estado y barra de gestos) en píxeles del lienzo.
## x = arriba, y = abajo. Solo en teléfonos; en la web y la computadora es 0.
func _safe_insets() -> Vector2:
	if not OS.get_name() in ["Android", "iOS"]:
		return Vector2.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 0 or safe.size.y <= 0:
		return Vector2.ZERO
	var k := get_viewport().get_visible_rect().size.y / float(win.y)
	var top := safe.position.y * k
	var bottom := maxf(0.0, (win.y - safe.end.y) * k)
	return Vector2(top, bottom)


func _round_button(icon: String, color: Color, left: bool, top_inset: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(92, 92)
	if left:
		b.set_anchors_preset(Control.PRESET_TOP_LEFT)
		b.offset_left = 24
		b.offset_right = 116
	else:
		b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		b.offset_left = -116
		b.offset_right = -24
	b.offset_top = 24 + top_inset
	b.offset_bottom = 116 + top_inset
	_style_button(b, color, 46)
	var ic := Icons.Icon.new(icon, Color.WHITE, Vector2(60, 60))
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 16
	ic.offset_top = 14
	ic.offset_right = -16
	ic.offset_bottom = -18
	b.add_child(ic)
	_add_press_feedback(b)
	add_child(b)
	return b


## Tarjeta grande de un modo: ícono 3D, nombre, frase, récord y botón JUGAR.
func _mode_card(title: String, subtitle: String, color: Color, icon: Control, info: Control, scene: String, anim: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 196)
	_style_button(b, color, 44)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 18
	row.offset_right = -20
	row.offset_top = 10
	row.offset_bottom = -20
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(icon)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 2)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mid)
	var t := _text(title, 60, Color.WHITE, color.darkened(0.55), 14)
	t.add_theme_font_override("font", _bold)
	mid.add_child(t)
	mid.add_child(_text(subtitle, 24, Color(1, 1, 1, 0.95), color.darkened(0.5), 6))
	mid.add_child(_centered(info))
	# Botón JUGAR bien visible
	var play := VBoxContainer.new()
	play.alignment = BoxContainer.ALIGNMENT_CENTER
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(_centered(Icons.Icon.new("play", color, Vector2(86, 86))))
	play.add_child(_text("JUGAR", 24, Color.WHITE, color.darkened(0.55), 6))
	row.add_child(play)
	_add_press_feedback(b)
	b.pressed.connect(_open_mode.bind(b, scene, anim))
	return b


## Insignia con estrella y texto; si progress >= 0 muestra además una barra de avance.
func _record_pill(text: String, progress: int) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _box(Color(0.3, 0.17, 0.06, 0.7), 20, 0, Color.TRANSPARENT))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var prow := HBoxContainer.new()
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	prow.add_theme_constant_override("separation", 8)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(Icons.Icon.new("star", Color.WHITE, Vector2(32, 32)))
	prow.add_child(_text(text, 25, Color.WHITE, Color(0, 0, 0, 0.6), 4))
	if progress >= 0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(110, 20)
		bar.show_percentage = false
		bar.value = progress
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0.35)
		bg.set_corner_radius_all(10)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color(1.0, 0.82, 0.15)
		fg.set_corner_radius_all(10)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prow.add_child(bar)
	pill.add_child(prow)
	return pill


# ------------------------------------------------------------------ Íconos 3D

## Mini escena 3D dentro de la tarjeta (se ve igual en todos los teléfonos).
func _mini_viewport() -> Array:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(150, 150)
	svc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	svc.add_child(sv)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	sv.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 35
	sv.add_child(cam)
	cam.position = Vector3(0, 2.6, 4.2)
	cam.look_at_from_position(cam.position, Vector3(0, 0.3, 0))
	return [svc, sv]


func _block(color: Color, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Neon.block_mesh(color)
	mi.material_override = mat
	mi.scale = Vector3(1, 2.1, 1)   # el bloque biselado es plano: se estira para que sea un cubo
	mi.position = pos
	return mi


func _icon_blocks() -> Control:
	var pair := _mini_viewport()
	var sv: SubViewport = pair[1]
	var mat := Neon._vc_material(Color.WHITE)
	var group := Node3D.new()
	sv.add_child(group)
	group.add_child(_block(Neon.PALETTE[5], Vector3(-0.5, 0, 0.5), mat))
	group.add_child(_block(Neon.PALETTE[3], Vector3(0.5, 0, 0.5), mat))
	group.add_child(_block(Neon.PALETTE[0], Vector3(-0.5, 0, -0.5), mat))
	group.add_child(_block(Neon.PALETTE[2], Vector3(0, 0.93, 0), mat))
	_spinners.append(group)
	return pair[0]


func _icon_rhythm() -> Control:
	var pair := _mini_viewport()
	var sv: SubViewport = pair[1]
	var mat := Neon._vc_material(Color.WHITE)
	var p1 := _block(Color(0.8, 0.35, 0.95), Vector3(-0.6, -0.3, 0.3), mat)
	p1.scale = Vector3(1.0, 0.8, 1.0)
	sv.add_child(p1)
	var p2 := _block(Color(0.3, 0.85, 0.95), Vector3(0.6, 0.2, -0.2), mat)
	p2.scale = Vector3(1.0, 0.8, 1.0)
	sv.add_child(p2)
	var gold := Color(1.0, 0.82, 0.15)
	for k in 2:
		var note := Node3D.new()
		note.position = Vector3(-0.55 + k * 1.15, 0.75 + k * 0.45, 0.4)
		note.add_child(Mk.sphere(0.2, gold, Vector3.ZERO, 0.3))
		note.add_child(Mk.cylinder(0.04, 0.04, 0.75, gold, Vector3(0.17, 0.38, 0)))
		note.add_child(Mk.box(Vector3(0.28, 0.08, 0.06), gold, Vector3(0.3, 0.7, 0)))
		note.get_child(0).scale = Vector3(1.2, 0.85, 0.85)
		sv.add_child(note)
		_bobbers.append(note)
	return pair[0]


# ------------------------------------------------------------------ Interacción

## Al tocar: la tarjeta se encoge un poco; al soltar, rebota.
func _add_press_feedback(b: Control) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	if b is BaseButton:
		(b as BaseButton).button_down.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
		(b as BaseButton).button_up.connect(func():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Abre un modo: chispas, Lalito reacciona y luego cambia de escena con fundido.
func _open_mode(card: Control, scene: String, anim: String) -> void:
	if _busy:
		return
	_busy = true
	GameData.click()
	_sparkles(card)
	if anim == "cheer":
		_tuanis.play("idle")
		_tuanis.cheer()
	else:
		_tuanis.play("dance")
	await get_tree().create_timer(0.75).timeout
	GameData.change_scene(scene)


func _sparkles(card: Control) -> void:
	var p := CPUParticles2D.new()
	p.position = card.size * 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 36
	p.lifetime = 0.7
	p.spread = 180.0
	p.initial_velocity_min = 260.0
	p.initial_velocity_max = 520.0
	p.gravity = Vector2(0, 700)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 12.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.95, 0.4))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.emitting = true
	card.add_child(p)


# ------------------------------------------------------------------ Configuración

func _build_settings() -> void:
	_settings = Control.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	add_child(_settings)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.15, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.add_child(cc)
	var panel := PanelContainer.new()
	var sb := _box(Color(0.06, 0.2, 0.5, 0.97), 36, 5, Color(1, 0.85, 0.3))
	sb.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(560, 0)
	cc.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var t := _text("Configuración", 54, Color("#FFD84D"), Color("#164A80"), 14)
	t.add_theme_font_override("font", _bold)
	box.add_child(t)
	_settings_sound = Button.new()
	_settings_sound.custom_minimum_size = Vector2(0, 96)
	_settings_sound.add_theme_font_size_override("font_size", 34)
	_style_button(_settings_sound, Color("#3FA535"), 30)
	_settings_sound.pressed.connect(func():
		GameData.toggle_sound()
		GameData.click()
		_update_sound())
	box.add_child(_settings_sound)
	_reset_btn = Button.new()
	_reset_btn.custom_minimum_size = Vector2(0, 96)
	_reset_btn.add_theme_font_size_override("font_size", 30)
	_style_button(_reset_btn, Color("#C0392B"), 30)
	_reset_btn.text = "Borrar récords y logros"
	_reset_btn.pressed.connect(_on_reset)
	box.add_child(_reset_btn)
	box.add_child(_text("Lalito · versión %s\nFunciona sin internet.\nContacto: mauricioarro@gmail.com" % VERSION, 24, Color(1, 1, 1, 0.9), Color(0, 0, 0, 0.5), 4))
	var close := Button.new()
	close.text = "Cerrar"
	close.custom_minimum_size = Vector2(0, 96)
	close.add_theme_font_size_override("font_size", 34)
	_style_button(close, ORANGE, 30)
	close.pressed.connect(func():
		GameData.click()
		_open_settings(false))
	box.add_child(close)
	for btn in [_settings_sound, _reset_btn, close]:
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			btn.add_theme_color_override(c, Color.WHITE)
		_add_press_feedback(btn)


func _open_settings(show: bool) -> void:
	_reset_armed = false
	_reset_btn.text = "Borrar récords y logros"
	_update_sound()
	_settings.visible = show
	if show:
		_settings.modulate.a = 0.0
		var tw := _settings.create_tween()
		tw.tween_property(_settings, "modulate:a", 1.0, 0.15)


## Pide confirmación con un segundo toque antes de borrar.
func _on_reset() -> void:
	GameData.click()
	if not _reset_armed:
		_reset_armed = true
		_reset_btn.text = "¿Seguro? Toca otra vez"
		return
	GameData.reset_progress()
	_open_settings(false)
	GameData.change_scene("res://scenes/main_menu.tscn")


# ------------------------------------------------------------------ Estilos

## Estilo de botón: redondeado, borde claro, borde de abajo oscuro y sombra.
func _style_button(b: Button, color: Color, radius: int) -> void:
	var normal := _box(color, radius, 5, color.lightened(0.45))
	normal.border_width_bottom = 12
	normal.border_color = color.darkened(0.3)
	normal.shadow_color = Color(0, 0, 0, 0.3)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 5)
	var hover := normal.duplicate()
	hover.bg_color = color.lightened(0.1)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.1)
	pressed.border_width_bottom = 5
	pressed.shadow_size = 1
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _box(color: Color, radius: int, border: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_border_width_all(border)
	sb.border_color = border_color
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	return sb


func _text(t: String, size: int, color: Color, outline_color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline_color)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _show_toast(msg: String) -> void:
	_toast.text = msg
	var tw := _toast.create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.8)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _build_landscape(sv: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.52, 0.95)
	sm.sky_horizon_color = Color(0.75, 0.9, 1.0)
	sm.ground_horizon_color = Color(0.75, 0.9, 1.0)
	sm.ground_bottom_color = Color(0.3, 0.55, 0.25)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.8, 0.95)
	env.ambient_light_energy = 0.3
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.78, 0.92)
	env.fog_density = 0.004
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 25, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.shadow_blur = 1.5
	sv.add_child(sun)
	# Luz suave de frente para que la cara de Lalito no quede en sombra
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 0, 0)
	fill.light_energy = 0.45
	sv.add_child(fill)
	var cam := Camera3D.new()
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 58
	sv.add_child(cam)
	cam.position = Vector3(0, 1.2, 7.5)
	cam.look_at_from_position(cam.position, Vector3(0, -2.6, 0))
	_bg_cam = cam

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var floor_y := -1.05
	# Pasto, río y orillas
	sv.add_child(Mk.box(Vector3(80, 0.2, 60), Color(0.28, 0.58, 0.2), Vector3(0, floor_y - 0.1, -10)))
	sv.add_child(Mk.box(Vector3(80, 0.05, 3.0), Color(0.3, 0.7, 0.9), Vector3(0, floor_y + 0.02, -5.5)))
	# Árboles alrededor (sin tapar a Lalito)
	for x in [-8.5, -7.0, -2.2, 3.2, 6.2, 7.6]:
		var z := rng.randf_range(-2.5, -9.0)
		var pick := rng.randi_range(0, 3)
		var p := Vector3(x + rng.randf_range(-0.4, 0.4), floor_y, z)
		if pick == 0:
			sv.add_child(Jungle.flat_tree(p, rng))
		elif pick == 1:
			sv.add_child(Mk.palm(p, rng.randf_range(3.4, 4.6), rng.randf_range(-0.2, 0.2)))
		else:
			sv.add_child(Jungle.round_tree(p, rng))
	for x in [-9.0, -7.5, -1.5, 1.8, 8.5, 10.0]:
		sv.add_child(Jungle.round_tree(Vector3(x, floor_y, rng.randf_range(-12, -18)), rng))
	# Arbustos, flores y piedras al frente
	for x in [-3.4, -2.2, 2.3, 3.5, -4.2, 4.3]:
		sv.add_child(Jungle.bush(Vector3(x, floor_y, rng.randf_range(-1.2, 1.2)), rng))
	for x in [-1.6, -1.1, 1.2, 1.7, -2.8, 2.9]:
		sv.add_child(Jungle.flower(Vector3(x, floor_y, rng.randf_range(0.2, 1.4)), rng))
	sv.add_child(Jungle.rock(Vector3(2.6, floor_y + 0.1, 1.8), rng))
	# Cascada, montañas y nubes
	sv.add_child(Jungle.waterfall(Vector3(-5.0, floor_y, -16), 7.0))
	for i in 7:
		var x := -30.0 + i * 10.0
		sv.add_child(Jungle.mountain(Vector3(x, floor_y, rng.randf_range(-40, -46)), rng.randf_range(12, 18), 0.2))
		sv.add_child(Jungle.mountain(Vector3(x + 5, floor_y, rng.randf_range(-58, -66)), rng.randf_range(18, 26), 0.6))
	for i in 5:
		var cl := Jungle.cloud(Vector3(-24.0 + i * 11.0, rng.randf_range(9, 13), rng.randf_range(-30, -36)), rng)
		sv.add_child(cl)
		_clouds.append(cl)
	# Bandada de pájaros cruzando el cielo
	for i in 4:
		var bird := Critters.Bird.new(Color(0.15, 0.15, 0.22), 1.6)
		bird.base_y = 4.6 + (i % 2) * 0.6
		bird.position = Vector3(-18.0 + i * 1.4, bird.base_y, -18.0 - i * 0.8)
		bird.speed = 2.2
		bird.x_min = -22.0
		bird.x_max = 22.0
		sv.add_child(bird)
	# Mariposas de colores cerca de las flores
	var colors := [Color(1.0, 0.6, 0.1), Color(0.3, 0.6, 1.0), Color(1.0, 0.85, 0.2), Color(0.9, 0.3, 0.7)]
	var spots := [Vector3(-2.4, floor_y + 0.9, 0.6), Vector3(2.5, floor_y + 1.0, 0.8), Vector3(-1.2, floor_y + 1.4, -1.5), Vector3(1.4, floor_y + 1.6, -2.0)]
	for i in 4:
		var bf := Critters.Butterfly.new(colors[i])
		bf.scale = Vector3.ONE * 2.3
		bf.center = spots[i]
		bf.radius = 0.8
		sv.add_child(bf)

	# Arcoíris al fondo
	var bands := [Color(0.95, 0.25, 0.25), Color(1.0, 0.6, 0.15), Color(1.0, 0.9, 0.25), Color(0.35, 0.8, 0.3), Color(0.3, 0.6, 1.0), Color(0.55, 0.35, 0.9)]
	for i in bands.size():
		var tor := TorusMesh.new()
		tor.inner_radius = 15.0 - i * 0.7
		tor.outer_radius = 15.7 - i * 0.7
		tor.rings = 64
		var arc := MeshInstance3D.new()
		arc.mesh = tor
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(bands[i].r, bands[i].g, bands[i].b, 0.55)
		arc.material_override = m
		arc.rotation.x = PI * 0.5
		arc.position = Vector3(3.0, floor_y - 2.0, -34.0)
		sv.add_child(arc)
	# Casita con techo rojo y cerca de madera
	var house := Node3D.new()
	house.position = Vector3(-4.4, floor_y, -7.0)
	house.rotation.y = 0.35
	sv.add_child(house)
	house.add_child(Mk.box(Vector3(2.6, 1.8, 2.1), Color(0.96, 0.9, 0.74), Vector3(0, 0.9, 0)))
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(3.1, 1.3, 2.5)
	var roof := Mk.mesh(roof_mesh, Color(0.86, 0.2, 0.15), Vector3(0, 2.45, 0))
	house.add_child(roof)
	house.add_child(Mk.box(Vector3(0.35, 0.9, 0.35), Color(0.6, 0.3, 0.2), Vector3(0.8, 2.9, -0.3)))
	house.add_child(Mk.box(Vector3(0.6, 1.0, 0.05), Color(0.5, 0.3, 0.15), Vector3(0, 0.5, 1.06)))
	for wx in [-0.85, 0.85]:
		house.add_child(Mk.box(Vector3(0.5, 0.45, 0.05), Color(0.6, 0.85, 1.0), Vector3(wx, 1.15, 1.06)))
	var wood := Color(0.62, 0.4, 0.22)
	for k in 9:
		sv.add_child(Mk.box(Vector3(0.12, 0.7, 0.12), wood, Vector3(-7.0 + k * 0.6, floor_y + 0.35, -4.3)))
	for yy in [0.25, 0.5]:
		sv.add_child(Mk.box(Vector3(5.0, 0.08, 0.06), wood, Vector3(-4.6, floor_y + yy, -4.3)))
	# Puente de madera sobre el río
	var bridge := Node3D.new()
	bridge.position = Vector3(4.6, floor_y, -5.5)
	sv.add_child(bridge)
	for k in 7:
		bridge.add_child(Mk.box(Vector3(1.6, 0.1, 0.45), wood.lightened(0.05 * (k % 2)), Vector3(0, 0.25 + sin(k / 6.0 * PI) * 0.25, -1.5 + k * 0.5)))
	for sx in [-0.8, 0.8]:
		bridge.add_child(Mk.box(Vector3(0.08, 0.08, 3.4), wood.darkened(0.2), Vector3(sx, 0.8, 0)))
		for k in 4:
			bridge.add_child(Mk.box(Vector3(0.1, 0.7, 0.1), wood.darkened(0.2), Vector3(sx, 0.45 + sin(k / 3.0 * PI) * 0.2, -1.5 + k * 1.0)))

	# Lalito, con un bloque y una púa como pistas de los dos modos
	_tuanis = Abuelo.new()
	_tuanis.scale = Vector3.ONE * 2.8
	_tuanis.position = Vector3(0, floor_y, 0)
	_tuanis.play("wave")
	sv.add_child(_tuanis)
	var block := Mk.box(Vector3(0.7, 0.7, 0.7), Color(0.92, 0.22, 0.22), Vector3(-1.9, floor_y + 0.35, 0.3))
	block.rotation.y = 0.5
	sv.add_child(block)
	sv.add_child(Mk.cylinder(0.0, 0.35, 0.8, Color(1.0, 0.78, 0.12), Vector3(1.9, floor_y + 0.4, 0.3)))


func _centered(c: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(c)
	return cc


func _update_sound() -> void:
	if _sound_icon != null:
		_sound_icon.muted = not GameData.sound_on
		_sound_icon.queue_redraw()
	if _settings_sound != null:
		_settings_sound.text = "Sonido: Sí" if GameData.sound_on else "Sonido: No"


func _process(delta: float) -> void:
	_time += delta
	if _tuanis != null:
		if not _busy:
			_tuanis.rotation.y = sin(_time * 0.8) * 0.3
			# Saluda al abrir y luego cada 10 segundos un momento
			if _wave_t > 0.0:
				_wave_t -= delta
				if _wave_t <= 0.0:
					_tuanis.play("idle")
			elif fmod(_time, 10.0) < delta:
				_wave_t = 2.0
				_tuanis.play("wave")
		_center_lalito()
	for cl in _clouds:
		cl.position.x += delta * 0.6
		if cl.position.x > 32.0:
			cl.position.x = -32.0
	for s in _spinners:
		s.rotation.y += delta * 0.8
	for i in _bobbers.size():
		_bobbers[i].position.y = 0.75 + i * 0.45 + sin(_time * 3.0 + i * 1.5) * 0.12


## Mueve la cámara del fondo para que Lalito quede justo en el espacio libre
## entre el título y las tarjetas, en cualquier tamaño de pantalla.
func _center_lalito() -> void:
	if _bg_cam == null or _gap == null or not _gap.is_inside_tree():
		return
	var target := _gap.get_global_rect().get_center().y
	var p := _bg_cam.unproject_position(_tuanis.global_position + Vector3(0, 0.6 * _tuanis.scale.y, 0))
	var err := p.y - target
	if absf(err) > 1.0:
		_bg_cam.v_offset -= err * 0.002


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _settings != null and _settings.visible:
			_open_settings(false)
		else:
			get_tree().quit()
