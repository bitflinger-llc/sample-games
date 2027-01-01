extends CanvasLayer
## The cards over the board and the pause button. A card is a title, some
## words and buttons; the list of windows is a card with pictures in it.

signal chosen(id: String)

const Glass := preload("glass.gd")
## A card's buttons wake after this long, so a finger or key still busy with
## the game can't press one by accident.
const WAKE := 0.6

var _frame := Control.new()
var _pause := Button.new()
var _card: Control
var _show := Callable()
var _u := 1.0
var _wake := 0.0
var _focus: Button
var _buttons: Array[Button] = []
var _tint := {}


func _ready() -> void:
	layer = 2
	_tint = Variations.rule("colours", {})
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.text = "II"
	_pause.pressed.connect(func() -> void: chosen.emit("pause"))
	_frame.add_child(_pause)


## Fits everything to the screen, and lays the open card out again.
func fit(screen: Vector2, pause_at: Rect2) -> void:
	_u = minf(screen.x, screen.y) / 720.0
	_dress(_pause, 26)
	_pause.position = pause_at.position
	_pause.size = pause_at.size
	if open():
		_show.call()


func open() -> bool:
	return _card != null


func close() -> void:
	if _card != null:
		_card.queue_free()
		_card = null
	_buttons.clear()
	_pause.visible = true


## `low` keeps the card at the bottom, so the finished window shows above it.
## `buttons` are [words, id] or [words, id, false] for one that can't be used.
func card(title: String, words: String, buttons: Array, low := false) -> void:
	_show = card.bind(title, words, buttons, low)
	var box := _new_card(low)
	box.add_child(_label(title, 42))
	if words != "":
		box.add_child(_label(words, 26))
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", int(14 * _u))
	flow.add_theme_constant_override("v_separation", int(14 * _u))
	box.add_child(flow)
	for entry in buttons:
		var button := _button(str(entry[0]), str(entry[1]), entry.size() < 3 or entry[2])
		button.custom_minimum_size = Vector2(250, 66) * _u
		flow.add_child(button)


## One room of windows: `list` holds {id, name, stars, open, window}.
func room(title: String, words: String, list: Array, buttons: Array) -> void:
	_show = room.bind(title, words, list, buttons)
	var box := _new_card(false)
	box.add_child(_label(title, 38))
	if words != "":
		box.add_child(_label(words, 24))
	var tall := _frame.size.y > _frame.size.x
	var grid := GridContainer.new()
	grid.columns = 2 if tall else 4
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", int(14 * _u))
	grid.add_theme_constant_override("v_separation", int(14 * _u))
	box.add_child(grid)
	for entry in list:
		var button := _button("", str(entry.id), entry.open)
		button.custom_minimum_size = Vector2(270, 236) * _u
		grid.add_child(button)
		var small := Small.new()
		small.window = entry.window
		small.tint = _tint
		small.dim = not entry.open
		small.mouse_filter = Control.MOUSE_FILTER_IGNORE
		small.position = Vector2(20, 18) * _u
		small.size = Vector2(230, 124) * _u
		button.add_child(small)
		var under := _label("%s\n%s" % [entry.name, entry.stars], 23)
		under.custom_minimum_size = Vector2.ZERO
		under.position = Vector2(4, 152) * _u
		under.size = Vector2(262, 76) * _u
		under.modulate.a = 1.0 if entry.open else 0.5
		button.add_child(under)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", int(14 * _u))
	row.add_theme_constant_override("v_separation", int(14 * _u))
	box.add_child(row)
	for entry in buttons:
		var button := _button(str(entry[0]), str(entry[1]), entry.size() < 3 or entry[2])
		button.custom_minimum_size = Vector2(190, 60) * _u
		row.add_child(button)


func _process(delta: float) -> void:
	if _wake <= 0.0:
		return
	_wake -= delta
	if _wake <= 0.0:
		for button in _buttons:
			button.disabled = not button.get_meta("usable")
		if is_instance_valid(_focus):
			_focus.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not open() or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_ESCAPE and _wake <= 0.0:
		chosen.emit("escape")
	get_viewport().set_input_as_handled()


func _new_card(low: bool) -> VBoxContainer:
	if _card != null:
		_card.queue_free()
	_buttons.clear()
	_focus = null
	_wake = WAKE
	_pause.visible = false
	_card = Control.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.add_child(_card)
	if not low:
		var veil := ColorRect.new()
		veil.color = Color(0.04, 0.03, 0.08, 0.72)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_card.add_child(veil)
	var holder := MarginContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, int(20 * _u))
	_card.add_child(holder)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_END if low else Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.08, 0.16, 0.96), Color(Jewel.AMETHYST, 0.8), 24))
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(16 * _u))
	panel.add_child(box)
	return box


func _label(words: String, letters: int) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(_frame.size.x - 110 * _u, 860 * _u)
	label.add_theme_font_size_override("font_size", int(letters * _u))
	label.add_theme_color_override("font_color", Jewel.PEARL)
	return label


func _button(words: String, id: String, usable: bool) -> Button:
	var button := Button.new()
	button.text = words
	button.disabled = true
	button.set_meta("usable", usable)
	_dress(button, 26)
	button.pressed.connect(func() -> void: chosen.emit(id))
	_buttons.append(button)
	if _focus == null and usable:
		_focus = button
	return button


func _dress(button: Button, letters: int) -> void:
	button.add_theme_font_size_override("font_size", int(letters * _u))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Jewel.PEARL)
	button.add_theme_color_override("font_disabled_color", Color(Jewel.PEARL, 0.5))
	button.add_theme_stylebox_override("normal", _box(Color(Jewel.AMETHYST, 0.45), Color(Jewel.AMETHYST, 0.9), 10))
	button.add_theme_stylebox_override("hover", _box(Color(Jewel.AMETHYST, 0.7), Jewel.PEARL, 10))
	button.add_theme_stylebox_override("pressed", _box(Color(Jewel.AMETHYST, 0.9), Jewel.PEARL, 10))
	button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Jewel.CITRINE, 10))
	button.add_theme_stylebox_override("disabled", _box(Color(Jewel.AMETHYST, 0.15), Color(Jewel.AMETHYST, 0.35), 10))


func _box(fill: Color, edge: Color, pad: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, int(2.5 * _u)))
	box.set_corner_radius_all(int(12 * _u))
	box.set_content_margin_all(pad * _u)
	return box


## A window's picture, small.
class Small extends Control:
	var window := {}
	var tint := {}
	var dim := false

	func _draw() -> void:
		var shown := Glass.new()
		shown.tint = tint
		var rows: Array = window.get("grid", [])
		var across := 1
		for row in rows:
			across = maxi(across, row.size())
		var cell := Vector2(size.x / across, minf(size.y / maxi(1, rows.size()), size.x / across * 0.62))
		var top := (size.y - cell.y * rows.size()) / 2.0
		for y in rows.size():
			for x in rows[y].size():
				var mark := str(rows[y][x])
				if mark[0] == ".":
					continue
				var colour := Color("4a465c") if mark[0] == "#" else (Color("b0643c") if mark[0] == "I" else shown.shade(mark[1], 1))
				draw_rect(Rect2(x * cell.x, top + y * cell.y, cell.x, cell.y).grow(-0.8), Color(colour, 0.3 if dim else 1.0))
		shown.free()
