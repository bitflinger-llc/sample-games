extends Control
## What is drawn over the course, in dp: a top bar (pause, the course's name,
## the goal, the stars), a line of news, and one panel at a time for the
## menu, the ready card, the pause card and the result. A panel's buttons
## wait for a fresh press, so a jump still held from play can't pick one.
##
## Pressing a button sends `chose(id)`.

signal chose(id: String)

const Kit := preload("res://layers/paper-run/kit.gd")
const PAPER := Color("f3ead7")
const INK := Color("2b2a33")
## A panel's buttons stay asleep this long, and until nothing is held.
const ARM_MSEC := 250

var kind := ""
var _u := 1.0
var _bar: PanelContainer
var _pause: Button
var _title: Label
var _goal: Label
var _stars: Label
var _news: Label
var _shade: ColorRect
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _buttons: Array[Button] = []
var _any_key := ""
var _opened := 0
var _armed := true
var _said := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", _style(Color(Jewel.INK, 0.72), 0, 10))
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(row)
	_pause = Button.new()
	_pause.text = "II"
	_pause.tooltip_text = "Pause (Esc)"
	_pause.custom_minimum_size = Vector2(48, 48)
	_pause.focus_mode = Control.FOCUS_NONE
	_dress(_pause, 18)
	_pause.pressed.connect(func() -> void: chose.emit("pause"))
	row.add_child(_pause)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	_title = _label(16, Jewel.PEARL)
	_title.clip_text = true
	words.add_child(_title)
	_goal = _label(14, Jewel.CITRINE)
	_goal.clip_text = true
	words.add_child(_goal)
	_stars = _label(20, Jewel.CITRINE)
	row.add_child(_stars)
	_news = _label(18, Jewel.PEARL)
	_news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news.add_theme_color_override("font_outline_color", Jewel.INK)
	_news.add_theme_constant_override("outline_size", 6)
	add_child(_news)
	_shade = ColorRect.new()
	_shade.color = Color(Jewel.INK, 0.6)
	_shade.visible = false
	add_child(_shade)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style(Color(Jewel.INK, 0.94), 14, 18))
	_panel.visible = false
	add_child(_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	_panel.add_child(stack)
	_panel_title = _label(24, Jewel.CITRINE)
	_panel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_panel_title)
	_panel_body = _label(17, Jewel.PEARL)
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_panel_body)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_grid)
	get_viewport().size_changed.connect(fit)
	fit()


func _label(font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _style(colour: Color, radius: int, pad: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(pad)
	box.border_color = Color(Jewel.AMETHYST, 0.8)
	box.set_border_width_all(2 if radius > 0 else 0)
	return box


func _dress(button: Button, font_size: int) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := _style(Color(Jewel.AMETHYST, 0.35) if state == "normal" else Color(Jewel.AMETHYST, 0.6), 10, 8)
		if state == "focus":
			box.bg_color = Color(0, 0, 0, 0)
			box.border_color = Jewel.CITRINE
			box.set_border_width_all(3)
		if state == "disabled":
			box.bg_color = Color(Jewel.INK, 0.6)
			box.border_color = Color(Jewel.PEARL, 0.2)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Jewel.PEARL)
	button.add_theme_color_override("font_focus_color", Jewel.PEARL)
	button.add_theme_color_override("font_hover_color", Jewel.PEARL)
	button.add_theme_color_override("font_disabled_color", Color(Jewel.PEARL, 0.45))


## Lays everything out for the screen it is on, in dp.
func fit() -> void:
	_u = Kit.units(self)
	scale = Vector2(_u, _u)
	var view := get_viewport().get_visible_rect().size / _u
	position = Vector2.ZERO
	size = view
	_bar.position = Vector2.ZERO
	_bar.size = Vector2(view.x, 0)
	_bar.custom_minimum_size = Vector2(view.x, 0)
	_news.position = Vector2(16, 74)
	_news.size = Vector2(view.x - 32, 0)
	_shade.size = view
	var upright := view.x < view.y
	var width := minf(view.x - 24.0, 620.0)
	var height := minf(view.y - 24.0, 560.0)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel.size = Vector2(width, 0)
	_grid.columns = _columns(width)
	# A scroll box asks for no height of its own: ask for the buttons', and
	# give up only what the screen lacks.
	var buttons_tall := _grid.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(0, buttons_tall)
	_panel.reset_size()
	var tall := _panel.get_combined_minimum_size().y
	if tall > height:
		_scroll.custom_minimum_size = Vector2(0, maxf(96.0, buttons_tall - (tall - height)))
	_panel.reset_size()
	_panel.size = Vector2(width, _panel.get_combined_minimum_size().y)
	_panel.position = Vector2((view.x - width) / 2.0, maxf(12.0, (view.y - _panel.size.y) / 2.0 if not upright else (view.y - _panel.size.y) * 0.4))


func _columns(width: float) -> int:
	if kind == "menu":
		return clampi(int(width / 190.0), 1, 5)
	return 1 if width < 420.0 or _buttons.size() > 3 else maxi(1, _buttons.size())


## The top bar: the course's name, its goal and the stars, or "" to leave one as it is.
func status(title: String, goal: String, stars: String) -> void:
	_title.text = title
	_goal.text = goal
	_stars.text = stars


func say(text: String, seconds := 4.0) -> void:
	_said += 1
	var mine := _said
	_news.text = text
	if text == "" or seconds <= 0.0:
		return
	await get_tree().create_timer(seconds, true, false, true).timeout
	if mine == _said:
		_news.text = ""


func news() -> String:
	return _news.text


## Shows a panel. `choices` is [{"id", "text", "enabled"?}]. With `any_key`
## set, any fresh key or tap picks that choice too, as on the ready card.
func open(panel_kind: String, title: String, body: String, choices: Array, any_key := "") -> void:
	kind = panel_kind
	_any_key = any_key
	_panel_title.text = title
	_panel_body.text = body
	_panel_body.visible = body != ""
	for button in _buttons:
		_grid.remove_child(button)
		button.queue_free()
	_buttons.clear()
	for choice in choices:
		var button := Button.new()
		button.text = str(choice.text)
		button.custom_minimum_size = Vector2(0, 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dress(button, 18)
		button.set_meta("id", choice.id)
		button.set_meta("enabled", choice.get("enabled", true))
		button.disabled = true
		var id: String = choice.id
		button.pressed.connect(func() -> void:
			if _armed and kind != "":
				chose.emit(id))
		_grid.add_child(button)
		_buttons.append(button)
	_shade.visible = true
	_panel.visible = true
	_pause.visible = false
	_armed = false
	_opened = Time.get_ticks_msec()
	fit()
	_scroll.scroll_vertical = 0


func close() -> void:
	kind = ""
	_shade.visible = false
	_panel.visible = false
	_pause.visible = true
	for button in _buttons:
		_grid.remove_child(button)
		button.queue_free()
	_buttons.clear()


func armed() -> bool:
	return _armed


## The panel's buttons, for tests: {id: Button}.
func buttons() -> Dictionary:
	var out := {}
	for button in _buttons:
		out[button.get_meta("id")] = button
	return out


func pause_button() -> Button:
	return _pause


func panel_rect() -> Rect2:
	return _panel.get_global_rect()


func bar_rect() -> Rect2:
	return _bar.get_global_rect()


func _process(_delta: float) -> void:
	if kind == "" or _armed:
		return
	if Time.get_ticks_msec() - _opened >= ARM_MSEC and not Input.is_anything_pressed():
		_armed = true
		var first: Button = null
		for button in _buttons:
			button.disabled = not button.get_meta("enabled")
			if first == null and not button.disabled:
				first = button
		if first:
			first.grab_focus()


func _input(event: InputEvent) -> void:
	if kind == "pause" and _armed and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_P]:
		# The game is paused and hears nothing: the panel takes Esc or P back.
		get_viewport().set_input_as_handled()
		chose.emit("resume")
		return
	if kind == "" or not _armed or _any_key == "":
		return
	var fresh: bool = (event is InputEventKey and event.pressed and not event.echo
		and not event.physical_keycode in [KEY_ESCAPE, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE])
	fresh = fresh or (event is InputEventScreenTouch and event.pressed and not _panel.get_global_rect().has_point(event.position))
	if fresh:
		get_viewport().set_input_as_handled()
		chose.emit(_any_key)
