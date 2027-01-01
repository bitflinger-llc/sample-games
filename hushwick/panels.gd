extends Control
## Everything Hushwick asks in words: the title, the rooms, a book, a page won.
## Made of ordinary buttons, so touch, mouse, arrow keys and a pad all work.

const PEARL := Color("f0ecfa")
const NIGHT := Color("1b1530")
const EDGE := Color("d8b46a")

var ui := 1.0                        # how much bigger letters are on a tall screen
var _closes := Callable()            # what Escape does, when it does anything


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false


func close() -> void:
	visible = false
	for child in get_children():
		child.queue_free()


## `rows` is a list of rows. A row is a String (a line of text) or an Array of
## buttons `{text, do, off, pick}`: `off` greys one out, `pick` is where the
## keyboard starts.
func open(title: String, body: String, rows: Array, closes := Callable(), art := Callable()) -> void:
	close()
	_closes = closes
	visible = true
	var dim := ColorRect.new()
	dim.color = Color("0c0818", 0.78)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(middle)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(NIGHT, EDGE, 3, 26))
	middle.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(10 * ui))
	column.custom_minimum_size.x = minf(size.x * 0.9 - 60.0 * ui, 760.0 * ui)
	card.add_child(column)
	column.add_child(_words(title, 34, EDGE))
	if art.is_valid():
		var picture := Control.new()
		picture.custom_minimum_size.y = 104.0 * ui
		picture.draw.connect(func(): art.call(picture))
		column.add_child(picture)
	if body != "":
		column.add_child(_words(body, 22, PEARL))
	var high := 60.0 if rows.size() <= 5 else 46.0
	var first: Button = null
	for row in rows:
		if row is String:
			column.add_child(_words(row, 18, Color(PEARL, 0.75)))
			continue
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", int(10 * ui))
		column.add_child(line)
		for want in row:
			var button := _button(want)
			button.custom_minimum_size.y = high * ui
			line.add_child(button)
			if not button.disabled and (first == null or want.get("pick", false)):
				first = button
	if first != null:
		first.grab_focus.call_deferred()


func _words(text: String, high: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", int(high * ui))
	label.add_theme_color_override("font_color", colour)
	return label


func _button(want: Dictionary) -> Button:
	var button := Button.new()
	button.text = str(want.text)
	button.disabled = want.get("off", false)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.clip_text = false
	button.add_theme_font_size_override("font_size", int(20 * ui))
	button.add_theme_stylebox_override("normal", _box(Color("3a2f6e"), Color("5b4f96"), 2, 8))
	button.add_theme_stylebox_override("hover", _box(Color("4b3e8a"), EDGE, 2, 8))
	button.add_theme_stylebox_override("pressed", _box(Color("5b4f96"), EDGE, 3, 8))
	button.add_theme_stylebox_override("disabled", _box(Color("231c3c"), Color("3a2f6e"), 2, 8))
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color("ffffff"), 3, 8))
	button.add_theme_color_override("font_color", PEARL)
	button.add_theme_color_override("font_disabled_color", Color(PEARL, 0.4))
	button.pressed.connect(func(): want.do.call())
	return button


func _box(fill: Color, edge: Color, thick: int, pad: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(int(thick * maxf(1.0, ui * 0.7)))
	box.set_corner_radius_all(int(10 * ui))
	box.set_content_margin_all(pad * ui)
	return box


## A key you were already holding when a panel opened doesn't move its pick.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.echo:
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and _closes.is_valid():
		get_viewport().set_input_as_handled()
		_closes.call()
