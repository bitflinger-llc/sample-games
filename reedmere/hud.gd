extends Control
## What stands over the lake while fishing: the order, the light left, what is
## happening in words, the pull on the line, and two buttons.

var ui: Control
var sim: Object
var lake: Control
var goal := ""                 # for the quick outing: the best to beat
var touch := true              # hints name fingers, or else keys

var pause_at := Rect2()
var reel_at := Rect2()
var words_at := Rect2()
var bar_at := Rect2()
var time_at := Rect2()
var order_at := Rect2()
var surface := 200.0
var bed := 700.0
var spilled := false


func lay_out() -> void:
	var px: float = ui.px
	var area := size / px
	var tall: bool = ui.upright
	var top := 8.0 + (24.0 if tall and ui.phone and area.y > area.x * 1.95 else 0.0)
	pause_at = Rect2(8, top, 48, 48)
	time_at = Rect2(area.x - 92, top, 84, 48)
	if tall:
		order_at = Rect2(62, top, area.x - 62 - 96, 48)
		words_at = Rect2(8, top + 53, area.x - 16, 48)
		bar_at = Rect2(8, top + 104, area.x - 16, 36)
		surface = top + 194.0
		bed = area.y - 66.0
	else:
		var wide := minf(area.x - 62 - 100, 620.0)
		var x := (area.x - wide) * 0.5
		x = clampf(x, 62.0, area.x - 100.0 - wide)
		order_at = Rect2(x, top, wide, 22)
		words_at = Rect2(x, top + 23, wide, 25)
		bar_at = Rect2(x, top + 50, wide, 36)
		surface = top + (122.0 if ui.phone else 146.0)
		bed = area.y - 16.0
	reel_at = Rect2(area.x - 138, area.y - 57, 130, 50)
	for name in ["pause_at", "time_at", "order_at", "words_at", "bar_at", "reel_at"]:
		var r: Rect2 = get(name)
		set(name, Rect2(r.position * px, r.size * px))
	# What the lake must not draw its words under: the order, the words (one
	# line or two) and the pull bar with its marks, in screen pixels.
	if lake:
		var t := get_global_transform()
		lake.keep_clear = [t * order_at, t * words_at, t * bar_at.grow_side(SIDE_BOTTOM, 14.0 * px)]
	queue_redraw()


func can_reel() -> bool:
	return sim != null and sim.phase == "fish" and sim.line_is_out() and str(sim.plan.id) != "quick"


## The line of words: what just happened, or what to do now.
func words() -> Array:
	var suitor: Dictionary = sim.suitor
	if sim.phase == "fish" and not suitor.is_empty():
		var who := ""
		if sim.has_method("gear") and sim.gear("names", 0.0) > 0.0:
			who = " (%s)" % suitor.name
		if suitor.mood == "nibble":
			return ["A nibble%s... wait for the pull" % who, "warn"]
		if suitor.mood == "bite":
			return ["STRIKE! Tap now" if touch else "STRIKE! Press Space", "warn"]
	if sim.message_left > 0.0:
		return [sim.message, sim.tone]
	if str(sim.plan.id) == "quick":
		if not sim.on_hook.is_empty():
			return ["On the hook: %s. Up it comes" % sim.on_hook.name, ""]
		return [("Hold to lower the line, let go to reel in" if touch else "Hold S to lower, let go to reel in. A and D row"), ""]
	match str(sim.phase):
		"fight":
			if sim.fight.has("driver") and sim.fight.driver.has_method("words"):
				return [sim.fight.driver.words(sim, touch), ""]
			if sim.fight.get("stage", "calm") == "calm":
				var hold := "Tap" if sim.taps else "Hold"
				if not touch:
					hold += " Space"
				return ["Reeling in..." if sim.holding else hold + " to reel", ""]
		"snag":
			return ["Caught. " + ("Tap" if sim.taps else "Hold") + " to pull free", "warn"]
		"fish":
			if not sim.chatter:
				return ["", ""]
			if sim.plan.get("plain", false):
				return [str(sim.plan.get("doing", "")), ""]
			if not suitor.is_empty():
				return ["Something is looking at the bait. Keep still" if not sim.rules.baits.get(sim.bait, {}).get("moving", false) else "Something is after the spoon. Keep it moving", ""]
			if sim.d < 0.05:
				return ["Touch the water: row there, sink the hook" if touch else "A and D row, hold S to sink the hook", ""]
			var about: Dictionary = sim.rules.baits.get(sim.bait, {})
			if sim.d > float(about.get("depth", [0.0, 1.0])[1]):
				return ["Too deep for the %s: it only works in the top half" % str(about.name).to_lower(), "warn"]
			if about.get("moving", false) and not sim.bait_works():
				return ["Keep the spoon moving: raise it and lower it", ""]
			return ["Line down. Wait for a fish to look", ""]
	return ["", ""]


func _draw() -> void:
	if sim == null:
		return
	spilled = false
	var px: float = ui.px
	var font := ThemeDB.fallback_font
	# Pause.
	ui.plate_on(self, pause_at, Color("2b2350", 0.92), 10.0)
	var mid := pause_at.get_center()
	for side in [-1.0, 1.0]:
		draw_rect(Rect2(mid + Vector2(side * 6.0 - 2.5, -10.0) * px, Vector2(5, 20) * px), Color("f0ecfa"))
	# The light left.
	ui.plate_on(self, time_at, Color("17122a", 0.86), 10.0)
	if sim.left >= 0.0:
		var short: bool = sim.left < 20.0
		var seconds := ceili(sim.left)
		_words(Rect2(time_at.position, Vector2(time_at.size.x, time_at.size.y * 0.66)), "%d:%02d" % [seconds / 60, seconds % 60], 21, Color("ffb35c") if short else Color("f0ecfa"))
		var full: float = float(sim.plan.get("seconds", 0.0)) if str(sim.plan.id) != "quick" else sim.length
		var bar := Rect2(time_at.position + Vector2(10, 35) * px, Vector2(time_at.size.x - 20.0 * px, 6.0 * px))
		draw_rect(bar, Color("453a78"))
		bar.size.x *= clampf(sim.left / maxf(full, 1.0), 0.0, 1.0)
		draw_rect(bar, Color("ffd98a"))
	else:
		_words(time_at, "No hurry", 16, Color("f0ecfa"))
	# The order.
	var order := ""
	if str(sim.plan.id) == "quick":
		order = "%d points" % sim.points + ("   Best %s" % goal if goal != "" else "")
	else:
		var lines: Array = sim.progress()
		for one: Dictionary in lines:
			order += ("   " if order != "" else "") + str(one.text) + ("" if int(one.have) < 0 else " %d/%d" % [one.have, one.count])
		if sim.baits_left >= 0:
			order += "   Baits %d" % sim.baits_left
		if order == "":
			order = str(sim.plan.get("name", ""))
	ui.plate_on(self, Rect2(order_at.position, Vector2(order_at.size.x, order_at.size.y)), Color("17122a", 0.86), 10.0)
	_words(order_at, order, 16, Color("ffd98a"))
	# Words.
	var said := words()
	if said[0] != "":
		var colour := Color("f0ecfa")
		match str(said[1]):
			"good": colour = Color("8ff0d8")
			"bad": colour = Color("ffb0be")
			"warn": colour = Color("ffe08a")
		ui.plate_on(self, words_at, Color("17122a", 0.88), 10.0)
		_words(words_at, said[0], 17, colour)
	if sim.phase == "fight" and sim.fight.has("tension") and not sim.fight.get("quiet", false):
		_pull(px, font)
	if can_reel():
		ui.plate_on(self, reel_at, Color("ffd166"), 12.0)
		_words(reel_at, "Reel in" if touch else "Reel in (R)", 18, Color("1a1428"))
	if str(sim.plan.id) != "quick" and ui.upright and not sim.plan.get("plain", false):
		var bait: Dictionary = sim.rules.baits.get(sim.bait, {})
		var label := "Bait: " + str(bait.get("name", ""))
		if sim.tackle != "":
			label += "\n" + str(sim.rules.tackle[sim.tackle].name)
		var at := Rect2(Vector2(8.0 * px, reel_at.position.y), Vector2(reel_at.position.x - 16.0 * px, reel_at.size.y))
		draw_multiline_string(font, at.position + Vector2(6.0 * px, 21.0 * px), label, HORIZONTAL_ALIGNMENT_LEFT, at.size.x, int(16.0 * px), 2, Color("f0ecfa"))


## Words in the middle of `rect`, on one line or two, as large as fit.
func _words(rect: Rect2, text: String, points: int, colour: Color) -> void:
	var font := ThemeDB.fallback_font
	var px: float = ui.px
	var wide := rect.size.x - 12.0 * px
	var tall := int(points * px)
	var box := Vector2.ZERO
	while true:
		box = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, tall)
		if (box.y <= rect.size.y + 1.0 and box.x <= wide + 1.0) or tall <= int(15.0 * px):
			break
		tall -= maxi(1, int(px * 0.5))
	if box.y > rect.size.y + 3.0 * px:
		spilled = true
	var at := rect.position + Vector2(6.0 * px, (rect.size.y - box.y) * 0.5 + font.get_ascent(tall))
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, tall, -1, colour)


## The pull on the line, with its three parts named, and how much fight is left.
func _pull(px: float, font: Font) -> void:
	var fight: Dictionary = sim.fight
	ui.plate_on(self, bar_at, Color("17122a", 0.92), 10.0, Color("ffd98a") if sim.holding else Color(1, 1, 1, 0.2), 2.5)
	var bar := Rect2(bar_at.position + Vector2(6, 4) * px, Vector2(bar_at.size.x - 12.0 * px, 19.0 * px))
	var a := bar.size.x * 0.15
	var b := bar.size.x * 0.8
	draw_rect(Rect2(bar.position, Vector2(a, bar.size.y)), Color("6f7fd0"))
	draw_rect(Rect2(bar.position + Vector2(a, 0), Vector2(b - a, bar.size.y)), Color("37b894"))
	draw_rect(Rect2(bar.position + Vector2(b, 0), Vector2(bar.size.x - b, bar.size.y)), Color("ff6b7a"))
	var ink := Color("120e1f")
	var tall := int(15.0 * px)
	var y := bar.position.y + 15.0 * px
	draw_string(font, Vector2(bar.position.x + 3.0 * px, y), "slack", HORIZONTAL_ALIGNMENT_LEFT, -1, tall, ink)
	draw_string(font, Vector2(bar.position.x + a, y), "good", HORIZONTAL_ALIGNMENT_CENTER, b - a, tall, ink)
	draw_string(font, Vector2(bar.position.x + b, y), "tight", HORIZONTAL_ALIGNMENT_CENTER, bar.size.x - b, tall, ink)
	var pull: float = fight.tension
	# The bar's slack part is drawn wider than it is, so its word fits.
	var part := pull / 0.12 * 0.15 if pull < 0.12 else (0.15 + (pull - 0.12) / 0.68 * 0.65 if pull < 0.8 else 0.8 + minf((pull - 0.8) / 0.25, 1.0) * 0.2)
	var x := bar.position.x + bar.size.x * clampf(part, 0.0, 1.0)
	draw_rect(Rect2(x - 5.0 * px, bar.position.y - 3.0 * px, 10.0 * px, bar.size.y + 6.0 * px), ink)
	draw_rect(Rect2(x - 3.0 * px, bar.position.y - 2.0 * px, 6.0 * px, bar.size.y + 4.0 * px), Color.WHITE)
	var danger: float = maxf(fight.strain / sim.strain_most(), fight.slack / sim.slack_most())
	if danger > 0.05:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(danger, 0.0, 1.0), 3.0 * px)), Color.WHITE)
	# One mark for each run it still has in it.
	var tires := int(fight.style.get("tires", 0))
	if tires > 0:
		var left := ceili(float(fight.stamina) * tires - 0.01)
		var gap := minf(16.0 * px, bar.size.x / tires)
		for i in tires:
			var at := Vector2(bar_at.get_center().x + (i - (tires - 1) * 0.5) * gap, bar.end.y + 6.5 * px)
			var r := 4.0 * px
			var shape := PackedVector2Array([at + Vector2(-r * 1.4, 0), at + Vector2(0, -r), at + Vector2(r * 1.4, 0), at + Vector2(0, r)])
			if i < left:
				draw_colored_polygon(shape, Color("ffd98a"))
			else:
				shape.append(shape[0])
				draw_polyline(shape, Color("8f85b8"), 1.2 * px)
