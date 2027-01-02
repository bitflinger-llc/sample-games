extends CanvasLayer
## Everything beside the rack: whose go it is, the score, what was just said,
## the buttons, and the cards. It asks for things with `chosen` and never
## changes the game itself.

signal chosen(what: String)

const Rack := preload("rack.gd")

var u := 1.0                         # how much larger than a desk's screen
var keyed := false                   # the player is using keys, so show focus
var tints := {}                      # side -> colour
var _panel: PanelContainer
var _stack: VBoxContainer
var _room := Vector2.ZERO            # how large the panel is
var _shade: ColorRect
var _card: PanelContainer
var _now: Array = []                 # what the panel shows, to lay out again
var _card_now: Array = []


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_stack = VBoxContainer.new()
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_stack)
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.03, 0.08, 0.72)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	add_child(_shade)
	_card = PanelContainer.new()
	_card.visible = false
	add_child(_card)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		if not keyed:
			keyed = true
			if _card.visible:
				_focus(_card)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		keyed = false


func _words(text: String, size: float, colour := Jewel.PEARL, wide := 0.0) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = wide
	label.add_theme_font_size_override("font_size", roundi(size * u))
	label.add_theme_color_override("font_color", colour)
	return label


func _box(colour: Color, edge := Color.TRANSPARENT, pad := 10.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(10 * u))
	box.set_content_margin_all(pad * u)
	if edge.a > 0.0:
		box.border_color = edge
		box.set_border_width_all(maxi(2, roundi(2 * u)))
	return box


## A button. `spec` has `text` and `what`, and may have `main` (it stands
## out), `off` (it can't be pressed) and `edge` (a colour round it).
func _button(spec: Dictionary, size := 17.0) -> Button:
	var button := Button.new()
	button.text = spec.text
	button.disabled = spec.get("off", false)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(0, 48 * u)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.set_meta("what", spec.what)
	button.pressed.connect(func() -> void: chosen.emit.call_deferred(spec.what))
	var edge: Color = spec.get("edge", Color.TRANSPARENT)
	var plain := Color("5a3fb0") if spec.get("main", false) else Color("2f274d")
	button.add_theme_font_size_override("font_size", roundi(size * u))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Jewel.PEARL)
	button.add_theme_color_override("font_disabled_color", Color("8d84ab"))
	button.add_theme_stylebox_override("normal", _box(plain, edge, 6))
	button.add_theme_stylebox_override("hover", _box(plain.lightened(0.1), edge, 6))
	button.add_theme_stylebox_override("pressed", _box(plain.lightened(0.2), Jewel.AQUA, 6))
	button.add_theme_stylebox_override("disabled", _box(Color("221c38"), Color.TRANSPARENT, 6))
	var ring := _box(Color.TRANSPARENT, Jewel.AQUA, 6)
	ring.draw_center = false
	button.add_theme_stylebox_override("focus", ring)
	return button


## Lays out for a screen and answers with the space left for the rack.
func fit(screen: Vector2) -> Rect2:
	var tall := screen.y / screen.x
	# The screen is measured against a desk's, so a phone's comes out small.
	# These make a button about as large as a finger on either.
	u = clampf(1.7 + (tall - 1.33) * 1.57, 1.2, 3.2) if tall > 0.9 else (1.7 if tall < 0.53 else 1.35)
	var pad := 12.0 * u
	var space: Rect2
	if tall > 0.9:
		var top := pad * (2.4 if tall > 1.9 else 1.0)
		var most := screen.y - top - pad - 300.0 * u
		var high := minf(screen.x * 1.08, most)
		space = Rect2(pad, top, screen.x - pad * 2.0, high)
		_panel.position = Vector2(pad, top + high + pad * 0.5)
		_room = Vector2(screen.x - pad * 2.0, minf(screen.y - _panel.position.y - pad, 380.0 * u))
	else:
		var wide := maxf(250.0 * u, screen.x * 0.3)
		space = Rect2(pad, pad * 0.5, screen.x - wide - pad * 3.0, screen.y - pad)
		_panel.position = Vector2(screen.x - wide - pad, pad)
		_room = Vector2(wide, screen.y - pad * 2.0)
	# Not read back from the panel: after a turn of the phone it still holds
	# the old buttons, and won't go narrower than they are.
	_panel.size = _room
	_panel.add_theme_stylebox_override("panel", _box(Color("1b1545d9"), Color.TRANSPARENT, 12))
	_stack.add_theme_constant_override("separation", roundi(6 * u))
	if not _now.is_empty():
		show_panel(_now[0], _now[1])
	if _card.visible:
		show_card(_card_now[0], _card_now[1], _card_now[2])
	return space


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


## `facts` has `title`, `side` and `turn` (whose go, in words), `score`,
## `say`, `loud` (say it in amber). `buttons` are specs, two to a row.
func show_panel(facts: Dictionary, buttons: Array) -> void:
	_now = [facts, buttons]
	_clear(_stack)
	# Words that wrap have to be told how wide they are to know how tall.
	var wide := _room.x - 24.0 * u
	_stack.add_child(_words(facts.get("title", ""), 15, Color("c9bfff"), wide))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", roundi(10 * u))
	if int(facts.get("side", 0)) > 0:
		var token := Control.new()
		token.mouse_filter = Control.MOUSE_FILTER_IGNORE
		token.custom_minimum_size = Vector2(30, 30) * u
		token.draw.connect(func() -> void: Rack.counter(token, Vector2(15, 17) * u, 14 * u, facts.side, tints.get(facts.side, Jewel.CITRINE)))
		row.add_child(token)
	row.add_child(_words(facts.get("turn", ""), 23, Jewel.PEARL, wide - 40.0 * u))
	_stack.add_child(row)
	if facts.get("score", "") != "":
		_stack.add_child(_words(facts.score, 16, Jewel.AQUA, wide))
	var said := _words(facts.get("say", ""), 17, Jewel.CITRINE if facts.get("loud", false) else Jewel.PEARL, wide)
	said.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stack.add_child(said)
	var grid := GridContainer.new()
	grid.columns = clampi(buttons.size(), 1, 3 if _room.x > 330.0 * u else 2)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", roundi(8 * u))
	grid.add_theme_constant_override("v_separation", roundi(8 * u))
	for spec in buttons:
		var button := _button(spec)
		# In play the keys belong to the rack, so nothing here takes them.
		button.focus_mode = Control.FOCUS_ALL if facts.get("done", false) else Control.FOCUS_NONE
		grid.add_child(button)
	_stack.add_child(grid)
	_panel.size = _room
	_settle.call_deferred()
	if facts.get("done", false) and keyed and not _card.visible:
		_focus(grid)


## The panel only ever grows by itself, so it is put back once laid out.
func _settle() -> void:
	_panel.size = _room


func _focus(under: Node) -> void:
	for button in under.find_children("*", "Button", true, false):
		if not button.disabled:
			button.grab_focus()
			return


func card_open() -> bool:
	return _card.visible


## A card over everything. `lines` are [text, size, colour]. `rows` are
## {columns, buttons}, or {words} for a heading between them.
func show_card(title: String, lines: Array, rows: Array) -> void:
	_card_now = [title, lines, rows]
	_clear(_card)
	var screen := get_viewport().get_visible_rect().size
	var wide := minf(screen.x - 24 * u, 560 * u)
	_card.add_theme_stylebox_override("panel", _box(Color("1b1545fa"), Jewel.AMETHYST, 14))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_card.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", roundi(8 * u))
	scroll.add_child(stack)
	for line in [[title, 25, Jewel.PEARL]] + lines:
		var label := _words(line[0], line[1], line[2])
		label.custom_minimum_size.x = wide - 40 * u
		stack.add_child(label)
	for row in rows:
		if row.has("words"):
			var label := _words(row.words, 15, Jewel.AQUA)
			label.custom_minimum_size.x = wide - 40 * u
			stack.add_child(label)
			continue
		var grid := GridContainer.new()
		grid.columns = row.get("columns", 1)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", roundi(8 * u))
		grid.add_theme_constant_override("v_separation", roundi(8 * u))
		for spec in row.buttons:
			grid.add_child(_button(spec, row.get("size", 17)))
		stack.add_child(grid)
	_card.visible = true
	_shade.visible = true
	if keyed:
		_focus(_card)
	_card.size = Vector2(wide, 0)
	_card.position = Vector2((screen.x - wide) / 2.0, 12 * u)
	# Wrapped words know their height only once laid out.
	for i in 2:
		await get_tree().process_frame
		if not is_instance_valid(stack):
			return
		var high := minf(stack.get_combined_minimum_size().y + 30 * u, screen.y - 24 * u)
		_card.size = Vector2(wide, high)
		_card.position = (screen - _card.size) / 2.0


func hide_card() -> void:
	_card.visible = false
	_shade.visible = false
	_clear(_card)
