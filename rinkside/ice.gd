extends Control
## The parts of the rink that don't move: the ice, the lines, the boards, the
## goals and the crowd. Drawn once for each rink and each shape of screen.

var rink: Control               # rink.gd


func _draw() -> void:
	var game: RefCounted = rink.game
	var tint: Dictionary = rink.tint
	draw_rect(Rect2(Vector2.ZERO, size), tint.ice.darkened(0.45))
	draw_set_transform_matrix(rink.view)
	var whole := Rect2(Vector2.ZERO, game.RINK)
	var round_: float = game.corner_radius()
	# The boards, lit from above, then the ice inside them.
	_plate(whole.grow(10.0), round_ + 34.0, tint.line.darkened(0.45))
	_plate(whole, round_ + 24.0, tint.line)
	_plate(whole.grow(-game.EDGE + 5.0), round_ + 5.0, tint.line.lightened(0.35))
	_plate(whole.grow(-game.EDGE), round_, tint.ice)
	var middle: Vector2 = game.RINK / 2.0
	# Scratches where people have skated, the same every time.
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	for i in 46:
		var at := Vector2(luck.randf_range(120, 1160), luck.randf_range(80, 640))
		draw_arc(at, luck.randf_range(40, 190), luck.randf_range(0, TAU), luck.randf_range(0, TAU), 14, Color(tint.ink, luck.randf_range(0.02, 0.055)), 2.0)
	for patch in game.patches:
		var snow: bool = patch.slide < 0.6
		draw_circle(patch.at, patch.r, Color(tint.ink, 0.2) if snow else tint.ice.darkened(0.45))
		if snow:
			for i in 26:
				draw_circle(patch.at + Vector2.from_angle(luck.randf() * TAU) * patch.r * sqrt(luck.randf()) * 0.94, luck.randf_range(3, 7), Color(tint.ink, 0.3))
		else:
			for i in 4:
				draw_arc(patch.at, patch.r * (0.35 + 0.17 * i), -2.4 + i * 0.2, -1.2 + i * 0.1, 12, Color(tint.ink, 0.25), 3.0)
	draw_line(Vector2(middle.x, game.EDGE), Vector2(middle.x, game.RINK.y - game.EDGE), tint.line, 5.0)
	draw_arc(middle, 110.0, 0.0, TAU, 64, tint.line, 5.0, true)
	draw_circle(middle, 9.0, tint.line)
	for left in [true, false]:
		var side: Color = tint.you if left else tint.bot
		var x: float = game.EDGE if left else game.RINK.x - game.EDGE
		var half: float = (game.goal_width if left else game.their_goal_width) / 2.0
		var turn := 0.0 if left else PI
		# The crease in front of the goal, and the net behind it.
		var crease := PackedVector2Array()
		for i in 25:
			crease.append(Vector2(x, middle.y) + Vector2(cos(turn - PI / 2.0 + PI * i / 24.0) * 100.0, sin(turn - PI / 2.0 + PI * i / 24.0) * (half + 14.0)))
		draw_colored_polygon(crease, Color(side, 0.16))
		draw_polyline(crease, Color(side, 0.8), 4.0, true)
		var net := Rect2(-12.0 if left else x, middle.y - half, game.EDGE + 12.0, half * 2.0)
		draw_rect(net, tint.ice.darkened(0.55))
		var across := net.position.y
		while across <= net.end.y:
			draw_line(Vector2(net.position.x, across), Vector2(net.end.x, across), Color(side, 0.55), 2.0)
			across += half * 2.0 / 14.0
		for i in 3:
			var down := net.position.x + net.size.x * i / 3.0
			draw_line(Vector2(down, net.position.y), Vector2(down, net.end.y), Color(side, 0.55), 2.0)
		for end in [-1.0, 1.0]:
			draw_circle(Vector2(x, middle.y + half * end), 11.0, side)
			draw_circle(Vector2(x, middle.y + half * end), 5.0, side.lightened(0.5))
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _plate(box: Rect2, r: float, colour: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(int(r))
	style.corner_detail = 16
	draw_style_box(style, box)
