extends RefCounted
## 2D building blocks any layer on Paper Run may use.

const INK := Color("2b2a33")


static func rect_points(size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])


static func shape(points: PackedVector2Array, colour: Color, at := Vector2.ZERO) -> Polygon2D:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = colour
	polygon.position = at
	return polygon


## A solid block with a paper shadow. `rect` is in world pixels.
static func block(rect: Rect2, colour: Color, lip := Color.TRANSPARENT) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	var shadow := shape(rect_points(rect.size), Color(INK, 0.18), Vector2(8, 8))
	shadow.z_index = -1
	body.add_child(shadow)
	body.add_child(shape(rect_points(rect.size), colour))
	if lip.a > 0.0:
		body.add_child(shape(rect_points(Vector2(rect.size.x, 14)), lip))
	var box := RectangleShape2D.new()
	box.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = box
	collider.position = rect.size / 2.0
	body.add_child(collider)
	return body


## An area centred on its position that calls `on_touch(hero)` when the hero enters.
static func trigger(size: Vector2, on_touch: Callable) -> Area2D:
	var area := Area2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	var collider := CollisionShape2D.new()
	collider.shape = box
	area.add_child(collider)
	area.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("hero"):
			on_touch.call(body))
	return area


static func star_points(outer: float, inner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := outer if i % 2 == 0 else inner
		points.append(Vector2.from_angle(-PI / 2.0 + TAU * i / 10.0) * radius)
	return points
