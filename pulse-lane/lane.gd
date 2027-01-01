extends Control
## Pulse Lane: hop the blocks and duck the bars, on the beat.
##
## Each note is judged by when it is tapped, against the beat it is drawn on:
## Perfect, Good, Early or Late, or a Miss when it goes by. The song clock is
## the engine's own clock, not the frame count, so a slow frame never moves a
## beat; the music is made a little ahead to cover the sound's delay, and a
## player's own delay can be measured once under Settings.
##
## Keys: Space, Up, W or J hop; Down, S or F duck; Esc or P pauses; arrows,
## Tab and Enter move through the cards. On a touch screen, the two big
## buttons at the bottom.

const Charts := preload("charts.gd")
const Judge := preload("judge.gd")
const Synth := preload("synth.gd")
const Stage := preload("stage.gd")
const SAVE_VERSION := 2
const ARM_MSEC := 400
const COUNT_IN := 4             # beats before the first step
const REWIND := 2.0             # beats played again after a pause
const HOP_KEYS := [KEY_SPACE, KEY_UP, KEY_W, KEY_J]
const DUCK_KEYS := [KEY_DOWN, KEY_S, KEY_F]
const WORDS := {"perfect": "Perfect", "good": "Good", "early": "Early", "late": "Late", "miss": "Miss"}

var phase := "menu"            # menu, brief, play, result, settings, calibrate
var paused := false
var chart: Dictionary = {}
var judge := Judge.new()
var synth := Synth.new()
var practice := false
var assist := false
var loop_from := 0.0
var loop_to := 0.0
var loops := 0
var last_round := 0.0          # practice: how the last round went, 0 to 1
var hop_at := -99.0
var duck_at := -99.0
var records := {}
var offset_ms := 0.0           # the player's own delay, from Settings
var muted := false
var reduced := false
var _start_usec := 0
var _paused_at := 0.0
var _rate := 1.0
var _done := false
var _last_beat := -99
var _section := -1
var _blocked: Variant = null
var _notice := ""
var _calibration: Array = []   # tap offsets in seconds
var _calibrate_beats := 0

# Sound.
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _audio_t := 0.0

# The screen.
var ui: Control
var stage: Stage
var cards: Control
var _u := 1.0
var _stack: VBoxContainer
var _title: Label
var _score: Label
var _progress: ProgressBar
var _pause: Button
var _legend: Label
var _pads: HBoxContainer
var hop_button: Button
var duck_button: Button
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_buttons: GridContainer
var _scroll: ScrollContainer
var _shade: ColorRect
var card_kind := ""
var _armed := false
var _opened_at := 0
var _quiet_since := 0


func _ready() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = Synth.RATE
	stream.buffer_length = 0.1
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	add_child(_player)
	_load()
	_build_ui()
	get_viewport().size_changed.connect(_fit)
	_fit()
	Variations.save_part("pulse-lane", _snapshot)
	_menu()


# --- Charts ---------------------------------------------------------------------

func all_charts() -> Array:
	var given: Variant = Variations.rule("charts", Charts.ALL)
	var out: Array = (given if given is Array else Charts.ALL).duplicate()
	var track: Variant = Variations.rule("song.track", [])
	if track is Array and not track.is_empty():
		out.append(Charts.classic(track, float(Variations.rule("song.bpm", 112.0))))
	return out


func lane_of(one: Dictionary) -> Dictionary:
	for lane: Dictionary in Variations.rule("lanes", Charts.LANES):
		if str(lane.id) == str(one.get("lane", "")):
			return lane
	return {"id": "extra", "name": "Extras", "colour": "f6b93b", "root": 57, "scale": [0, 3, 5, 7, 10]}


func accent() -> Color:
	return Color(str(lane_of(chart).colour)) if not chart.is_empty() else Jewel.AMETHYST


func _chart(id: String) -> Dictionary:
	for one: Dictionary in all_charts():
		if str(one.id) == id:
			return one
	return {}


func unlocked(index: int) -> bool:
	var list := all_charts()
	if index <= 0 or str(list[index].get("lane")) == "extra" or Variations.rule("charts.open", false):
		return true
	return records.get(str(list[index - 1].id), {}).get("medal", "") != ""


func beat_len() -> float:
	return 60.0 / float(chart.get("bpm", 120))


# --- The clock --------------------------------------------------------------------

## Song time in seconds from the chart's first step: the engine's clock, held
## still while paused, slowed in practice.
func song_time() -> float:
	if phase == "calibrate":
		return _calibrate_time()
	if paused or phase != "play":
		return _paused_at
	return (Time.get_ticks_usec() - _start_usec) / 1000000.0 * _rate


func _set_time(t: float) -> void:
	_paused_at = t
	_start_usec = Time.get_ticks_usec() - int(t / _rate * 1000000.0)


## A tap's time, less the player's own delay.
func tap_time() -> float:
	return song_time() - offset_ms / 1000.0


# --- The screen -------------------------------------------------------------------

func _units() -> float:
	var screen := get_viewport().get_visible_rect().size
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(get_window().size) / maxf(1.0, density)
	return clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0


func touch() -> bool:
	return DisplayServer.get_name() in ["Android", "iOS"]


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


func _button(text: String, points := 16, colour := Jewel.AMETHYST) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(48, 48)
	button.add_theme_font_size_override("font_size", points)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := _box(Color(colour, 0.4) if state == "normal" else Color(colour, 0.65), 10, 6)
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
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		button.add_theme_color_override(key, Jewel.PEARL)
	button.add_theme_color_override("font_pressed_color", Jewel.CITRINE)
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
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_stack.add_child(bar)
	_pause = _button("II", 18)
	_pause.tooltip_text = "Pause (Esc)"
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.pressed.connect(_pause_game)
	bar.add_child(_pause)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	bar.add_child(words)
	_title = _label(16, Jewel.PEARL)
	_title.clip_text = true
	words.add_child(_title)
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size = Vector2(0, 10)
	_progress.add_theme_stylebox_override("background", _box(Color(Jewel.AMETHYST, 0.25), 5, 0))
	_progress.add_theme_stylebox_override("fill", _box(Jewel.CITRINE, 5, 0))
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_progress)
	_score = _label(18, Jewel.CITRINE)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(_score)
	stage = Stage.new()
	stage.game = self
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 180)
	_stack.add_child(stage)
	_legend = _label(14, Color(Jewel.PEARL, 0.8), true)
	_legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legend.text = "Hop: Space, Up or W     Duck: Down or S     Pause: Esc"
	_stack.add_child(_legend)
	_pads = HBoxContainer.new()
	_pads.add_theme_constant_override("separation", 12)
	_stack.add_child(_pads)
	duck_button = _button("▼  Duck", 22, Jewel.AQUA)
	hop_button = _button("▲  Hop", 22, Jewel.AMETHYST)
	for pad: Button in [duck_button, hop_button]:
		pad.focus_mode = Control.FOCUS_NONE
		pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pad.custom_minimum_size = Vector2(0, 88)
		# On the press itself, not the release: the moment counts.
		pad.button_down.connect(_on_pad.bind("h" if pad == hop_button else "d"))
		_pads.add_child(pad)
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	_shade = ColorRect.new()
	_shade.color = Color(Jewel.INK, 0.8)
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
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	inside.add_child(_scroll)
	_panel_buttons = GridContainer.new()
	_panel_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_buttons.add_theme_constant_override("h_separation", 8)
	_panel_buttons.add_theme_constant_override("v_separation", 8)
	_scroll.add_child(_panel_buttons)


func _fit() -> void:
	_u = _units()
	ui.scale = Vector2(_u, _u)
	var view := get_viewport().get_visible_rect().size / _u
	ui.size = view
	_stack.position = Vector2(8, 4)
	_stack.size = view - Vector2(16, 8)
	var tall := view.x < view.y
	stage.custom_minimum_size = Vector2(0, 180 if tall else 150)
	for pad: Button in [duck_button, hop_button]:
		pad.custom_minimum_size = Vector2(0, 96 if tall else 64)
	_shade.size = view
	_fit_panel()
	_refresh()


func _fit_panel() -> void:
	var view := ui.size
	var width := minf(view.x - 24.0, 560.0)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel_buttons.columns = 1 if width < 420.0 or _panel_buttons.get_child_count() > 3 else maxi(1, _panel_buttons.get_child_count())
	var buttons_tall := _panel_buttons.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(0, buttons_tall)
	_panel.reset_size()
	var most := view.y - 24.0
	var tall := _panel.get_combined_minimum_size().y
	if tall > most:
		_scroll.custom_minimum_size = Vector2(0, maxf(104.0, buttons_tall - (tall - most)))
	_panel.reset_size()
	_panel.size = Vector2(width, _panel.get_combined_minimum_size().y)
	_panel.position = Vector2((view.x - width) / 2.0, maxf(12.0, (view.y - _panel.size.y) * 0.45))


func _refresh() -> void:
	if ui == null:
		return
	var playing := phase == "play" or phase == "calibrate"
	_title.text = "%s · %s%s" % [lane_of(chart).name, chart.name, "  (practice ×%s)" % str(_rate) if practice else ""] if not chart.is_empty() and phase != "calibrate" else ("Timing" if phase == "calibrate" else "Pulse Lane")
	_pause.disabled = phase != "play"
	_pads.visible = playing
	_legend.visible = playing and not touch()
	if phase == "play" and not chart.is_empty():
		_progress.value = clampf(song_time() / maxf(0.01, Charts.beats(chart) * beat_len()), 0.0, 1.0) * 100.0
		var shown := judge.judged()
		_score.text = "%d%%  ×%d" % [roundi(judge.accuracy(shown) * 100.0) if shown > 0 else 100, judge.combo]
	else:
		_progress.value = 0.0
		_score.text = ""


# --- Cards --------------------------------------------------------------------

## Shows a card. Its buttons take a press only once it has been up a moment
## and every key is let go, so nothing held from play can pick one.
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
	_armed = false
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


func _medal_words(id: String) -> String:
	var r: Dictionary = records.get(id, {})
	if not r.has("best"):
		return "Not played yet"
	var medal := str(r.get("medal", ""))
	return "%s%d%%%s" % [(medal.capitalize() + " · ") if medal != "" else "", roundi(float(r.best) * 100.0), " · full combo" if r.get("full", false) else ""]


func _menu() -> void:
	phase = "menu"
	paused = false
	chart = {}
	_stop_sound()
	var choices := []
	var list := all_charts()
	for i in list.size():
		var one: Dictionary = list[i]
		var open := unlocked(i)
		choices.append({"id": "chart:%s" % one.id, "text": "%s: %s\n%s" % [lane_of(one).name, one.name,
			_medal_words(str(one.id)) if open else "Locked: a medal on the one before opens it"], "enabled": open})
	choices.append({"id": "settings", "text": "Settings: sound, effects, timing"})
	var body := "Hop the blocks and duck the bars as they reach the line."
	if _notice != "":
		body = _notice + "\n" + body
		_notice = ""
	_card("menu", str(Variations.rule("title", "Pulse Lane")), body, choices)


func _brief(id: String) -> void:
	phase = "brief"
	chart = _chart(id)
	var notes := Charts.notes(chart)
	var hops := notes.filter(func(n: Dictionary) -> bool: return n.kind == "h").size()
	var body := "%s\n%d beats a minute, %d blocks and %d bars, %d seconds.\nMedals: bronze at 60%%, silver at 80%%, gold at 92%%." % [
		str(chart.get("about", "")), int(chart.bpm), hops, notes.size() - hops, roundi(Charts.beats(chart) * beat_len())]
	var r: Dictionary = records.get(id, {})
	if r.has("best"):
		body += "\nYour best: %s." % _medal_words(id)
	var choices := [{"id": "play", "text": "Play"}]
	var bars := int(ceil(Charts.beats(chart) / 4.0))
	for s in range(0, bars, 3):
		choices.append({"id": "practice:%d" % s, "text": "Practice bars %d to %d, slower" % [s + 1, mini(s + 3, bars)]})
	choices.append({"id": "menu", "text": "Back"})
	_card("brief", str(chart.name), body, choices)


func _settings() -> void:
	phase = "settings"
	_card("settings", "Settings", "Timing offset: %+d ms. If your taps are judged late every time, measure it." % roundi(offset_ms), [
		{"id": "calibrate", "text": "Measure my timing"},
		{"id": "offset:-10", "text": "Offset −10 ms"},
		{"id": "offset:10", "text": "Offset +10 ms"},
		{"id": "mute", "text": "Sound: %s" % ("off" if muted else "on")},
		{"id": "reduced", "text": "Effects: %s" % ("reduced" if reduced else "full")},
		{"id": "menu", "text": "Back"}])


func _chose(id: String) -> void:
	var kind := card_kind
	_close_card()
	if kind == "pause":
		match id:
			"resume":
				_resume_play()
			"restart":
				_begin(practice, _section)
			"menu":
				_menu()
		return
	if id.begins_with("chart:"):
		_brief(id.get_slice(":", 1))
		return
	if id.begins_with("practice:"):
		_begin(true, int(id.get_slice(":", 1)))
		return
	if id.begins_with("offset:"):
		offset_ms = clampf(offset_ms + float(id.get_slice(":", 1)), -250.0, 250.0)
		_save("Settings")
		_settings()
		return
	match id:
		"play":
			_begin(false, -1)
		"again":
			_begin(practice, _section)
		"next":
			var list := all_charts()
			var at := list.find(chart)
			_brief(str(list[mini(at + 1, list.size() - 1)].id))
		"menu":
			_menu()
		"brief":
			_brief(str(chart.id))
		"settings":
			_settings()
		"mute":
			muted = not muted
			_save("Settings")
			_settings()
		"reduced":
			reduced = not reduced
			_save("Settings")
			_settings()
		"calibrate":
			_calibrate()


# --- Playing ------------------------------------------------------------------

## Starts the chart from its count-in, with nothing left over from before.
func _begin(as_practice: bool, section: int) -> void:
	phase = "play"
	paused = false
	practice = as_practice
	assist = as_practice
	_section = section
	_rate = 0.75 if as_practice else 1.0
	judge = Judge.new()
	judge.setup(Charts.notes(chart))
	judge.widen = 1.5 if assist else 1.0
	loop_from = 0.0
	loop_to = Charts.beats(chart) * beat_len()
	if as_practice and section >= 0:
		loop_from = section * 4 * beat_len()
		loop_to = minf(loop_to, (section + 3) * 4 * beat_len())
	loops = 0
	hop_at = -99.0
	duck_at = -99.0
	_done = false
	_last_beat = -99
	stage.popups.clear()
	_start_sound()
	_set_time(loop_from - COUNT_IN * beat_len())
	Variations.emit_event("song.started", {"chart": str(chart.id), "practice": practice})
	_refresh()


func _start_sound() -> void:
	var tune: Array = Variations.rule("song.notes", []) if str(chart.id) == "classic" else []
	synth.setup(chart, lane_of(chart), tune)
	synth.volume = 0.0 if muted else float(Variations.rule("song.volume", 0.5))
	synth.dull = 0.0
	# A fresh stream, so nothing from the last play is still waiting to sound.
	_player.stop()
	_player.play()
	_playback = _player.get_stream_playback()
	_audio_t = -1e9


func _stop_sound() -> void:
	_player.stop()
	_playback = null


func _on_pad(kind: String) -> void:
	if phase == "play" and not paused and card_kind == "":
		_tap(kind)
	elif phase == "calibrate" and card_kind == "":
		_calibrate_tap()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code in [KEY_ESCAPE, KEY_P]:
		if card_kind == "pause" and _armed:
			_chose("resume")
		elif phase == "play" and card_kind == "":
			_pause_game()
		elif phase == "calibrate":
			_menu()
		get_viewport().set_input_as_handled()
		return
	if card_kind != "" or paused:
		return
	if phase == "play":
		if code in HOP_KEYS:
			_tap("h")
			get_viewport().set_input_as_handled()
		elif code in DUCK_KEYS:
			_tap("d")
			get_viewport().set_input_as_handled()
	elif phase == "calibrate" and (code in HOP_KEYS or code in DUCK_KEYS):
		_calibrate_tap()
		get_viewport().set_input_as_handled()


func _tap(kind: String) -> void:
	var t := tap_time()
	if kind == "h":
		hop_at = song_time()
	else:
		duck_at = song_time()
	if t < loop_from - judge.OK * judge.widen:
		return              # in the count-in: nothing to judge yet
	var got := judge.tap(kind, t)
	if got.is_empty():
		return
	_show(got.index, got.result, got.off)


func _show(index: int, result: String, off: float) -> void:
	var words: String = WORDS[result]
	if result in ["good", "early", "late"]:
		words += " %+d ms" % roundi(off * 1000.0)
	var colour: Color = {"perfect": Jewel.CITRINE, "good": Jewel.AQUA, "early": Jewel.PEARL, "late": Jewel.PEARL, "miss": Jewel.RUBY}[result]
	stage.say(words, colour)
	if result == "miss":
		synth.dull = 1.0
	Variations.emit_event("obstacle.passed", {"index": index, "clean": result in ["perfect", "good"], "streak": judge.combo,
		"judgement": result, "offset_ms": roundi(off * 1000.0)})


func _process(delta: float) -> void:
	# A card takes a press once it has been up a moment and every key has
	# been let go for a moment too: a key held through the end of a song,
	# let go and tapped again at once, can't pick anything.
	if Input.is_anything_pressed():
		_quiet_since = Time.get_ticks_msec()
	if not _armed and card_kind != "" and Time.get_ticks_msec() - maxi(_opened_at, _quiet_since) >= ARM_MSEC and not Input.is_anything_pressed():
		_armed = true
		var first: Button = null
		for button in _panel_buttons.get_children():
			button.disabled = not button.get_meta("enabled")
			if first == null and not button.disabled:
				first = button
		if first:
			first.grab_focus()
	synth.dull = maxf(0.0, synth.dull - delta * 3.0)
	if phase == "calibrate":
		_calibrate_step()
	if phase == "play" and not paused and card_kind == "":
		_play_step()
	_fill()
	_refresh()


func _play_step() -> void:
	var now := song_time()
	var beat := int(floor(now / beat_len()))
	if beat != _last_beat:
		_last_beat = beat
		if beat >= 0:
			Variations.emit_event("beat", {"index": beat})
	for index in judge.advance(now - offset_ms / 1000.0):
		_show(index, "miss", 0.0)
	if now >= loop_to + beat_len():
		if practice:
			# Round again: the loop's notes wait once more, after a count-in.
			loops += 1
			var round_notes := judge.notes.filter(func(n: Dictionary) -> bool: return float(n.t) >= loop_from - 0.001 and float(n.t) < loop_to - 0.001)
			var got: int = round_notes.reduce(func(sum: int, n: Dictionary) -> int: return sum + int(Judge.POINTS.get(n.result, 0)), 0)
			last_round = float(got) / maxf(1.0, round_notes.size() * 100.0)
			judge.reopen(loop_from, loop_to)
			_set_time(loop_from - COUNT_IN * beat_len())
			_audio_t = -1e9
			stage.say("Round %d: %d%%. Again!" % [loops, roundi(last_round * 100.0)], Jewel.AQUA)
		elif not _done:
			_done = true
			_result()


## Makes the sound just ahead of the song, by the sound's own delay, so a
## beat is heard as its note reaches the line.
func _fill() -> void:
	if _playback == null:
		return
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	var ahead := AudioServer.get_output_latency() + AudioServer.get_time_to_next_mix()
	var want := song_time() + ahead * _rate
	if not phase in ["play", "calibrate"] or paused:
		for i in frames:
			_playback.push_frame(Vector2.ZERO)
		return
	if absf(_audio_t - want) > 0.06:
		_audio_t = want
	var step := _rate / Synth.RATE
	for i in frames:
		var s := synth.sample(_audio_t)
		_playback.push_frame(Vector2(s, s))
		_audio_t += step


func _pause_game() -> void:
	if phase != "play" or paused or card_kind != "":
		return
	_paused_at = song_time()
	paused = true
	var keys := "" if touch() else "\nEsc or P carries on."
	_card("pause", "Paused", "The song goes back two beats when you carry on.%s" % keys, [
		{"id": "resume", "text": "Carry on"}, {"id": "restart", "text": "Start again"}, {"id": "menu", "text": "All charts"}])
	Variations.emit_event("game.paused", {})


func _resume_play() -> void:
	paused = false
	# Back two beats, never before the count-in, so the way in is heard again.
	# Notes already judged stay judged.
	_set_time(maxf(_paused_at - REWIND * beat_len(), loop_from - COUNT_IN * beat_len()))
	_audio_t = -1e9
	Variations.emit_event("game.resumed", {})


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if phase == "play" and not paused and card_kind == "":
			_pause_game()


func _result() -> void:
	phase = "result"
	_paused_at = song_time()
	var id := str(chart.id)
	var accuracy := judge.accuracy()
	var medal := Judge.medal(accuracy)
	var full: bool = judge.counts.miss == 0
	var r: Dictionary = records.get(id, {})
	var better := not r.has("best") or accuracy > float(r.best)
	if better:
		records[id] = {"best": accuracy, "medal": medal if Judge.medal(accuracy) != "" else str(r.get("medal", "")), "full": full or r.get("full", false), "combo": maxi(judge.best_combo, int(r.get("combo", 0)))}
	else:
		records[id].full = full or r.get("full", false)
		records[id].combo = maxi(judge.best_combo, int(r.get("combo", 0)))
	_save("%s done" % chart.name)
	Variations.emit_event("song.done", {"clean": judge.counts.perfect + judge.counts.good, "of": judge.notes.size(), "best_streak": judge.best_combo,
		"accuracy": accuracy, "medal": medal, "chart": id})
	var c: Dictionary = judge.counts
	var lines := ["%d%%%s%s" % [roundi(accuracy * 100.0), (" · " + medal.capitalize()) if medal != "" else " · no medal yet", " · full combo" if full else ""],
		"Perfect %d · Good %d · Early %d · Late %d · Miss %d" % [c.perfect, c.good, c.early, c.late, c.miss],
		"Best combo %d." % judge.best_combo]
	if c.early > c.late * 2 and c.early >= 4:
		lines.append("Mostly early: wait for the note to touch the line.")
	elif c.late > c.early * 2 and c.late >= 4:
		lines.append("Mostly late. If it feels right to you, measure your timing in Settings.")
	if better and r.has("best"):
		lines.append("A new best!")
	var choices := [{"id": "again", "text": "Play again"}]
	var list := all_charts()
	var at := list.find(chart)
	if at >= 0 and at + 1 < list.size() and unlocked(at + 1):
		choices.append({"id": "next", "text": "Next: %s" % list[at + 1].name})
	choices.append({"id": "brief", "text": "Practise it"})
	choices.append({"id": "menu", "text": "All charts"})
	_card("result", str(chart.name), "\n".join(lines), choices)


# --- Measuring the player's delay -----------------------------------------------

const CALIBRATE_BPM := 100.0
const CALIBRATE_BEATS := 16

func _calibrate() -> void:
	phase = "calibrate"
	chart = {"id": "calibrate", "name": "Timing", "lane": "extra", "bpm": CALIBRATE_BPM, "steps": "h.".repeat(CALIBRATE_BEATS)}
	judge = Judge.new()
	judge.setup([])
	practice = false
	assist = false
	_rate = 1.0
	_calibration.clear()
	_calibrate_beats = 0
	_start_sound()
	_start_usec = Time.get_ticks_usec() + int(COUNT_IN * beat_len() * 1000000.0)
	stage.say("Tap along with each click", Jewel.CITRINE)
	_refresh()


func _calibrate_time() -> float:
	return (Time.get_ticks_usec() - _start_usec) / 1000000.0


func _calibrate_tap() -> void:
	var t := _calibrate_time()
	var b := roundi(t / beat_len())
	if b < 2 or b >= CALIBRATE_BEATS:
		return
	var off := t - b * beat_len()
	if absf(off) < 0.3:
		_calibration.append(off)
		stage.say("%+d ms" % roundi(off * 1000.0), Jewel.AQUA)


func _calibrate_step() -> void:
	if _calibrate_time() < (CALIBRATE_BEATS + 1) * beat_len():
		return
	phase = "settings"
	_stop_sound()
	if _calibration.size() < 6:
		_card("settings", "Not enough taps", "Tap along with the clicks, from the third one on.", [{"id": "calibrate", "text": "Try again"}, {"id": "settings", "text": "Back"}])
		return
	var sorted := _calibration.duplicate()
	sorted.sort()
	var middle: float = sorted[sorted.size() / 2]
	offset_ms = clampf(roundf(middle * 1000.0), -250.0, 250.0)
	_save("Settings")
	_card("settings", "Timing measured", "Your taps come %d ms %s the click. That is now allowed for." % [absi(int(offset_ms)), "after" if offset_ms >= 0 else "before"],
		[{"id": "settings", "text": "Back to settings"}, {"id": "menu", "text": "All charts"}])


# --- Saving -------------------------------------------------------------------

func _save(label: String) -> void:
	if _blocked == null:
		Variations.checkpoint(label)


func _snapshot() -> Variant:
	if _blocked != null:
		return _blocked
	return {"version": SAVE_VERSION, "records": records.duplicate(true),
		"settings": {"offset_ms": offset_ms, "muted": muted, "reduced": reduced}}


func _load() -> void:
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded("pulse-lane", null)
	if saved == null:
		return
	if not saved is Dictionary or not saved.get("version") is int:
		_notice = "The save couldn't be read, so this is a fresh start."
		return
	if saved.version > SAVE_VERSION:
		_blocked = saved
		_notice = "This save is from a newer Pulse Lane. It is left as it is, and nothing here is saved over it."
		return
	if saved.version < SAVE_VERSION:
		_notice = "This save is from an older Pulse Lane, so this is a fresh start."
		return
	if saved.get("records") is Dictionary:
		for id in saved.records:
			var r: Variant = saved.records[id]
			if r is Dictionary:
				var medal := str(r.get("medal", ""))
				records[str(id)] = {"best": clampf(float(r.get("best", 0.0)), 0.0, 1.0), "medal": medal if medal in ["bronze", "silver", "gold"] else "",
					"full": bool(r.get("full", false)), "combo": int(r.get("combo", 0))}
	var s: Variant = saved.get("settings")
	if s is Dictionary:
		offset_ms = clampf(float(s.get("offset_ms", 0.0)), -250.0, 250.0)
		muted = bool(s.get("muted", false))
		reduced = bool(s.get("reduced", false))
