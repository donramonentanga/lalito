extends Node3D
## Lalito: el abuelo campesino, personaje del menú y del modo Ritmo.
## Hecho con figuras básicas. Mira hacia +Z; el origen está en los pies.
## Alto total con sombrero: unos 1,15 unidades.
## Tiene la misma interfaz que la bola Tuanis: roll(), squash(), cheer(), set_mood().

const Mk = preload("res://scripts/mk.gd")

const SKIN := Color(1.0, 0.78, 0.66)
const NOSE := Color(1.0, 0.62, 0.58)
const WHITE_HAIR := Color(0.93, 0.93, 0.95)
const SHIRT := Color(0.78, 0.86, 0.55)
const OVERALL := Color(0.14, 0.27, 0.52)
const STRAW := Color(0.86, 0.69, 0.42)
const BANDANA := Color(0.85, 0.12, 0.12)
const SHOE := Color(0.5, 0.62, 0.78)

# Colores para los pedacitos cuando choca
const BODY_COLOR := OVERALL
const SPOT_COLOR := STRAW

var body_root: Node3D
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _phase := 0.0
var in_air := false
var _time := 0.0
## Animación actual: "run" (Ritmo), "idle" (respira), "wave" (saluda), "dance" (baila)
var mode := "run"
## Compatibilidad: waving = true equivale a mode = "wave"
var waving: bool:
	set(v):
		mode = "wave" if v else "idle"
	get:
		return mode == "wave"
var _eyes: Array[Node3D] = []
var _head: Node3D
var _blink_t := 2.0
var _cheer_t := 0.0


func _ready() -> void:
	body_root = Node3D.new()
	add_child(body_root)
	_build()


func _build() -> void:
	# Piernas (con pivote en la cadera para animarlas)
	for sx in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(sx * 0.09, 0.36, 0)
		body_root.add_child(hip)
		hip.add_child(Mk.cylinder(0.075, 0.075, 0.16, OVERALL, Vector3(0, -0.07, 0)))
		hip.add_child(Mk.cylinder(0.042, 0.042, 0.14, Color.WHITE, Vector3(0, -0.2, 0)))
		hip.add_child(Mk.box(Vector3(0.13, 0.08, 0.24), SHOE, Vector3(0, -0.31, 0.04)))
		hip.add_child(Mk.box(Vector3(0.135, 0.025, 0.245), Color.WHITE, Vector3(0, -0.35, 0.04)))
		_legs.append(hip)
	# Cuerpo: camisa, overol, faja y pañuelo
	body_root.add_child(Mk.box(Vector3(0.36, 0.14, 0.24), OVERALL, Vector3(0, 0.36, 0)))
	var torso := CapsuleMesh.new()
	torso.radius = 0.17
	torso.height = 0.4
	var shirt := Mk.mesh(torso, SHIRT, Vector3(0, 0.55, 0))
	shirt.scale = Vector3(1.05, 0.8, 0.75)
	body_root.add_child(shirt)
	body_root.add_child(Mk.box(Vector3(0.25, 0.2, 0.04), OVERALL, Vector3(0, 0.5, 0.115)))
	for sx in [-1.0, 1.0]:
		body_root.add_child(Mk.box(Vector3(0.05, 0.2, 0.03), OVERALL, Vector3(sx * 0.1, 0.62, 0.11)))
	body_root.add_child(Mk.box(Vector3(0.37, 0.05, 0.26), Color(0.12, 0.1, 0.1), Vector3(0, 0.42, 0)))
	body_root.add_child(Mk.box(Vector3(0.08, 0.06, 0.02), Color(0.85, 0.7, 0.3), Vector3(0, 0.42, 0.135)))
	var scarf := Mk.cylinder(0.0, 0.08, 0.1, BANDANA, Vector3(0, 0.66, 0.1))
	scarf.rotation.x = PI
	body_root.add_child(scarf)
	# Brazos (pivote en el hombro)
	for sx in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(sx * 0.2, 0.64, 0)
		body_root.add_child(sh)
		sh.add_child(Mk.sphere(0.07, SHIRT, Vector3(0, -0.02, 0)))
		sh.add_child(Mk.cylinder(0.045, 0.05, 0.22, SKIN, Vector3(sx * 0.02, -0.14, 0)))
		sh.add_child(Mk.sphere(0.055, SKIN, Vector3(sx * 0.025, -0.27, 0)))
		sh.rotation.z = sx * 0.25
		_arms.append(sh)
	# Cabeza
	var head := Node3D.new()
	head.position = Vector3(0, 0.84, 0)
	body_root.add_child(head)
	head.add_child(Mk.sphere(0.2, SKIN, Vector3.ZERO, 0.6))
	head.add_child(Mk.sphere(0.06, NOSE, Vector3(0, -0.01, 0.2), 0.5))
	_head = head
	for sx in [-1.0, 1.0]:
		# Cada ojo en su propio nodo para poder parpadear
		var eye := Node3D.new()
		eye.position = Vector3(sx * 0.075, 0.05, 0.17)
		head.add_child(eye)
		eye.add_child(Mk.sphere(0.032, Color.WHITE, Vector3.ZERO, 0.3))
		eye.add_child(Mk.sphere(0.018, Color(0.1, 0.08, 0.12), Vector3(0, 0, 0.028), 0.2))
		_eyes.append(eye)
		var brow := Mk.box(Vector3(0.09, 0.03, 0.04), WHITE_HAIR, Vector3(sx * 0.08, 0.11, 0.17))
		head.add_child(brow)
		_brows.append(brow)
		head.add_child(Mk.sphere(0.04, Color(1.0, 0.6, 0.6), Vector3(sx * 0.12, -0.02, 0.15), 0.6))
		# Pelo blanco a los lados
		head.add_child(Mk.sphere(0.08, WHITE_HAIR, Vector3(sx * 0.17, 0.0, -0.03), 0.9))
		# Bigote
		var mus := Mk.sphere(0.06, WHITE_HAIR, Vector3(sx * 0.055, -0.06, 0.18), 0.9)
		mus.scale = Vector3(1.3, 0.6, 0.6)
		head.add_child(mus)
	# Barba grande
	var beard := Mk.sphere(0.19, WHITE_HAIR, Vector3(0, -0.13, 0.08), 0.95)
	beard.scale = Vector3(1.0, 1.05, 0.65)
	head.add_child(beard)
	# Sombrero de paja
	head.add_child(Mk.cylinder(0.36, 0.36, 0.025, STRAW, Vector3(0, 0.14, 0)))
	head.add_child(Mk.cylinder(0.15, 0.19, 0.15, STRAW, Vector3(0, 0.22, 0)))
	head.add_child(Mk.cylinder(0.192, 0.192, 0.035, Color(0.3, 0.2, 0.15), Vector3(0, 0.165, 0)))


## Avanza la animación de correr (la misma llamada que hacía rodar a la bola).
func roll(amount: float, _side := false) -> void:
	_phase += amount * 0.55


func _process(delta: float) -> void:
	_time += delta
	if _legs.is_empty():
		return
	_update_blink(delta)
	if _cheer_t > 0.0:
		_cheer_t -= delta
	if in_air or _cheer_t > 0.0:
		_legs[0].rotation.x = -0.9
		_legs[1].rotation.x = 0.5
		_arms[0].rotation.x = -2.6
		_arms[1].rotation.x = -2.6
	elif mode == "wave":
		_legs[0].rotation.x = 0.0
		_legs[1].rotation.x = 0.0
		_arms[0].rotation.x = sin(_time * 1.6) * 0.05
		_arms[1].rotation.x = -2.5 + sin(_time * 6.0) * 0.35
		_breathe()
	elif mode == "idle":
		_legs[0].rotation.x = 0.0
		_legs[1].rotation.x = 0.0
		_arms[0].rotation.x = sin(_time * 1.6) * 0.06
		_arms[1].rotation.x = -sin(_time * 1.6) * 0.06
		_breathe()
	elif mode == "dance":
		# Baile al ritmo (128 BPM): brazos alternados, balanceo y saltitos
		var beat := _time * (128.0 / 60.0) * PI
		_arms[0].rotation.x = -1.4 - sin(beat) * 1.0
		_arms[1].rotation.x = -1.4 + sin(beat) * 1.0
		_legs[0].rotation.x = maxf(0.0, sin(beat)) * 0.5
		_legs[1].rotation.x = maxf(0.0, -sin(beat)) * 0.5
		body_root.rotation.z = sin(beat) * 0.12
		body_root.position.y = absf(sin(beat)) * 0.08
	else:
		var s := sin(_phase)
		_legs[0].rotation.x = s * 0.8
		_legs[1].rotation.x = -s * 0.8
		_arms[0].rotation.x = -s * 0.7
		_arms[1].rotation.x = s * 0.7
		if body_root != null:
			body_root.position.y = absf(cos(_phase)) * 0.04


## Respiración: el pecho sube y baja muy poco.
func _breathe() -> void:
	if body_root == null:
		return
	var b := sin(_time * 2.2) * 0.018
	body_root.scale = Vector3(1.0 - b * 0.4, 1.0 + b, 1.0 - b * 0.4)
	body_root.position.y = 0.0
	body_root.rotation.z = 0.0
	if _head != null:
		_head.rotation.z = sin(_time * 0.9) * 0.05


## Parpadeo cada 2 a 5 segundos.
func _update_blink(delta: float) -> void:
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_t = randf_range(2.0, 5.0)
		for e in _eyes:
			var tw := e.create_tween()
			tw.tween_property(e, "scale:y", 0.1, 0.06)
			tw.tween_property(e, "scale:y", 1.0, 0.08)


## Cambia de animación ("idle", "wave", "dance", "run").
func play(anim: String) -> void:
	mode = anim
	if body_root != null:
		body_root.rotation.z = 0.0


func squash(strength := 0.2) -> void:
	if body_root == null:
		return
	var tw := create_tween()
	tw.tween_property(body_root, "scale", Vector3(1.0 + strength * 0.6, 1.0 - strength, 1.0 + strength * 0.6), 0.06)
	tw.tween_property(body_root, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func cheer() -> void:
	if body_root == null:
		return
	set_mood("happy")
	_cheer_t = 0.45
	var tw := create_tween()
	tw.tween_property(body_root, "position:y", 0.35, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body_root, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(squash)


## "happy" o "sad": inclina las cejas.
func set_mood(mood: String) -> void:
	if _brows.size() < 2:
		return
	var t := 0.35 if mood == "sad" else 0.0
	_brows[0].rotation.z = -t
	_brows[1].rotation.z = t
