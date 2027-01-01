extends Control
## One screen. Everything is placed in "points": on an upright phone the screen
## is 360 points wide, on its side at least 390 high, so a point is about one
## real pixel on the smallest phone and text of 15 points can be read.

const LEAST := 15.0               # no text is smaller than this
const Marks := preload("res://layers/letter-loom/marks.gd")

var unit := 1.0                   # canvas units in a point
var wide := 360.0                 # the screen in points
var tall := 640.0
var upright := true
var tint := {}
var first: Button                 # what Enter presses when the screen opens
var tight: Array[String] = []     # texts that didn't fit, for the tests


func measure(area: Vector2) -> void:
	upright = area.y > area.x
	unit = maxf(0.01, area.x / 360.0 if upright else minf(area.x / 640.0, area.y / 390.0))
	if upright and area.y / unit < 560.0:
		unit = area.y / 560.0
	wide = area.x / unit
	tall = area.y / unit
	size = area
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func place(node: Control, x: float, y: float, w: float, h: float) -> void:
	node.position = Vector2(x, y) * unit
	node.size = Vector2(w, h) * unit
	add_child(node)


## The biggest size up to `want` points at which `text` fits, 15 at least.
func fitting(text: String, w: float, h: float, want: float, wrap: bool) -> int:
	var font := get_theme_default_font()
	var points := want
	if text == "":
		text = "A"
	while true:
		var pixels := int(points * unit)
		var room := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w * unit if wrap else -1.0, pixels)
		if room.x <= w * unit + 1.0 and room.y <= h * unit + 1.0:
			return pixels
		if points <= LEAST:
			tight.append(text)
			return pixels
		points = maxf(LEAST, points - 1.0)
	return 0


func text(words: String, x: float, y: float, w: float, h: float, want: float, colour: Color, align := HORIZONTAL_ALIGNMENT_CENTER, wrap := false) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_font_size_override("font_size", fitting(words, w, h, want, wrap))
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(label, x, y, w, h)
	return label


## Changes a label's words and fits them again.
func say(label: Label, words: String, want: float, colour: Color) -> void:
	label.text = words
	label.add_theme_font_size_override("font_size", fitting(words, label.size.x / unit, label.size.y / unit, want, label.autowrap_mode != TextServer.AUTOWRAP_OFF))
	label.add_theme_color_override("font_color", colour)


func button(caption: String, x: float, y: float, w: float, h: float, run: Callable, main := false, want := 19.0) -> Button:
	var it := Button.new()
	it.text = caption
	dress(it, main)
	it.add_theme_font_size_override("font_size", fitting(caption, w - 12.0, h - 6.0, want, false))
	it.pressed.connect(run)
	place(it, x, y, w, h)
	if first == null or main:
		first = it
	return it


## The jewel look: amethyst, with a bright edge on the one the keys are on.
func dress(it: Button, main := false) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(12 * unit))
		box.bg_color = Color("6a3fd0") if main else Color("3d3180")
		match state:
			"hover": box.bg_color = box.bg_color.lightened(0.08)
			"pressed": box.bg_color = Color("2a2160")
			"disabled": box.bg_color = Color("241d3d")
			"focus":
				box.draw_center = false
				box.border_color = tint.get("accent", Jewel.CITRINE)
				box.set_border_width_all(int(maxf(2.0, 3.0 * unit)))
			_:
				box.border_color = box.bg_color.lightened(0.25)
				box.border_width_top = int(maxf(1.0, 1.5 * unit))
		it.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		it.add_theme_color_override(state, Jewel.PEARL)
	it.add_theme_color_override("font_disabled_color", Color("a79fc4"))


func panel(x: float, y: float, w: float, h: float, colour := Color(0.12, 0.10, 0.2, 0.75)) -> Panel:
	var it := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(int(12 * unit))
	it.add_theme_stylebox_override("panel", box)
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(it, x, y, w, h)
	return it


func mark(kind: String, x: float, y: float, w: float, colour: Color) -> Control:
	var it := Marks.new()
	it.kind = kind
	it.colour = colour
	it.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(it, x, y, w, w)
	return it
