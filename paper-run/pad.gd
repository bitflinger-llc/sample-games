extends CanvasLayer
## Touch and keyboard controls for a 2D game, sized in dp so they fit a thumb
## on any screen. Drag on the left half to move; touch the right half to jump.
## A layer can add round buttons of its own, each with the key that does the
## same thing written under it.
##
##   pad.read()           {x, y, jump_pressed, jump_held}: the hero calls it
##                        once a physics step
##   pad.x, pad.y         -1..1 from the stick, A/D, the arrow keys
##   pad.take_jump()      true once per press
##   pad.jump_held
##   pad.add_button("punch", "Punch", KEY_J); pad.take("punch"); pad.held("punch")

const Kit := preload("res://layers/paper-run/kit.gd")
const STICK_RADIUS := 52.0       # dp
const BUTTON_RADIUS := 34.0      # dp
## The keys that jump. A game that aims with ↑ and W (to dash up, say) takes
## them out: `pad.jump_keys = [KEY_SPACE, KEY_Z]`.
var jump_keys: Array = [KEY_SPACE, KEY_W, KEY_UP, KEY_Z]
## Touches this close to the top are left for the buttons there, in dp.
const TOP_BAND := 64.0

var x := 0.0
var y := 0.0
var jump_held := false
## Set false by a game with no stick, so the whole screen is the jump button.
var use_stick := true
## What the jump button says.
var jump_label := "Jump"

var _jump_queued := false
var _jump_touch := -1
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _buttons: Array[Dictionary] = []
var _face: Control
var _u := 1.0


func _ready() -> void:
	_face = Control.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_u = Kit.units(self)
	_face.scale = Vector2(_u, _u)
	_face.size = get_viewport().get_visible_rect().size / _u
	_face.queue_redraw()


## `key_name` is what the button's key is called under it; left empty, it is
## the key's own name.
func add_button(button: String, label: String, key: Key, key_name := "") -> void:
	for entry in _buttons:
		if entry.name == button:
			return
	_buttons.append({"name": button, "label": label, "key": key, "queued": false, "touch": -1,
		"key_name": key_name if key_name != "" else key_label(key)})
	_face.queue_redraw()


## The key's name as printed on a keyboard.
static func key_label(key: Key) -> String:
	return {KEY_J: "J", KEY_K: "K", KEY_L: "L", KEY_X: "X", KEY_C: "C", KEY_SHIFT: "Shift",
		KEY_M: "M", KEY_TAB: "Tab"}.get(key, "")


## The key a button answers to, as written under it.
func key_name(button: String) -> String:
	for entry in _buttons:
		if entry.name == button:
			return entry.key_name
	return ""


func read() -> Dictionary:
	_sample()
	return {"x": x, "y": y, "jump_pressed": take_jump(), "jump_held": jump_held}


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


## Lets go of everything: after a pause, a menu or a new course nothing is
## still held or waiting.
func clear() -> void:
	_jump_queued = false
	jump_held = false
	_jump_touch = -1
	_stick_touch = -1
	_stick = Vector2.ZERO
	for entry in _buttons:
		entry.queued = false
		entry.touch = -1
	_face.queue_redraw()


## Buttons sit round the jump button: left of it, above it, then on up and left.
func _centre(index: int) -> Vector2:
	var jump := _jump_centre()
	var step := BUTTON_RADIUS * 2.0 + 12.0
	var spots := [Vector2(-step, 0), Vector2(0, -step), Vector2(-step, -step), Vector2(-step * 2.0, 0)]
	return jump + (spots[index] if index < spots.size() else Vector2(-step * (index - 1), 0))


func _jump_centre() -> Vector2:
	return _face.size - Vector2(BUTTON_RADIUS + 22.0, BUTTON_RADIUS + 26.0)


func _process(_delta: float) -> void:
	_sample()


func _sample() -> void:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
			- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	x = clampf(_stick.x + keys.x, -1.0, 1.0)
	y = clampf(_stick.y + keys.y, -1.0, 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.physical_keycode in jump_keys:
			if event.pressed and not jump_held:
				_jump_queued = true
			jump_held = event.pressed
		for entry in _buttons:
			if event.physical_keycode == entry.key and event.pressed:
				entry.queued = true
	elif event is InputEventScreenTouch:
		var at: Vector2 = event.position / _u
		if event.pressed:
			_pressed(event.index, at)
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
		_stick = ((event.position / _u - _stick_origin) / STICK_RADIUS).limit_length(1.0)
		_face.queue_redraw()


func _pressed(index: int, at: Vector2) -> void:
	if at.y < TOP_BAND:
		return
	for i in _buttons.size():
		if at.distance_to(_centre(i)) < BUTTON_RADIUS * 1.2:
			_buttons[i].touch = index
			_buttons[i].queued = true
			return
	if use_stick and at.x < _face.size.x / 2.0:
		if _stick_touch < 0:
			_stick_touch = index
			_stick_origin = at
	else:
		_jump_touch = index
		_jump_queued = true
		jump_held = true


## Where a button is on screen, in the game's pixels, for tests and hints.
func button_rect(button: String) -> Rect2:
	var centre := _jump_centre()
	for i in _buttons.size():
		if _buttons[i].name == button:
			centre = _centre(i)
	var r := BUTTON_RADIUS * _u
	return Rect2(centre * _u - Vector2(r, r), Vector2(r, r) * 2.0)


func _draw_face() -> void:
	var ink := Color("2b2a33")
	var paper := Color("f3ead7")
	if _stick_touch >= 0:
		_face.draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, Color(ink, 0.5), 3.0, true)
		_face.draw_circle(_stick_origin + _stick * STICK_RADIUS, 20, Color(ink, 0.7))
	if not touch():
		return
	var font := ThemeDB.fallback_font
	var faces := [{"centre": _jump_centre(), "label": jump_label, "down": _jump_touch >= 0}]
	for i in _buttons.size():
		faces.append({"centre": _centre(i), "label": _buttons[i].label, "down": _buttons[i].touch >= 0})
	for face in faces:
		_face.draw_circle(face.centre, BUTTON_RADIUS, Color(ink, 0.8 if face.down else 0.45))
		_face.draw_arc(face.centre, BUTTON_RADIUS, 0, TAU, 48, Color(paper, 0.9), 2.0, true)
		_face.draw_string(font, face.centre + Vector2(-BUTTON_RADIUS, 6), face.label,
			HORIZONTAL_ALIGNMENT_CENTER, BUTTON_RADIUS * 2.0, 15, paper)


## Whether the buttons are drawn: on a touch screen, or when a game asks.
func touch() -> bool:
	# Desktop builds turn mouse clicks into touches, so "touchscreen available"
	# is true there too: go by the platform instead.
	return DisplayServer.get_name() in ["Android", "iOS"] or bool(Variations.rule("pad.always", false))


## How to press a button, said the way this player presses it: "the Dash
## button" on a touch screen, "J" on a keyboard. "jump" names the jump.
func how(button: String) -> String:
	if button == "jump":
		return "the %s button" % jump_label if touch() else "Space"
	if button == "jumps":
		if touch():
			return "the right side"
		var names := {KEY_SPACE: "Space", KEY_W: "W", KEY_UP: "↑", KEY_Z: "Z"}
		var said := []
		for code in jump_keys:
			said.append(names.get(code, ""))
		return ", ".join(said.slice(0, -1)) + " or " + said[-1] if said.size() > 1 else said[0]
	for entry in _buttons:
		if entry.name == button:
			return "the %s button" % entry.label if touch() else entry.key_name
	return button
