extends "res://layers/crown-round/party_game.gd"
## Hold for exactly the `steady.seconds` rule, three seconds unless a game
## built on this one changes it, with no clock to look at.

var _held := 0.0       # seconds from the press to the release, once let go
var _pressed_at := 0.0
var _swell := 0.0      # only moves the picture
var _holding := false
var _target := 3.0      # seconds to hold, from the `steady.seconds` rule


func _init() -> void:
	_target = float(Variations.rule("steady.seconds", 3.0))
	title = "Steady"
	how = "Hold down, and let go after exactly %s seconds. There is no clock" % String.num(_target, 1).trim_suffix(".0")
	skill = "Steady hands"


## People care how far off they were, so that is what the score reads as.
func shown(score: float) -> String:
	var off := (100.0 - score) / maxf(1.0, float(Variations.rule("steady.strictness", 30.0)))
	return "%.2f s off" % off if score > 0.0 else "far off"


func _process(delta: float) -> void:
	if _holding:
		_swell += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _ended:
		return
	if tapped(event):
		_holding = true
		_pressed_at = now()
	elif released(event) and _holding:
		_holding = false
		_held = now() - _pressed_at
		finish(maxf(0.0, 100.0 - absf(_held - _target) * float(Variations.rule("steady.strictness", 30.0))))


func _draw() -> void:
	start_drawing()
	var here := room()
	var mid := here / 2.0
	var r := minf(here.x, here.y) * 0.28
	for i in 3:
		var swell := sin(_time_felt() * 2.0 + i) * 5.0
		pen.disc(mid, r * (1.45 - i * 0.15) + swell, Color(tint, 0.12 if _holding else 0.05))
	pen.disc(mid, r * (0.94 if _holding else 1.0), tint, Pen.PEARL, 4.0)
	var says := "Holding" if _holding else ("%.2f s" % _held if _ended else "Hold")
	pen.words(says, Rect2(mid - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), 32, Pen.DEEP)


## A slow swell that starts somewhere different every time, so counting it
## tells you nothing.
func _time_felt() -> float:
	return _swell * 1.37 + float(luck.seed % 7) if _holding else 0.0
