extends RefCounted
## Sizes and plain controls that fit the screen they are on. One unit is about
## a point on a phone, so a button of 44 units is a fingertip wide.

var unit := 1.0
var ink := Color.WHITE
var button := Color("4a3c96")
var back := Color("17141f")
var card := Color("211b33")
var theme := Theme.new()


func fit(room: Vector2, window: Vector2) -> void:
	# A phone's short side is about 390 points. A tablet or a desk has more
	# room, so there everything can be smaller against the window.
	var short := minf(window.x, window.y)
	var points := 390.0
	match DisplayServer.get_name():
		"Android", "iOS":
			points = short * 160.0 / maxf(100.0, DisplayServer.screen_get_dpi())
		"macOS", "Windows", "X11", "Wayland":
			points = short / maxf(1.0, DisplayServer.screen_get_scale())
	points = clampf(points, 390.0, 620.0)
	unit = minf(room.x, room.y) / points
	_dress()


func _dress() -> void:
	theme = Theme.new()
	theme.default_font_size = roundi(14 * unit)
	for kind in ["Button", "Label"]:
		theme.set_color("font_color", kind, ink)
	for state in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", ink)
	theme.set_color("font_disabled_color", "Button", Color(ink, 0.4))
	theme.set_stylebox("normal", "Button", plate(button))
	theme.set_stylebox("hover", "Button", plate(button.lightened(0.1)))
	theme.set_stylebox("pressed", "Button", plate(button.lightened(0.25)))
	theme.set_stylebox("disabled", "Button", plate(Color(button, 0.35)))
	var ring := plate(Color.TRANSPARENT)
	ring.border_color = ink
	ring.set_border_width_all(maxi(1, roundi(2 * unit)))
	theme.set_stylebox("focus", "Button", ring)
	theme.set_constant("separation", "VBoxContainer", roundi(8 * unit))
	theme.set_constant("separation", "HBoxContainer", roundi(6 * unit))
	theme.set_constant("h_separation", "HFlowContainer", roundi(6 * unit))
	theme.set_constant("v_separation", "HFlowContainer", roundi(6 * unit))


func plate(colour: Color, corner := 7.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(corner * unit))
	box.content_margin_left = 3 * unit
	box.content_margin_right = 3 * unit
	return box


func press(text: String, act: Callable, wide := 44.0) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(wide, 44) * unit
	made.mouse_filter = Control.MOUSE_FILTER_PASS   # so a list can be dragged by its buttons
	made.pressed.connect(act)
	return made


func words(text: String, size := 14.0, faint := false) -> Label:
	var made := Label.new()
	made.text = text
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.add_theme_font_size_override("font_size", roundi(size * unit))
	if faint:
		made.add_theme_color_override("font_color", Color(ink, 0.75))
	return made


## Buttons side by side, onto the next line when they don't fit.
func line(buttons: Array) -> HFlowContainer:
	var made := HFlowContainer.new()
	for one: Control in buttons:
		made.add_child(one)
	return made


## A page over the game: a title, a Close button and a list that scrolls.
## Fill in what it hands back, a VBoxContainer.
func page(over: Control, title: String, close: Callable) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = back
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.theme = theme
	over.add_child(shade)
	var room := over.size
	var wide := minf(room.x - 20 * unit, 620 * unit)
	var whole := VBoxContainer.new()
	whole.position = Vector2((room.x - wide) / 2, 8 * unit)
	whole.size = Vector2(wide, room.y - 16 * unit)
	shade.add_child(whole)
	var top := HBoxContainer.new()
	var name_of := words(title, 20)
	name_of.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(name_of)
	var shut := press("Close", close, 72)
	top.add_child(shut)
	whole.add_child(top)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	whole.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	shut.grab_focus.call_deferred()
	return list
