extends Control
## Everything flat on the screen: numbers, goals, the basket, buttons, cards,
## and the marks over the herd. It shows what the game tells it and says what
## was pressed. It never changes the game itself.

signal pressed(what: String)

const INK := Color("fbf6ea")
const DEEP := Color("1f2a3a")
const GOLD := Color("ffd36b")
const LEAF := Color("8fe3a5")

var u := 1.0
var card_open := false
var berries := {}                    # kind to {name, colour, shape}
var marks := []                      # set each frame, drawn here
var arrows := []                     # {at, colour, shape, say}
var stick := []                      # [from, to] while a finger steers
var _bars := {}
var _top: Control
var _goal: PanelContainer
var _goal_words: VBoxContainer
var _goal_now := []
var _note: Label
var _note_back: Panel                 # keeps the words readable on snow
var _note_left := 0.0
var _bag: HBoxContainer
var _bag_now := {}
var _menu: Button
var _zoom: Button
var _act: Button
var _bell: Button
var _shade: ColorRect
var _card: PanelContainer
var _card_asked := []
var _card_since := 0.0
var _choices: Array[Button] = []
var _pick := 0
var _time := 0.0


class Berry extends Control:
	var kind := {}
	func _draw() -> void:
		shape(self, size / 2.0, minf(size.x, size.y) * 0.42, str(kind.get("shape", "round")), Color(str(kind.get("colour", "ffffff"))))

	static func shape(c: CanvasItem, at: Vector2, big: float, what: String, colour: Color) -> void:
		match what:
			"star":
				var points := PackedVector2Array()
				for i in 10:
					points.append(at + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * big * (1.15 if i % 2 == 0 else 0.52))
				c.draw_colored_polygon(points, colour)
			"drop":
				c.draw_circle(at + Vector2(0, big * 0.25), big * 0.78, colour)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-big * 0.7, 0), at + Vector2(0, -big * 1.2), at + Vector2(big * 0.7, 0)]), colour)
			"moon":
				var points := PackedVector2Array()
				for i in 11:
					points.append(at + Vector2.from_angle(PI * 0.33 + i * PI * 1.34 / 10.0) * big * 1.05)
				for i in 9:
					points.append(at + Vector2(big * 0.52, 0) + Vector2.from_angle(PI * 1.5 - i * PI / 8.0) * big * 0.8)
				c.draw_colored_polygon(points, colour)
			"glint":
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -big * 1.2), at + Vector2(big * 0.7, 0), at + Vector2(0, big * 1.2), at + Vector2(-big * 0.7, 0)]), colour)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -big * 1.2), at + Vector2(big * 0.2, 0), at + Vector2(-big * 0.7, 0)]), colour.lightened(0.5))
			"well":
				c.draw_rect(Rect2(at - Vector2(big * 0.8, big * 0.1), Vector2(big * 1.6, big)), colour)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-big * 1.1, -big * 0.35), at + Vector2(0, -big * 1.15), at + Vector2(big * 1.1, -big * 0.35)]), colour)
			"flag":
				c.draw_rect(Rect2(at + Vector2(-big * 0.6, -big), Vector2(big * 0.22, big * 2.0)), colour)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-big * 0.4, -big), at + Vector2(big * 0.95, -big * 0.45), at + Vector2(-big * 0.4, big * 0.1)]), colour)
			_:
				c.draw_circle(at, big * 0.9, colour)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_goal = PanelContainer.new()
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.visible = false
	add_child(_goal)
	_goal_words = VBoxContainer.new()
	_goal_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.add_child(_goal_words)
	_note_back = Panel.new()
	_note_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_back.visible = false
	add_child(_note_back)
	_note = _words("", 19)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_note)
	_bag = HBoxContainer.new()
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bag)
	_menu = _button("Menu", "menu")
	_zoom = _button("Zoom", "zoom")
	_bell = _button("Bell", "bell")
	_act = _button("", "act")
	for button in [_menu, _zoom, _bell, _act]:
		button.visible = false
		add_child(button)
	_shade = ColorRect.new()
	_shade.color = Color(0.05, 0.09, 0.14, 0.45)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_card = PanelContainer.new()
	_card.visible = false
	add_child(_card)
	resized.connect(fit)
	fit()


func _words(text: String, size_: float, colour := INK, edge := true) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", roundi(size_ * u))
	label.add_theme_color_override("font_color", colour)
	if edge:
		label.add_theme_color_override("font_outline_color", DEEP)
		label.add_theme_constant_override("outline_size", roundi(6 * u))
	return label


func _box(colour: Color, edge := Color.TRANSPARENT, pad := 8.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(12 * u))
	box.set_content_margin_all(pad * u)
	box.border_color = edge
	box.set_border_width_all(roundi(3 * u))
	return box


func _button(text: String, what: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE     # space must not press the last one
	button.pressed.connect(func() -> void: pressed.emit(what))
	_dress(button, 18)
	return button


func _dress(button: Button, size_: float, edge := Color.TRANSPARENT, base := Color("2f5d50")) -> void:
	button.add_theme_font_size_override("font_size", roundi(size_ * u))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_stylebox_override("normal", _box(Color(base, 0.95), edge))
	button.add_theme_stylebox_override("hover", _box(base.lightened(0.07), edge))
	button.add_theme_stylebox_override("pressed", _box(base.lightened(0.2), INK))


## A phone held upright is measured against a desk's width, so its words have
## to be drawn far larger.
func fit() -> void:
	var shape := size.x / maxf(size.y, 1.0)
	u = 2.6 if shape < 0.75 else (1.6 if shape < 1.3 else (1.45 if shape > 1.9 else 1.1))
	_note.add_theme_font_size_override("font_size", roundi(19 * u))
	_note.add_theme_constant_override("outline_size", roundi(6 * u))
	_dress(_menu, 17)
	_dress(_zoom, 17)
	_dress(_bell, 18, GOLD, Color("6b4a8f"))
	_dress(_act, 18, GOLD, Color("8a4b2f"))
	var goal := _goal_now
	_goal_now = []
	if not goal.is_empty():
		show_goal(goal[0], goal[1], goal[2])
	var bag := _bag_now
	_bag_now = {}
	if not bag.is_empty():
		show_bag(bag.counts, bag.hand, bag.most)
	_place()
	if card_open:
		var kept := _pick
		card(_card_asked[0], _card_asked[1], _card_asked[2])
		_pick = kept
		_show_pick()


func narrow() -> bool:
	return size.x < size.y


func _place() -> void:
	var pad := 10.0 * u
	_menu.size = Vector2(78, 46) * u
	_menu.position = Vector2(size.x - _menu.size.x - pad, pad)
	_zoom.size = Vector2(78, 46) * u
	_zoom.position = _menu.position + Vector2(0, 52 * u)
	_top.position = Vector2(pad, pad)
	_top.size = Vector2(_menu.position.x - pad * 2, 46 * u)
	_top.queue_redraw()
	_goal.position = Vector2(pad, pad + 52 * u)
	_goal.size = Vector2(_goal_wide(), 0)
	_bag.size = Vector2.ZERO
	var bag := _bag.get_combined_minimum_size()
	_bell.size = Vector2(86, 60) * u
	_act.size = Vector2(minf(270 * u, size.x - _bell.size.x - pad * 3), 60 * u)
	_bell.position = Vector2(size.x - pad - _bell.size.x, size.y - pad - _bell.size.y)
	if narrow():
		_bag.position = Vector2(pad, size.y - pad - bag.y)
		_act.position = Vector2(size.x - pad - _act.size.x, _bell.position.y - _act.size.y - pad)
	else:
		_bag.position = Vector2(pad, size.y - pad - bag.y)
		_act.position = Vector2(_bell.position.x - pad - _act.size.x, _bell.position.y)
	_note.size = Vector2(minf(size.x - pad * 2, 640 * u), 80 * u)
	_note.position = Vector2((size.x - _note.size.x) / 2.0, (_act.position.y if narrow() or _act.visible else _bell.position.y) - _note.size.y - 6 * u)
	_back_note()


## Fits the dark plate to the words on it.
func _back_note() -> void:
	var letters := roundi(19 * u)
	var font := _note.get_theme_font("font")
	var need := font.get_multiline_string_size(_note.text, HORIZONTAL_ALIGNMENT_CENTER, _note.size.x, letters)
	_note_back.add_theme_stylebox_override("panel", _box(Color(DEEP, 0.72)))
	_note_back.size = Vector2(need.x + 24 * u, need.y + 8 * u)
	_note_back.position = Vector2(_note.position.x + (_note.size.x - _note_back.size.x) / 2.0, _note.position.y + _note.size.y - need.y - 4 * u)


func _goal_wide() -> float:
	return minf(size.x - 108 * u, 330 * u)


func show_play(on: bool, bell: bool) -> void:
	_menu.visible = on
	_zoom.visible = on
	_bell.visible = on and bell
	_bag.visible = on
	_top.visible = on
	if not on:
		_goal.visible = false
		_act.visible = false
		marks = []
		arrows = []
	_place()


func covers(at: Vector2) -> bool:
	if card_open:
		return true
	return _under(at) != null


func _under(at: Vector2) -> Button:
	for button in [_menu, _zoom, _bell, _act] + _bag.get_children():
		if button is Button and button.visible and button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			return button
	return null


## Presses what a second finger touches: buttons only hear the first one, and
## that is the finger that walks.
func tap(at: Vector2) -> void:
	var button := _under(at)
	if button != null:
		button.pressed.emit()


## bars: {left (0 to 1), words, purse, held, herd, extra}.
func show_status(bars: Dictionary) -> void:
	_bars = bars
	_top.queue_redraw()


func _draw_top() -> void:
	if _bars.is_empty():
		return
	var font := ThemeDB.fallback_font
	var high := 44.0 * u
	var x := 0.0
	var pills := []
	pills.append(["sun", str(_bars.words)])
	pills.append(["held", str(_bars.held)])
	pills.append(["well", str(_bars.purse)])
	pills.append(["herd", str(_bars.herd)])
	var letters := roundi(21 * u)
	for pill in pills:
		var wide: float = 40 * u + font.get_string_size(pill[1], HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		if pill[0] == "sun":
			wide = maxf(wide, 88 * u)
		var late: bool = pill[0] == "sun" and _bars.left < 0.12 and fposmod(_time, 0.8) < 0.4
		_top.draw_style_box(_box(Color(DEEP, 0.82), Color("ff8a6b") if late else Color.TRANSPARENT), Rect2(x, 0, wide, high))
		var at := Vector2(x + 19 * u, high / 2.0)
		match pill[0]:
			"sun":
				_top.draw_arc(at, 10 * u, 0, TAU, 24, Color(1, 1, 1, 0.2), 5 * u)
				_top.draw_arc(at, 10 * u, -PI / 2, -PI / 2 + TAU * clampf(_bars.left, 0.001, 1.0), 24, Color("a9b8ff") if _bars.get("night", false) else GOLD, 5 * u)
			"held": Berry.shape(_top, at, 10 * u, "glint", GOLD)
			"well": Berry.shape(_top, at, 11 * u, "well", Color("c9b8ff"))
			"herd":
				_top.draw_circle(at + Vector2(0, 2 * u), 9 * u, LEAF)
				for side in [-1.0, 1.0]:
					_top.draw_circle(at + Vector2(3.5 * side, 1) * u, 1.8 * u, DEEP)
					_top.draw_line(at + Vector2(0, -6) * u, at + Vector2(5 * side, -13) * u, LEAF, 3 * u)
		_top.draw_string(font, Vector2(x + 34 * u, high / 2.0 + letters * 0.36), pill[1], HORIZONTAL_ALIGNMENT_LEFT, -1, letters, INK)
		x += wide + 6 * u


## What to do: [words, along, of, done] for each goal.
func show_goal(say_: String, goals: Array, star: Array) -> void:
	var now := [say_, goals, star]
	if now == _goal_now:
		return
	_goal_now = now.duplicate(true)
	_empty(_goal_words)
	_goal.visible = not goals.is_empty() or say_ != ""
	_goal.add_theme_stylebox_override("panel", _box(Color(DEEP, 0.82), Color.TRANSPARENT, 10.0))
	_goal_words.add_theme_constant_override("separation", roundi(3 * u))
	for goal in goals:
		var count := "" if goal[2] <= 1 else "  %d of %d" % [goal[1], goal[2]]
		_goal_words.add_child(_words(("✓ " if goal[3] else "") + goal[0] + count, 17, LEAF if goal[3] else INK, false))
	if say_ != "":
		_goal_words.add_child(_words(say_, 14, Color("d6dfe6"), false))
	if not star.is_empty():
		_goal_words.add_child(_words(("★ " if star[3] else "☆ ") + star[0] + ("" if star[2] <= 1 or star[3] else "  %d" % star[1]), 14, GOLD, false))
	for label in _goal_words.get_children():
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = _goal_wide() - 20 * u
	_place.call_deferred()


func say(text: String, seconds := 5.0) -> void:
	_note.text = text
	_note_left = seconds
	_note.modulate.a = 1.0
	_back_note()


func said() -> String:
	return _note.text if _note_left > 0.0 else ""


## The basket: a slot for each kind of berry met, with the chosen one ringed.
func show_bag(counts: Dictionary, hand: String, most: int) -> void:
	var now := {"counts": counts, "hand": hand, "most": most}
	if now == _bag_now:
		return
	_bag_now = now.duplicate(true)
	_empty(_bag)
	_bag.add_theme_constant_override("separation", roundi(5 * u))
	var held := 0
	for kind in counts:
		held += counts[kind]
	for kind in counts:
		var button := _button("", "hand:" + kind)
		var chosen: bool = kind == hand
		_dress(button, 18, GOLD if chosen else Color.TRANSPARENT, Color("3d6b7a") if chosen else DEEP)
		button.custom_minimum_size = Vector2(62, 60) * u
		var icon := Berry.new()
		icon.kind = berries.get(kind, {})
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = Vector2(5, 14) * u
		icon.size = Vector2(28, 32) * u
		button.add_child(icon)
		var count := _words(str(counts[kind]), 23, INK if counts[kind] > 0 else Color(INK, 0.45), false)
		count.position = Vector2(36, 13) * u
		button.add_child(count)
		if counts[kind] == 0:
			icon.modulate.a = 0.4
		_bag.add_child(button)
	var room := _words("%d/%d" % [held, most], 17, GOLD if held >= most else INK)
	room.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bag.add_child(room)
	_place.call_deferred()


func show_action(text: String) -> void:
	if _act.text == text and _act.visible == (text != ""):
		return
	_act.text = text
	_act.visible = text != ""
	_act.add_theme_font_size_override("font_size", roundi((15 if text.length() > 22 else 18) * u))
	_place()


func _draw() -> void:
	if card_open:
		return
	for mark in marks:
		_draw_mark(mark)
	var middle := size / 2.0
	for arrow in arrows:
		var inside := Rect2(Vector2(50, 130) * u, size - Vector2(100, 230) * u)
		if inside.has_point(arrow.at):
			if arrow.get("pin", false):
				var hop := absf(sin(_time * 4.0)) * 8 * u
				var tip: Vector2 = arrow.at - Vector2(0, 14 * u + hop)
				draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-13, -20) * u, tip + Vector2(13, -20) * u]), DEEP)
				draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -4) * u, tip + Vector2(-9, -17) * u, tip + Vector2(9, -17) * u]), arrow.colour)
			continue
		var way: Vector2 = (arrow.at - middle).normalized()
		var half := inside.size / 2.0
		var far := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		var at := inside.get_center() + way * far
		var words := _goal.get_global_rect().grow(26 * u)
		if _goal.visible and words.has_point(at):
			at.y = words.end.y
		draw_circle(at, 21 * u, Color(DEEP, 0.85))
		draw_colored_polygon(PackedVector2Array([at + way * 33 * u, at + way.rotated(0.55) * 21 * u, at + way.rotated(-0.55) * 21 * u]), arrow.colour)
		Berry.shape(self, at, 10 * u, arrow.shape, arrow.colour)
	if stick.size() == 2:
		draw_arc(stick[0], 60 * u, 0, TAU, 32, Color(1, 1, 1, 0.35), 3 * u)
		draw_circle(stick[1], 24 * u, Color(1, 1, 1, 0.4))


## Over a mossling: its last meals, how its glint is coming, and any trouble.
func _draw_mark(mark: Dictionary) -> void:
	var at: Vector2 = mark.at
	var dot := 6.5 * u
	if mark.has("dig"):
		draw_arc(at, 17 * u, 0, TAU, 24, Color(DEEP, 0.7), 7 * u)
		draw_arc(at, 17 * u, -PI / 2, -PI / 2 + TAU * mark.dig, 24, INK, 5 * u)
		return
	if mark.has("wants"):
		draw_style_box(_box(INK, DEEP, 4.0), Rect2(at - Vector2(23, 46) * u, Vector2(46, 42) * u))
		if mark.happy:
			draw_polyline(PackedVector2Array([at + Vector2(-11, -26) * u, at + Vector2(-3, -17) * u, at + Vector2(12, -36) * u]), Color("2f9a5a"), 6 * u)
		else:
			draw_circle(at + Vector2(0, -22) * u, 13 * u, mark.wants)
			for side in [-1.0, 1.0]:
				draw_circle(at + Vector2(5 * side, -23) * u, 2.6 * u, DEEP)
				draw_line(at + Vector2(0, -34) * u, at + Vector2(6 * side, -42) * u, Color("4d8f45"), 3 * u)
			var name_ := str(mark.name)
			var wide := ThemeDB.fallback_font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14 * u)).x
			draw_string_outline(ThemeDB.fallback_font, at + Vector2(-wide / 2.0, 11 * u), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14 * u), roundi(5 * u), DEEP)
			draw_string(ThemeDB.fallback_font, at + Vector2(-wide / 2.0, 11 * u), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14 * u), INK)
		return
	var count: int = mark.of
	var wide := (count - 1) * dot * 2.5
	draw_style_box(_box(Color(DEEP, 0.8 if mark.ate else 0.45), GOLD if mark.follow else Color.TRANSPARENT, 0.0), Rect2(at - Vector2(wide / 2.0 + dot * 1.6, dot * 1.6), Vector2(wide + dot * 3.2, dot * 3.2)))
	for i in count:
		var spot := at + Vector2(-wide / 2.0 + i * dot * 2.5, 0)
		if i < mark.meals.size():
			var kind: Dictionary = berries.get(mark.meals[i], {})
			Berry.shape(self, spot, dot, str(kind.get("shape", "round")), Color(str(kind.get("colour", "ffffff"))))
		else:
			draw_arc(spot, dot * 0.75, 0, TAU, 12, Color(1, 1, 1, 0.75), 1.6 * u)
	if mark.busy > 0.0:
		var spot := at - Vector2(0, dot * 3.6)
		draw_arc(spot, dot * 1.5, 0, TAU, 20, Color(DEEP, 0.8), 5 * u)
		draw_arc(spot, dot * 1.5, -PI / 2, -PI / 2 + TAU * mark.busy, 20, GOLD, 4 * u)
	elif mark.trouble != "":
		var spot := at - Vector2(0, dot * 4.0)
		draw_circle(spot, dot * 1.9, INK)
		match mark.trouble:
			"wet":
				Berry.shape(self, spot, dot * 1.1, "drop", Color("3f7fd0"))
			"cold":
				for i in 3:
					var way := Vector2.from_angle(i * PI / 3.0) * dot * 1.4
					draw_line(spot - way, spot + way, Color("3f7fd0"), 2.5 * u)
			"shy":
				draw_string(ThemeDB.fallback_font, spot + Vector2(-dot * 0.55, dot * 1.1), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(20 * u), Color("8a4bd0"))


## Takes a box's children out now and frees them once nothing is using them.
## Freeing at once crashed the game when the button being clicked built a new
## card, because that button was still sending its click.
func _empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


# --- Cards -------------------------------------------------------------------------

## A card over everything: a title, lines, and buttons as [id, words]. A line
## that is a Dictionary {berry or colour, say} gets a picture beside it.
func card(title: String, lines: Array, buttons: Array) -> void:
	card_open = true
	_card_since = 0.0
	_pick = 0
	_choices.clear()
	_card_asked = [title, lines, buttons]
	_empty(_card)
	_card.add_theme_stylebox_override("panel", _box(Color("fff6e0"), Color("c9945a"), 18.0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(scroll)
	var all := VBoxContainer.new()
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_theme_constant_override("separation", roundi(8 * u))
	scroll.add_child(all)
	var wide := minf(size.x - 60 * u, 540 * u)
	var brown := Color("4a3426")
	var head := _words(title, 28, Color("8a3f2f"), false)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = wide
	all.add_child(head)
	for line in lines:
		if line is Dictionary:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", roundi(10 * u))
			var icon := Berry.new()
			icon.kind = line.icon
			icon.custom_minimum_size = Vector2(26, 26) * u
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(icon)
			var words := _words(str(line.say), 16, brown, false)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.custom_minimum_size.x = wide - 36 * u
			row.add_child(words)
			all.add_child(row)
		else:
			var words := _words(str(line), 18, brown, false)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.custom_minimum_size.x = wide
			all.add_child(words)
	var grid := GridContainer.new()
	grid.columns = 1 if buttons.size() <= 3 or narrow() else 2
	grid.add_theme_constant_override("h_separation", roundi(8 * u))
	grid.add_theme_constant_override("v_separation", roundi(8 * u))
	all.add_child(grid)
	for i in buttons.size():
		var button := Button.new()
		button.text = buttons[i][1]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void: press(i))
		button.custom_minimum_size = Vector2((wide - (grid.columns - 1) * 8 * u) / grid.columns, 48 * u)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grid.add_child(button)
		_choices.append(button)
	_show_pick()
	_shade.visible = true
	_card.visible = true
	_card.modulate.a = 0.0
	_place_card.call_deferred()


func _place_card() -> void:
	if _card.get_child_count() == 0:
		return
	var inside: Control = _card.get_child(0).get_child(0)
	await get_tree().process_frame
	if not is_instance_valid(inside):
		return
	var want := inside.get_combined_minimum_size()
	_card.get_child(0).custom_minimum_size = Vector2(want.x + 6 * u, minf(want.y, size.y - 70 * u))
	_card.size = Vector2.ZERO
	await get_tree().process_frame
	_card.position = (size - _card.size) / 2.0
	_card.modulate.a = 1.0


func _show_pick() -> void:
	for i in _choices.size():
		_dress(_choices[i], 18, Color("e08a2e") if i == _pick else Color.TRANSPARENT, Color("2f7a5e") if i == _pick else Color("56796c"))


## Moves the ring from button to button, for a keyboard.
func move_pick(by: int) -> void:
	if _choices.is_empty():
		return
	_pick = posmod(_pick + by, _choices.size())
	_show_pick()
	(_card.get_child(0) as ScrollContainer).ensure_control_visible(_choices[_pick])


## A card's button counts only once the card has been there a moment, so a
## finger or key already down when it opened can't answer it.
func press(which: int) -> void:
	if not card_open or _card_since < 0.45 or which >= _card_asked[2].size():
		return
	var what: String = _card_asked[2][which][0]
	close()
	pressed.emit(what)


func press_pick() -> void:
	press(_pick)


## Escape: the card's own way back, if it has one.
func press_back() -> void:
	for i in _card_asked[2].size():
		if _card_asked[2][i][0] in ["back", "resume", "title"]:
			press(i)
			return


func close() -> void:
	card_open = false
	_card.visible = false
	_shade.visible = false


func _process(delta: float) -> void:
	_time += delta
	_card_since += delta
	if _note_left > 0.0:
		_note_left -= delta
		_note.modulate.a = clampf(_note_left * 2.0, 0.0, 1.0)
		_note_back.modulate.a = _note.modulate.a
		_note_back.visible = _note_left > 0.0
	queue_redraw()
	if not _bars.is_empty() and _bars.left < 0.12:
		_top.queue_redraw()
