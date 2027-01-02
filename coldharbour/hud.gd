extends Control
## Everything flat on the screen. It shows what the shore tells it and says
## what was pressed. It never changes the game itself.

signal craft_pressed(recipe: String)
signal action_pressed
signal menu_pressed
signal chosen(what: String)

const Art := preload("art.gd")

var u := 1.0
var ink := Color("f0ecfa")
var button_colour := Color("4a3c96")
var play_area := Rect2(0, 0, 1280, 720)      # the part nothing covers
var card_open := false
var _top: Control
var _goal: PanelContainer
var _goal_words: VBoxContainer
var _note: Label
var _note_left := 0.0
var _bag: HFlowContainer
var _grid: GridContainer
var _menu: Button
var _action: Button
var _shade: ColorRect
var _card: PanelContainer
var _card_since := 0.0
var _card_first := ""
var _bars := []                               # [name, share, colour, alarm]
var _when := ""
var _goal_now := []
var _bag_now := {}
var _recipes_now := []
var _time := 0.0
var _last_press := ""
var _last_press_at := -1.0


## A thing's picture in the bag.
class Icon extends Control:
	var look := ""
	var colour := Color.WHITE
	func _ready() -> void:
		var pen := Pen.new()
		pen.look = look
		pen.colour = colour
		pen.position = Vector2(custom_minimum_size.x / 2.0, custom_minimum_size.y * 0.88)
		pen.scale = Vector2.ONE * custom_minimum_size.y * (0.62 if look == "tree" else 1.05)
		add_child(pen)


class Pen extends Node2D:
	var look := ""
	var colour := Color.WHITE
	func _draw() -> void:
		Art.thing(self, look, colour)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_goal = PanelContainer.new()
	_goal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_goal)
	_goal_words = VBoxContainer.new()
	_goal_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal.add_child(_goal_words)
	_note = _words("", 19)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_note)
	_bag = HFlowContainer.new()
	_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(_bag)
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grid)
	_menu = _button("Menu", func() -> void: menu_pressed.emit())
	add_child(_menu)
	_action = _button("", func() -> void:
		if _once("action " + _action.text):
			action_pressed.emit())
	_action.visible = false
	add_child(_action)
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.05, 0.12, 0.62)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_card = PanelContainer.new()
	_card.visible = false
	add_child(_card)
	resized.connect(fit)
	fit()


func _words(text: String, size_: int, colour := ink) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", roundi(size_ * u))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color("14162a"))
	label.add_theme_constant_override("outline_size", roundi(5 * u))
	return label


func _box(colour: Color, edge := Color.TRANSPARENT, pad := 8.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(9 * u))
	box.set_content_margin_all(pad * u)
	box.border_color = edge
	box.set_border_width_all(roundi(2 * u))
	return box


func _button(text: String, press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE     # space must not press the last one
	button.pressed.connect(press)
	_dress(button, 18)
	return button


func _dress(button: Button, size_: int, edge := Color.TRANSPARENT, base := button_colour) -> void:
	button.add_theme_font_size_override("font_size", roundi(size_ * u))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_stylebox_override("normal", _box(Color(base, 0.92), edge))
	button.add_theme_stylebox_override("hover", _box(base.lightened(0.1), edge))
	button.add_theme_stylebox_override("pressed", _box(base.lightened(0.25), ink))
	button.add_theme_stylebox_override("disabled", _box(Color(base.darkened(0.45), 0.8)))


## Lays everything out for this screen. A phone held upright is measured
## against a desk's width, so its words have to be drawn far larger.
func fit() -> void:
	var shape := size.x / maxf(size.y, 1.0)
	u = 2.6 if shape < 0.75 else (1.6 if shape < 1.3 else (1.4 if shape > 1.9 else 1.05))
	_dress(_menu, 17)
	_menu.size = Vector2(84, 44) * u
	_menu.position = Vector2(size.x - _menu.size.x - 10 * u, 10 * u)
	_note.add_theme_font_size_override("font_size", roundi(18 * u))
	_note.add_theme_constant_override("outline_size", roundi(5 * u))
	var was := [_goal_now, _bag_now, _recipes_now]
	_goal_now = []
	_bag_now = {}
	_recipes_now = []
	if not was[0].is_empty():
		show_goal(was[0][0], was[0][1], was[0][2])
	show_bag(was[1])
	show_recipes(was[2])
	_place()
	if card_open:
		_place_card.call_deferred()


func _place() -> void:
	var pad := 10.0 * u
	_top.position = Vector2(pad, pad)
	_top.size = Vector2(size.x - pad * 3 - _menu.size.x, 46 * u)
	_top.queue_redraw()
	_goal.position = Vector2(pad, pad * 1.6 + 46 * u)
	var goal_wide := minf(size.x - pad * 2, 390 * u)
	_goal.size = Vector2(goal_wide, 0)
	_grid.size = Vector2.ZERO
	var grid_size := _grid.get_combined_minimum_size()
	_grid.position = Vector2((size.x - grid_size.x) / 2.0, size.y - pad - grid_size.y)
	_bag.size = Vector2(size.x - pad * 2, 0)
	_bag.position = Vector2(pad, _grid.position.y - 34 * u)
	_action.size = Vector2(minf(230 * u, size.x * 0.6), 54 * u)
	_action.position = Vector2(size.x - pad - _action.size.x, _bag.position.y - _action.size.y - 8 * u)
	_note.size = Vector2(minf(size.x - pad * 2, 620 * u), 60 * u)
	_note.position = Vector2((size.x - _note.size.x) / 2.0, _action.position.y - _note.size.y - 4 * u)
	play_area = Rect2(0, 56 * u, size.x, _bag.position.y - 56 * u)


func goal_rect() -> Rect2:
	return Rect2(_goal.position, _goal.size) if _goal.visible else Rect2()


func covers(at: Vector2) -> bool:
	if card_open:
		return true
	for button in [_menu, _action]:
		if button.visible and button.get_global_rect().has_point(at):
			return true
	for button in _grid.get_children():
		if button.get_global_rect().has_point(at):
			return true
	return false


## Presses what a second finger touches. Buttons only hear the first one, and
## that is the finger that walks. A long press by both ways counts once.
func tap(at: Vector2) -> void:
	for button in [_menu, _action] + _grid.get_children():
		if button.visible and button.get_global_rect().has_point(at):
			button.pressed.emit()
			return


func _once(what: String) -> bool:
	if what == _last_press and _time - _last_press_at < 0.4:
		return false
	_last_press = what
	_last_press_at = _time
	return true


func show_status(bars: Array, when: String) -> void:
	_bars = bars
	_when = when
	_top.queue_redraw()


func _draw_top() -> void:
	var font := ThemeDB.fallback_font
	var wide := minf(150.0 * u, _top.size.x * 0.32)
	for i in _bars.size():
		var bar: Array = _bars[i]
		var at := Vector2(i * (wide + 10 * u), 0)
		var share := clampf(bar[1], 0.0, 1.0)
		var alarm: bool = share < 0.3 and fposmod(_time, 0.8) < 0.4
		_top.draw_style_box(_box(Color("14162ac8"), Color(1, 0.5, 0.5) if alarm else Color.TRANSPARENT), Rect2(at, Vector2(wide, 40 * u)))
		_top.draw_string(font, at + Vector2(9, 18) * u, "%s %d" % [bar[0], ceili(share * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(16 * u), ink)
		_top.draw_rect(Rect2(at + Vector2(9, 25) * u, Vector2(wide - 18 * u, 8 * u)), Color(1, 1, 1, 0.16))
		_top.draw_rect(Rect2(at + Vector2(9, 25) * u, Vector2((wide - 18 * u) * share, 8 * u)), bar[2])
	var from := Vector2(_bars.size() * (wide + 10 * u), 0)
	if _when != "" and _top.size.x - from.x > 40 * u:
		var lines := _when.split("\n")
		for i in lines.size():
			for ring in [4, 0]:
				if ring:
					_top.draw_string_outline(font, from + Vector2(0, 17 + i * 20) * u, lines[i], HORIZONTAL_ALIGNMENT_LEFT, _top.size.x - from.x, roundi(15 * u), roundi(5 * u), Color("14162a"))
				else:
					_top.draw_string(font, from + Vector2(0, 17 + i * 20) * u, lines[i], HORIZONTAL_ALIGNMENT_LEFT, _top.size.x - from.x, roundi(15 * u), ink)


## The task: what to do, how far along it is, and how.
func show_goal(say: String, parts: Array, tip: String) -> void:
	var now := [say, parts, tip]
	if now == _goal_now:
		return
	_goal_now = now
	_goal.visible = say != ""
	_empty(_goal_words)
	_goal.add_theme_stylebox_override("panel", _box(Color("14162ac8")))
	_goal_words.add_theme_constant_override("separation", roundi(1 * u))
	_goal_words.add_child(_words(say, 18))
	for part in parts:
		_goal_words.add_child(_words(("✓ " if part[1] else "· ") + part[0], 15, Color("2ee6c5") if part[1] else ink))
	if tip != "":
		_goal_words.add_child(_words(tip, 14, ink.darkened(0.12)))
	for label in _goal_words.get_children():
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = minf(size.x - 20 * u, 390 * u) - 20 * u
		label.add_theme_constant_override("outline_size", 0)
	_place.call_deferred()


func say(text: String, seconds := 5.0) -> void:
	_note.text = text
	_note_left = seconds
	_note.modulate.a = 1.0


func said() -> String:
	return _note.text if _note_left > 0.0 else ""


## bag: name to {count, look, colour, owned}.
func show_bag(bag: Dictionary) -> void:
	if bag == _bag_now:
		return
	_bag_now = bag.duplicate(true)
	_empty(_bag)
	_bag.add_theme_constant_override("h_separation", roundi(6 * u))
	for item in bag:
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", _box(Color("14162ac8"), Color.TRANSPARENT, 3.0))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(row)
		if not bag[item].get("owned", false):
			var icon := Icon.new()
			icon.look = bag[item].look
			icon.colour = bag[item].colour
			icon.custom_minimum_size = Vector2(22, 24) * u
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
		var label := _words("%s %d" % [item, bag[item].count] if not bag[item].get("owned", false) else item, 15, ink if not bag[item].get("owned", false) else Color("2ee6c5"))
		label.add_theme_constant_override("outline_size", 0)
		row.add_child(label)
		_bag.add_child(pill)
	_place.call_deferred()


## recipes: [{name, title, needs, can, state}] in key order.
func show_recipes(recipes: Array) -> void:
	if recipes == _recipes_now:
		return
	_recipes_now = recipes.duplicate(true)
	_empty(_grid)
	var gap := 6.0 * u
	var cell := Vector2(132, 54) * u
	var most := maxi(1, floori((size.x - 20 * u + gap) / (cell.x + gap)))
	var rows := ceili(float(recipes.size()) / most)
	_grid.columns = maxi(1, ceili(float(recipes.size()) / maxi(rows, 1)))
	_grid.add_theme_constant_override("h_separation", roundi(gap))
	_grid.add_theme_constant_override("v_separation", roundi(gap))
	for recipe in recipes:
		var button := _button("", func() -> void:
			if _once(recipe.name):
				craft_pressed.emit(recipe.name))
		_dress(button, 15, Color("2ee6c5") if recipe.can else Color(1, 1, 1, 0.12), button_colour if recipe.can else button_colour.darkened(0.45))
		button.custom_minimum_size = cell
		var words := VBoxContainer.new()
		words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_theme_constant_override("separation", roundi(-3 * u))
		for line in [[recipe.title, 17, ink], [recipe.needs, 13, Color("c8f5ea") if recipe.can else ink.darkened(0.15)]]:
			var label := _words(line[0], line[1], line[2])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_constant_override("outline_size", 0)
			label.clip_text = true
			words.add_child(label)
		button.add_child(words)
		_grid.add_child(button)
	_place.call_deferred()


func show_action(text: String) -> void:
	if _action.text != text:
		_action.text = text
		_dress(_action, 18, Color("ffd98a"), Color("8a4b2f"))
	_action.visible = text != ""


## Takes a box's children out now and frees them once nothing is using them.
## Freeing at once can crash the game when the button being clicked builds a
## new card, because that button is still sending its click.
func _empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## A card over everything: a title, lines, and buttons as [id, words].
func card(title: String, lines: Array, buttons: Array) -> void:
	card_open = true
	_card_since = 0.0
	_card_first = buttons[0][0] if not buttons.is_empty() else ""
	_empty(_card)
	_card.set_meta("asked", [title, lines, buttons])
	_card.add_theme_stylebox_override("panel", _box(Color("1d2140f7"), Color("f6b93b80"), 18.0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(scroll)
	var all := VBoxContainer.new()
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_theme_constant_override("separation", roundi(9 * u))
	scroll.add_child(all)
	var wide := minf(size.x - 60 * u, 520 * u)
	all.add_child(_words(title, 27, Color("ffd98a")))
	for line in lines:
		all.add_child(_words(str(line), 17))
	for label in all.get_children():
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wide
		label.add_theme_constant_override("outline_size", 0)
	var grid := GridContainer.new()
	grid.columns = 1 if buttons.size() <= 3 else 2
	grid.add_theme_constant_override("h_separation", roundi(8 * u))
	grid.add_theme_constant_override("v_separation", roundi(8 * u))
	all.add_child(grid)
	for i in buttons.size():
		var button := _button(buttons[i][1], func() -> void: press(buttons[i][0]))
		_dress(button, 18, Color("2ee6c5") if i == 0 else Color.TRANSPARENT)
		button.custom_minimum_size = Vector2((wide - (grid.columns - 1) * 8 * u) / grid.columns, 48 * u)
		button.clip_text = true
		grid.add_child(button)
	_shade.visible = true
	_card.visible = true
	_place_card.call_deferred()


func _place_card() -> void:
	if _card.get_child_count() == 0:
		return
	var inside: Control = _card.get_child(0).get_child(0)
	var want := inside.get_combined_minimum_size()
	var most := size.y - 70 * u
	_card.get_child(0).custom_minimum_size = Vector2(want.x, minf(want.y, most))
	_card.size = Vector2.ZERO
	await get_tree().process_frame
	_card.position = (size - _card.size) / 2.0


## A card's button counts only once the card has been there a moment, so a
## finger or key already down when it opened can't answer it.
func press(what: String) -> void:
	if not card_open or _card_since < 0.45:
		return
	close()
	chosen.emit(what)


func press_first() -> void:
	press(_card_first)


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
