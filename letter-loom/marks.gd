extends Control
## Small drawn signs: star, hollow star, tick, lock, dot, ring.

var kind := "star"
var colour := Color.WHITE


func _draw() -> void:
	sign_on(self, kind, size / 2.0, size.x / 2.0, colour)


static func sign_on(canvas: CanvasItem, what: String, at: Vector2, r: float, tone: Color) -> void:
	var thick := maxf(1.5, r * 0.2)
	match what:
		"star", "hollow":
			var points := PackedVector2Array()
			for i in 10:
				points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r * (0.95 if i % 2 == 0 else 0.42))
			if what == "star":
				canvas.draw_colored_polygon(points, tone)
			else:
				points.append(points[0])
				canvas.draw_polyline(points, tone, thick * 0.8, true)
		"tick":
			canvas.draw_polyline(PackedVector2Array([at + Vector2(-0.65, 0.05) * r, at + Vector2(-0.15, 0.55) * r, at + Vector2(0.7, -0.55) * r]), tone, thick * 1.3, true)
		"lock":
			canvas.draw_arc(at + Vector2(0, -0.15) * r, r * 0.42, PI, TAU, 12, tone, thick, true)
			canvas.draw_rect(Rect2(at + Vector2(-0.6, -0.12) * r, Vector2(1.2, 0.95) * r), tone)
		"dot":
			canvas.draw_circle(at, r * 0.5, tone)
		"ring":
			canvas.draw_arc(at, r * 0.6, 0.0, TAU, 20, tone, thick, true)
		"arrow":
			canvas.draw_polyline(PackedVector2Array([at + Vector2(-0.35, -0.6) * r, at + Vector2(0.4, 0.0) * r, at + Vector2(-0.35, 0.6) * r]), tone, thick, true)
