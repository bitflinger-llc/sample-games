extends Node
## Stillwater Study: a first-person escape through seven rooms of Stillwater
## House. You stand in the middle of each room, turn a quarter at a time, and
## touch what you see. Nothing uses physics: a touch lands on whatever is
## drawn under it on the wall you face.
##
## house.gd holds the puzzles and what each thing does. This file draws the
## rooms, turns touches and keys into moves, keeps the notebook and hints, and
## saves. Stillwater Sealed sets `house.wing` to "sealed" for seven harder
## rooms of its own.

const House := preload("res://layers/stillwater-study/house.gd")
const PART := "stillwater"
const SAVE_VERSION := 2
const WALL := 3.75               # how far things stand from the middle
const MIN_TARGET := 48.0         # the smallest a touch target gets, in dp
const NOTE_TITLES := {"dialring": "Dial order", "cardA": "Catalogue A", "cardB": "Catalogue B", "slip": "Note",
	"chart": "Star chart", "plaque": "Plaque", "ledger": "Ledger"}

var house: House
var room: Node3D                 # the house; each room is built inside it
var _contents: Node3D
var _camera: Camera3D
var _tint := {}
var _facing := 0                 # 0 north, 1 east, 2 south, 3 west
var _turning := false
var _queued: Array[int] = []
var _turn_tween: Tween
var _room_i := 0
var _states := {}                # room id -> what house.fresh gives, as played
var _seals: Array = []           # rooms whose seal you hold, in the order found
var _notes: Array = []
var _hints := {}                 # room id -> how many hints you have seen
var _seen := {}                  # room id -> true once its goal was shown
var _done := false
var _screen := "title"           # title, play, goal, notebook, hint, menu, finish
var _confirm := ""               # a restart waiting for its second tap
var _picked := ""                # a thing looked at, waiting for a second touch
var _focus := -1                 # the keyboard's place among the wall's things
var _nodes := {}                 # thing id -> {node, thing, half}
var _say_text := ""
var _blocked := false            # the save is from a newer game: leave it alone
var _kept: Variant = null        # that save, given back unchanged
var _notice := ""
var _touch_from := Vector2.ZERO
var _bar: HBoxContainer
var _u := 1.0                    # screen pixels per dp; the HUD is laid out in dp
var _touching := false
var _started := false

var _hud: Control
var _top: Control
var _bottom: Control
var _title: Label
var _caption: Label
var _seal_strip: SealStrip
var _marks: Marks
var _arrows: Array[Button] = []
var _bar_buttons: Array[Button] = []
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_buttons: BoxContainer


func _ready() -> void:
	Variations.set_rule("lock.code", [2, 0, 3])
	Variations.set_rule("lock.colours", ["e3386b", "f6b93b", "2ee6c5", "2f6bea"])
	Variations.set_rule("turn.seconds", 0.35)
	Variations.set_rule("room.colours", {"wall": "43368a", "floor": "2c2447", "wood": "6e58cf", "cloth": "e3386b", "lamp": "f6b93b"})
	Variations.set_rule("house.wing", "study")
	Variations.save_part(PART, func() -> Variant: return _snapshot())
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start" and not _started:
			_started = true
			_build())


# ----------------------------------------------------------------- setting up

func _build() -> void:
	house = House.new()
	house.wing = "sealed" if str(Variations.rule("house.wing", "study")) == "sealed" else "study"
	var code: Variant = Variations.rule("lock.code", [2, 0, 3])
	var colours: Variant = Variations.rule("lock.colours", house.colours)
	if colours is Array and colours.size() >= 2 and colours.size() <= 8:
		house.colours = colours.map(func(c: Variant) -> String: return str(c))
	if code is Array and code.size() == 3:
		house.code = code.map(func(n: Variant) -> int: return posmod(int(n), house.colours.size()))
	var colour_rule: Variant = Variations.rule("room.colours", {})
	var defaults := {"wall": "43368a", "floor": "2c2447", "wood": "6e58cf", "cloth": "e3386b", "lamp": "f6b93b"}
	for key: String in defaults:
		var value: Variant = colour_rule.get(key, defaults[key]) if colour_rule is Dictionary else defaults[key]
		_tint[key] = Color(str(value)) if Color.html_is_valid(str(value)) else Color(defaults[key])
	room = Node3D.new()
	room.name = "StillwaterHouse"
	add_child(room)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Jewel.INK
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("a99cf0")
	sky.ambient_light_energy = 0.9
	var surroundings := WorldEnvironment.new()
	surroundings.environment = sky
	room.add_child(surroundings)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 3.2, 0)
	glow.omni_range = 9.0
	glow.light_energy = 1.4
	glow.light_color = Color("ffe2a6")
	room.add_child(glow)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 1.6, 0)
	room.add_child(_camera)
	_box(room, Vector3(8, 0.2, 8), Vector3(0, -0.1, 0), _tint.floor)
	_box(room, Vector3(8, 0.2, 8), Vector3(0, 3.7, 0), _tint.floor)
	for side in 4:
		var wall := _box(room, Vector3(8, 3.8, 0.2), _out(side) * 4.0 + Vector3(0, 1.8, 0), _tint.wall.darkened(0.08 * side))
		wall.rotation.y = -side * PI / 2.0
	_build_hud()
	get_viewport().size_changed.connect(_fit)
	_fit()
	_load()
	Variations.emit_event("world.ready", {"room": room, "game": self})
	_show_title()


## Reads the save the game started from. Anything that doesn't fit is left
## out, and a save from a newer Stillwater is left exactly as it is.
func _load() -> void:
	_reset()
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded(PART, null)
	if saved == null:
		return
	if saved is Dictionary and _whole(saved.get("version")) and int(saved.version) > SAVE_VERSION:
		_blocked = true
		_kept = saved
		_notice = "This slot was saved by a newer Stillwater. Update the game to carry on: the slot is left as it is, and nothing you play now is saved."
		return
	if not saved is Dictionary or not _whole(saved.get("version")) or int(saved.version) < SAVE_VERSION:
		_notice = "This slot holds an older Stillwater save that can't be carried on. The house starts fresh."
		return
	if not _valid(saved):
		_notice = "This slot's save couldn't be read, so the house starts fresh."
		return
	_room_i = int(saved.room)
	_states = saved.rooms.duplicate(true)
	_seals = saved.seals.duplicate()
	_notes = saved.notes.duplicate()
	_hints = saved.hints.duplicate()
	_seen = saved.seen.duplicate()
	_done = saved.done
	_facing = int(saved.facing)


func _reset() -> void:
	_room_i = 0
	_states = {}
	_seals = []
	_notes = []
	_hints = {}
	_seen = {}
	_done = false
	_facing = 0


func _snapshot() -> Variant:
	if _blocked:
		return _kept
	return {"version": SAVE_VERSION, "wing": house.wing if house else "study", "room": _room_i, "rooms": _states.duplicate(true),
		"seals": _seals.duplicate(), "notes": _notes.duplicate(), "hints": _hints.duplicate(), "seen": _seen.duplicate(),
		"done": _done, "facing": _facing}


func _save() -> void:
	if _blocked or house == null:
		return
	var label := "Out of Stillwater House" if _done else "Room %d of 7: %s" % [_room_i + 1, House.TITLES[House.ROOMS[_room_i]]]
	Variations.checkpoint(label)


# ----------------------------------------------------------------- checking saves

static func _whole(value: Variant) -> bool:
	return value is int


static func _number(value: Variant, low: int, high: int) -> bool:
	return _whole(value) and int(value) >= low and int(value) <= high


func _valid(saved: Dictionary) -> bool:
	if saved.get("wing") != house.wing or not _number(saved.get("room"), 0, 6) or not saved.get("done") is bool \
			or not _number(saved.get("facing"), 0, 3):
		return false
	for key in ["rooms", "hints", "seen"]:
		if not saved.get(key) is Dictionary:
			return false
	for key in ["seals", "notes"]:
		if not saved.get(key) is Array:
			return false
	var at := int(saved.room)
	if saved.done and at != 6:
		return false
	for id: Variant in saved.rooms:
		if not id is String or not House.ROOMS.has(id) or House.ROOMS.find(id) > at:
			return false
		if not _valid_state(id, saved.rooms[id], saved.seals):
			return false
	# Every room behind you was solved and walked out of.
	for i in at:
		var id: String = House.ROOMS[i]
		if not saved.rooms.has(id) or not saved.rooms[id].out or not house.solved(id, saved.rooms[id]):
			return false
	var held := {}
	for seal: Variant in saved.seals:
		if not seal is String or not House.SEALS.has(seal) or held.has(seal) or not saved.rooms.has(seal) \
				or not house.solved(seal, saved.rooms[seal]):
			return false
		held[seal] = true
	for id: String in House.SEALS:
		if saved.rooms.has(id) and house.solved(id, saved.rooms[id]) and not held.has(id):
			return false
	if saved.notes.size() > 80 or saved.notes.any(func(n: Variant) -> bool: return not n is String or n.length() > 400):
		return false
	for id: Variant in saved.hints:
		if not House.ROOMS.has(id) or not _number(saved.hints[id], 0, 3):
			return false
	for id: Variant in saved.seen:
		if not House.ROOMS.has(id) or saved.seen[id] != true:
			return false
	return true


func _valid_state(id: String, state: Variant, seals: Array) -> bool:
	var fresh := house.fresh(id)
	if not state is Dictionary:
		return false
	var keys: Array = state.keys()
	for key: Variant in keys:
		if not fresh.has(key):
			return false
	for key: String in fresh:
		if not state.has(key) or typeof(state[key]) != typeof(fresh[key]):
			return false
	if not state.out is bool or (state.out and not house.solved(id, state)):
		return false
	match id:
		"study":
			if state.dials.size() != 3 or not state.dials.all(func(d: Variant) -> bool: return _number(d, 0, house.colours.size() - 1)):
				return false
			for key in ["curtain", "lamp", "open", "key"]:
				if not state[key] is bool:
					return false
			var right := range(3).all(func(i: int) -> bool: return int(state.dials[i]) == int(house.code[i]))
			if (state.open and not right) or (state.key and not state.open):
				return false
		"library":
			return _number(state.pulled, -1, 8) and (int(state.pulled) == -1 or int(state.pulled) == house.library_answer())
		"observatory":
			return _number(state.bearing, 0, 7) and _number(state.height, 0, 2) and state.seen is bool \
				and (not state.seen or [House.POINTS[int(state.bearing)], House.HEIGHTS[int(state.height)]] == house.observatory_answer())
		"clockwork":
			var want: Array = house.lever_orders()[0]
			if state.pulled.size() > want.size():
				return false
			for i in state.pulled.size():
				if state.pulled[i] != want[i]:
					return false
		"gallery":
			var n: int = house.painting().size()
			if state.tiles.size() != n:
				return false
			for row: Variant in state.tiles:
				if not row is Array or row.size() != n or not row.all(func(v: Variant) -> bool: return _number(v, 0, 1)):
					return false
		"archive":
			var count: int = house.drawers().size()
			if not state.found is bool or state.opened.size() > count:
				return false
			var seen := {}
			for i: Variant in state.opened:
				if not _number(i, 0, count - 1) or seen.has(int(i)):
					return false
				seen[int(i)] = true
			if state.found and not seen.has(house.archive_answer()):
				return false
		"final":
			if state.sockets.size() != 5:
				return false
			var used := {}
			for s: Variant in state.sockets:
				if not s is String or (s != "" and (not seals.has(s) or used.has(s))):
					return false
				if s != "":
					used[s] = true
	return true


# ----------------------------------------------------------------- screens

func _show_title() -> void:
	_screen = "title"
	_confirm = ""
	var wing := "the Sealed Wing of " if house.sealed() else ""
	var body := "Seven rooms of Stillwater House, each locked by a puzzle. Turn with the arrows, a swipe, or the arrow keys. Touch a thing to look at it, and touch it again to use it. Your notebook keeps every clue you find."
	if _notice != "":
		body = _notice + "\n\n" + body
	var buttons := []
	var carrying := not _blocked and not _states.is_empty()
	if carrying and not _done:
		buttons.append(["Carry on: room %d, %s" % [_room_i + 1, House.TITLES[House.ROOMS[_room_i]]], _carry_on])
		buttons.append(["Start over", _ask_start_over])
	elif carrying:
		buttons.append(["Play again", _begin])
	else:
		buttons.append(["Begin", _begin])
	_open_panel("Escape %sStillwater House" % wing, body, buttons)


func _ask_start_over() -> void:
	if _confirm == "start over":
		_begin()
		return
	_confirm = "start over"
	_open_panel("Start over?", "Your place in the house, your seals and your notebook will be cleared from this slot.",
		[["Tap again: start over", _ask_start_over], ["Back", _show_title]])


func _begin() -> void:
	_reset()
	_notice = ""
	_enter(0)
	_save()


func _carry_on() -> void:
	_enter(_room_i, _facing)


func _enter(index: int, facing := 0) -> void:
	_room_i = index
	var id := _room_id()
	if not _states.has(id):
		_states[id] = house.fresh(id)
	_facing = facing
	_queued.clear()
	_turning = false
	if _turn_tween:
		_turn_tween.kill()
	_camera.rotation.y = wrapf(-_facing * PI / 2.0, -PI, PI)
	_picked = ""
	_focus = -1
	_refresh()
	_title.text = "%d/7  %s" % [_room_i + 1, House.TITLES[id]]
	_say("")
	Variations.emit_event("room.entered", {"room": id, "number": _room_i + 1})
	if _done:
		_show_finish()
	elif not _seen.get(id, false):
		_seen[id] = true
		_show_goal()
	else:
		_play()


func _show_goal() -> void:
	_screen = "goal"
	var id := _room_id()
	_open_panel(House.TITLES[id], house.goal(id) + ("\n\nTurn with the arrows at the sides, a swipe, or the arrow keys. Touch a thing once to look at it and again to use it." if _room_i == 0 else ""),
		[["Look around", _play]])


func _play() -> void:
	_screen = "play"
	_confirm = ""
	_panel.visible = false
	_update_hud()


func _show_notebook() -> void:
	if _screen != "play":
		return
	_screen = "notebook"
	var id := _room_id()
	var lines := ["Goal: " + house.goal(id)]
	if not _seals.is_empty():
		lines.append("Seals: " + ", ".join(_seals.map(func(s: String) -> String: return "the %s seal (%s)" % [House.SEALS[s], House.TITLES[s].to_lower()])) + ".")
	for note: String in _notes:
		lines.append("• " + note)
	if _notes.is_empty():
		lines.append("Nothing written yet. Clues you read are copied here.")
	_open_panel("Notebook", "\n".join(lines), [["Close", _play]])


func _show_hints() -> void:
	if _screen != "play" and _screen != "hint":
		return
	_screen = "hint"
	var id := _room_id()
	var all := house.hints(id)
	var shown: int = _hints.get(id, 0)
	var lines := []
	for i in shown:
		lines.append("%d. %s" % [i + 1, all[i]])
	var body := "\n".join(lines) if shown > 0 else "Hints are there if you want them. Each one says a little more than the last."
	var buttons := []
	if shown < all.size():
		buttons.append(["Show hint %d of %d" % [shown + 1, all.size()], _next_hint])
	buttons.append(["Close", _play])
	_open_panel("Hints", body, buttons)


func _next_hint() -> void:
	var id := _room_id()
	_hints[id] = mini(int(_hints.get(id, 0)) + 1, house.hints(id).size())
	_save()
	_show_hints()


func _show_menu() -> void:
	if _screen != "play" and _screen != "menu":
		return
	_screen = "menu"
	var room_words := "Tap again: restart this room" if _confirm == "room" else "Restart this room"
	var house_words := "Tap again: start the house over" if _confirm == "house" else "Start the house over"
	var body := "Paused in %s." % House.TITLES[_room_id()].to_lower()
	if _confirm == "room":
		body += " Restarting puts this room back as you found it, and gives back its seal if you took it."
	elif _confirm == "house":
		body += " Starting over clears every room, seal and note."
	if _blocked:
		body += " This slot holds a newer save, so nothing here is saved."
	_open_panel("Menu", body, [["Resume", _play], [room_words, _ask_restart_room], [house_words, _ask_restart_house], ["Title screen", _show_title]])


func _ask_restart_room() -> void:
	if _confirm != "room":
		_confirm = "room"
		_show_menu()
		return
	var id := _room_id()
	_states[id] = house.fresh(id)
	_seals.erase(id)
	if _states.has("final"):
		var sockets: Array = _states.final.sockets
		for i in sockets.size():
			if sockets[i] == id:
				sockets[i] = ""
	_save()
	_enter(_room_i)
	_play()


func _ask_restart_house() -> void:
	if _confirm != "house":
		_confirm = "house"
		_show_menu()
		return
	_begin()


func _show_finish() -> void:
	_screen = "finish"
	var used := 0
	for id: String in _hints:
		used += int(_hints[id])
	var hint_words := "without a single hint" if used == 0 else "with %d hint%s" % [used, "" if used == 1 else "s"]
	_open_panel("You're out!", "The front door of Stillwater House swings shut behind you. You found all five seals %s." % hint_words,
		[["Play again", _begin], ["Title screen", _show_title]])


# ----------------------------------------------------------------- the HUD

class Arrow extends Button:
	var way := 1

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.28
		var tip := Vector2(way * r, 0)
		draw_colored_polygon(PackedVector2Array([c + tip, c + Vector2(-way * r * 0.7, -r), c + Vector2(-way * r * 0.7, r)]),
			Jewel.PEARL if not disabled else Jewel.PEARL.darkened(0.5))


class SealStrip extends Control:
	var held: Array = []

	func _draw() -> void:
		var rooms := ["library", "observatory", "clockwork", "gallery", "archive"]
		var step := size.x / rooms.size()
		for i in rooms.size():
			var c := Vector2(step * (i + 0.5), size.y / 2.0)
			draw_seal(self, House.SEALS[rooms[i]], c, minf(step, size.y) * 0.36, paint(rooms[i]), held.has(rooms[i]))

	static func paint(id: String) -> Color:
		return {"library": Jewel.SAPPHIRE, "observatory": Jewel.AQUA, "clockwork": Jewel.CITRINE,
			"gallery": Jewel.RUBY, "archive": Jewel.EMERALD}.get(id, Jewel.PEARL)

	static func draw_seal(on: CanvasItem, shape: String, c: Vector2, r: float, colour: Color, filled: bool) -> void:
		var points := PackedVector2Array()
		match shape:
			"circle":
				for i in 24:
					points.append(c + Vector2.from_angle(TAU * i / 24.0) * r)
			"triangle":
				points = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.95, r * 0.75), c + Vector2(-r * 0.95, r * 0.75)])
			"square":
				points = PackedVector2Array([c + Vector2(-r, -r) * 0.8, c + Vector2(r, -r) * 0.8, c + Vector2(r, r) * 0.8, c + Vector2(-r, r) * 0.8])
			"diamond":
				points = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
			"cross":
				var a := r * 0.35
				points = PackedVector2Array([c + Vector2(-a, -r), c + Vector2(a, -r), c + Vector2(a, -a), c + Vector2(r, -a), c + Vector2(r, a),
					c + Vector2(a, a), c + Vector2(a, r), c + Vector2(-a, r), c + Vector2(-a, a), c + Vector2(-r, a), c + Vector2(-r, -a), c + Vector2(-a, -a)])
		if filled:
			on.draw_colored_polygon(points, colour)
		var loop := points.duplicate()
		loop.append(points[0])
		on.draw_polyline(loop, colour if filled else colour.darkened(0.35), 3.0)


## The ring round what the keyboard points at, or what a touch picked.
class Marks extends Control:
	var ring := Rect2()

	func _draw() -> void:
		if ring.has_area():
			draw_rect(ring.grow(6), Jewel.PEARL, false, 4.0)
			draw_rect(ring.grow(11), Jewel.CITRINE, false, 2.0)


func _style(colour: Color, alpha := 0.92) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(colour, alpha)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(14)
	style.border_color = Jewel.AMETHYST
	style.set_border_width_all(2)
	return style


func _button(words: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(64, 52)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Jewel.PEARL)
	button.add_theme_color_override("font_focus_color", Jewel.CITRINE)
	button.add_theme_color_override("font_hover_color", Jewel.CITRINE)
	button.add_theme_stylebox_override("normal", _style(Jewel.INK.lightened(0.08)))
	button.add_theme_stylebox_override("hover", _style(Jewel.AMETHYST.darkened(0.35)))
	button.add_theme_stylebox_override("pressed", _style(Jewel.AMETHYST))
	var focus := _style(Jewel.INK, 0.0)
	focus.border_color = Jewel.CITRINE
	focus.set_border_width_all(4)
	button.add_theme_stylebox_override("focus", focus)
	button.pressed.connect(action)
	return button


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Control.new()
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	_marks = Marks.new()
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_marks)
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _style(Jewel.INK, 0.82))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hud.add_child(top)
	_top = top
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_bar = bar
	top.add_child(bar)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Jewel.PEARL)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_title)
	_seal_strip = SealStrip.new()
	_seal_strip.custom_minimum_size = Vector2(130, 48)
	bar.add_child(_seal_strip)
	for pair in [["Notes", _show_notebook], ["Hint", _show_hints], ["Menu", _show_menu]]:
		var button := _button(pair[0], pair[1])
		bar.add_child(button)
		_bar_buttons.append(button)
	for way in [-1, 1]:
		var arrow := Arrow.new()
		arrow.way = way
		arrow.tooltip_text = "Turn left" if way < 0 else "Turn right"
		arrow.custom_minimum_size = Vector2(60, 100)
		arrow.add_theme_stylebox_override("normal", _style(Jewel.INK, 0.6))
		arrow.add_theme_stylebox_override("hover", _style(Jewel.AMETHYST.darkened(0.4), 0.7))
		arrow.add_theme_stylebox_override("pressed", _style(Jewel.AMETHYST, 0.8))
		arrow.add_theme_stylebox_override("focus", _style(Jewel.INK, 0.6))
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.pressed.connect(func() -> void: turn(way))
		_hud.add_child(arrow)
		_arrows.append(arrow)
	var bottom := PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", _style(Jewel.INK, 0.85))
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(bottom)
	_bottom = bottom
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 18)
	_caption.add_theme_color_override("font_color", Jewel.PEARL)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.custom_minimum_size = Vector2(0, 48)
	bottom.add_child(_caption)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style(Jewel.INK, 0.96))
	_hud.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_panel.add_child(column)
	_panel_title = Label.new()
	_panel_title.add_theme_font_size_override("font_size", 24)
	_panel_title.add_theme_color_override("font_color", Jewel.CITRINE)
	_panel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_panel_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_panel_body = Label.new()
	_panel_body.add_theme_font_size_override("font_size", 18)
	_panel_body.add_theme_color_override("font_color", Jewel.PEARL)
	_panel_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_panel_body)
	_panel_buttons = VBoxContainer.new()
	_panel_buttons.add_theme_constant_override("separation", 10)
	column.add_child(_panel_buttons)


func _open_panel(heading: String, body: String, buttons: Array) -> void:
	_panel_title.text = heading
	_panel_body.text = body
	for child in _panel_buttons.get_children():
		_panel_buttons.remove_child(child)
		child.queue_free()
	for pair: Array in buttons:
		_panel_buttons.add_child(_button(pair[0], pair[1]))
	_panel.visible = true
	_fit()
	_update_hud()
	if _panel_buttons.get_child_count() > 0:
		(_panel_buttons.get_child(0) as Button).grab_focus()


## Lays the screen out for the shape it has: a narrow phone held upright
## keeps the whole wall in view and stacks the panel full width.
func _fit() -> void:
	if _hud == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var upright := screen.x < screen.y
	# How many of the game's pixels make one dp, the phone's own unit (a
	# finger is about 44 dp across), so the HUD is the same size to the hand
	# on a small phone and a big monitor.
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(get_window().size) / maxf(1.0, density)
	_u = clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0
	_hud.scale = Vector2(_u, _u)
	_hud.size = screen / _u
	var view := screen / _u
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if upright else Camera3D.KEEP_HEIGHT
	_camera.fov = 64.0 if upright else 52.0
	var margin := 12.0 if upright else 20.0
	var width := minf(view.x - margin * 2.0, 620.0)
	var top := 72.0 if upright else 30.0
	var height := minf(view.y - top - margin, 520.0)
	_panel.custom_minimum_size = Vector2(width, height)
	_panel.position = Vector2((view.x - width) / 2.0, top)
	_panel.size = Vector2(width, height)
	for button in _bar_buttons:
		button.custom_minimum_size = Vector2(52 if upright else 90, 48)
		button.add_theme_font_size_override("font_size", 16 if upright else 19)
	_bar.add_theme_constant_override("separation", 4 if upright else 10)
	# A phone on its side is short: keep the caption to a slim strip so the
	# floor of the wall stays clear to touch.
	var short := view.y < 480.0
	_caption.add_theme_font_size_override("font_size", 15 if short else 18)
	_caption.custom_minimum_size = Vector2(0, 30 if short else 48)
	_seal_strip.custom_minimum_size = Vector2(92 if upright else 150, 48)
	_title.add_theme_font_size_override("font_size", 20)
	_title.visible = not upright
	for arrow in _arrows:
		# Upright, the wall is a band across the middle: the arrows go below it.
		var y := view.y * (0.7 if upright else 0.5) - 50.0
		arrow.size = Vector2(56 if upright else 60, 100)
		arrow.position = Vector2(6 if arrow.way < 0 else view.x - arrow.size.x - 6, y)
	_marks.queue_redraw()
	_update_hud()


func _update_hud() -> void:
	if _caption == null:
		return
	_caption.text = _say_text
	# Upright there is no room for the room's name in the top bar, so the
	# caption shows it whenever it has nothing else to say.
	if not _title.visible and _say_text == "":
		_caption.text = _title.text
	_seal_strip.held = _seals
	_seal_strip.queue_redraw()
	var playing := _screen == "play"
	for arrow in _arrows:
		arrow.visible = playing
	for button in _bar_buttons:
		button.disabled = not playing
	var ring := Rect2()
	if playing and not _turning:
		var id := _picked
		var list := wall_things()
		if _focus >= 0 and _focus < list.size():
			id = list[_focus]
		if id != "":
			ring = _rect_of(id)
	_marks.ring = Rect2(ring.position / _u, ring.size / _u)
	_marks.queue_redraw()


func _say(text: String) -> void:
	_say_text = text
	_update_hud()


# ----------------------------------------------------------------- turning

## Turns a quarter left (-1) or right (1). A turn asked for while turning
## waits its turn; at most two wait.
func turn(way: int) -> void:
	if _screen != "play" or way == 0:
		return
	if _turning:
		if _queued.size() < 2:
			_queued.append(signi(way))
		return
	_facing = posmod(_facing + signi(way), 4)
	_say_text = ""
	_picked = ""
	_focus = -1
	var target := wrapf(-_facing * PI / 2.0, -PI, PI)
	var from := wrapf(_camera.rotation.y, -PI, PI)
	var seconds := clampf(float(Variations.rule("turn.seconds", 0.35)), 0.0, 2.0)
	_camera.rotation.y = from
	Variations.emit_event("view.turned", {"facing": _facing})
	if seconds <= 0.0:
		_camera.rotation.y = target
		_turned()
		return
	_turning = true
	_update_hud()
	_turn_tween = create_tween()
	_turn_tween.tween_property(_camera, "rotation:y", from + wrapf(target - from, -PI, PI), seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.finished.connect(_turned)


func _turned() -> void:
	_turning = false
	_camera.rotation.y = wrapf(-_facing * PI / 2.0, -PI, PI)
	if not _queued.is_empty():
		turn(_queued.pop_front())
		return
	_save()
	_update_hud()


func facing() -> int:
	return _facing


func turning() -> bool:
	return _turning


# ----------------------------------------------------------------- touching

func _unhandled_input(event: InputEvent) -> void:
	if house == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_N:
				if _screen == "notebook":
					_play()
				else:
					_show_notebook()
				get_viewport().set_input_as_handled()
				return
			KEY_H:
				if _screen == "hint":
					_play()
				else:
					_show_hints()
				get_viewport().set_input_as_handled()
				return
			KEY_ESCAPE, KEY_M:
				_back()
				get_viewport().set_input_as_handled()
				return
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_START:
				_back()
			JOY_BUTTON_Y:
				_show_notebook()
			JOY_BUTTON_X:
				_show_hints()
	if _screen != "play":
		return
	if event.is_action_pressed("ui_left") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_A):
		turn(-1)
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D):
		turn(1)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next") or (event is InputEventKey and event.pressed and event.keycode == KEY_S):
		_move_focus(1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_prev") or (event is InputEventKey and event.pressed and event.keycode == KEY_W):
		_move_focus(-1)
	elif event.is_action_pressed("ui_accept"):
		var list := wall_things()
		if _focus >= 0 and _focus < list.size():
			press(list[_focus])
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_from = event.position
			_touching = true
		elif _touching:
			_touching = false
			var dx: float = event.position.x - _touch_from.x
			if absf(dx) > 90.0 and absf(dx) > absf(event.position.y - _touch_from.y):
				turn(1 if dx < 0 else -1)
			else:
				tap(event.position)
	else:
		return
	get_viewport().set_input_as_handled()


func _back() -> void:
	match _screen:
		"play":
			_show_menu()
		"notebook", "hint", "goal":
			_play()
		"menu":
			_play()


func _move_focus(step: int) -> void:
	var list := wall_things()
	if list.is_empty() or _turning:
		return
	_focus = posmod(_focus + step, list.size()) if _focus >= 0 else (0 if step > 0 else list.size() - 1)
	_picked = ""
	var id: String = list[_focus]
	var thing: Dictionary = _nodes[id].thing
	var words := house.look(_room_id(), _states[_room_id()], id)
	_say(words if words != "" else "%s. Press Enter or A to use it." % _thing_name(thing))


## The things on the wall you face, left to right then top to bottom.
func wall_things() -> Array:
	var list := []
	for id: String in _nodes:
		if _nodes[id].thing.wall == _facing:
			list.append(id)
	list.sort_custom(func(a: String, b: String) -> bool:
		var ta: Dictionary = _nodes[a].thing
		var tb: Dictionary = _nodes[b].thing
		return ta.u < tb.u - 0.05 or (absf(ta.u - tb.u) <= 0.05 and ta.y > tb.y))
	return list


## Whether the HUD is drawn over `point`, hiding what is behind it.
func covered(point: Vector2) -> bool:
	for control: Control in [_top, _bottom] + Array(_arrows):
		if control.visible and control.get_global_rect().has_point(point):
			return true
	return false


## Where each thing on the facing wall can be touched, in screen pixels.
## Nothing can be touched while turning.
func hit_rects() -> Dictionary:
	var out := {}
	if _turning or _screen != "play":
		return out
	for id: String in wall_things():
		var rect := _rect_of(id)
		if rect.has_area():
			out[id] = rect
	return out


func _rect_of(id: String) -> Rect2:
	if not _nodes.has(id):
		return Rect2()
	var entry: Dictionary = _nodes[id]
	var thing: Dictionary = entry.thing
	var half: Vector2 = entry.half
	var centre := _spot(thing)
	var right := _right(thing.wall)
	var rect := Rect2()
	var first := true
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var point := centre + right * corner.x * half.x + Vector3.UP * corner.y * half.y
		if _camera.is_position_behind(point):
			return Rect2()
		var at := _camera.unproject_position(point)
		rect = Rect2(at, Vector2.ZERO) if first else rect.expand(at)
		first = false
	var least := MIN_TARGET * _u
	var grow := Vector2(maxf(0.0, least - rect.size.x), maxf(0.0, least - rect.size.y)) / 2.0
	return rect.grow_individual(grow.x, grow.y, grow.x, grow.y)


## A touch at `point` on screen: the thing drawn there, if any.
func tap(point: Vector2) -> void:
	var rects := hit_rects()
	var best := ""
	var best_gap := INF
	for id: String in rects:
		var rect: Rect2 = rects[id]
		if rect.has_point(point):
			var gap := rect.get_center().distance_to(point)
			if gap < best_gap:
				best = id
				best_gap = gap
	if best != "":
		press(best)


## What touching a thing does: some things act at once; the rest are looked
## at first, and used on a second touch.
func press(id: String) -> void:
	if _screen != "play" or _turning or not _nodes.has(id) or _nodes[id].thing.wall != _facing:
		return
	var thing: Dictionary = _nodes[id].thing
	var rid := _room_id()
	Variations.emit_event("thing.touched", {"thing": id, "room": rid})
	var words := house.look(rid, _states[rid], id)
	if words != "" and _picked != id:
		_picked = id
		var list := wall_things()
		_focus = list.find(id)
		_say(words)
		return
	_picked = ""
	_use(id, thing)


func _use(id: String, _thing: Dictionary) -> void:
	var rid := _room_id()
	var state: Dictionary = _states[rid]
	var was_open: bool = state.get("open", false)
	var result := house.use(rid, state, id, _seals)
	if result.note != "":
		_note(result.note)
	if result.seal != "" and not _seals.has(result.seal):
		_seals.append(result.seal)
		Variations.emit_event("seal.found", {"room": rid, "seal": House.SEALS[result.seal]})
	if rid == "study" and state.open and not was_open:
		Variations.emit_event("cabinet.opened", {})
	_say(result.say)
	if result.out:
		Variations.emit_event("door.opened", {"room": rid})
		if rid == "final":
			_done = true
			Variations.emit_event("house.escaped", {"wing": house.wing})
			_save()
			_refresh()
			_show_finish()
			return
		_room_i += 1
		_enter(_room_i)
		_save()
		return
	if result.changed or result.note != "":
		_save()
	_refresh()


func _note(text: String) -> void:
	if not _notes.has(text):
		_notes.append(text)
		if _notes.size() > 80:
			_notes.pop_front()


func _room_id() -> String:
	return House.ROOMS[_room_i]


func _thing_name(thing: Dictionary) -> String:
	match thing.kind:
		"dial": return "Dial %d" % (int(str(thing.id).right(1)) + 1)
		"book": return "Book %d" % thing.book.n
		"drawer": return "Drawer %d" % (thing.n + 1)
		"socket": return "Socket %d" % (int(str(thing.id).right(1)) + 1)
		"tile": return "Tile, row %d, column %d" % [thing.r + 1, thing.c + 1]
		"pull": return "The %s lever" % thing.shape
		"window": return "The %s window" % House.HEIGHTS[int(str(thing.id).right(1))]
		"note": return NOTE_TITLES.get(thing.id, "A note")
		"door": return "The front door" if _room_id() == "final" else "The door"
	return str(thing.id).capitalize()


# ----------------------------------------------------------------- drawing

static func _out(wall: int) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, -wall * PI / 2.0)


static func _right(wall: int) -> Vector3:
	return _out(wall).cross(Vector3.UP)


func _spot(thing: Dictionary, depth := 0.0) -> Vector3:
	return _out(thing.wall) * (WALL - depth) + _right(thing.wall) * float(thing.u) + Vector3.UP * float(thing.y)


func _material(colour: Color, glow := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = glow
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(colour, glow)
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.position = at
	parent.add_child(box)
	return box


## A shape in relief, facing into the room: the same five shapes the dials,
## levers and seals use, so no clue is told by colour alone.
func _shape(parent: Node3D, shape: String, at: Vector3, r: float, colour: Color, glow := 0.3) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	parent.add_child(holder)
	match shape:
		"circle":
			var mesh := CylinderMesh.new()
			mesh.top_radius = r
			mesh.bottom_radius = r
			mesh.height = 0.06
			mesh.material = _material(colour, glow)
			var disc := MeshInstance3D.new()
			disc.mesh = mesh
			disc.rotation.x = PI / 2.0
			holder.add_child(disc)
		"triangle":
			var mesh := PrismMesh.new()
			mesh.size = Vector3(r * 2.0, r * 1.8, 0.06)
			mesh.material = _material(colour, glow)
			var prism := MeshInstance3D.new()
			prism.mesh = mesh
			holder.add_child(prism)
		"square":
			_box(holder, Vector3(r * 1.6, r * 1.6, 0.06), Vector3.ZERO, colour, glow)
		"diamond":
			_box(holder, Vector3(r * 1.4, r * 1.4, 0.06), Vector3.ZERO, colour, glow).rotation.z = PI / 4.0
		"cross":
			_box(holder, Vector3(r * 2.0, r * 0.6, 0.06), Vector3.ZERO, colour, glow)
			_box(holder, Vector3(r * 0.6, r * 2.0, 0.06), Vector3.ZERO, colour, glow)
	return holder


func _words(parent: Node3D, text: String, at: Vector3, size := 40, colour := Jewel.PEARL) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.005
	label.outline_size = 10
	label.outline_modulate = Jewel.INK
	label.modulate = colour
	label.position = at
	label.double_sided = false
	parent.add_child(label)
	return label


func _dial_colour(index: int) -> Color:
	return Color(str(house.colours[posmod(index, house.colours.size())]))


func _dial_shape(index: int) -> String:
	return House.SHAPES[posmod(index, house.colours.size()) % House.SHAPES.size()]


func _paint(name: String) -> Color:
	return Color(House.PAINT.get(name, "f0ecfa"))


## Builds the room you're in from its state: called after every change.
func _refresh() -> void:
	if _contents:
		room.remove_child(_contents)
		_contents.queue_free()
	_contents = Node3D.new()
	room.add_child(_contents)
	_nodes = {}
	var rid := _room_id()
	var state: Dictionary = _states[rid]
	_decor(rid, state)
	for thing: Dictionary in house.things(rid):
		var holder := Node3D.new()
		holder.position = _spot(thing)
		holder.rotation.y = -int(thing.wall) * PI / 2.0
		_contents.add_child(holder)
		var half := _draw_thing(holder, rid, state, thing)
		_nodes[thing.id] = {"node": holder, "thing": thing, "half": half}
	_update_hud()


## The furniture that isn't touched.
func _decor(rid: String, state: Dictionary) -> void:
	match rid:
		"study":
			var cabinet := _box(_contents, Vector3(4.2, 1.6, 0.4), _out(0) * (WALL + 0.3) + Vector3.UP * 1.45, _tint.wood)
			if state.open:
				_box(_contents, Vector3(0.9, 0.4, 0.05), _out(0) * (WALL - 0.08) + _right(0) * 1.75 + Vector3.UP * 0.9, Jewel.INK)
			var desk := _box(_contents, Vector3(2.8, 0.15, 1.0), _out(2) * (WALL - 0.3) + Vector3.UP * 0.85, _tint.wood)
			desk.rotation.y = PI
		"library":
			_box(_contents, Vector3(4.0, 1.4, 0.35), _out(0) * (WALL + 0.12) + Vector3.UP * 1.45, _tint.wood.darkened(0.2))
		"observatory":
			_box(_contents, Vector3(0.25, 0.25, 1.6), _out(0) * (WALL - 0.6) + _right(0) * 1.4 + Vector3.UP * 2.15, Jewel.SAPPHIRE.darkened(0.2))
		"clockwork":
			_shape(_contents, "circle", _out(0) * (WALL + 0.05) + Vector3.UP * 2.75, 0.55, Jewel.PEARL.darkened(0.3), 0.1)
			if state.pulled.size() == house.levers().size():
				_words(_contents, "tick", _out(0) * (WALL - 0.05) + Vector3.UP * 2.75, 40, Jewel.INK)
		"archive":
			_box(_contents, Vector3(3.8, 2.0, 0.3), _out(0) * (WALL + 0.12) + Vector3.UP * 1.5, _tint.wood.darkened(0.2))
		"final":
			_box(_contents, Vector3(4.2, 0.9, 0.2), _out(0) * (WALL + 0.2) + Vector3.UP * 1.3, _tint.wood.darkened(0.3))


## Draws one thing in its holder (which faces into the room) and gives back
## half its size on the wall, for touching.
func _draw_thing(at: Node3D, rid: String, state: Dictionary, thing: Dictionary) -> Vector2:
	var id: String = thing.id
	match thing.kind:
		"dial":
			var i := int(id.right(1))
			_box(at, Vector3(0.7, 0.7, 0.08), Vector3.ZERO, _tint.wood.darkened(0.4))
			_shape(at, _dial_shape(state.dials[i]), Vector3(0, 0, 0.06), 0.24, _dial_colour(state.dials[i]), 0.5)
			_words(at, str(i + 1), Vector3(0, -0.5, 0.05), 36)
			return Vector2(0.38, 0.45)
		"handle":
			_box(at, Vector3(0.18, 0.6, 0.12), Vector3.ZERO, _tint.lamp, 0.4 if state.open else 0.0)
			if state.open and not state.key:
				_box(at, Vector3(0.45, 0.12, 0.08), Vector3(-0.1, -0.55, 0.05), Jewel.CITRINE, 1.2)
				_words(at, "key", Vector3(-0.1, -0.75, 0.05), 32)
			return Vector2(0.3, 0.45)
		"plaque", "note":
			_box(at, Vector3(1.05, 0.5, 0.05), Vector3.ZERO, Jewel.PEARL.darkened(0.25))
			_words(at, NOTE_TITLES.get(id, "Note"), Vector3(0, 0, 0.04), 30, Jewel.INK).outline_size = 0
			return Vector2(0.55, 0.3)
		"curtain":
			if not state.curtain:
				_box(at, Vector3(2.4, 1.9, 0.08), Vector3.ZERO, _tint.cloth)
				_words(at, "Curtain", Vector3(0, -0.75, 0.06), 34)
			else:
				_box(at, Vector3(2.2, 1.3, 0.06), Vector3.ZERO, _tint.wood)
				var frames := [house.code[0], house.code[1], house.code[2]]
				for f in 3:
					var x := -0.7 + f * 0.7
					_box(at, Vector3(0.6, 0.6, 0.04), Vector3(x, 0, 0.04), Jewel.INK)
					var shown := f == 0 or f == (2 if house.sealed() else 1)
					if shown:
						_shape(at, _dial_shape(frames[f]), Vector3(x, 0, 0.08), 0.2, _dial_colour(frames[f]), 0.5)
					_words(at, str(f + 1), Vector3(x, -0.48, 0.05), 30)
			return Vector2(1.2, 0.95)
		"lamp":
			_box(at, Vector3(0.35, 0.6, 0.35), Vector3.ZERO, _tint.lamp if state.lamp else _tint.lamp.darkened(0.6), 2.0 if state.lamp else 0.0)
			if state.lamp:
				var light := OmniLight3D.new()
				light.light_color = _tint.lamp
				light.omni_range = 3.0
				light.position = Vector3(0, 0.3, 0.4)
				at.add_child(light)
			return Vector2(0.3, 0.4)
		"card":
			_box(at, Vector3(0.6, 0.45, 0.04), Vector3.ZERO, Jewel.PEARL.darkened(0.15) if state.lamp else Jewel.PEARL.darkened(0.6))
			if state.lamp:
				if house.sealed():
					var steps := posmod(int(house.code[1]) - int(house.code[2]), house.colours.size())
					_words(at, "%d step%s" % [steps, "" if steps == 1 else "s"], Vector3(0, 0, 0.03), 34, Jewel.INK).outline_size = 0
				else:
					_shape(at, _dial_shape(house.code[2]), Vector3(0, 0, 0.04), 0.16, _dial_colour(house.code[2]), 0.6)
			return Vector2(0.35, 0.3)
		"book":
			var book: Dictionary = thing.book
			var pulled: bool = state.pulled == book.n
			var spine := Vector3(0, -0.2 if pulled else 0.0, 0.25 if pulled else 0.0)
			_box(at, Vector3(0.36, 0.95, 0.3), spine, _paint(book.paint))
			_shape(at, book.shape, spine + Vector3(0, 0.12, 0.17), 0.1, Jewel.PEARL, 0.4)
			_words(at, str(book.n), spine + Vector3(0, -0.28, 0.17), 34)
			return Vector2(0.2, 0.5)
		"wheel":
			_shape(at, "circle", Vector3.ZERO, 0.42, Jewel.CITRINE.darkened(0.2), 0.2)
			_words(at, House.POINTS[state.bearing], Vector3(0, 0, 0.06), 56, Jewel.INK).outline_size = 0
			_words(at, "Bearing", Vector3(0, -0.58, 0.05), 30)
			return Vector2(0.45, 0.5)
		"lever":
			_box(at, Vector3(0.2, 0.9, 0.1), Vector3.ZERO, _tint.wood.darkened(0.3))
			_box(at, Vector3(0.4, 0.14, 0.14), Vector3(0, -0.35 + 0.35 * state.height, 0.08), Jewel.AQUA, 0.4)
			_words(at, "Height: " + House.HEIGHTS[state.height], Vector3(0, -0.62, 0.05), 30)
			return Vector2(0.4, 0.55)
		"button":
			_shape(at, "circle", Vector3.ZERO, 0.22, Jewel.SAPPHIRE if not state.seen else Jewel.CITRINE, 0.6)
			_words(at, "Eyepiece", Vector3(0, -0.4, 0.05), 30)
			return Vector2(0.3, 0.35)
		"vane":
			_box(at, Vector3(1.0, 1.0, 0.04), Vector3.ZERO, Jewel.INK.lightened(0.15))
			_words(at, "Vane: " + str(house.sky().vane), Vector3(0, 0, 0.04), 40)
			return Vector2(0.55, 0.55)
		"window":
			var i := int(id.right(1))
			_box(at, Vector3(0.9, 0.7, 0.04), Vector3.ZERO, Jewel.INK.lightened(0.05))
			if House.HEIGHTS[i] == house.sky().moon:
				_shape(at, "circle", Vector3(0, 0.05, 0.04), 0.2, Jewel.PEARL, 1.0)
			else:
				for s in 3:
					_shape(at, "diamond", Vector3(-0.25 + s * 0.25, 0.1 - 0.12 * (s % 2), 0.04), 0.04, Jewel.CITRINE, 0.8)
			_words(at, House.HEIGHTS[i], Vector3(0, -0.5, 0.04), 30)
			return Vector2(0.5, 0.45)
		"pull":
			var down: bool = state.pulled.has(thing.shape)
			_box(at, Vector3(0.12, 0.9, 0.1), Vector3(0, -0.2 if down else 0.0, 0), _tint.wood.darkened(0.3))
			var shape_paint := {"circle": Jewel.CITRINE, "triangle": Jewel.AQUA, "square": Jewel.RUBY, "diamond": Jewel.SAPPHIRE, "cross": Jewel.EMERALD}
			_shape(at, thing.shape, Vector3(0, (0.25 if down else 0.55), 0.08), 0.16, shape_paint[thing.shape], 0.6 if down else 0.3)
			if down:
				_words(at, "%d" % (state.pulled.find(thing.shape) + 1), Vector3(0, -0.75, 0.05), 30)
			return Vector2(0.3, 0.6)
		"tile":
			var size: float = thing.size
			var on: bool = state.tiles[thing.r][thing.c] == 1
			_box(at, Vector3(size, size, 0.06), Vector3.ZERO, Jewel.CITRINE if on else Jewel.INK.lightened(0.12), 0.8 if on else 0.0)
			if on:
				_shape(at, "circle", Vector3(0, 0, 0.05), size * 0.16, Jewel.PEARL, 0.4)
			return Vector2(size, size) / 2.0
		"painting":
			var grid: Array = house.painting()
			var n := grid.size()
			var cell := 1.2 / n
			_box(at, Vector3(1.5, 1.5, 0.05), Vector3.ZERO, _tint.wood)
			for r in n:
				for c in n:
					var spot := Vector3(-0.6 + cell * (c + 0.5), 0.6 - cell * (r + 0.5), 0.04)
					var lit: bool = grid[r][c] == 1
					_box(at, Vector3(cell * 0.88, cell * 0.88, 0.03), spot, Jewel.CITRINE if lit else Jewel.INK, 0.8 if lit else 0.0)
					if lit:
						_shape(at, "circle", spot + Vector3(0, 0, 0.03), cell * 0.16, Jewel.PEARL, 0.4)
			return Vector2(0.75, 0.75)
		"mirror":
			if house.sealed():
				_box(at, Vector3(2.2, 0.08, 1.0), Vector3(0, 0, 0.5), Jewel.AQUA.darkened(0.3), 0.3)
				_words(at, "Pool", Vector3(0, 0.25, 0.4), 34)
				return Vector2(1.1, 0.4)
			_box(at, Vector3(1.0, 1.8, 0.05), Vector3.ZERO, Jewel.PEARL.darkened(0.1), 0.2)
			_words(at, "Mirror", Vector3(0, -1.05, 0.05), 32)
			return Vector2(0.55, 0.95)
		"drawer":
			var i: int = thing.n
			var open: bool = state.opened.has(i)
			_box(at, Vector3(0.8, 0.55, 0.3), Vector3(0, 0, 0.25 if open else 0.0), _tint.wood.lightened(0.1))
			_words(at, ("%d: holds %d" % [i + 1, house.drawers()[i]]) if open else str(i + 1), Vector3(0, 0, 0.42 if open else 0.17), 32)
			return Vector2(0.42, 0.3)
		"socket":
			var i := int(id.right(1))
			_shape(at, "circle", Vector3.ZERO, 0.3, Jewel.INK.lightened(0.2), 0.0)
			var seal: String = state.sockets[i]
			if seal != "":
				_shape(at, House.SEALS[seal], Vector3(0, 0, 0.06), 0.2, SealStrip.paint(seal), 0.6)
			_words(at, str(i + 1), Vector3(0, -0.45, 0.05), 30)
			return Vector2(0.35, 0.38)
		"door":
			var open := house.solved(rid, state)
			_box(at, Vector3(1.2, 2.3, 0.1), Vector3.ZERO, _tint.wood.darkened(0.3))
			_box(at, Vector3(0.12, 0.15, 0.15), Vector3(-0.42, 0, 0.08), _tint.lamp, 1.0 if open else 0.0)
			if open:
				_box(at, Vector3(1.3, 0.06, 0.04), Vector3(0, 1.15, 0.08), Jewel.CITRINE, 1.5)
			_words(at, "Door" + (" (open)" if open else ""), Vector3(0, 0.85, 0.08), 32)
			return Vector2(0.62, 1.17)
	return Vector2(0.3, 0.3)
