extends RefCounted
## Estilo "neón" del modo Bloques: bloques biselados con brillo, cuadrícula
## luminosa y resplandores. Todo se genera por código (sin imágenes externas).

## Paleta de los bloques: colores vivos, como en los juegos de bloques clásicos.
const PALETTE := [
	Color(0.92, 0.22, 0.22),   # rojo
	Color(1.0, 0.5, 0.18),     # anaranjado
	Color(1.0, 0.78, 0.12),    # amarillo
	Color(0.28, 0.78, 0.3),    # verde
	Color(0.25, 0.74, 0.95),   # celeste
	Color(0.28, 0.42, 0.95),   # azul
	Color(0.6, 0.33, 0.9),     # morado
]

## Colores del fondo azul de Bloques.
const BLUE_BG := Color(0.02, 0.1, 0.42)
const BLUE_LINE := Color(0.22, 0.48, 1.0)
const BLUE_NEON := Color(0.55, 0.85, 1.0)

const BG := Color(0.06, 0.02, 0.16)
const GRID_LINE := Color(0.5, 0.28, 1.0)
const NEON := Color(0.78, 0.5, 1.0)

static var _mesh_cache := {}
static var _mat_normal: StandardMaterial3D
static var _mat_hot: StandardMaterial3D
static var _mat_flash: StandardMaterial3D


## Material sin sombreado que usa los colores de los vértices (el bisel ya trae luz y sombra).
static func block_material(hot := false) -> StandardMaterial3D:
	if _mat_normal == null:
		_mat_normal = _vc_material(Color(1, 1, 1))
		_mat_hot = _vc_material(Color(1.7, 1.6, 1.9))
		_mat_flash = StandardMaterial3D.new()
		_mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_flash.albedo_color = Color(2.5, 2.4, 2.8)
	return _mat_hot if hot else _mat_normal


static var _mat_invalid: StandardMaterial3D


## Bloques teñidos de rojo: la pieza no tiene lugar donde está el dedo.
static func block_material_invalid() -> StandardMaterial3D:
	if _mat_invalid == null:
		_mat_invalid = _vc_material(Color(1.5, 0.45, 0.45, 1.0))
	return _mat_invalid


static func flash_material() -> StandardMaterial3D:
	block_material()
	return _mat_flash


static func _vc_material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Bloque biselado de 0,92 × 0,44 × 0,92 centrado en el origen.
## Cara superior con degradado; biseles claros arriba e izquierda, oscuros abajo y derecha.
static func block_mesh(c: Color) -> ArrayMesh:
	var key := c.to_html()
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var o := 0.46
	var i := 0.31
	var y0 := -0.22
	var y1 := 0.08
	var y2 := 0.22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, ca: Color, cb: Color, ccc: Color, cd: Color) -> void:
		for pair in [[a, ca], [b, cb], [cc, ccc], [a, ca], [cc, ccc], [d, cd]]:
			st.set_color(pair[1])
			st.add_vertex(pair[0])
	var top_far := c.lightened(0.22)
	var top_near := c
	# Cara superior (degradado de lejos a cerca)
	quad.call(Vector3(-i, y2, -i), Vector3(i, y2, -i), Vector3(i, y2, i), Vector3(-i, y2, i), top_far, top_far, top_near, top_near)
	# Biseles
	var bn := c.lightened(0.45)
	var bw := c.lightened(0.2)
	var be := c.darkened(0.22)
	var bs := c.darkened(0.38)
	quad.call(Vector3(-o, y1, -o), Vector3(o, y1, -o), Vector3(i, y2, -i), Vector3(-i, y2, -i), bn, bn, bn, bn)
	quad.call(Vector3(-o, y1, o), Vector3(o, y1, o), Vector3(i, y2, i), Vector3(-i, y2, i), bs, bs, bs, bs)
	quad.call(Vector3(-o, y1, -o), Vector3(-o, y1, o), Vector3(-i, y2, i), Vector3(-i, y2, -i), bw, bw, bw, bw)
	quad.call(Vector3(o, y1, -o), Vector3(o, y1, o), Vector3(i, y2, i), Vector3(i, y2, -i), be, be, be, be)
	# Paredes
	var wn := c.darkened(0.3)
	var ws := c.darkened(0.55)
	var ww := c.darkened(0.4)
	var we := c.darkened(0.5)
	quad.call(Vector3(-o, y0, -o), Vector3(o, y0, -o), Vector3(o, y1, -o), Vector3(-o, y1, -o), wn, wn, wn, wn)
	quad.call(Vector3(-o, y0, o), Vector3(o, y0, o), Vector3(o, y1, o), Vector3(-o, y1, o), ws, ws, ws, ws)
	quad.call(Vector3(-o, y0, -o), Vector3(-o, y0, o), Vector3(-o, y1, o), Vector3(-o, y1, -o), ww, ww, ww, ww)
	quad.call(Vector3(o, y0, -o), Vector3(o, y0, o), Vector3(o, y1, o), Vector3(o, y1, -o), we, we, we, we)
	var mesh := st.commit()
	_mesh_cache[key] = mesh
	return mesh


## Suelo con cuadrícula luminosa.
static func grid_floor(size := 90.0, cells := 45.0, bg := BG, line := GRID_LINE) -> MeshInstance3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(bg)
	for k in 64:
		for w in 2:
			img.set_pixel(k, w, line)
			img.set_pixel(w, k, line)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex
	m.uv1_scale = Vector3(cells, cells, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	return mi


## Resplandor redondo y suave (se suma a lo que hay detrás).
static func glow_disc(radius: float, color: Color) -> MeshInstance3D:
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.9))
	g.set_color(1, Color(color, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = gt
	m.no_depth_test = false
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	return mi


## Material brillante sin sombreado (bordes de neón, haces de luz).
static func light_material(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func light_box(size: Vector3, color: Color, alpha := 1.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = light_material(color, alpha)
	return mi
