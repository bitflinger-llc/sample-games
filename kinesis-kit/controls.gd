extends CanvasLayer
## One set of controls for touch, a controller and the keyboard.
##
##   controls.move            Vector2, -1..1 on each axis
##   controls.take("jump")    true once for each press, if asked within BUFFER
##   controls.held("slot_a")  true while it is down
##   controls.take_nav()      one step of up, down, left or right, for menus
##   controls.look            Vector2 from the arrow keys or the right stick
##   controls.take_look_drag() pixels a finger dragged since last asked
##   controls.take_scroll()   pixels a list was dragged or wheeled, in a menu
##   controls.guide()         what each button is, on the device in use
##   controls.take_tap()      where the screen was tapped, or null
##   controls.device          "keys", "pad" or "touch": whichever was used last
##
## Actions: jump, slot_a, slot_b, use, swap, routines, prev, next, pause, back.
## The two slots are the only casting buttons: what they do is whatever the
## player has put in them.
## The touch buttons are there from the start on a phone or a tablet, and
## elsewhere from the first touch. They are never drawn in menu mode, where
## the whole screen belongs to whoever reads `take_tap`. A mouse is not a
## finger: a click picks and a drag looks, and neither brings them up.

## A press is remembered this long, so a jump pressed just before landing
## still happens.
const BUFFER := 0.12
const STICK_RADIUS := 84.0
const TRIGGER := 0.5
const FLICK := 0.6

const KEYS := {
	"jump": [KEY_SPACE],
	"slot_a": [KEY_J, KEY_U],
	"slot_b": [KEY_K, KEY_I],
	"use": [KEY_E, KEY_ENTER, KEY_KP_ENTER],
	"swap": [KEY_F, KEY_C],
	"routines": [KEY_G],
	"prev": [KEY_Q],
	"next": [KEY_R, KEY_TAB],
	"pause": [KEY_ESCAPE, KEY_P],
	"back": [KEY_ESCAPE, KEY_BACKSPACE],
}
const PAD_BUTTONS := {
	"jump": [JOY_BUTTON_A],
	"use": [JOY_BUTTON_X],
	"swap": [JOY_BUTTON_Y],
	"routines": [JOY_BUTTON_BACK],
	"slot_a": [JOY_BUTTON_RIGHT_SHOULDER],
	"slot_b": [JOY_BUTTON_LEFT_SHOULDER],
	"prev": [JOY_BUTTON_LEFT_STICK],
	"next": [JOY_BUTTON_RIGHT_STICK],
	"pause": [JOY_BUTTON_START],
	"back": [JOY_BUTTON_B],
}
const PAD_TRIGGERS := {"slot_a": JOY_AXIS_TRIGGER_RIGHT, "slot_b": JOY_AXIS_TRIGGER_LEFT}
const NAV_KEYS := {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}
const NAV_BUTTONS := {
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
}
## Touch buttons: where each sits, measured in from the bottom right corner.
const TOUCH_BUTTONS := [
	{"action": "jump", "label": "Jump", "from": Vector2(120, 120), "radius": 66.0},
	{"action": "slot_a", "label": "A", "from": Vector2(270, 96), "radius": 58.0},
	{"action": "slot_b", "label": "B", "from": Vector2(150, 270), "radius": 58.0},
	{"action": "use", "label": "Use", "from": Vector2(300, 240), "radius": 48.0},
	{"action": "swap", "label": "Swap", "from": Vector2(430, 110), "radius": 46.0},
	{"action": "routines", "label": "Slots", "from": Vector2(64, 390), "radius": 42.0},
]
const PAUSE_FROM := Vector2(64, 60)
const PAUSE_RADIUS := 34.0

var move := Vector2.ZERO
## Where the camera is being turned, -1..1 on each axis, from the arrow keys
## or the right stick. A finger dragged across the screen comes through
## `take_look_drag` instead, in pixels.
var look := Vector2.ZERO
var device := "touch" if DisplayServer.get_name() in ["Android", "iOS"] else "keys"
## True while a menu, a conversation or the title is up.
var menu_mode := false
## Shown on the Use button. Empty hides it.
var use_prompt := ""
## Shown on the Swap button: who the player would become. Empty hides it.
var swap_prompt := ""
## Shown on the two slot buttons: what is in each. Empty hides the button.
var slot_labels: Array = ["", ""]
## Seconds left on the pulse round both slot buttons that says their
## contents just changed.
var slot_flash := 0.0
## Puts the stick on the right and the buttons on the left.
var swapped := false

var _down := {}
var _queued := {}
var _nav: Array[Vector2i] = []
var _tap: Variant = null
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _stick := Vector2.ZERO
var _stick_moved := 0.0
var _stick_since := 0.0
var _touches := {}
var _pad_axis := Vector2.ZERO
var _pad_look := Vector2.ZERO
var _look_touch := -1
var _menu_touch := -1
var _menu_moved := 0.0
var _scroll := 0.0
var _look_from := Vector2.ZERO
var _look_moved := 0.0
var _look_drag := Vector2.ZERO
var _dpad_axis := Vector2.ZERO
var _pad_flicked := Vector2i.ZERO
var _trigger_down := {"slot_a": false, "slot_b": false}
var _face: Control
var _clock := 0.0
var _frame := 0.0


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	add_child(_face)
	# On a computer the screen says it can be touched when it can't, because
	# a mouse stands in for a finger there, so only a browser is asked.
	var on := DisplayServer.get_name()
	if on == "Android" or on == "iOS" or (on == "Web" and DisplayServer.is_touchscreen_available()):
		device = "touch"
	for action in KEYS:
		_down[action] = {}
		_queued[action] = -1.0


## True once for a press made within the last BUFFER seconds.
func take(action: String) -> bool:
	if _queued.get(action, -1.0) < 0.0:
		return false
	# On a slow device one frame can outlast the buffer. A press is always
	# good for the frame after it, or it would be lost before anyone read it.
	var fresh: bool = _clock - float(_queued[action]) <= maxf(BUFFER, _frame * 2.0)
	_queued[action] = -1.0
	return fresh


func held(action: String) -> bool:
	return not (_down.get(action, {}) as Dictionary).is_empty()


func take_nav() -> Vector2i:
	if _nav.is_empty():
		return Vector2i.ZERO
	return _nav.pop_front()


func take_look_drag() -> Vector2:
	var was := _look_drag
	_look_drag = Vector2.ZERO
	return was


func take_scroll() -> float:
	var was := _scroll
	_scroll = 0.0
	return was


## Each thing there is to press and what it is on the device in use, for a
## page of controls: [[what, which button]].
func guide() -> Array:
	match device:
		"touch":
			return [["Move", "drag on the left of the screen"], ["Look", "drag on the right"], ["Aim at something", "tap it"],
				["Slot A and slot B", "their two buttons. Hold for Excite and Draw"], ["Change what is in a slot", "Slots"], ["Jump", "Jump"],
				["Use, talk, read", "the button that says so"], ["Become someone else here", "Swap"], ["Pause", "top right"]]
		"pad":
			return [["Move", "left stick"], ["Look", "right stick"], ["Aim at the next thing", "press either stick"],
				["Slot A and slot B", "right and left trigger. Hold for Excite and Draw"], ["Change what is in a slot", "Back"], ["Jump", "A"],
				["Use, talk, read", "X"], ["Become someone else here", "Y"], ["Pause", "Start"]]
	return [["Move", "W A S D"], ["Look", "arrow keys, or drag the mouse"], ["Aim at the next thing", "Q and R, or click it"],
		["Slot A and slot B", "J and K. Hold for Excite and Draw"], ["Change what is in a slot", "G"], ["Jump", "Space"],
		["Use, talk, read", "E"], ["Become someone else here", "F"], ["Pause", "Esc"]]


## The name of the button for `action` on the device in use.
func button_name(action: String) -> String:
	var names := {"jump": ["Space", "A", "Jump"], "use": ["E", "X", "Use"], "swap": ["F", "Y", "Swap"], "slot_a": ["J", "RT", "A"],
		"slot_b": ["K", "LT", "B"], "routines": ["G", "Back", "Slots"], "pause": ["Esc", "Start", "Pause"]}
	return str((names.get(action, ["", "", ""]) as Array)[["keys", "pad", "touch"].find(device)])


func take_tap() -> Variant:
	var was: Variant = _tap
	_tap = null
	return was


## Forgets every press. Called when the game changes who is listening, so a
## press that closed a menu doesn't also make the student jump.
func flush() -> void:
	for action in _queued:
		_queued[action] = -1.0
	_nav.clear()
	_tap = null
	_scroll = 0.0
	_look_drag = Vector2.ZERO


func _press(action: String, source: String) -> void:
	_down[action][source] = true
	_queued[action] = _clock


func _release(action: String, source: String) -> void:
	_down[action].erase(source)


func _process(delta: float) -> void:
	_clock += delta
	_frame = delta
	if slot_flash > 0.0:
		slot_flash = maxf(0.0, slot_flash - delta)
		_face.queue_redraw()
	var keys := Vector2(float(_key(KEY_D)) - float(_key(KEY_A)), float(_key(KEY_S)) - float(_key(KEY_W)))
	move = (keys + _stick + _pad_axis + _dpad_axis).limit_length(1.0)
	var arrows := Vector2(float(_key(KEY_RIGHT)) - float(_key(KEY_LEFT)), float(_key(KEY_DOWN)) - float(_key(KEY_UP)))
	look = (arrows + _pad_look).limit_length(1.0)
	if look.length() < 0.18:
		look = Vector2.ZERO
	# A dead zone the same for every device, so a worn stick can't creep.
	if absf(move.x) < 0.18:
		move.x = 0.0
	if absf(move.y) < 0.18:
		move.y = 0.0


func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		_seen("keys")
		for action in KEYS:
			if event.physical_keycode in KEYS[action]:
				if event.pressed:
					_press(action, "k%d" % event.physical_keycode)
				else:
					_release(action, "k%d" % event.physical_keycode)
		if event.pressed and NAV_KEYS.has(event.physical_keycode):
			_nav.append(NAV_KEYS[event.physical_keycode])
	elif event is InputEventJoypadButton:
		_seen("pad")
		for action in PAD_BUTTONS:
			if event.button_index in PAD_BUTTONS[action]:
				if event.pressed:
					_press(action, "b%d" % event.button_index)
				else:
					_release(action, "b%d" % event.button_index)
		if event.pressed and NAV_BUTTONS.has(event.button_index):
			_nav.append(NAV_BUTTONS[event.button_index])
		_dpad()
	elif event is InputEventJoypadMotion:
		_axis(event)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll += 60.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -60.0
	elif event is InputEventScreenTouch:
		var mouse: bool = event.device == InputEvent.DEVICE_ID_EMULATION and device != "touch"
		if not mouse:
			_seen("touch")
		if event.pressed:
			_touch_down(event, mouse)
		else:
			_touch_up(event.index, event.position)
		_face.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _menu_touch:
		_menu_moved += event.relative.length()
		if _menu_moved >= 14.0:
			_scroll += event.relative.y
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_stick_moved += event.relative.length()
		_stick = ((event.position - _stick_origin) / STICK_RADIUS).limit_length(1.0)
		_face.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _look_touch:
		_look_drag += event.relative
		_look_moved += event.relative.length()


func _seen(kind: String) -> void:
	if device != kind:
		device = kind
		_face.queue_redraw()


func _dpad() -> void:
	_dpad_axis = Vector2(
		float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_LEFT)),
		float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP)))


func _axis(event: InputEventJoypadMotion) -> void:
	if absf(event.axis_value) > 0.3:
		_seen("pad")
	match event.axis:
		JOY_AXIS_LEFT_X:
			_pad_axis.x = event.axis_value
		JOY_AXIS_LEFT_Y:
			_pad_axis.y = event.axis_value
		JOY_AXIS_RIGHT_X:
			_pad_look.x = event.axis_value
		JOY_AXIS_RIGHT_Y:
			_pad_look.y = event.axis_value
	for action in PAD_TRIGGERS:
		if event.axis == PAD_TRIGGERS[action]:
			var down := event.axis_value > TRIGGER
			if down and not _trigger_down[action]:
				_press(action, "trigger")
			elif not down and _trigger_down[action]:
				_release(action, "trigger")
			_trigger_down[action] = down
	# One menu step for each flick of the stick, not one a frame.
	var flick := Vector2i.ZERO
	if absf(_pad_axis.x) > FLICK and absf(_pad_axis.x) >= absf(_pad_axis.y):
		flick = Vector2i(int(signf(_pad_axis.x)), 0)
	elif absf(_pad_axis.y) > FLICK:
		flick = Vector2i(0, int(signf(_pad_axis.y)))
	if flick != _pad_flicked:
		_pad_flicked = flick
		if flick != Vector2i.ZERO:
			_nav.append(flick)


func _corner(from: Vector2) -> Vector2:
	if swapped:
		return Vector2(from.x, _face.size.y - from.y)
	return _face.size - from


## A touch button with nothing to do is not drawn and can't be pressed.
func _hidden(action: String) -> bool:
	match action:
		"use":
			return use_prompt == ""
		"swap":
			return swap_prompt == ""
		"slot_a":
			return str(slot_labels[0]) == ""
		"slot_b":
			return str(slot_labels[1]) == ""
	return false


## Where the touch buttons are drawn, so nothing else is put there.
func zones() -> Array:
	if device != "touch" or menu_mode:
		return []
	var out := [Rect2(_pause_centre(), Vector2.ZERO).grow(PAUSE_RADIUS + 4.0)]
	for button in TOUCH_BUTTONS:
		if not _hidden(button.action):
			var box := Rect2(_corner(button.from), Vector2.ZERO).grow(float(button.radius) + 4.0)
			if button.action == "swap":
				box.size.y += 26.0
			elif button.action in ["slot_a", "slot_b"]:
				box = box.grow_side(SIDE_TOP, 22.0)
			out.append(box)
	return out


func _pause_centre() -> Vector2:
	return Vector2(_face.size.x - PAUSE_FROM.x, PAUSE_FROM.y)


func _touch_down(event: InputEventScreenTouch, mouse := false) -> void:
	if menu_mode:
		# A tap is a touch that lifts where it landed: a drag scrolls.
		_menu_touch = event.index
		_menu_moved = 0.0
		return
	if mouse:
		_look_touch = event.index
		_look_from = event.position
		_look_moved = 0.0
		return
	if event.position.distance_to(_pause_centre()) < PAUSE_RADIUS * 1.5:
		_touches[event.index] = "pause"
		_press("pause", "t%d" % event.index)
		return
	for button in TOUCH_BUTTONS:
		if _hidden(button.action):
			continue
		if event.position.distance_to(_corner(button.from)) < float(button.radius) * 1.2:
			_touches[event.index] = button.action
			_press(button.action, "t%d" % event.index)
			return
	var stick_side := event.position.x > _face.size.x / 2.0 if swapped else event.position.x < _face.size.x / 2.0
	if stick_side and event.position.y > _face.size.y * 0.25 and _stick_touch < 0:
		_stick_touch = event.index
		_stick_origin = event.position
		_stick = Vector2.ZERO
		_stick_moved = 0.0
		_stick_since = _clock
		return
	# Anywhere else: a drag turns the camera, and a touch that never moved
	# is a tap, which picks a target.
	if _look_touch < 0:
		_look_touch = event.index
		_look_from = event.position
		_look_moved = 0.0


func _touch_up(index: int, at := Vector2.ZERO) -> void:
	if index == _menu_touch:
		_menu_touch = -1
		if menu_mode and _menu_moved < 14.0:
			_tap = at
	if index == _look_touch:
		_look_touch = -1
		if _look_moved < 14.0:
			_tap = _look_from
	if index == _stick_touch:
		_stick_touch = -1
		_stick = Vector2.ZERO
		# A quick touch on the stick's side that never became a push is a tap
		# like any other, so what stands on that side can be picked too.
		if _stick_moved < 14.0 and _clock - _stick_since < 0.3:
			_tap = _stick_origin
	if _touches.has(index):
		_release(_touches[index], "t%d" % index)
		_touches.erase(index)


## Lets go of everything a finger was holding. A touch that ends while the
## game is not looking (the app was put away) must not leave a button down.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		for action in _down:
			_down[action].clear()
		_touches.clear()
		_stick_touch = -1
		_stick = Vector2.ZERO
		_pad_axis = Vector2.ZERO
		_dpad_axis = Vector2.ZERO
		_pad_look = Vector2.ZERO
		_look_touch = -1
		_menu_touch = -1
		_look_drag = Vector2.ZERO
		for action in _trigger_down:
			_trigger_down[action] = false


func _draw_face() -> void:
	if device != "touch" or menu_mode:
		return
	var ink := Color(Jewel.INK, 0.62)
	var line := Color(Jewel.PEARL, 0.8)
	var font := ThemeDB.fallback_font
	if _stick_touch >= 0:
		_face.draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 48, Color(Jewel.PEARL, 0.35), 3.0, true)
		_face.draw_circle(_stick_origin + _stick * STICK_RADIUS, 30, Color(Jewel.PEARL, 0.45))
	for button in TOUCH_BUTTONS:
		if _hidden(button.action):
			continue
		var centre := _corner(button.from)
		var radius: float = button.radius
		var down := held(button.action)
		var tint := line
		_face.draw_circle(centre, radius, Color(tint, 0.35) if down else ink)
		_face.draw_arc(centre, radius, 0, TAU, 48, tint, 3.0, true)
		var label: String = use_prompt if button.action == "use" else button.label
		var slot := ["slot_a", "slot_b"].find(button.action)
		if slot >= 0:
			# A slot shows what is in it, and its letter small above. Excite
			# is warm, Draw is cold, and anything else is neither.
			label = str(slot_labels[slot])
			tint = Jewel.CITRINE if label == "Excite" else (Jewel.AQUA if label == "Draw" else Jewel.AMETHYST.lightened(0.35))
			_face.draw_circle(centre, radius, Color(tint, 0.35) if down else ink)
			_face.draw_arc(centre, radius, 0, TAU, 48, tint, 3.0, true)
			_face.draw_string(font, centre + Vector2(-radius, -radius - 8), button.label, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 15, Color(Jewel.PEARL, 0.7))
			if slot_flash > 0.0:
				# A ring that swells out and fades: these just changed.
				var grow := 1.0 - slot_flash / 1.2
				_face.draw_arc(centre, radius + 6.0 + 18.0 * grow, 0, TAU, 48, Color(Jewel.PEARL, 0.9 * (1.0 - grow)), 4.0, true)
		var size := 22 if font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x < radius * 1.9 else 16
		if button.action == "use" and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > radius * 1.8:
			# "Say hello to Tamsin" goes on as many lines as it needs.
			var tall := font.get_multiline_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.75, 15, 3).y
			_face.draw_multiline_string(font, centre + Vector2(-radius * 0.875, font.get_ascent(15) - tall / 2.0), label, HORIZONTAL_ALIGNMENT_CENTER, radius * 1.75, 15, 3, Jewel.PEARL)
			continue
		_face.draw_string(font, centre + Vector2(-radius * 1.5, 8 if size == 22 else 6), label, HORIZONTAL_ALIGNMENT_CENTER, radius * 3.0, size, Jewel.PEARL)
		if button.action == "swap":
			_face.draw_string(font, centre + Vector2(-radius * 1.5, radius + 22), swap_prompt, HORIZONTAL_ALIGNMENT_CENTER, radius * 3.0, 17, Color(Jewel.PEARL, 0.8))
	var pause := _pause_centre()
	_face.draw_circle(pause, PAUSE_RADIUS, ink)
	_face.draw_arc(pause, PAUSE_RADIUS, 0, TAU, 32, line, 2.0, true)
	_face.draw_rect(Rect2(pause + Vector2(-11, -12), Vector2(7, 24)), line)
	_face.draw_rect(Rect2(pause + Vector2(4, -12), Vector2(7, 24)), line)
