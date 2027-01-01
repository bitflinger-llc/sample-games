extends Control
## Pier Row: mornings are for building, days for watching the visitors buy.
##
## Pick a week (or the quick week), then each morning: pick a stall card and a
## plot and build, or pick a built stall to make it faster or give it a
## brighter sign, sell it, or undo what you did this morning. Open the pier and
## the day plays out: watch it, speed it up or skip to the evening, and restock
## a stall that sells out. The evening shows what each stall did.
##
## Keys: arrows and Tab move between buttons, Enter or Space presses one, 1 to
## 9 pick a stall card, O opens the pier, Esc or P pauses.

const Sim := preload("sim.gd")
const Scenarios := preload("scenarios.gd")
const Scene := preload("scene.gd")
const SAVE_VERSION := 2
const ARM_MSEC := 250
const LOCK_MSEC := 350          # after a purchase, a second tap can't buy again
const WEATHER_WORDS := {"sun": "Sun", "fair": "Fair", "rain": "Rain", "wind": "Wind", "family": "Families"}

# The week being played.
var scenario: Dictionary = {}
var day := 1
var coins := 0
var plots: Array = []               # null or {kind, serve, sign}
var spent_today: Array = []         # per plot: coins spent on it this morning
var bought_today: Array = []        # per plot: what it was before this morning
var totals := {}
var bookings := {}                  # str(day) -> [{at, count, why, band}]
var history: Array = []             # per day: {day, weather, takings, upkeep, served, missed, stalls}
var week_seed := 0
var marked := -1
var phase := "menu"                 # menu, brief, morning, open, evening, result
var paused := false
var records := {}
var sim: Sim
var speed := 1
var chosen := 0
var selected := -1
var note := ""

# The screen.
var ui: Control
var scene: Scene
var cards: Control
var _u := 1.0
var _stack: VBoxContainer
var _bottom_wide: HBoxContainer
var _bottom_tall: VBoxContainer
var _title: Label
var _coins: Label
var _goal: Label
var _forecast: Control
var _tray: GridContainer
var _tray_buttons: Array[Button] = []
var _inspector: VBoxContainer
var _info: Label
var _actions: HBoxContainer
var _go: HBoxContainer
var _open: Button
var _pause: Button
var _speed_buttons: Array[Button] = []
var _progress: Label
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_buttons: GridContainer
var _shade: ColorRect
var card_kind := ""
var _wanted: Array = []         # the action buttons the selected plot needs: [text, id, enabled]
var _shown: Array = []          # the ones on the screen
var _armed := false
var _opened_at := 0
var _locked_until := 0
var _step_left := 0.0
var _names: Array = []
var _blocked: Variant = null
var _notice := ""
var _run: Variant = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Variations.event.connect(_on_event)
	_load()
	_build_ui()
	get_viewport().size_changed.connect(_fit)
	_fit()
	Variations.save_part("pier-row", _snapshot)
	_menu()


# --- Rules --------------------------------------------------------------------

func stall_facts(kind: String) -> Dictionary:
	return Sim.facts(Variations.rule("stalls", {}), kind)


func stall_name(kind: String) -> String:
	return str(stall_facts(kind).name)


func weeks() -> Array:
	var given: Variant = Variations.rule("scenarios", Scenarios.ALL)
	return given if given is Array and not given.is_empty() else Scenarios.ALL


func _week(id: String) -> Dictionary:
	for one: Dictionary in weeks():
		if str(one.id) == id:
			return one
	return {}


func days() -> int:
	if scenario.get("quick", false):
		return int(Variations.rule("week.days", scenario.get("days", 7)))
	return int(scenario.get("days", 7))


func weather_on(d: int) -> String:
	var given: Variant = scenario.get("weather", "random")
	if given is Array and d - 1 < given.size():
		return str(given[d - 1])
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([week_seed, d, "weather"])
	return ["sun", "fair", "rain", "wind", "family", "fair"][dice.randi_range(0, 5)]


func weather_today() -> String:
	return weather_on(day) if not scenario.is_empty() else "fair"


func crowd_on(d: int) -> float:
	var given: Variant = scenario.get("crowd", [])
	return float(given[d - 1]) if given is Array and d - 1 < given.size() else 1.0


func offered() -> Array:
	var all: Array = (Variations.rule("stalls", {}) as Dictionary).keys()
	var only: Variant = scenario.get("stalls", null)
	if only is Array:
		return all.filter(func(kind: String) -> bool: return only.has(kind))
	return all


func band_today() -> bool:
	return bookings.get(str(day), []).any(func(b: Dictionary) -> bool: return b.get("band", false))


func upkeep_of(plot: Dictionary) -> int:
	return int(round(stall_facts(plot.kind).upkeep * float(scenario.get("upkeep", 1.0))))


# --- Events -------------------------------------------------------------------

func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"crowd.arrived":
			# Pier Row listens as well as speaks: any game built on it can send
			# this while the pier is open, and that many more visitors come.
			if phase == "open" and sim and not sim.done:
				sim.arrive(int(payload.get("count", 0)))
				if payload.has("why"):
					_say(str(payload.why))
		"crowd.booked":
			# Booked for a day of this week: it comes at `at` seconds into that
			# day, however fast the day is watched, and only that once.
			if phase == "planning":
				var d := int(payload.get("day", 0))
				if d >= 1 and d <= days():
					var list: Array = bookings.get(str(d), [])
					list.append({"at": float(payload.get("at", 5.0)), "count": clampi(int(payload.get("count", 0)), 0, 200),
						"why": str(payload.get("why", "")), "band": bool(payload.get("band", false)),
						"boost": clampf(float(payload.get("boost", 0.25)), 0.0, 0.5), "stop_for": clampf(float(payload.get("stop_for", 4.0)), 0.0, 20.0)})
					bookings[str(d)] = list


# --- The screen -----------------------------------------------------------------

func _units() -> float:
	var screen := get_viewport().get_visible_rect().size
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(get_window().size) / maxf(1.0, density)
	return clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0


func _label(points: int, colour: Color, wrap := false) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", colour)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _box(colour: Color, radius := 10, pad := 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(pad)
	return box


func _button(text: String, points := 16) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(48, 48)
	button.add_theme_font_size_override("font_size", points)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := _box(Color(Jewel.AMETHYST, 0.4) if state == "normal" else Color(Jewel.AMETHYST, 0.65), 10, 6)
		if state == "pressed":
			box.border_color = Jewel.CITRINE
			box.set_border_width_all(3)
		if state == "focus":
			box.bg_color = Color(0, 0, 0, 0)
			box.border_color = Jewel.CITRINE
			box.set_border_width_all(3)
		if state == "disabled":
			box.bg_color = Color(Jewel.INK, 0.7)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Jewel.PEARL)
	button.add_theme_color_override("font_pressed_color", Jewel.CITRINE)
	button.add_theme_color_override("font_hover_color", Jewel.PEARL)
	button.add_theme_color_override("font_focus_color", Jewel.PEARL)
	button.add_theme_color_override("font_disabled_color", Color(Jewel.PEARL, 0.4))
	return button


func _build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	var back := ColorRect.new()
	back.color = Jewel.INK
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(back)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override("separation", 6)
	ui.add_child(_stack)
	# Top bar: pause, the week and day, coins, the goal.
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _box(Color(Jewel.INK, 0.9), 0, 6))
	_stack.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	_pause = _button("II", 18)
	_pause.tooltip_text = "Pause (Esc)"
	_pause.pressed.connect(_pause_game)
	row.add_child(_pause)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	_title = _label(16, Jewel.PEARL)
	_title.clip_text = true
	words.add_child(_title)
	_goal = _label(14, Jewel.CITRINE, true)
	words.add_child(_goal)
	_coins = _label(20, Jewel.CITRINE)
	row.add_child(_coins)
	_forecast = Forecast.new()
	_forecast.game = self
	_forecast.custom_minimum_size = Vector2(0, 44)
	_stack.add_child(_forecast)
	scene = Scene.new()
	scene.game = self
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scene.custom_minimum_size = Vector2(0, 150)
	scene.plot_pressed.connect(_on_plot)
	_stack.add_child(scene)
	_bottom_wide = HBoxContainer.new()
	_bottom_wide.add_theme_constant_override("separation", 8)
	_bottom_tall = VBoxContainer.new()
	_bottom_tall.add_theme_constant_override("separation", 6)
	_tray = GridContainer.new()
	_tray.add_theme_constant_override("h_separation", 6)
	_tray.add_theme_constant_override("v_separation", 6)
	_inspector = VBoxContainer.new()
	_inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector.add_theme_constant_override("separation", 4)
	_info = _label(15, Jewel.PEARL, true)
	_info.custom_minimum_size = Vector2(120, 0)
	_inspector.add_child(_info)
	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 6)
	_inspector.add_child(_actions)
	_go = HBoxContainer.new()
	_go.add_theme_constant_override("separation", 6)
	_progress = _label(15, Jewel.PEARL, true)
	_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_go.add_child(_progress)
	for s in [1, 3]:
		var b := _button("×%d" % s)
		b.toggle_mode = true
		var chosen_speed: int = s
		b.pressed.connect(func() -> void: _set_speed(chosen_speed))
		_go.add_child(b)
		_speed_buttons.append(b)
	var skip := _button("Skip to evening", 15)
	skip.pressed.connect(_skip)
	_go.add_child(skip)
	_speed_buttons.append(skip)
	_open = _button("Open the pier", 17)
	_open.tooltip_text = "Open the pier (O)"
	_open.pressed.connect(_try_open)
	_go.add_child(_open)
	# Cards over everything: the week list, briefs, evenings, results, pause.
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	_shade = ColorRect.new()
	_shade.color = Color(Jewel.INK, 0.75)
	_shade.visible = false
	cards.add_child(_shade)
	_panel = PanelContainer.new()
	var face := _box(Color(Jewel.INK, 0.97), 14, 16)
	face.border_color = Color(Jewel.AMETHYST, 0.9)
	face.set_border_width_all(2)
	_panel.add_theme_stylebox_override("panel", face)
	_panel.visible = false
	cards.add_child(_panel)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 10)
	_panel.add_child(inside)
	_panel_title = _label(22, Jewel.CITRINE, true)
	inside.add_child(_panel_title)
	_panel_body = _label(16, Jewel.PEARL, true)
	inside.add_child(_panel_body)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.name = "Scroll"
	inside.add_child(scroll)
	_panel_buttons = GridContainer.new()
	_panel_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_buttons.add_theme_constant_override("h_separation", 8)
	_panel_buttons.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_panel_buttons)


func upright() -> bool:
	var view := get_viewport().get_visible_rect().size
	return view.x < view.y


func _fit() -> void:
	_u = _units()
	ui.scale = Vector2(_u, _u)
	var view := get_viewport().get_visible_rect().size / _u
	ui.size = view
	ui.position = Vector2.ZERO
	_stack.position = Vector2(8, 4)
	_stack.size = view - Vector2(16, 8)
	var tall := upright()
	for node in [_tray, _inspector, _go]:
		if node.get_parent():
			node.get_parent().remove_child(node)
	for holder in [_bottom_wide, _bottom_tall]:
		if holder.get_parent():
			_stack.remove_child(holder)
	var holder: BoxContainer = _bottom_tall if tall else _bottom_wide
	_stack.add_child(holder)
	if tall:
		holder.add_child(_tray)
		holder.add_child(_inspector)
		holder.add_child(_go)
	else:
		var left := VBoxContainer.new()
		left.add_theme_constant_override("separation", 6)
		for child in _bottom_wide.get_children():
			child.queue_free()
		_bottom_wide.add_child(left)
		left.add_child(_tray)
		left.add_child(_go)
		_bottom_wide.add_child(_inspector)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_inspector.custom_minimum_size = Vector2(minf(340.0, view.x * 0.36), 0)
	_tray.columns = 2 if tall else 4
	scene.custom_minimum_size = Vector2(0, 150 if tall else 96)
	_shade.size = view
	_fit_panel()
	_refresh()


func _fit_panel() -> void:
	var view := ui.size
	var width := minf(view.x - 24.0, 560.0)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel.size = Vector2(width, 0)
	var scroll: ScrollContainer = _panel.get_node("VBoxContainer/Scroll") if _panel.has_node("VBoxContainer/Scroll") else null
	if scroll == null:
		for child in _panel.get_child(0).get_children():
			if child is ScrollContainer:
				scroll = child
	_panel_buttons.columns = 1 if width < 420.0 or _panel_buttons.get_child_count() > 3 else maxi(1, _panel_buttons.get_child_count())
	var buttons_tall := _panel_buttons.get_combined_minimum_size().y
	scroll.custom_minimum_size = Vector2(0, buttons_tall)
	_panel.reset_size()
	var most := view.y - 24.0
	var tall := _panel.get_combined_minimum_size().y
	if tall > most:
		scroll.custom_minimum_size = Vector2(0, maxf(104.0, buttons_tall - (tall - most)))
	_panel.reset_size()
	_panel.size = Vector2(width, _panel.get_combined_minimum_size().y)
	_panel.position = Vector2((view.x - width) / 2.0, maxf(12.0, (view.y - _panel.size.y) * (0.4 if upright() else 0.5)))


# --- Cards ----------------------------------------------------------------------

## Shows a card. `choices` are [{id, text, enabled?}]; a choice is pressed
## only once the card has been up a moment and every key is let go, so a key
## held from before can't pick one by accident.
func _card(kind: String, title: String, body: String, choices: Array) -> void:
	card_kind = kind
	_panel_title.text = title
	_panel_body.text = body
	_panel_body.visible = body != ""
	for child in _panel_buttons.get_children():
		_panel_buttons.remove_child(child)
		child.queue_free()
	for choice: Dictionary in choices:
		var button := _button(str(choice.text), 16)
		button.set_meta("id", str(choice.id))
		button.set_meta("enabled", choice.get("enabled", true))
		button.disabled = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 52)
		var id: String = str(choice.id)
		button.pressed.connect(func() -> void:
			if _armed and card_kind != "":
				_chose(id))
		_panel_buttons.add_child(button)
	_shade.visible = true
	_panel.visible = true
	_armed = false
	_opened_at = Time.get_ticks_msec()
	_fit_panel()
	_refresh()


func _close_card() -> void:
	card_kind = ""
	_shade.visible = false
	_panel.visible = false
	for child in _panel_buttons.get_children():
		_panel_buttons.remove_child(child)
		child.queue_free()


func card_buttons() -> Dictionary:
	var out := {}
	for button in _panel_buttons.get_children():
		out[button.get_meta("id")] = button
	return out


func armed() -> bool:
	return _armed


func _menu() -> void:
	phase = "menu"
	paused = false
	var choices := []
	if _run is Dictionary and not _week(str(_run.get("scenario", ""))).is_empty():
		choices.append({"id": "carry", "text": "Carry on: %s, day %d" % [_week(str(_run.scenario)).name, int(_run.get("day", 1))]})
	var list := weeks()
	for i in list.size():
		var one: Dictionary = list[i]
		var record: Dictionary = records.get(str(one.id), {})
		var open := unlocked(i)
		var under := "Locked: earn a star on the week before" if not open else _record_words(one, record)
		choices.append({"id": "week:%s" % one.id, "text": "%s\n%s" % [one.name, under], "enabled": open})
	var body := "Build stalls on the pier and see what the visitors buy."
	if _notice != "":
		body = _notice + "\n" + body
		_notice = ""
	_card("menu", str(Variations.rule("title", "Pier Row")), body, choices)


func _record_words(one: Dictionary, record: Dictionary) -> String:
	if one.get("quick", false):
		return "Best %d coins" % int(record.best) if record.has("best") else "Not played yet"
	if not record.has("stars"):
		return "%d days. Not played yet" % int(one.days)
	return "%d days. %s  best %d" % [int(one.days), "★".repeat(int(record.stars)) + "☆".repeat(3 - int(record.stars)), int(record.get("best", 0))]


func unlocked(index: int) -> bool:
	var list := weeks()
	if index <= 0 or list[index].get("quick", false) or Variations.rule("weeks.open", false):
		return true
	return int(records.get(str(list[index - 1].id), {}).get("stars", 0)) >= 1


func _brief(id: String) -> void:
	phase = "brief"
	var one := _week(id)
	scenario = one
	week_seed = int(one.get("seed", 0))
	var lines := [str(one.get("about", ""))]
	lines.append("Goal: %s." % goal_words())
	if not one.get("quick", false):
		lines.append("Stars at %s." % ", ".join(one.stars.map(func(n: int) -> String: return str(n))))
	lines.append("%d days, starting with %d coins." % [days(), int(one.purse)])
	if one.get("weather") is Array:
		lines.append("Forecast: " + ", ".join(one.weather.map(func(w: String) -> String: return WEATHER_WORDS.get(w, w))) + ".")
	if one.get("upkeep", 1.0) != 1.0:
		lines.append("Upkeep is ×%s." % str(one.upkeep))
	_card("brief", str(one.name), "\n".join(lines), [{"id": "start", "text": "Start"}, {"id": "menu", "text": "Back"}])


func goal_words() -> String:
	var goal: Dictionary = scenario.get("goal", {})
	var words := str(goal.get("words", ""))
	if "%d" in words:
		return words % int(scenario.stars[0])
	return words


func _chose(id: String) -> void:
	var kind := card_kind
	_close_card()
	if kind == "pause":
		match id:
			"resume":
				paused = false
				Variations.emit_event("game.resumed", {})
			"restart":
				paused = false
				_begin_week(str(scenario.id))
			"menu":
				paused = false
				_menu()
		_refresh()
		_focus_pier.call_deferred()
		return
	if id.begins_with("week:"):
		_brief(id.get_slice(":", 1))
		return
	match id:
		"carry":
			_resume()
		"start":
			_begin_week(str(scenario.id))
		"menu":
			_menu()
		"open_anyway":
			_open_day()
		"back":
			_refresh()
			_focus_pier.call_deferred()
		"morning":
			day += 1
			_morning()
		"result":
			_result()
		"again":
			_begin_week(str(scenario.id))
		"next":
			var list := weeks()
			var at := list.find(scenario)
			_brief(str(list[mini(at + 1, list.size() - 1)].id))


# --- A week ---------------------------------------------------------------------

func _begin_week(id: String) -> void:
	scenario = _week(id)
	week_seed = int(scenario.get("seed", 0))
	if week_seed == 0:
		week_seed = _rng.randi_range(1, 1 << 30)
	coins = int(scenario.get("purse", Variations.rule("purse.start", 120)))
	if scenario.get("quick", false):
		coins = int(Variations.rule("purse.start", coins))
	day = 1
	plots.clear()
	for i in int(Variations.rule("pier.plots", 6)):
		plots.append(null)
	scene.build_plots(plots.size())
	totals = {"takings": 0, "served": 0, "missed": 0, "sold": {}, "day_takings": {}, "upkeep": 0, "restocks": 0, "start": coins}
	history = []
	bookings = {}
	chosen = 0
	selected = -1
	note = "Pick a stall card, then a plot, and build"
	# Games built on this one book crowds for days now, so the forecast can
	# show them: they send `crowd.booked` while this event is sent.
	phase = "planning"
	Variations.emit_event("week.planning", {"days": days(), "week": str(scenario.id), "quick": scenario.get("quick", false),
		"weeks": weeks().map(func(one: Dictionary) -> String: return str(one.id))})
	_morning()


func _morning() -> void:
	phase = "morning"
	sim = null
	_names = offered()
	chosen = clampi(chosen, 0, maxi(0, _names.size() - 1))
	spent_today.clear()
	bought_today.clear()
	for i in plots.size():
		spent_today.append(0)
		bought_today.append(plots[i].duplicate() if plots[i] != null else null)
	marked = plots.size() / 2 if band_today() else -1
	if band_today():
		note = "A band marches through today. Pick a plot and tap \"Band stops here\" to choose where it plays"
	Variations.emit_event("day.morning", {"day": day, "weather": weather_today()})
	_focus_pier.call_deferred()
	_keep("Day %d morning" % day)
	_refresh()


## With keys or a pad, something has to have focus to move from: the first
## plot, each morning, unless a button already has it.
func _focus_pier() -> void:
	if phase == "morning" and card_kind == "" and get_viewport().gui_get_focus_owner() == null and not scene.plot_buttons.is_empty():
		scene.plot_buttons[clampi(selected, 0, scene.plot_buttons.size() - 1)].grab_focus()


func _on_plot(index: int) -> void:
	if card_kind != "" or paused:
		return
	selected = index
	if phase == "morning" and plots[index] == null and _names.is_empty():
		note = "No stalls to build this week"
	_refresh()


func _choose_stall(index: int) -> void:
	if phase != "morning" or index < 0 or index >= _names.size():
		return
	chosen = index
	_refresh()


## What building `kind` on an empty plot would do, in words.
func _build_preview(index: int, kind: String) -> String:
	var stall := stall_facts(kind)
	var trial := plots.duplicate()
	trial[index] = {"kind": kind, "serve": 0, "sign": 0}
	var c := Sim.chance(Variations.rule("stalls", {}), trial, index, weather_today(), float(Variations.rule("variety.bonus", 0.12)))
	var lines := ["Build %s on plot %d for %d." % [stall.name, index + 1, stall.cost]]
	lines.append("Sells at %d to about %d%% who pass today (%s)%s." % [stall.price, roundi(c * 100.0), WEATHER_WORDS.get(weather_today(), ""),
		", +%d%% as the stalls beside it differ" % roundi(float(Variations.rule("variety.bonus", 0.12)) * 100.0) if Sim.varied(trial, index) else ", no bonus: a stall beside it is the same kind"])
	lines.append("Serves %d a day. Brings %d more visitors. Upkeep %d a day." % [Sim.capacity(stall, 0), roundi(Sim.pull(stall, 0) * float(Sim.WEATHER_CROWD.get(weather_today(), 1.0)) * crowd_on(day)), int(round(stall.upkeep * float(scenario.get("upkeep", 1.0))))])
	return "\n".join(lines)


func _upgrade_cost(plot: Dictionary, track: String) -> int:
	var stall := stall_facts(plot.kind)
	var level := int(plot.get(track, 0))
	return int(round(stall.cost * (0.6 if track == "serve" else 0.8) * (level + 1)))


func _sell_value(index: int) -> int:
	var plot: Dictionary = plots[index]
	var stall := stall_facts(plot.kind)
	var spent: int = stall.cost
	for track in ["serve", "sign"]:
		for level in int(plot.get(track, 0)):
			spent += int(round(stall.cost * (0.6 if track == "serve" else 0.8) * (level + 1)))
	return spent / 2


func _locked() -> bool:
	return Time.get_ticks_msec() < _locked_until


func _act(what: String) -> void:
	if _locked() or card_kind != "" or paused:
		return
	var index := selected
	if what == "restock":
		if phase == "open" and sim and sim.can_restock(index):
			var cost := sim.restock_cost(index)
			if cost > coins:
				note = "Restocking costs %d" % cost
			else:
				coins -= sim.restock(index)
				totals.restocks += cost
				note = "%s restocked for %d" % [stall_name(plots[index].kind), cost]
				_locked_until = Time.get_ticks_msec() + LOCK_MSEC
		_refresh()
		return
	if phase != "morning" or index < 0 or index >= plots.size():
		return
	match what:
		"build":
			if plots[index] != null or _names.is_empty():
				return
			var kind: String = _names[chosen]
			var cost: int = stall_facts(kind).cost
			if cost > coins:
				note = "%s costs %d and you have %d" % [stall_name(kind), cost, coins]
			else:
				coins -= cost
				spent_today[index] += cost
				plots[index] = {"kind": kind, "serve": 0, "sign": 0}
				note = "%s built on plot %d" % [stall_name(kind), index + 1]
				Variations.emit_event("stall.built", {"stall": kind, "level": 1})
				_locked_until = Time.get_ticks_msec() + LOCK_MSEC
		"serve", "sign":
			var plot: Variant = plots[index]
			if plot == null:
				return
			if int(plot.get(what, 0)) >= 2:
				note = "That is as good as it gets"
			else:
				var cost := _upgrade_cost(plot, what)
				if cost > coins:
					note = "That costs %d and you have %d" % [cost, coins]
				else:
					coins -= cost
					spent_today[index] += cost
					plot[what] = int(plot.get(what, 0)) + 1
					note = "%s: %s" % [stall_name(plot.kind), "faster service" if what == "serve" else "a brighter sign"]
					Variations.emit_event("stall.built", {"stall": str(plot.kind), "level": 1 + int(plot.serve) + int(plot.sign)})
					_locked_until = Time.get_ticks_msec() + LOCK_MSEC
		"undo":
			coins += spent_today[index]
			note = "Plot %d is back as it was this morning" % (index + 1)
			spent_today[index] = 0
			plots[index] = bought_today[index].duplicate() if bought_today[index] != null else null
			_locked_until = Time.get_ticks_msec() + LOCK_MSEC
		"sell":
			if plots[index] == null:
				return
			var back := _sell_value(index)
			coins += back
			note = "%s sold for %d" % [stall_name(plots[index].kind), back]
			plots[index] = null
			bought_today[index] = null
			spent_today[index] = 0
			_locked_until = Time.get_ticks_msec() + LOCK_MSEC
		"mark":
			marked = index
			note = "The band will stop by plot %d" % (index + 1)
	_keep("Day %d morning" % day)
	_refresh()


func _try_open() -> void:
	if phase != "morning" or card_kind != "" or paused:
		return
	if plots.all(func(p: Variant) -> bool: return p == null):
		_card("confirm", "Open with no stalls?", "Nobody can buy anything, so the day will take nothing.", [{"id": "back", "text": "Back to building"}, {"id": "open_anyway", "text": "Open anyway"}])
		return
	_open_day()


func _open_day() -> void:
	phase = "open"
	selected = -1
	_keep("Day %d morning" % day)
	sim = Sim.new()
	sim.stalls = Variations.rule("stalls", {})
	sim.plots = plots.duplicate(true)
	sim.weather = weather_today()
	sim.crowd_factor = crowd_on(day)
	sim.variety = float(Variations.rule("variety.bonus", 0.12))
	sim.base = int(Variations.rule("day.visitors", 14))
	sim.crowd_most = int(Variations.rule("pier.crowd_most", 180))
	var today: Array = []
	for booking: Dictionary in bookings.get(str(day), []):
		var one := booking.duplicate()
		if one.get("band", false):
			one.stop = marked
		today.append(one)
	sim.begin(day_seed(day), today)
	_step_left = 0.0
	_set_speed(speed)
	note = "Day %d: %d visitors on their way" % [day, sim.visitors]
	Variations.emit_event("day.opened", {"day": day})
	_refresh()


func day_seed(d: int) -> int:
	return hash([week_seed, d, "day"])


func _set_speed(s: int) -> void:
	speed = s
	_refresh()


func _skip() -> void:
	if phase == "open" and sim and not paused and card_kind == "":
		sim.finish()
		_drain()


func _process(delta: float) -> void:
	if _locked_until > 0 and not _locked():
		# The pause after a purchase is over: the buttons can be pressed again.
		_locked_until = 0
		_refresh()
	if not _armed and card_kind != "" and Time.get_ticks_msec() - _opened_at >= ARM_MSEC and not Input.is_anything_pressed():
		_armed = true
		var first: Button = null
		for button in _panel_buttons.get_children():
			button.disabled = not button.get_meta("enabled")
			if first == null and not button.disabled:
				first = button
		if first:
			first.grab_focus()
	if phase != "open" or sim == null or paused or card_kind != "":
		return
	_step_left += minf(delta, 0.1) * speed
	var steps := 0
	while _step_left >= Sim.STEP and not sim.done and steps < 600:
		sim.step()
		_step_left -= Sim.STEP
		steps += 1
	_drain()


## Takes what the day did since the screen last looked: coins, words, and,
## once it is over, the evening.
func _drain() -> void:
	for sale: Dictionary in sim.sales:
		coins += int(sale.amount)
		if scene.floaters.size() < 30:
			scene.floaters.append({"plot": sale.plot, "amount": sale.amount, "left": 0.9})
	sim.sales.clear()
	for words: String in sim.notes:
		_say(words)
	sim.notes.clear()
	if sim.done:
		_evening()
	else:
		_refresh()


func _say(words: String) -> void:
	note = words


func _evening() -> void:
	phase = "evening"
	var upkeep := 0
	for plot: Variant in plots:
		if plot != null:
			upkeep += upkeep_of(plot)
	coins -= upkeep
	var takings := sim.takings()
	totals.takings += takings
	totals.served += sim.served()
	totals.missed += sim.missed()
	totals.upkeep += upkeep
	totals.day_takings[str(day)] = takings
	var stalls_today := []
	var lines := []
	for i in plots.size():
		var r: Dictionary = sim.report[i]
		if plots[i] == null:
			continue
		var kind := str(plots[i].kind)
		totals.sold[kind] = int(totals.sold.get(kind, 0)) + int(r.sold)
		stalls_today.append({"plot": i, "kind": kind, "sold": r.sold, "missed": r.missed, "takings": r.takings, "upkeep": upkeep_of(plots[i])})
		var line := "%d %s: sold %d, +%d" % [i + 1, stall_name(kind), int(r.sold), int(r.takings)]
		if int(r.missed) > 0:
			line += ", missed %d (sold out)" % int(r.missed)
		line += ", upkeep %d" % upkeep_of(plots[i])
		lines.append(line)
	history.append({"day": day, "weather": weather_today(), "takings": takings, "upkeep": upkeep, "served": sim.served(),
		"missed": sim.missed(), "visitors": sim.visitors, "stalls": stalls_today})
	Variations.emit_event("day.closed", {"day": day, "takings": takings})
	var body := "%d visitors came; %d were served%s.\n" % [sim.visitors, sim.served(), (" and %d went without" % sim.missed()) if sim.missed() > 0 else ""]
	body += "\n".join(lines) if not lines.is_empty() else "No stalls, so nobody bought anything."
	body += "\nTakings %d, upkeep %d: %s%d today. Coins %d." % [takings, upkeep, "+" if takings - upkeep >= 0 else "", takings - upkeep, coins]
	if not scenario.get("quick", false):
		body += "\n" + goal_progress()
	var last := day >= days()
	_card("evening", "Day %d of %d: evening" % [day, days()], body, [{"id": "result" if last else "morning", "text": "See how the week went" if last else "Next morning"}])
	if not last:
		_keep_next()


## Saved at each evening as the next morning, so a relaunch carries on there.
func _keep_next() -> void:
	day += 1
	_keep("Day %d morning" % day)
	day -= 1


func metric() -> int:
	var kind := str(scenario.get("goal", {}).get("kind", "coins"))
	if kind.begins_with("sold:"):
		return int(totals.get("sold", {}).get(kind.get_slice(":", 1), 0))
	if kind.begins_with("day_takings:"):
		return int(totals.get("day_takings", {}).get(kind.get_slice(":", 1), 0))
	match kind:
		"takings":
			return int(totals.get("takings", 0))
		"served":
			return int(totals.get("served", 0))
		"purse", "coins":
			return coins
		"profit":
			return coins - int(totals.get("start", 0))
	return coins


func stars_for(value: int) -> int:
	var marks: Array = scenario.get("stars", [])
	var got := 0
	for mark: Variant in marks:
		if value >= int(mark):
			got += 1
	return got


func goal_progress() -> String:
	if scenario.get("quick", false):
		return "Coins %d" % coins
	var marks: Array = scenario.stars
	return "Goal: %d of %d%s" % [metric(), int(marks[0]), "  ★".repeat(stars_for(metric())) if stars_for(metric()) > 0 else ""]


func _result() -> void:
	phase = "result"
	var value := metric()
	var stars := stars_for(value)
	var id := str(scenario.id)
	var record: Dictionary = records.get(id, {})
	var first_time := not record.has("best")
	var better := first_time or value > int(record.get("best", 0))
	records[id] = {"stars": maxi(stars, int(record.get("stars", 0))), "best": value if better else int(record.best)}
	_run = null
	Variations.emit_event("week.ended", {"coins": coins, "week": id, "stars": stars})
	_save("%s done" % scenario.name)
	var lines := []
	if scenario.get("quick", false):
		lines.append("You finish with %d coins.%s" % [coins, " A new best!" if better and not first_time else ""])
		if not better:
			lines.append("Best %d." % int(record.best))
	else:
		lines.append("%s: %d of %d." % [goal_words(), value, int(scenario.stars[0])])
		lines.append("Stars: %s" % ("★".repeat(stars) + "☆".repeat(3 - stars)))
		lines.append("For more stars: %s." % ", ".join(scenario.stars.map(func(n: int) -> String: return str(n))))
	var best_day: Dictionary = {}
	for one: Dictionary in history:
		if best_day.is_empty() or int(one.takings) > int(best_day.takings):
			best_day = one
	if not best_day.is_empty():
		lines.append("Best day: day %d, %d taken." % [int(best_day.day), int(best_day.takings)])
	lines.append("In all: %d taken, %d served, %d missed, %d upkeep." % [int(totals.takings), int(totals.served), int(totals.missed), int(totals.upkeep)])
	var choices := [{"id": "again", "text": "Play this week again"}]
	var list := weeks()
	var at := list.find(scenario)
	if at >= 0 and at + 1 < list.size() and unlocked(at + 1):
		choices.append({"id": "next", "text": "Next week: %s" % list[at + 1].name})
	choices.append({"id": "menu", "text": "All weeks"})
	# A fresh start: nothing chosen from this week carries into the next.
	chosen = 0
	selected = -1
	_card("result", "The week is done" if stars > 0 or scenario.get("quick", false) else "Not this time", "\n".join(lines), choices)


func _pause_game() -> void:
	if card_kind != "" or not phase in ["morning", "open"]:
		return
	paused = true
	var keys := "" if DisplayServer.get_name() in ["Android", "iOS"] else "\nEsc or P carries on. O opens the pier; 1 to %d pick a stall." % maxi(1, _names.size())
	_card("pause", "Paused", "%s, day %d of %d.%s" % [scenario.get("name", ""), day, days(), keys], [{"id": "resume", "text": "Carry on"}, {"id": "restart", "text": "Start this week again"}, {"id": "menu", "text": "All weeks"}])
	Variations.emit_event("game.paused", {})


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if phase == "open" and not paused and card_kind == "":
			_pause_game()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code in [KEY_ESCAPE, KEY_P]:
		if card_kind == "pause" and _armed:
			_chose("resume")
		elif card_kind == "":
			_pause_game()
		get_viewport().set_input_as_handled()
		return
	if card_kind != "" or paused:
		return
	if code == KEY_O and phase == "morning":
		_try_open()
		get_viewport().set_input_as_handled()
	elif code >= KEY_1 and code <= KEY_9:
		_choose_stall(code - KEY_1)
		get_viewport().set_input_as_handled()


# --- Showing the state -------------------------------------------------------

func _refresh() -> void:
	if ui == null:
		return
	var playing := phase in ["morning", "open", "evening", "result"]
	_pause.disabled = not phase in ["morning", "open"]
	_title.text = "%s · Day %d of %d · %s" % [scenario.get("name", "Pier Row"), day, days(), WEATHER_WORDS.get(weather_today(), "")] if playing else str(Variations.rule("title", "Pier Row"))
	_coins.text = "◆ %d" % coins if playing else ""
	_goal.text = ""
	if playing:
		if scenario.get("quick", false):
			_goal.text = "As many coins as you can in %d days" % days()
		else:
			var got := stars_for(metric())
			_goal.text = "%s: %d so far%s" % [goal_words(), metric(), ("  " + "★".repeat(got)) if got > 0 else ""]
	_forecast.queue_redraw()
	# The stall cards.
	if _tray_buttons.size() != _names.size() or _tray_buttons.any(func(b: Button) -> bool: return not is_instance_valid(b)):
		for b in _tray_buttons:
			if is_instance_valid(b):
				b.queue_free()
		_tray_buttons.clear()
		for i in _names.size():
			var b := _button("", 14)
			b.toggle_mode = true
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 52)
			var index := i
			b.pressed.connect(func() -> void: _choose_stall(index))
			_tray.add_child(b)
			_tray_buttons.append(b)
	for i in _tray_buttons.size():
		var stall := stall_facts(_names[i])
		var like := Sim.liking(stall, weather_today())
		var mood := "" if is_equal_approx(like, 1.0) else ("  %s ×%s" % [WEATHER_WORDS.get(weather_today(), ""), str(snappedf(like, 0.1))])
		_tray_buttons[i].text = "%d %s  %d\nsells %d%s" % [i + 1, stall.name, stall.cost, stall.price, mood]
		_tray_buttons[i].set_pressed_no_signal(i == chosen)
		_tray_buttons[i].disabled = phase != "morning" or card_kind != ""
	_tray.visible = phase == "morning"
	# What the selected plot can do.
	_wanted = []
	var words := note
	if phase == "morning" and selected >= 0:
		var plot: Variant = plots[selected]
		if plot == null:
			if not _names.is_empty():
				words = _build_preview(selected, _names[chosen])
				_action("Build %d" % stall_facts(_names[chosen]).cost, "build", stall_facts(_names[chosen]).cost <= coins)
		else:
			words = _plot_words(selected)
			for track in ["serve", "sign"]:
				if int(plot.get(track, 0)) < 2:
					var cost := _upgrade_cost(plot, track)
					_action("%s %d" % ["Faster" if track == "serve" else "Sign", cost], track, cost <= coins)
			_action("Sell +%d" % _sell_value(selected), "sell", true)
		if spent_today.size() > selected and spent_today[selected] > 0:
			_action("Undo +%d" % spent_today[selected], "undo", true)
		if band_today():
			_action("Band stops here" if marked != selected else "Band stop ✓", "mark", marked != selected)
	elif phase == "open" and selected >= 0 and sim and plots[selected] != null:
		words = _day_words(selected)
		if sim.can_restock(selected):
			_action("Restock %d" % sim.restock_cost(selected), "restock", sim.restock_cost(selected) <= coins)
	_info.text = words
	_show_actions()
	_open.visible = phase == "morning"
	_open.disabled = card_kind != "" or paused
	for b in _speed_buttons:
		b.visible = phase == "open"
		b.disabled = card_kind != "" or paused
	if _speed_buttons.size() >= 2:
		_speed_buttons[0].set_pressed_no_signal(speed == 1)
		_speed_buttons[1].set_pressed_no_signal(speed == 3)
	if phase == "open" and sim:
		_progress.text = "Visitors %d of %d · served %d · missed %d" % [sim.arrived, sim.visitors, sim.served(), sim.missed()]
	elif phase == "morning":
		_progress.text = "Today: about %d visitors" % Sim.crowd(Variations.rule("stalls", {}), plots, int(Variations.rule("day.visitors", 14)), weather_today(), crowd_on(day), int(Variations.rule("pier.crowd_most", 180)))
	else:
		_progress.text = ""
	_go.visible = playing
	_inspector.visible = playing


func _action(text: String, id: String, enabled: bool) -> void:
	_wanted.append([text, id, enabled and not _locked() and card_kind == "" and not paused])


## Makes the action buttons, only when they change: while the pier is open
## the screen is refreshed every frame, and a button made anew each frame
## could never be pressed. A key player's focus moves to the new button of the
## same kind, or to the plot.
func _show_actions() -> void:
	if _wanted == _shown:
		return
	_shown = _wanted.duplicate(true)
	var focused := get_viewport().gui_get_focus_owner()
	var had := str(focused.get_meta("id")) if focused != null and focused.get_parent() == _actions else ""
	for child in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	for one: Array in _wanted:
		var b := _button(one[0], 15)
		b.disabled = not one[2]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id: String = one[1]
		b.set_meta("id", id)
		b.pressed.connect(func() -> void: _act(id))
		_actions.add_child(b)
	if had != "":
		var again: Button = action_buttons().get(had)
		if again and not again.disabled:
			again.grab_focus()
		elif selected >= 0 and selected < scene.plot_buttons.size():
			scene.plot_buttons[selected].grab_focus()


func action_buttons() -> Dictionary:
	var out := {}
	for b in _actions.get_children():
		if not b.is_queued_for_deletion():
			out[b.get_meta("id")] = b
	return out


func _plot_words(index: int) -> String:
	var plot: Dictionary = plots[index]
	var stall := stall_facts(plot.kind)
	var c := Sim.chance(Variations.rule("stalls", {}), plots, index, weather_today(), float(Variations.rule("variety.bonus", 0.12)))
	var lines := ["%s on plot %d: sells at %d to about %d%% who pass today%s." % [stall.name, index + 1, stall.price, roundi(c * 100.0),
		" (with the variety bonus)" if Sim.varied(plots, index) else ""]]
	lines.append("Serves %d a day%s. Upkeep %d." % [Sim.capacity(stall, int(plot.serve)),
		" (faster: %d)" % Sim.capacity(stall, int(plot.serve) + 1) if int(plot.serve) < 2 else "", upkeep_of(plot)])
	if int(plot.sign) < 2:
		lines.append("A brighter sign: +8%% buying and %d more visitors." % roundi(stall.draw * 0.5))
	if not history.is_empty():
		for one: Dictionary in history[-1].stalls:
			if int(one.plot) == index:
				lines.append("Yesterday: sold %d, missed %d." % [int(one.sold), int(one.missed)])
	return "\n".join(lines)


func _day_words(index: int) -> String:
	var r: Dictionary = sim.report[index]
	var words := "%s today: sold %d, +%d. %d left to sell." % [stall_name(plots[index].kind), int(r.sold), int(r.takings), int(sim.left[index])]
	if sim.can_restock(index):
		words += "\nSold out: restock to serve more today."
	elif int(r.missed) > 0:
		words += " Missed %d." % int(r.missed)
	return words


# --- Saving -------------------------------------------------------------------

func _keep(label: String) -> void:
	if scenario.is_empty():
		return
	_run = {"scenario": str(scenario.id), "day": day, "coins": coins, "plots": plots.duplicate(true), "totals": totals.duplicate(true),
		"bookings": bookings.duplicate(true), "history": history.duplicate(true), "seed": week_seed, "marked": marked}
	_save("%s, %s" % [scenario.get("name", ""), label])


## Saves, unless the save is from a newer Pier Row: that one is left alone.
func _save(label: String) -> void:
	if _blocked == null:
		Variations.checkpoint(label)


func _resume() -> void:
	var run: Dictionary = _run
	scenario = _week(str(run.scenario))
	week_seed = int(run.get("seed", scenario.get("seed", 1)))
	day = clampi(int(run.get("day", 1)), 1, days())
	coins = int(run.get("coins", 0))
	plots.clear()
	var given: Array = run.get("plots", []) if run.get("plots") is Array else []
	var kinds: Dictionary = Variations.rule("stalls", {})
	for i in int(Variations.rule("pier.plots", 6)):
		var p: Variant = given[i] if i < given.size() else null
		if p is Dictionary and kinds.has(str(p.get("kind", ""))):
			plots.append({"kind": str(p.kind), "serve": clampi(int(p.get("serve", 0)), 0, 2), "sign": clampi(int(p.get("sign", 0)), 0, 2)})
		else:
			plots.append(null)
	scene.build_plots(plots.size())
	totals = run.get("totals", {}) if run.get("totals") is Dictionary else {}
	for key in ["takings", "served", "missed", "upkeep", "restocks"]:
		totals[key] = int(totals.get(key, 0))
	totals.start = int(totals.get("start", scenario.get("purse", 0)))
	totals.sold = totals.get("sold", {}) if totals.get("sold") is Dictionary else {}
	totals.day_takings = totals.get("day_takings", {}) if totals.get("day_takings") is Dictionary else {}
	bookings = run.get("bookings", {}) if run.get("bookings") is Dictionary else {}
	history = run.get("history", []) if run.get("history") is Array else []
	selected = -1
	chosen = 0
	note = "Carrying on from the morning of day %d" % day
	_morning()


## What is saved: records for each week and the week in progress.
func _snapshot() -> Variant:
	if _blocked != null:
		return _blocked
	return {"version": SAVE_VERSION, "records": records.duplicate(true), "run": _run}


func _load() -> void:
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded("pier-row", null)
	if saved == null:
		return
	if not saved is Dictionary or not saved.get("version") is int:
		_notice = "The save couldn't be read, so this is a fresh start."
		return
	if saved.version > SAVE_VERSION:
		_blocked = saved
		_notice = "This save is from a newer Pier Row. It is left as it is, and nothing here is saved over it."
		return
	if saved.version < SAVE_VERSION:
		_notice = "This save is from an older Pier Row, so this is a fresh start."
		return
	if saved.get("records") is Dictionary:
		for id in saved.records:
			var r: Variant = saved.records[id]
			if r is Dictionary:
				records[str(id)] = {"stars": clampi(int(r.get("stars", 0)), 0, 3), "best": int(r.get("best", 0))}
	if saved.get("run") is Dictionary and not _week(str(saved.run.get("scenario", ""))).is_empty():
		_run = saved.run


## The forecast: one chip a day, today's lit, with a mark on a day a crowd is
## booked for.
class Forecast extends Control:
	var game: Control

	func _draw() -> void:
		if game.scenario.is_empty() or not game.phase in ["morning", "open", "evening", "result", "planning"]:
			return
		var n: int = game.days()
		var gap := 4.0
		var wide := minf(110.0, (size.x - gap * (n - 1)) / n)
		var font := ThemeDB.fallback_font
		for d in range(1, n + 1):
			var r := Rect2((d - 1) * (wide + gap), 0, wide, size.y)
			var today: bool = d == game.day
			var past: bool = d < game.day
			draw_rect(r, Color(Jewel.AMETHYST, 0.5 if today else (0.12 if past else 0.25)))
			if today:
				draw_rect(r, Jewel.CITRINE, false, 2.0)
			var weather: String = game.weather_on(d)
			_icon(Vector2(r.position.x + 14, r.get_center().y), weather)
			var text := "Day %d" % d if wide >= 84.0 else "%d" % d
			if game.crowd_on(d) > 1.05:
				text += " ×%s" % str(snappedf(game.crowd_on(d), 0.1))
			draw_string(font, Vector2(r.position.x + 26, r.position.y + 19), text, HORIZONTAL_ALIGNMENT_LEFT, wide - 28, 14, Jewel.PEARL)
			var sub: String = game.WEATHER_WORDS.get(weather, weather)
			var booked: Array = game.bookings.get(str(d), [])
			if booked.any(func(b: Dictionary) -> bool: return b.get("band", false)):
				sub = "Band"
				draw_rect(Rect2(r.position.x, r.end.y - 5, r.size.x, 5), Jewel.RUBY)
			elif not booked.is_empty():
				sub = "+crowd"
			if wide >= 84.0 or sub == "Band":
				draw_string(font, Vector2(r.position.x + (26 if wide >= 84.0 else 2), r.position.y + 37), sub, HORIZONTAL_ALIGNMENT_LEFT, wide - (28 if wide >= 84.0 else 4), 14, Color(Jewel.PEARL, 0.85))


	func _icon(at: Vector2, weather: String) -> void:
		match weather:
			"sun":
				draw_circle(at, 7, Jewel.CITRINE)
			"rain":
				draw_circle(at + Vector2(0, -3), 7, Color(Jewel.PEARL, 0.7))
				for k in 3:
					draw_line(at + Vector2(-4 + k * 4, 4), at + Vector2(-6 + k * 4, 10), Jewel.AQUA, 1.5)
			"wind":
				for k in 3:
					draw_line(at + Vector2(-8, -5 + k * 5), at + Vector2(6 - k * 3, -5 + k * 5), Jewel.PEARL, 1.5)
			"family":
				draw_circle(at + Vector2(-4, -4), 3, Jewel.PEARL)
				draw_circle(at + Vector2(4, -2), 2.5, Jewel.PEARL)
				draw_rect(Rect2(at + Vector2(-7, 0), Vector2(6, 8)), Jewel.RUBY)
				draw_rect(Rect2(at + Vector2(2, 1), Vector2(5, 6)), Jewel.AQUA)
			_:
				draw_circle(at, 6, Color(Jewel.CITRINE, 0.6))
				draw_circle(at + Vector2(3, 2), 6, Color(Jewel.PEARL, 0.8))
