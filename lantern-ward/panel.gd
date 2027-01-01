extends Control
## The buttons and words beside the ward while it is played. It is drawn whole
## each frame from how things stand, so a price or a count is never stale, and
## a button is pressed when the finger that touched it lifts over it.

signal asked(what: String)

const Ward := preload("ward.gd")
const Scene := preload("scene.gd")

var ward: Ward
var scene: Scene
var tint := {}
var point := 1.0
var upright := false
var chosen := ""                     # the lantern in hand
var picked := Vector2i(-9, -9)       # the stone being looked at
var fast := false
var note := ""
var note_left := 0.0

var _head := Rect2()
var _room := Rect2()
var _zones: Array = []               # [{id, rect, on}]
var _down := ""
var _finger := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `head` is for the wave, the coins and the lights; `room` for the rest.
func lay_out(head: Rect2, room: Rect2, size_of_point: float, is_upright: bool) -> void:
	_head = head
	_room = room
	point = size_of_point
	upright = is_upright


func tell(words: String) -> void:
	note = words
	note_left = 3.5


func _process(delta: float) -> void:
	note_left -= delta
	queue_redraw()


## True when the touch was the panel's.
func touch(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _finger != -1:
				return true
			for zone in _zones:
				if zone.rect.has_point(event.position):
					_finger = event.index
					_down = zone.id
					return true
			return _room.has_point(event.position)
		elif event.index == _finger:
			_finger = -1
			var was := _down
			_down = ""
			for zone in _zones:
				if zone.id == was and zone.rect.grow(8 * point).has_point(event.position):
					asked.emit(was)
			return true
	return false


func let_go() -> void:
	_finger = -1
	_down = ""


func _words(at: Vector2, words: String, tall: float, colour: Color, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, at, words, align, wide, int(tall * point), colour)


## Words over as many lines as they need; returns how tall they came out.
func _lines(at: Vector2, words: String, tall: float, colour: Color, wide: float, most := 3) -> float:
	var font := ThemeDB.fallback_font
	var size_ := int(tall * point)
	draw_multiline_string(font, at + Vector2(0, font.get_ascent(size_)), words, HORIZONTAL_ALIGNMENT_LEFT, wide, size_, most, colour)
	return minf(font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, wide, size_, most).y, most * font.get_height(size_))


func _button(id: String, rect: Rect2, words: String, strong := false, on := true, tall := 15.0) -> void:
	_zones.append({"id": id, "rect": rect, "on": on})
	var base: Color = Color("f6b93b") if strong else Color(tint.button)
	if not on:
		base = Color(Color(tint.button).darkened(0.35), 0.9)
	if _down == id:
		base = base.darkened(0.2)
	_plate(rect, base, 10)
	var ink: Color = Color("1d1426") if strong and on else Color(tint.ink)
	if not on:
		ink = Color(ink, 0.62)
	var font := ThemeDB.fallback_font
	var size_ := tall
	while size_ > 10.0 and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size_ * point)).x > rect.size.x - 8 * point:
		size_ -= 0.5
	_words(Vector2(rect.position.x, rect.get_center().y + size_ * 0.36 * point), words, size_, ink, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _plate(rect: Rect2, colour: Color, round_ := 10.0, edge := Color.TRANSPARENT) -> void:
	var look := StyleBoxFlat.new()
	look.bg_color = colour
	look.set_corner_radius_all(int(round_ * point))
	if edge.a > 0.0:
		look.border_color = edge
		look.set_border_width_all(int(2.4 * point))
	draw_style_box(look, rect)


func _draw() -> void:
	_zones.clear()
	if ward == null or ward.about.is_empty():
		return
	_draw_head()
	var gap := 7.0 * point
	var at := _room.position
	var wide := _room.size.x
	# The lanterns.
	var count := maxi(1, ward.kinds.size())
	var across := count if upright or count <= 3 else ceili(count / 2.0)
	across = mini(across, 6 if upright else 3)
	var down := ceili(count / float(across))
	var card := Vector2((wide - gap * (across - 1)) / across, (62.0 if upright else (54.0 if down == 1 else 48.0)) * point)
	for i in ward.kinds.size():
		_draw_card(ward.kinds[i], Rect2(at + Vector2((i % across) * (card.x + gap), (i / across) * (card.y + gap)), card), i)
	at.y += down * (card.y + gap)
	# Send is always in the same place, at the foot.
	var foot := Rect2(_room.position.x, _room.end.y - 46 * point, wide, 46 * point)
	var middle := Rect2(at.x, at.y, wide, foot.position.y - gap - at.y)
	var ends := ward.waves()
	var next := "Send wave %d" % (ward.wave + 1)
	if ward.running:
		next = "Wave %d: %d left" % [ward.wave, ward.left()]
	elif ends >= 0 and ward.wave + 1 == ends:
		next = "Send the last wave"
	_plate(middle, Color(Color(tint.moor).lightened(0.05), 0.92), 10)
	middle = middle.grow_individual(-9 * point, -6 * point, -9 * point, -7 * point)
	if ward.stones.has(picked) and ward.stones[picked] != null:
		_draw_lantern(middle)
	elif ward.stones.has(picked) and chosen != "":
		_draw_build(middle)
	else:
		_draw_next(middle)
	# One bright button at a time: while a stone is looked at, that is the other.
	_button("send", foot, next, not ward.running and not ward.stones.has(picked), not ward.running, 17)


func _draw_head() -> void:
	var ink: Color = tint.ink
	var ends := ward.waves()
	var words := "Wave %d" % ward.wave if ends < 0 else "Wave %d of %d" % [ward.wave, ends]
	if ward.wave == 0:
		words = "No end" if ends < 0 else "%d waves" % ends
	var tall := 34.0 * point
	var y := _head.position.y
	var square := Vector2(40, 34) * point
	_button("pause", Rect2(Vector2(_head.end.x - square.x, y), square), "II")
	_button("speed", Rect2(Vector2(_head.end.x - square.x * 2 - 6 * point, y), square), "2x" if fast else "1x", false, true, 14)
	var line := y + tall * 0.68
	_words(Vector2(_head.position.x, line), words, 15, ink)
	var second := Vector2(_head.position.x + 116 * point, line) if upright else Vector2(_head.position.x, y + tall + 18 * point)
	draw_circle(second + Vector2(6, -5) * point, 6.5 * point, Color("f6b93b"))
	draw_circle(second + Vector2(6, -5) * point, 4.0 * point, Color("ffe2a0"))
	_words(second + Vector2(16, 0) * point, "%d" % ward.coins, 17, Color("ffdf8a"))
	var gate := second + Vector2(56, 0) * point
	var worry := ward.lives * 3 <= ward.lives_full
	draw_rect(Rect2(gate + Vector2(1, -11) * point, Vector2(10, 12) * point), Color("ff7a90") if worry else Color(tint.gate))
	draw_circle(gate + Vector2(6, -11) * point, 5 * point, Color("ff7a90") if worry else Color(tint.gate))
	draw_rect(Rect2(gate + Vector2(4, -7) * point, Vector2(4, 8) * point), Color(tint.moor))
	_words(gate + Vector2(16, 0) * point, "%d" % ward.lives, 17, Color("ff9aac") if worry else ink)
	_words(gate + Vector2(38, 0) * point, "lights", 12, Color(ink, 0.75))


func _draw_card(kind: String, rect: Rect2, index: int) -> void:
	var price := ward.cost(kind)
	var can := price <= ward.coins
	_zones.append({"id": "kind:" + kind, "rect": rect, "on": true})
	var base := Color(tint.button) if can else Color(tint.button).darkened(0.35)
	_plate(rect, base.darkened(0.15) if _down == "kind:" + kind else base, 9, Color("ffe2a0") if kind == chosen else Color.TRANSPARENT)
	var ink: Color = Color(tint.ink) if can else Color(tint.ink, 0.62)
	var name_ := ward.title(kind)
	if upright:
		scene.draw_lantern(self, rect.position + Vector2(rect.size.x / 2, 19 * point), 34 * point, kind)
		_words(Vector2(rect.position.x, rect.position.y + 44 * point), name_, 12, ink, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_words(Vector2(rect.position.x, rect.position.y + 57 * point), "%d" % price, 13, Color("ffdf8a") if can else ink, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var middle := rect.get_center().y
		scene.draw_lantern(self, Vector2(rect.position.x + 15 * point, middle), 27 * point, kind)
		_words(Vector2(rect.position.x + 28 * point, middle - 2 * point), name_, 11.5, ink, rect.size.x - 29 * point)
		_words(Vector2(rect.position.x + 28 * point, middle + 14 * point), "%d" % price, 13, Color("ffdf8a") if can else ink)


## Numbers a player can compare: harm, how often, how far.
func numbers(facts: Dictionary, level: int, lift := 0.0, boost := 0.0) -> String:
	if facts.has("boost"):
		return "Helps %d%%   Reach %.1f" % [roundi(float(facts.boost) * (1.0 + 0.4 * (level - 1)) * 100), float(facts.get("reach", 2.0)) + 0.3 * (level - 1)]
	var harm := float(facts.get("harm", 1)) * level * (1.0 + boost)
	var words := "Hit %s   %.1f a second   Reach %.1f" % [("%.1f" % harm).trim_suffix(".0"), 1.0 / maxf(0.05, float(facts.get("beats", 1.0))), float(facts.get("reach", 2.0)) + 0.3 * (level - 1) + lift]
	if float(facts.get("slow", 0.0)) > 0.0:
		words = "Slows %d%%   Reach %.1f" % [roundi(minf(0.85, float(facts.slow) + 0.06 * (level - 1)) * 100), float(facts.get("reach", 2.0)) + 0.3 * (level - 1) + lift]
	return words


func _draw_build(room: Rect2) -> void:
	var facts := ward.facts_of(chosen)
	var can := ward.cost(chosen) <= ward.coins
	var tall := 40.0 * point
	_button("build", Rect2(room.position.x, room.end.y - tall, room.size.x, tall), ("Build %s for %d" if can else "%s costs %d") % [ward.title(chosen), ward.cost(chosen)], true, can)
	var y := room.position.y
	y += _lines(Vector2(room.position.x, y), str(facts.get("about", "")), 13, tint.ink, room.size.x, 2)
	_lines(Vector2(room.position.x, y), numbers(facts, 1, 0.7 if ward.high.has(picked) else 0.0), 11.5, Color(tint.ink, 0.8), room.size.x, 1 if room.size.y < 100 * point else 2)


func _draw_lantern(room: Rect2) -> void:
	var lantern: RefCounted = ward.stones[picked]
	var gap := 6.0 * point
	var tall := 40.0 * point
	var y := room.position.y
	var name_ := ward.title(lantern.kind)
	if lantern.branch != "":
		name_ += ", " + lantern.branch
	var full := ward.brighten_cost(picked) == 0
	y += _lines(Vector2(room.position.x, y), "%s  %s" % [name_, "as bright as it gets" if full else "level %d" % lantern.level], 13.5, tint.ink, room.size.x, 1)
	var back := ward.regret(picked)
	var out := "Take back, +%d" % back if back > 0 else "Put out, +%d" % ward.worth(picked)
	var price := ward.brighten_cost(picked)
	var choice := ward.branches(picked)
	var foot := Rect2(room.position.x, room.end.y - tall, room.size.x, tall)
	var said := numbers(lantern.facts, lantern.level, lantern.lift, lantern.boost)
	if choice.size() > 1:
		# Two branches: what each does, on its own button.
		var half := (room.size.x - gap) / 2
		var small := 30.0 * point
		_button("sell", Rect2(room.position.x, room.end.y - small, room.size.x, small), out, false, true, 13)
		var top := y + 2 * point
		for i in 2:
			var rect := Rect2(room.position.x + i * (half + gap), top, half, room.end.y - small - gap - top)
			var can := price <= ward.coins
			_zones.append({"id": "branch:%d" % i, "rect": rect, "on": can})
			_plate(rect, Color("f6b93b") if can else Color(tint.button).darkened(0.3), 9)
			var ink := Color("1d1426") if can else Color(tint.ink, 0.7)
			_words(rect.position + Vector2(6, 14) * point, "%s  %d" % [choice[i].get("name", ""), price], 12.5, ink, half - 8 * point)
			_lines(rect.position + Vector2(6, 16) * point, str(choice[i].get("about", "")), 11, ink, half - 10 * point, 3 if rect.size.y > 58 * point else 2)
		return
	if price > 0:
		var next := numbers(lantern.facts, lantern.level + 1, lantern.lift, lantern.boost)
		y += _lines(Vector2(room.position.x, y), "Now: " + said, 11, Color(tint.ink, 0.85), room.size.x, 2 if not upright else 1)
		_lines(Vector2(room.position.x, y), "Next: " + next, 11, Color("ffdf8a"), room.size.x, 2 if not upright else 1)
		var half := (room.size.x - gap) / 2
		_button("brighten", Rect2(foot.position, Vector2(half, tall)), "Brighten, %d" % price, true, price <= ward.coins, 14)
		_button("sell", Rect2(foot.position + Vector2(half + gap, 0), Vector2(half, tall)), out, false, true, 14)
	else:
		_lines(Vector2(room.position.x, y), said, 11.5, Color(tint.ink, 0.85), room.size.x, 2)
		_button("sell", foot, out, false, true, 14)


## What comes next, and a word of advice.
func _draw_next(room: Rect2) -> void:
	var tips: Array = ward.about.get("tips", [])
	var y := room.position.y
	if note_left > 0.0 and note != "":
		y += _lines(Vector2(room.position.x, y), note, 13.5, Color("ffe2a0"), room.size.x)
	elif ward.running:
		y += _lines(Vector2(room.position.x, y), "You can build and brighten while they walk.", 12.5, Color(tint.ink, 0.85), room.size.x)
	elif ward.wave < tips.size():
		y += _lines(Vector2(room.position.x, y), str(tips[ward.wave]), 12.5, tint.ink, room.size.x)
	else:
		# The kind of gloom they haven't met here yet, or else the last to come.
		var met := {}
		for number in range(1, ward.wave + 1):
			for group in ward.groups(number):
				met[group.kind] = true
		var newest := ""
		for group in ward.groups(ward.wave + 1):
			if newest == "" or met.has(newest):
				newest = group.kind
		newest = "%s. %s" % [ward.gloom_facts(newest).get("name", newest), ward.gloom_facts(newest).get("about", "")]
		y += _lines(Vector2(room.position.x, y), newest, 12.5, tint.ink, room.size.x)
	if room.end.y - y > 30 * point:
		_draw_wave(Rect2(room.position.x, room.end.y - 30 * point, room.size.x, 30 * point))


## The next wave as little pictures with how many of each.
func _draw_wave(room: Rect2) -> void:
	var number := ward.wave + 1
	var counts := {}
	for group in ward.groups(number):
		counts[group.kind] = counts.get(group.kind, 0) + int(group.count)
	if counts.is_empty():
		_words(room.position + Vector2(0, 19 * point), "This is the last wave.", 12, Color(tint.ink, 0.8), room.size.x)
		return
	_words(room.position + Vector2(0, 19 * point), "Next", 12, Color(tint.ink, 0.8))
	var x := room.position.x + 36 * point
	var step_ := minf(62 * point, (room.size.x - 36 * point) / counts.size())
	for kind in counts:
		scene.draw_shape(self, Vector2(x + 10 * point, room.position.y + 15 * point), 8.5 * point, kind)
		_words(Vector2(x + 21 * point, room.position.y + 20 * point), "%d" % counts[kind], 13, tint.ink)
		x += step_
