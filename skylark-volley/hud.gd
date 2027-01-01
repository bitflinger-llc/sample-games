extends Control
## What is said over a flight: hearts, lines of fire, points, how far along it
## is, a guardian's health, and the two buttons.

const View := preload("view.gd")
const PEARL := Color("f0ecfa")
const SOFT := Color("cfc8ee")
const PLATE := Color(0.07, 0.055, 0.13, 0.72)

var sim: RefCounted
var ui: Control
var touch := false
var at_kite := Callable()      # where the kite is on the screen
var pause_at := Rect2()
var act_at := Rect2()
var ready_in := 0.0            # seconds until the flight goes on after a pause
var rects: Array[Rect2] = []   # where words went, for the tests


func lay_out() -> void:
	var px: float = ui.px
	var top := 8.0 * px + (24.0 * px if ui.upright and ui.phone and size.y > size.x * 1.95 else 0.0)
	pause_at = Rect2(size.x - 54.0 * px, top, 46.0 * px, 46.0 * px)
	act_at = Rect2(size.x - 78.0 * px, size.y - (150.0 if ui.upright else 124.0) * px, 66.0 * px, 66.0 * px)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _words(at: Vector2, text: String, points: float, colour := PEARL, align := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0) -> void:
	var font := ThemeDB.fallback_font
	var tall := int(points * ui.px)
	draw_string_outline(font, at, text, align, wide, tall, int(tall * 0.28), Color(0.07, 0.05, 0.13, 0.9))
	draw_string(font, at, text, align, wide, tall, colour)
	var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var x := at.x if align == HORIZONTAL_ALIGNMENT_LEFT else at.x + (wide - long) * 0.5
	rects.append(Rect2(x, at.y - tall, long, tall * 1.2))


func _draw() -> void:
	if sim == null:
		return
	rects.clear()
	var px: float = ui.px
	var x := 12.0 * px
	var y := pause_at.position.y + 12.0 * px
	for i in sim.full_lives:
		View.heart(self, Vector2(x + 8.0 * px + i * 21.0 * px, y), 8.5 * px, i < sim.lives)
	var score := "%d" % sim.points
	if sim.times() > 1.0 and not sim.classic:
		score += "  x%s" % str(snappedf(sim.times(), 0.01))
	_words(Vector2(x, y + 28.0 * px), "%d line%s of fire" % [sim.lines, "" if sim.lines == 1 else "s"], 15, SOFT)
	var left := x + maxf(sim.full_lives * 21.0 + 6.0, 116.0) * px
	_words(Vector2(left, y + 6.0 * px), score, 17, Color("ffe0a0"))
	var goal := _goal()
	if goal != "":
		_words(Vector2(left, y + 28.0 * px), goal, 15, Color("a8f5e4"))
	# Pause.
	ui.plate_on(self, pause_at, Color("3b2f73", 0.85), 12.0, Color("7d6bd6", 0.7), 1.0)
	for way: float in [-1.0, 1.0]:
		draw_rect(Rect2(pause_at.get_center() + Vector2(way * 6.0 - 2.5, -9.0) * px, Vector2(5, 18) * px), PEARL)
	var bar := Rect2(12.0 * px, pause_at.end.y + 6.0 * px, size.x - 24.0 * px, 5.0 * px)
	if not ui.upright:
		bar = Rect2(size.x * 0.4, y - 2.0 * px, size.x * 0.6 - 74.0 * px, 5.0 * px)
	if sim.guardian.is_empty():
		_progress(bar)
	else:
		_health(bar)
	if sim.has_button():
		_button()
	if sim.note != "":
		_note(sim.note)
	if ready_in > 0.0:
		_words(Vector2(0, size.y * 0.52), "Ready?", 30, Color("ffd98a"), HORIZONTAL_ALIGNMENT_CENTER, size.x)


func _goal() -> String:
	if sim.classic:
		return ""
	if sim.plan.has("balloon"):
		return "Balloon %d of %d" % [sim.balloon.hearts, sim.balloon.full]
	if sim.plan.has("need"):
		var word := str(sim.plan.get("gather", "Seeds"))
		return "%s %d of %d" % [word, sim.seeds, int(sim.plan.need)] if sim.seeds < int(sim.plan.need) else "%s %d" % [word, sim.seeds]
	if sim.gates_seen > 0 and sim.plan.aims.any(func(aim: Dictionary) -> bool: return aim.kind == "gates"):
		return "Gates %d" % sim.gates_passed
	return "Lanterns %d" % sim.lit()


func _progress(bar: Rect2) -> void:
	var rows: Array = sim.plan.flights
	if rows.is_empty():
		return
	var last := maxf(float(rows[-1][0]), 1.0)
	draw_rect(bar, Color(0.07, 0.05, 0.13, 0.8))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(sim.t / last, 0.0, 1.0), bar.size.y)), Color("9a7bff"))
	if sim.classic:
		return
	for row: Array in rows:
		if str(row[1]) == "captain":
			draw_circle(Vector2(bar.position.x + bar.size.x * float(row[0]) / last, bar.get_center().y), 5.0 * ui.px, Color("ff7d9c"))
	if sim.plan.has("guardian"):
		draw_circle(Vector2(bar.end.x, bar.get_center().y), 6.5 * ui.px, Color("ff7d9c"))


func _health(bar: Rect2) -> void:
	var b: Dictionary = sim.guardian
	var parts: int = b.boss.phases.size()
	var px: float = ui.px
	var thick := Rect2(bar.position + Vector2(0, 0), Vector2(bar.size.x, 11.0 * px))
	var gap := 4.0 * px
	var each := (thick.size.x - gap * (parts - 1)) / parts
	for i in parts:
		var rect := Rect2(thick.position.x + i * (each + gap), thick.position.y, each, thick.size.y)
		draw_rect(rect.grow(1.5 * px), Color("ffd6e0"))
		draw_rect(rect, Color("17102b"))
		# The last part is the first to go, so the bar empties towards the left.
		var phase := parts - 1 - i
		var full := 1.0 if phase > int(b.phase) else (0.0 if phase < int(b.phase) else clampf(b.health / b.full, 0.0, 1.0))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x * full, rect.size.y)), Color("ff5c86"))
	_words(Vector2(thick.position.x, thick.end.y + 18.0 * px), str(b.boss.name), 15, Color("ffd6e0"))


func _button() -> void:
	var px: float = ui.px
	var at := act_at.get_center()
	var part: float = 1.0 - clampf(sim.act_wait / maxf(sim.act_full, 0.1), 0.0, 1.0)
	var on := part >= 1.0
	# It thins out while the kite is behind it.
	var hides: bool = at.distance_to(at_kite.call()) < 62.0 * px
	draw_circle(at, 33.0 * px, Color("4a3c96", 0.3 if hides else 0.9) if on else Color(0.1, 0.08, 0.2, 0.3 if hides else 0.8))
	draw_arc(at, 31.0 * px, -PI * 0.5, -PI * 0.5 + TAU * part, 40, Color("6ff2dc") if on else Color("8a7fc0"), 4.0 * px)
	var word := "Use"
	for tail: Dictionary in sim.tails:
		if tail.has("act"):
			word = str(tail.get("button", "Use"))
	_words(Vector2(act_at.position.x, at.y + (6.0 if touch else 1.0) * px), word if on else "%d" % ceili(sim.act_wait), 16, PEARL, HORIZONTAL_ALIGNMENT_CENTER, act_at.size.x)
	if not touch:
		_words(Vector2(act_at.position.x, at.y + 18.0 * px), "Space", 15, SOFT, HORIZONTAL_ALIGNMENT_CENTER, act_at.size.x)


func _note(text: String) -> void:
	var px: float = ui.px
	var font := ThemeDB.fallback_font
	var points := int(18.0 * px)
	var most := minf(size.x - 28.0 * px, 430.0 * px)
	var wide := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + 4.0, most - 24.0 * px)
	var tall := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, points).y
	var top := size.y * (0.31 if ui.upright else 0.3)
	var rect := Rect2((size.x - wide) * 0.5 - 12.0 * px, top, wide + 24.0 * px, tall + 12.0 * px)
	ui.plate_on(self, rect, PLATE, 10.0)
	draw_multiline_string(font, rect.position + Vector2(12.0 * px, 6.0 * px + font.get_ascent(points)), text, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, PEARL)
	rects.append(rect)
