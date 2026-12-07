extends CanvasLayer
## Interfaz común de los dos modos: marcador, pausa y pantalla final.

signal restart_requested
signal menu_requested

const Mk = preload("res://scripts/mk.gd")

var score_label: Label
var info_label: Label
var center_label: Label
var progress: ProgressBar
var pause_btn: Button
var bar: HBoxContainer
var top: MarginContainer
var _pause_layer: CenterContainer
var _over_layer: CenterContainer
var _over_title: Label
var _over_score: Label
var _over_record: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Barra superior
	top = MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		top.add_theme_constant_override("margin_" + side, 28)
	top.add_theme_constant_override("margin_top", 48)
	root.add_child(top)
	bar = HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(bar)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(texts)
	score_label = Mk.label("0", 56)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(score_label)
	info_label = Mk.label("", 30, Color(1.0, 0.85, 0.3), 8)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	texts.add_child(info_label)
	pause_btn = Mk.button("II", Color(0.05, 0.16, 0.5, 0.85), 40, Vector2(96, 96))
	pause_btn.pressed.connect(toggle_pause)
	bar.add_child(pause_btn)

	# Barra de progreso (solo la usa el modo Ritmo)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(0, 18)
	progress.set_anchors_preset(Control.PRESET_TOP_WIDE)
	progress.offset_left = 28
	progress.offset_right = -28
	progress.offset_top = 16
	progress.offset_bottom = 34
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(9)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.8, 0.15)
	fg.set_corner_radius_all(9)
	progress.add_theme_stylebox_override("background", bg)
	progress.add_theme_stylebox_override("fill", fg)
	progress.visible = false
	root.add_child(progress)

	# Mensaje central
	center_label = Mk.label("", 52)
	center_label.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	center_label.offset_left = 40
	center_label.offset_right = -40
	center_label.offset_top = -260
	center_label.offset_bottom = -60
	center_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(center_label)

	# Pausa
	_pause_layer = _make_panel_layer(root)
	var pbox := _panel_box(_pause_layer)
	pbox.add_child(Mk.label("Pausa", 64))
	var cont := Mk.button("Continuar", Color(0.28, 0.72, 0.3))
	cont.pressed.connect(toggle_pause)
	pbox.add_child(cont)
	var menu1 := Mk.button("Menú", Color(0.28, 0.42, 0.95))
	menu1.pressed.connect(_go_menu)
	pbox.add_child(menu1)

	# Fin de partida
	_over_layer = _make_panel_layer(root)
	var obox := _panel_box(_over_layer)
	_over_title = Mk.label("Fin del juego", 60)
	obox.add_child(_over_title)
	_over_score = Mk.label("", 46, Color(1.0, 0.85, 0.3))
	obox.add_child(_over_score)
	_over_record = Mk.label("", 34, Color(0.75, 0.95, 1.0), 8)
	obox.add_child(_over_record)
	var again := Mk.button("Jugar otra vez", Color(0.28, 0.72, 0.3))
	again.pressed.connect(func():
		get_tree().paused = false
		restart_requested.emit())
	obox.add_child(again)
	var menu2 := Mk.button("Menú", Color(0.28, 0.42, 0.95))
	menu2.pressed.connect(_go_menu)
	obox.add_child(menu2)


func _make_panel_layer(root: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.visible = false
	c.set_meta("dim", dim)
	root.add_child(c)
	return c


func _panel_box(layer_node: CenterContainer) -> VBoxContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.08, 0.3, 0.95)
	sb.set_corner_radius_all(36)
	sb.set_content_margin_all(40)
	sb.border_color = Color(0.5, 0.85, 1.0, 0.8)
	sb.set_border_width_all(4)
	panel.add_theme_stylebox_override("panel", sb)
	layer_node.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	return box


func _show_layer(l: CenterContainer, v: bool) -> void:
	l.visible = v
	(l.get_meta("dim") as ColorRect).visible = v


## Pone el marcador centrado arriba (lo usa Bloques).
func center_score() -> void:
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 60)
	info_label.add_theme_font_size_override("font_size", 26)
	top.add_theme_constant_override("margin_top", 12)
	pause_btn.custom_minimum_size = Vector2(84, 84)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(84, 0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	bar.move_child(spacer, 0)


func set_score(text: String) -> void:
	score_label.text = text


func set_info(text: String) -> void:
	info_label.text = text


func set_message(text: String) -> void:
	center_label.text = text


func set_progress(value: float) -> void:
	progress.visible = true
	progress.value = value


func toggle_pause() -> void:
	if _over_layer.visible:
		return
	var p := not get_tree().paused
	get_tree().paused = p
	_show_layer(_pause_layer, p)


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
