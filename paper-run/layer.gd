extends Node
## Paper Run: a 2D root. A side-scrolling course made of cut paper, with the
## same shape as Starter World so its children work the same way: rules for
## how the hero moves, a `course` zone, items, and slots for the hero and the
## backdrop.
##
## Events: start, world.ready {world, hero, pad, camera}, hero.physics,
## hero.jumped, hero.hurt, collected {item}, stomped, course.done,
## score.reset, hud.message {text}.

const Kit := preload("res://layers/paper-run/kit.gd")
const Hero := preload("res://layers/paper-run/hero.gd")
const Pad := preload("res://layers/paper-run/pad.gd")
const Backdrop := preload("res://layers/paper-run/backdrop.gd")

const GROUND := [[-300, 1400], [1300, 900], [2400, 500], [3100, 300], [3600, 900], [4700, 1100]]
const PLATFORMS := [[500, 460, 180], [760, 350, 180], [1560, 470, 200], [2050, 430, 150], [2940, 480, 130], [3440, 410, 130], [3900, 450, 200], [4190, 330, 200]]
const STARS := [[590, 410], [850, 300], [1200, 440], [1660, 420], [2125, 380], [2300, 450], [2650, 560], [3005, 430], [3505, 360], [4000, 400], [4290, 280], [4600, 450], [5100, 560]]
const SPIKES := [[1800, 600], [3950, 600]]
const WALKERS := [[1480, 600], [2620, 600], [4250, 600], [5000, 600]]
const FLAG_X := 5500.0

var world: Node2D
var hero: CharacterBody2D
var pad: CanvasLayer
var camera: Camera2D
var _backdrop: Node2D
var _counter: Label
var _message: Label
var _collected := 0
var _goal := 0
var _said := 0


func _ready() -> void:
	Variations.set_rule("hero.speed", 330.0)
	Variations.set_rule("hero.jump", 720.0)
	Variations.set_rule("hero.double_jump", false)
	Variations.set_rule("hero.spawn", Vector2(120, 600))
	Variations.set_rule("world.gravity", 1700.0)
	Variations.set_rule("world.fall_limit", 900.0)
	Variations.set_rule("camera.follow", true)
	Variations.set_rule("camera.centre", Vector2(640, 360))
	Variations.fill_slot("hero", func() -> Node2D: return Hero.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Backdrop.new())
	Variations.register_item("star", _star)
	Variations.register_item("spike", _spike)
	Variations.register_item("walker", _walker)
	Variations.register_zone("course", _course)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"start":
			_build()
		"collected":
			_collected += 1
			_show_count()
			if _goal > 0 and _collected == _goal:
				Variations.emit_event("hud.message", {"text": "Every star"})
		"score.reset":
			_collected = 0
			_show_count()
		"hud.message":
			_say(payload.get("text", ""))


func _build() -> void:
	var behind := CanvasLayer.new()
	behind.layer = -10
	add_child(behind)
	_backdrop = Variations.slot("backdrop").build.call()
	behind.add_child(_backdrop)
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	pad = Pad.new()
	for zone_name in Variations.zones():
		var zone: Node2D = Variations.zones()[zone_name].build.call()
		zone.name = zone_name
		world.add_child(zone)
	hero = Variations.slot("hero").build.call()
	hero.pad = pad
	hero.spawn = Variations.rule("hero.spawn")
	world.add_child(hero)
	camera = Camera2D.new()
	camera.position = Variations.rule("camera.centre")
	world.add_child(camera)
	camera.make_current()
	_hud()
	add_child(pad)
	_goal = get_tree().get_nodes_in_group("star").size()
	_show_count()
	Variations.emit_event("world.ready", {"world": world, "hero": hero, "pad": pad, "camera": camera})


func _process(_delta: float) -> void:
	if camera == null:
		return
	if Variations.rule("camera.follow", true):
		camera.position.x = hero.position.x + 220.0
	if "scroll" in _backdrop:
		_backdrop.scroll = camera.position.x


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_counter = _label(layer, 30)
	_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_counter.offset_right = -28
	_counter.offset_top = 20
	_message = _label(layer, 30)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.offset_top = 84


func _label(layer: CanvasLayer, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Jewel.PEARL)
	label.add_theme_color_override("font_outline_color", Jewel.INK)
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)
	return label


func _show_count() -> void:
	if _goal > 0:
		_counter.text = "%d of %d" % [_collected, _goal]
	else:
		_counter.text = str(_collected) if _collected > 0 else ""


func _say(text: String) -> void:
	_said += 1
	var mine := _said
	_message.text = text
	await get_tree().create_timer(4.0).timeout
	if mine == _said:
		_message.text = ""


## Builds one of a registered item at a place. `Variations.make_item` is typed
## for 3D, so a 2D game calls the item's builder itself.
func _place(zone: Node2D, item_name: String, at: Vector2) -> void:
	var item: Node2D = Variations.items()[item_name].build.call()
	item.position = at
	zone.add_child(item)


func _course() -> Node2D:
	var zone := Node2D.new()
	for strip in GROUND:
		zone.add_child(Kit.block(Rect2(strip[0], 600, strip[1], 400), Color("3f7d6b"), Color("6fae96")))
	for ledge in PLATFORMS:
		zone.add_child(Kit.block(Rect2(ledge[0], ledge[1], ledge[2], 30), Color("d99a3c"), Color("f0c66e")))
	for at in STARS:
		_place(zone, "star", Vector2(at[0], at[1]))
	for at in SPIKES:
		_place(zone, "spike", Vector2(at[0], at[1]))
	for at in WALKERS:
		_place(zone, "walker", Vector2(at[0], at[1]))
	# The flag that ends the course.
	zone.add_child(Kit.shape(Kit.rect_points(Vector2(10, 260)), Kit.INK, Vector2(FLAG_X, 340)))
	zone.add_child(Kit.shape(PackedVector2Array([Vector2(10, 0), Vector2(120, 40), Vector2(10, 80)]), Color("e8503a"), Vector2(FLAG_X, 340)))
	var finish := Kit.trigger(Vector2(60, 300), func(_hero: Node) -> void:
		Variations.emit_event("course.done", {})
		Variations.emit_event("hud.message", {"text": "Course clear"}))
	finish.position = Vector2(FLAG_X, 450)
	zone.add_child(finish)
	return zone


func _star() -> Node2D:
	var star := Node2D.new()
	star.add_to_group("star")
	star.add_child(Kit.shape(Kit.star_points(22, 10), Color(Kit.INK, 0.18), Vector2(4, 4)))
	star.add_child(Kit.shape(Kit.star_points(22, 10), Color("f2b930")))
	star.add_child(Kit.trigger(Vector2(44, 44), func(_hero: Node) -> void:
		if star.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "star"})
		star.queue_free()))
	star.tree_entered.connect(func() -> void:
		var bob := star.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(star, "position:y", star.position.y - 10.0, 0.7)
		bob.tween_property(star, "position:y", star.position.y, 0.7))
	return star


func _spike() -> Node2D:
	var spike := Node2D.new()
	for i in 4:
		var x := -60.0 + i * 30.0
		spike.add_child(Kit.shape(PackedVector2Array([Vector2(x, 0), Vector2(x + 15, -34), Vector2(x + 30, 0)]), Kit.INK))
	var touch := Kit.trigger(Vector2(104, 24), func(body: Node) -> void: body.hurt())
	touch.position = Vector2(0, -14)
	spike.add_child(touch)
	return spike


## A walker paces back and forth. Land on it to squash it; walk into it and
## you start again.
func _walker() -> Node2D:
	var walker := Node2D.new()
	walker.add_child(Kit.shape(Kit.rect_points(Vector2(46, 36)), Color(Kit.INK, 0.18), Vector2(-17, -30)))
	walker.add_child(Kit.shape(Kit.rect_points(Vector2(46, 36)), Color("6b4f9a"), Vector2(-23, -36)))
	for x in [-10.0, 10.0]:
		walker.add_child(Kit.shape(Kit.rect_points(Vector2(8, 10)), Color("f3ead7"), Vector2(x - 4, -28)))
	var touch := Kit.trigger(Vector2(46, 36), func(body: Node) -> void:
		if walker.is_queued_for_deletion():
			return
		if body.velocity.y > 120.0 and body.position.y < walker.position.y - 14.0:
			body.velocity.y = -520.0
			Variations.emit_event("stomped", {})
			walker.queue_free()
		else:
			body.hurt())
	touch.position = Vector2(0, -18)
	walker.add_child(touch)
	walker.tree_entered.connect(func() -> void:
		var pace := walker.create_tween().set_loops()
		pace.tween_property(walker, "position:x", walker.position.x + 150.0, 1.6)
		pace.tween_property(walker, "position:x", walker.position.x, 1.6))
	return walker
