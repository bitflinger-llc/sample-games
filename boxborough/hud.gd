extends CanvasLayer
## Everything flat on the screen: the numbers, the task, the buttons, the
## message line and the cards. It asks for things with signals and never
## changes the town itself.

signal picked(tool_id: String)
signal undo_pressed
signal menu_pressed
signal wishes_pressed
signal closer_pressed
signal chosen(what: String)          # a card's button

var can_grow := false                # whether growing has been learned yet
var u := 1.0                         # how much larger than a desk's screen
var _least := 0                      # the smallest words, before `u`
var _tool_words := 14
var _numbers: Label
var _why: Label
var _task: PanelContainer
var _task_words: VBoxContainer
var _says: Label
var _grid: GridContainer
var _buttons := {}
var _menu: Button
var _wishes: Button
var _undo: Button
var _closer: Button
var _shade: ColorRect
var _card: PanelContainer
var _tools: Array = []
var _task_now: Array = []
var _says_left := 0.0
var _resting := ""


func _ready() -> void:
	_numbers = _words("", 24)
	add_child(_numbers)
	_why = _words("", 18, Jewel.AQUA)
	add_child(_why)
	_task = PanelContainer.new()
	_task.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_task)
	_task_words = VBoxContainer.new()
	_task_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task.add_child(_task_words)
	_says = _words("", 21)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_says)
	_grid = GridContainer.new()
	add_child(_grid)
	_menu = _button("Menu", func() -> void: menu_pressed.emit())
	add_child(_menu)
	_wishes = _button("Wishes", func() -> void: wishes_pressed.emit())
	add_child(_wishes)
	_closer = _button("Zoom in", func() -> void: closer_pressed.emit())
	add_child(_closer)
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.03, 0.08, 0.7)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_card = PanelContainer.new()
	_card.visible = false
	add_child(_card)


func _words(text: String, size: int, colour := Jewel.PEARL) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", roundi(maxi(size, _least) * u))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Jewel.INK)
	label.add_theme_constant_override("outline_size", roundi(4 * u))
	return label


func _box(colour: Color, edge := Color.TRANSPARENT, inside := 10.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(10 * u))
	box.set_content_margin_all(inside * u)
	if edge.a > 0.0:
		box.border_color = edge
		box.set_border_width_all(roundi(2 * u))
	return box


func _button(text: String, press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	# No focus: space and enter must not press what was tapped last.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(press)
	_dress(button)
	return button


func _dress(button: Button, size := 20, inside := 10.0) -> void:
	button.add_theme_font_size_override("font_size", roundi(size * u))
	button.add_theme_color_override("font_color", Jewel.PEARL)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _box(Color("2c2447e6"), Color.TRANSPARENT, inside))
	button.add_theme_stylebox_override("hover", _box(Color("3d3266f0"), Color.TRANSPARENT, inside))
	button.add_theme_stylebox_override("pressed", _box(Color("5a3fb0f5"), Jewel.AQUA, inside))
	button.add_theme_stylebox_override("hover_pressed", _box(Color("5a3fb0f5"), Jewel.AQUA, inside))
	button.add_theme_stylebox_override("disabled", _box(Color("2c244799"), Color.TRANSPARENT, inside))


## Lays everything out for a screen, and returns the part left for the board.
func fit(screen: Vector2) -> Rect2:
	var tall := screen.y > screen.x
	var side := screen.x / screen.y > 1.9
	# The screen is measured against a desk's, so a phone's comes out small:
	# held upright it needs far larger words, and on its side a little larger.
	u = 2.3 if tall else (1.3 if side else 1.0)
	_least = 18 if tall or side else 0
	_tool_words = 18 if tall or side else 14
	var pad := (12.0 if not side else 8.0) * u
	for label in [[_numbers, 22], [_why, 17], [_says, 19]]:
		label[0].add_theme_font_size_override("font_size", roundi(maxi(label[1], _least) * u))
		label[0].add_theme_constant_override("outline_size", roundi(4 * u))
	_task.add_theme_stylebox_override("panel", _box(Color("17141fcc")))
	# Old words would hold the card at its old width.
	for child in _task_words.get_children():
		_task_words.remove_child(child)
		child.queue_free()
	_task.custom_minimum_size.x = screen.x - pad * 2 if tall else 270 * u
	_task.size = Vector2(_task.custom_minimum_size.x, 0)
	if not _task_now.is_empty():
		show_task(_task_now[0], _task_now[1], _task_now[2], _task_now[3])
	if side:
		return _fit_side(screen, pad)
	for button in [[_menu, 96], [_wishes, 130], [_closer, 130]]:
		_dress(button[0])
		button[0].custom_minimum_size = Vector2(button[1], 48) * u
		button[0].size = button[0].custom_minimum_size
	_menu.position = Vector2(screen.x - pad - 96 * u, pad)
	_wishes.position = Vector2(screen.x - pad - 130 * u, pad + 56 * u) if not tall else _menu.position - Vector2(138 * u, 0)
	_closer.position = Vector2(screen.x - pad - 130 * u, pad + 112 * u) if not tall else Vector2(pad, pad)
	_numbers.position = Vector2(pad, pad)
	_numbers.size = Vector2(screen.x - pad * 2 - 110 * u, 0)
	# Tools: as many to a row as fit, and on a phone the whole width of it.
	var cell := Vector2(104, 66) * u
	var gap := 6.0 * u
	var most := maxi(1, floori((screen.x - pad * 2 + gap) / (cell.x + gap)))
	var count := _tools.size() + (3 if can_grow else 2)
	var rows := ceili(float(count) / most)
	var columns := ceili(float(count) / rows)
	if tall:
		cell.x = (screen.x - pad * 2 + gap) / columns - gap
	_lay_grid(columns, cell, gap)
	_grid.position = Vector2((screen.x - _grid.size.x) / 2.0, screen.y - pad - _grid.size.y)
	var line := (54.0 if not tall else 78.0) * u
	_says.position = Vector2(pad, _grid.position.y - line - 4 * u)
	_says.size = Vector2(screen.x - pad * 2, line)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if tall:
		_numbers.position.y = pad + 56 * u
		_numbers.size.x = screen.x - pad * 2
		_why.position = Vector2(pad, _numbers.position.y + 62 * u)
		_task.position = Vector2(pad, _why.position.y + 28 * u)
		var top := _task.position.y + 170 * u
		return Rect2(pad, top, screen.x - pad * 2, _says.position.y - top)
	_why.position = Vector2(pad, pad + 32 * u)
	_task.position = Vector2(pad, pad + 64 * u)
	var from := pad + 40 * u
	return Rect2(pad, from, screen.x - pad * 2, _says.position.y + 18 * u - from)


## A phone on its side is short, so the buttons stand in columns down the right
## and the board gets the height.
func _fit_side(screen: Vector2, pad: float) -> Rect2:
	var gap := 5.0 * u
	var top := 44.0 * u
	var count := _tools.size() + (3 if can_grow else 2)
	var room := screen.y - pad * 2 - top - gap
	var columns := 2
	while (room + gap) / ceili(float(count) / columns) - gap < 48.0 * u and columns < 5:
		columns += 1
	var cell := Vector2(112.0 * u, minf(66.0 * u, (room + gap) / ceili(float(count) / columns) - gap))
	_lay_grid(columns, cell, gap)
	var left := screen.x - pad - _grid.size.x
	_grid.position = Vector2(left, pad + top + gap)
	for button in [_menu, _wishes, _closer]:
		_dress(button, 18, 4.0)
		button.custom_minimum_size = Vector2((_grid.size.x - gap) / 2.0, top)
		button.size = button.custom_minimum_size
	_wishes.position = Vector2(left, pad)
	_menu.position = Vector2(left + _wishes.size.x + gap, pad)
	_closer.position = Vector2(pad, screen.y - pad - top)
	_numbers.position = Vector2(pad, pad)
	_numbers.size = Vector2(left - pad * 2, 0)
	_why.position = Vector2(pad, pad + 30 * u)
	_task.position = Vector2(pad, pad + 58 * u)
	var from := pad * 2 + _task.custom_minimum_size.x
	var line := 54.0 * u
	_says.position = Vector2(pad * 2 + _closer.size.x, screen.y - pad - line)
	_says.size = Vector2(left - pad - _says.position.x, line)
	_says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var high := pad + 34 * u
	return Rect2(from, high, left - pad - from, _says.position.y + 14 * u - high)


func _lay_grid(columns: int, cell: Vector2, gap: float) -> void:
	_grid.columns = columns
	_grid.add_theme_constant_override("h_separation", roundi(gap))
	_grid.add_theme_constant_override("v_separation", roundi(gap))
	_fill_grid(cell)
	_grid.size = Vector2(columns * (cell.x + gap) - gap, ceili(float(_grid.get_child_count()) / columns) * (cell.y + gap) - gap)


## Whether words or buttons are over this point.
func covers(point: Vector2) -> bool:
	if _task.visible and _task.get_global_rect().has_point(point):
		return true
	return _grid.get_global_rect().has_point(point) or _says.get_global_rect().has_point(point) or point.y < _why.position.y + _why.size.y and point.x < _numbers.position.x + _numbers.size.x


func show_closer(close: bool) -> void:
	_closer.text = "Zoom out" if close else "Zoom in"
	# Close up, the ground runs on behind the words, and snow is as pale as they are.
	for label in [_numbers, _why, _says]:
		if close:
			var back := StyleBoxFlat.new()
			back.bg_color = Color("17141fb0")
			label.add_theme_stylebox_override("normal", back)
		else:
			label.remove_theme_stylebox_override("normal")


func set_tools(tools: Array) -> void:
	_tools = tools


func _fill_grid(cell: Vector2) -> void:
	var held := ""
	for id in _buttons:
		if _buttons[id].button_pressed:
			held = id
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_buttons.clear()
	for entry in _tools + ([["grow", "Grow"]] if can_grow else []) + [["clear", "Clear"]]:
		var id: String = entry[0]
		var button := _button(entry[1], func() -> void: picked.emit(id))
		button.toggle_mode = true
		# Chosen on the way down, so a quick tap on the board can't get in first.
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		button.custom_minimum_size = cell
		button.clip_text = true
		_dress(button, _tool_words, 4.0)
		_grid.add_child(button)
		_buttons[id] = button
	_undo = _button("Undo", func() -> void: undo_pressed.emit())
	_undo.custom_minimum_size = cell
	_dress(_undo, _tool_words, 4.0)
	_grid.add_child(_undo)
	choose(held)


func choose(id: String) -> void:
	for key in _buttons:
		_buttons[key].set_pressed_no_signal(key == id)


## Prices and what can be afforded, on the buttons.
func show_prices(prices: Dictionary, coins: float, can_undo: bool) -> void:
	for id in prices:
		if _buttons.has(id):
			var dear: bool = coins < prices[id][1]
			_buttons[id].text = "%s\n%d" % prices[id]
			_buttons[id].add_theme_color_override("font_color", Color("9a90b8") if dear else Jewel.PEARL)
	if _undo != null:
		_undo.disabled = not can_undo


func show_numbers(numbers: String, why: String, trouble: bool) -> void:
	_numbers.text = numbers
	_numbers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_why.text = why
	_why.add_theme_color_override("font_color", Jewel.CITRINE if trouble else Jewel.AQUA)


## The task card: a small heading, the task, how far along each part is, and a tip.
func show_task(heading: String, say: String, parts: Array, tip: String) -> void:
	_task_now = [heading, say, parts, tip]
	for child in _task_words.get_children():
		_task_words.remove_child(child)
		child.queue_free()
	_task.visible = heading != ""
	var lines := [[heading, 14, Jewel.AQUA], [say, 18, Jewel.PEARL]]
	for part in parts:
		lines.append([("✓ " if part[1] else "") + part[0], 15, Jewel.AQUA if part[1] else Jewel.CITRINE])
	if tip != "":
		lines.append([tip, 14, Color("c9bfff")])
	for line in lines:
		var label := _words(line[0], line[1], line[2])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = _task.custom_minimum_size.x - 20 * u
		_task_words.add_child(label)
	_task.size = Vector2(_task.custom_minimum_size.x, 0)


func set_wishes(text: String) -> void:
	_wishes.visible = text != ""
	_wishes.text = text


## Says something for a while. `rest` is what the line goes back to.
func say(text: String, trouble := false, seconds := 4.0) -> void:
	_says.text = text
	_says.add_theme_color_override("font_color", Jewel.CITRINE if trouble else Jewel.PEARL)
	_says_left = seconds


func hush() -> void:
	_says_left = 0.0


func rest(text: String) -> void:
	_resting = text
	if _says_left <= 0.0:
		_says.text = text
		_says.add_theme_color_override("font_color", Color("c9bfff"))


func _process(delta: float) -> void:
	if _says_left > 0.0:
		_says_left -= delta
		if _says_left <= 0.0:
			rest(_resting)


# --- Cards ------------------------------------------------------------------

func card_open() -> bool:
	return _card.visible


## A card over the town. `lines` are [text, size, colour]; `buttons` are
## [text, what `chosen` says], or [text, what, true] when it can't be pressed.
func show_card(title: String, lines: Array, buttons: Array) -> void:
	for child in _card.get_children():
		_card.remove_child(child)
		child.queue_free()
	var screen := get_viewport().get_visible_rect().size
	var wide := minf(screen.x - 24 * u, 620 * u)
	_card.add_theme_stylebox_override("panel", _box(Color("1b1545f7"), Jewel.AMETHYST))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", roundi(7 * u))
	scroll.add_child(stack)
	for line in [[title, 28, Jewel.PEARL]] + lines:
		var label := _words(line[0], line[1], line[2])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wide - 40 * u
		stack.add_child(label)
	for entry in buttons:
		var what: String = entry[1]
		var button := _button(entry[0], func() -> void: chosen.emit(what))
		_dress(button, 19)
		button.custom_minimum_size.y = 46 * u
		button.disabled = entry.size() > 2 and entry[2]
		stack.add_child(button)
	_card.visible = true
	_shade.visible = true
	_card.size = Vector2.ZERO
	# Wrapped words know their height only once laid out.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(stack):
		return
	var tall := minf(stack.get_combined_minimum_size().y + 24 * u, screen.y - 24 * u)
	_card.size = Vector2(wide, tall)
	_card.position = (screen - _card.size) / 2.0


func hide_card() -> void:
	_card.visible = false
	_shade.visible = false
