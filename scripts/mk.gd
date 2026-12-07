extends RefCounted
## Ayudantes para construir mallas 3D, escenarios e interfaz por código.
## Todo el arte de la versión 0.1 son figuras básicas con colores; luego se
## pueden cambiar por modelos .glb sin tocar la lógica del juego.

static var _mat_cache := {}


static func mat(color: Color, rough := 0.75, emission := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), rough, emission]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mat_cache[key] = m
	return m


static func mesh(m: Mesh, color: Color, pos := Vector3.ZERO, rough := 0.75) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(color, rough)
	mi.position = pos
	return mi


static func box(size: Vector3, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(b, color, pos)


static func sphere(radius: float, color: Color, pos := Vector3.ZERO, rough := 0.6) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 24
	s.rings = 12
	return mesh(s, color, pos, rough)


static func cylinder(r_top: float, r_bottom: float, h: float, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bottom
	c.height = h
	c.radial_segments = 16
	return mesh(c, color, pos)


## Cielo, luz ambiental y sol. Devuelve el Environment por si se quiere niebla.
static func world(parent: Node, sky_top: Color, horizon: Color, ground: Color, sun_angle := Vector3(-55, -30, 0)) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = sky_top
	sm.sky_horizon_color = horizon
	sm.ground_horizon_color = horizon
	sm.ground_bottom_color = ground
	sky.sky_material = sm
	env.sky = sky
	sm.sky_energy_multiplier = 0.9
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = sky_top.lerp(horizon, 0.6)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_angle
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	parent.add_child(sun)
	return env


static func palm(pos: Vector3, height := 3.2, tilt := 0.15) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.z = tilt
	var trunk := cylinder(0.12, 0.2, height, Color(0.55, 0.38, 0.22), Vector3(0, height * 0.5, 0))
	root.add_child(trunk)
	for i in 6:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, height, 0)
		pivot.rotation = Vector3(-0.45, i * TAU / 6.0, 0)
		var leaf := box(Vector3(0.45, 0.06, 1.7), Color(0.2, 0.62, 0.25), Vector3(0, 0, -0.8))
		pivot.add_child(leaf)
		root.add_child(pivot)
	for i in 3:
		root.add_child(sphere(0.14, Color(0.45, 0.3, 0.15), Vector3(cos(i * 2.1) * 0.18, height - 0.15, sin(i * 2.1) * 0.18)))
	return root


static func jungle_tree(pos: Vector3, scale_f := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_f
	root.add_child(cylinder(0.18, 0.28, 2.0, Color(0.42, 0.28, 0.16), Vector3(0, 1.0, 0)))
	root.add_child(cylinder(0.0, 1.3, 2.2, Color(0.12, 0.5, 0.28), Vector3(0, 2.6, 0)))
	root.add_child(cylinder(0.0, 1.0, 1.8, Color(0.16, 0.6, 0.32), Vector3(0, 3.5, 0)))
	return root


# ---------------------------------------------------------------- Interfaz

static func style(color: Color, radius := 28, border := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_width_bottom = border
	sb.border_color = color.darkened(0.35)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func button(text: String, color: Color, font_size := 40, min_size := Vector2(460, 112)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", style(color))
	b.add_theme_stylebox_override("hover", style(color.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", style(color.darkened(0.15), 28, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.add_theme_color_override("font_outline_color", color.darkened(0.5))
	b.add_theme_constant_override("outline_size", 6)
	return b


static func label(text: String, size: int, color := Color.WHITE, outline := 10) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.2))
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Texto 3D flotante que sube y desaparece (por ejemplo "+80").
static func float_text(parent: Node3D, text: String, pos: Vector3, color: Color, size := 110) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 24
	l.modulate = color
	l.outline_modulate = Color(0.08, 0.06, 0.2)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", pos + Vector3(0, 1.6, 0), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)
