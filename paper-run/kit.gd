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


## How many of the game's pixels make one dp, the phone's own unit (a finger
## is about 44 dp across). The game is drawn at 1280x720 and stretched, so a
## button sized in pixels would be tiny on a phone; size it in dp instead.
static func units(node: Node) -> float:
	var screen := node.get_viewport().get_visible_rect().size
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(node.get_window().size) / maxf(1.0, density)
	return clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0


## The rectangle an Area2D made by `trigger` covers, in world pixels.
static func area_rect(area: Area2D) -> Rect2:
	for child in area.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			var size: Vector2 = child.shape.size
			return Rect2(child.global_position - size / 2.0, size)
	return Rect2(area.global_position, Vector2.ZERO)
