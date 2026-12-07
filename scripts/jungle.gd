extends RefCounted
## Piezas del escenario natural de "Selva Tuanis": árboles en varios tonos de
## verde, palmeras, arbustos, flores, piedras, nubes, montañas y cascadas.
## Todo con figuras básicas (sin imágenes externas).

const Mk = preload("res://scripts/mk.gd")

const GREENS := [
	Color(0.16, 0.48, 0.2), Color(0.25, 0.6, 0.22), Color(0.38, 0.7, 0.28),
	Color(0.13, 0.4, 0.26), Color(0.48, 0.76, 0.32), Color(0.2, 0.55, 0.32),
]
const TRUNK := Color(0.45, 0.3, 0.18)
const FLOWERS := [Color(0.95, 0.25, 0.2), Color(1.0, 0.6, 0.12), Color(1.0, 0.85, 0.2), Color(0.95, 0.4, 0.6)]


static func green(rng: RandomNumberGenerator) -> Color:
	return GREENS[rng.randi_range(0, GREENS.size() - 1)]


## Árbol de copa redonda (varias esferas de verdes distintos).
static func round_tree(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var h := rng.randf_range(2.4, 3.6)
	root.add_child(Mk.cylinder(0.16, 0.26, h, TRUNK, Vector3(0, h * 0.5, 0)))
	var base := green(rng)
	for k in 4:
		var r := rng.randf_range(0.75, 1.15)
		var off := Vector3(rng.randf_range(-0.7, 0.7), h + rng.randf_range(-0.2, 0.5), rng.randf_range(-0.4, 0.4))
		var c := base.lightened(0.12) if k % 2 == 0 else base.darkened(0.1)
		root.add_child(Mk.sphere(r, c, off, 0.9))
	return root


## Árbol de copa plana y ancha (como los de las sabanas y la selva alta).
static func flat_tree(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var h := rng.randf_range(3.0, 4.2)
	var trunk := Mk.cylinder(0.12, 0.2, h, TRUNK, Vector3(0, h * 0.5, 0))
	trunk.rotation.z = rng.randf_range(-0.12, 0.12)
	root.add_child(trunk)
	var c := green(rng)
	for k in 3:
		var leaf := Mk.sphere(0.9, c.lightened(0.1 * k), Vector3(rng.randf_range(-0.8, 0.8), h + k * 0.12, rng.randf_range(-0.3, 0.3)), 0.9)
		leaf.scale = Vector3(1.6, 0.45, 1.1)
		root.add_child(leaf)
	return root


## Arbusto o helecho bajo.
static func bush(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var c := green(rng)
	for k in 3:
		var s := Mk.sphere(rng.randf_range(0.35, 0.6), c.lightened(rng.randf_range(-0.1, 0.15)), Vector3(k * 0.4 - 0.4, 0.2, rng.randf_range(-0.2, 0.2)), 0.9)
		s.scale = Vector3(1.2, 0.8, 1.0)
		root.add_child(s)
	return root


static func flower(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.add_child(Mk.cylinder(0.02, 0.02, 0.4, Color(0.2, 0.5, 0.2), Vector3(0, 0.2, 0)))
	root.add_child(Mk.sphere(0.12, FLOWERS[rng.randi_range(0, FLOWERS.size() - 1)], Vector3(0, 0.42, 0), 0.6))
	return root


static func rock(pos: Vector3, rng: RandomNumberGenerator) -> MeshInstance3D:
	var r := Mk.sphere(rng.randf_range(0.4, 0.9), Color(0.55, 0.55, 0.55).lightened(rng.randf_range(-0.1, 0.1)), pos, 0.95)
	r.scale = Vector3(1.4, 0.75, 1.0)
	return r


## Nube blanca de varias esferas.
static func cloud(pos: Vector3, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	for k in 4:
		var s := Mk.sphere(rng.randf_range(1.2, 2.0), Color(1, 1, 1), Vector3(k * 1.4 - 2.1, rng.randf_range(-0.2, 0.4), 0), 1.0)
		s.scale = Vector3(1.3, 0.75, 0.8)
		root.add_child(s)
	return root


## Montaña verde azulada (más clara cuanto más lejos).
static func mountain(pos: Vector3, height: float, far: float) -> MeshInstance3D:
	var c := Color(0.16, 0.4, 0.2).lerp(Color(0.32, 0.52, 0.48), far)
	var m := Mk.cylinder(0.0, height * 0.9, height, c, pos + Vector3(0, height * 0.5, 0))
	return m


## Cascada con su poza.
static func waterfall(pos: Vector3, height: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	var cliff := Mk.cylinder(1.6, 2.6, height, Color(0.3, 0.46, 0.3), Vector3(0, height * 0.5, -1.4))
	root.add_child(cliff)
	root.add_child(Mk.box(Vector3(2.2, height, 0.8), Color(0.42, 0.42, 0.4), Vector3(0, height * 0.5, -0.45)))
	var water := Mk.box(Vector3(1.0, height, 0.2), Color(0.7, 0.9, 1.0), Vector3(0, height * 0.5, 0))
	root.add_child(water)
	root.add_child(Mk.box(Vector3(0.5, height * 0.9, 0.22), Color(0.5, 0.78, 0.96), Vector3(0.15, height * 0.45, 0.02)))
	var pool := Mk.cylinder(1.6, 1.6, 0.1, Color(0.35, 0.72, 0.9), Vector3(0, 0.05, 0.8))
	root.add_child(pool)
	# Agua que cae (chorritos blancos) y salpicaduras abajo
	var fall := CPUParticles3D.new()
	fall.amount = 36
	fall.lifetime = 0.9
	fall.position = Vector3(0, height, 0.15)
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3(0.45, 0.05, 0.05)
	fall.direction = Vector3(0, -1, 0)
	fall.spread = 2.0
	fall.initial_velocity_min = 1.0
	fall.initial_velocity_max = 2.0
	fall.gravity = Vector3(0, -9.0, 0)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.07, 0.35, 0.04)
	drop.material = Mk.mat(Color(0.95, 0.98, 1.0), 0.3)
	fall.mesh = drop
	root.add_child(fall)
	var splash := CPUParticles3D.new()
	splash.amount = 24
	splash.lifetime = 0.6
	splash.position = Vector3(0, 0.15, 0.5)
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	splash.emission_box_extents = Vector3(0.5, 0.05, 0.2)
	splash.direction = Vector3(0, 1, 0.3)
	splash.spread = 35.0
	splash.initial_velocity_min = 1.0
	splash.initial_velocity_max = 2.2
	splash.gravity = Vector3(0, -6.0, 0)
	splash.scale_amount_min = 0.5
	var bubble := SphereMesh.new()
	bubble.radius = 0.08
	bubble.height = 0.16
	bubble.material = Mk.mat(Color(1, 1, 1), 0.3)
	splash.mesh = bubble
	root.add_child(splash)
	return root
