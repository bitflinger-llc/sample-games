extends Node
## Inkspire: a precision platformer built on Paper Run. The hero slot is
## filled with a climber that extends the parent's hero, the course zone is
## replaced with four short trials, and the parent's stars, spikes, counter
## and touch pad are used as they are.

const Kit := preload("res://layers/paper-run/kit.gd")
const Climber := preload("res://layers/inkspire/climber.gd")

const WALL := Color("3a2f6e")
const FLOOR := Color("24448f")
const LIP := Color("789ff1")


func _ready() -> void:
	Variations.set_rule("climber.dash", true)
	Variations.set_rule("climber.climb", true)
	Variations.set_rule("climber.dash_speed", 950.0)
	Variations.set_rule("climber.dash_time", 0.16)
	Variations.set_rule("climber.slide", 140.0)
	Variations.set_rule("hero.spawn", Vector2(120, 600))
	Variations.fill_slot("hero", func() -> Node2D: return Climber.new())
	Variations.register_item("banner", _banner)
	Variations.register_zone("course", _course)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "world.ready":
			Variations.emit_event("hud.message", {"text": "D dashes. Jump off walls to climb"}))


func _put(zone: Node2D, item_name: String, at: Vector2) -> void:
	var item: Node2D = Variations.items()[item_name].build.call()
	item.position = at
	zone.add_child(item)


func _course() -> Node2D:
	var zone := Node2D.new()
	# Trial one: a gap too wide to jump. Jump, then dash.
	zone.add_child(Kit.block(Rect2(-300, 600, 1000, 400), FLOOR, LIP))
	zone.add_child(Kit.block(Rect2(1130, 600, 500, 400), FLOOR, LIP))
	_put(zone, "star", Vector2(915, 430))
	_put(zone, "banner", Vector2(1200, 600))
	# Trial two: a chimney. Jump from wall to wall up to the high road.
	zone.add_child(Kit.block(Rect2(1380, 180, 30, 340), WALL))
	zone.add_child(Kit.block(Rect2(1500, 300, 500, 700), FLOOR, LIP))
	_put(zone, "star", Vector2(1455, 240))
	_put(zone, "banner", Vector2(1620, 300))
	# Trial three: spikes below, small ledges above.
	zone.add_child(Kit.block(Rect2(2000, 600, 700, 400), FLOOR))
	for i in 5:
		_put(zone, "spike", Vector2(2080 + i * 130, 600))
	zone.add_child(Kit.block(Rect2(2170, 380, 70, 24), WALL))
	zone.add_child(Kit.block(Rect2(2440, 330, 70, 24), WALL))
	_put(zone, "star", Vector2(2320, 240))
	zone.add_child(Kit.block(Rect2(2700, 600, 900, 400), FLOOR, LIP))
	_put(zone, "banner", Vector2(2760, 600))
	# Trial four: dash upward to a ledge, then over a wall.
	zone.add_child(Kit.block(Rect2(3050, 400, 30, 200), WALL))
	_put(zone, "star", Vector2(3065, 330))
	# The flag that ends the course.
	zone.add_child(Kit.shape(Kit.rect_points(Vector2(10, 260)), Kit.INK, Vector2(3450, 340)))
	zone.add_child(Kit.shape(PackedVector2Array([Vector2(10, 0), Vector2(120, 40), Vector2(10, 80)]), Color("f6b93b"), Vector2(3450, 340)))
	var finish := Kit.trigger(Vector2(60, 300), func(_hero: Node) -> void:
		Variations.emit_event("course.done", {})
		Variations.emit_event("hud.message", {"text": "Course clear"}))
	finish.position = Vector2(3450, 450)
	zone.add_child(finish)
	return zone


## A banner the hero returns to after a fall.
func _banner() -> Node2D:
	var banner := Node2D.new()
	banner.add_child(Kit.shape(Kit.rect_points(Vector2(6, 90)), Kit.INK, Vector2(-3, -90)))
	var cloth := Kit.shape(PackedVector2Array([Vector2(3, -90), Vector2(46, -78), Vector2(3, -62)]), Color("f0ecfa"))
	banner.add_child(cloth)
	var touch := Kit.trigger(Vector2(50, 100), func(hero: Node) -> void:
		if hero.spawn != banner.global_position:
			hero.spawn = banner.global_position
			cloth.color = Color("e3386b")
			Variations.emit_event("banner.reached", {"at": banner.global_position}))
	touch.position = Vector2(0, -50)
	banner.add_child(touch)
	return banner
