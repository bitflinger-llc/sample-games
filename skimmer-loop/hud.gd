extends CanvasLayer
## What's on the screen over the loop: the lap board, the countdown, notes,
## the two steering halves for thumbs, and the players menu with emotes and
## Report and Block. It only shows things and says what was pressed; the
## layer decides what happens.

signal emote_picked(id: int)
signal report_picked(seat: int, reason: String)
signal block_picked(seat: int)
signal menu_changed(open: bool)

const WORDS := ["Good game!", "Well played!", "Wow!", "Thumbs up!", "Thanks!", "Oops!", "Hello!", "Ha ha!"]
const REASONS := {"unkind": "Unkind", "cheating": "Cheating", "name": "Their name", "other": "Something else"}

var board: Label
var big: Label
var note: Label
var toast: Label
var menu: PanelContainer
var menu_button: Button
var rows: VBoxContainer
var steer_left: ColorRect
var steer_right: ColorRect
var _toast_left := 0.0
var _people: Array = []
var _blocked := {}
var _root: Control


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root
	_fit()
	for side in [0, 1]:
		var half := ColorRect.new()
		half.color = Color(Jewel.PEARL, 0.0)
		half.mouse_filter = Control.MOUSE_FILTER_IGNORE
		half.anchor_left = 0.0 if side == 0 else 0.6
		half.anchor_right = 0.4 if side == 0 else 1.0
		half.anchor_top = 0.0
		half.anchor_bottom = 1.0
		root.add_child(half)
		if side == 0:
			steer_left = half
		else:
			steer_right = half
	board = _label(root, 30, HORIZONTAL_ALIGNMENT_LEFT)
	board.position = Vector2(24, 18)
	toast = _label(root, 24, HORIZONTAL_ALIGNMENT_LEFT)
	toast.position = Vector2(24, 64)
	big = _label(root, 96, HORIZONTAL_ALIGNMENT_CENTER)
	big.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH
	big.grow_vertical = Control.GROW_DIRECTION_BOTH
	note = _label(root, 24, HORIZONTAL_ALIGNMENT_CENTER)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_top = -120
	note.offset_bottom = -60
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_button = Button.new()
	menu_button.text = "Menu"
	menu_button.add_theme_font_size_override("font_size", 28)
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_button.offset_left = -150
	menu_button.offset_right = -20
	menu_button.offset_top = 16
	menu_button.offset_bottom = 80
	menu_button.pressed.connect(func() -> void: show_menu(not menu.visible))
	root.add_child(menu_button)
	_build_menu(root)


func _label(parent: Control, size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Jewel.PEARL)
	label.add_theme_color_override("font_outline_color", Jewel.INK)
	label.add_theme_constant_override("outline_size", 10)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _build_menu(root: Control) -> void:
	menu = PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(Jewel.INK, 0.92)
	look.border_color = Jewel.AMETHYST
	look.set_border_width_all(3)
	look.set_corner_radius_all(18)
	look.set_content_margin_all(22)
	menu.add_theme_stylebox_override("panel", look)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu.custom_minimum_size = Vector2(340, 0)
	menu.visible = false
	root.add_child(menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	menu.add_child(column)
	_label(column, 28, HORIZONTAL_ALIGNMENT_CENTER).text = "Say something"
	var grid := GridContainer.new()
	grid.columns = 2
	column.add_child(grid)
	for id in WORDS.size():
		var button := _button(grid, WORDS[id])
		button.pressed.connect(func() -> void:
			emote_picked.emit(id)
			show_menu(false))
	_label(column, 28, HORIZONTAL_ALIGNMENT_CENTER).text = "Players"
	rows = VBoxContainer.new()
	column.add_child(rows)
	var back := _button(column, "Back to the race")
	back.pressed.connect(func() -> void: show_menu(false))


func _button(parent: Control, words: String) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(150, 56)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 22)
	parent.add_child(button)
	return button


func show_menu(open: bool) -> void:
	menu.visible = open
	if open:
		_fill_rows()
	menu_changed.emit(open)


## Everyone in the race, for the players menu: [{seat, name, me}].
func set_people(people: Array) -> void:
	_people = people
	if menu.visible:
		_fill_rows()


func _fill_rows() -> void:
	for row in rows.get_children():
		row.queue_free()
	var others := 0
	for person: Dictionary in _people:
		if person.me:
			continue
		others += 1
		var row := HBoxContainer.new()
		rows.add_child(row)
		var name_label := _label(row, 22, HORIZONTAL_ALIGNMENT_LEFT)
		name_label.text = person.name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _blocked.has(person.seat):
			_label(row, 20, HORIZONTAL_ALIGNMENT_RIGHT).text = "Blocked"
			continue
		var seat: int = person.seat
		var report := _button(row, "Report")
		report.custom_minimum_size = Vector2(110, 52)
		report.pressed.connect(func() -> void: _reasons(row, seat))
		var block := _button(row, "Block")
		block.custom_minimum_size = Vector2(100, 52)
		block.pressed.connect(func() -> void:
			_blocked[seat] = true
			block_picked.emit(seat)
			_fill_rows())
	if others == 0:
		_label(rows, 20, HORIZONTAL_ALIGNMENT_CENTER).text = "Nobody else is here yet"


func _reasons(row: HBoxContainer, seat: int) -> void:
	var pick := VBoxContainer.new()
	rows.add_child(pick)
	rows.move_child(pick, row.get_index() + 1)
	_label(pick, 20, HORIZONTAL_ALIGNMENT_LEFT).text = "Why are you reporting them?"
	for reason: String in REASONS:
		var button := _button(pick, REASONS[reason])
		button.pressed.connect(func() -> void:
			report_picked.emit(seat, reason)
			pick.queue_free()
			say("Thanks. Someone at Bitflinger will read your report."))


## A short line under the lap board for a few seconds.
func say(words: String) -> void:
	toast.text = words
	_toast_left = 4.0


## Lights up a steering half while a thumb holds it.
func show_steer(left: bool, right: bool) -> void:
	steer_left.color.a = 0.08 if left else 0.0
	steer_right.color.a = 0.08 if right else 0.0


## Keeps words and buttons a thumb's size on any screen: the short side is
## always 720 of the HUD's own units.
func _fit() -> void:
	var screen := get_viewport().get_visible_rect().size
	var scale_by := maxf(1.0, minf(screen.x, screen.y) / 720.0)
	_root.scale = Vector2(scale_by, scale_by)
	_root.size = screen / scale_by


func _process(delta: float) -> void:
	_fit()
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			toast.text = ""
