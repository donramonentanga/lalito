extends CanvasLayer
## Interfaz común de los dos modos: encabezado (puntos o progreso), pausa,
## avisos y pantalla final. Respeta los márgenes seguros del teléfono.
##
## Uso:  hud = Hud.new(); add_child(hud); hud.setup("blocks") o hud.setup("rhythm")

signal restart_requested
signal menu_requested
signal pause_changed(paused: bool)

const Mk = preload("res://scripts/mk.gd")
const Icons = preload("res://scripts/ui_icons.gd")

const BLUE := Color("#2875F5")
const GREEN := Color(0.28, 0.72, 0.3)
const GOLD := Color(1.0, 0.82, 0.15)

## Alto del encabezado en píxeles del lienzo (sin contar el margen seguro).
const BAR_H := 132.0

var mode := "blocks"
var top_inset := 0.0
var score_label: Label
var info_label: Label
var record_pill: PanelContainer
var center_label: Label
var progress: ProgressBar
var progress_label: Label
var pause_btn: Button
var _root: Control
var _banner: Label
var _hint: Label
var _pause_layer: CenterContainer
var _over_layer: CenterContainer
var _over_title: Label
var _over_score: Label
var _over_record: Label
var _pause_sound: Button
var _shown_score := 0
var _score_tw: Tween
var _bold: FontVariation


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_inset = GameData.safe_insets().x
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 1.1
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Mensaje central (por ejemplo "Preparando la música…" o "¡Sin espacio!")
	center_label = _label("", 50, Color.WHITE, Color(0.02, 0.08, 0.25), 12)
	center_label.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	center_label.offset_left = 40
	center_label.offset_right = -40
	center_label.offset_top = -120
	center_label.offset_bottom = 20
	center_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(center_label)

	# Aviso breve arriba (récord, hitos)
	_banner = _label("", 38, Color.WHITE, Color(0.3, 0.15, 0.0), 10)
	_banner.add_theme_stylebox_override("normal", _panel_style(Color(1.0, 0.62, 0.1, 0.95), 26, Color(1, 0.9, 0.5)))
	_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = BAR_H + top_inset + 30
	_banner.modulate.a = 0.0
	_root.add_child(_banner)

	# Pista de controles (abajo, sin tapar el tablero)
	_hint = _label("", 28, Color.WHITE, Color(0.02, 0.08, 0.25), 6)
	_hint.add_theme_stylebox_override("normal", _panel_style(Color(0.02, 0.1, 0.35, 0.85), 22, Color(0.5, 0.85, 1.0, 0.8)))
	_hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.visible = false
	_root.add_child(_hint)

	_build_pause()
	_build_game_over()


## Arma el encabezado según el modo: "blocks" (puntos y récord) o "rhythm" (progreso e intento).
func setup(m: String) -> void:
	mode = m
	var bar_box := PanelContainer.new()
	bar_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar_box.offset_left = 16
	bar_box.offset_right = -16
	bar_box.offset_top = 10 + top_inset
	bar_box.offset_bottom = 10 + top_inset + BAR_H - 12
	bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.add_theme_stylebox_override("panel", _panel_style(Color(0.02, 0.08, 0.28, 0.82), 30, Color(0.5, 0.85, 1.0, 0.6)))
	_root.add_child(bar_box)
	_root.move_child(bar_box, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_box.add_child(row)

	pause_btn = Button.new()
	pause_btn.custom_minimum_size = Vector2(96, 96)
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_button(pause_btn, BLUE, 48)
	var ic := Icons.Icon.new("pause", Color.WHITE, Vector2(56, 56))
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 18
	ic.offset_right = -18
	ic.offset_top = 14
	ic.offset_bottom = -22
	pause_btn.add_child(ic)
	pause_btn.pressed.connect(toggle_pause)
	_press_feedback(pause_btn)

	if mode == "blocks":
		# Izquierda: espacio igual al botón para que los puntos queden centrados
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(96, 0)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(sp)
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 0)
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(mid)
		score_label = _label("0", 60, Color.WHITE, Color(0.02, 0.1, 0.35), 12)
		score_label.add_theme_font_override("font", _bold)
		score_label.resized.connect(func(): score_label.pivot_offset = score_label.size * 0.5)
		mid.add_child(score_label)
		record_pill = PanelContainer.new()
		record_pill.add_theme_stylebox_override("panel", _panel_style(Color(0.3, 0.17, 0.05, 0.8), 18, Color.TRANSPARENT))
		record_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 6)
		prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prow.add_child(Icons.Icon.new("star", Color.WHITE, Vector2(28, 28)))
		info_label = _label("", 24, GOLD, Color(0, 0, 0, 0.6), 4)
		prow.add_child(info_label)
		record_pill.add_child(prow)
		record_pill.resized.connect(func(): record_pill.pivot_offset = record_pill.size * 0.5)
		var cc := CenterContainer.new()
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(record_pill)
		mid.add_child(cc)
	else:
		# Ritmo: barra de avance grande con el porcentaje encima, e intento
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_theme_constant_override("separation", 6)
		mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(mid)
		var info_row := HBoxContainer.new()
		info_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid.add_child(info_row)
		score_label = _label("0 %", 44, Color.WHITE, Color(0.02, 0.1, 0.35), 10)
		score_label.add_theme_font_override("font", _bold)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		score_label.resized.connect(func(): score_label.pivot_offset = score_label.size * 0.5)
		info_row.add_child(score_label)
		info_label = _label("Intento 1", 30, GOLD, Color(0, 0, 0, 0.6), 6)
		info_row.add_child(info_label)
		progress = ProgressBar.new()
		progress.show_percentage = false
		progress.custom_minimum_size = Vector2(0, 30)
		progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.18)
		bg.set_corner_radius_all(15)
		var fg := StyleBoxFlat.new()
		fg.bg_color = GOLD
		fg.set_corner_radius_all(15)
		progress.add_theme_stylebox_override("background", bg)
		progress.add_theme_stylebox_override("fill", fg)
		mid.add_child(progress)
	row.add_child(pause_btn)


## Alto ocupado por el encabezado (con margen seguro), en píxeles del lienzo.
func header_height() -> float:
	return BAR_H + top_inset


# ------------------------------------------------------------------ Marcador

func set_score(text: String) -> void:
	score_label.text = text


## Puntos que suben contando y "saltan" un poco al aumentar.
func set_score_value(v: int) -> void:
	if v == _shown_score:
		return
	if _score_tw != null:
		_score_tw.kill()
	var from := _shown_score
	_shown_score = v
	_score_tw = score_label.create_tween()
	_score_tw.tween_method(func(x: float): score_label.text = str(int(x)), float(from), float(v), 0.35)
	if v > from:
		var tw := score_label.create_tween()
		tw.tween_property(score_label, "scale", Vector2(1.22, 1.22), 0.08)
		tw.tween_property(score_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_info(text: String) -> void:
	info_label.text = text


## El récord brilla en dorado y aparece el aviso una vez.
func record_beaten() -> void:
	if record_pill != null:
		var tw := record_pill.create_tween()
		tw.tween_property(record_pill, "scale", Vector2(1.25, 1.25), 0.12)
		tw.tween_property(record_pill, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_banner("¡Nuevo récord!")


func set_message(text: String) -> void:
	center_label.text = text


func set_progress(value: float) -> void:
	if progress != null:
		progress.value = value


## Aviso breve en la parte de arriba.
func show_banner(text: String, secs := 1.4) -> void:
	_banner.text = text
	_banner.pivot_offset = _banner.size * 0.5
	var tw := _banner.create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(_banner, "scale", Vector2(1.1, 1.1), 0.15).from(Vector2(0.7, 0.7))
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.12)
	tw.tween_interval(secs)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.3)


## Pista de controles en una franja pequeña a la altura y_px del lienzo.
func show_hint(text: String, y_px: float) -> void:
	_hint.text = text
	_hint.offset_top = y_px
	_hint.visible = true
	_hint.modulate.a = 0.0
	var tw := _hint.create_tween()
	tw.tween_property(_hint, "modulate:a", 1.0, 0.25)


func hide_hint() -> void:
	if not _hint.visible:
		return
	var tw := _hint.create_tween()
	tw.tween_property(_hint, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): _hint.visible = false)


# ------------------------------------------------------------------ Pausa y final

func _build_pause() -> void:
	_pause_layer = _make_panel_layer()
	var pbox := _panel_box(_pause_layer)
	var t := _label("Pausa", 68, GOLD, Color("#164A80"), 16)
	t.add_theme_font_override("font", _bold)
	pbox.add_child(t)
	pbox.add_child(_big_button("Continuar", GREEN, "play", toggle_pause))
	_pause_sound = _big_button("", Color(0.45, 0.3, 0.85), "speaker", func():
		GameData.toggle_sound()
		_update_sound_button())
	pbox.add_child(_pause_sound)
	pbox.add_child(_big_button("Menú", BLUE, "", _go_menu))


func _build_game_over() -> void:
	_over_layer = _make_panel_layer()
	var obox := _panel_box(_over_layer)
	_over_title = _label("Fin del juego", 58, GOLD, Color("#164A80"), 14)
	_over_title.add_theme_font_override("font", _bold)
	obox.add_child(_over_title)
	_over_score = _label("", 46, Color.WHITE, Color(0, 0, 0, 0.5), 8)
	obox.add_child(_over_score)
	_over_record = _label("", 32, Color(0.75, 0.95, 1.0), Color(0, 0, 0, 0.5), 6)
	obox.add_child(_over_record)
	obox.add_child(_big_button("Jugar otra vez", GREEN, "play", func():
		get_tree().paused = false
		restart_requested.emit()))
	obox.add_child(_big_button("Menú", BLUE, "", _go_menu))


func _big_button(text: String, color: Color, icon: String, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(500, 112)
	_style_button(b, color, 30)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -8
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon != "":
		var ic := Icons.Icon.new(icon, color, Vector2(54, 54))
		row.add_child(ic)
		b.set_meta("icon", ic)
	var l := _label(text, 40, Color.WHITE, color.darkened(0.5), 8)
	row.add_child(l)
	b.set_meta("label", l)
	b.add_child(row)
	b.pressed.connect(func():
		GameData.click()
		cb.call())
	_press_feedback(b)
	return b


func _update_sound_button() -> void:
	(_pause_sound.get_meta("label") as Label).text = "Sonido: Sí" if GameData.sound_on else "Sonido: No"
	var ic = _pause_sound.get_meta("icon")
	ic.muted = not GameData.sound_on
	ic.queue_redraw()


func _make_panel_layer() -> CenterContainer:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	_root.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.visible = false
	c.set_meta("dim", dim)
	_root.add_child(c)
	return c


func _panel_box(layer_node: CenterContainer) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := _panel_style(Color(0.02, 0.1, 0.34, 0.97), 40, Color(0.5, 0.85, 1.0, 0.9))
	sb.set_content_margin_all(40)
	sb.set_border_width_all(5)
	panel.add_theme_stylebox_override("panel", sb)
	layer_node.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	return box


func _show_layer(l: CenterContainer, v: bool) -> void:
	l.visible = v
	(l.get_meta("dim") as ColorRect).visible = v
	if v:
		l.modulate.a = 0.0
		l.scale = Vector2(0.9, 0.9)
		l.pivot_offset = l.size * 0.5
		var tw := l.create_tween()
		tw.set_parallel(true)
		tw.tween_property(l, "modulate:a", 1.0, 0.15)
		tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func toggle_pause() -> void:
	if _over_layer.visible:
		return
	var p := not get_tree().paused
	get_tree().paused = p
	if p:
		_update_sound_button()
	_show_layer(_pause_layer, p)
	pause_changed.emit(p)


func is_paused() -> bool:
	return _pause_layer.visible


func show_game_over(title: String, score_text: String, record_text: String) -> void:
	_over_title.text = title
	_over_score.text = score_text
	_over_record.text = record_text
	_show_layer(_over_layer, true)
	pause_btn.visible = false


func hide_game_over() -> void:
	_show_layer(_over_layer, false)
	pause_btn.visible = true


func _go_menu() -> void:
	get_tree().paused = false
	menu_requested.emit()


# ------------------------------------------------------------------ Estilos

func _label(t: String, size: int, color: Color, outline_color: Color, outline: int) -> Label:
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


func _panel_style(color: Color, radius: int, border_color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border_color
	sb.set_border_width_all(3 if border_color.a > 0.0 else 0)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_button(b: Button, color: Color, radius: int) -> void:
	var normal := _panel_style(color, radius, color.lightened(0.45))
	normal.border_width_bottom = 10
	normal.border_color = color.darkened(0.3)
	normal.shadow_color = Color(0, 0, 0, 0.3)
	normal.shadow_size = 5
	normal.shadow_offset = Vector2(0, 4)
	var pressed := normal.duplicate()
	pressed.bg_color = color.darkened(0.12)
	pressed.border_width_bottom = 4
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _press_feedback(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.05))
	b.button_up.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
