extends "res://layers/crown-round/party_game.gd"
## Go deeper for more, or come up with what you have. The odds are on show.

const DIVES := 3
const RISKS := [0.0, 0.08, 0.16, 0.26, 0.38, 0.5, 0.62]

var _depth := 0
var _bag := 0
var _bank := 0
var _dive := 0
var _rest := 0.0
var _says := ""
var _sink := 0.0


func _init() -> void:
	title = "Treasure Dive"
	how = "Each step down finds more pearls, but you may lose the bag. Come up to keep them. You have three dives"
	skill = "Nerve"


func shown(score: float) -> String:
	return "%d pearls" % int(score)


func _process(delta: float) -> void:
	_sink = move_toward(_sink, float(_depth), delta * 4.0)
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0 and not _ended:
			_says = ""
			_depth = 0
			_bag = 0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or _rest > 0.0 or _ended:
		return
	if which == 0:
		if _depth >= RISKS.size():
			return
		if luck.randf() < RISKS[_depth]:
			_says = "The bag tore! Lost %d" % _bag
			_bag = 0
			_over()
		else:
			_depth += 1
			_bag += _depth + 1
	elif _depth > 0:
		_bank += _bag
		_says = "Kept %d" % _bag
		_over()


func _over() -> void:
	_dive += 1
	_rest = 1.3
	if _dive == DIVES:
		finish(float(_bank))


func _draw() -> void:
	start_drawing()
	var here := room()
	pen.words("Dive %d of %d. Kept: %d" % [mini(_dive + 1, DIVES), DIVES, _bank], Rect2(0, 0, here.x, 30), 19)
	var sea := Rect2(16, 34, here.x - 32, here.y - 108)
	pen.box(sea, Color("123a66"), 14.0, Pen.CARD_EDGE)
	var deep := RISKS.size()
	for i in deep + 1:
		var y := sea.position.y + 20.0 + (sea.size.y - 40.0) * i / deep
		draw_line(Vector2(sea.position.x + 8, y), Vector2(sea.end.x - 8, y), Color(1, 1, 1, 0.08), 1.0)
		if i > 0:
			for p in i + 1:
				pen.disc(Vector2(sea.end.x - 24 - p * 13, y), 4.5, Color(Pen.PEARL, 0.3 if i <= _depth else 0.95))
	var at := Vector2(sea.get_center().x - 30.0, sea.position.y + 20.0 + (sea.size.y - 40.0) * _sink / deep)
	draw_line(Vector2(at.x, sea.position.y), at, Color(1, 1, 1, 0.4), 2.0)
	pen.disc(at, 15.0, tint, Pen.PEARL)
	pen.disc(at + Vector2(3, -2), 7.0, Pen.DEEP)
	pen.box(Rect2(sea.position.x + 8, sea.position.y + 8, 96, 44), Pen.CARD, 8.0)
	pen.words("In the bag\n%d" % _bag, Rect2(sea.position.x + 8, sea.position.y + 8, 96, 44), 15)
	if _says != "":
		pen.box(Rect2(sea.get_center() - Vector2(120, 22), Vector2(240, 44)), Pen.CARD, 10.0, Pen.GOLD)
		pen.words(_says, Rect2(sea.get_center() - Vector2(116, 20), Vector2(232, 40)), 19)
	_targets.clear()
	var w := (here.x - 32.0 - 10.0) / 2.0
	_targets.append(Rect2(16, here.y - 66, w, 58))
	_targets.append(Rect2(26 + w, here.y - 66, w, 58))
	var bottom := _depth >= deep
	pen.box(_targets[0], Pen.CARD if bottom else Pen.SAPPHIRE.darkened(0.45), 12.0, Pen.SAPPHIRE)
	pen.words("That's the bottom" if bottom else "Deeper: +%d\n%d%% risk" % [_depth + 2, roundi(RISKS[_depth] * 100.0)], _targets[0].grow(-4), 17)
	pen.box(_targets[1], Pen.EMERALD.darkened(0.5) if _depth > 0 else Pen.CARD, 12.0, Pen.EMERALD if _depth > 0 else Pen.CARD_EDGE)
	pen.words("Come up with %d" % _bag if _depth > 0 else "Come up", _targets[1].grow(-4), 17, Pen.PEARL if _depth > 0 else Pen.DIM)
	if not _ended and _rest <= 0.0:
		draw_cursor()
