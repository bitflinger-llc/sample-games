extends Node
## The Tidepool screen: the pools in order, each with its goals and moves,
## cards for the title, the pools, a pool's start, a pause and the result,
## and the first pool as it was. Sizes are in dp, so a phone shows the same
## as a desk. Progress and best scores are saved after every pool.
##
## Touch: tap a shell, then a neighbour, or swipe a shell toward one. Keys:
## the arrows move the ring, Space or Enter picks the shell up and an arrow
## then swaps it; W A S D swap from the ring at once. H shows a swap, Esc
## pauses.

const Board := preload("board.gd")
const View := preload("view.gd")
const Bot := preload("bot.gd")
const SAVE_VERSION := 1
const GUARD := 0.35
const RESULT_GUARD := 0.8
const IDLE_HINT := 9.0
const KIND_TIDE := 5              # extra moves when trying a pool again
const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")
const AQUA := Color("2ee6c5")
const RUBY := Color("e3386b")
const NAMES := ["ruby", "amber", "jade", "aqua", "violet", "pearl shells"]

var pools: Array = []
var index := 0
var reached := 0
var best := {}                    # pool id -> {"points": n, "medals": [goal, thrifty, high]}
var classic := false
var sound_on := true
var can_save := true
var notice := ""
var u := 1.0
var touch := false
var board: RefCounted
var view: Control
var ui: Control
var pause_button: Button
var hint_button: Button
var cover: ColorRect
var card_panel: PanelContainer
var card_outer: VBoxContainer
var card_scroll: ScrollContainer
var card_box: VBoxContainer
var card_title: Label
var card_body: Label
var card_buttons: VBoxContainer
var card_kind := ""
var moves_left := 0
var moves_given := 0
var kind_tide := false            # this try was given extra moves
var goal_met := false
var chasing := false              # playing on for High tide after the goal
var finished := false
var note := ""
var note_time := 0.0
var idle := 0.0
var wide := false
var goal_rect := Rect2()
var _carry_on_at := -1
var _guard := 0.0
var _need_release := false
var _size := Vector2.ZERO
var _speaker: AudioStreamPlayer
var _sounds := {}
var _touches := {}
var _shell_colours: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pools = Variations.rule("campaign", [])
	touch = DisplayServer.get_name() in ["Android", "iOS"]
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color(str((Variations.rule("colours", {}) as Dictionary).get("back", "17141f")))
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(back)
	view = View.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.process_mode = Node.PROCESS_MODE_PAUSABLE
	layer.add_child(view)
	view.swapped.connect(_on_swapped)
	view.still.connect(_on_still)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_hud)
	layer.add_child(ui)
	_speaker = AudioStreamPlayer.new()
	_speaker.volume_db = -12.0
	add_child(_speaker)
	_sounds = {
		"pick": _tone([660.0], 0.05, 0.0),
		"swap": _tone([440.0, 554.0], 0.09, 0.0),
		"nope": _tone([196.0, 147.0], 0.16, 0.2),
		"clear": _tone([523.0, 784.0], 0.14, 0.0),
		"pearl": _tone([784.0, 988.0, 1319.0], 0.35, 0.0),
		"goal": _tone([523.0, 659.0, 784.0, 1047.0], 0.9, 0.0),
		"out": _tone([330.0, 262.0, 196.0], 0.6, 0.0),
	}
	for hex in Variations.rule("shells", []):
		_shell_colours.append(Color(str(hex)))
	view.shells = _shell_colours
	_build()
	_load()
	_fit()
	_title()


# --- Pools, progress and saves -------------------------------------------------

func pool() -> Dictionary:
	if classic:
		return classic_pool()
	return pools[index]


## The first pool as it was: its own rules, a score to reach in its moves.
func classic_pool() -> Dictionary:
	var size: Array = Variations.rule("pool.size", [7, 7])
	return {"id": "classic", "name": "The first pool, as it was", "size": size,
		"kinds": (Variations.rule("shells", []) as Array).size(), "moves": int(Variations.rule("moves", 20)),
		"goals": {"points": int(Variations.rule("goal", 1500))}, "high": int(Variations.rule("goal", 1500)) * 2,
		"about": "The pool from the first Tidepool Trio: reach %d points in %d moves." % [int(Variations.rule("goal", 1500)), int(Variations.rule("moves", 20))]}


func pool_id(i: int) -> String:
	return str(pools[i].get("id", str(i + 1)))


func spare(p: Dictionary) -> int:
	return int(p.get("spare", maxi(3, int(p.get("moves", 20)) / 4)))


func medals(i: int) -> Array:
	var got: Dictionary = best.get(pool_id(i), {})
	var m: Array = got.get("medals", [false, false, false])
	return m


func medal_count() -> int:
	var n := 0
	for i in pools.size():
		for m in medals(i):
			n += 1 if m else 0
	return n


func save_value() -> Variant:
	if not can_save:
		return null
	return {"version": SAVE_VERSION, "at": _carry_on_at if _carry_on_at >= 0 else index, "reached": reached, "best": best, "sound": sound_on}


func _load() -> void:
	var saved: Variant = Variations.loaded("tidepool-trio", null)
	if saved == null:
		return
	if saved is Dictionary and int(saved.get("version", 0)) > SAVE_VERSION:
		can_save = false
		notice = "This save was made by a newer Tidepool. Update the game to carry on. You can still play, but nothing will be saved, so the save stays as it is."
		return
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION and saved.get("best") is Dictionary:
		reached = clampi(int(saved.get("reached", 0)), 0, pools.size() - 1)
		index = clampi(int(saved.get("at", 0)), 0, reached)
		for id in saved.best:
			var got: Variant = saved.best[id]
			if got is Dictionary and got.get("medals") is Array and (got.medals as Array).size() == 3:
				best[str(id)] = {"points": int(got.get("points", 0)), "medals": [bool(got.medals[0]), bool(got.medals[1]), bool(got.medals[2])]}
		sound_on = bool(saved.get("sound", true))
		return
	can_save = false
	notice = "This save couldn't be read. It won't be written over unless you choose Start fresh."


func _save(words: String) -> void:
	if can_save and not classic:
		Variations.checkpoint(words)


# --- Sound ---------------------------------------------------------------------

## A short note made here, so the game needs no sound files.
func _tone(notes: Array, seconds: float, rough: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(22050 * seconds)
	data.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 11
	for i in count:
		var t := i / 22050.0
		var part := float(i) / count
		var loud := 0.0
		for n in notes.size():
			var from := float(n) / notes.size() * 0.6
			if part >= from:
				loud += sin(TAU * float(notes[n]) * t) * pow(1.0 - (part - from) / (1.0 - from), 2.0)
		loud = loud / notes.size() * (1.0 - rough) + noise.randf_range(-1.0, 1.0) * rough * (1.0 - part)
		data.encode_s16(i * 2, int(clampf(loud * minf(1.0, i / 80.0), -1.0, 1.0) * 20000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	wave.data = data
	return wave


func play(sound: String) -> void:
	if sound_on and _sounds.has(sound):
		_speaker.stream = _sounds[sound]
		_speaker.play()


# --- Building ------------------------------------------------------------------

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
	b.add_theme_font_size_override("font_size", ceili(18.0 * u))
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
	pause_button.focus_mode = Control.FOCUS_NONE
	ui.add_child(pause_button)
	hint_button = _button("Show a swap", _show_hint)
	hint_button.focus_mode = Control.FOCUS_NONE
	ui.add_child(hint_button)
	cover = ColorRect.new()
	cover.color = Color(INK, 0.78)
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


## Lays the screen out: a top bar with the pool's name and moves, the goals,
## and the pool as big as fits. On a wide screen the goals sit to the left
## of the pool; on a tall one, above it.
func _fit() -> void:
	_size = get_viewport().get_visible_rect().size
	u = units()
	view.u = u
	var m := 12.0 * u
	for l in [card_title, card_body]:
		l.add_theme_font_size_override("font_size", ceili(float(l.get_meta("dp")) * u))
	for b in [pause_button, hint_button] + card_buttons.get_children():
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
	var top := m + 48.0 * u + 8.0 * u
	wide = _size.x > _size.y * 1.25
	hint_button.custom_minimum_size = Vector2(150.0 * u, 48.0 * u)
	hint_button.size = hint_button.custom_minimum_size
	if wide:
		var side := minf(300.0 * u, _size.x * 0.34)
		goal_rect = Rect2(m, top, side - m, _size.y - top - m - 56.0 * u)
		hint_button.position = Vector2(m, _size.y - m - hint_button.size.y)
		hint_button.size.x = side - m
		view.area = Rect2(side + m, top, _size.x - side - 2.0 * m, _size.y - top - m)
	else:
		var goals_tall := 96.0 * u
		goal_rect = Rect2(m, top, _size.x - 2.0 * m, goals_tall)
		hint_button.size.x = minf(240.0 * u, _size.x - 2.0 * m)
		hint_button.position = Vector2((_size.x - hint_button.size.x) / 2.0, _size.y - m - hint_button.size.y)
		var board_top := top + goals_tall + 4.0 * u
		view.area = Rect2(m, board_top, _size.x - 2.0 * m, hint_button.position.y - board_top - 8.0 * u)
	_place_card()
	_place_card.call_deferred()
	view.queue_redraw()
	ui.queue_redraw()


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


# --- Playing a pool --------------------------------------------------------------

func _start_pool(extra := 0) -> void:
	_carry_on_at = -1
	var p := pool()
	board = Board.new()
	board.on_match = _on_match
	board.setup(p, _shell_colours.size(), int(Variations.rule("seed", 0)) if classic else 0)
	view.board = board
	view.selected = Vector2i(-1, -1)
	view.cursor = Vector2i(board.across / 2, board.down / 2)
	view.hint = []
	view.locked = false
	view.busy = false
	moves_given = int(p.get("moves", 20)) + extra
	moves_left = moves_given
	kind_tide = extra > 0
	goal_met = false
	chasing = false
	finished = false
	idle = 0.0
	note = ""
	_fit()
	Variations.emit_event("world.ready", {"pool": view})
	Variations.emit_event("pool.started", {"pool": str(p.get("id", "")), "moves": moves_left})


## Every match comes through here before its points count, so games built on
## this one can change them (Tidepool Pearls does).
func _on_match(found: Dictionary) -> Dictionary:
	var colours := {}
	var shells: Array = Variations.rule("shells", [])
	for k in found.kinds:
		colours[str(shells[int(k) % shells.size()])] = found.kinds[k]
	var payload := {"count": found.count, "chain": found.chain, "kinds": colours, "points": found.points, "note": found.note}
	Variations.emit_event("match.found", payload)
	found.points = maxi(0, int(payload.points))
	found.note = str(payload.note)
	Variations.emit_event("shells.cleared", {"count": found.count, "chain": found.chain, "points": found.points})
	play("clear")
	return found


func _on_swapped(good: bool) -> void:
	idle = 0.0
	if good:
		moves_left -= 1
		play("swap")
	else:
		play("nope")
		_say("That swap lines up nothing, so it doesn't cost a move.", 2.5)


func _on_still() -> void:
	if board.last_note != "":
		_say(board.last_note, 2.5)
		board.last_note = ""
	if board.pearls_got > 0 and note.contains("pearl"):
		play("pearl")
	var p := pool()
	if not goal_met and Bot.met(board, p.goals):
		goal_met = true
		_goal_reached()
		return
	if chasing and board.points >= int(p.get("high", 999999)):
		_tide_out("High tide reached!")
		return
	if moves_left <= 0:
		if chasing:
			_tide_out("The tide's gone out.")
		else:
			_out_of_moves()


func _say(text: String, seconds := 3.0) -> void:
	note = text
	note_time = seconds


func _medals_now() -> Array:
	var p := pool()
	return [goal_met, goal_met and not kind_tide and moves_left >= spare(p), board.points >= int(p.get("high", 999999))]


## Keeps the best points and every medal ever won for this pool.
func _record() -> Array:
	if classic:
		return []
	var id := pool_id(index)
	var now := _medals_now()
	var had: Dictionary = best.get(id, {"points": 0, "medals": [false, false, false]})
	var gained := []
	var merged := []
	for n in 3:
		merged.append(bool(had.medals[n]) or bool(now[n]))
		if now[n] and not had.medals[n]:
			gained.append(["the goal", "Thrifty", "High tide"][n])
	best[id] = {"points": maxi(int(had.points), board.points), "medals": merged}
	if index >= reached and index < pools.size() - 1 and goal_met:
		reached = index + 1
	if goal_met and index < pools.size() - 1:
		_carry_on_at = index + 1
	return gained


func _medal_line() -> String:
	var p := pool()
	var now := _medals_now()
	var lines := "%s Goal\n%s Thrifty: goal with %d moves to spare%s\n%s High tide: %d points" % [
		"◆" if now[0] else "◇", "◆" if now[1] else "◇", spare(p), " (not with extra moves)" if kind_tide else "",
		"◆" if now[2] else "◇", int(p.get("high", 0))]
	return lines


func _goal_reached() -> void:
	play("goal")
	view.locked = true
	var p := pool()
	var gained := _record()
	var body := "%d points, with %d %s left.\n\n%s" % [board.points, moves_left, "move" if moves_left == 1 else "moves", _medal_line()]
	if not gained.is_empty():
		body += "\n\nNew: %s." % ", ".join(gained)
	var buttons := []
	var last := classic or index >= pools.size() - 1
	if last and not classic:
		body += "\n\n" + str(Variations.rule("finale", ""))
	if not classic and not last:
		buttons.append(["Next pool", _next_pool, "main"])
	elif not classic:
		buttons.append(["All pools", _list, "main"])
	if moves_left > 0 and board.points < int(p.get("high", 999999)):
		buttons.append(["Keep going for High tide (%d %s)" % [moves_left, "move" if moves_left == 1 else "moves"], _chase])
	buttons.append(["Play this pool again", _again])
	if classic:
		buttons.append(["Title", _title])
	_save("%s: goal" % p.get("name", "A pool"))
	Variations.emit_event("goal.reached", {"pool": str(p.get("id", "")), "points": board.points, "moves_left": moves_left})
	if classic:
		Variations.emit_event("game.ended", {"points": board.points, "reached": true})
	_card("done", "Goal reached: %s" % p.get("name", ""), body, buttons, RESULT_GUARD)


func _chase() -> void:
	_close_card()
	chasing = true
	view.locked = false
	_say("Every move left is a chance at High tide.", 3.0)


func _tide_out(words: String) -> void:
	finished = true
	view.locked = true
	var p := pool()
	var gained := _record()
	play("goal" if board.points >= int(p.get("high", 999999)) else "out")
	var body := "%s %d points.\n\n%s" % [words, board.points, _medal_line()]
	if not gained.is_empty():
		body += "\n\nNew: %s." % ", ".join(gained)
	var buttons := []
	if not classic and index < pools.size() - 1:
		buttons.append(["Next pool", _next_pool, "main"])
	elif not classic:
		buttons.append(["All pools", _list, "main"])
	buttons.append(["Play this pool again", _again])
	if classic:
		buttons.append(["Title", _title])
	_save("%s: %d points" % [p.get("name", "A pool"), board.points])
	_card("done", p.get("name", ""), body, buttons, RESULT_GUARD)


func _out_of_moves() -> void:
	finished = true
	view.locked = true
	play("out")
	var p := pool()
	var body := "Out of moves, with %d points.\n\nStill to do: %s" % [board.points, _left_words(p.goals)]
	var buttons := [["Try again", _again, "main"]]
	if not classic:
		buttons.append(["Try again with %d more moves" % KIND_TIDE, func() -> void:
			_close_card()
			_start_pool(KIND_TIDE)
			_say("%d more moves this time. The Thrifty medal waits for a try without them." % KIND_TIDE, 3.5)])
		buttons.append(["All pools", _list])
	else:
		buttons.append(["Title", _title])
		Variations.emit_event("game.ended", {"points": board.points, "reached": false})
	_card("done", "Out of moves", body, buttons, RESULT_GUARD)


func _left_words(goals: Dictionary) -> String:
	var parts := []
	for g in _goal_lines(goals):
		if not g.done:
			parts.append(g.text)
	return ", ".join(parts) if not parts.is_empty() else "nothing"


## One line for each goal: words, and whether it's done.
func _goal_lines(goals: Dictionary) -> Array:
	var out := []
	if board == null:
		return out
	if goals.has("points"):
		out.append({"text": "Points %d of %d" % [mini(board.points, int(goals.points)), int(goals.points)], "done": board.points >= int(goals.points), "kind": -1})
	if goals.has("collect"):
		for k in goals.collect:
			var got := int(board.gathered.get(int(k), 0))
			out.append({"text": "%s %d of %d" % [NAMES[int(k) % NAMES.size()].capitalize(), mini(got, int(goals.collect[k])), int(goals.collect[k])], "done": got >= int(goals.collect[k]), "kind": int(k)})
	if goals.get("sand", false):
		out.append({"text": "Sand: %d left" % board.sand_left, "done": board.sand_left == 0, "kind": -2})
	if goals.get("barnacles", false):
		out.append({"text": "Barnacles: %d left" % board.barnacles_left, "done": board.barnacles_left == 0, "kind": -3})
	if goals.get("rocks", false):
		out.append({"text": "Rocks: %d left" % board.rocks_left, "done": board.rocks_left == 0, "kind": -4})
	if goals.has("chain"):
		out.append({"text": "A chain of %d (best %d)" % [int(goals.chain), board.best_chain], "done": board.best_chain >= int(goals.chain), "kind": -1})
	if goals.has("waves"):
		out.append({"text": "Waves %d of %d" % [mini(board.waves_made, int(goals.waves)), int(goals.waves)], "done": board.waves_made >= int(goals.waves), "kind": -1})
	if goals.has("whirls"):
		out.append({"text": "Whirls %d of %d" % [mini(board.whirls_made, int(goals.whirls)), int(goals.whirls)], "done": board.whirls_made >= int(goals.whirls), "kind": -1})
	if goals.has("pearls"):
		out.append({"text": "Pearls %d of %d" % [mini(board.pearls_got, int(goals.pearls)), int(goals.pearls)], "done": board.pearls_got >= int(goals.pearls), "kind": -5})
	return out


func _show_hint() -> void:
	if board == null or view.busy or view.locked or card_kind != "":
		return
	view.hint = Bot.best(board, pool().goals)
	view.hint_time = 0.0
	if view.hint.is_empty():
		_say("No swap to show.", 2.0)


func _next_pool() -> void:
	index = mini(index + 1, pools.size() - 1)
	_save("%d. %s" % [index + 1, pools[index].get("name", "")])
	_intro()


func _again() -> void:
	_close_card()
	_start_pool()


# --- Cards ---------------------------------------------------------------------

func _intro() -> void:
	_carry_on_at = -1
	var p := pool()
	_start_pool()
	view.locked = true
	var body := str(p.get("about", ""))
	body += "\n\nGoal: %s, in %d moves." % [_left_words(p.goals).to_lower().replace("points 0 of", "score").replace(" 0 of ", " "), moves_left]
	if not classic:
		body += "\nMedals: the goal, Thrifty (%d moves to spare) and High tide (%d points)." % [spare(p), int(p.get("high", 0))]
		var got: Dictionary = best.get(pool_id(index), {})
		if not got.is_empty():
			body += " Best so far: %d points." % int(got.points)
	if index == 0 or classic:
		body += "\n\n" + _controls_words()
	var title := str(p.get("name", "")) if classic else "%d. %s" % [index + 1, p.get("name", "")]
	_card("intro", title, body, [["Play", _go, "main"], ["All pools", _list]])


func _controls_words() -> String:
	if touch:
		return "Tap a shell, then a shell beside it, to swap them. Or swipe a shell toward its neighbour. Show a swap helps when you're stuck."
	return "Click a shell, then a shell beside it, or drag one onto its neighbour. Keys: the arrows move the ring, Space or Enter picks a shell up and an arrow swaps it. H shows a swap. Esc pauses."


func _go() -> void:
	_close_card()
	view.locked = false


func _pause() -> void:
	if card_kind != "" or board == null:
		return
	var buttons := [["Carry on", _close_card, "main"], ["Start this pool again", _again]]
	buttons.append(["Sound: %s" % ("on" if sound_on else "off"), func() -> void:
		sound_on = not sound_on
		_save("Sound " + ("on" if sound_on else "off"))
		_close_card()
		_pause()])
	buttons.append(["All pools", _list])
	buttons.append(["Title", _title])
	var words := "%s\n\nGoal: %s.\n\n%s" % [str(pool().get("about", "")), _left_words(pool().goals), _controls_words()]
	_card("pause", "Paused", words, buttons)


func _title() -> void:
	if _carry_on_at >= 0:
		index = _carry_on_at
		_carry_on_at = -1
	var buttons := []
	if reached > 0 or index > 0:
		buttons.append(["Carry on: %d. %s" % [index + 1, pools[index].get("name", "")], func() -> void:
			classic = false
			_intro(), "main"])
	else:
		buttons.append(["Play", func() -> void:
			classic = false
			index = 0
			_intro(), "main"])
	buttons.append(["All pools", _list])
	buttons.append(["The first pool, as it was", func() -> void:
		classic = true
		_intro()])
	if notice != "" and not can_save and notice.contains("couldn't"):
		buttons.append(["Start fresh", func() -> void:
			can_save = true
			notice = ""
			reached = 0
			index = 0
			best = {}
			Variations.checkpoint("A fresh start")
			_title()])
	var body := str(Variations.rule("about", ""))
	if medal_count() > 0:
		body += "\n\nMedals: %d of %d." % [medal_count(), pools.size() * 3]
	if notice != "":
		body = notice + "\n\n" + body
	board = null
	view.board = null
	view.queue_redraw()
	_card("title", str(Variations.rule("title", "Tidepool Trio")), body, buttons)


func _list() -> void:
	var buttons := []
	var shore := ""
	for i in pools.size():
		var p: Dictionary = pools[i]
		var at := i
		if str(p.get("shore", "")) != shore:
			shore = str(p.get("shore", ""))
		var line := "%d. %s" % [i + 1, p.get("name", "")]
		var got: Dictionary = best.get(pool_id(i), {})
		if not got.is_empty():
			var m: Array = got.medals
			line += "   %s" % "".join(m.map(func(x: bool) -> String: return "◆" if x else "◇"))
		if i <= reached:
			buttons.append([line, func() -> void:
				classic = false
				index = at
				_intro()])
		else:
			buttons.append([line + "   not reached", Callable(), "shut"])
	buttons.append(["Title", _title])
	board = null
	view.board = null
	view.queue_redraw()
	_card("list", "The pools", "Every pool you've reached stays open. Medals: %d of %d. ◆ goal, ◆ Thrifty, ◆ High tide." % [medal_count(), pools.size() * 3], buttons)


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
	_need_release = true
	card_scroll.scroll_vertical = 0
	view.selected = Vector2i(-1, -1)
	_touches = {}
	_fit()
	Variations.emit_event("card.shown", {"kind": kind})


func _close_card() -> void:
	card_kind = ""
	cover.visible = false
	_need_release = true


# --- Each frame and input --------------------------------------------------------

func _any_key_held() -> bool:
	for k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(k):
			return true
	return not _touches.is_empty()


func _process(delta: float) -> void:
	if get_viewport().get_visible_rect().size != _size:
		_fit()
	note_time -= delta
	if card_kind != "":
		# A card's buttons wake once it has been up a moment and every key
		# and finger that was down when it came up has let go.
		if _need_release and not _any_key_held():
			_need_release = false
		if _guard > 0.0:
			_guard -= delta
		if _guard <= 0.0 and not _need_release and card_buttons.get_child_count() > 0 and card_buttons.get_child(0).disabled == bool(card_buttons.get_child(0).get_meta("open", true)):
			for b in card_buttons.get_children():
				b.disabled = not bool(b.get_meta("open", true))
			if not touch:
				card_buttons.get_child(0).grab_focus()
		ui.queue_redraw()
		return
	if _need_release and not _any_key_held():
		_need_release = false
	hint_button.visible = board != null
	hint_button.disabled = board == null or view.busy or view.locked
	if board != null and not view.busy and not view.locked:
		idle += delta
		if idle > IDLE_HINT and view.hint.is_empty():
			_show_hint()
	ui.queue_redraw()


## Space picks up a shell, so a player still pressing it when a card comes
## up mustn't press the card's buttons with it: cards take Enter, a click or
## a tap.
func _input(event: InputEvent) -> void:
	if card_kind != "" and event is InputEventKey and event.physical_keycode in [KEY_SPACE, KEY_W, KEY_A, KEY_S, KEY_D]:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if card_kind != "" or board == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_ESCAPE, KEY_P]:
			if view.selected.x >= 0 and event.physical_keycode == KEY_ESCAPE:
				view.selected = Vector2i(-1, -1)
				view.queue_redraw()
			else:
				_pause()
			return
		if _need_release:
			return
		idle = 0.0
		var arrows := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
		var letters := {KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN}
		var code: Key = event.physical_keycode
		if code == KEY_H:
			_show_hint()
		elif arrows.has(code):
			view.show_cursor = true
			if view.selected.x >= 0:
				view.tap(view.selected + arrows[code])
				view.cursor = (view.cursor + arrows[code]).clamp(Vector2i.ZERO, Vector2i(board.across - 1, board.down - 1))
			else:
				view.cursor = (view.cursor + arrows[code]).clamp(Vector2i.ZERO, Vector2i(board.across - 1, board.down - 1))
			view.queue_redraw()
		elif letters.has(code):
			view.show_cursor = true
			view.try_swap(view.cursor, view.cursor + letters[code])
		elif code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			view.show_cursor = true
			if board.movable(view.cursor) or view.selected.x >= 0:
				play("pick")
			view.tap(view.cursor)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if pause_button.get_global_rect().has_point(event.position) or hint_button.get_global_rect().has_point(event.position):
				return
			var p: Vector2i = view.square_at(event.position)
			_touches[event.index] = {"at": p, "from": event.position, "moved": false}
		else:
			var t: Dictionary = _touches.get(event.index, {})
			_touches.erase(event.index)
			if t.is_empty() or _need_release:
				return
			idle = 0.0
			if not t.moved:
				var p: Vector2i = view.square_at(event.position)
				if p == t.at and p.x >= 0:
					if board.movable(p) and view.selected != p:
						play("pick")
					view.show_cursor = false
					view.tap(p)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var t: Dictionary = _touches[event.index]
		if t.moved or t.at.x < 0 or _need_release:
			return
		var pull: Vector2 = event.position - t.from
		if pull.length() > view.cell() * 0.45:
			t.moved = true
			idle = 0.0
			var way := Vector2i(signi(int(pull.x)), 0) if absf(pull.x) > absf(pull.y) else Vector2i(0, signi(int(pull.y)))
			view.selected = Vector2i(-1, -1)
			view.try_swap(t.at, t.at + way)


# --- The HUD -------------------------------------------------------------------

func _draw_hud() -> void:
	if board == null:
		return
	var font := ThemeDB.fallback_font
	var m := 12.0 * u
	var top := m + 48.0 * u + 8.0 * u
	ui.draw_rect(Rect2(0, 0, _size.x, top - 4.0 * u), Color(INK, 0.9))
	var left := m + 4.0 * u
	var room := pause_button.position.x - left - 8.0 * u
	var p := pool()
	var name := str(p.get("name", ""))
	if not classic:
		name = "%d. %s" % [index + 1, name]
	var moves_text := "Moves %d" % moves_left
	var fs := ceili(18.0 * u)
	var moves_w := font.get_string_size(moves_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	ui.draw_string(font, Vector2(pause_button.position.x - 12.0 * u - moves_w, m + 31.0 * u), moves_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CITRINE if moves_left > 3 else RUBY)
	ui.draw_string(font, Vector2(left, m + 31.0 * u), name, HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, room - moves_w - 16.0 * u), ceili(16.0 * u), PEARL)
	# The goals, with a mark for each, ticked once done.
	ui.draw_rect(goal_rect, Color(INK, 0.6))
	var lines := _goal_lines(p.goals)
	var gfs := ceili(16.0 * u)
	var x := goal_rect.position.x + 10.0 * u
	var y := goal_rect.position.y + 24.0 * u
	var step := 24.0 * u
	if chasing:
		ui.draw_string(font, Vector2(x, y), "High tide: %d of %d" % [board.points, int(p.get("high", 0))], HORIZONTAL_ALIGNMENT_LEFT, goal_rect.size.x - 20.0 * u, gfs, CITRINE)
		y += step
	var col_w := goal_rect.size.x - 20.0 * u
	var columns := 1 if wide or lines.size() <= 2 else 2
	if columns == 2:
		col_w = (goal_rect.size.x - 30.0 * u) / 2.0
	for n in lines.size():
		var g: Dictionary = lines[n]
		var cx := x + (n % columns) * (col_w + 10.0 * u)
		var cy := y + (n / columns) * step
		var icon := Vector2(cx + 8.0 * u, cy - 6.0 * u)
		_goal_icon(icon, 8.0 * u, int(g.kind))
		ui.draw_string(font, Vector2(cx + 22.0 * u, cy), ("✓ " if g.done else "") + str(g.text), HORIZONTAL_ALIGNMENT_LEFT, col_w - 22.0 * u, gfs, AQUA if g.done else PEARL)
	var after := y + ceili(float(lines.size()) / columns) * step
	var score := "Points %d" % board.points
	if not p.goals.has("points") and not chasing:
		ui.draw_string(font, Vector2(x, after), score, HORIZONTAL_ALIGNMENT_LEFT, col_w, ceili(14.0 * u), Color(PEARL, 0.75))
		after += step * 0.9
	if note_time > 0.0 and note != "":
		var nfs := ceili(15.0 * u)
		ui.draw_multiline_string(font, Vector2(x, after), note, HORIZONTAL_ALIGNMENT_LEFT, goal_rect.size.x - 20.0 * u, nfs, 2 if not wide else 5, Color(CITRINE, minf(1.0, note_time)))


func _goal_icon(at: Vector2, r: float, kind: int) -> void:
	if kind >= 0:
		view._shell_at_canvas(ui, at, r, kind)
	elif kind == -2:
		ui.draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), Color("c9a25a"))
	elif kind == -3:
		ui.draw_arc(at, r, 0.0, TAU, 14, Color("e9e3d2"), 2.0 * u)
	elif kind == -4:
		ui.draw_circle(at, r, Color("5b556e"))
	elif kind == -5:
		ui.draw_circle(at, r * 0.8, PEARL)
	else:
		ui.draw_circle(at, r * 0.5, CITRINE)
