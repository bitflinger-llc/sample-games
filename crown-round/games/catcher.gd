extends "res://layers/crown-round/party_game.gd"
## Slide the basket under the gems and away from the thorns.

const LONG := 18.0
const FALL := 2.1

var _basket := 0.5
var _aim := 0.5
var _time := 0.0
var _caught := 0
var _falls: Array = []    # [when, across, thorn, done]
var _pops: Array = []     # [at, words, age]
var _held := {}


func _init() -> void:
	title = "Gem Shower"
	how = "Slide your finger to move the basket. Gems are worth 1, stars 3, and thorns take 2 away"
	skill = "Quick hands"
	single = false


func begin() -> void:
	# The same shower for everyone; half the seats see it mirrored.
	var mirror := luck.randf() < 0.5
	var at := 0.3
	var across := 0.5
	var gap := maxf(0.42, 0.78 - 0.07 * level) * (1.35 if relaxed else 1.0)
	while at < LONG - FALL:
		across = clampf(across + fair.randf_range(-0.42, 0.42), 0.06, 0.94)
		var roll := fair.randf()
		var kind := "thorn" if roll < 0.2 + 0.03 * level else ("star" if roll > 0.9 else "gem")
		_falls.append([at, 1.0 - across if mirror else across, kind, false])
		at += gap * fair.randf_range(0.75, 1.2)


func shown(score: float) -> String:
	return "%d caught" % int(score) if score >= 0.0 else "%d points" % int(score)


func _process(delta: float) -> void:
	if not _ended:
		_time += delta
		var way := 0.0
		for key in _held:
			way = _held[key]
		if way != 0.0:
			_aim = clampf(_basket + way * 0.12, 0.05, 0.95)
		_basket = move_toward(_basket, _aim, delta * 1.7)
		for fall in _falls:
			if not fall[3] and _time >= fall[0] + FALL:
				fall[3] = true
				if absf(fall[1] - _basket) < 0.085:
					var worth: int = {"thorn": -2, "star": 3}.get(fall[2], 1)
					_caught += worth
					_pops.append([fall[1], "%+d" % worth, 0.0])
		if _time >= LONG:
			finish(float(_caught))
	for pop in _pops:
		pop[2] += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag or (event is InputEventScreenTouch and event.pressed):
		var here := _field()
		_aim = clampf((where(event).x - here.position.x) / here.size.x, 0.05, 0.95)
	elif event is InputEventKey and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		_held.erase(event.keycode)
		if event.pressed:
			_held[event.keycode] = 1.0 if event.keycode in [KEY_RIGHT, KEY_D] else -1.0
		elif _held.is_empty():
			_aim = _basket


func _field() -> Rect2:
	var here := room()
	var w := minf(here.x - 20.0, 470.0)
	return Rect2((here.x - w) / 2.0, 34, w, here.y - 70)


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("Caught: %d" % _caught, Rect2(0, 0, here.x, 32), 22)
	var field := _field()
	pen.box(field, Color("20163d"), 14.0, Pen.CARD_EDGE)
	var floor_y := field.end.y - 26.0
	for i in _falls.size():
		var fall: Array = _falls[i]
		var gone: float = (_time - fall[0]) / FALL
		if gone < 0.0 or fall[3]:
			continue
		var at := Vector2(field.position.x + fall[1] * field.size.x, lerpf(field.position.y + 14.0, floor_y, gone))
		match fall[2]:
			"thorn":
				pen.ring(at, 15.0, 8, Pen.RUBY, 0.5, _time * 2.0)
				pen.disc(at, 5.0, Pen.DEEP)
			"star": pen.star(at, 15.0)
			_: pen.gem(at, 12.0, 1 if i % 2 else 5)
	var x := field.position.x + _basket * field.size.x
	var w := field.size.x * 0.085
	pen.shape(Vector2(x, floor_y), [Vector2(-w, -6), Vector2(w, -6), Vector2(w * 0.72, 18), Vector2(-w * 0.72, 18)], tint)
	draw_line(Vector2(x - w, floor_y - 6), Vector2(x + w, floor_y - 6), Pen.PEARL, 4.0)
	for pop in _pops:
		if pop[2] < 0.7:
			pen.words(pop[1], Rect2(field.position.x + pop[0] * field.size.x - 30, floor_y - 40 - pop[2] * 40.0, 60, 26), 20, Pen.RUBY.lightened(0.3) if pop[1].begins_with("-") else Pen.GOLD)
	draw_clock(LONG - _time, LONG)
