extends Node
## The Teeter Tor screen: the climbs in order, a camera that shows where you
## land, the clock and falls, thumb buttons on a phone, and cards for the
## title, the climbs, a climb's start, a pause and the beacon. Sizes are in
## dp, so a phone shows the same as a desk. Progress and best runs are saved
## after every climb.
##
## Keys: A and D or the arrows walk, Space, W or Up hops, L looks ahead,
## R goes back to the last flag, Esc pauses. On a phone: the arrow buttons at
## the bottom left walk, the round button hops (a tap anywhere on the right
## does too), and the small buttons look ahead and go back to the flag.

const World := preload("res://layers/teeter-tor/world.gd")
const SAVE_VERSION := 1
const GUARD := 0.35
const RESULT_GUARD := 0.8
const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")
const AQUA := Color("2ee6c5")
const RUBY := Color("e3386b")
const WIDE_M := 12.0               # metres of the climb the camera shows across, at least

var climbs: Array = []
var index := 0                     # the climb being played
var reached := 0                   # the furthest climb open
var best := {}                     # climb id -> {"time": s, "falls": n}
var classic := false
var sound_on := true
var can_save := true
var _carry_on_at := -1                # once a beacon is lit, Carry on goes to the next climb
var notice := ""
var u := 1.0
var touch := false
var world: Node3D
var view: Node3D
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
var clock := 0.0
var running := false               # the clock runs from the first move
var previewing := 0.0              # the camera's look over the climb at the start
var looking := false
var field := Rect2()
var held := {}                     # touch index -> "left", "right", "look"
var buttons := {}                  # name -> Rect2 of the thumb buttons
var _guard := 0.0
var _need_release := false
var _size := Vector2.ZERO
var _rules := {}
var _tint := {}
var _cam_x := 0.0
var _cam_y := 0.0
var _cam_size := 10.0
var _speaker: AudioStreamPlayer
var _sounds := {}
var _result_words := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	climbs = Variations.rule("climbs", [])
	touch = DisplayServer.get_name() in ["Android", "iOS"]
	view = Node3D.new()
	view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(view)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.draw.connect(_draw_hud)
	ui_layer.add_child(ui)
	_speaker = AudioStreamPlayer.new()
	_speaker.volume_db = -12.0
	add_child(_speaker)
	_sounds = {
		"hop": _tone([392.0, 523.0], 0.09, 0.0),
		"bump": _tone([98.0, 73.0], 0.12, 0.5),
		"flag": _tone([659.0, 880.0], 0.35, 0.0),
		"fall": _tone([330.0, 196.0], 0.4, 0.1),
		"beacon": _tone([523.0, 659.0, 784.0, 1047.0], 0.9, 0.0),
	}
	_build()
	_load()
	_fit()
	_title()


# --- Climbs, progress and saves ----------------------------------------------

func climb() -> Dictionary:
	if classic:
		return Variations.rule("classic", {})
	return climbs[index]


func climb_id(i: int) -> String:
	return str(climbs[i].get("id", str(i + 1)))


func medals(i: int) -> int:
	var got: Dictionary = best.get(climb_id(i), {})
	if got.is_empty():
		return 0
	var n := 0
	if float(got.get("time", 9999.0)) <= float(climbs[i].get("par", 60.0)):
		n += 1
	if int(got.get("falls", 99)) == 0:
		n += 1
	return n


func medal_count() -> int:
	var n := 0
	for i in climbs.size():
		n += medals(i)
	return n


func save_value() -> Variant:
	if not can_save:
		return null
	return {"version": SAVE_VERSION, "at": _carry_on_at if _carry_on_at >= 0 else index, "reached": reached, "best": best, "sound": sound_on}


func _load() -> void:
	var saved: Variant = Variations.loaded("teeter-tor", null)
	if saved == null:
		return
	if saved is Dictionary and int(saved.get("version", 0)) > SAVE_VERSION:
		can_save = false
		notice = "This save was made by a newer Teeter Tor. Update the game to carry on. You can still climb, but nothing will be saved, so the save stays as it is."
		return
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION and saved.get("best") is Dictionary:
		reached = clampi(int(saved.get("reached", 0)), 0, climbs.size() - 1)
		index = clampi(int(saved.get("at", 0)), 0, reached)
		for id in saved.best:
			if saved.best[id] is Dictionary:
				best[str(id)] = {"time": float(saved.best[id].get("time", 9999.0)), "falls": int(saved.best[id].get("falls", 99))}
		sound_on = bool(saved.get("sound", true))
		return
	can_save = false
	notice = "This save couldn't be read. It won't be written over unless you choose Start fresh."


func _save(words: String) -> void:
	if can_save and not classic:
		Variations.checkpoint(words)


# --- Sound -------------------------------------------------------------------

## A short note made here, so the game needs no sound files. `rough` mixes in
## noise for thumps.
func _tone(notes: Array, seconds: float, rough: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(22050 * seconds)
	data.resize(count * 2)
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	for i in count:
		var t := i / 22050.0
		var part := float(i) / count
		# The notes play one after another, each ringing on under the next.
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
	ui.add_child(pause_button)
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


func shows_thumbs() -> bool:
	return touch or bool(Variations.rule("controls.always", false))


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
	# The thumb buttons: walk at the bottom left, hop at the bottom right,
	# with look and back-to-flag above hop. Each is at least 64 dp.
	var b := 72.0 * u
	var low := _size.y - m - b - 8.0 * u
	buttons = {
		"left": Rect2(m, low, b, b),
		"right": Rect2(m + b + 12.0 * u, low, b, b),
		"hop": Rect2(_size.x - m - 96.0 * u, _size.y - m - 96.0 * u - 8.0 * u, 96.0 * u, 96.0 * u),
	}
	buttons["look"] = Rect2(buttons.hop.position.x - 76.0 * u, buttons.hop.position.y + 32.0 * u, 64.0 * u, 64.0 * u)
	buttons["flag"] = Rect2(buttons.hop.position.x + 16.0 * u, buttons.hop.position.y - 76.0 * u, 64.0 * u, 64.0 * u)
	var top := m + 48.0 * u + 8.0 * u
	# On a tall screen the thumbs get a band of their own below the climb;
	# on a wide one they sit in the bottom corners, either side of it.
	var tall_screen := _size.y > _size.x * 0.8
	var thumbs_top: float = buttons.flag.position.y - 8.0 * u if shows_thumbs() and tall_screen else _size.y
	var bottom: float = _size.y - thumbs_top
	field = Rect2(0, top, _size.x, _size.y - top - bottom)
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


# --- The camera --------------------------------------------------------------

## The camera looks straight at the climb's face. It shows at least WIDE_M
## metres across, more on a wide screen, and keeps the climber in the lower
## middle of the part of the screen that the top bar and thumbs leave, a
## little ahead of where it's heading. Looking ahead, or the look over the
## climb at the start, fits the next flag or the beacon in as well.
func _camera(snap := false, delta := 0.016) -> void:
	if world == null or world.camera == null:
		return
	var hero_at: Vector3 = world.hero.global_position
	var aspect := _size.x / maxf(1.0, _size.y)
	var share := field.size.y / maxf(1.0, _size.y)
	var size := maxf(9.5 / maxf(0.5, share), WIDE_M / aspect)
	var want := Vector2(hero_at.x + clampf(world.hero.linear_velocity.x * 0.5, -2.0, 2.0) + 1.0, hero_at.y)
	var goal: Vector3 = world.next_goal()
	if previewing > 0.0 or looking:
		var toward := Vector2(goal.x, goal.y + 1.0)
		if previewing > 0.0:
			# From the beacon back down to the climber over the look.
			var t := smoothstep(0.0, 1.0, clampf((previewing - 0.4) / 2.2, 0.0, 1.0))
			toward = Vector2(world.beacon.x, world.beacon.y + 1.0)
			want = want.lerp(toward, t)
			size *= lerpf(1.0, 1.35, t)
		else:
			var span := (toward - want).abs()
			want = (want + toward) / 2.0
			size = maxf(size, maxf((span.y + 6.0) / maxf(0.5, share), (span.x + 6.0) / aspect))
			size = minf(size, maxf(9.5 / maxf(0.5, share), WIDE_M / aspect) * 2.2)
	# Put `want` at the middle of the field, a little below: the field's
	# middle is off the screen's middle by the top bar and thumbs.
	var per_px := size / maxf(1.0, _size.y)
	# Thumbs in the bottom corners of a wide screen: keep the climber higher,
	# clear of them.
	var corners := shows_thumbs() and field.end.y >= _size.y - 1.0
	var field_mid := field.position.y + field.size.y * (0.5 if corners else 0.58)
	var offset_y := (field_mid - _size.y / 2.0) * per_px
	var target := Vector3(want.x, want.y + offset_y + 0.6, 30.0)
	if snap:
		_cam_x = target.x
		_cam_y = target.y
		_cam_size = size
	else:
		var k := minf(1.0, delta * (6.0 if previewing > 0.0 else 4.0))
		_cam_x = lerpf(_cam_x, target.x, k)
		_cam_y = lerpf(_cam_y, target.y, k * 0.8)
		_cam_size = lerpf(_cam_size, size, minf(1.0, delta * 3.0))
	world.camera.position = Vector3(_cam_x, _cam_y, 30.0)
	world.camera.size = _cam_size


## Where a point of the climb shows on the screen.
func to_screen(point: Vector3) -> Vector2:
	if world == null or world.camera == null:
		return Vector2.ZERO
	return world.camera.unproject_position(point)


# --- Playing a climb ---------------------------------------------------------

func _rules_now() -> Dictionary:
	var out := {}
	for name in ["hero.push", "hero.hop", "hero.steady", "hero.weight", "hero.speed", "crate.mass"]:
		var v: Variant = Variations.rule(name, null)
		if v != null:
			out[name] = v
	return out


func _tints() -> Dictionary:
	var colours: Dictionary = Variations.rule("colours", {})
	var out := {}
	for key in colours:
		out[key] = Color(str(colours[key]))
	return out


func _start_climb() -> void:
	_carry_on_at = -1
	if world:
		view.remove_child(world)
		world.queue_free()
	world = World.new()
	world.setup(climb(), _rules_now(), _tints())
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	view.add_child(world)
	world.fell.connect(_on_fell)
	world.flag_reached.connect(_on_flag)
	world.finished.connect(_on_finished)
	world.said.connect(func(text: String) -> void: _say(text, 5.0))
	world.bumped.connect(func(_s: float) -> void: play("bump"))
	clock = 0.0
	running = false
	looking = false
	held = {}
	note = ""
	note_time = 0.0
	_need_release = true
	_camera(true)
	Variations.emit_event("world.ready", {"tor": world, "hero": world.hero})
	Variations.emit_event("climb.started", {"climb": index + 1, "name": climb().get("name", ""), "classic": classic})


func _say(text: String, seconds := 4.0) -> void:
	note = text
	note_time = seconds


func _on_fell(falls: int) -> void:
	play("fall")
	_say("Back to %s. Falls: %d" % ["the last flag" if world.flag_index >= 0 else "the start", falls], 2.5)
	Variations.emit_event("hero.fell", {"falls": falls})


func _on_flag(i: int) -> void:
	play("flag")
	_say("Flag %d. A fall comes back here, with everything as it was." % (i + 1), 3.0)
	Variations.emit_event("ledge.reached", {"flag": i + 1})


func _on_finished() -> void:
	running = false
	play("beacon")
	var falls: int = world.falls
	Variations.emit_event("beacon.reached", {"seconds": clock, "falls": falls, "climb": index + 1})
	if classic:
		_card("done", "The beacon", "%.1f seconds, %d falls. The first climb, as it was." % [clock, falls], [["Climb it again", _restart_climb, "main"], ["Title", _title]], RESULT_GUARD)
		return
	var c := climb()
	var id := climb_id(index)
	var before: Dictionary = best.get(id, {})
	var medals_before := medals(index)
	var was_best := before.is_empty() or clock < float(before.get("time", 9999.0))
	best[id] = {"time": minf(clock, float(before.get("time", 9999.0))), "falls": mini(falls, int(before.get("falls", 99)))}
	var par := float(c.get("par", 60.0))
	var lines := "%.1f seconds, %d %s." % [clock, falls, "fall" if falls == 1 else "falls"]
	lines += "\n\n%s Quick: under %d seconds" % ["◆" if clock <= par else "◇", int(par)]
	lines += "\n%s Clean: no falls" % ["◆" if falls == 0 else "◇"]
	if not before.is_empty():
		lines += "\n\nBest: %.1f seconds%s" % [best[id].time, " (new)" if was_best else ""]
	var gained := medals(index) - medals_before
	if gained > 0:
		lines += "\n%d new %s. %d of %d in all." % [gained, "medal" if gained == 1 else "medals", medal_count(), climbs.size() * 2]
	var last := index >= climbs.size() - 1
	if not last:
		reached = maxi(reached, index + 1)
		_carry_on_at = index + 1
	var buttons := []
	if last:
		lines += "\n\n" + str(Variations.rule("finale", "The top of the tor. Every climb stays open to play again."))
		buttons.append(["All climbs", _list, "main"])
		buttons.append(["Climb again", _restart_climb])
	else:
		buttons.append(["Next climb", _next_climb, "main"])
		buttons.append(["Climb again", _restart_climb])
		buttons.append(["All climbs", _list])
	_result_words = lines
	_save("%s done" % c.get("name", "A climb"))
	_card("done", "Beacon lit: %s" % c.get("name", ""), lines, buttons, RESULT_GUARD)
	Variations.emit_event("climb.done", {"climb": index + 1, "seconds": clock, "falls": falls, "medals": medals(index)})


func _next_climb() -> void:
	index = mini(index + 1, climbs.size() - 1)
	_save("%d. %s" % [index + 1, climb().get("name", "")])
	_intro()


func _restart_climb() -> void:
	_close_card()
	_start_climb()
	previewing = 0.0


func _back_to_flag() -> void:
	if world == null or world.done or card_kind != "":
		return
	world.falls += 1
	world.back_to_flag()
	_on_fell(world.falls)


## A climb's card: its name, what it teaches, the medals to go for.
func _intro() -> void:
	_carry_on_at = -1
	var c := climb()
	var body := str(c.get("about", ""))
	var got: Dictionary = best.get(climb_id(index), {}) if not classic else {}
	body += "\n\nMedals: quick (under %d seconds) and clean (no falls)." % int(c.get("par", 60.0))
	if not got.is_empty():
		body += " Best so far: %.1f seconds, %d %s." % [float(got.time), int(got.falls), "fall" if int(got.falls) == 1 else "falls"]
	if index == 0 and not classic:
		body += "\n\n" + _controls_words()
	_start_climb()
	_card("intro", "%d. %s" % [index + 1, c.get("name", "")] if not classic else str(c.get("name", "")), body, [["Climb", _go, "main"], ["All climbs", _list]])


func _controls_words() -> String:
	if shows_thumbs():
		return "The arrows at the bottom left walk. The round button hops, and so does a tap anywhere on the right. The eye looks ahead; the flag goes back to the last flag."
	return "A and D or the arrows walk. Space, W or Up hops. Hold L to look ahead. R goes back to the last flag. Esc pauses."


func _go() -> void:
	_close_card()
	previewing = 2.8
	Variations.emit_event("preview.started", {})


func _pause() -> void:
	if card_kind != "" or world == null:
		return
	var buttons := [["Carry on", _close_card, "main"], ["Start this climb again", _restart_climb]]
	buttons.append(["Sound: %s" % ("on" if sound_on else "off"), func() -> void:
		sound_on = not sound_on
		_save("Sound " + ("on" if sound_on else "off"))
		_close_card()
		_pause()])
	buttons.append(["All climbs", _list])
	buttons.append(["Title", _title])
	var words := "%s\n\n%s" % [str(climb().get("about", "")), _controls_words()]
	_card("pause", "Paused", words, buttons)


func _title() -> void:
	if _carry_on_at >= 0:
		index = _carry_on_at
		_carry_on_at = -1
	var buttons := []
	if reached > 0 or index > 0:
		buttons.append(["Carry on: %d. %s" % [index + 1, climbs[index].get("name", "")], func() -> void:
			classic = false
			_intro(), "main"])
	else:
		buttons.append(["Climb", func() -> void:
			classic = false
			index = 0
			_intro(), "main"])
	buttons.append(["All climbs", _list])
	if not (Variations.rule("classic", {}) as Dictionary).is_empty():
		buttons.append(["The first climb, as it was", func() -> void:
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
		body += "\n\nMedals: %d of %d." % [medal_count(), climbs.size() * 2]
	if notice != "":
		body = notice + "\n\n" + body
	if world:
		view.remove_child(world)
		world.queue_free()
		world = null
	_card("title", str(Variations.rule("title", "Teeter Tor")), body, buttons)


func _list() -> void:
	var buttons := []
	var chapter := ""
	for i in climbs.size():
		var c: Dictionary = climbs[i]
		var at := i
		var line := "%d. %s" % [i + 1, c.get("name", "")]
		if str(c.get("chapter", "")) != chapter:
			chapter = str(c.get("chapter", ""))
		var got: Dictionary = best.get(climb_id(i), {})
		if not got.is_empty():
			line += "   %s  %.1f s" % ["◆".repeat(medals(i)) + "◇".repeat(2 - medals(i)), float(got.time)]
		if i <= reached:
			buttons.append([line, func() -> void:
				classic = false
				index = at
				_intro()])
		else:
			buttons.append([line + "   not reached", Callable(), "shut"])
	buttons.append(["Title", _title])
	if world:
		view.remove_child(world)
		world.queue_free()
		world = null
	_card("list", "The climbs", "Every climb you've reached stays open. Medals: %d of %d. ◆ quick, ◆ clean." % [medal_count(), climbs.size() * 2], buttons)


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
	_need_release = true
	card_scroll.scroll_vertical = 0
	if world:
		world.process_mode = Node.PROCESS_MODE_DISABLED
	held = {}
	_fit()
	Variations.emit_event("card.shown", {"kind": kind})


func _close_card() -> void:
	card_kind = ""
	cover.visible = false
	if world:
		world.process_mode = Node.PROCESS_MODE_PAUSABLE
	_need_release = true


# --- Each frame and input ----------------------------------------------------

func _keys_way() -> float:
	return float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) \
			- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))


func _any_key_held() -> bool:
	for k in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_W, KEY_UP, KEY_ENTER, KEY_KP_ENTER]:
		if Input.is_physical_key_pressed(k):
			return true
	return not held.is_empty()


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
	if world == null:
		return
	if world.get_tree().paused:
		return
	if previewing > 0.0:
		previewing -= delta
		world.way = 0.0
		_camera(false, delta)
		ui.queue_redraw()
		return
	var way := _keys_way()
	if held.values().has("left"):
		way -= 1.0
	if held.values().has("right"):
		way += 1.0
	way = clampf(way, -1.0, 1.0)
	if _need_release:
		if way == 0.0 and not Input.is_physical_key_pressed(KEY_SPACE):
			_need_release = false
		way = 0.0
	world.way = way
	looking = Input.is_physical_key_pressed(KEY_L) or held.values().has("look")
	if way != 0.0 and not running and not world.done:
		running = true
	if running and not world.done:
		clock += delta
	_camera(false, delta)
	ui.queue_redraw()


## Space hops, so a player still hopping when a card comes up mustn't press
## its buttons with it: cards take Enter, a click or a tap.
func _input(event: InputEvent) -> void:
	if card_kind != "" and event is InputEventKey and event.physical_keycode in [KEY_SPACE, KEY_W, KEY_UP]:
		get_viewport().set_input_as_handled()


func _hop() -> void:
	if world == null or world.done or _need_release:
		return
	if previewing > 0.0:
		previewing = 0.0
		return
	world.hop()
	play("hop")
	if not running:
		running = true


func _unhandled_input(event: InputEvent) -> void:
	if card_kind != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P:
				_pause()
			KEY_R:
				_back_to_flag()
			KEY_SPACE, KEY_W, KEY_UP:
				_hop()
			KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT:
				# A fresh press is meant: it ends the look and walks at once.
				if previewing > 0.0:
					previewing = 0.0
				_need_release = false
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if pause_button.get_global_rect().has_point(event.position):
				return
			if previewing > 0.0:
				previewing = 0.0
				return
			for name in ["left", "right", "look"]:
				if shows_thumbs() and (buttons[name] as Rect2).grow(8.0 * u).has_point(event.position):
					held[event.index] = name
					return
			if shows_thumbs() and (buttons.flag as Rect2).grow(8.0 * u).has_point(event.position):
				_back_to_flag()
				return
			if event.position.x >= _size.x * 0.5 and event.position.y > field.position.y:
				_hop()
		else:
			held.erase(event.index)
	elif event is InputEventScreenDrag and held.has(event.index) and held[event.index] != "look":
		# A thumb can slide from one arrow to the other.
		for name in ["left", "right"]:
			if (buttons[name] as Rect2).grow(8.0 * u).has_point(event.position):
				held[event.index] = name


# --- The HUD ----------------------------------------------------------------

func _draw_hud() -> void:
	if world == null:
		return
	var font := ThemeDB.fallback_font
	var m := 12.0 * u
	ui.draw_rect(Rect2(0, 0, _size.x, field.position.y), Color(INK, 0.85))
	var left := m + 4.0 * u
	var room := pause_button.position.x - left - 8.0 * u
	var fs := ceili(17.0 * u)
	var name := str(climb().get("name", ""))
	if not classic:
		name = "%d. %s" % [index + 1, name]
	var line := "%s    %.1f s    Falls %d" % [name, clock, world.falls]
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		ui.draw_string(font, Vector2(left, m + 18.0 * u), name, HORIZONTAL_ALIGNMENT_LEFT, room, ceili(15.0 * u), PEARL)
		ui.draw_string(font, Vector2(left, m + 40.0 * u), "%.1f s    Falls %d" % [clock, world.falls], HORIZONTAL_ALIGNMENT_LEFT, room, fs, CITRINE)
	else:
		ui.draw_string(font, Vector2(left, m + 30.0 * u), line, HORIZONTAL_ALIGNMENT_LEFT, room, fs, CITRINE)
	var text_y := field.position.y + 30.0 * u
	if previewing > 0.0:
		text_y += _hud_text("The beacon is up here. Any key or tap to start now.", text_y, 17.0, CITRINE, 1.0) + 14.0 * u
	elif not running and not world.done:
		text_y += _hud_text("The clock starts when you move.", text_y, 16.0, PEARL, 0.9) + 14.0 * u
	if note_time > 0.0 and note != "":
		_hud_text(note, text_y, 17.0, PEARL, minf(1.0, note_time))
	_draw_goal_arrow()
	if shows_thumbs():
		_draw_thumbs()


## When the next flag or the beacon is off the screen, a mark at the edge
## points to it.
func _draw_goal_arrow() -> void:
	var goal: Vector3 = world.next_goal() + Vector3(0, 1.0, 0)
	var at := to_screen(goal)
	var inner := Rect2(field.position + Vector2(24, 24) * u, field.size - Vector2(48, 48) * u)
	if inner.has_point(at):
		return
	var centre := inner.get_center()
	var dir := (at - centre).normalized()
	var reach := minf(inner.size.x / 2.0 / maxf(0.001, absf(dir.x)), inner.size.y / 2.0 / maxf(0.001, absf(dir.y)))
	var p := centre + dir * reach
	var r := 14.0 * u
	var side := Vector2(-dir.y, dir.x)
	ui.draw_colored_polygon(PackedVector2Array([p + dir * r, p - dir * r * 0.6 + side * r * 0.8, p - dir * r * 0.6 - side * r * 0.8]), Color(AQUA, 0.85))


## Draws centred words on a dark strip; gives back how tall they were.
func _hud_text(text: String, y: float, size_dp: float, colour: Color, alpha: float) -> float:
	var font := ThemeDB.fallback_font
	var fs := ceili(size_dp * u)
	var width := _size.x - 48.0 * u
	var lines := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, fs)
	var box := Rect2((_size.x - minf(width, lines.x)) / 2.0 - 10.0 * u, y - fs - 4.0 * u, minf(width, lines.x) + 20.0 * u, lines.y + 10.0 * u)
	ui.draw_rect(box, Color(INK, 0.75 * alpha))
	ui.draw_multiline_string(font, Vector2(24.0 * u, y), text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, -1, Color(colour, alpha))
	return lines.y


func _draw_thumbs() -> void:
	var font := ThemeDB.fallback_font
	for name in ["left", "right", "hop", "look", "flag"]:
		var r: Rect2 = buttons[name]
		var down: bool = held.values().has(name)
		var centre := r.get_center()
		var radius := r.size.x / 2.0
		ui.draw_circle(centre, radius, Color(AMETHYST, 0.6 if down else 0.38))
		ui.draw_arc(centre, radius, 0, TAU, 40, CITRINE if name == "hop" else Color(PEARL, 0.7), 3.0 * u)
		var s := radius * 0.42
		match name:
			"left", "right":
				var d := -1.0 if name == "left" else 1.0
				ui.draw_colored_polygon(PackedVector2Array([centre + Vector2(d * s, 0), centre + Vector2(-d * s * 0.7, -s), centre + Vector2(-d * s * 0.7, s)]), PEARL)
			"hop":
				ui.draw_string(font, centre + Vector2(-radius, 7.0 * u), "Hop", HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, ceili(20.0 * u), PEARL)
			"look":
				ui.draw_arc(centre, s * 0.9, 0, TAU, 24, PEARL, 2.5 * u)
				ui.draw_circle(centre, s * 0.35, PEARL)
			"flag":
				ui.draw_line(centre + Vector2(-s * 0.5, s), centre + Vector2(-s * 0.5, -s), PEARL, 3.0 * u)
				ui.draw_colored_polygon(PackedVector2Array([centre + Vector2(-s * 0.5, -s), centre + Vector2(s * 0.8, -s * 0.55), centre + Vector2(-s * 0.5, -s * 0.1)]), CITRINE)
