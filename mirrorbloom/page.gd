extends Control
## The page: the paper, the buttons round it and the sheets of choices over
## it. Painting is sheet.gd's, a stroke's shape ribbon.gd's, a picture is plain
## data (see picture.gd), and what a project asks for is judged by goals.gd.

const Sheet := preload("sheet.gd")
const Kit := preload("kit.gd")
const Picture := preload("picture.gd")
const Goals := preload("goals.gd")

const PART := "mirrorbloom"
const VERSION := 1
const FRAMES := 12
const UNDO_MOST := 100
const WIDTHS := [0.5, 1.0, 2.2]
const WIDTH_WORDS := ["thin", "middling", "bold"]
## A brush is measured in pixels of a page 720 high, as it always was.
const PIXEL := 1000.0 / 324.0
## The most points every picture may take together, so that a save fits.
const KEPT_MOST := 40000

var picture: Dictionary

var _kit := Kit.new()
var _tint := {}
var _sheet: Control
var _brushes: Array = []
var _palettes: Array = []
var _papers: Array = []
var _dials: Array = []
var _dials_first := {}
var _list: Array = []            # the projects
var _frames: Array = []
var _slot := 0
var _work := {}                  # by project, its picture
var _done := {}
var _project := {}
var _was_in := ""
var _start: Dictionary
var _brush := 0
var _width := 1
var _colour := 0
var _palette := 0
var _wedge := 0
var _guide := true
var _calm := false
var _bare := false               # the buttons are put away
var _undone: Array = []
var _redo: Array = []
var _watched := false
var _told := false
var _removed := {}
var _may_save := true
var _page := ""
var _paper_now: Control          # the open page
var _face: Control
var _status: Label
var _buttons := {}
var _said := ""
var _say_until := 0.0
var _clock := 0.0
var _thumbs: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours", {})
	for key in ["back", "guide", "ink", "button"]:
		_tint[key] = Color(str(colours.get(key, "4a3c96")))
	_kit.ink = _tint.ink
	_kit.button = _tint.button
	_kit.back = _tint.back.darkened(0.25)
	_brushes = Variations.rule("brushes", [])
	if _brushes.is_empty():
		_brushes = [{"name": "Plain"}]
	_palettes = [{"name": "First", "colours": Variations.rule("palette", ["f0ecfa"])}] + (Variations.rule("palettes", []) as Array)
	_papers = [str(colours.get("back", "17141f"))] + (Variations.rule("papers", []) as Array)
	_dials = Variations.rule("dials", [])
	for dial: Dictionary in _dials:
		_dials_first[dial.key] = float(Variations.rule(dial.key, dial.low))
	_list = Variations.rule("projects", [])
	_pick_brush(str(Variations.rule("brush.first", "")))
	_load()
	Variations.save_part(PART, _saved)
	_open(_frames[_slot])
	_page = "start"
	resized.connect(_build)
	_build.call_deferred()


# --- Saving --------------------------------------------------------------------

func _blank(named: String) -> Dictionary:
	return Picture.fresh(_papers[0], _dials_first, named)


func _names_of_brushes() -> Array:
	return _brushes.map(func(brush: Dictionary) -> String: return str(brush.get("name", "Brush")))


func _saved() -> Dictionary:
	var work := {}
	for id: String in _work:
		work[id] = Picture.pack(_work[id])
	return {"version": VERSION, "slot": _slot, "work": work, "done": _done.keys(), "project": _project.get("id", ""),
		"frames": _frames.map(func(one: Variant) -> Variant: return Picture.pack(one) if one != null else null),
		"tools": {"brush": _brushes[_brush].get("name", ""), "width": _width, "palette": _palette, "colour": _colour, "wedge": _wedge, "guide": _guide, "calm": _calm}}


func _load() -> void:
	_frames.resize(FRAMES)
	var from: Variant = Variations.loaded(PART)
	if from is Dictionary and _whole(from.get("version"), 1) > VERSION:
		_may_save = false
		from = null
	if from is Dictionary:
		var kept: Variant = from.get("frames")
		if kept is Array:
			for i in mini(FRAMES, kept.size()):
				_frames[i] = Picture.unpack(kept[i], _blank("Picture %d" % (i + 1)), _names_of_brushes(), _dials, _most())
		_slot = clampi(_whole(from.get("slot"), 0), 0, FRAMES - 1)
		for one: Dictionary in _list:
			if from.get("done") is Array and one.id in from.done:
				_done[one.id] = true
			if from.get("work") is Dictionary:
				var made: Variant = Picture.unpack(from.work.get(one.id), _blank(one.name), _names_of_brushes(), _dials, _most())
				if made != null:
					_work[one.id] = made
		if from.get("project") is String and _work.has(from.project):
			_was_in = from.project
		var tools: Variant = from.get("tools")
		if tools is Dictionary:
			_pick_brush(str(tools.get("brush", "")))
			_width = clampi(_whole(tools.get("width"), 1), 0, WIDTHS.size() - 1)
			_palette = clampi(_whole(tools.get("palette"), 0), 0, _palettes.size() - 1)
			_colour = clampi(_whole(tools.get("colour"), 0), 0, _shades().size() - 1)
			_wedge = maxi(0, _whole(tools.get("wedge"), 0)) % maxi(1, _steps().size())
			_guide = not (tools.get("guide") is bool and not tools.guide)
			_calm = tools.get("calm") is bool and tools.calm
	_set_calm()
	if _frames[_slot] == null:
		_slot = 0
		for i in FRAMES:
			if _frames[i] != null:
				_slot = i
				break
	if _frames[_slot] == null:
		_frames[_slot] = _blank("First picture")


func _whole(value: Variant, other: int) -> int:
	return int(value) if (value is int or value is float) and is_finite(value) else other


func _keep() -> void:
	if _project.is_empty():
		_frames[_slot] = picture
	else:
		_work[_project.id] = picture
	if _may_save:
		Variations.checkpoint(str(_project.get("name", picture.name)))


func _most() -> int:
	return int(Variations.rule("points.most", 6000))


## How many points are left: on this page, and in the save.
func _room() -> int:
	var total := 0
	for one: Variant in _frames + _work.values():
		if one != null and not is_same(one, picture):
			total += Picture.weight(one)
	var here := Picture.weight(picture)
	return mini(_most() - here, KEPT_MOST - total - here)


# --- The picture ---------------------------------------------------------------

func _open(what: Dictionary) -> void:
	if _sheet != null:
		_sheet.finish()
	picture = what
	_undone.clear()
	_redo.clear()
	_watched = false
	_say_until = 0.0
	_apply()


func _apply() -> void:
	for dial: Dictionary in _dials:
		var value: float = picture.dials.get(dial.key, _dials_first[dial.key])
		if not is_equal_approx(float(Variations.rule(dial.key, dial.low)), value):
			Variations.set_rule(dial.key, value)
	if _sheet != null:
		_sheet.show_picture(picture)
		_ready_brush()


## What an undo goes back to. Strokes never change, so this is only a list.
func _as_it_is() -> Dictionary:
	return {"paper": picture.paper, "dials": picture.dials.duplicate(), "strokes": picture.strokes.duplicate()}


func _change(act: Callable) -> void:
	if _sheet != null:
		_sheet.finish()
	var was := _as_it_is()
	act.call()
	_undone.append(was)
	if _undone.size() > UNDO_MOST:
		_undone.pop_front()
	_redo.clear()
	_after()


func _after() -> void:
	_keep()
	_apply()
	_judge()
	_refresh()


func _on_painted(stroke: Dictionary) -> void:
	_change(func() -> void: picture.strokes.append(stroke))
	Variations.emit_event("stroke.drawn", {"points": stroke.points.size(), "strokes": picture.strokes.size()})


func _on_full() -> void:
	say("This page is full. Undo a stroke, or start another in the Gallery." if _most() - Picture.weight(picture) < 12 else "The gallery is full. Take a picture down to make room.", 6.0)


## Undo while a finger still paints gives that stroke up, and nothing else.
func _step_back(from: Array, to: Array) -> void:
	if _sheet.painting():
		_sheet.drop_pen()
		say("That stroke is gone.")
		return
	if from.is_empty():
		return
	to.append(_as_it_is())
	picture.merge(from.pop_back(), true)
	_after()


func _shades() -> Array:
	return _palettes[_palette].colours


func _steps() -> Array:
	var steps: Array = Variations.rule("mirrors", [8])
	return steps if not steps.is_empty() else [1]


func _wedges() -> int:
	return clampi(int(_steps()[_wedge % _steps().size()]), 1, 48)


func _pick_brush(called: String) -> void:
	var at := _names_of_brushes().find(called)
	if at >= 0:
		_brush = at


func _ready_brush() -> void:
	var brush: Dictionary = _brushes[_brush]
	_sheet.wedges = _wedges()
	_sheet.flip = bool(Variations.rule("flip", true))
	_sheet.guide = _guide
	_sheet.room = _room()
	_sheet.next = {"brush": str(brush.get("name", "Brush")), "colour": "paper" if brush.get("paper", false) else str(_shades()[_colour % _shades().size()]),
		"wide": float(Variations.rule("brush.width", 6.0)) * PIXEL * WIDTHS[_width]}
	_sheet.ghost = _ghost()
	_sheet.redraw()


# --- Projects ------------------------------------------------------------------

func _open_project(one: Dictionary, again := false) -> void:
	if _sheet != null:
		_sheet.finish()
	_project = one
	_start = _blank(one.name)
	if again or not _work.has(one.id):
		_work[one.id] = _start.duplicate(true)
	var at := _steps().find(_steps().filter(func(step: Variant) -> bool: return int(step) == int(one.get("mirrors", 0))).front() if _steps().any(func(step: Variant) -> bool: return int(step) == int(one.get("mirrors", 0))) else null)
	if at >= 0:
		_wedge = at
	_pick_brush(str(one.get("brush", _brushes[0].get("name", ""))))
	_width = 1
	_open(_work[one.id])
	_told = _all_met()
	_keep()
	_go("goals")


func _leave_project() -> void:
	if _sheet != null:
		_sheet.finish()
	_project = {}
	_open(_frames[_slot])
	_keep()
	_go("")


func _met(goal: Dictionary) -> bool:
	return Goals.met(goal, picture, _start, _watched)


func _all_met() -> bool:
	return _project.goals.all(_met)


func _rest_met() -> bool:
	return _project.goals.all(func(goal: Dictionary) -> bool: return goal.kind == "watch" or _met(goal))


func _judge() -> void:
	if _project.is_empty():
		return
	if _watched and not _rest_met():
		_watched = false
	if not _told and _all_met():
		_told = true
		_done[_project.id] = true
		_keep()
		Variations.emit_event("project.done", {"id": _project.id})
		_go("finish")


## The dotted line of the first goal that still wants one.
func _ghost() -> Array:
	if _project.is_empty():
		return []
	for goal: Dictionary in _project.goals:
		if goal.kind == "follow" and not _met(goal):
			_sheet.ghost_wedges = int(goal.mirrors)
			var out: Array = []
			for i in range(1, goal.line.size()):
				var from := Vector2(goal.line[i - 1][0], goal.line[i - 1][1])
				var to := Vector2(goal.line[i][0], goal.line[i][1])
				var parts := maxi(1, int(from.distance_to(to) / 22.0))
				for k in parts:
					out.append(from.lerp(to, k / float(parts)))
			return out
	return []


func _on_replayed() -> void:
	_refresh()
	if not _project.is_empty() and _rest_met():
		_watched = true
		_judge()
		_refresh()


# --- The screen ----------------------------------------------------------------

func say(text: String, long := 4.0) -> void:
	_said = text
	_say_until = _clock + long
	_refresh_line()


func _build() -> void:
	if size.x < 2 or size.y < 2:
		return
	if _sheet != null:
		_sheet.finish()
	if _face != null:
		_face.hide()
		_face.queue_free()
	_kit.fit(size, Vector2(get_window().size))
	var unit: float = _kit.unit
	_face = Control.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.theme = _kit.theme
	add_child(_face)
	var back := ColorRect.new()
	back.color = _kit.back
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.add_child(back)

	var edge := 6 * unit
	var tall := size.y > size.x
	var lines := _deck_lines(tall)
	var side: float
	var deck: Rect2
	if _bare:
		side = minf(size.x, size.y)
	elif tall:
		side = minf(size.x - edge * 2, size.y - edge * 3 - 24 * unit - lines.size() * 48 * unit)
	else:
		side = minf(size.y - edge * 2, size.x - edge * 3 - 200 * unit)
	_sheet = Sheet.new()
	_sheet.kit = _kit
	_sheet.brushes = _brushes
	_sheet.guide_colour = _tint.guide
	_sheet.size = Vector2.ONE * side
	_sheet.painted.connect(_on_painted)
	_sheet.full.connect(_on_full)
	_sheet.replayed.connect(_on_replayed)
	_face.add_child(_sheet)
	_buttons.clear()
	_status = null
	if _bare:
		_sheet.position = ((size - _sheet.size) / 2).floor()
		_sheet.may_paint = false
		var again: Button = _kit.press("Buttons", _tapped.bind("bare"), 80)
		again.focus_mode = Control.FOCUS_NONE
		again.position = Vector2(size.x - 86 * unit, size.y - 50 * unit)
		again.modulate.a = 0.6
		_face.add_child(again)
		_buttons["bare"] = again
		_apply()
		_sheet.guide = false
		_sheet.ghost = []
		_sheet.redraw()
		_show_page()
		return
	_status = _kit.words("", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if tall:
		_status.position = Vector2(edge, 4 * unit)
		_status.size = Vector2(size.x - edge * 2, 22 * unit)
		_sheet.position = Vector2((size.x - side) / 2, edge + 24 * unit)
		deck = Rect2(edge, _sheet.position.y + side + edge, size.x - edge * 2, 0)
		deck.size.y = minf(size.y - deck.position.y - edge, lines.size() * 58 * unit)
	else:
		_sheet.position = Vector2(edge, (size.y - side) / 2)
		deck = Rect2(_sheet.position.x + side + edge, edge, 0, 0)
		deck.size.x = minf(size.x - deck.position.x - edge, 330 * unit)
		# In the middle of what is left, so a wide screen isn't lopsided.
		deck.position.x += (size.x - deck.position.x - edge - deck.size.x) * 0.5
		_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_status.max_lines_visible = 2
		_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_status.position = deck.position
		_status.size = Vector2(deck.size.x, 40 * unit)
		deck.position.y += 42 * unit
		deck.size.y = minf(size.y - deck.position.y - edge, lines.size() * 58 * unit)
	_face.add_child(_status)
	var high := (deck.size.y - (lines.size() - 1) * 4 * unit) / lines.size()
	for i in lines.size():
		var x := deck.position.x
		var each: float = (deck.size.x - (lines[i].size() - 1) * 4 * unit) / lines[i].size()
		for key: String in lines[i]:
			var made: Button = _kit.press("", _tapped.bind(key))
			made.focus_mode = Control.FOCUS_NONE
			made.clip_text = true
			made.custom_minimum_size = Vector2.ZERO
			made.position = Vector2(x, deck.position.y + i * (high + 4 * unit))
			made.size = Vector2(each, high)
			made.add_theme_font_size_override("font_size", roundi((14 if each >= 76 * unit else 12) * unit))
			x += each + 4 * unit
			_face.add_child(made)
			_buttons[key] = made
	_apply()
	_show_page()
	_refresh()


func _deck_lines(tall: bool) -> Array:
	var swatches: Array = []
	for i in _shades().size():
		swatches.append("c%d" % i)
	var out: Array = []
	var most := 8 if tall else 6
	while not swatches.is_empty():
		out.append(swatches.slice(0, most))
		swatches = swatches.slice(most)
	out.append_array([["brush", "width"], ["mirrors", "colours"], ["undo", "redo", "clear"], ["projects", "gallery"], ["watch", "bare", "more"]])
	if not _project.is_empty():
		out.append(["goals"])
	return out


func _refresh() -> void:
	if _buttons.is_empty() or _bare:
		return
	var words := {
		"brush": "Brush: %s" % _brushes[_brush].get("name", "Brush"), "width": "Width: %s" % WIDTH_WORDS[_width],
		"mirrors": "Mirrors: %d" % _wedges(), "colours": "Colours", "undo": "Undo", "redo": "Redo", "clear": "Clear",
		"projects": "Projects", "gallery": "Gallery", "watch": "Stop" if _sheet.replaying() else "Watch", "bare": "Just look", "more": "More", "goals": "Goals",
	}
	for key: String in _buttons:
		if words.has(key):
			_buttons[key].text = words[key]
	_buttons.undo.disabled = _undone.is_empty() and not _sheet.painting()
	_buttons.redo.disabled = _redo.is_empty()
	_buttons.clear.disabled = picture.strokes.is_empty()
	_buttons.watch.disabled = picture.strokes.is_empty()
	for i in _shades().size():
		var shade := Color(str(_shades()[i]))
		var plate: StyleBoxFlat = _kit.plate(shade)
		if i == _colour:
			# The chosen one is marked by its shape too: a frame and a dot.
			plate.border_color = _tint.ink
			plate.set_border_width_all(roundi(3 * _kit.unit))
		var swatch: Button = _buttons["c%d" % i]
		swatch.text = "●" if i == _colour else ""
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			swatch.add_theme_color_override(state, Color.BLACK if shade.get_luminance() > 0.5 else Color.WHITE)
		for state in ["normal", "hover", "pressed"]:
			swatch.add_theme_stylebox_override(state, plate)
	_refresh_line()


func _refresh_line() -> void:
	if _status == null:
		return
	if _clock < _say_until:
		_status.text = _said
	elif not _project.is_empty():
		var left: Array = _project.goals.filter(func(goal: Dictionary) -> bool: return not _met(goal))
		_status.text = "%s: done" % _project.name if left.is_empty() else "%d to go: %s" % [left.size(), left[0].say]
	elif picture.strokes.is_empty():
		_status.text = "Drag a finger on the page to paint"
	else:
		_status.text = picture.name + ("" if _may_save else "  (not saved: made by a newer version)")


func _process(delta: float) -> void:
	var was := _clock < _say_until
	_clock += delta
	if was and _clock >= _say_until:
		_refresh_line()
	# One small picture a frame, so a full gallery opens at once.
	if not _thumbs.is_empty():
		var one: Array = _thumbs.pop_front()
		if is_instance_valid(one[0]):
			one[0].show_picture(one[1])


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and _sheet != null:
		_sheet.finish()


func _tapped(key: String) -> void:
	if key.length() == 2 and key[0] == "c" and key[1].is_valid_int():
		_colour = int(key[1])
		if _brushes[_brush].get("paper", false):
			say("The %s paints with the paper, not a colour." % _brushes[_brush].name)
	else:
		match key:
			"width": _width = (_width + 1) % WIDTHS.size()
			"mirrors": _wedge = (_wedge + 1) % _steps().size()
			"undo": _step_back(_undone, _redo)
			"redo": _step_back(_redo, _undone)
			"clear": _clear()
			"watch": _watch()
			"bare":
				_bare = not _bare
				_build()
				return
			"brush" when _brushes.size() == 1:
				say("This game has one brush. Width changes it.")
			_: _go(key)
	_ready_brush()
	_refresh()


func _clear() -> void:
	if picture.strokes.is_empty() and not _sheet.painting():
		return
	_sheet.drop_pen()
	_change(func() -> void: picture.strokes = [])
	say("A clean page. Undo brings the picture back.")
	Variations.emit_event("page.cleared", {})


func _watch() -> void:
	if _sheet.replaying():
		_sheet.stop_replay()
	elif _calm:
		# No movement asked for: seeing it whole counts.
		_on_replayed()
		say("Less movement is on, so the picture stays still.")
	else:
		_sheet.replay()


func _set_calm() -> void:
	# A brush's shader can listen for this rule, and hold still.
	Variations.set_rule("motion.calm", _calm)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if _page != "":
		if event.keycode == KEY_ESCAPE:
			_go("")
			get_viewport().set_input_as_handled()
		return
	if _bare:
		_tapped("bare")
		get_viewport().set_input_as_handled()
		return
	if event.keycode >= KEY_1 and event.keycode < KEY_1 + mini(9, _shades().size()):
		_tapped("c%d" % (event.keycode - KEY_1))
	else:
		match event.keycode:
			KEY_M: _tapped("mirrors")
			KEY_B:
				_sheet.finish()
				_brush = (_brush + 1) % _brushes.size()
				_ready_brush()
				_refresh()
			KEY_W: _tapped("width")
			KEY_Z: _tapped("redo" if event.shift_pressed else "undo")
			KEY_Y: _tapped("redo")
			KEY_C: _tapped("clear")
			KEY_P: _tapped("watch")
			KEY_L: _tapped("bare")
			KEY_G: _go("goals" if not _project.is_empty() else "projects")
			KEY_ESCAPE: _go("more")
			_: return
	get_viewport().set_input_as_handled()


# --- Pages ---------------------------------------------------------------------

func _go(page: String) -> void:
	var was := _page
	_page = page
	if _face == null:
		return
	if _sheet != null:
		_sheet.finish()
	if page == "" and was != "":
		_build()
	else:
		_show_page()


func _show_page() -> void:
	_thumbs.clear()
	# Not freed at once: the button that led here may be one of its own.
	if is_instance_valid(_paper_now):
		_paper_now.hide()
		_paper_now.queue_free()
	_paper_now = null
	match _page:
		"start": _page_start()
		"brush": _page_brush()
		"colours": _page_colours()
		"projects": _page_projects()
		"goals": _page_goals()
		"finish": _page_finish()
		"gallery": _page_gallery()
		"dials": _page_dials()
		"more": _page_more()
		"help": _page_help()


func _paper(title: String) -> VBoxContainer:
	var list: VBoxContainer = _kit.page(_face, title, _go.bind(""))
	_paper_now = _face.get_child(-1)
	return list


func _thumb(of: Dictionary, wide := 110.0) -> Control:
	var made := Sheet.new()
	made.brushes = _brushes
	made.guide = false
	made.may_paint = false
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.custom_minimum_size = Vector2.ONE * wide * _kit.unit
	made.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_thumbs.append([made, of])
	return made


func _page_start() -> void:
	var list := _paper(str(Variations.rule("title", "Mirrorbloom")))
	list.add_child(_kit.words(str(Variations.rule("title.line", "")), 16))
	list.add_child(_kit.press("Carry on with %s" % _frames[_slot].name if Variations.has_save() and _may_save else "Start painting", _leave_project, 220))
	for one: Dictionary in _list:
		if one.id == _was_in:
			list.add_child(_kit.press("Carry on with the project %s" % one.name, _open_project.bind(one), 220))
	list.add_child(_kit.press("Projects: %d of %d done" % [_done.size(), _list.size()], _go.bind("projects"), 220))
	list.add_child(_kit.press("How it works", _go.bind("help"), 220))
	list.add_child(_kit.words("There is no score and no wrong picture.", 13, true))
	if not _may_save:
		list.add_child(_kit.words("This slot was saved by a newer version of the game. You can paint, but nothing will be kept, so that save stays safe.", 14))


func _page_brush() -> void:
	var list := _paper("Brush")
	for i in _brushes.size():
		var brush: Dictionary = _brushes[i]
		var row := HBoxContainer.new()
		var pick: Button = _kit.press(str(brush.get("name", "Brush")), func() -> void:
			_brush = i
			_go(""), 120)
		pick.disabled = i == _brush
		row.add_child(pick)
		# A stroke of each, on a strip of the paper.
		var sample := _thumb({"name": "", "paper": picture.paper, "dials": {}, "strokes": [_sample(brush)]}, 44)
		sample.custom_minimum_size = Vector2(150, 44) * _kit.unit
		row.add_child(sample)
		row.add_child(_kit.words(str(brush.get("about", "")), 13, true))
		list.add_child(row)


func _sample(brush: Dictionary) -> Dictionary:
	# The strip is as high as the page is wide, so this runs well past it.
	var points := PackedVector2Array()
	for i in 13:
		points.append(Vector2(-2600 + i * 433, sin(i * 0.9) * 420))
	if brush.get("fill", false):
		points = PackedVector2Array([Vector2(-1500, 700), Vector2(-700, -700), Vector2(900, -500), Vector2(1700, 600), Vector2(200, 300)])
	return {"brush": str(brush.get("name", "Brush")), "colour": "888888" if brush.get("paper", false) else str(_shades()[_colour % _shades().size()]), "wide": 260.0, "wedges": 1, "flip": false, "points": points}


func _page_colours() -> void:
	var list := _paper("Colours")
	for i in _palettes.size():
		var row := HBoxContainer.new()
		var pick: Button = _kit.press(str(_palettes[i].name), func() -> void:
			_palette = i
			_colour = mini(_colour, _shades().size() - 1)
			_go(""), 100)
		pick.disabled = i == _palette
		row.add_child(pick)
		for shade: String in _palettes[i].colours:
			var patch := ColorRect.new()
			patch.color = Color(shade)
			patch.custom_minimum_size = Vector2(30, 44) * _kit.unit
			patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(patch)
		list.add_child(row)
	list.add_child(_kit.words("Paper", 16))
	var sheets: Array = []
	for i in _papers.size():
		var paper: String = _papers[i]
		var pick: Button = _kit.press("In use" if paper == picture.paper else "", func() -> void:
			if paper != picture.paper:
				_change(func() -> void: picture.paper = paper)
			if _page != "finish":
				_go("colours"), 70)
		var plate: StyleBoxFlat = _kit.plate(Color(paper))
		plate.border_color = Color(_tint.ink, 0.6)
		plate.set_border_width_all(maxi(1, roundi(1.5 * _kit.unit)))
		for state in ["normal", "hover", "pressed"]:
			pick.add_theme_stylebox_override(state, plate)
		pick.add_theme_color_override("font_color", Color.BLACK if Color(paper).get_luminance() > 0.5 else Color.WHITE)
		sheets.append(pick)
	list.add_child(_kit.line(sheets))
	list.add_child(_kit.words("The paper can change at any time. What the Rubber painted changes with it.", 13, true))


func _page_projects() -> void:
	var list := _paper("Projects")
	list.add_child(_kit.words("Each is a few minutes, in any order. A project has a page of its own, so your gallery is left alone.", 14, true))
	if not _project.is_empty():
		list.add_child(_kit.press("Leave %s, back to my own picture" % _project.name, _leave_project, 220))
	for one: Dictionary in _list:
		var text: String = one.name + ("   (done)" if _done.has(one.id) else "   (begun)" if _work.has(one.id) and not _work[one.id].strokes.is_empty() else "")
		list.add_child(_kit.press(text, _open_project.bind(one), 220))
		list.add_child(_kit.words(one.about, 13, true))


func _page_goals() -> void:
	if _project.is_empty():
		_page_projects()
		return
	var list := _paper(_project.name)
	list.add_child(_kit.words(_project.about, 16))
	for goal: Dictionary in _project.goals:
		var state := "Done" if _met(goal) else "To do"
		list.add_child(_kit.words("%s:  %s" % [state, goal.say], 15, state == "Done"))
	list.add_child(_kit.press("Begin" if picture.strokes.is_empty() else "Carry on", _go.bind(""), 220))
	list.add_child(_kit.line([_kit.press("Start it again", _open_project.bind(_project, true), 120), _kit.press("Leave it", _leave_project, 90)]))


func _page_finish() -> void:
	var list := _paper(_project.name)
	list.add_child(_thumb(picture, 150))
	list.add_child(_kit.words("Done. %d of %d projects." % [_done.size(), _list.size()], 18))
	var next := {}
	for one: Dictionary in _list:
		if next.is_empty() and not _done.has(one.id):
			next = one
	if not next.is_empty():
		list.add_child(_kit.press("Next: %s" % next.name, _open_project.bind(next), 220))
	else:
		list.add_child(_kit.words("That was the last one. Everything here is yours to play with now.", 15))
	list.add_child(_kit.press("Hang it in my gallery", _hang, 220))
	list.add_child(_kit.press("Keep painting on this", _go.bind(""), 220))
	list.add_child(_kit.press("All projects", _go.bind("projects"), 220))


## Move a project's picture to the gallery. The project then starts clean.
func _hang() -> void:
	var free := _frames.find(null)
	if free < 0:
		_go("")
		say("The gallery is full. Take a picture down first.")
		return
	_frames[free] = picture
	_frames[free].name = _project.name if not _project.name in _names() else Picture.a_name(_names())
	_work.erase(_project.id)
	_slot = free
	var named: String = picture.name
	_leave_project()
	say("In your gallery as %s." % named)


func _names() -> Array:
	return _frames.filter(func(one: Variant) -> bool: return one != null).map(func(one: Dictionary) -> String: return one.name)


func _page_gallery() -> void:
	var list := _paper("Gallery")
	var kept := 0
	for one: Variant in _frames + _work.values():
		if one != null:
			kept += Picture.weight(one)
	list.add_child(_kit.words("Your pictures save themselves. %d of %d frames used, and %d%% of the room." % [FRAMES - _frames.count(null), FRAMES, ceili(kept * 100.0 / KEPT_MOST)], 14, true))
	if not _project.is_empty():
		list.add_child(_kit.press("Hang this project's picture here", _hang, 220))
	if _frames.has(null):
		list.add_child(_kit.press("A new page", func() -> void:
			_slot = _frames.find(null)
			_frames[_slot] = _blank(Picture.a_name(_names()))
			_leave_project(), 220))
	if not _removed.is_empty() and _frames.has(null):
		list.add_child(_kit.press("Put %s back" % _removed.name, func() -> void:
			_frames[_frames.find(null)] = _removed
			_removed = {}
			_keep()
			_go("gallery"), 220))
	for i in FRAMES:
		if _frames[i] == null:
			continue
		var one: Dictionary = _frames[i]
		var open: bool = _project.is_empty() and i == _slot
		var row := HBoxContainer.new()
		row.add_child(_thumb(one))
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_child(_kit.words("%s%s" % [one.name, "   (open)" if open else ""], 16))
		var acts: Array = []
		if not open:
			acts.append(_kit.press("Open", func() -> void:
				_slot = i
				_leave_project(), 60))
		acts.append(_kit.press("New name", func() -> void:
			one.name = Picture.a_name(_names())
			_keep()
			_go("gallery"), 80))
		acts.append(_kit.press("Copy", func() -> void:
			var free := _frames.find(null)
			if free < 0 or kept + Picture.weight(one) > KEPT_MOST:
				_go("")
				say("There is no room for a copy. Take a picture down first.")
				return
			_frames[free] = one.duplicate(true)
			_frames[free].name = Picture.a_name(_names())
			_keep()
			_go("gallery"), 60))
		if not open:
			acts.append(_kit.press("Take down", func() -> void:
				_removed = one
				_frames[i] = null
				if i == _slot:
					_slot = 0
					for k in FRAMES:
						if _frames[k] != null:
							_slot = k
							break
					if _frames[_slot] == null:
						_frames[_slot] = _blank("First picture")
				_keep()
				_go("gallery"), 86))
		side.add_child(_kit.line(acts))
		row.add_child(side)
		list.add_child(row)


func _page_dials() -> void:
	var list := _paper("Dials")
	for dial: Dictionary in _dials:
		var value: float = picture.dials.get(dial.key, _dials_first[dial.key])
		list.add_child(_kit.words("%s: %s" % [dial.name, str(snappedf(value, 0.001))], 18))
		list.add_child(_kit.words(str(dial.get("about", "")), 13, true))
		var turn := func(by: int) -> void:
			var values: Array = dial.stops
			var at := 0
			for i in values.size():
				if absf(values[i] - value) < absf(values[at] - value):
					at = i
			_change(func() -> void: picture.dials[dial.key] = float(values[clampi(at + by, 0, values.size() - 1)]))
			if _page != "finish":
				_go("dials")
		list.add_child(_kit.line([_kit.press("Less", turn.bind(-1), 90), _kit.press("More", turn.bind(1), 90)]))
	list.add_child(_kit.words("This picture:", 14, true))
	list.add_child(_thumb(picture, 200))


func _page_more() -> void:
	var list := _paper("More")
	if not _dials.is_empty():
		list.add_child(_kit.press("Dials: %s" % ", ".join(_dials.map(func(dial: Dictionary) -> String: return str(dial.name).to_lower())), _go.bind("dials"), 220))
	list.add_child(_kit.press("Hide the mirror lines" if _guide else "Show the mirror lines", func() -> void:
		_guide = not _guide
		_keep()
		_go(""), 220))
	list.add_child(_kit.press("Less movement: %s" % ("on" if _calm else "off"), func() -> void:
		_calm = not _calm
		_set_calm()
		_keep()
		_go("more"), 220))
	list.add_child(_kit.press("How it works", _go.bind("help"), 220))


func _page_help() -> void:
	var list := _paper("How it works")
	for text: String in Variations.rule("help", []):
		list.add_child(_kit.words(text, 15))
