extends Node
## Dojo Duel: a one-on-one fighter built on Paper Run. The course becomes an
## arena, the camera stops following, the hero slot holds a fighter, and the
## layer adds a rival, two buttons on the parent's pad, health bars and
## rounds. Running, jumping and gravity are still the parent's.

const Kit := preload("res://layers/paper-run/kit.gd")
const Fighter := preload("res://layers/dojo-duel/fighter.gd")
const Hall := preload("res://layers/dojo-duel/hall.gd")

const LEFT := Vector2(420, 600)
const RIGHT := Vector2(860, 600)

var _you: CharacterBody2D
var _rival: CharacterBody2D
var _bars: Control
var _wins := [0, 0]


func _ready() -> void:
	Variations.set_rule("hero.speed", 290.0)
	Variations.set_rule("hero.jump", 640.0)
	Variations.set_rule("hero.spawn", LEFT)
	Variations.set_rule("camera.follow", false)
	Variations.set_rule("fight.punch", 8.0)
	Variations.set_rule("fight.kick", 13.0)
	# Each fighter's health at the start of a round.
	Variations.set_rule("fight.health", 100.0)
	Variations.fill_slot("hero", func() -> Node2D: return Fighter.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Hall.new())
	Variations.register_zone("course", _arena)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_you = payload.hero
			_rival = Fighter.new()
			_rival.rival = true
			_rival.colour = Color("3b3b46")
			_rival.trim = Color("d9362b")
			_rival.spawn = RIGHT
			_rival.foe = _you
			_you.foe = _rival
			payload.world.add_child(_rival)
			payload.pad.add_button("punch", "P", KEY_J)
			payload.pad.add_button("kick", "K", KEY_K)
			_bars = Control.new()
			_bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_bars.draw.connect(_draw_bars)
			var layer := CanvasLayer.new()
			add_child(layer)
			layer.add_child(_bars)
			Variations.emit_event("hud.message", {"text": "Round one"})
		"fight.hit":
			_bars.queue_redraw()
		"fight.ko":
			var you_lost: bool = payload.loser == _you
			_wins[1 if you_lost else 0] += 1
			_bars.queue_redraw()
			Variations.emit_event("hud.message", {"text": "Knocked down" if you_lost else "You win the round"})
			await get_tree().create_timer(3.0).timeout
			if is_instance_valid(_you):
				_you.stand(LEFT)
				_rival.stand(RIGHT)
				_bars.queue_redraw()
				Variations.emit_event("hud.message", {"text": "Round %d" % (_wins[0] + _wins[1] + 1)})


func _draw_bars() -> void:
	var width := _bars.size.x
	var long := width * 0.36
	var font := ThemeDB.fallback_font
	for side in 2:
		var fighter: CharacterBody2D = _you if side == 0 else _rival
		var x := 40.0 if side == 0 else width - 40.0 - long
		_bars.draw_rect(Rect2(x - 4, 26, long + 8, 36), Color("24120f"))
		var fill: float = long * fighter.health / float(Variations.rule("fight.health", 100.0))
		var left := x if side == 0 else x + long - fill
		_bars.draw_rect(Rect2(left, 30, fill, 28), Color("f2b930") if fighter.health > 0.3 * float(Variations.rule("fight.health", 100.0)) else Color("d9362b"))
		_bars.draw_string(font, Vector2(x, 92), ("You" if side == 0 else "Rival") + "   " + "●".repeat(_wins[side]), HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT, long, 26, Color("e9dcc0"))


func _arena() -> Node2D:
	var zone := Node2D.new()
	zone.add_child(Kit.block(Rect2(-600, 600, 2480, 400), Color("8a5a35"), Color("b07a48")))
	for x in range(-600, 1880, 124):
		zone.add_child(Kit.shape(Kit.rect_points(Vector2(4, 386)), Color("6f4526"), Vector2(x, 614)))
	var wall_left := Kit.block(Rect2(-140, -400, 200, 1000), Color.TRANSPARENT)
	var wall_right := Kit.block(Rect2(1220, -400, 200, 1000), Color.TRANSPARENT)
	for wall in [wall_left, wall_right]:
		wall.get_child(0).visible = false
		zone.add_child(wall)
	return zone
