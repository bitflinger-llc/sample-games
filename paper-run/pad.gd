extends CanvasLayer
## Touch and keyboard controls for a 2D game. Drag on the left half to move;
## touch the right half to jump. A layer can add round buttons of its own.
##
##   pad.x, pad.y         -1..1 from the stick, A/D, the arrow keys
##   pad.take_jump()      true once per press
##   pad.jump_held
##   pad.add_button("punch", "P", KEY_J); pad.take("punch"); pad.held("punch")

const STICK_RADIUS := 80.0
const BUTTON_RADIUS := 58.0

var x := 0.0
var y := 0.0
var jump_held := false
## Set false by a game with no stick, so the whole screen is the jump button.
var use_stick := true

var _jump_queued := false
var _jump_touch := -1
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _buttons: Array[Dictionary] = []
var _face: Control


func _ready() -> void:
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)


func add_button(button: String, label: String, key: Key) -> void:
	_buttons.append({"name": button, "label": label, "key": key, "queued": false, "touch": -1})
	_face.queue_redraw()


func take_jump() -> bool:
	var was := _jump_queued
	_jump_queued = false
	return was


func take(button: String) -> bool:
	for entry in _buttons:
		if entry.name == button and entry.queued:
			entry.queued = false
			return true
	return false


func held(button: String) -> bool:
	for entry in _buttons:
		if entry.name == button:
			return entry.touch >= 0 or Input.is_physical_key_pressed(entry.key)
	return false


func _centre(index: int) -> Vector2:
	return _face.size - Vector2(110 + index * 150, 110 + (index % 2) * 60)


func _process(_delta: float) -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
			- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	x = clampf(_stick.x + keys.x, -1.0, 1.0)
	y = clampf(_stick.y + keys.y, -1.0, 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			_jump_queued = true
			jump_held = true
		for entry in _buttons:
			if event.physical_keycode == entry.key:
				entry.queued = true
	elif event is InputEventKey and not event.pressed:
		if event.physical_keycode in [KEY_SPACE, KEY_W, KEY_UP]:
			jump_held = false
	elif event is InputEventScreenTouch:
		if event.pressed:
			_pressed(event)
		else:
			if event.index == _stick_touch:
				_stick_touch = -1
				_stick = Vector2.ZERO
			if event.index == _jump_touch:
				_jump_touch = -1
				jump_held = false
			for entry in _buttons:
				if entry.touch == event.index:
					entry.touch = -1
		_face.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick = ((event.position - _stick_origin) / STICK_RADIUS).limit_length(1.0)
		_face.queue_redraw()


func _pressed(event: InputEventScreenTouch) -> void:
	for i in _buttons.size():
		if event.position.distance_to(_centre(i)) < BUTTON_RADIUS * 1.25:
			_buttons[i].touch = event.index
			_buttons[i].queued = true
			return
	if use_stick and event.position.x < _face.size.x / 2.0:
		if _stick_touch < 0:
			_stick_touch = event.index
			_stick_origin = event.position
	else:
		_jump_touch = event.index
		_jump_queued = true
		jump_held = true


func _draw_face() -> void:
	var ink := Color("2b2a33")
	if _stick_touch >= 0:
		_face.draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, Color(ink, 0.5), 4.0, true)
		_face.draw_circle(_stick_origin + _stick * STICK_RADIUS, 32, Color(ink, 0.7))
	var font := ThemeDB.fallback_font
	for i in _buttons.size():
		var centre := _centre(i)
		var down: bool = _buttons[i].touch >= 0
		_face.draw_circle(centre, BUTTON_RADIUS, Color(ink, 0.85 if down else 0.55))
		_face.draw_arc(centre, BUTTON_RADIUS, 0, TAU, 48, Color("f3ead7"), 3.0, true)
		_face.draw_string(font, centre + Vector2(-BUTTON_RADIUS, 12), _buttons[i].label, HORIZONTAL_ALIGNMENT_CENTER, BUTTON_RADIUS * 2.0, 34, Color("f3ead7"))
