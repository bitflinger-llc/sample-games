extends Control
## What every Quickwit screen stands on: sizes in real pixels, text that fits
## its box, buttons for finger, mouse and keys, and a pause before a new
## screen takes a press, so that nothing left over from the last one counts.
##
## A screen is a list, `things`, that `build` fills. Places are in units of
## about one real pixel on a phone; `u` turns them into canvas pixels.

const Pictures := preload("pictures.gd")
const LEAST := 17.0             # no text is smaller than this
const REST := 0.45              # seconds before a new screen takes a press
const HOLD := 0.4               # and before a held button repeats

var u := 1.0
var L := Vector2(390, 844)
var wide := false
var things: Array[Dictionary] = []
var focus := ""
var calm := false               # less movement
var keyed := false              # a key was used, so show the ring and the keys
var tint := {}
var glow := Color("7b4fe0")     # the colour behind this screen

var _held := {}
var _shut := REST
var _ready_for_press := false
var _under := {}                # the button or slider a finger is on
var _finger := -1
var _repeat := {}
var _back: Control
var _page: Control
var _live: Control
var _bold: FontVariation
var _sparks: Array = []
var _pops: Array = []
var _came := 1.0                # how far a new screen has faded in
var _drawn_back := Color(0, 0, 0, 0)


func _make_layers() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.55
	for part: String in ["_back", "_page", "_live"]:
		var layer := Control.new()
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(layer)
		set(part, layer)
	_back.draw.connect(_draw_back)
	_page.draw.connect(_draw_page)
	_live.draw.connect(func() -> void: _draw_live(_live))
	resized.connect(rebuild)


## The screen's things. A game writes this.
func build() -> void:
	pass


func rebuild() -> void:
	if _page == null or size.x < 10.0 or size.y < 10.0:
		return
	wide = size.x > size.y * 1.15
	u = minf(size.x / 747.0, size.y / 420.0) if wide else minf(size.x / 390.0, size.y / 690.0)
	L = size / u
	things.clear()
	build()
	if button(focus).is_empty():
		focus = ""
		for one in things:
			if one["do"] == "button" and one.get("first", false):
				focus = one.id
		if focus == "":
			for one in things:
				if one["do"] == "button" and not one.off:
					focus = one.id
					break
	_page.queue_redraw()
	_live.queue_redraw()
	if _drawn_back != glow:
		_back.queue_redraw()


## A new screen: build it, and take no press until every key and finger is up
## and a moment has gone by.
func fresh() -> void:
	focus = ""
	_shut = REST
	_ready_for_press = false
	_under = {}
	_repeat = {}
	_came = 1.0 if calm else 0.0
	_drawn_back = Color(0, 0, 0, 0)
	rebuild()


func _process(delta: float) -> void:
	if _shut > 0.0:
		_shut -= delta
	elif not _ready_for_press and _held.is_empty():
		_ready_for_press = true
	if _came < 1.0:
		_came = minf(1.0, _came + delta / 0.16)
		_page.modulate.a = _came
		_page.position.y = (1.0 - _came) * 10.0 * u
	elif _page.modulate.a < 1.0:
		_page.modulate.a = 1.0
		_page.position.y = 0.0
	if not _repeat.is_empty():
		_repeat.left -= delta
		if _repeat.left <= 0.0:
			_repeat.left = 0.07
			_repeat.act.call()
	_move_live(delta)
	if _live_moves():
		_live.queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_held.clear()
		_under = {}
		_finger = -1
		_repeat = {}
		if _page != null:
			_page.queue_redraw()
			lost_focus()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _page != null:
		if _ready_for_press:
			go_back()


## The window is no longer in front. A game writes this.
func lost_focus() -> void:
	pass


## Esc, or Android's back button. A game writes this.
func go_back() -> void:
	pass


## A key the screen itself knows. Says whether it was one.
func key_pressed(_code: int) -> bool:
	return false


# ------------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_key(event)
	elif event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag and event.index == _finger and _under.get("do") == "drag":
		_under.act.call(event.position / u)


func _touch(event: InputEventScreenTouch) -> void:
	var name_ := "finger%d" % event.index
	var at := event.position / u
	if event.pressed:
		_held[name_] = true
		if not _ready_for_press or _finger != -1:
			return
		var found := _at(at)
		if found.is_empty():
			return
		_finger = event.index
		_under = found
		if found["do"] == "drag":
			found.act.call(at)
		elif found.repeat:
			focus = found.id
			_repeat = {"act": found.act, "left": HOLD}
			found.act.call()
		_page.queue_redraw()
		return
	_held.erase(name_)
	if event.index != _finger:
		return
	_finger = -1
	_repeat = {}
	var was := _under
	_under = {}
	_page.queue_redraw()
	if was.get("do") == "button" and not was.repeat and not event.canceled and was.rect.grow(6).has_point(at):
		press(was.id)


func _key(event: InputEventKey) -> void:
	var code: int = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
	if event.echo:
		return
	if not event.pressed:
		_held.erase(code)
		if _repeat.get("key", -1) == code:
			_repeat = {}
		return
	_held[code] = true
	if code in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
		return
	if not _ready_for_press:
		return
	if not keyed:
		keyed = true
		_page.queue_redraw()
	if code == KEY_ESCAPE:
		go_back()
	elif key_pressed(code):
		pass
	elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		press(focus)
	elif code == KEY_TAB:
		_step_focus(-1 if event.shift_pressed else 1)
	elif code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		_move_focus({KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}[code])


## Repeats `act` for as long as the key is down.
func repeat_key(code: int, act: Callable) -> void:
	act.call()
	_repeat = {"act": act, "left": HOLD, "key": code}


func button(id: String) -> Dictionary:
	for one in things:
		if one["do"] == "button" and one.id == id:
			return one
	return {}


func press(id: String) -> void:
	var one := button(id)
	if one.is_empty() or one.off:
		return
	focus = id
	one.act.call()


func _at(at: Vector2) -> Dictionary:
	for i in range(things.size() - 1, -1, -1):
		var one := things[i]
		if (one["do"] == "button" and not one.off or one["do"] == "drag") and one.rect.grow(3).has_point(at):
			return one
	return {}


func _step_focus(by: int) -> void:
	var ids := things.filter(func(one: Dictionary) -> bool: return one["do"] == "button" and not one.off).map(func(one: Dictionary) -> String: return one.id)
	if not ids.is_empty():
		_focus_on(ids[posmod(ids.find(focus) + by, ids.size())])


func _move_focus(way: Vector2) -> void:
	var from := button(focus)
	if from.is_empty():
		_step_focus(1)
		return
	var best := ""
	var least := INF
	for one in things:
		if one["do"] != "button" or one.off or one.id == focus:
			continue
		var gap: Vector2 = one.rect.get_center() - from.rect.get_center()
		var along := gap.dot(way)
		if along < 4.0:
			continue
		var cost := along + absf(gap.dot(way.orthogonal())) * 2.0
		if cost < least:
			least = cost
			best = one.id
	if best != "":
		_focus_on(best)


func _focus_on(id: String) -> void:
	focus = id
	focus_moved(id)
	_page.queue_redraw()


## The keys moved to another button. A game may write this.
func focus_moved(_id: String) -> void:
	pass


# ------------------------------------------------------------------ colour

static func _shine(colour: Color) -> float:
	var part := func(v: float) -> float: return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * part.call(colour.r) + 0.7152 * part.call(colour.g) + 0.0722 * part.call(colour.b)


static func contrast(a: Color, b: Color) -> float:
	var x := _shine(a)
	var y := _shine(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## `wish` when it can be read on `under`, else whichever of dark and light can.
func ink_on(under: Color, wish: Variant = null) -> Color:
	if wish is Color and contrast(wish, under) >= 4.6:
		return wish
	var dark := Color("120f1a")
	var light: Color = tint.ink if tint.has("ink") else Color.WHITE
	for one: Color in [light, dark, Color.WHITE]:
		if contrast(one, under) >= 4.6:
			return one
	return Color.WHITE if contrast(Color.WHITE, under) > contrast(Color.BLACK, under) else Color.BLACK


# ----------------------------------------------------------------- a screen

func box(rect: Rect2, fill: Color, edge := Color(0, 0, 0, 0), round_ := 18.0) -> void:
	things.append({"do": "box", "rect": rect, "fill": fill, "edge": edge, "round": round_})


func art(rect: Rect2, draw_it: Callable) -> void:
	things.append({"do": "art", "rect": rect, "draw": draw_it})


func drag(rect: Rect2, act: Callable) -> void:
	things.append({"do": "drag", "rect": rect, "act": act})


func font(bold: bool) -> Font:
	return _bold if bold else ThemeDB.fallback_font


func measure(words: String, width: float, size_: float, bold := false) -> Vector2:
	return font(bold).get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width * u, int(size_ * u)) / u


## The largest size, from `want` down to LEAST, at which `words` fit.
func fit(words: String, room: Vector2, want: float, bold := false) -> float:
	var size_ := want
	while size_ > LEAST:
		var took := measure(words, room.x, size_, bold)
		if took.y <= room.y + 0.6 and took.x <= room.x + 0.6:
			return size_
		size_ = maxf(LEAST, size_ - 1.0)
	return LEAST


## Text in a box. Options: bold, colour, on (what is behind it), align
## ("left", "centre", "right"), top (not centred up and down).
func text(words: String, rect: Rect2, want := 20.0, how := {}) -> Dictionary:
	if words == "":
		return {}
	var bold: bool = how.get("bold", false)
	var on: Color = how.get("on", tint.back)
	var size_ := fit(words, rect.size, want, bold)
	var took := measure(words, rect.size.x, size_, bold)
	var one := {"do": "text", "text": words, "rect": rect, "size": size_, "took": took, "bold": bold, "on": on,
		"colour": ink_on(on, how.get("colour")), "align": how.get("align", "left"), "top": how.get("top", false),
		"fits": took.x <= rect.size.x + 1.0 and took.y <= rect.size.y + 1.0}
	things.append(one)
	return one


## A button. Options: sign, sub (a smaller second line), badge (a number or
## letter in front), key (named when keys are in use), fill, colour, want,
## off, first (has the focus to begin with), repeat, mark ("tick" or "cross"),
## edge, align, wash (0 to 1: how faded it is).
func push(id: String, rect: Rect2, label: String, act: Callable, how := {}) -> Dictionary:
	var fill: Color = how.get("fill", tint.card)
	var one := {"do": "button", "id": id, "rect": rect, "label": label, "act": act, "fill": fill, "off": how.get("off", false),
		"repeat": how.get("repeat", false), "first": how.get("first", false), "sign": how.get("sign", ""), "sub": how.get("sub", ""),
		"badge": how.get("badge", ""), "mark": how.get("mark", ""), "edge": how.get("edge", Color(0, 0, 0, 0)), "align": how.get("align", "centre"),
		"key": how.get("key", ""), "tag": how.get("tag", ""), "count": how.get("count", ""), "ink": ink_on(fill, how.get("colour")), "wash": how.get("wash", 0.0), "round": how.get("round", 16.0)}
	var tight: bool = how.get("tight", false)
	var pad := 5.0 if tight else 12.0
	var left := pad
	var right := pad
	if one.badge != "":
		left = 48.0
	if one.sign != "" and label != "":
		left = 34.0 if tight else 46.0
	if one.mark != "" or one.tag != "":
		right = 42.0
	if one.align == "centre" and left > pad and right == pad and measure(label, 9999, how.get("want", 20.0), true).x < rect.size.x - left * 2.0:
		right = left
	var room := Rect2(rect.position + Vector2(left, 3), rect.size - Vector2(left + right, 6))
	one.fits = true
	one.sign_at = 18.0 if tight else 25.0
	if label != "":
		var sub_h := 0.0
		if one.sub != "":
			one.sub_size = fit(one.sub, Vector2(room.size.x, room.size.y * 0.5), 17.0)
			sub_h = measure(one.sub, room.size.x, one.sub_size).y
		one.room = room
		one.size = fit(label, Vector2(room.size.x, room.size.y - sub_h), how.get("want", 20.0), true)
		var took := measure(label, room.size.x, one.size, true)
		one.fits = took.x <= room.size.x + 1.0 and took.y + sub_h <= room.size.y + 1.0
		one.took = took
		one.sub_h = sub_h
	things.append(one)
	return one


# ------------------------------------------------------------------ drawing

func _px(rect: Rect2) -> Rect2:
	return Rect2(rect.position * u, rect.size * u)


func _panel(ci: CanvasItem, rect: Rect2, fill: Color, round_: float, edge := Color(0, 0, 0, 0), line := 2.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(minf(round_, minf(rect.size.x, rect.size.y) / 2) * u))
	style.corner_detail = 6
	if edge.a > 0.0:
		style.border_color = edge
		style.set_border_width_all(maxi(1, int(line * u)))
	ci.draw_style_box(style, _px(rect))


func write(ci: CanvasItem, words: String, rect: Rect2, size_: float, bold: bool, colour: Color, align: String, height: float) -> void:
	var face := font(bold)
	var px := int(size_ * u)
	var top := rect.position.y + maxf(0.0, (rect.size.y - height) / 2)
	var how := {"left": HORIZONTAL_ALIGNMENT_LEFT, "centre": HORIZONTAL_ALIGNMENT_CENTER, "right": HORIZONTAL_ALIGNMENT_RIGHT}
	ci.draw_multiline_string(face, Vector2(rect.position.x * u, top * u + face.get_ascent(px)), words, how[align], rect.size.x * u, px, -1, colour)


func _draw_page() -> void:
	for one in things:
		match one["do"]:
			"box":
				_panel(_page, one.rect, one.fill, one.round, one.edge)
			"art":
				one.draw.call(_page, _px(one.rect))
			"text":
				write(_page, one.text, one.rect, one.size, one.bold, one.colour, one.align, one.rect.size.y if one.top else one.took.y)
			"button":
				_draw_button(one)


func _draw_button(one: Dictionary) -> void:
	var rect: Rect2 = one.rect
	var fill: Color = one.fill
	var down: bool = _under.get("id", "") == one.id
	var alpha: float = 1.0 - one.wash
	var lip := 4.0
	if not one.off:
		_panel(_page, Rect2(rect.position + Vector2(0, lip), rect.size - Vector2(0, lip)), Color(fill.darkened(0.42), alpha), one.round)
	var face := Rect2(rect.position + Vector2(0, lip if down else 0.0), rect.size - Vector2(0, lip))
	_panel(_page, face, Color(fill, alpha * (0.55 if one.off and one.mark == "" and one.wash == 0.0 else 1.0)), one.round, one.edge, 3.0)
	var ink: Color = Color(one.ink, maxf(0.35, alpha)) if one.wash > 0.0 else one.ink
	var mid := face.get_center()
	if one.label == "" and one.sign != "":
		Pictures.sign_(_page, one.sign, mid * u, minf(face.size.x, face.size.y) * 0.26 * u, ink)
	elif one.sign != "":
		Pictures.sign_(_page, one.sign, Vector2(face.position.x + one.sign_at, mid.y) * u, 11.0 * u, ink)
	if one.badge != "":
		var at := Vector2(face.position.x + 26, mid.y)
		_page.draw_circle(at * u, 15 * u, Color(ink, 0.95 * maxf(0.35, alpha)), true, -1.0, true)
		Pictures.say(_page, one.badge, at * u, 18 * u, ink_on(one.ink, fill))
	if one.tag != "":
		_page.draw_circle(Vector2(face.end.x - 24, mid.y) * u, 15 * u, Pictures.CITRINE, true, -1.0, true)
		Pictures.say(_page, one.tag, Vector2(face.end.x - 24, mid.y) * u, 19 * u, Color("120f1a"))
	elif one.mark != "":
		Pictures.sign_(_page, one.mark, Vector2(face.end.x - 22, mid.y) * u, 11 * u, ink)
	if one.label != "":
		var room := Rect2(Vector2(one.room.position.x, face.position.y), Vector2(one.room.size.x, face.size.y))
		var tall: float = one.took.y + one.sub_h
		var top := room.position.y + (room.size.y - tall) / 2
		write(_page, one.label, Rect2(room.position.x, top, room.size.x, one.took.y), one.size, true, ink, one.align, one.took.y)
		if one.sub != "":
			write(_page, one.sub, Rect2(room.position.x, top + one.took.y, room.size.x, one.sub_h), one.sub_size, false, ink, one.align, one.sub_h)
	if one.count != "":
		var tag := Rect2(face.position.x + 2, face.position.y - 8, 28, 20)
		_panel(_page, tag, Pictures.CITRINE, 6.0)
		Pictures.say(_page, one.count, tag.get_center() * u, 15 * u, Color("120f1a"))
	if one.key != "" and (keyed or wide) and not one.off:
		var tag := Rect2(face.end.x - 24, face.position.y - 7, 22, 20)
		_panel(_page, tag, Color("120f1a"), 5.0, Color(1, 1, 1, 0.5), 1.0)
		Pictures.say(_page, one.key, tag.get_center() * u, 14 * u, Color.WHITE)
	if focus == one.id and (keyed or wide):
		_panel(_page, face.grow(3.5), Color(0, 0, 0, 0), one.round + 3.5, Color.WHITE, 3.0)


## A veil over the night sky and crystals every demo shares, so words stand
## out, with a little of the subject's colour at the top.
func _draw_back() -> void:
	_drawn_back = glow
	_back.draw_rect(Rect2(Vector2.ZERO, size), Color(tint.back, 0.42))
	var top := Color(glow, 0.2)
	var none := Color(glow, 0.0)
	var deep := size.y * 0.4
	_back.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, deep), Vector2(0, deep)]), PackedColorArray([top, top, none, none]))


# --------------------------------------------------------------- small shows

func burst(at: Vector2, colours: Array, many := 26) -> void:
	if calm:
		return
	for i in many:
		_sparks.append({"at": at, "go": Vector2.from_angle(TAU * i / many + randf() * 0.3) * randf_range(90, 260), "left": randf_range(0.5, 1.0),
			"colour": colours[i % colours.size()], "r": randf_range(3, 6), "turn": randf() * TAU})


func pop(words: String, at: Vector2, colour: Color) -> void:
	if words != "":
		_pops.append({"text": words, "at": at, "colour": colour, "left": 1.1})


func _move_live(delta: float) -> void:
	for one: Dictionary in _sparks:
		one.left -= delta
		one.go += Vector2(0, 320) * delta
		one.at += one.go * delta
		one.turn += delta * 5.0
	for one: Dictionary in _pops:
		one.left -= delta
		if not calm:
			one.at.y -= 34.0 * delta
	if not _sparks.is_empty() or not _pops.is_empty():
		_sparks = _sparks.filter(func(one: Dictionary) -> bool: return one.left > 0.0)
		_pops = _pops.filter(func(one: Dictionary) -> bool: return one.left > 0.0)
		_live.queue_redraw()


## Whether the live layer has to be drawn again this frame.
func _live_moves() -> bool:
	return not _sparks.is_empty() or not _pops.is_empty()


func _draw_live(ci: CanvasItem) -> void:
	for one: Dictionary in _sparks:
		var points := PackedVector2Array()
		for i in 4:
			points.append((one.at + Vector2.from_angle(one.turn + i * PI / 2) * one.r * (1.0 if i % 2 == 0 else 0.55)) * u)
		ci.draw_colored_polygon(points, Color(one.colour, minf(1.0, one.left * 2.5)))
	for one: Dictionary in _pops:
		var wide_ := measure(one.text, 9999, 24, true)
		var spot := Rect2(one.at - wide_ / 2, wide_)
		spot.position.x = clampf(spot.position.x, 8, maxf(8, L.x - wide_.x - 8))
		_panel(ci, spot.grow_individual(10, 0, 10, 0), Color("120f1a", 0.85 * minf(1.0, one.left * 3.0)), 12.0)
		write(ci, one.text, spot, 24, true, Color(one.colour, minf(1.0, one.left * 3.0)), "centre", wide_.y)
