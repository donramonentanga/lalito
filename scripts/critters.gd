extends RefCounted
## Animalitos animados para el paisaje: pájaros y mariposas.

const Mk = preload("res://scripts/mk.gd")


## Pájaro que cruza el cielo aleteando. Al salir del rango vuelve a entrar por el otro lado.
class Bird extends Node3D:
	var speed := 2.5
	var x_min := -20.0
	var x_max := 20.0
	var base_y := 8.0
	var _t := 0.0
	var _wings: Array[Node3D] = []

	func _init(color := Color(0.15, 0.15, 0.2), size := 1.0) -> void:
		scale = Vector3.ONE * size
		# Se ve de frente: cuerpo pequeño y alas abiertas a los lados (silueta en "V")
		var body := Mk.sphere(0.1, color, Vector3.ZERO, 0.8)
		add_child(body)
		for sx in [-1.0, 1.0]:
			var pivot := Node3D.new()
			add_child(pivot)
			var wing := Mk.box(Vector3(0.55, 0.05, 0.16), color, Vector3(sx * 0.28, 0, 0))
			pivot.add_child(wing)
			_wings.append(pivot)
		_t = randf() * 10.0

	func _process(delta: float) -> void:
		_t += delta
		position.x += speed * delta
		if speed > 0.0 and position.x > x_max:
			position.x = x_min
		elif speed < 0.0 and position.x < x_min:
			position.x = x_max
		position.y = base_y + sin(_t * 1.3) * 0.4
		var flap := 0.35 + sin(_t * 8.0) * 0.55
		_wings[0].rotation.z = -flap
		_wings[1].rotation.z = flap


## Mariposa que revolotea alrededor de un punto.
class Butterfly extends Node3D:
	var center := Vector3.ZERO
	var radius := 1.2
	var _t := 0.0
	var _wings: Array[Node3D] = []

	func _init(color := Color(1.0, 0.6, 0.1)) -> void:
		var body := Mk.box(Vector3(0.03, 0.03, 0.14), Color(0.1, 0.08, 0.08))
		add_child(body)
		for sx in [-1.0, 1.0]:
			var pivot := Node3D.new()
			add_child(pivot)
			pivot.add_child(Mk.box(Vector3(0.16, 0.01, 0.14), color, Vector3(sx * 0.08, 0, -0.02)))
			pivot.add_child(Mk.box(Vector3(0.1, 0.01, 0.08), color.darkened(0.2), Vector3(sx * 0.06, 0, 0.07)))
			_wings.append(pivot)
		_t = randf() * 10.0

	func _process(delta: float) -> void:
		_t += delta
		var p := center + Vector3(sin(_t * 0.7) * radius, sin(_t * 1.9) * 0.3 + 0.2, sin(_t * 1.1) * radius * 0.6)
		var dir := p - position
		position = p
		if dir.length() > 0.0001:
			rotation.y = atan2(dir.x, dir.z)
		var flap := sin(_t * 22.0) * 0.9
		_wings[0].rotation.z = flap
		_wings[1].rotation.z = -flap
