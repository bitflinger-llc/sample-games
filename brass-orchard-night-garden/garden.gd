extends Node2D
## The night garden: a moon, hedges and flowers, drawn on Brass Orchard's
## 420 by 760 table. Brass Orchard places it, scales it and draws the rails,
## bumpers, flippers and ball over it. The flowers and the hedge colour come
## from the `garden.flowers` and `garden.hedge` rules, read when it draws.

const SHAPE := [Vector2(40, 110), Vector2(110, 30), Vector2(310, 30), Vector2(380, 110), Vector2(380, 720), Vector2(40, 720)]


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array(SHAPE), Color("17141f"))
	# The moon, and the sky it lights.
	draw_circle(Vector2(320, 175), 40.0, Color("2c2447"))
	draw_circle(Vector2(320, 175), 22.0, Color("f0ecfa"))
	draw_circle(Vector2(330, 168), 18.0, Color("2c2447"))
	# Hedges along both sides.
	var hedge := Color(str(Variations.rule("garden.hedge", "095e47")))
	for y in range(140, 520, 38):
		draw_circle(Vector2(60, y), 18.0, hedge)
		draw_circle(Vector2(360, y + 19), 18.0, hedge)
	# Flowers: five petals round a pearl middle.
	for flower in Variations.rule("garden.flowers", []):
		var at := Vector2(flower[0], flower[1])
		for petal in 5:
			draw_circle(at + Vector2.from_angle(TAU * petal / 5.0) * 9.0, 7.0, Color(flower[2]))
		draw_circle(at, 5.0, Color("f0ecfa"))
