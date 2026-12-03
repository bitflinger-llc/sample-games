extends Node
## Deepmark: a metroidvania three layers deep (Paper Run, Inkspire, this). It
## writes no movement code. Inkspire made the dash and the climb rules, so
## this layer switches both off at the start and lets relics switch them on
## while the game runs. The cave is laid out so that each power opens the way
## to the next thing.

const Kit := preload("res://layers/paper-run/kit.gd")
const Relic := preload("res://layers/deepmark/relic.gd")

const ROCK := Color("4a3c96")
const LIP := Color("c9bfff")
const GLOW := Color("2ee6c5")


func _ready() -> void:
	Variations.set_rule("climber.dash", false)
	Variations.set_rule("climber.climb", false)
	Variations.set_rule("hero.spawn", Vector2(1250, 600))
	Variations.fill_slot("backdrop", _cave)
	Variations.register_item("relic", _relic)
	Variations.register_item("beacon", _beacon)
	Variations.register_zone("course", _course)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			Variations.emit_event("hud.message", {"text": "Something glows to the west"})
		"relic.found":
			Variations.set_rule("climber." + str(payload.power), true)
			var hint := "You can jump off walls. Remember the two pillars"
			if payload.power == "dash":
				hint = "You can dash (D). The gap to the east is no longer too wide"
			Variations.emit_event("hud.message", {"text": hint})
		"beacon.lit":
			Variations.emit_event("hud.message", {"text": "The beacon is lit. Deepmark is open"})


func _put(zone: Node2D, item_name: String, at: Vector2, power := "") -> void:
	var item: Node2D = Variations.items()[item_name].build.call()
	item.position = at
	if power != "":
		item.power = power
	zone.add_child(item)


func _course() -> Node2D:
	var zone := Node2D.new()
	# The west end and the long floor of the cave.
	zone.add_child(Kit.block(Rect2(200, -200, 100, 1200), ROCK))
	zone.add_child(Kit.block(Rect2(300, 600, 1700, 400), ROCK, LIP))
	# West: steps up to the dash relic, reachable with a plain jump.
	zone.add_child(Kit.block(Rect2(300, 480, 220, 120), ROCK, LIP))
	_put(zone, "relic", Vector2(400, 480), "dash")
	_put(zone, "star", Vector2(620, 520))
	# The two pillars: a chimney to the high ledge, climbable only with the climb.
	zone.add_child(Kit.block(Rect2(760, 100, 30, 420), ROCK))
	zone.add_child(Kit.block(Rect2(880, 100, 30, 420), ROCK))
	zone.add_child(Kit.block(Rect2(910, 100, 330, 30), ROCK, LIP))
	_put(zone, "beacon", Vector2(1150, 100))
	_put(zone, "star", Vector2(835, 60))
	# East: a gap too wide to jump, then the climb relic.
	zone.add_child(Kit.block(Rect2(2420, 600, 800, 400), ROCK, LIP))
	_put(zone, "star", Vector2(2210, 440))
	_put(zone, "banner", Vector2(2480, 600))
	_put(zone, "relic", Vector2(3050, 600), "climb")
	zone.add_child(Kit.block(Rect2(3220, -200, 100, 1200), ROCK))
	return zone


func _relic() -> Node2D:
	return Relic.new()


func _beacon() -> Node2D:
	var beacon := Node2D.new()
	beacon.add_child(Kit.shape(Kit.rect_points(Vector2(14, 70)), LIP, Vector2(-7, -70)))
	var flame := Kit.shape(PackedVector2Array([Vector2(0, -120), Vector2(22, -78), Vector2(0, -66), Vector2(-22, -78)]), Color("3a2f6e"))
	beacon.add_child(flame)
	var touch := Kit.trigger(Vector2(60, 120), func(_hero: Node) -> void:
		if flame.color != GLOW:
			flame.color = GLOW
			Variations.emit_event("beacon.lit", {}))
	touch.position = Vector2(0, -60)
	beacon.add_child(touch)
	return beacon


## The backdrop slot, filled with a dark wall so the paper hills are gone.
func _cave() -> Node2D:
	var cave := Node2D.new()
	cave.add_child(Kit.shape(Kit.rect_points(Vector2(4000, 2000)), Color("211b33"), Vector2(-1000, -600)))
	for i in 14:
		cave.add_child(Kit.shape(Kit.rect_points(Vector2(60 + (i * 37) % 90, 300 + (i * 53) % 260)), Color("2c2447"), Vector2(i * 110 - 60, -40)))
	return cave
