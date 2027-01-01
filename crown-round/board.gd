extends "res://layers/crown-round/party.gd"
## What the party looks like and how it is touched. `party.gd` has the rules.
##
## Every screen is drawn in units (see `pen.gd`), and each button is noted as
## it is drawn, so a finger and the arrow keys find the same buttons.

const SHADES := {
	"plain": Color("7a68b8"), "gain": Color("f6b93b"), "lose": Color("f0567f"), "swap": Color("2ee6c5"),
	"charm": Color("b49aff"), "duel": Color("ff8f4a"), "wheel": Color("6da2ff"), "lantern": Color("8c7bc4"),
	"stall": Color("3fd19c"), "throne": Color("ffe08a"),
}
const LOOKS := {
	"ring": [Color("2a1a55"), Color("3b2675")], "garden": [Color("123b38"), Color("1a5a4c")],
	"market": [Color("45214a"), Color("662f52")], "carnival": [Color("1c2458"), Color("343a86")],
	"hall": [Color("3d1f2c"), Color("5b3038")], "harbour": [Color("12304a"), Color("1d4a66")],
}

const TOP := 50.0

var pen := PartyGame.Pen.new()
var _buttons: Array = []          # {rect, does}
var _pressed: Variant = null      # what the finger went down on
var _finger: Variant = null
var _focus := 0
var _by_keys := false
var _passed := {}                 # inputs the minigame has seen go down
var _sure := ""                   # the menu line waiting for a second yes
var _time := 0.0
var _page := ""


func _process(delta: float) -> void:
	_time += delta
	super(delta)
	if _game != null:
		_place_game()


func _place_game() -> void:
	_game.position = Vector2(0, TOP * PartyGame.Pen.unit(size))
	_game.size = size - _game.position


# --- Input ------------------------------------------------------------------
#
# Everything comes through here first, so a minigame only ever hears the
# finger or key that is playing, and never one that was down before it began.

func _input(event: InputEvent) -> void:
	var touch := event is InputEventScreenTouch
	var key := event is InputEventKey
	if not (touch or key or event is InputEventScreenDrag):
		return
	if key and event.keycode == KEY_ESCAPE:
		if event.pressed and not event.echo:
			_escape()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META, KEY_CAPSLOCK, KEY_TAB]:
		return
	if _state == "playing" and _menu == "":
		if not _for_the_game(event, touch, key):
			get_viewport().set_input_as_handled()
		return
	if key and not event.echo and event.pressed:
		_key(event.keycode)
	elif touch:
		_touch(event)
	get_viewport().set_input_as_handled()


func _for_the_game(event: InputEvent, touch: bool, key: bool) -> bool:
	if key and event.echo:
		return false
	var id: Variant = "k%d" % event.keycode if key else event.index
	if touch and event.pressed and _menu_spot().has_point(event.position / pen.u):
		_open_menu()
		return false
	if event is InputEventScreenDrag:
		return _passed.has(id)
	if event.pressed:
		if _passed.has(id) or (not _passed.is_empty() and not (_game is PartyGame and not _game.single)):
			return false
		_passed[id] = true
		return true
	return _passed.erase(id)


func _go_live() -> void:
	_passed.clear()
	super()


func _go(state: String, guard := 0.25) -> void:
	_pressed = null
	_finger = null
	_focus = 0
	super(state, guard)


func _touch(event: InputEventScreenTouch) -> void:
	var at := event.position / pen.u
	_by_keys = false
	if event.pressed:
		if _guard > 0.0:
			# Still tapping from the minigame: wait until the tapping stops.
			_guard = maxf(_guard, 0.4)
			return
		if _finger != null:
			return
		for button in _buttons:
			if button.rect.grow(3.0).has_point(at):
				_finger = event.index
				_pressed = button.does
	elif event.index == _finger:
		var does: Variant = _pressed
		_finger = null
		_pressed = null
		for button in _buttons:
			if _same(button.does, does) and button.rect.grow(8.0).has_point(at):
				_do(does)
				return


## Words and lists can't be compared with each other, so their kinds go first.
func _same(one: Variant, other: Variant) -> bool:
	return typeof(one) == typeof(other) and one == other


func _key(code: int) -> void:
	if _guard > 0.0:
		_guard = maxf(_guard, 0.4)
		return
	if _buttons.is_empty():
		return
	var way: Vector2 = {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}.get(code, Vector2.ZERO)
	_focus = mini(_focus, _buttons.size() - 1)
	if way != Vector2.ZERO:
		var rects: Array[Rect2] = []
		for button in _buttons:
			rects.append(button.rect)
		if _by_keys:
			_focus = PartyGame.nearest(rects, _focus, way)
		_by_keys = true
	elif code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_do(_buttons[_focus].does)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_finger = null
		_pressed = null
		_passed.clear()
		_void_go()


func _escape() -> void:
	if _menu == "":
		_open_menu()
	elif _page != "" or _sure != "":
		_page = ""
		_sure = ""
	elif _menu == "menu":
		_menu = ""


func _open_menu() -> void:
	if _state in ["setup", "newer"]:
		return
	_void_go()
	_menu = "menu"
	_page = ""
	_sure = ""
	_focus = 0
	_guard = 0.2


func _menu_spot() -> Rect2:
	return Rect2(pen.wide.x - 48, 3, 44, 44)


## Does what a button says. Each is a word, or a word and a value.
func _do(does: Variant) -> void:
	_chime.play("tap")
	var word: String = does if does is String else does[0]
	var value: Variant = null if does is String else does[1]
	_guard = maxf(_guard, 0.12)
	match word:
		# Setting up.
		"players":
			while faces.size() > value:
				faces.pop_back()
			while faces.size() < value:
				for face in PartyGame.Pen.FACES.size():
					if not face in faces:
						faces.append(face)
						break
			crowns.clear()
			crowns.resize(faces.size())
		"face":
			var next: int = faces[value]
			while next in faces:
				next = (next + 1) % PartyGame.Pen.FACES.size()
			faces[value] = next
		"format": format = value
		"pace": relaxed = not relaxed
		"teams": teams = not teams
		"quiet": _chime.on = not _chime.on
		"start": _start_party()
		"fresh": _set_up()
		# Turns.
		"arrived": _begin_turn()
		"spin": _spin_now()
		"use":
			var charm := charms[_player]
			if charm == "sure":
				_note = "How far?"
				_go("sure")
			elif charm == "spring":
				charms[_player] = ""
				_springing = true
				_spin_now()
		"far":
			charms[_player] = ""
			_spin = value
			_note = "%s takes %d" % [_name(_player), value]
			_move(value)
		"back": _begin_turn()
		"move":
			if value > _spin:
				stars[_player] -= _rule("spin.nudge", 1)
			_move(value)
			_spin = value
		"way":
			_hop_to(_built.next[places[_player]][value])
		"buy":
			if value == "jewel":
				stars[_player] -= JEWEL_COST
				jewels[_player] = true
				_news += "%s buys a jewel. " % _name(_player)
			elif value == "charm":
				stars[_player] -= CHARM_COST
				charms[_player] = Boards.CHARM_ORDER[_pick(4)]
				_news += "%s buys a %s charm. " % [_name(_player), Boards.CHARMS[charms[_player]][0]]
			_note = ""
			_step()
		"swap": _swap_with(value)
		"duel":
			if value < 0 or not _set_contest("duel", [_player, value]):
				_land_note("%s keeps the peace" % _name(_player))
		"ride":
			if value:
				stars[_player] -= WHEEL_COST
				_segments = WHEEL.duplicate()
				_landing_on = _pick(_segments.size())
				_wheel_ride = true
				_turning = 1.6
				_go("spinning")
			else:
				_land_note("%s walks past the big wheel" % _name(_player))
		"next": _next_player()
		# Contests.
		"practise": _start_go(true)
		"play": _go("ready", 0.3)
		"mine": _start_go()
		"leave_out":
			_menu = ""
			_sit_out()
		"done": _after_contest()
		"board_done": _after_board()
		"share": _crown()
		"tiebreak":
			if not _set_contest("crown", _winners.duplicate()):
				_crown()
		"rematch": _start_party()
		# The menu.
		"menu": _open_menu()
		"resume":
			_menu = ""
			_guard = 0.3
		"page": _page = value
		"sure": _sure = value
		"again":
			_menu = ""
			if value == "party":
				_start_party()
			else:
				_set_up()


func _set_up() -> void:
	_menu = ""
	_put_game_away()
	crowns.clear()
	crowns.resize(faces.size())
	_go("setup")


# --- Drawing: the parts -----------------------------------------------------

func _button(rect: Rect2, text: String, does: Variant, look := "plain", points := 17.0) -> void:
	var ready := _guard <= 0.0 or _state in ["setup", "newer"]
	_buttons.append({"rect": rect, "does": does})
	var fill := PartyGame.Pen.CARD.lightened(0.08)
	var edge := PartyGame.Pen.CARD_EDGE.lightened(0.15)
	var ink := PartyGame.Pen.PEARL
	if look == "main":
		fill = PartyGame.Pen.GOLD
		edge = Color("ffe3a0")
		ink = PartyGame.Pen.DEEP
	elif look == "chosen":
		fill = Color("5b3fb0")
		edge = PartyGame.Pen.GOLD
	if _same(_pressed, does):
		fill = fill.darkened(0.2)
	if not ready:
		fill = fill.lerp(PartyGame.Pen.CARD, 0.6)
		edge = edge.darkened(0.4)
		ink = ink.lerp(PartyGame.Pen.DIM, 0.6) if look != "main" else PartyGame.Pen.PEARL
	pen.box(rect, fill, 12.0, edge)
	pen.words(text, rect.grow_individual(-8, -3, -8, -3), points, ink)
	if _by_keys and _buttons.size() - 1 == _focus:
		pen.box(rect.grow(4.0), Color.TRANSPARENT, 15.0, Color.WHITE, 3.0)


## Buttons up from the bottom of an area, in two columns when they are many.
## Returns the area that is left. Each is [words, what it does, look].
func _stack(area: Rect2, items: Array, tall := 48.0) -> Rect2:
	var columns := 1
	if items.size() == 2 and area.size.x > 420.0 and area.size.y < 360.0:
		columns = 2
	elif items.size() > 2 and area.size.x > 300.0 or items.size() * (tall + 8.0) > area.size.y * 0.72:
		columns = 2 if area.size.x < 460.0 or items.size() < 5 else 3
	var rows := ceili(float(items.size()) / columns)
	tall = clampf((area.size.y * 0.8) / rows - 8.0, 34.0, tall)
	var top := area.end.y - rows * (tall + 8.0) + 8.0
	var w := (area.size.x - (columns - 1) * 8.0) / columns
	for i in items.size():
		var last := i == items.size() - 1 and i % columns == 0
		var rect := Rect2(area.position.x + (i % columns) * (w + 8.0), top + (i / columns) * (tall + 8.0), area.size.x if last else w, tall)
		_button(rect, items[i][0], items[i][1], items[i][2] if items[i].size() > 2 else "plain")
	return Rect2(area.position, Vector2(area.size.x, top - 8.0 - area.position.y))


func _top_bar(who: int) -> void:
	var count := faces.size()
	var w := minf(132.0, (pen.wide.x - 62.0) / count - 6.0)
	var small := w < 100.0
	for i in count:
		var rect := Rect2(8 + i * (w + 6.0), 6, w, 38)
		pen.box(rect, PartyGame.Pen.CARD.lerp(_tint(i), 0.22) if i == who else PartyGame.Pen.CARD, 11.0, _tint(i) if i == who else PartyGame.Pen.CARD_EDGE)
		# On a phone held upright, a charm and a jewel share the end of the chip.
		var number := 38.0 if small else 47.0
		var x := rect.end.x - (10.0 if small else 13.0)
		var holds := charms[i] != "" or jewels[i]
		var both := charms[i] != "" and jewels[i]
		pen.face(faces[i], rect.position + Vector2(15 if small else 19, 21), 9.5 if small else 10.5, _tint(i))
		pen.star(rect.position + Vector2(31 if small else 40, 19), 6.0 if small else 7.0)
		pen.words(str(stars[i]), Rect2(rect.position + Vector2(number, 0), Vector2(rect.size.x - number - (18.0 if holds else 3.0) - (19.0 if both and not small else 0.0), 38)), 19, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
		if charms[i] != "":
			pen.disc(Vector2(x, 16 if both and small else 25), 7.5, SHADES.charm)
			pen.icon(charms[i], Vector2(x, 16 if both and small else 25), 4.8)
			x -= 0.0 if small else 19.0
		if jewels[i]:
			pen.gem(Vector2(x, 35 if both and small else 25), 6.5, 5)
	var spot := _menu_spot()
	pen.box(spot, PartyGame.Pen.CARD, 11.0, PartyGame.Pen.CARD_EDGE)
	for i in 3:
		draw_line(spot.position + Vector2(12, 14 + i * 8), spot.position + Vector2(32, 14 + i * 8), PartyGame.Pen.PEARL, 2.5)


## A card over the whole screen under the top bar. Returns the room inside it.
func _card(edge: Color, most := Vector2(620, 640)) -> Rect2:
	var area := Rect2(10, TOP + 2, pen.wide.x - 20, pen.wide.y - TOP - 12)
	var sized := Vector2(minf(area.size.x, most.x), minf(area.size.y, most.y))
	var rect := Rect2(area.get_center() - sized / 2.0, sized)
	pen.box(rect, Color(PartyGame.Pen.DEEP, 0.96), 18.0, edge, 3.0)
	return rect.grow_individual(-16, -14, -16, -14)


func _slice(area: Rect2, tall: float) -> Array[Rect2]:
	return [Rect2(area.position, Vector2(area.size.x, tall)), Rect2(area.position + Vector2(0, tall), Vector2(area.size.x, area.size.y - tall))]


# --- Drawing: the board -----------------------------------------------------

func _spot(area: Rect2, space: int) -> Vector2:
	var at: Vector2 = _built.at[space]
	if area.size.y > area.size.x * 1.1:
		at = Vector2(at.y, at.x)
	return area.position + at * area.size


func _draw_board(area: Rect2) -> void:
	var look: Array = LOOKS.get(_plan.get("look", "ring"), LOOKS.ring)
	pen.box(area, look[0], 18.0, look[1].lightened(0.25), 3.0)
	_scenery(area, look[1])
	var inner := area.grow(-14.0)
	var r := clampf(minf(area.size.x, area.size.y) * 0.05, 11.0, 17.0)
	for i in spaces.size():
		for next in _built.next[i]:
			var a := _spot(inner, i)
			var b := _spot(inner, next)
			draw_line(a, b, Color(1, 1, 1, 0.22), 6.0, true)
			var mid := a.lerp(b, 0.5)
			var way := (b - a).normalized()
			if a.distance_to(b) > r * 2.4:
				pen.shape(mid, [way * 4.5, -way * 3.0 + way.orthogonal() * 4.0, -way * 3.0 - way.orthogonal() * 4.0], Color(1, 1, 1, 0.6))
	for i in spaces.size():
		var kind: String = spaces[i]
		var at := _spot(inner, i)
		var fill: Color = SHADES.get(kind, SHADES.plain)
		var lit: bool = kind == "lantern" and _lit.has(i)
		if lit:
			fill = PartyGame.Pen.GOLD
			pen.disc(at, r * 1.5, Color(PartyGame.Pen.GOLD, 0.25))
		pen.disc(at + Vector2(0, 2.5), r, Color(0, 0, 0, 0.35))
		pen.disc(at, r, fill, fill.lightened(0.45), 1.5)
		pen.icon("start" if i == 0 and kind == "plain" else ("lit" if lit else kind), at, r * 0.62)
		if _marks.has(i):
			pen.disc(at, r + 4.0 + sin(_time * 6.0) * 1.5, Color.TRANSPARENT, Color.WHITE, 2.5)
			pen.disc(at + Vector2(r, -r), 8.5, PartyGame.Pen.PEARL)
			pen.words(_marks[i], Rect2(at + Vector2(r - 9, -r - 9), Vector2(18, 18)), 13, PartyGame.Pen.DEEP)
	if _state == "fork":
		var ways: Array = _built.next[places[_player]]
		for i in ways.size():
			var at := _spot(inner, ways[i])
			pen.disc(at, r + 5.0 + sin(_time * 6.0) * 1.5, Color.TRANSPARENT, Color.WHITE, 3.0)
			pen.words("AB"[i], Rect2(at + Vector2(-9, -r - 22), Vector2(18, 18)), 16)
	# Pawns: those on one space stand side by side, and whoever is moving is last.
	var order: Array = range(places.size())
	order.erase(_player)
	order.append(_player)
	for i in order:
		var here: Array = []
		for j in places.size():
			if places[j] == places[i] and not (j == _player and _state == "moving"):
				here.append(j)
		var at := _spot(inner, places[i])
		var size_ := r * 0.78
		if here.size() > 1 and i in here:
			var row := here.find(i) / 2
			var beside := 0.0 if here.size() == 3 and row == 1 else here.find(i) % 2 - 0.5
			at += Vector2(beside * r * 1.5, (row - (0.5 if here.size() > 2 else 0.0)) * r * 1.2)
			size_ = r * 0.66
		if i == _player and _state == "moving":
			var t := clampf(1.0 - _hop / HOP, 0.0, 1.0)
			at = _spot(inner, _from).lerp(_spot(inner, places[i]), smoothstep(0.0, 1.0, t)) + Vector2(0, -sin(t * PI) * r * 1.3)
		elif i == _player and _state in ["spin", "nudge", "fork"]:
			at.y += -absf(sin(_time * 4.0)) * 4.0
			pen.shape(at + Vector2(0, -r * 2.7), [Vector2(-6, -7), Vector2(6, -7), Vector2(0, 3)], _tint(i))
		pen.face(faces[i], at + Vector2(0, -r * 0.55), size_, _tint(i))


## A few shapes that say where we are, behind the paths.
func _scenery(area: Rect2, tone: Color) -> void:
	var mid := area.get_center()
	var part := minf(area.size.x, area.size.y)
	match _plan.get("look", "ring"):
		"garden":
			pen.disc(mid, part * 0.2, Color("1d6f86"))
			pen.disc(mid, part * 0.15, Color("2a8ba3"))
			for i in 5:
				var at := mid + Vector2.from_angle(i * 1.3 + 0.4) * part * 0.1
				pen.ring(at, part * 0.03, 6, Color("49b87a"))
				pen.star(at, part * 0.014, PartyGame.Pen.RUBY)
			for i in 14:
				var at := area.position + Vector2(fposmod(i * 0.618, 1.0), fposmod(i * 0.377 + 0.1, 1.0)) * (area.size - Vector2(24, 24)) + Vector2(12, 12)
				pen.shape(at, [Vector2(0, -7), Vector2(3, 2), Vector2(-3, 2)], tone.lightened(0.12))
		"market":
			var w := area.size.x / 12.0
			for i in 12:
				if i % 2 == 0:
					pen.box(Rect2(area.position.x + i * w + 3.0, area.position.y + 4.0, w, 14), tone.lightened(0.2), 5.0)
			for i in 3:
				var at := mid + Vector2((i - 1) * part * 0.17, part * 0.02)
				pen.box(Rect2(at + Vector2(-part * 0.06, 0), Vector2(part * 0.12, part * 0.1)), tone, 3.0)
				pen.shape(at, [Vector2(-part * 0.08, 0), Vector2(-part * 0.05, -part * 0.06), Vector2(part * 0.05, -part * 0.06), Vector2(part * 0.08, 0)], [Color("a34a6e"), Color("b07a3a"), Color("3f8f80")][i])
		"carnival":
			pen.disc(area.position + area.size * Vector2(0.88, 0.14), part * 0.07, Color("d9d3f5"))
			pen.disc(area.position + area.size * Vector2(0.88, 0.14) + Vector2(part * 0.03, -part * 0.015), part * 0.06, LOOKS.carnival[0])
			for i in 5:
				var base := area.position + Vector2(area.size.x * (0.12 + i * 0.19), area.size.y - 6.0)
				pen.shape(base, [Vector2(-part * 0.09, 0), Vector2(0, -part * 0.14), Vector2(part * 0.09, 0)], tone if i % 2 else tone.lightened(0.12))
				pen.shape(base, [Vector2(-part * 0.03, 0), Vector2(0, -part * 0.14), Vector2(part * 0.03, 0)], tone.lightened(0.28))
		"hall":
			for i in 6:
				var x := area.position.x + area.size.x * (0.08 + i * 0.168)
				pen.box(Rect2(x - 7, area.position.y + 6, 14, area.size.y - 12), Color(tone, 0.55), 3.0)
			pen.crown(mid, part * 0.09, Color(PartyGame.Pen.GOLD, 0.35))
		"harbour":
			for row in 6:
				var points := PackedVector2Array()
				for i in 25:
					points.append(Vector2(area.position.x + 6 + (area.size.x - 12) * i / 24.0, area.position.y + area.size.y * (0.12 + row * 0.16) + sin(i * 1.1 + row + _time) * 3.0))
				draw_polyline(points, tone.lightened(0.12), 2.0)
			pen.shape(mid, [Vector2(-part * 0.1, part * 0.04), Vector2(part * 0.1, part * 0.04), Vector2(part * 0.07, part * 0.09), Vector2(-part * 0.07, part * 0.09)], Color("a5713d"))
			pen.shape(mid, [Vector2(-part * 0.005, part * 0.03), Vector2(-part * 0.005, -part * 0.12), Vector2(part * 0.08, part * 0.02)], PartyGame.Pen.PEARL)
		_:
			pen.crown(mid, part * 0.13, Color(PartyGame.Pen.GOLD, 0.4))
			for i in 8:
				pen.star(mid + Vector2.from_angle(TAU * i / 8.0 + _time * 0.1) * part * 0.24, 5.0, Color(PartyGame.Pen.GOLD, 0.3))


func _draw_spinner(at: Vector2, r: float) -> void:
	var count := _segments.size()
	if count == 0:
		return
	var each := TAU / count
	# It ends with the middle of the chosen part under the pointer.
	var left := clampf(_turning / 1.3, 0.0, 1.3)
	var turn := -PI / 2.0 - (_landing_on + 0.5) * each - left * left * 14.0
	for i in count:
		var points := PackedVector2Array([at])
		for j in 7:
			points.append(at + Vector2.from_angle(turn + each * (i + j / 6.0)) * r)
		draw_colored_polygon(points, PartyGame.Pen.GEMS[i % 4 if count % 4 == 0 else i % 3].darkened(0.25))
	for i in count:
		var spot := at + Vector2.from_angle(turn + each * (i + 0.5)) * r * 0.68
		pen.words(str(_segments[i]), Rect2(spot - Vector2(16, 13), Vector2(32, 26)), clampf(r * 0.3, 12.0, 22.0))
	pen.disc(at, r, Color.TRANSPARENT, PartyGame.Pen.PEARL, 3.0)
	pen.disc(at, r * 0.2, PartyGame.Pen.GOLD, PartyGame.Pen.PEARL)
	pen.shape(at + Vector2(0, -r + 6.0), [Vector2(-9, -14), Vector2(9, -14), Vector2(0, 5)], PartyGame.Pen.PEARL)


# --- Drawing: the screens ---------------------------------------------------

func _draw() -> void:
	pen.begin(self, size)
	_buttons.clear()
	if _state in ["setup", "newer"]:
		_draw_setup() if _state == "setup" else _draw_newer()
		return
	var on_board := _state in ["arrive", "spin", "sure", "spinning", "nudge", "moving", "fork", "stall", "swap", "duel", "wheel", "landed"]
	var who := _player
	if _state in ["ready", "count", "playing", "scored"]:
		who = _contest.order[0] if _practice and _state != "ready" else _seat()
		if _state == "scored" and not _practice:
			who = _contest.scores.keys()[-1]
	elif not on_board:
		who = -1
	if _state in ["playing", "count", "scored"]:
		_draw_go(who)
	else:
		_top_bar(who)
		if on_board:
			_draw_turn()
		else:
			match _state:
				"intro": _draw_intro()
				"ready": _draw_ready()
				"result": _draw_result()
				"leave": _draw_leave()
				"tie": _draw_tie()
				"over": _draw_over()
	if _menu != "":
		_buttons.clear()
		pen.box(Rect2(Vector2.ZERO, pen.wide), Color(0.05, 0.03, 0.12, 0.8), 0.0)
		_draw_menu()


func _draw_setup() -> void:
	var here := pen.wide
	var flat := here.x > here.y * 1.15
	pen.crown(Vector2(here.x / 2.0 - 116.0, 26), 14.0)
	pen.words("Crown Round", Rect2(0, 4, here.x, 42), 26)
	var most := _most()
	var left := Rect2(12, TOP, here.x / 2.0 - 20.0, here.y - TOP - 12.0) if flat else Rect2(12, TOP, here.x - 24.0, (here.y - TOP - 12.0) * 0.44)
	var right := Rect2(here.x / 2.0 + 8.0, TOP, here.x / 2.0 - 20.0, here.y - TOP - 12.0) if flat else Rect2(12, left.end.y + 8.0, here.x - 24.0, here.y - left.end.y - 20.0)
	# Start is noted first, so it is where the keys begin.
	var start := Rect2(right.position.x, right.end.y - 54, right.size.x, 54)
	_button(start, "Start the party", "start", "main", 21)
	pen.words("Who is playing?", Rect2(left.position, Vector2(left.size.x, 24)), 17, PartyGame.Pen.DIM)
	var w := (left.size.x - 8.0 * (most - 2)) / (most - 1)
	for count in range(2, most + 1):
		_button(Rect2(left.position.x + (count - 2) * (w + 8.0), left.position.y + 26, w, 42), "%d players" % count, ["players", count], "chosen" if faces.size() == count else "plain", 16)
	var area := Rect2(left.position.x, left.position.y + 76, left.size.x, left.size.y - 96)
	var columns := 2 if flat else faces.size()
	var rows := ceili(float(faces.size()) / columns)
	var each := Vector2((area.size.x - (columns - 1) * 8.0) / columns, (area.size.y - (rows - 1) * 8.0) / rows)
	for i in faces.size():
		var rect := Rect2(area.position + Vector2(i % columns, i / columns) * (each + Vector2(8, 8)), each)
		_button(rect, "", ["face", i])
		var r := minf(rect.size.x * 0.24, (rect.size.y - 26.0) * 0.27)
		pen.face(faces[i], Vector2(rect.get_center().x, rect.position.y + (rect.size.y - 24.0) * 0.56), r, _tint(i))
		pen.words("%d. %s" % [i + 1, _name(i)], Rect2(rect.position.x + 4, rect.end.y - 26, rect.size.x - 8, 24), 16)
	pen.words("Tap a player to change their face", Rect2(left.position.x, left.end.y - 18, left.size.x, 18), 13, PartyGame.Pen.DIM)
	var choices := [["quick", "Quick"], ["half", "Half festival"], ["festival", "Festival"]]
	var kept := format
	pen.words("How long?", Rect2(right.position, Vector2(right.size.x, 24)), 17, PartyGame.Pen.DIM)
	w = (right.size.x - 16.0) / 3.0
	var tall := clampf(right.size.y - 54 - 26 - 60 - 24, 54.0, 110.0)
	for i in 3:
		format = choices[i][0]
		var boards := _plans().size()
		var says := "%s\n%s, %d rounds" % [choices[i][1], "1 ring" if format == "quick" else "%d boards" % boards, boards * _rounds()]
		_button(Rect2(right.position.x + i * (w + 8.0), right.position.y + 26, w, tall), says, ["format", format], "chosen" if format == kept else "plain", 16)
	format = kept
	var y := right.position.y + 26 + tall + 8.0
	var toggles := [["Relaxed: %s" % ("on" if relaxed else "off"), "pace", relaxed], ["Sound: %s" % ("on" if _chime.on else "off"), "quiet", false]]
	if faces.size() == 4:
		toggles.append(["Teams 1+3, 2+4" if teams else "Teams: off", "teams", teams])
	w = (right.size.x - (toggles.size() - 1) * 8.0) / toggles.size()
	for i in toggles.size():
		_button(Rect2(right.position.x + i * (w + 8.0), y, w, 42), toggles[i][0], toggles[i][1], "chosen" if toggles[i][2] else "plain", 15)
	pen.words("Relaxed is slower, with more time and no speed contests" if relaxed else "One phone. Pass it when the game says so", Rect2(right.position.x, y + 42, right.size.x, start.position.y - y - 44), 13, PartyGame.Pen.DIM)


func _draw_newer() -> void:
	var inside := _card(PartyGame.Pen.GOLD, Vector2(460, 300))
	inside = _stack(inside, [["Start a new party", "fresh", "main"]])
	pen.words("This party was saved by a newer version of the game, so it can't be opened here. It stays as it is until you start a new party.", inside, 18)


func _areas() -> Array:
	var here := pen.wide
	if here.x > here.y * 1.15:
		var side := clampf(here.x * 0.34, 236.0, 290.0)
		return [Rect2(8, TOP, here.x - side - 24.0, here.y - TOP - 8.0), Rect2(here.x - side - 8.0, TOP, side, here.y - TOP - 8.0)]
	var tall := minf((here.y - TOP) * 0.58, here.x * 1.1)
	return [Rect2(8, TOP, here.x - 16.0, tall), Rect2(8, TOP + tall + 8.0, here.x - 16.0, here.y - TOP - tall - 16.0)]


func _draw_turn() -> void:
	var areas := _areas()
	_draw_board(areas[0])
	var panel: Rect2 = areas[1]
	pen.box(panel, Color(PartyGame.Pen.DEEP, 0.92), 16.0, _tint(_player), 2.0)
	var inside := panel.grow(-10.0)
	var cut := _slice(inside, 20.0)
	var place: String = "%s, round %d of %d" % [_plan.name, _round, _rounds()]
	pen.words(place, cut[0], 13, PartyGame.Pen.DIM)
	inside = cut[1]
	var me := _name(_player)
	match _state:
		"arrive":
			inside = _stack(inside, [["Let's go", "arrived", "main"]])
			pen.words(_plan.name + "\n" + _plan.get("story", "") + ("\n" + _note if _note else ""), inside, 16)
		"spin":
			var items := [["Spin", "spin", "main"]]
			if charms[_player] in ["sure", "spring"]:
				items.append(["Use %s" % Boards.CHARMS[charms[_player]][0], "use"])
			inside = _stack(inside, items)
			var extra := ""
			if _last_round():
				extra = "\nLast round! Minigame prizes count double"
			elif charms[_player] != "":
				extra = "\n%s: %s" % [Boards.CHARMS[charms[_player]][0], Boards.CHARMS[charms[_player]][1].to_lower()]
			_who_and_words(inside, "%s's turn%s" % [me, extra])
		"sure":
			var items := []
			for i in maxi(1, _rule("spin.most", 4)):
				items.append([str(i + 1), ["far", i + 1], "main"])
			items.append(["Not now", "back"])
			inside = _stack(inside, items)
			pen.words(_note, inside, 20)
		"spinning":
			var r := minf(inside.size.x, inside.size.y - 16.0) * 0.46
			_draw_spinner(inside.get_center() + Vector2(0, 5), r)
		"nudge":
			var cost := _rule("spin.nudge", 1)
			inside = _stack(inside, [["Move %d" % _spin, ["move", _spin], "main"], ["Move %d for %d %s" % [_spin + 1, cost, "star" if cost == 1 else "stars"], ["move", _spin + 1]]])
			_who_and_words(inside, _note)
		"moving":
			_who_and_words(inside, "%d to go" % _left if _left > 0 else "...")
		"fork":
			var path: Dictionary = _built.forks[places[_player]]
			inside = _stack(inside, [["A. %s\n%s" % [path.stay, path.stay_hint], ["way", 0]], ["B. %s\n%s" % [path.name, path.hint], ["way", 1]]], 60.0)
			_who_and_words(inside, "Which way? %d to go" % _left)
		"stall":
			var items := []
			if not jewels[_player] and stars[_player] >= JEWEL_COST:
				items.append(["Jewel, %d stars" % JEWEL_COST, ["buy", "jewel"]])
			if charms[_player] == "":
				items.append(["A charm, %d stars" % CHARM_COST, ["buy", "charm"]])
			items.append(["Walk on", ["buy", ""]])
			inside = _stack(inside, items)
			pen.words(_note, inside, 16)
		"swap", "duel":
			var items := []
			for i in places.size():
				if i != _player:
					items.append([("Trade with %s" if _state == "swap" else "Duel %s") % _name(i), [_state, i]])
			items.append(["Stay here" if _state == "swap" else "No duel", [_state, -1]])
			inside = _stack(inside, items)
			pen.words(_note, inside, 16)
		"wheel":
			inside = _stack(inside, [["Ride for %d stars" % WHEEL_COST, ["ride", true]], ["Walk past", ["ride", false]]])
			pen.words(_note, inside, 16)
		"landed":
			var next := "To the minigame" if _player == places.size() - 1 else "%s is next" % _name(_player + 1)
			inside = _stack(inside, [[next, "next", "main"]])
			_who_and_words(inside, _note)


## The player's face with words beside it, or under it when the area is tall.
func _who_and_words(area: Rect2, text: String) -> void:
	if area.size.y > 150.0:
		var r := minf(34.0, area.size.y * 0.16)
		pen.face(faces[_player], Vector2(area.get_center().x, area.position.y + r * 1.9), r, _tint(_player))
		pen.words(text, Rect2(area.position + Vector2(0, r * 3.1), area.size - Vector2(0, r * 3.1)), 18)
	else:
		var r := minf(22.0, area.size.y * 0.3)
		pen.face(faces[_player], area.position + Vector2(r * 1.4, area.size.y / 2.0 + r * 0.2), r, _tint(_player))
		pen.words(text, Rect2(area.position + Vector2(r * 2.9, 0), area.size - Vector2(r * 2.9, 0)), 17)


func _draw_intro() -> void:
	var inside := _card(PartyGame.Pen.GOLD)
	inside = _stack(inside, [["Let's play", "play", "main"], ["Try it first", "practise"]], 50.0)
	var stake := "Minigame"
	match _contest.stake:
		"duel": stake = "Duel: %s against %s for %d stars" % [_name(_contest.order[0]), _name(_contest.order[1]), _rule("stars.duel", 3)]
		"crown": stake = "Tiebreak for the crown"
		_:
			if _last_round():
				stake = "Last minigame. Prizes count double"
	var cut := _slice(inside, 26.0)
	pen.words(stake, cut[0], 16, PartyGame.Pen.GOLD)
	cut = _slice(cut[1], 40.0)
	pen.words(_sample.title, cut[0], 32)
	if _sample is PartyGame:
		cut = _slice(cut[1], 22.0)
		pen.words(_sample.skill, cut[0], 15, PartyGame.Pen.DIM)
	inside = cut[1]
	var foot := Rect2(inside.position.x, inside.end.y - 58, inside.size.x, 54)
	var body := Rect2(inside.position + Vector2(0, 6), inside.size - Vector2(0, 70))
	pen.words(_sample.how + (".\nYour try: " + _practised if _practised else ""), body, 20)
	var gap := minf(74.0, foot.size.x / _contest.order.size())
	for i in _contest.order.size():
		var at := Vector2(foot.get_center().x + (i - (_contest.order.size() - 1) / 2.0) * gap, foot.position.y + 20)
		pen.face(faces[_contest.order[i]], at, 13.0, _tint(_contest.order[i]))
		pen.words("%d" % (i + 1), Rect2(at + Vector2(-20, 15), Vector2(40, 18)), 13, PartyGame.Pen.DIM)


func _draw_ready() -> void:
	var who := _seat()
	var inside := _card(_tint(who))
	inside = _stack(inside, [["I'm %s. Start" % _name(who), "mine", "main"]], 56.0)
	var cut := _slice(inside, 26.0)
	var says := _note
	if not _contest.scores.is_empty():
		var last: int = _contest.scores.keys()[-1]
		says = "%s: %s" % [_name(last), _shown(_contest.scores[last])]
	pen.words(says, cut[0], 18, PartyGame.Pen.GOLD)
	inside = cut[1]
	var r := clampf(inside.size.y * 0.17, 16.0, 62.0)
	pen.face(faces[who], Vector2(inside.get_center().x, inside.position.y + r * 2.0), r, _tint(who))
	cut = _slice(Rect2(inside.position + Vector2(0, r * 3.2), inside.size - Vector2(0, r * 3.2)), 34.0)
	pen.words("Pass the phone to %s" % _name(who), cut[0], 25)
	pen.words("%s. %s" % [_sample.title, _sample.how], cut[1], 17, PartyGame.Pen.DIM)


func _draw_go(who: int) -> void:
	pen.face(faces[who], Vector2(28, 27), 13.0, _tint(who))
	pen.words("%s: %s%s" % [_name(who), _sample.title, ", just trying" if _practice else ""], Rect2(50, 4, pen.wide.x - 106, 42), 20, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
	var spot := _menu_spot()
	pen.box(spot, PartyGame.Pen.CARD, 11.0, PartyGame.Pen.CARD_EDGE)
	for i in 3:
		draw_line(spot.position + Vector2(12, 14 + i * 8), spot.position + Vector2(32, 14 + i * 8), PartyGame.Pen.PEARL, 2.5)
	if _state == "count":
		var n := ceili(_count / 0.6)
		var part := 1.0 - fposmod(_count, 0.6) / 0.6
		var mid := Vector2(pen.wide.x / 2.0, pen.wide.y / 2.0)
		pen.disc(mid, 62.0 - part * 8.0, PartyGame.Pen.CARD, _tint(who), 5.0)
		pen.words(str(n), Rect2(mid - Vector2(50, 50), Vector2(100, 100)), 60)
		pen.words(_sample.how, Rect2(24, mid.y + 72, pen.wide.x - 48, minf(110.0, pen.wide.y - mid.y - 78)), 18, PartyGame.Pen.DIM)


func _draw_result() -> void:
	var inside := _card(PartyGame.Pen.GOLD)
	inside = _stack(inside, [["Go on", "done", "main"]], 50.0)
	var cut := _slice(inside, 28.0)
	pen.words(_sample.title, cut[0], 22)
	cut = _slice(cut[1], 46.0)
	pen.words(str(_contest.get("says", "")), cut[0], 17, PartyGame.Pen.GOLD)
	var rows: Array = []
	var place := 1
	for group in _ranking():
		for player in group:
			rows.append([place, player])
		place += group.size()
	for player in _contest.order:
		if _contest.scores.get(player) == null:
			rows.append([0, player])
	var area := cut[1]
	var tall := minf(56.0, area.size.y / rows.size())
	for i in rows.size():
		var who: int = rows[i][1]
		var rect := Rect2(area.position.x, area.position.y + i * tall + 2.0, area.size.x, tall - 5.0)
		pen.box(rect, PartyGame.Pen.CARD, 10.0, _tint(who) if rows[i][0] == 1 else PartyGame.Pen.CARD_EDGE)
		var y := rect.get_center().y
		pen.words(str(rows[i][0]) if rows[i][0] > 0 else "-", Rect2(rect.position, Vector2(34, rect.size.y)), 18)
		pen.face(faces[who], Vector2(rect.position.x + 52, y + 2), minf(14.0, tall * 0.28), _tint(who))
		pen.words(_name(who), Rect2(rect.position.x + 74, rect.position.y, 74, rect.size.y), 17, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
		pen.words(_shown(_contest.scores.get(who)), Rect2(rect.position.x + 146, rect.position.y, rect.size.x - 214, rect.size.y), 17)
		var won: int = _contest.get("prizes", {}).get(who, 0)
		if won != 0:
			pen.star(Vector2(rect.end.x - 52, y), 9.0)
			pen.words("%+d" % won, Rect2(rect.end.x - 44, rect.position.y, 38, rect.size.y), 18)


func _standings(area: Rect2) -> void:
	var order: Array = range(faces.size())
	order.sort_custom(func(a: int, b: int) -> bool: return stars[a] > stars[b] or (stars[a] == stars[b] and a < b))
	var tall := minf(50.0, area.size.y / order.size())
	for i in order.size():
		var who: int = order[i]
		var rect := Rect2(area.position.x, area.position.y + i * tall + 2.0, area.size.x, tall - 5.0)
		var y := rect.get_center().y
		var won: bool = _state in ["over", "tie"] and who in _winners
		pen.box(rect, PartyGame.Pen.CARD, 10.0, PartyGame.Pen.GOLD if won else PartyGame.Pen.CARD_EDGE)
		pen.face(faces[who], Vector2(rect.position.x + 26, y + 2), minf(14.0, tall * 0.28), _tint(who), won)
		pen.words(_name(who), Rect2(rect.position.x + 50, rect.position.y, 84, rect.size.y), 17, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
		pen.star(Vector2(rect.position.x + 142, y), 9.0)
		pen.words(str(stars[who]), Rect2(rect.position.x + 154, rect.position.y, 44, rect.size.y), 19, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
		for m in medals[who]:
			pen.disc(Vector2(rect.position.x + 206 + m * 17, y), 7.0, PartyGame.Pen.AQUA, PartyGame.Pen.PEARL)
		if crowns[who] > 0:
			pen.crown(Vector2(rect.end.x - 40, y + 1), 9.0)
			pen.words("x%d" % crowns[who], Rect2(rect.end.x - 30, rect.position.y, 28, rect.size.y), 14)


func _draw_leave() -> void:
	var inside := _card(PartyGame.Pen.AQUA)
	var more := _board + 1 < _plans().size()
	inside = _stack(inside, [["On to %s" % _plans()[_board + 1].name if more else "To the crown", "board_done", "main"]], 50.0)
	var cut := _slice(inside, 34.0)
	pen.words("%s closes" % _plan.name, cut[0], 25)
	cut = _slice(cut[1], minf(70.0, cut[1].size.y * 0.3))
	pen.words(_note, cut[0], 17, PartyGame.Pen.GOLD)
	_standings(cut[1])


func _draw_tie() -> void:
	var inside := _card(PartyGame.Pen.GOLD)
	inside = _stack(inside, [["Play a tiebreak", "tiebreak", "main"], ["Share the crown", "share"]], 50.0)
	var cut := _slice(inside, 54.0)
	pen.words("%s are level with %d stars!" % [_names(_winners), stars[_winners[0]]], cut[0], 21, PartyGame.Pen.GOLD)
	_standings(cut[1])


func _draw_over() -> void:
	for i in 26:
		var at := Vector2(fposmod(i * 97.3, pen.wide.x), fposmod(i * 61.7 + _time * (26.0 + i % 5 * 8.0), pen.wide.y))
		pen.gem(at, 5.0, i)
	var inside := _card(PartyGame.Pen.GOLD)
	inside = _stack(inside, [["Rematch", "rematch", "main"], ["New party", "fresh"]], 50.0)
	var r := clampf(inside.size.y * 0.1, 17.0, 46.0)
	var gap := r * 3.0
	for i in _winners.size():
		var at := Vector2(inside.get_center().x + (i - (_winners.size() - 1) / 2.0) * gap, inside.position.y + r * 2.6)
		pen.face(faces[_winners[i]], at, r, _tint(_winners[i]), true)
		pen.crown(at + Vector2(0, -r * 1.55), r * 0.8)
	var cut := _slice(Rect2(inside.position + Vector2(0, r * 3.8), inside.size - Vector2(0, r * 3.8)), 34.0)
	var ending := ""
	if teams:
		var sums := [stars[0] + stars[2], stars[1] + stars[3]]
		ending = " together, %d to %d" % [sums.max(), sums.min()]
	pen.words("%s %s the crown%s!" % [_names(_winners), "takes" if _winners.size() == 1 else ("win" if teams else "share"), ending], cut[0], 24, PartyGame.Pen.GOLD)
	_standings(cut[1])


func _draw_menu() -> void:
	if _menu == "back":
		var inside := _card(PartyGame.Pen.GOLD, Vector2(460, 330))
		inside = _stack(inside, [["Carry on", "resume", "main"], ["New party", ["sure", "new"]] if _sure == "" else ["Yes, drop this party", ["again", "new"]]])
		var turn := "The party is over. See who won" if _state == "over" else "%s, round %d of %d" % [_plan.name, _round, _rounds()]
		if _state == "spin":
			turn += "\nIt is %s's turn" % _name(_player)
		elif _state == "ready":
			turn += "\nThe phone goes to %s" % _name(_seat())
		pen.words("Welcome back\n" + turn, inside, 21)
		return
	if _page == "spaces":
		_draw_spaces()
		return
	var inside := _card(PartyGame.Pen.CARD_EDGE, Vector2(460, 420))
	var items := [["Carry on", "resume", "main"], ["Spaces and charms", ["page", "spaces"]], ["Sound: %s" % ("on" if _chime.on else "off"), "quiet"]]
	if _state == "ready":
		items.append(["%s sits this one out" % _name(_seat()), "leave_out"])
	items.append(["Start this party over", ["sure", "party"]] if _sure != "party" else ["Yes, start over", ["again", "party"]])
	items.append(["New party", ["sure", "new"]] if _sure != "new" else ["Yes, drop this party", ["again", "new"]])
	inside = _stack(inside, items, 46.0)
	pen.words("Paused", inside, 24)


func _draw_spaces() -> void:
	var inside := _card(PartyGame.Pen.CARD_EDGE, Vector2(730, 720))
	inside = _stack(inside, [["Back", ["page", ""], "main"]], 42.0)
	var rows: Array = []
	for kind in Boards.KINDS:
		if kind in spaces:
			rows.append([kind, SHADES[kind], Boards.KINDS[kind][0], Boards.KINDS[kind][1]])
	if format != "quick" or "charm" in spaces:
		for charm in Boards.CHARM_ORDER:
			rows.append([charm, Color("e9e2ff"), Boards.CHARMS[charm][0] + " charm", Boards.CHARMS[charm][1]])
	var columns := 2 if inside.size.x > 520.0 else 1
	var down := ceili(float(rows.size()) / columns)
	var tall := minf(54.0, inside.size.y / down)
	var w := inside.size.x / columns
	for i in rows.size():
		var at := inside.position + Vector2((i / down) * w, (i % down) * tall)
		pen.disc(at + Vector2(16, tall / 2.0), minf(14.0, tall * 0.4), rows[i][1])
		pen.icon(rows[i][0], at + Vector2(16, tall / 2.0), minf(8.5, tall * 0.25))
		pen.words("%s. %s" % [rows[i][2], rows[i][3]], Rect2(at + Vector2(36, 1), Vector2(w - 42, tall - 2)), 15, PartyGame.Pen.PEARL, HORIZONTAL_ALIGNMENT_LEFT)
