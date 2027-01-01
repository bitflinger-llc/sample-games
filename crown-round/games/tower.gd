extends "res://layers/crown-round/party_game.gd"
## Drop each block on the one below. What hangs over is cut off.

const TOP := 12

var _blocks: Array[Vector2] = []   # middle and width, as parts of the area's width
var _at := 0.0
var _way := 1.0
var _wide := 0.44
var _speed := 0.6
var _cut := 0.0
var _good := 0.0


func _init() -> void:
	title = "Tall Order"
	how = "Tap to drop each block on the tower. Whatever hangs over is cut off. Build twelve high"
	skill = "Timing"
	step = 0.1


func begin() -> void:
	_blocks.append(Vector2(0.5, _wide))
	_speed = (0.5 + 0.07 * level) * (0.65 if relaxed else 1.0)
	_way = 1.0 if luck.randf() < 0.5 else -1.0
	_at = 0.5 - _way * 0.45


## Whole blocks count most. How wide the top one is settles the rest.
func shown(score: float) -> String:
	return "%d high, %d%% wide" % [int(score), roundi(fposmod(score, 1.0) * 100.0)]


func _score() -> float:
	return float(_blocks.size() - 1) + minf(0.94, _wide / 0.44 * 0.94)


func _process(delta: float) -> void:
	_cut = maxf(0.0, _cut - delta)
	_good = maxf(0.0, _good - delta)
	if not _ended:
		_at += _way * _speed * (1.0 + _blocks.size() * 0.06) * delta
		if _at > 0.95 or _at < 0.05:
			_at = clampf(_at, 0.05, 0.95)
			_way = -_way
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not tapped(event) or _ended:
		return
	var below := _blocks[-1]
	var off := _at - below.x
	if absf(off) < 0.012:
		off = 0.0
		_good = 0.6
	_wide = below.y - absf(off)
	if _wide <= 0.012:
		_wide = 0.0
		finish(float(_blocks.size() - 1))
		return
	_blocks.append(Vector2(below.x + off / 2.0, _wide))
	_cut = 0.3
	if _blocks.size() > TOP:
		finish(_score())
		return
	_way = 1.0 if _blocks.size() % 2 else -1.0
	_at = 0.5 - _way * 0.45


func _draw() -> void:
	start_drawing()
	var here := room()
	var span := minf(here.x - 20.0, here.y * 1.15)
	var left := (here.x - span) / 2.0
	var tall := minf(30.0, (here.y - 70.0) / (TOP + 1.5))
	pen.words("Perfect!" if _good > 0.0 else "%d of %d" % [_blocks.size() - 1, TOP], Rect2(0, 0, here.x, 30), 20)
	pen.box(Rect2(left, here.y - 16.0, span, 6), Pen.CARD_EDGE, 3.0)
	for i in _blocks.size():
		var b := _blocks[i]
		pen.box(Rect2(left + (b.x - b.y / 2.0) * span, here.y - 18.0 - (i + 1) * tall, b.y * span, tall - 2.0), tint.lerp(Pen.GOLD, float(i) / TOP), 4.0, Color(1, 1, 1, 0.35), 1.0)
	if not _ended:
		var w := _blocks[-1].y
		pen.box(Rect2(left + (_at - w / 2.0) * span, here.y - 18.0 - (_blocks.size() + 1) * tall, w * span, tall - 2.0), Pen.PEARL, 4.0)
