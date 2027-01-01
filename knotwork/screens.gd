extends Control
## Everything around the cloth: the panel with its words and buttons, and the
## pages of pictures. The panel is under the cloth when the screen is upright
## and beside it when it is wide, and every page is made again when the screen
## changes shape.

## Taps this soon after a page appears were meant for the one before it.
const FENCE := 0.35

var tint := {}
var point := 1.0
var main := Rect2()
var panel := Rect2()
var upright := false
var focusable := true

var _page := Callable()
var _box: VBoxContainer
var _tiles: Control
var _quiet := 0.0
var _keys := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(measure)
	measure()


func measure() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	point = minf(size.x, size.y) / 400.0
	upright = size.y > size.x
	_split(0.0)
	refresh()


## Shares the screen between the panel and the cloth. `tall` is the room the
## panel's words need, when that is more than usual.
func _split(tall: float) -> void:
	var edge := 14.0 * point
	if upright:
		tall = maxf(232.0 * point, tall + edge)
		panel = Rect2(edge, size.y - tall, size.x - 2 * edge, tall - edge)
		main = Rect2(edge, edge * 2.2, size.x - 2 * edge, size.y - tall - edge * 3.2)
	else:
		var wide := clampf(size.x * 0.3, 210 * point, 270 * point)
		panel = Rect2(edge * 1.6, edge, wide, size.y - 2 * edge)
		main = Rect2(panel.end.x + edge, edge, size.x - panel.end.x - edge * 2.4, size.y - 2 * edge)
		# A very wide cloth would squash its pictures.
		var most := main.size.y * 1.9
		if main.size.x > most:
			main = Rect2(main.position.x + (main.size.x - most) / 2, main.position.y, most, main.size.y)


## Shows a page: `build` adds to the panel and the tiles, now and whenever the
## screen changes shape.
func show_page(build: Callable) -> void:
	_quiet = FENCE
	_page = build
	refresh()


## The same page again, with what has changed. Upright, a panel with more to
## say than usual takes room from the cloth, so its buttons stay on the screen.
func refresh() -> void:
	if not _page.is_valid():
		return
	_split(0.0)
	clear()
	_page.call()
	var need := _box.get_combined_minimum_size().y
	if upright and need > panel.size.y:
		_split(need)
		clear()
		_page.call()
	if _keys:
		first_focus()


func clear() -> void:
	for old in [_box, _tiles]:
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", int(7 * point))
	_box.alignment = BoxContainer.ALIGNMENT_CENTER if not upright else BoxContainer.ALIGNMENT_BEGIN
	_box.position = panel.position
	_box.size = panel.size
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_tiles = Control.new()
	_tiles.position = main.position
	_tiles.size = main.size
	_tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tiles)


func _process(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_keys = false
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		_keys = true
		if focusable and get_viewport().gui_get_focus_owner() == null:
			for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_focus_next"]:
				if event.is_action_pressed(action):
					first_focus()
					get_viewport().set_input_as_handled()
					return


func first_focus() -> void:
	if not focusable:
		return
	for button in find_children("*", "BaseButton", true, false):
		if button.focus_mode != FOCUS_NONE and not button.disabled:
			button.grab_focus.call_deferred()
			return


# --- What goes on a page ----------------------------------------------------

func say(words: String, tall := 15.0, colour: Variant = null) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = panel.size.x
	label.add_theme_font_size_override("font_size", int(tall * point))
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_color_override("font_color", colour if colour is Color else tint.knot)
	_box.add_child(label)
	# So it knows at once how many lines it takes.
	label.size.x = panel.size.x
	return label


## Words a player can select and copy, or show in a picture of the screen.
func copyable(words: String) -> void:
	var text := RichTextLabel.new()
	text.text = words
	text.fit_content = true
	text.scroll_active = false
	text.selection_enabled = true
	text.context_menu_enabled = true
	text.custom_minimum_size.x = panel.size.x
	text.add_theme_font_size_override("normal_font_size", int(14 * point))
	text.add_theme_color_override("default_color", tint.knot)
	var look := StyleBoxFlat.new()
	look.bg_color = tint.cloth
	look.set_corner_radius_all(int(8 * point))
	look.set_content_margin_all(7 * point)
	text.add_theme_stylebox_override("normal", look)
	_box.add_child(text)
	text.size.x = panel.size.x


func faint() -> Color:
	return Color(tint.knot).lerp(tint.back, 0.22)


## A row of buttons, each [words, what it does, is it the main one, can it be
## pressed].
func row(buttons: Array, across := 0) -> void:
	var grid := GridContainer.new()
	grid.columns = across if across > 0 else buttons.size()
	grid.add_theme_constant_override("h_separation", int(8 * point))
	grid.add_theme_constant_override("v_separation", int(8 * point))
	_box.add_child(grid)
	var wide := (panel.size.x - 8 * point * (grid.columns - 1)) / grid.columns
	for about in buttons:
		var button := Button.new()
		button.text = about[0]
		button.custom_minimum_size = Vector2(floorf(wide), 46 * point)
		button.clip_text = true
		button.disabled = about.size() > 3 and not about[3]
		_dress(button, about.size() > 2 and about[2])
		button.add_theme_font_size_override("font_size", int(15 * point))
		_answer(button, about[1])
		grid.add_child(button)


func stars(count: int, tall := 26.0) -> void:
	var line := Control.new()
	line.custom_minimum_size = Vector2(panel.size.x, tall * point)
	line.draw.connect(func() -> void:
		for i in 3:
			draw_star(line, Vector2((tall * 0.55 + i * tall * 1.15) * point, tall * 0.5 * point), tall * 0.48 * point, i < count))
	_box.add_child(line)


func draw_star(on: CanvasItem, at: Vector2, wide: float, full: bool) -> void:
	var ring := PackedVector2Array()
	for i in 10:
		ring.append(at + Vector2.from_angle(TAU * i / 10.0 - PI / 2) * (wide if i % 2 == 0 else wide * 0.45))
	if full:
		on.draw_colored_polygon(ring, tint.held)
	ring.append(ring[0])
	on.draw_polyline(ring, tint.held if full else faint(), 1.6 * point, true)


## A page of tiles in `main`. Each is {name, about, more, draw, press, off,
## stars}: `more` is a second line under `about`, and `draw` is handed the tile
## and the room for its picture.
func tiles(list: Array) -> void:
	var across := 3
	if upright:
		across = 2
	if list.size() > 6:
		across = 2 if upright else 4
	var down := ceili(list.size() / float(across))
	var gap := 10.0 * point
	var room := Vector2((main.size.x - gap * (across - 1)) / across, (main.size.y - gap * (down - 1)) / down)
	for i in list.size():
		var about: Dictionary = list[i]
		var tile := Button.new()
		tile.position = Vector2((i % across) * (room.x + gap), (i / across) * (room.y + gap))
		tile.size = room
		tile.disabled = about.get("off", false)
		tile.tooltip_text = ""
		_dress(tile, false)
		if about.has("press"):
			_answer(tile, about.press)
		tile.draw.connect(func() -> void:
			var font := tile.get_theme_default_font()
			var foot := room.y - 9 * point
			var small := int(12.5 * point)
			var lines := 0.0
			if about.has("more"):
				lines = 15 * point
				tile.draw_string(font, Vector2(6 * point, foot), about.more, HORIZONTAL_ALIGNMENT_CENTER, room.x - 12 * point, small, faint())
				foot -= lines
			tile.draw_string(font, Vector2(6 * point, foot), about.get("about", ""), HORIZONTAL_ALIGNMENT_CENTER, room.x - 12 * point, small, faint())
			tile.draw_string(font, Vector2(6 * point, foot - 17 * point), about.name, HORIZONTAL_ALIGNMENT_CENTER, room.x - 12 * point, int(15 * point), tint.knot if not tile.disabled else faint())
			if about.has("stars"):
				for star in 3:
					draw_star(tile, Vector2(room.x / 2 + (star - 1) * 15 * point, foot - 4 * point), 6.0 * point, star < about.stars)
			if about.has("draw"):
				about.draw.call(tile, Rect2(12 * point, 9 * point, room.x - 24 * point, room.y - 52 * point - lines)))
		_tiles.add_child(tile)


func _answer(button: Button, action: Callable) -> void:
	button.focus_mode = FOCUS_ALL if focusable else FOCUS_NONE
	button.pressed.connect(func() -> void:
		if _quiet <= 0.0:
			# Later, because the page this button is on may go away.
			action.call_deferred())


func _dress(button: Button, strong: bool) -> void:
	var base: Color = tint.held if strong else Color(tint.cloth).lightened(0.1)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var look := StyleBoxFlat.new()
		look.set_corner_radius_all(int(11 * point))
		look.bg_color = base
		if state == "hover":
			look.bg_color = base.lightened(0.06)
		elif state == "pressed":
			look.bg_color = base.darkened(0.15)
		elif state == "disabled":
			look.bg_color = Color(base, 0.4)
		elif state == "focus":
			look.draw_center = false
			look.border_color = Color.WHITE
			look.set_border_width_all(int(3 * point))
		button.add_theme_stylebox_override(state, look)
	var ink: Color = tint.back if strong else tint.knot
	for part in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(part, ink)
	button.add_theme_color_override("font_disabled_color", Color(tint.knot, 0.45))
