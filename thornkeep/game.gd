extends Node
## The Thornkeep screen: a camera that follows the hero, the hearts and keys,
## thumb controls on a phone, and cards for the title, the keeps, a fall, a
## cleared keep and a pause. Sizes are in dp, so a phone shows the same as a
## desk. Each keep is a checkpoint: a fall starts that keep again, and the
## save keeps every keep reached.
##
## Keys: WASD or the arrows walk, Space or J swings, Esc pauses, R starts the
## keep again. On a phone, drag anywhere on the left to walk and tap the right
## (or the round button) to swing.

const World := preload("res://layers/thornkeep/world.gd")
const SAVE_VERSION := 2
const GUARD := 0.35
const RESULT_GUARD := 0.7
const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")
const AQUA := Color("2ee6c5")
const RUBY := Color("e3386b")
const TILE_DP := 44.0          # a tile is never smaller than this on screen

var campaigns: Array = []
var campaign_id := ""
var keep_index := 0
var floor_index := 0            # floors of the keep behind you: each is a checkpoint
var keep_gems := 0              # gems from the floors behind you
var keep_time := 0.0
var hud_gems_before := 0        # what the HUD counts, fixed when a floor starts
var hud_gems_all := 0
var reached := {}               # campaign id -> the furthest keep reached (index)
var best := {}                  # campaign id -> {"3": {"gems": n, "time": s}}
var gentle := false
var classic := false
var can_save := true
var notice := ""
var u := 1.0
var touch := false
var world: Node2D
var view: Node2D
var ui: Control
var pause_button: Button
var cover: ColorRect
var card_panel: PanelContainer
var card_outer: VBoxContainer
var card_scroll: ScrollContainer
var card_box: VBoxContainer
var card_title: Label
var card_body: Label
var card_buttons: VBoxContainer
var card_kind := ""
var note := ""
var note_time := 0.0
var banner := ""
var banner_time := 0.0
var field := Rect2()
var zoom := 1.0
var camera := Vector2.ZERO
var stick_touch := -1
var stick_from := Vector2.ZERO
var stick := Vector2.ZERO
var swing_centre := Vector2.ZERO
var swing_radius := 0.0
var _guard := 0.0
var _play_guard := 0.0
var _need_release := false
var _press_ok := false
var _size := Vector2.ZERO
var _rules := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	campaigns = Variations.rule("campaigns", [])
	campaign_id = str(Variations.rule("campaign.first", campaigns[0].id if not campaigns.is_empty() else ""))
	touch = DisplayServer.get_name() in ["Android", "iOS"]
	var world_layer := CanvasLayer.new()
	world_layer.layer = 1
	add_child(world_layer)
	view = Node2D.new()
	world_layer.add_child(view)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_hud)
	ui_layer.add_child(ui)
	_build()
	_load()
	_fit()
	_title()
	Variations.emit_event("world.ready", {"game": self})


# --- Campaigns, progress and saves -------------------------------------------

func campaign() -> Dictionary:
	for c in campaigns:
		if str(c.id) == campaign_id:
			return c
	return campaigns[0] if not campaigns.is_empty() else {"id": "", "name": "", "keeps": []}


## The first keep, as it was: a child's own `map.rows` if it set one.
func classic_rows() -> Array:
	var own: Variant = Variations.rule("map.rows", null)
	if own is Array and not (own as Array).is_empty():
		return own
	return Variations.rule("classic.rows", [])


func keeps() -> Array:
	return campaign().get("keeps", [])


func keep() -> Dictionary:
	if classic:
		return {"name": "The first keep", "rows": classic_rows(), "treasure": true}
	var all := keeps()
	return all[clampi(keep_index, 0, all.size() - 1)] if not all.is_empty() else {}


## A keep's floors: its own "floors", or its "rows" as the only one.
func floors_of(k: Dictionary) -> Array:
	if k.get("floors") is Array and not (k.floors as Array).is_empty():
		return k.floors
	return [{"rows": k.get("rows", [])}]


func floors() -> Array:
	return floors_of(keep())


func gems_in(k: Dictionary) -> int:
	var n := 0
	for f in floors_of(k):
		n += str(f.get("rows", [])).count("$")
	return n


func furthest(id: String) -> int:
	return int(reached.get(id, 0))


func save_value() -> Variant:
	if not can_save:
		return null
	return {"version": SAVE_VERSION, "campaign": campaign_id, "keep": keep_index, "floor": floor_index, "keep_gems": keep_gems, "keep_time": keep_time, "reached": reached, "best": best, "gentle": gentle}


func _load() -> void:
	var saved: Variant = Variations.loaded("thornkeep", null)
	if saved == null:
		return
	if saved is Dictionary and int(saved.get("version", 0)) > SAVE_VERSION:
		can_save = false
		notice = "This save was made by a newer Thornkeep. Update the game to carry on. You can still play, but nothing will be saved, so the save stays as it is."
		return
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION and saved.get("reached") is Dictionary:
		for id in saved.reached:
			reached[str(id)] = int(saved.reached[id])
		if saved.get("best") is Dictionary:
			for id in saved.best:
				if saved.best[id] is Dictionary:
					best[str(id)] = saved.best[id].duplicate(true)
		gentle = bool(saved.get("gentle", false))
		for c in campaigns:
			if str(c.id) == str(saved.get("campaign", "")):
				campaign_id = str(c.id)
				keep_index = clampi(int(saved.get("keep", 0)), 0, c.keeps.size() - 1)
				floor_index = clampi(int(saved.get("floor", 0)), 0, floors().size() - 1)
				keep_gems = int(saved.get("keep_gems", 0)) if floor_index > 0 else 0
				keep_time = float(saved.get("keep_time", 0.0)) if floor_index > 0 else 0.0
		return
	can_save = false
	notice = "This save couldn't be read. It won't be written over unless you choose Start fresh."


func _save() -> void:
	if can_save and not classic:
		var where := "%s %d: %s" % [campaign().name, keep_index + 1, keep().get("name", "")]
		if floors().size() > 1:
			where += ", floor %d" % (floor_index + 1)
		Variations.checkpoint(where)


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


func _button(text: String, on_press: Callable, tone := "plain") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	b.set_meta("tone", tone)
	_style_button(b)
	return b


func _style_button(b: Button) -> void:
	var r := 10.0 * u
	var fill := Color("2c2447")
	var edge := AMETHYST
	if str(b.get_meta("tone", "plain")) == "main":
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
	pause_button = _button("Pause", _pause)
	ui.add_child(pause_button)
	cover = ColorRect.new()
	cover.color = Color(INK, 0.8)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.visible = false
	ui.add_child(cover)
	card_panel = PanelContainer.new()
	cover.add_child(card_panel)
	card_outer = VBoxContainer.new()
	card_panel.add_child(card_outer)
	card_scroll = ScrollContainer.new()
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_outer.add_child(card_scroll)
	card_box = VBoxContainer.new()
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.add_child(card_box)
	card_title = _label(26.0, CITRINE)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(card_title)
	card_body = _label(18.0, PEARL)
	card_box.add_child(card_body)
	card_buttons = VBoxContainer.new()
	card_outer.add_child(card_buttons)


## dp: how many of the screen's units make one density-independent pixel.
func units() -> float:
	var win := Vector2(get_window().size)
	if win.x <= 0.0:
		return 1.0
	var density := maxf(1.0, DisplayServer.screen_get_scale())
	return maxf(0.5, get_viewport().get_visible_rect().size.x / (win.x / density))


func _fit() -> void:
	_size = get_viewport().get_visible_rect().size
	u = units()
	var m := 12.0 * u
	for l in [card_title, card_body]:
		l.add_theme_font_size_override("font_size", ceili(float(l.get_meta("dp")) * u))
	for b in [pause_button] + card_buttons.get_children():
		_style_button(b)
	pause_button.custom_minimum_size = Vector2(88.0 * u, 48.0 * u)
	pause_button.size = pause_button.custom_minimum_size
	pause_button.position = Vector2(_size.x - m - pause_button.size.x, m)
	card_outer.add_theme_constant_override("separation", int(12.0 * u))
	card_box.add_theme_constant_override("separation", int(10.0 * u))
	card_buttons.add_theme_constant_override("separation", int(10.0 * u))
	var panel_box := _style(Color("1d1830"), CITRINE, 16.0 * u)
	panel_box.content_margin_left = 20.0 * u
	panel_box.content_margin_right = 20.0 * u
	panel_box.content_margin_top = 16.0 * u
	panel_box.content_margin_bottom = 16.0 * u
	card_panel.add_theme_stylebox_override("panel", panel_box)
	# The field is everything under the top bar. On a phone the thumbs cover
	# the bottom, so the camera keeps the hero a little above the middle.
	var top := m + 48.0 * u + 8.0 * u
	field = Rect2(0, top, _size.x, _size.y - top)
	swing_radius = 46.0 * u
	swing_centre = Vector2(_size.x - m - swing_radius - 12.0 * u, _size.y - m - swing_radius - 20.0 * u)
	_place_card()
	_place_card.call_deferred()
	_camera(true)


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
	var room := _size.y - 2.0 * m - 32.0 * u
	var buttons_tall := card_buttons.get_combined_minimum_size().y
	var pin := buttons_tall + 12.0 * u <= room * 0.6
	var holder := card_outer if pin else card_box
	if card_buttons.get_parent() != holder:
		card_buttons.get_parent().remove_child(card_buttons)
		holder.add_child(card_buttons)
	var words := card_box.get_combined_minimum_size().y
	var below := buttons_tall + 12.0 * u if pin else 0.0
	var scroll_tall := minf(words, room - below)
	card_scroll.custom_minimum_size = Vector2(inner, scroll_tall)
	var tall := scroll_tall + below + 32.0 * u
	card_panel.size = Vector2(width, tall)
	card_panel.position = Vector2((_size.x - width) / 2.0, (_size.y - tall) / 2.0)


## The camera: the whole keep if it fits with tiles big enough, otherwise
## tiles of TILE_DP following the hero, held inside the keep's walls.
func _camera(snap := false) -> void:
	if world == null:
		return
	var map: Vector2 = world.map_size
	var fit := minf(field.size.x / map.x, field.size.y / map.y)
	zoom = maxf(fit, TILE_DP * u / World.TILE)
	var shown := field.size / zoom
	var want: Vector2 = world.hero
	if touch:
		want.y += shown.y * 0.1
	# Lean toward the nearest creature that's awake, so a charge or a throw
	# can be seen coming, but never so far that the hero leaves the middle half.
	var near := Vector2.ZERO
	var best_d := 8.0 * World.TILE
	for foe in world.foes:
		var d: float = foe.at.distance_to(world.hero)
		if foe.state != "sleep" and d < best_d:
			best_d = d
			near = foe.at - world.hero
	if near != Vector2.ZERO:
		var lean := near * 0.5
		want += Vector2(clampf(lean.x, -shown.x * 0.25, shown.x * 0.25), clampf(lean.y, -shown.y * 0.25, shown.y * 0.25))
	for axis in 2:
		if map[axis] <= shown[axis]:
			want[axis] = map[axis] / 2.0
		else:
			want[axis] = clampf(want[axis], shown[axis] / 2.0, map[axis] - shown[axis] / 2.0)
	camera = want if snap else camera.lerp(want, 0.18)
	view.transform = Transform2D(0.0, Vector2(zoom, zoom), 0.0, field.get_center() - camera * zoom)


## Where a point of the keep shows on the screen.
func to_screen(point: Vector2) -> Vector2:
	return view.transform * point


# --- Playing ---------------------------------------------------------------

## Starts the keep from its first floor.
func _start_keep() -> void:
	_start_floor(0)


## Starts a floor of the keep. `hearts` carries what the hero had when the
## stairs brought them down; a fresh start or a retry has them all.
func _start_floor(which: int, hearts := -1) -> void:
	if world:
		world.get_parent().remove_child(world)
		world.queue_free()
	floor_index = clampi(which, 0, floors().size() - 1)
	if floor_index == 0:
		keep_gems = 0
		keep_time = 0.0
	var plan: Dictionary = floors()[floor_index]
	hud_gems_before = keep_gems
	hud_gems_all = gems_in(keep())
	world = World.new()
	# The game itself runs while the tree is paused (its cards must work),
	# but the keep stops: nothing moves while the game is paused from outside.
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	var rules := _rules_now()
	world.setup({"name": keep().get("name", ""), "rows": plan.get("rows", []), "treasure": keep().get("treasure", false)}, rules)
	if hearts > 0:
		world.hearts = mini(hearts, world.most_hearts)
	view.add_child(world)
	world.hurt.connect(func(_h: int) -> void: ui.queue_redraw())
	world.said.connect(_say)
	world.fell.connect(_on_fell)
	world.cleared.connect(_on_cleared)
	note = ""
	note_time = 0.0
	banner = keep().get("name", "") if classic else "%s %d · %s" % [campaign().name, keep_index + 1, keep().get("name", "")]
	if floors().size() > 1:
		banner += " · floor %d of %d" % [floor_index + 1, floors().size()]
	banner_time = 3.0
	var about := str(plan.get("about", keep().get("about", "") if floor_index == 0 else ""))
	if about != "":
		_say(about, 6.0)
	if hearts <= 0:
		_play_guard = GUARD
		_need_release = true
	stick_touch = -1
	stick = Vector2.ZERO
	_camera(true)
	if not classic:
		reached[campaign_id] = maxi(furthest(campaign_id), keep_index)
		_save()
	Variations.emit_event("keep.started", {"campaign": campaign_id, "keep": keep_index + 1, "floor": floor_index + 1, "classic": classic})


func _rules_now() -> Dictionary:
	var r := {}
	for name in ["tiles", "colours", "hero.hearts", "hero.speed", "blade.reach", "creature.hp", "creature.speed", "brute.hp"]:
		var v: Variant = Variations.rule(name, null)
		if v != null:
			r[name] = v
	if classic:
		r["hero.hearts"] = 4
	r["gentle"] = gentle
	return r


func _say(text: String, seconds := 3.0) -> void:
	note = text
	note_time = seconds


func _on_fell() -> void:
	Variations.emit_event("hero.fell", {"campaign": campaign_id, "keep": keep_index + 1})
	var body := "Each keep is a fresh start: try it again with full hearts. Everything you reached before it is kept."
	if floors().size() > 1:
		body = "You start this floor again with full hearts. The floors above stay behind you."
	if not gentle:
		body += "\n\nGentle mode gives you twice the hearts and slower creatures, if you'd like it."
	var again := "Try this floor again" if floors().size() > 1 else "Try this keep again"
	var buttons := [[again, _retry, "main"]]
	if not gentle:
		buttons.append(["Try again in gentle mode", func() -> void:
			gentle = true
			_save()
			_retry()])
	buttons.append(["Title", _title])
	_card("fell", "You fell in %s" % keep().get("name", "the keep"), body, buttons, RESULT_GUARD)


func _on_cleared() -> void:
	var time: float = world.time
	if classic:
		Variations.emit_event("treasure.found", {})
		_card("cleared", "The first keep, as it was", "The treasure of Thornkeep, in %d seconds. The keeps proper are waiting." % int(time),
			[["Play the keeps", func() -> void:
				classic = false
				_close_card()
				_start_keep(), "main"], ["Title", _title]], RESULT_GUARD)
		return
	if floor_index + 1 < floors().size():
		# Down the stairs to the next floor, hearts and all: a checkpoint.
		keep_gems += world.gems
		keep_time += world.time
		Variations.emit_event("floor.cleared", {"campaign": campaign_id, "keep": keep_index + 1, "floor": floor_index + 1, "time": world.time, "hearts": world.hearts})
		_start_floor.call_deferred(floor_index + 1, world.hearts)
		return
	time += keep_time
	var key := str(keep_index + 1)
	var mine: Dictionary = best.get(campaign_id, {})
	var before: Dictionary = mine.get(key, {})
	var gems: int = world.gems + keep_gems
	var gems_total := gems_in(keep())
	mine[key] = {"gems": maxi(gems, int(before.get("gems", 0))), "time": minf(time, float(before.get("time", 1e9)))}
	best[campaign_id] = mine
	var last := keep_index + 1 >= keeps().size()
	reached[campaign_id] = maxi(furthest(campaign_id), mini(keep_index + 1, keeps().size() - 1))
	Variations.emit_event("keep.cleared", {"campaign": campaign_id, "keep": keep_index + 1, "gems": gems, "time": time})
	var body := "Gems %d of %d · %d:%02d" % [gems, gems_total, int(time) / 60, int(time) % 60]
	if gems < gems_total:
		body += "\n\nSome gems are still in there, if you want to go back for them."
	var buttons := []
	floor_index = 0
	keep_gems = 0
	keep_time = 0.0
	if last:
		Variations.emit_event("treasure.found", {})
		var all := 0
		var most := 0
		for k in keeps().size():
			all += int(mine.get(str(k + 1), {}).get("gems", 0))
		for k in keeps():
			most += gems_in(k)
		body = "%s is yours. Gems found: %d of %d.\n\n%s" % [campaign().name, all, most, body]
		buttons.append(["Keeps", _list, "main"])
	else:
		keep_index += 1
		buttons.append(["Next keep", func() -> void:
			_close_card()
			_start_keep(), "main"])
		buttons.append(["Play this keep again", func() -> void:
			keep_index -= 1
			_restart_keep()])
	buttons.append(["Title", _title])
	_save()
	_card("cleared", "%s cleared" % keeps()[keep_index - (0 if last else 1)].get("name", ""), body, buttons, RESULT_GUARD)


## Tries the floor you're on again, with full hearts.
func _retry() -> void:
	_close_card()
	_start_floor(floor_index)


func _restart_keep() -> void:
	_close_card()
	_start_keep()


func _pause() -> void:
	if card_kind != "" or world == null:
		return
	var buttons := [["Carry on", _close_card, "main"], ["Start this keep again", _restart_keep]]
	buttons.append(["Gentle mode: %s" % ("on" if gentle else "off"), func() -> void:
		gentle = not gentle
		_save()
		_retry()])
	buttons.append(["Title", _title])
	_card("pause", "Paused", "%s\n\nGentle mode starts the keep again with twice the hearts and slower creatures." % banner, buttons)


func _title() -> void:
	var buttons := []
	var c := campaign()
	if furthest(campaign_id) > 0 or keep_index > 0 or floor_index > 0:
		var where := "Carry on: %s %d" % [c.name, keep_index + 1]
		if floor_index > 0:
			where += ", floor %d" % (floor_index + 1)
		buttons.append([where, func() -> void:
			classic = false
			_close_card()
			_start_floor(floor_index), "main"])
	else:
		buttons.append(["Play %s" % c.name, func() -> void:
			classic = false
			keep_index = 0
			_close_card()
			_start_keep(), "main"])
	buttons.append(["Choose a keep", _list])
	buttons.append(["Gentle mode: %s" % ("on" if gentle else "off"), func() -> void:
		gentle = not gentle
		_save()
		_title()])
	if not classic_rows().is_empty():
		buttons.append(["The first keep, as it was", func() -> void:
			classic = true
			_close_card()
			_start_keep()])
	if notice != "" and not can_save and notice.contains("couldn't"):
		buttons.append(["Start fresh", func() -> void:
			can_save = true
			notice = ""
			reached = {}
			best = {}
			keep_index = 0
			floor_index = 0
			Variations.checkpoint("A fresh start")
			_title()])
	var body := str(c.get("about", ""))
	if notice != "":
		body = notice + "\n\n" + body
	_card("title", str(Variations.rule("title", "Thornkeep")), body, buttons)


func _list() -> void:
	var buttons := []
	var c := campaign()
	var mine: Dictionary = best.get(campaign_id, {})
	for i in keeps().size():
		var k: Dictionary = keeps()[i]
		var index := i
		var got: Dictionary = mine.get(str(i + 1), {})
		var line := "%d. %s" % [i + 1, k.get("name", "")]
		if not got.is_empty():
			line += "  ·  gems %d of %d" % [int(got.get("gems", 0)), gems_in(k)]
		if i <= furthest(campaign_id):
			buttons.append([line, func() -> void:
				classic = false
				keep_index = index
				_close_card()
				_start_keep()])
		else:
			buttons.append([line + "  ·  not reached", Callable(), "shut"])
	for other in campaigns:
		if str(other.id) != campaign_id:
			var id := str(other.id)
			buttons.append(["%s: %s" % [other.name, other.get("about", "")], func() -> void:
				campaign_id = id
				keep_index = clampi(furthest(id), 0, other.keeps.size() - 1)
				floor_index = 0
				_list()])
	buttons.append(["Title", _title])
	_card("list", "%s: the keeps" % c.name, "Every keep you've reached is open. Gems are optional.", buttons)


# --- Cards -------------------------------------------------------------------

func _card(kind: String, title: String, body: String, buttons: Array, wait := GUARD) -> void:
	card_kind = kind
	cover.visible = true
	card_title.text = title
	card_body.text = body
	card_body.visible = body != ""
	for child in card_buttons.get_children():
		card_buttons.remove_child(child)
		child.queue_free()
	for entry in buttons:
		var tone: String = entry[2] if entry.size() > 2 else "plain"
		var b := _button(str(entry[0]), entry[1] if entry[1].is_valid() else func() -> void: pass, tone)
		b.set_meta("open", tone != "shut")
		b.disabled = true
		card_buttons.add_child(b)
	_guard = wait
	_press_ok = false
	card_scroll.scroll_vertical = 0
	if world:
		world.process_mode = Node.PROCESS_MODE_DISABLED
	_fit()
	Variations.emit_event("card.shown", {"kind": kind})


func _close_card() -> void:
	card_kind = ""
	cover.visible = false
	if world:
		world.process_mode = Node.PROCESS_MODE_PAUSABLE
	_play_guard = GUARD
	_need_release = true


# --- Each frame and input ----------------------------------------------------

func _held_keys() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))


func _process(delta: float) -> void:
	if get_viewport().get_visible_rect().size != _size:
		_fit()
	note_time -= delta
	banner_time -= delta
	if card_kind != "":
		if _guard > 0.0:
			_guard -= delta
			if _guard <= 0.0:
				for b in card_buttons.get_children():
					b.disabled = not bool(b.get_meta("open", true))
				if card_buttons.get_child_count() > 0 and not touch:
					card_buttons.get_child(0).grab_focus()
		ui.queue_redraw()
		return
	if world == null:
		return
	_play_guard -= delta
	var held := _held_keys()
	var swinging := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_J)
	if _need_release and held == Vector2.ZERO and not swinging and stick_touch < 0:
		_need_release = false
	if _play_guard > 0.0 or _need_release:
		world.way = Vector2.ZERO
	else:
		world.way = (held + stick).limit_length(1.0)
	_camera()
	ui.queue_redraw()


## Space and J swing the blade, so a player still swinging when a result
## card comes up mustn't press its buttons with them: those cards take Enter,
## a click or a tap.
func _input(event: InputEvent) -> void:
	if card_kind in ["fell", "cleared"] and event is InputEventKey and event.physical_keycode in [KEY_SPACE, KEY_J]:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if card_kind != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P:
				_pause()
			KEY_R:
				if world:
					_retry()
			KEY_SPACE, KEY_J:
				if world and _play_guard <= 0.0 and not _need_release:
					world.swing()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if pause_button.get_global_rect().has_point(event.position):
				return
			if event.position.distance_to(swing_centre) < swing_radius * 1.4 or event.position.x >= _size.x * 0.5:
				if world and _play_guard <= 0.0:
					world.swing()
			elif event.position.y > field.position.y:
				stick_touch = event.index
				stick_from = event.position
				stick = Vector2.ZERO
		elif event.index == stick_touch:
			stick_touch = -1
			stick = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == stick_touch:
		stick = ((event.position - stick_from) / (56.0 * u)).limit_length(1.0)


# --- The HUD ----------------------------------------------------------------

func _draw_hud() -> void:
	if world == null:
		return
	var font := ThemeDB.fallback_font
	var m := 12.0 * u
	ui.draw_rect(Rect2(0, 0, _size.x, field.position.y), Color(INK, 0.85))
	var x := m + 12.0 * u
	# Hearts close up when there are many (gentle mode doubles them), leaving
	# room for the keys and gems.
	var most: int = world.most_hearts
	var step := minf(30.0 * u, (pause_button.position.x - x - 96.0 * u) / float(most))
	var r := minf(11.0 * u, step * 0.42)
	for i in most:
		_hud_heart(Vector2(x + i * step, m + 22.0 * u), r, i < world.hearts)
	var got: int = hud_gems_before + world.gems
	var all := hud_gems_all
	var line := "Keys %d   Gems %d/%d" % [world.keys, got, all]
	var line_x: float = x + most * step + 8.0 * u
	var room: float = pause_button.position.x - line_x - 8.0 * u
	var fs := int(17.0 * u)
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		line = "K%d  G%d/%d" % [world.keys, got, all]
	ui.draw_string(font, Vector2(line_x, m + 30.0 * u), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs, CITRINE)
	var text_y := field.position.y + 30.0 * u
	if banner_time > 0.0:
		text_y += _hud_text(banner, text_y, 20.0, CITRINE, minf(1.0, banner_time)) + 14.0 * u
	if note_time > 0.0 and note != "":
		_hud_text(note, text_y, 17.0, PEARL, minf(1.0, note_time))
	if touch or Variations.rule("controls.always", false):
		_draw_thumbs()


## Draws centred words on a dark strip; gives back how tall they were.
func _hud_text(text: String, y: float, size_dp: float, colour: Color, alpha: float) -> float:
	var font := ThemeDB.fallback_font
	var fs := int(size_dp * u)
	var width := _size.x - 48.0 * u
	var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, fs)
	var box := Rect2((_size.x - minf(width, lines.x)) / 2.0 - 10.0 * u, y - fs - 4.0 * u, minf(width, lines.x) + 20.0 * u, lines.y + 10.0 * u)
	ui.draw_rect(box, Color(INK, 0.75 * alpha))
	ui.draw_multiline_string(font, Vector2(24.0 * u, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, -1, Color(colour, alpha))
	return lines.y


func _draw_thumbs() -> void:
	var font := ThemeDB.fallback_font
	var fs := int(15.0 * u)
	ui.draw_circle(swing_centre, swing_radius, Color(AMETHYST, 0.45))
	ui.draw_arc(swing_centre, swing_radius, 0, TAU, 32, CITRINE, 3.0 * u)
	ui.draw_string(font, swing_centre + Vector2(-swing_radius, fs * 0.35), "Swing", HORIZONTAL_ALIGNMENT_CENTER, swing_radius * 2.0, fs, PEARL)
	if stick_touch >= 0:
		ui.draw_circle(stick_from, 56.0 * u, Color(PEARL, 0.15))
		ui.draw_arc(stick_from, 56.0 * u, 0, TAU, 32, Color(PEARL, 0.5), 2.0 * u)
		ui.draw_circle(stick_from + stick * 56.0 * u, 24.0 * u, Color(AQUA, 0.7))
	else:
		var at := Vector2(m_left(), swing_centre.y)
		ui.draw_arc(at, 40.0 * u, 0, TAU, 32, Color(PEARL, 0.35), 2.0 * u)
		ui.draw_string(font, at + Vector2(-60.0 * u, 64.0 * u), "Drag to walk", HORIZONTAL_ALIGNMENT_CENTER, 120.0 * u, fs, Color(PEARL, 0.7))


func m_left() -> float:
	return 12.0 * u + 60.0 * u


func _hud_heart(at: Vector2, r: float, full: bool) -> void:
	var c := RUBY if full else Color(PEARL, 0.18)
	ui.draw_circle(at + Vector2(-r * 0.5, -r * 0.3), r * 0.6, c)
	ui.draw_circle(at + Vector2(r * 0.5, -r * 0.3), r * 0.6, c)
	ui.draw_colored_polygon(PackedVector2Array([at + Vector2(-r, 0), at + Vector2(r, 0), at + Vector2(0, r * 1.1)]), c)
