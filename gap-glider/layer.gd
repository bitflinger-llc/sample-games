extends Node
## Gap Glider: a one-button game built on Paper Run. The course zone, the hero
## slot and the backdrop slot are all replaced, and the parent's
## `hero.physics` hook turns running into flying: forward on its own, up on a
## tap. Passing a gate reports `collected`, so the parent's counter is the
## score. Gravity is the parent's and stays sealed.

const Kit := preload("res://layers/paper-run/kit.gd")
const PaperPlane := preload("res://layers/gap-glider/plane.gd")
const Dusk := preload("res://layers/gap-glider/dusk.gd")

var _hero: CharacterBody2D
var _gates: Node2D
var _next_x := 0.0
var _waiting := true
var _time := 0.0
var _best := 0
var _score := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	Variations.set_rule("glider.pace", 240.0)
	Variations.set_rule("glider.flap", 480.0)
	Variations.set_rule("glider.gap", 210.0)
	Variations.set_rule("glider.spacing", 380.0)
	Variations.set_rule("hero.spawn", Vector2(200, 330))
	Variations.set_rule("world.fall_limit", 5000.0)
	Variations.fill_slot("hero", func() -> Node2D: return PaperPlane.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Dusk.new())
	Variations.register_zone("course", func() -> Node2D:
		_gates = Node2D.new()
		return _gates)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_hero = payload.hero
			payload.pad.use_stick = false
			_reset()
			Variations.emit_event("hud.message", {"text": "Tap to fly"})
		"hero.physics":
			_fly(payload)
		"hero.hurt":
			_best = maxi(_best, _score)
			Variations.emit_event("hud.message", {"text": "Best %d. Tap to fly" % _best})
			_reset()


func _fly(payload: Dictionary) -> void:
	var hero: CharacterBody2D = payload.hero
	_time += payload.delta
	if _waiting:
		hero.velocity = Vector2.ZERO
		hero.position.y = 330.0 + sin(_time * 4.0) * 12.0
		if not payload.jump_pressed:
			return
		_waiting = false
	hero.velocity.x = Variations.rule("glider.pace")
	if payload.jump_pressed:
		hero.velocity.y = -float(Variations.rule("glider.flap"))
	hero.velocity.y = minf(hero.velocity.y, 780.0)
	if hero.position.y > 660.0 or hero.position.y < 0.0:
		hero.hurt()
		return
	while _next_x < hero.position.x + 1600.0:
		_gate(_next_x)
		_next_x += float(Variations.rule("glider.spacing"))
	for gate in _gates.get_children():
		if not gate.get_meta("passed") and gate.position.x + 45.0 < hero.position.x:
			gate.set_meta("passed", true)
			_score += 1
			Variations.emit_event("collected", {"item": "gate"})
		if gate.position.x < hero.position.x - 900.0:
			gate.queue_free()


func _reset() -> void:
	_waiting = true
	_score = 0
	for gate in _gates.get_children():
		gate.queue_free()
	_next_x = float(Variations.rule("hero.spawn").x) + 700.0
	Variations.emit_event("score.reset", {})


## Two pillars with a gap between them. Touching either ends the run.
func _gate(x: float) -> void:
	var gap: float = Variations.rule("glider.gap")
	var middle := _rng.randf_range(150.0, 510.0)
	var gate := Node2D.new()
	gate.position = Vector2(x, 0)
	gate.set_meta("passed", false)
	var colour := Color("1d1f45")
	for part in [[-400.0, middle - gap / 2.0], [middle + gap / 2.0, 1100.0]]:
		var top: float = part[0]
		var tall: float = part[1] - part[0]
		gate.add_child(Kit.shape(Kit.rect_points(Vector2(90, tall)), colour, Vector2(-45, top)))
		var cap_y: float = part[1] - 22.0 if top < 0.0 else top
		gate.add_child(Kit.shape(Kit.rect_points(Vector2(110, 22)), Color("ffe9a8"), Vector2(-55, cap_y)))
		var touch := Kit.trigger(Vector2(86, tall), func(body: Node) -> void: body.hurt())
		touch.position = Vector2(0, top + tall / 2.0)
		gate.add_child(touch)
	_gates.add_child(gate)
