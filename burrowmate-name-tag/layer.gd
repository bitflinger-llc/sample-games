extends Node
## Burrowmate Name Tag: give your burrowmate a name. The child lays its own
## Godot controls over the game: a button in the corner, and a window with a
## text box that opens when you press it. Burrowmate doesn't know they are
## there. The name shows above the den once it's chosen.

var _window: PanelContainer
var _box: LineEdit
var _tag: Label


func _ready() -> void:
	# What the tag says before you name your pet.
	Variations.set_rule("name.unnamed", "Your burrowmate")
	# The question in the window, and the name shown greyed in the box.
	Variations.set_rule("name.ask", "What's your burrowmate called?")
	Variations.set_rule("name.example", "Pip")
	# The most letters a name can have.
	Variations.set_rule("name.longest", 16)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "world.ready":
			_build())


func _build() -> void:
	# A canvas layer above the game's own, so the controls draw on top.
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	_tag = Label.new()
	_tag.text = str(Variations.rule("name.unnamed"))
	_tag.add_theme_font_size_override("font_size", 34)
	_tag.add_theme_color_override("font_color", Jewel.PEARL)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tag.position.y = 150
	layer.add_child(_tag)

	var open := _button("Name it")
	open.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	open.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	open.grow_vertical = Control.GROW_DIRECTION_BEGIN
	open.position -= Vector2(24, 150)
	open.pressed.connect(func() -> void:
		_window.visible = true
		_box.grab_focus())
	layer.add_child(open)

	# The window: a panel holding a question, a text box and a button.
	_window = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color("2c2447")
	back.set_corner_radius_all(18)
	back.set_content_margin_all(28)
	_window.add_theme_stylebox_override("panel", back)
	_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_window.grow_vertical = Control.GROW_DIRECTION_BOTH
	_window.visible = false
	layer.add_child(_window)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_window.add_child(column)
	var ask := Label.new()
	ask.text = str(Variations.rule("name.ask"))
	ask.add_theme_font_size_override("font_size", 28)
	column.add_child(ask)
	_box = LineEdit.new()
	_box.max_length = int(Variations.rule("name.longest"))
	_box.placeholder_text = str(Variations.rule("name.example"))
	_box.custom_minimum_size = Vector2(420, 56)
	_box.add_theme_font_size_override("font_size", 28)
	_box.text_submitted.connect(func(_text: String) -> void: _choose())
	column.add_child(_box)
	var done := _button("That's it")
	done.pressed.connect(_choose)
	column.add_child(done)


func _choose() -> void:
	var chosen := _box.text.strip_edges()
	if chosen != "":
		_tag.text = chosen
		# Tell any game built on this one, so it can use the name too.
		Variations.emit_event("pet.named", {"name": chosen})
	_window.visible = false
	# Hand the screen back to the game.
	_box.release_focus()


func _button(words: String) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(180, 56)
	button.add_theme_font_size_override("font_size", 24)
	for state in ["normal", "hover", "pressed", "focus"]:
		var look := StyleBoxFlat.new()
		look.bg_color = Jewel.AMETHYST if state != "pressed" else Jewel.AMETHYST.darkened(0.3)
		look.set_corner_radius_all(12)
		button.add_theme_stylebox_override(state, look)
	return button
