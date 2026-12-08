extends RefCounted
## Íconos dibujados por código para el menú (no dependen de emojis ni de fuentes,
## así se ven igual en Android, en la web y en la computadora).

## Un ícono: kind = "cubes", "music", "play", "star", "trophy", "speaker", "gear", "pause".
class Icon extends Control:
	var kind := "star"
	var color := Color.WHITE
	var muted := false
	var dim := false   # true = ícono gris (logro o estrella sin ganar)

	func _init(k := "star", c := Color.WHITE, min_size := Vector2(48, 48)) -> void:
		kind = k
		color = c
		custom_minimum_size = min_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size
		var u := minf(s.x, s.y)
		var o := (s - Vector2(u, u)) * 0.5
		match kind:
			"cubes":
				_cube(o + Vector2(0.08, 0.42) * u, u * 0.36, Color(0.25, 0.5, 0.98))
				_cube(o + Vector2(0.52, 0.42) * u, u * 0.36, Color(0.3, 0.8, 0.3))
				_cube(o + Vector2(0.3, 0.08) * u, u * 0.36, Color(0.95, 0.25, 0.25))
				_cube(o + Vector2(0.3, 0.6) * u, u * 0.36, Color(1.0, 0.82, 0.15))
			"music":
				_tile(o + Vector2(0.05, 0.7) * u, Vector2(0.4, 0.18) * u, Color(0.85, 0.35, 0.95))
				_tile(o + Vector2(0.5, 0.74) * u, Vector2(0.4, 0.18) * u, Color(0.3, 0.85, 0.95))
				_note(o + Vector2(0.28, 0.55) * u, u, Color(1.0, 0.85, 0.2))
				_note(o + Vector2(0.68, 0.45) * u, u, Color(1.0, 0.85, 0.2))
			"play":
				draw_circle(o + Vector2(u, u) * 0.5, u * 0.48, Color(1, 1, 1, 0.95))
				var c := o + Vector2(u, u) * 0.5
				draw_colored_polygon(PackedVector2Array([c + Vector2(-0.14, -0.2) * u, c + Vector2(0.22, 0) * u, c + Vector2(-0.14, 0.2) * u]), color)
			"star":
				var c2 := o + Vector2(u, u) * 0.5
				var pts := PackedVector2Array()
				for i in 10:
					var r := u * (0.48 if i % 2 == 0 else 0.2)
					var a := -PI / 2 + i * PI / 5
					pts.append(c2 + Vector2(cos(a), sin(a)) * r)
				draw_colored_polygon(pts, Color(0.6, 0.62, 0.7) if dim else Color(1.0, 0.82, 0.15))
				draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.4, 0.42, 0.5) if dim else Color(0.75, 0.45, 0.05), maxf(1.0, u * 0.04))
			"trophy":
				var gold := Color(0.62, 0.64, 0.72) if dim else Color(1.0, 0.78, 0.15)
				var cx := o.x + u * 0.5
				draw_colored_polygon(PackedVector2Array([Vector2(cx - u * 0.3, o.y + u * 0.08), Vector2(cx + u * 0.3, o.y + u * 0.08), Vector2(cx + u * 0.18, o.y + u * 0.5), Vector2(cx - u * 0.18, o.y + u * 0.5)]), gold)
				draw_arc(Vector2(cx - u * 0.3, o.y + u * 0.25), u * 0.12, PI * 0.5, PI * 1.5, 12, gold, u * 0.06)
				draw_arc(Vector2(cx + u * 0.3, o.y + u * 0.25), u * 0.12, -PI * 0.5, PI * 0.5, 12, gold, u * 0.06)
				draw_rect(Rect2(cx - u * 0.06, o.y + u * 0.5, u * 0.12, u * 0.2), gold.darkened(0.15))
				draw_rect(Rect2(cx - u * 0.24, o.y + u * 0.7, u * 0.48, u * 0.14), Color(0.55, 0.3, 0.12))
			"gear":
				var c3 := o + Vector2(u, u) * 0.5
				var gpts := PackedVector2Array()
				for i in 16:
					var r3 := u * (0.44 if i % 2 == 0 else 0.33)
					var a0 := i * TAU / 16.0
					gpts.append(c3 + Vector2(cos(a0 - 0.12), sin(a0 - 0.12)) * r3)
					gpts.append(c3 + Vector2(cos(a0 + 0.12), sin(a0 + 0.12)) * r3)
				draw_colored_polygon(gpts, Color.WHITE)
				draw_circle(c3, u * 0.14, Color(0.16, 0.46, 0.96))
			"pause":
				draw_rect(Rect2(o + Vector2(0.2, 0.15) * u, Vector2(0.2, 0.7) * u), Color.WHITE)
				draw_rect(Rect2(o + Vector2(0.6, 0.15) * u, Vector2(0.2, 0.7) * u), Color.WHITE)
			"speaker":
				var w := Color.WHITE
				draw_colored_polygon(PackedVector2Array([o + Vector2(0.15, 0.38) * u, o + Vector2(0.32, 0.38) * u, o + Vector2(0.55, 0.18) * u, o + Vector2(0.55, 0.82) * u, o + Vector2(0.32, 0.62) * u, o + Vector2(0.15, 0.62) * u]), w)
				if muted:
					draw_line(o + Vector2(0.66, 0.36) * u, o + Vector2(0.9, 0.64) * u, w, u * 0.08)
					draw_line(o + Vector2(0.9, 0.36) * u, o + Vector2(0.66, 0.64) * u, w, u * 0.08)
				else:
					draw_arc(o + Vector2(0.55, 0.5) * u, u * 0.16, -0.9, 0.9, 10, w, u * 0.07)
					draw_arc(o + Vector2(0.55, 0.5) * u, u * 0.3, -0.9, 0.9, 12, w, u * 0.07)

	func _cube(p: Vector2, w: float, c: Color) -> void:
		draw_rect(Rect2(p, Vector2(w, w)), c)
		draw_rect(Rect2(p, Vector2(w, w * 0.22)), c.lightened(0.35))
		draw_rect(Rect2(p + Vector2(w * 0.78, 0), Vector2(w * 0.22, w)), c.darkened(0.25))
		draw_rect(Rect2(p, Vector2(w, w)), c.darkened(0.45), false, maxf(1.0, w * 0.05))

	func _tile(p: Vector2, sz: Vector2, c: Color) -> void:
		draw_rect(Rect2(p, sz), c)
		draw_rect(Rect2(p, Vector2(sz.x, sz.y * 0.3)), c.lightened(0.35))
		draw_rect(Rect2(p, sz), c.darkened(0.4), false, maxf(1.0, sz.y * 0.08))

	func _note(p: Vector2, u: float, c: Color) -> void:
		draw_circle(p, u * 0.09, c)
		draw_line(p + Vector2(u * 0.08, 0), p + Vector2(u * 0.08, -u * 0.38), c, u * 0.05)
		draw_line(p + Vector2(u * 0.08, -u * 0.38), p + Vector2(u * 0.2, -u * 0.28), c, u * 0.05)
