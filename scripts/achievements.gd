extends Control
## Pantalla de logros: progreso general, trofeos, estrellas, récords y la lista
## de desafíos. Todo sale de GameData (no guarda nada propio).

const Icons = preload("res://scripts/ui_icons.gd")
const Ach = preload("res://scripts/achievements_data.gd")

const SKY_TOP := Color(0.25, 0.55, 0.95)
const SKY_BOTTOM := Color(0.45, 0.78, 0.4)
const ORANGE := Color("#FF941F")
const BLUE := Color("#2875F5")
const WOOD := Color("#8A5A24")

var _bold: FontVariation


func _ready() -> void:
	GameData.set_orientation(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 1.1
	var d := GameData.achievement_data()
	var unlocked := Ach.unlocked_ids(d)
	var bstars := Ach.block_stars(d)
	var rstars := Ach.rhythm_stars(d)

	# Fondo: cielo y pasto
	var g := Gradient.new()
	g.set_color(0, SKY_TOP)
	g.set_color(1, SKY_BOTTOM)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = gt
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	margin.add_child(col)

	# Encabezado con botón para volver
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	col.add_child(head)
	var back := Button.new()
	back.text = "‹"
	back.custom_minimum_size = Vector2(92, 92)
	back.add_theme_font_size_override("font_size", 64)
	_style(back, BLUE, 46)
	back.pressed.connect(_go_back)
	head.add_child(back)
	var title := _text("Mis logros", 72, Color("#FFD84D"), Color("#164A80"), 18)
	title.add_theme_font_override("font", _bold)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(92, 0)
	head.add_child(spacer)

	# Progreso general
	var prog := Ach.progress(d)
	var pcard := _card(Color(0.06, 0.2, 0.5, 0.92))
	var pbox := VBoxContainer.new()
	pbox.add_theme_constant_override("separation", 8)
	pcard.add_child(pbox)
	pbox.add_child(_text("Progreso general: %d %%" % prog, 36, Color.WHITE, Color(0, 0, 0, 0.5), 6))
	pbox.add_child(_bar(prog, Color(1.0, 0.82, 0.15), 30))
	var counts := HBoxContainer.new()
	counts.alignment = BoxContainer.ALIGNMENT_CENTER
	counts.add_theme_constant_override("separation", 30)
	counts.add_child(_icon_count("trophy", "%d/%d trofeos" % [unlocked.size(), Ach.LIST.size()]))
	counts.add_child(_icon_count("star", "%d/6 estrellas" % (bstars + rstars)))
	pbox.add_child(counts)
	col.add_child(pcard)

	# Récords de cada modo con sus estrellas
	var recs := HBoxContainer.new()
	recs.add_theme_constant_override("separation", 14)
	col.add_child(recs)
	recs.add_child(_record_card("BLOQUES", "Récord: %d" % GameData.best_blocks, bstars, ORANGE))
	var rtxt := "¡Completado!" if GameData.rhythm_completed else "Mejor: %d %%" % GameData.best_rhythm
	recs.add_child(_record_card("RITMO", rtxt, rstars, BLUE))

	# Lista de desafíos
	col.add_child(_text("Desafíos (%d completados)" % unlocked.size(), 32, Color.WHITE, Color(0.1, 0.25, 0.1), 8))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for a in Ach.LIST:
		list.add_child(_achievement_row(a, unlocked.has(a.id)))


func _achievement_row(a: Dictionary, done: bool) -> Control:
	var card := _card(Color(1, 1, 1, 0.92) if done else Color(1, 1, 1, 0.55))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var ic := Icons.Icon.new("trophy", Color.WHITE, Vector2(70, 70))
	ic.dim = not done
	row.add_child(ic)
	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(tbox)
	var t := _text(a.title, 32, Color(0.15, 0.2, 0.35) if done else Color(0.35, 0.38, 0.45), Color.TRANSPARENT, 0)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.add_theme_font_override("font", _bold)
	tbox.add_child(t)
	var dl := _text(a.desc, 24, Color(0.3, 0.33, 0.4), Color.TRANSPARENT, 0)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tbox.add_child(dl)
	var st := Icons.Icon.new("star", Color.WHITE, Vector2(46, 46))
	st.dim = not done
	row.add_child(st)
	return card


func _record_card(title: String, value: String, stars: int, color: Color) -> Control:
	var card := _card(color)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var t := _text(title, 38, Color.WHITE, color.darkened(0.55), 10)
	t.add_theme_font_override("font", _bold)
	box.add_child(t)
	box.add_child(_text(value, 28, Color.WHITE, color.darkened(0.55), 6))
	var srow := HBoxContainer.new()
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in 3:
		var s := Icons.Icon.new("star", Color.WHITE, Vector2(46, 46))
		s.dim = k >= stars
		srow.add_child(s)
	box.add_child(srow)
	return card


func _icon_count(kind: String, text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(Icons.Icon.new(kind, Color.WHITE, Vector2(44, 44)))
	row.add_child(_text(text, 28, Color.WHITE, Color(0, 0, 0, 0.5), 4))
	return row


func _bar(value: int, color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, height)
	bar.show_percentage = false
	bar.value = value
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(height / 2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = color
	fg.set_corner_radius_all(height / 2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _card(color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(28)
	sb.set_content_margin_all(18)
	sb.border_width_bottom = 6
	sb.border_color = color.darkened(0.3)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _style(b: Button, color: Color, radius: int) -> void:
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color.darkened(0.1) if state == "pressed" else color
		sb.set_corner_radius_all(radius)
		sb.border_width_bottom = 10 if state != "pressed" else 4
		sb.border_color = color.darkened(0.3)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)


func _text(t: String, size: int, color: Color, outline_color: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", outline_color)
		l.add_theme_constant_override("outline_size", outline)
	return l


func _go_back() -> void:
	GameData.click()
	GameData.change_scene("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
