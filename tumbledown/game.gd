extends Node
## The Tumbledown screen: the board, the words and buttons around it, and
## cards for the title, the puzzle list and each result. Sizes are in dp, so
## a phone shows the same as a desk. The board sits in its own canvas layer,
## and only that layer moves when the screen turns or resizes, so taps always
## land on what they show and nothing in the physics moves.
##
## Keys: R tries again, H shows the hint, Esc opens the puzzle list, Tab or
## the arrows pick a pink part and Space or Enter taps it.

const World := preload("res://layers/tumbledown/world.gd")
const SAVE_VERSION := 2
const GUARD := 0.35
const RESULT_GUARD := 0.7
const START_GUARD := 0.3
const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")
const AQUA := Color("2ee6c5")
const RUBY := Color("e3386b")

var campaigns: Array = []
var progress := {}          # campaign id -> {"best": {"3": taps, ...}}
var campaign_id := ""
var level_index := 0
var can_save := true
var notice := ""
var notice_kind := ""       # "", "newer" or "broken"
var u := 1.0
var world: Node2D
var board_layer: CanvasLayer
var ui: Control
var title_label: Label
var info_label: Label
var hint_label: Label
var bar: BoxContainer
var list_button: Button
var hint_button: Button
var retry_button: Button
var cover: ColorRect
var card_panel: PanelContainer
var card_scroll: ScrollContainer
var card_box: VBoxContainer
var card_title: Label
var card_body: Label
var card_grid: GridContainer
var card_buttons: VBoxContainer
var card_kind := ""
var frame := Rect2()
var hint_on := false
var picked := -1            # the pink part picked with the keys
var _guard := 0.0
var _board_guard := 0.0
var _press_ok := false
var _press_at := Vector2.ZERO
var _size := Vector2.ZERO
var _rules := {}


func _ready() -> void:
	campaigns = Variations.rule("campaigns", [])
	_rules = {"marble.size": Variations.rule("marble.size", 22.0), "marble.bounce": Variations.rule("marble.bounce", 0.2), "colours": Variations.rule("colours", {})}
	campaign_id = str(Variations.rule("campaign.first", campaigns[0].id if not campaigns.is_empty() else ""))
	board_layer = CanvasLayer.new()
	board_layer.layer = 1
	add_child(board_layer)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	_build()
	_load()
	get_viewport().size_changed.connect(_fit)
	_start_level()
	_fit()
	_title()
	Variations.emit_event("world.ready", {"game": self})


# --- Campaigns and progress ----------------------------------------------------

func campaign() -> Dictionary:
	for c in campaigns:
		if str(c.id) == campaign_id:
			return c
	return campaigns[0]


func levels() -> Array:
	return campaign().get("levels", [])


func level() -> Dictionary:
	var all := levels()
	return all[clampi(level_index, 0, all.size() - 1)]


func best(id: String, i: int) -> int:
	return int(progress.get(id, {}).get("best", {}).get(str(i + 1), -1))


func solved_count(id: String) -> int:
	return progress.get(id, {}).get("best", {}).size()


func par_count(id: String) -> int:
	var n := 0
	for c in campaigns:
		if str(c.id) == id:
			for i in c.levels.size():
				var b := best(id, i)
				if b >= 0 and b <= int(c.levels[i].get("par", 99)):
					n += 1
	return n


## A puzzle is open once one of the two before it is solved, so one that
## won't come out never blocks the rest.
func is_open(id: String, i: int) -> bool:
	return i == 0 or best(id, i - 1) >= 0 or (i >= 2 and best(id, i - 2) >= 0)


# --- Saving ------------------------------------------------------------------

func save_value() -> Variant:
	if not can_save:
		return null
	return {"version": SAVE_VERSION, "campaign": campaign_id, "level": level_index, "progress": progress}


func _load() -> void:
	var saved: Variant = Variations.loaded("tumbledown", null)
	if saved == null:
		return
	if saved is Dictionary and int(saved.get("version", 0)) > SAVE_VERSION:
		can_save = false
		notice_kind = "newer"
		notice = "This save was made by a newer Tumbledown. Update the game to carry on. You can still play, but nothing will be saved, so the save stays as it is."
		return
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION and saved.get("progress") is Dictionary:
		for id in saved.progress:
			var entry: Variant = saved.progress[id]
			if entry is Dictionary and entry.get("best") is Dictionary:
				var kept := {}
				for k in entry.best:
					kept[str(k)] = int(entry.best[k])
				progress[str(id)] = {"best": kept}
		for c in campaigns:
			if str(c.id) == str(saved.get("campaign", "")):
				campaign_id = str(c.id)
				level_index = clampi(int(saved.get("level", 0)), 0, c.levels.size() - 1)
		return
	can_save = false
	notice_kind = "broken"
	notice = "This save couldn't be read. It won't be written over unless you choose Start fresh."


func _save() -> void:
	if can_save:
		Variations.checkpoint("%s %d: %s" % [campaign().name, level_index + 1, level().get("name", "")])


# --- Building ----------------------------------------------------------------

func _style(colour: Color, border: Color, radius: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = border
	box.set_border_width_all(maxi(2, int(u)))
	box.set_corner_radius_all(int(radius))
	box.content_margin_left = 8.0 * u
	box.content_margin_right = 8.0 * u
	box.content_margin_top = 4.0 * u
	box.content_margin_bottom = 4.0 * u
	return box


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	b.set_meta("tone", "plain")
	_style_button(b)
	return b


func _style_button(b: Button) -> void:
	var r := 10.0 * u
	var fill := Color("2c2447")
	var edge := AMETHYST
	match str(b.get_meta("tone", "plain")):
		"solved":
			edge = AQUA
		"par":
			fill = Color("5a4512")
			edge = CITRINE
		"main":
			fill = Color("4a2a8f")
			edge = CITRINE
	b.add_theme_stylebox_override("normal", _style(fill, edge, r))
	b.add_theme_stylebox_override("hover", _style(fill.lightened(0.12), CITRINE, r))
	b.add_theme_stylebox_override("pressed", _style(fill.lightened(0.22), CITRINE, r))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), CITRINE, r))
	b.add_theme_stylebox_override("disabled", _style(Color("1d1830"), Color("3a3258"), r))
	for name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(name, PEARL)
	b.add_theme_color_override("font_disabled_color", Color(PEARL, 0.35))
	b.add_theme_font_size_override("font_size", int(18.0 * u))
	b.custom_minimum_size = Vector2(56.0 * u, 52.0 * u)


func _label(size_dp: float, colour: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("dp", size_dp)
	l.add_theme_color_override("font_color", colour)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build() -> void:
	title_label = _label(21.0, PEARL)
	ui.add_child(title_label)
	info_label = _label(17.0, Color(PEARL, 0.85))
	ui.add_child(info_label)
	hint_label = _label(17.0, CITRINE)
	ui.add_child(hint_label)
	bar = BoxContainer.new()
	ui.add_child(bar)
	list_button = _button("Puzzles", _list)
	hint_button = _button("Hint", _toggle_hint)
	retry_button = _button("Try again", _retry)
	for b in [list_button, hint_button, retry_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
	cover = ColorRect.new()
	cover.color = Color(INK, 0.82)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.visible = false
	ui.add_child(cover)
	card_panel = PanelContainer.new()
	cover.add_child(card_panel)
	card_scroll = ScrollContainer.new()
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_panel.add_child(card_scroll)
	card_box = VBoxContainer.new()
	card_scroll.add_child(card_box)
	card_title = _label(26.0, CITRINE)
	card_box.add_child(card_title)
	card_body = _label(18.0, PEARL)
	card_box.add_child(card_body)
	card_grid = GridContainer.new()
	card_box.add_child(card_grid)
	card_buttons = VBoxContainer.new()
	card_box.add_child(card_buttons)


## dp: how many of the screen's units make one density-independent pixel.
func units() -> float:
	var screen := get_viewport().get_visible_rect().size
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(get_window().size) / maxf(1.0, density)
	return clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0


func portrait() -> bool:
	return _size.y > _size.x


## Lays everything out for the screen as it is now: on a tall screen the
## words go above the board and the buttons below it, in reach of a thumb;
## on a wide one they stand in a column beside the board.
func _fit() -> void:
	_size = get_viewport().get_visible_rect().size
	u = units()
	var m := 12.0 * u
	for l in [title_label, info_label, hint_label, card_title, card_body]:
		l.add_theme_font_size_override("font_size", int(float(l.get_meta("dp")) * u))
	for b in [list_button, hint_button, retry_button] + card_buttons.get_children() + card_grid.get_children():
		_style_button(b)
	bar.add_theme_constant_override("separation", int(8.0 * u))
	card_box.add_theme_constant_override("separation", int(12.0 * u))
	card_buttons.add_theme_constant_override("separation", int(10.0 * u))
	card_grid.add_theme_constant_override("h_separation", int(8.0 * u))
	card_grid.add_theme_constant_override("v_separation", int(8.0 * u))
	var panel_box := _style(Color("1d1830"), CITRINE, 16.0 * u)
	panel_box.content_margin_left = 20.0 * u
	panel_box.content_margin_right = 20.0 * u
	panel_box.content_margin_top = 16.0 * u
	panel_box.content_margin_bottom = 16.0 * u
	card_panel.add_theme_stylebox_override("panel", panel_box)
	if portrait() or _size.x < 560.0 * u:
		bar.vertical = false
		var width := _size.x - 2.0 * m
		for l in [title_label, info_label, hint_label]:
			l.custom_minimum_size = Vector2(width, 0)
			l.size = Vector2(width, 0)
		title_label.position = Vector2(m, m)
		info_label.position = Vector2(m, title_label.position.y + title_label.get_combined_minimum_size().y + 2.0 * u)
		var top := info_label.position.y + info_label.get_combined_minimum_size().y + 8.0 * u
		bar.size = Vector2(width, 52.0 * u)
		bar.position = Vector2(m, _size.y - m - bar.size.y)
		var hint_h := hint_label.get_combined_minimum_size().y if hint_label.text != "" else 0.0
		hint_label.position = Vector2(m, bar.position.y - 8.0 * u - hint_h)
		frame = Rect2(m * 0.5, top, _size.x - m, hint_label.position.y - 8.0 * u - top)
	else:
		bar.vertical = true
		var side := clampf(_size.x * 0.3, 220.0 * u, 320.0 * u)
		var x := _size.x - side - m
		for l in [title_label, info_label, hint_label]:
			l.custom_minimum_size = Vector2(side, 0)
			l.size = Vector2(side, 0)
		title_label.position = Vector2(x, m)
		info_label.position = Vector2(x, title_label.position.y + title_label.get_combined_minimum_size().y + 4.0 * u)
		hint_label.position = Vector2(x, info_label.position.y + info_label.get_combined_minimum_size().y + 10.0 * u)
		bar.add_theme_constant_override("separation", int(8.0 * u))
		var bar_h := 3.0 * 52.0 * u + 16.0 * u
		bar.size = Vector2(side, bar_h)
		bar.position = Vector2(x, _size.y - m - bar_h)
		frame = Rect2(m * 0.5, m * 0.5, x - m, _size.y - m)
	_place_board()
	_place_card()
	_place_card.call_deferred()


## Fits the board into the frame by moving its canvas layer.
func _place_board() -> void:
	if world == null:
		return
	var fit := minf(frame.size.x / world.size.x, frame.size.y / world.size.y)
	fit = maxf(fit, 0.05)
	var offset: Vector2 = frame.position + (frame.size - world.size * fit) / 2.0
	board_layer.transform = Transform2D(0.0, Vector2(fit, fit), 0.0, offset)


func _place_card() -> void:
	var m := 12.0 * u
	var width := minf(_size.x - 2.0 * m, 560.0 * u)
	var inner := width - 40.0 * u
	card_panel.custom_minimum_size = Vector2(width, 0)
	for l in [card_title, card_body]:
		l.custom_minimum_size = Vector2(inner, 0)
	for b in card_buttons.get_children():
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(inner, 52.0 * u)
	var cell := 64.0 * u
	card_grid.columns = maxi(1, int((inner + 8.0 * u) / (cell + 8.0 * u)))
	for b in card_grid.get_children():
		b.custom_minimum_size = Vector2(cell, cell)
	var want := card_box.get_combined_minimum_size().y + 32.0 * u
	var tall := minf(want, _size.y - 2.0 * m)
	card_scroll.custom_minimum_size = Vector2(inner, tall - 32.0 * u)
	card_panel.size = Vector2(width, tall)
	card_panel.position = Vector2((_size.x - width) / 2.0, (_size.y - tall) / 2.0)


# --- Playing -----------------------------------------------------------------

func _start_level() -> void:
	if world:
		# Out of the tree now, so its bodies leave the physics space before
		# the next step and can't knock into the new puzzle's.
		board_layer.remove_child(world)
		world.queue_free()
	world = World.new()
	board_layer.add_child(world)
	world.setup(level(), _rules)
	world.tapped.connect(func(taps: int) -> void:
		_show()
		Variations.emit_event("block.removed", {"taps": taps}))
	world.solved.connect(_on_solved)
	world.lost.connect(_on_lost)
	hint_on = false
	picked = -1
	_board_guard = START_GUARD
	_press_ok = false
	_show()
	_place_board()
	Variations.emit_event("level.started", {"campaign": campaign_id, "level": level_index + 1})


func _show() -> void:
	var lv := level()
	title_label.text = "%d. %s" % [level_index + 1, lv.get("name", "")]
	var par := int(lv.get("par", 0))
	var line := "%s · %d of %d · Taps %d" % [campaign().name, level_index + 1, levels().size(), world.taps if world else 0]
	if par > 0:
		line += " · Fewest %d" % par
	var b := best(campaign_id, level_index)
	if b >= 0:
		line += " · Best %d" % b
	info_label.text = line
	hint_label.text = str(lv.get("hint", "")) if hint_on else ""
	hint_button.text = "Hide hint" if hint_on else "Hint"
	_fit()


func _toggle_hint() -> void:
	if card_kind != "":
		return
	hint_on = not hint_on
	_show()


func _retry() -> void:
	if card_kind != "" and card_kind not in ["lost", "solved"]:
		return
	_close_card()
	_start_level()


func _next() -> void:
	_close_card()
	if level_index + 1 < levels().size():
		level_index += 1
		_start_level()
		_save()
	else:
		_list()


func _on_solved(taps: int) -> void:
	var lv := level()
	var key := str(level_index + 1)
	var first := best(campaign_id, level_index) < 0
	if not progress.has(campaign_id):
		progress[campaign_id] = {"best": {}}
	var before := best(campaign_id, level_index)
	if before < 0 or taps < before:
		progress[campaign_id].best[key] = taps
	_save()
	Variations.emit_event("level.solved", {"campaign": campaign_id, "level": level_index + 1, "taps": taps})
	var par := int(lv.get("par", 0))
	var body := "%d %s." % [taps, "tap" if taps == 1 else "taps"]
	if par > 0 and taps <= par:
		body += " That's the fewest it can be done in."
	elif par > 0:
		body += " It can be done in %d: try again for the fewest?" % par
	var all_done := solved_count(campaign_id) == levels().size()
	if all_done and first:
		body += "\n\nThat's every %s puzzle solved, %d of %d in the fewest taps." % [campaign().name, par_count(campaign_id), levels().size()]
	var buttons := []
	if level_index + 1 < levels().size():
		buttons.append(["Next puzzle", _next, "main"])
	buttons.append(["Try again", _retry])
	buttons.append(["Puzzles", _list])
	_card("solved", "Solved!", body, buttons, RESULT_GUARD)
	_show()


func _on_lost(_reason: String) -> void:
	Variations.emit_event("marble.lost", {})
	var buttons := [["Try again", _retry, "main"]]
	if not hint_on:
		buttons.append(["Try again with the hint", func() -> void:
			_retry()
			hint_on = true
			_show()])
	buttons.append(["Puzzles", _list])
	_card("lost", "A marble fell off the board", "Nothing is lost: the puzzle starts again as it was.", buttons, GUARD)


# --- Cards -------------------------------------------------------------------

## A card over everything. Its buttons wait a moment before they take a
## press, so a tap meant for the board never lands on them.
func _card(kind: String, title: String, body: String, buttons: Array, wait := GUARD, grid := []) -> void:
	card_kind = kind
	cover.visible = true
	card_title.text = title
	card_body.text = body
	card_body.visible = body != ""
	for holder in [card_buttons, card_grid]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	for entry in grid:
		var b := _button(str(entry[0]), entry[1])
		b.set_meta("tone", entry[2])
		b.disabled = not entry[3]
		b.set_meta("open", entry[3])
		card_grid.add_child(b)
	card_grid.visible = not grid.is_empty()
	for entry in buttons:
		var b := _button(str(entry[0]), entry[1])
		if entry.size() > 2:
			b.set_meta("tone", entry[2])
		b.disabled = true
		card_buttons.add_child(b)
	for b in card_grid.get_children():
		b.disabled = true
	_guard = wait
	card_scroll.scroll_vertical = 0
	_fit()
	Variations.emit_event("card.shown", {"kind": kind})


func _close_card() -> void:
	card_kind = ""
	cover.visible = false
	_board_guard = maxf(_board_guard, START_GUARD)
	_press_ok = false


func _title() -> void:
	var name := str(Variations.rule("title", "Tumbledown"))
	var body := "Tap the pink parts to take them away or turn them, and get every marble into a cup. Each puzzle can be done in a set number of taps: see if you can match it."
	var buttons := []
	if notice != "":
		body = notice + "\n\n" + body
	if notice_kind == "broken":
		buttons.append(["Start fresh", func() -> void:
			can_save = true
			notice = ""
			notice_kind = ""
			progress = {}
			level_index = 0
			_close_card()
			_start_level()
			_save(), "main"])
	var started := solved_count(campaign_id) > 0 or level_index > 0
	buttons.append([("Carry on: %s %d" % [campaign().name, level_index + 1]) if started else ("Play %s" % campaign().name), func() -> void:
		_close_card()
		_start_level(), "main" if notice_kind != "broken" else "plain"])
	buttons.append(["Choose a puzzle", _list])
	_card("title", name, body, buttons)


func _list() -> void:
	var c := campaign()
	var grid := []
	for i in c.levels.size():
		var b := best(str(c.id), i)
		var tone := "plain"
		if b >= 0:
			tone = "par" if b <= int(c.levels[i].get("par", 99)) else "solved"
		var index: int = i
		grid.append([str(i + 1), func() -> void:
			level_index = index
			_close_card()
			_start_level()
			_save(), tone, is_open(str(c.id), i)])
	var buttons := []
	for other in campaigns:
		if str(other.id) != campaign_id:
			var id := str(other.id)
			buttons.append(["%s puzzles (%d of %d solved)" % [other.name, solved_count(id), other.levels.size()], func() -> void:
				campaign_id = id
				level_index = 0
				for i in other.levels.size():
					if best(id, i) < 0 and is_open(id, i):
						level_index = i
						break
				_list()])
	buttons.append(["Back to the puzzle", func() -> void:
		_close_card()
		# After switching campaigns, the board still shows the old one.
		if world == null or world.level != level():
			_start_level()])
	var body := "%d of %d solved, %d in the fewest taps. Gold: the fewest taps. Green edge: solved. Grey: solve one of the two before it to open it." % [solved_count(str(c.id)), c.levels.size(), par_count(str(c.id))]
	_card("list", "%s puzzles" % c.name, body, buttons, GUARD, grid)


# --- Each frame and input ----------------------------------------------------

func _process(delta: float) -> void:
	if get_viewport().get_visible_rect().size != _size:
		_fit()
	if _guard > 0.0:
		_guard = maxf(0.0, _guard - delta)
		if _guard == 0.0:
			for b in card_buttons.get_children():
				b.disabled = false
			for b in card_grid.get_children():
				b.disabled = not bool(b.get_meta("open", true))
			if card_buttons.get_child_count() > 0:
				card_buttons.get_child(0).grab_focus()
	if card_kind == "":
		_board_guard = maxf(0.0, _board_guard - delta)
		# A nudge when nothing has moved for a while and it isn't solved.
		if world and world.state == "play" and world.taps > 0 and world.is_quiet(4.0):
			info_label.text = "Stuck? Tap Try again, or see the hint."
		if world:
			world.picked = picked


## Which pink part a tap at a screen point means, or -1.
func part_at_screen(point: Vector2) -> int:
	if world == null or not frame.has_point(point):
		return -1
	var xf := board_layer.transform
	var scale := xf.get_scale().x
	var local := xf.affine_inverse() * point
	# Fingers are wide: a tap counts within 10 dp of a part, and failing
	# that the nearest part within 28 dp.
	return world.part_at(local, 10.0 * u / scale, 28.0 * u / scale)


func tap_screen(point: Vector2) -> bool:
	var i := part_at_screen(point)
	if i < 0:
		return false
	return world.tap(i)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if card_kind != "":
			return
		if event.pressed:
			_press_ok = _board_guard == 0.0
			_press_at = event.position
		elif _press_ok:
			_press_ok = false
			if event.position.distance_to(_press_at) < 14.0 * u:
				tap_screen(_press_at)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if card_kind != "":
			if key == KEY_ESCAPE and card_kind == "list":
				_close_card()
				get_viewport().set_input_as_handled()
			return
		var parts: Array[int] = world.tappables() if world else []
		match key:
			KEY_R:
				_retry()
			KEY_H:
				_toggle_hint()
			KEY_ESCAPE:
				_list()
			KEY_TAB, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP:
				if parts.is_empty():
					return
				var step := -1 if key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and event.shift_pressed) else 1
				var at := parts.find(picked)
				picked = parts[posmod((at if at >= 0 else (-1 if step > 0 else 0)) + step, parts.size())]
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if picked in parts and _board_guard == 0.0:
					world.tap(picked)
					if not picked in world.tappables():
						picked = -1
			_:
				return
		get_viewport().set_input_as_handled()
