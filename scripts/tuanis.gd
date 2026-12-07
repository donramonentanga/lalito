extends Node3D
## Tuanis: la bola mascota (personaje principal de ambos modos).
## Cara fija hacia +Z; una "cáscara" con estrellitas gira para mostrar que rueda.

const Mk = preload("res://scripts/mk.gd")

const BODY_COLOR := Color(0.2, 0.68, 0.98)
const SPOT_COLOR := Color(1.0, 0.84, 0.2)

var radius := 0.5
var body_root: Node3D
var shell: Node3D
var _mouth: MeshInstance3D
var _pupils: Array[MeshInstance3D] = []
var _mood := "happy"


func _init(r := 0.5) -> void:
	radius = r


func _ready() -> void:
	body_root = Node3D.new()
	add_child(body_root)
	var r := radius
	body_root.add_child(Mk.sphere(r, BODY_COLOR, Vector3.ZERO, 0.35))
	# Estrellitas que giran (indican el rodar)
	shell = Node3D.new()
	body_root.add_child(shell)
	var dirs := [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0.3, -1), Vector3(0, -0.4, -1),
		Vector3(1, 0.5, -0.4), Vector3(-1, 0.5, -0.4), Vector3(1, -0.6, 0.1), Vector3(-1, -0.6, 0.1)]
	for d in dirs:
		var n: Vector3 = d.normalized()
		var spot := Mk.sphere(r * 0.13, SPOT_COLOR, n * r * 0.97, 0.4)
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
		spot.basis = Basis.looking_at(n, up) * Basis.from_scale(Vector3(1, 1, 0.45))
		shell.add_child(spot)
	# Cara
	var face := Node3D.new()
	body_root.add_child(face)
	for sx in [-1.0, 1.0]:
		face.add_child(Mk.sphere(r * 0.23, Color.WHITE, Vector3(sx * r * 0.34, r * 0.2, r * 0.82), 0.3))
		var pupil := Mk.sphere(r * 0.12, Color(0.08, 0.07, 0.15), Vector3(sx * r * 0.33, r * 0.2, r * 1.0), 0.2)
		face.add_child(pupil)
		_pupils.append(pupil)
		var cheek := Mk.sphere(r * 0.12, Color(1.0, 0.55, 0.55), Vector3(sx * r * 0.58, -r * 0.12, r * 0.76), 0.6)
		cheek.scale = Vector3(1, 0.7, 0.4)
		face.add_child(cheek)
	var mouth_mesh := CapsuleMesh.new()
	mouth_mesh.radius = r * 0.06
	mouth_mesh.height = r * 0.38
	_mouth = Mk.mesh(mouth_mesh, Color(0.25, 0.05, 0.1), Vector3(0, -r * 0.27, r * 0.93), 0.4)
	_mouth.rotation.z = PI * 0.5
	face.add_child(_mouth)


## Gira las estrellitas como si la bola rodara hacia -Z (o hacia +X si side=true).
func roll(amount: float, side := false) -> void:
	if shell == null:
		return
	if side:
		shell.rotation.z -= amount
	else:
		shell.rotation.x -= amount


## Aplastamiento al rebotar o aterrizar.
func squash(strength := 0.25) -> void:
	if body_root == null:
		return
	var tw := create_tween()
	tw.tween_property(body_root, "scale", Vector3(1.0 + strength, 1.0 - strength, 1.0 + strength), 0.06)
	tw.tween_property(body_root, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Salto de alegría (para festejar).
func cheer() -> void:
	if body_root == null:
		return
	set_mood("happy")
	var tw := create_tween()
	tw.tween_property(body_root, "position:y", radius * 1.2, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(body_root, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(squash)


## "happy" o "sad": cambia la boca y la mirada.
func set_mood(mood: String) -> void:
	_mood = mood
	if _mouth == null:
		return
	if mood == "sad":
		_mouth.scale = Vector3(1.0, 0.6, 1.0)
		_mouth.position.y = -radius * 0.34
		for p in _pupils:
			p.position.y = radius * 0.12
	else:
		_mouth.scale = Vector3.ONE
		_mouth.position.y = -radius * 0.27
		for p in _pupils:
			p.position.y = radius * 0.2
