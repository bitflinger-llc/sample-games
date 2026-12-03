extends CanvasLayer
## Counter, messages and touch controls: a stick on the left half, the camera
## on the right half, and a jump button.

var player: CharacterBody3D
var _counter: Label
var _message: Label
var _pad: Control
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _stick_now := Vector2.ZERO
var _look_touch := -1
var _jump_touch := -1

const STICK_RADIUS := 90.0
const JUMP_RADIUS := 64.0


func _ready() -> void:
	_pad = Control.new()
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	_counter = _label(22)
	# Offsets, not position: position is measured from the screen's corner
	# and would put a right-anchored label off the left edge.
	_counter.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_counter.offset_left = -220
	_counter.offset_right = -24
	_counter.offset_top = 24
	_counter.offset_bottom = 56
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_message = _label(26)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.offset_left = -300
	_message.offset_right = 300
	_message.offset_top = 90
	_message.offset_bottom = 130
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func set_count(have: int, goal: int) -> void:
	_counter.text = "%d of %d" % [have, goal]


func say(text: String, seconds := 4.0) -> void:
	_message.text = text
	await get_tree().create_timer(seconds).timeout
	if _message.text == text:
		_message.text = ""


func _label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("e6e1e5"))
	label.add_theme_color_override("font_outline_color", Color("141218"))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label


func _jump_centre() -> Vector2:
	return _pad.size - Vector2(120, 120)


func _input(event: InputEvent) -> void:
	if player == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(_jump_centre()) < JUMP_RADIUS * 1.3:
				_jump_touch = event.index
				player.jump_queued = true
				player.jump_held = true
			elif event.position.x < _pad.size.x / 2.0 and _stick_touch < 0:
				_stick_touch = event.index
				_stick_origin = event.position
				_stick_now = event.position
			elif _look_touch < 0:
				_look_touch = event.index
		else:
			if event.index == _stick_touch:
				_stick_touch = -1
				player.stick = Vector2.ZERO
			if event.index == _look_touch:
				_look_touch = -1
			if event.index == _jump_touch:
				_jump_touch = -1
				player.jump_held = false
		_pad.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _stick_touch:
			_stick_now = event.position
			player.stick = ((_stick_now - _stick_origin) / STICK_RADIUS).limit_length(1.0)
			_pad.queue_redraw()
		elif event.index == _look_touch:
			player.look += event.relative


func _draw_pad() -> void:
	var ink := Color("e6e1e5")
	if _stick_touch >= 0:
		_pad.draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, Color(ink, 0.55), 3.0, true)
		var knob := _stick_origin + (_stick_now - _stick_origin).limit_length(STICK_RADIUS)
		_pad.draw_circle(knob, 36, Color(ink, 0.8))
	if DisplayServer.is_touchscreen_available() or _jump_touch >= 0:
		_pad.draw_circle(_jump_centre(), JUMP_RADIUS, Color("2a2540", 0.85))
		_pad.draw_arc(_jump_centre(), JUMP_RADIUS, 0, TAU, 48, Color("c9bfff"), 3.0, true)
