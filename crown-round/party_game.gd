extends "res://layers/crown-round/minigame.gd"
## A minigame that is fair to every seat. It builds on `minigame.gd` and adds
## what the party's own minigames share: difficulty that is the same for
## everyone in a round, drawing in units that suit any screen, buttons that
## work by finger and by arrow keys, and a score people can read.
##
## Set the variables in `_init`. Set the go up in `begin`, not `_init`: by then
## the board has filled in `level`, `relaxed`, `fair` and `luck`.

const Pen := preload("res://layers/crown-round/pen.gd")

## What it asks of a player, in a word or two. Shown on its card.
var skill := "Skill"
## Speed alone wins it. A relaxed party leaves these out.
var quick := false
## One finger or key counts at a time. Whatever went down first is the player's,
## and nothing else is heard until it comes up. False lets every finger through.
var single := true
## Scores that round to the same step are a tie.
var step := 1.0

## 1 at the start of a party, and higher on later boards.
var level := 1
var relaxed := false
## The same numbers for every seat in the round: use it for how hard a go is.
var fair := RandomNumberGenerator.new()
## Different for every go: use it for anything a watching player could learn.
var luck := RandomNumberGenerator.new()

## Set by the board. Read it with `now`.
var clock := Callable()

var pen := Pen.new()
var _targets: Array[Rect2] = []
var _cursor := 0
var _by_keys := false


## The board calls this once, just before the go starts.
func begin() -> void:
	pass


## The time in seconds, for a score that is a length of time. Take one from
## another. Adding up `delta` falls behind on a slow device, because the engine
## caps how long it says a frame took.
func now() -> float:
	return clock.call() if clock.is_valid() else Time.get_ticks_usec() / 1000000.0


## The score as people read it, such as "312 ms".
func shown(score: float) -> String:
	return String.num(score, 0)


## How many units the minigame's area is, across and down.
func room() -> Vector2:
	return size / unit()


func unit() -> float:
	return Pen.unit(get_parent_area_size() if get_parent() is Control else size)


func start_drawing() -> void:
	pen.begin(self, size, unit())


## Where a finger is, in units.
func where(event: InputEvent) -> Vector2:
	return (event.position - global_position) / unit()


## Which of `_targets` this input picks, or -1. A finger picks what it lands
## on. Arrow keys move a frame around them, and Space or Enter picks.
func picked(event: InputEvent) -> int:
	if not tapped(event) or _targets.is_empty():
		return -1
	if event is InputEventScreenTouch:
		_by_keys = false
		for i in _targets.size():
			if _targets[i].grow(3.0).has_point(where(event)):
				return i
		return -1
	if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		var first := not _by_keys
		_by_keys = true
		return -1 if first else _cursor
	var way: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}.get(event.keycode, Vector2.ZERO)
	if way != Vector2.ZERO:
		_cursor = nearest(_targets, _cursor, way) if _by_keys else _cursor
		_by_keys = true
	return -1


## The target next to `from` in a direction, or `from` when there is none.
static func nearest(rects: Array[Rect2], from: int, way: Vector2) -> int:
	var best := from
	var least := INF
	if from >= rects.size():
		return 0
	for i in rects.size():
		var off := rects[i].get_center() - rects[from].get_center()
		var along := off.dot(way)
		if i == from or along < 2.0:
			continue
		var cost := along + absf(off.dot(way.orthogonal())) * 2.5
		if cost < least:
			least = cost
			best = i
	return best


func draw_cursor() -> void:
	if _by_keys and _cursor < _targets.size():
		pen.box(_targets[_cursor].grow(4.0), Color.TRANSPARENT, 10.0, Color.WHITE, 3.0)


## Splits an area into a grid of squares, centred in it.
func grid(area: Rect2, across: int, down: int, gap := 8.0, most := 110.0) -> Array[Rect2]:
	var side := minf(most, minf((area.size.x - gap * (across - 1)) / across, (area.size.y - gap * (down - 1)) / down))
	var whole := Vector2(across * side + (across - 1) * gap, down * side + (down - 1) * gap)
	var corner := area.get_center() - whole / 2.0
	var out: Array[Rect2] = []
	for i in across * down:
		out.append(Rect2(corner + Vector2(i % across, i / across) * (side + gap), Vector2(side, side)))
	return out


## The bar along the bottom that shows how much time is left.
func draw_clock(left: float, whole: float) -> void:
	var here := room()
	var bar := Rect2(24, here.y - 26, here.x - 48, 12)
	pen.box(bar, Color(1, 1, 1, 0.14), 6.0)
	var part := clampf(left / whole, 0.0, 1.0)
	if part > 0.01:
		pen.box(Rect2(bar.position, Vector2(maxf(12.0, bar.size.x * part), 12)), Pen.RUBY if part < 0.25 else tint, 6.0)


func _process(_delta: float) -> void:
	queue_redraw()
