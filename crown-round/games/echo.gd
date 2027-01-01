extends "res://layers/crown-round/party_game.gd"
## Watch the gems light up, then tap them in the same order. One more is added
## each time.

const MOST := 9

var _order: Array[int] = []
var _shown := 0
var _at := 0
var _right := 0
var _wait := 0.7
var _lit := -1
var _glow := 0.0
var _watching := true
var _wrong := -1


func _init() -> void:
	title = "Echo"
	how = "Watch the gems light up, then tap them in the same order. The row grows until you miss"
	skill = "Memory"


func begin() -> void:
	for i in 1 + mini(level, 3):
		_order.append(luck.randi() % 4)


func shown(score: float) -> String:
	return "%d in a row" % int(score)


func _process(delta: float) -> void:
	_glow = maxf(0.0, _glow - delta * 2.6)
	if _watching and not _ended:
		_wait -= delta
		if _wait <= 0.0:
			if _shown < _order.size():
				_lit = _order[_shown]
				_glow = 1.0
				_shown += 1
				_wait = (0.85 if relaxed else 0.62) if _shown < _order.size() else 0.5
			else:
				_watching = false
				_at = 0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or _watching or _ended:
		return
	_lit = which
	_glow = 1.0
	if which != _order[_at]:
		_wrong = which
		finish(float(_right))
		return
	_at += 1
	if _at == _order.size():
		_right = _order.size()
		if _right >= MOST:
			finish(float(_right))
			return
		var next := luck.randi() % 4
		_order.append(next)
		_shown = 0
		_watching = true
		_wait = 0.8


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("Watch" if _watching else ("%d of %d" % [_at, _order.size()]), Rect2(0, 0, here.x, 34), 22)
	_targets = grid(Rect2(16, 38, here.x - 32, here.y - 50), 2, 2, 12.0, 170.0)
	for i in 4:
		var on := _glow if i == _lit else 0.0
		pen.box(_targets[i], Pen.CARD.lerp(Pen.GEMS[i], on * 0.5), 16.0, Pen.GEMS[i] if on > 0.0 else Pen.CARD_EDGE, 3.0)
		pen.gem(_targets[i].get_center(), _targets[i].size.x * (0.3 + on * 0.06), i, 0.62 + on * 0.38)
	if _wrong >= 0:
		pen.box(_targets[_order[_at]], Color.TRANSPARENT, 16.0, Pen.PEARL, 5.0)
	if not _watching:
		draw_cursor()
