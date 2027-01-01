extends "res://layers/crown-round/party_game.gd"
## Stars show for a moment. How many were there?

const SKIES := 3

var _sizes: Array[int] = []
var _stars: Array[Vector2] = []
var _count := 0
var _choices: Array[int] = []
var _look := 0.0
var _asking := false
var _rest := 0.0
var _points := 0
var _sky := 0
var _chose := -1


func _init() -> void:
	title = "Stargazer"
	how = "Look at the stars for a moment, then say how many there were. Closer guesses score more"
	skill = "A good eye"


func begin() -> void:
	for i in SKIES:
		_sizes.append(fair.randi_range(7, 10) + i * 5 + level * 2)
	_show()


func shown(score: float) -> String:
	return "%d of %d points" % [int(score), SKIES * 3]


func _show() -> void:
	_asking = false
	_chose = -1
	# Every seat's sky is about as full, but not the same, so nobody can say.
	_count = _sizes[_sky] + luck.randi_range(-2, 2)
	_look = 2.6 if relaxed else 1.7
	_stars.clear()
	var tries := 0
	while _stars.size() < _count and tries < 4000:
		tries += 1
		var spot := Vector2(luck.randf_range(0.06, 0.94), luck.randf_range(0.07, 0.93))
		var clear := true
		for other in _stars:
			if (other - spot).length() < 0.095:
				clear = false
				break
		if clear or tries > 3000:
			_stars.append(spot)
	var gap := 2 + _sky
	var first := _count - gap * luck.randi_range(0, 3)
	_choices.clear()
	for i in 4:
		_choices.append(first + i * gap)


func _process(delta: float) -> void:
	if _look > 0.0:
		_look -= delta
		_asking = _look <= 0.0
	elif _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0 and not _ended:
			_sky += 1
			_show()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	var which := picked(event)
	if which < 0 or not _asking or _ended:
		return
	_asking = false
	_chose = which
	_points += maxi(0, 3 - absi(_choices[which] - _count) / (2 + _sky))
	_rest = 1.5
	if _sky == SKIES - 1:
		finish(float(_points))


func _draw() -> void:
	start_drawing()
	var here := room()
	var says := "Look!"
	if _asking:
		says = "How many stars?"
	elif _chose >= 0:
		says = "There were %d" % _count
	pen.words(says, Rect2(0, 0, here.x, 32), 22)
	var sky := Rect2(16, 36, here.x - 32, here.y - 106)
	pen.box(sky, Color("120c28"), 14.0, tint, 3.0)
	if _look > 0.0 or _chose >= 0:
		for i in _stars.size():
			pen.star(sky.position + _stars[i] * sky.size, 8.5)
	_targets.clear()
	var w := minf(90.0, (here.x - 32.0 - 24.0) / 4.0)
	for i in 4:
		_targets.append(Rect2(here.x / 2.0 + (i - 2) * (w + 8.0) + 4.0, here.y - 60.0, w, 48))
		var right := _chose >= 0 and _choices[i] == _count
		pen.box(_targets[i], Pen.EMERALD.darkened(0.3) if right else Pen.CARD, 10.0, Pen.PEARL if i == _chose else Pen.CARD_EDGE)
		if _look <= 0.0:
			pen.words(str(_choices[i]), _targets[i], 24)
	if _asking:
		draw_cursor()
