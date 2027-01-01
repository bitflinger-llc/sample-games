extends Control
## Rinkside itself: the match on the ice, the pages around it, what the finger
## and the keys do, and what is kept in the save. How the puck and the rivals
## behave is in `match.gd` and `rival.gd`; the cups and drills are data, in
## `content.gd`.

const Match := preload("match.gd")
const Rival := preload("rival.gd")
const Drill := preload("drill.gd")
const Content := preload("content.gd")
const Pages := preload("pages.gd")
const Ice := preload("ice.gd")
const Court := preload("court.gd")
const Hud := preload("hud.gd")
const Sounds := preload("sounds.gd")

const RINK := Match.RINK
const SAVE := "rinkside"
const VERSION := 1
const FIRST := {"id": "first", "name": "Learn to play", "kind": "first"}
## The striker is this far ahead of a finger, so the finger doesn't hide it.
const AHEAD := 70.0
const HABITS := {"plain": "Plays it simple", "wall": "Stays in goal", "charger": "Charges", "banker": "Off the boards", "mirror": "Watches you", "dozer": "Wide awake", "trapper": "Takes aim", "feinter": "Changes its mind", "drifter": "Can't stop"}

# What a page or the court looks at.
var game: RefCounted = Match.new()
var mode := "menu"              # "menu", "match" or "drill"
var rival := {}                 # who this match is against
var drill: RefCounted = null
var tint := {}
var view := Transform2D()       # from rink units to the screen
var unit := 1.8                 # a point: 400 of them across the screen's short side
var upright := false
var their_box := Rect2()
var your_box := Rect2()
var pause_box := Rect2()
var note_at := Vector2.ZERO
var note_wide := 400.0
var held_from := Match.FACE_OFF
var paused := false

var _aim := Vector2(200, 360)   # where the finger or the keys want the striker
var _drag := -1
var _keyed := false             # the last thing used was a key
var _cheer := 0.0               # a moment to enjoy a goal
var _after_cheer: Callable
var _toward_you := true
var _tally := {}
var _open_cup := 0

# Kept in the save.
var _beaten := {}               # rival id: true
var _stars := {}                # rival id: true, for the second star
var _medals := {}               # drill id: 1 to 3
var _quick := {}                # strength: [won, lost]
var _learned := false
var _settings := {"sound": true, "calm": false, "ahead": true, "gentle": false}
var _keep := true               # false when the save is from a newer version

var _ice := Ice.new()
var _court := Court.new()
var _hud := Hud.new()
var _pages := Pages.new()
var _noise := Sounds.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours := {"ice": "2c2447", "line": "7b4fe0", "puck": "f0ecfa", "you": "e3386b", "bot": "2f6bea", "ink": "f0ecfa"}
	colours.merge(Variations.rule("colours", {}), true)
	for key in colours:
		tint[key] = Color(str(colours[key]))
	_load()
	Variations.save_part(SAVE, _save)
	for part in [_ice, _court, _hud, _pages]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	for part in [_ice, _court, _hud]:
		part.rink = self
	add_child(_noise)
	_pages.tint = tint
	_pages.face = func(on: CanvasItem, who: Dictionary, at: Vector2, r: float, dim: bool) -> void:
		draw_head(on, who, at, r, dim)
	_pages.pressed = func() -> void: _noise.play("press", 0.5)
	Variations.event.connect(func(event_name: String, payload: Dictionary) -> void:
		if event_name == "rink.say" and _playing():
			_court.say(str(payload.get("text", ""))))
	_use_settings()
	_set_up({})
	resized.connect(_fit)
	_fit()
	home()


# --- The shape of the screen -----------------------------------------------

func _fit() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	_let_go()
	upright = size.y > size.x
	unit = minf(size.x, size.y) / 400.0
	var u := unit
	var room := Rect2(Vector2.ZERO, size).grow(-6.0 * u)
	if upright:
		var high := 50.0 * u
		var s := minf(room.size.x / (RINK.y + 20.0), (room.size.y - high * 2.0) / (RINK.x + 20.0))
		var rink_size := Vector2(RINK.y, RINK.x) * s
		var top := (size.y - rink_size.y) / 2.0
		# Turned a quarter: your goal at the bottom, theirs at the top.
		view = Transform2D(Vector2(0, -s), Vector2(s, 0), Vector2((size.x - rink_size.x) / 2.0, top + rink_size.y))
		their_box = Rect2(room.position.x + 6.0 * u, top - 10.0 * s - high, room.size.x - 60.0 * u, high)
		your_box = Rect2(room.position.x + 6.0 * u, top + rink_size.y + 10.0 * s, room.size.x - 12.0 * u, high)
		pause_box = Rect2(room.end.x - 46.0 * u, their_box.position.y + 4.0 * u, 42.0 * u, 42.0 * u)
		note_at = Vector2(size.x / 2.0, top + rink_size.y * 0.4)
		note_wide = rink_size.x - 30.0 * u
	else:
		var side := 82.0 * u
		var s := room.size.y / (RINK.y + 20.0)
		if room.size.x - (RINK.x + 20.0) * s >= side * 2.0:
			var rink_size := RINK * s
			view = Transform2D(Vector2(s, 0), Vector2(0, s), (size - rink_size) / 2.0)
			var gap := (size.x - rink_size.x) / 2.0 - 12.0 * s
			their_box = Rect2(size.x - gap, room.position.y, gap - 2.0 * u, room.size.y)
			your_box = Rect2(2.0 * u, room.position.y, gap - 2.0 * u, room.size.y)
			pause_box = Rect2(size.x - gap / 2.0 - 21.0 * u, room.position.y, 42.0 * u, 42.0 * u)
		else:
			var high := 44.0 * u
			s = minf(room.size.x / (RINK.x + 20.0), (room.size.y - high) / (RINK.y + 20.0))
			var rink_size := RINK * s
			var top := high + (size.y - high - rink_size.y) / 2.0
			view = Transform2D(Vector2(s, 0), Vector2(0, s), Vector2((size.x - rink_size.x) / 2.0, top))
			var half := (minf(size.x, rink_size.x) - 60.0 * u) / 2.0
			var from := (size.x - rink_size.x) / 2.0
			your_box = Rect2(from, top - 10.0 * s - high, half, high)
			their_box = Rect2(size.x / 2.0 + 34.0 * u, top - 10.0 * s - high, half, high)
			pause_box = Rect2(size.x / 2.0 - 20.0 * u, your_box.position.y + 2.0 * u, 40.0 * u, 40.0 * u)
		note_at = Vector2(size.x / 2.0, (view * Vector2(640, 105)).y)
		note_wide = RINK.x * s * 0.8
	_pages.unit = unit
	_pages.lay_out()
	_ice.queue_redraw()
	_court.queue_redraw()
	_hud.queue_redraw()


## Which way `to` is from `from`, as the player sees it.
func look(from: Vector2, to: Vector2) -> Vector2:
	return view.basis_xform(to - from).normalized()


# --- Pages -------------------------------------------------------------------

func home() -> void:
	_leave()
	var next := _next_rival()
	var buttons := []
	if not _learned:
		buttons.append({"text": "Learn to play", "note": "Four short steps", "main": true, "whole": true, "do": start_drill.bind(FIRST)})
	var second := _second_lesson()
	if _learned and not second.is_empty():
		buttons.append({"text": "Drill: %s" % second.name, "note": "The next thing to learn", "main": true, "whole": true, "do": start_drill.bind(second)})
	if not next.is_empty():
		buttons.append({"text": "Play %s" % next.name if not _beaten.is_empty() else "Start the cups", "note": "%s, %d of %d beaten" % [next.cup.name, _count_beaten(), _count_rivals()], "main": _learned and second.is_empty(), "whole": true, "do": show_rival.bind(next)})
	buttons.append({"text": "Quick match", "note": "First to %d" % int(Variations.rule("goals.to_win", 5)), "do": show_quick})
	if not _cups().is_empty():
		buttons.append({"text": "Cups", "note": "%d of %d stars" % [_count_beaten() + _count_stars(), _count_rivals() * 2], "do": show_cups.bind(_open_cup)})
	if not _drills().is_empty():
		buttons.append({"text": "Drills", "note": "%d of %d medals" % [_medals.size(), _drills().size()], "do": show_drills})
	buttons.append({"text": "Settings", "note": "Sound, movement, rivals", "do": show_settings})
	_pages.open({"title": str(Variations.layers[-1].name) if not Variations.layers.is_empty() else "Rinkside",
		"lines": ["Every rival is beaten. The cups are yours." if next.is_empty() and not _cups().is_empty() else "Table hockey. Your goal is %s." % ("at the bottom" if upright else "on the left")],
		"buttons": buttons, "wide": 2, "tall": 2})


## The drill to play straight after the lesson, when a game says there is one
## and it has no medal yet.
func _second_lesson() -> Dictionary:
	for each in _drills():
		if each.id == str(Variations.rule("lesson.next", "")) and not _medals.has(each.id):
			return each
	return {}


func show_quick() -> void:
	_leave()
	var buttons := []
	for id in Content.QUICK:
		var kept: Array = _quick.get(id, [0, 0])
		buttons.append({"text": Content.QUICK[id].name, "note": "Won %d, lost %d" % kept, "main": id == "normal", "do": start_quick.bind(id)})
	buttons.append({"text": "Back", "whole": true, "do": home})
	_pages.open({"title": "Quick match", "lines": ["First to %d. No tricks, no posts." % int(Variations.rule("goals.to_win", 5))], "buttons": buttons, "wide": 3, "back": home})


func show_cups(which: int) -> void:
	_leave()
	var cups := _cups()
	_open_cup = clampi(which, 0, cups.size() - 1)
	var cup: Dictionary = cups[_open_cup]
	var ready := _cup_open(_open_cup)
	var buttons := []
	for who in cup.rivals:
		var full: Dictionary = who.duplicate()
		full.cup = cup
		buttons.append({"text": who.name, "note": who.about, "rival": who, "stars": int(_beaten.has(who.id)) + int(_stars.has(who.id)), "of": 2,
			"dim": not ready, "main": ready and not _beaten.has(who.id) and buttons.all(func(b): return not b.get("main", false)), "do": show_rival.bind(full)})
	buttons.append({"text": "Earlier cup", "dim": _open_cup == 0, "do": show_cups.bind(_open_cup - 1)})
	buttons.append({"text": "Back", "do": home})
	buttons.append({"text": "Next cup", "dim": _open_cup == cups.size() - 1, "do": show_cups.bind(_open_cup + 1)})
	var line: String = cup.about if ready else "Opens when you have beaten two rivals in the %s." % cups[_open_cup - 1].name
	_pages.open({"title": "%s (%d of %d)" % [cup.name, _open_cup + 1, cups.size()], "lines": [line], "buttons": buttons, "wide": 3, "tall": 1, "back": home})


func show_rival(who: Dictionary) -> void:
	_leave()
	_open_cup = maxi(0, _cups().find(who.cup))
	_set_up(who)
	_pages.open({"title": "You and %s" % who.name, "art": func(on: CanvasItem, box: Rect2) -> void:
			draw_head(on, who, box.get_center(), box.size.y * 0.46, false),
		"lines": [who.about, "Tip: %s" % who.tip, "First to %d wins a star. For another: %s." % [int(who.to), _also_goal(who)]],
		"buttons": [
			{"text": "Play", "main": true, "whole": true, "stars": int(_beaten.has(who.id)) + int(_stars.has(who.id)), "of": 2, "do": start_match.bind(who)},
			{"text": "Back", "whole": true, "do": func() -> void: show_cups(_open_cup)}],
		"back": func() -> void: show_cups(_open_cup)})


func show_drills() -> void:
	_leave()
	var buttons := []
	for each in _drills():
		buttons.append({"text": each.name, "stars": int(_medals.get(each.id, 0)), "of": 3, "do": start_drill.bind(each),
			"main": not _medals.has(each.id) and buttons.all(func(b): return not b.get("main", false))})
	buttons.append({"text": "Learn to play", "note": "The first steps again", "do": start_drill.bind(FIRST)})
	buttons.append({"text": "Back", "whole": true, "do": home})
	_pages.open({"title": "Drills", "lines": ["Short practice, one thing at a time."], "buttons": buttons, "wide": 4, "tall": 2, "back": home})


func show_settings() -> void:
	if mode == "menu":
		_leave()
	var row := func(key: String, text: String, note: String) -> Dictionary:
		return {"text": "%s: %s" % [text, "on" if _settings[key] else "off"], "note": note, "do": func() -> void:
			_settings[key] = not _settings[key]
			_use_settings()
			_checkpoint()
			show_settings()}
	var back := home if mode == "menu" else pause
	_pages.open({"title": "Settings", "buttons": [
		row.call("sound", "Sound", "Knocks, whistles and goals"),
		row.call("calm", "Less movement", "No shake, sparks or trails"),
		row.call("ahead", "Room for your finger", "The striker stays a little ahead of it"),
		row.call("gentle", "Gentler rivals", "Slower in the cups. Stars still count"),
		{"text": "Back", "whole": true, "main": true, "do": back}], "wide": 2, "tall": 1, "back": back})


func pause() -> void:
	if mode == "menu" or (_pages.is_open() and not paused):
		return
	paused = true
	_let_go()
	Variations.emit_event("play.stopped", {})
	var lines := []
	if mode == "match":
		lines = ["%d to %d. First to %d." % [game.score[0], game.score[1], int(rival.to)]]
		if rival.has("tip"):
			lines.append("Tip: %s" % rival.tip)
	else:
		lines = [drill.say(_keyed)]
	var stop := (func() -> void: show_cups(_open_cup)) if rival.has("cup") and mode == "match" else (show_drills if mode == "drill" else home)
	_pages.open({"title": "Paused", "lines": lines, "buttons": [
		{"text": "Carry on", "main": true, "whole": true, "do": carry_on},
		{"text": "Start again", "do": again},
		{"text": "Settings", "do": show_settings},
		{"text": "Stop playing", "whole": true, "do": stop}], "wide": 2, "tall": 2, "back": carry_on})


func carry_on() -> void:
	paused = false
	_pages.close()
	# A breath before the puck moves again.
	for puck in game.pucks:
		puck.held = maxf(puck.held, 0.6)
	held_from = 0.6
	_aim = game.you


func again() -> void:
	if mode == "drill":
		start_drill(drill.about)
	else:
		start_match(rival)


## Back to the pages: nothing is being played.
func _leave() -> void:
	if mode != "menu":
		Variations.emit_event("play.stopped", {})
	mode = "menu"
	paused = false
	drill = null
	_cheer = 0.0
	_let_go()
	_court.clear()
	_hud.queue_redraw()


# --- Playing -----------------------------------------------------------------

func _set_up(who: Dictionary) -> void:
	game = Match.new()
	game.fastest = float(Variations.rule("puck.fastest", 1500.0))
	game.slide = float(Variations.rule("puck.slide", 0.82))
	game.goal_width = float(Variations.rule("goal.width", 240.0))
	game.their_goal_width = game.goal_width
	game.shot_clock = float(Variations.rule("shot.clock", 10.0))
	Content.set_up(game, who.get("rink", {}))
	for key in ["plays", "second"]:
		if who.has(key):
			var one := Rival.new()
			var plays: Dictionary = who[key].duplicate()
			plays.pace = float(plays.get("pace", 520.0)) * float(Variations.rule("bot.speed", 520.0)) / 520.0
			if _settings.gentle and who.has("cup"):
				plays.pace *= 0.75
				plays.late = float(plays.get("late", 0.0)) + 0.06
				plays.power = float(plays.get("power", 1000.0)) * 0.8
			one.setup(plays)
			game.rivals.append(one)
	_court.clear()
	_ice.queue_redraw()
	_hud.queue_redraw()


func start_quick(strength: String) -> void:
	start_match({"id": strength, "name": "%s bot" % Content.QUICK[strength].name, "to": int(Variations.rule("goals.to_win", 5)), "quick": true,
		"plays": {"style": "plain", "pace": 520.0 * float(Content.QUICK[strength].pace), "late": Content.QUICK[strength].late, "miss": Content.QUICK[strength].miss}})


func start_match(who: Dictionary) -> void:
	_leave()
	rival = who
	mode = "match"
	_set_up(who)
	game.long_after = 120.0
	_tally = {"bank": 0, "row": 0, "best_row": 0, "behind": false}
	_toward_you = true
	_pages.close()
	_begin()
	_face_off(1.4)
	_court.say("First to %d" % int(who.to))
	_noise.play("whistle", 0.6)


func start_drill(what: Dictionary) -> void:
	_leave()
	rival = {}
	mode = "drill"
	_set_up(what)
	drill = Drill.new()
	drill.begin(game, what)
	held_from = Match.FACE_OFF
	_pages.close()
	_begin()
	_say_drill()


## A lesson's words stay until its step is done; a drill's, long enough to read.
func _say_drill() -> void:
	_court.say(drill.say(_keyed), INF if drill.about.kind == "first" else 4.0)


func _begin() -> void:
	_let_go()
	_aim = game.you
	_hud.queue_redraw()


func _face_off(wait := Match.FACE_OFF) -> void:
	game.face_off(_toward_you, int(rival.get("rink", {}).get("pucks", 1)))
	for puck in game.pucks:
		puck.held = wait
	held_from = wait
	for one in game.rivals:
		one.settle()


func _let_go() -> void:
	_drag = -1
	_aim = game.you


func _playing() -> bool:
	return mode != "menu" and not paused and not _pages.is_open()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_keyed = true
	elif event is InputEventScreenTouch and event.pressed:
		_keyed = false
	if not _playing():
		if _pages.is_open():
			_pages.use(event)
		return
	if event is InputEventScreenTouch and event.pressed and pause_box.grow(4.0 * unit).has_point(event.position):
		pause()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_P]:
		pause()
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventKey):
		return
	# Every touch and key goes to the games built on this one first. One that
	# sets `handled` takes it, and the rink ignores it.
	var at := game.you as Vector2
	if not event is InputEventKey:
		at = view.affine_inverse() * event.position
	var asked := {"event": event, "handled": false, "striker": game.you, "puck": game.nearest().at, "push": _push, "at": at, "dragging": _drag != -1}
	Variations.emit_event("player.input", asked)
	if asked.handled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _drag == -1:
			_drag = event.index
		elif not event.pressed and event.index == _drag:
			_drag = -1
			_aim = game.you
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) and event.index == _drag:
		# A mouse hides nothing, so its striker is right under it.
		var ahead := AHEAD if _settings.ahead and event.device != InputEvent.DEVICE_ID_EMULATION else 0.0
		_aim = at + Vector2(ahead, 0)


## Sends the puck off at `speed`, if your striker is close enough to reach
## it. Handed to games built on this one with `player.input`. A `weight` over
## 1 knocks a rival's striker back when it blocks the puck.
func _push(speed: Vector2, weight := 1.0) -> bool:
	return _cheer <= 0.0 and game.push(speed, weight)


func _keys() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	return Vector2(-keys.y, keys.x) if upright else keys


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _playing():
			pause()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if mode == "menu" or paused:
		return
	_court.move_on(delta)
	if _pages.is_open():
		return
	if _cheer > 0.0:
		_cheer -= delta
		if _cheer <= 0.0:
			_after_cheer.call()
		return
	var keys := _keys()
	var near: Dictionary = game.nearest()
	var step := {"delta": delta, "striker": game.you, "puck": near.at, "puck_speed": near.speed, "can_reach": game.in_reach(near), "push": _push, "keys": keys, "still": false}
	Variations.emit_event("match.step", step)
	var pace: float = Match.YOU_FASTEST
	if keys != Vector2.ZERO and _drag == -1:
		_aim = game.you + keys.normalized() * 80.0
		pace = 1300.0
	elif _drag == -1:
		_aim = game.you
	game.advance(delta, game.you if step.still else _aim, pace)
	var happened: Array = game.happened
	game.happened = []
	for what in happened:
		_show(what)
	if mode == "drill":
		var before: int = drill.number
		var said: String = drill.said
		drill.step(game, delta, happened)
		if drill.said != said and drill.said != "":
			_court.say(drill.said)
			_noise.play("goal" if drill.results.size() > before else "against", 0.6)
		elif said != "" and drill.said == "":
			held_from = Match.FACE_OFF
			if drill.about.kind == "first":
				_say_drill()
		_hud.queue_redraw()
		if drill.done:
			_drill_over()
		return
	for what in happened:
		if what.kind == "goal":
			_goal(what)


func _show(what: Dictionary) -> void:
	match what.kind:
		"hit":
			var hard := clampf(what.hard / 1500.0, 0.0, 1.0)
			_noise.play("hit", 0.25 + hard)
			_court.show_hit(what.at, hard, tint.you if what.by == 1 else (tint.bot if what.by == 2 else tint.line))
		"board":
			var hard := clampf(what.hard / 1500.0, 0.0, 1.0)
			_noise.play("board", 0.15 + hard)
			if hard > 0.12:
				_court.show_hit(what.at, hard * 0.7, tint.line.lightened(0.3))
		"goal":
			_noise.play("goal" if what.by_you else "against")
			_court.show_goal(what.by_you, what.puck.at)
		"rocked":
			_court.say("Rocked! Put it in")
		"too_long":
			held_from = Match.FACE_OFF
			_court.say("Too long at your end. Their puck" if what.yours else "Too long at their end. Your puck")
			_noise.play("whistle", 0.5)
		"wider":
			_court.say("Long match. The goals are getting wider")
			_noise.play("whistle", 0.4)
		"asleep", "awake":
			_hud.queue_redraw()
	if what.kind == "wider" or game.long_after > 0.0 and game.clock > game.long_after:
		_ice.queue_redraw()


func _goal(what: Dictionary) -> void:
	var by_you: bool = what.by_you
	if by_you:
		_tally.row += 1
		_tally.best_row = maxi(_tally.best_row, _tally.row)
		if what.banked:
			_tally.bank += 1
	else:
		_tally.row = 0
	if game.score[1] > game.score[0]:
		_tally.behind = true
	_toward_you = not by_you
	_hud.queue_redraw()
	Variations.emit_event("goal.scored", {"by_you": by_you, "you": game.score[0], "bot": game.score[1]})
	Variations.emit_event("play.stopped", {})
	_cheer = 0.9
	if maxi(game.score[0], game.score[1]) >= int(rival.to):
		_court.say("You win" if by_you else "%s wins" % rival.name)
		_after_cheer = _match_over.bind(by_you)
		# Kept now, so closing the game on the last goal loses nothing.
		_keep_result(by_you)
		Variations.emit_event("match.ended", {"won": by_you})
		return
	_court.say(("Off the boards!" if what.banked else "Goal!") if by_you else ("Own goal" if what.own else "%s scores" % rival.name))
	_after_cheer = func() -> void:
		for one in game.rivals:
			var before: String = one.habit
			one.new_habit(game.score[0] + game.score[1])
			if one.habit != before:
				_court.say("%s: %s" % [rival.name, HABITS.get(one.habit, "")])
		_face_off()
		_hud.queue_redraw()


func _keep_result(won: bool) -> void:
	_tally.new_beaten = false
	_tally.new_star = false
	_tally.also = won and _also_done()
	if rival.get("quick", false):
		var kept: Array = _quick.get(rival.id, [0, 0])
		kept[0 if won else 1] += 1
		_quick[rival.id] = kept
	elif won:
		_tally.new_beaten = not _beaten.has(rival.id)
		_beaten[rival.id] = true
		if _tally.also:
			_tally.new_star = not _stars.has(rival.id)
			_stars[rival.id] = true
	_checkpoint()


func _match_over(won: bool) -> void:
	_let_go()
	var lines := ["%d to %d, in %s" % [game.score[0], game.score[1], _time(game.clock)]]
	var page := {"title": "You win" if won else "%s wins" % rival.name, "lines": lines, "wait": 0.7, "wide": 2, "tall": 1}
	if rival.get("quick", false):
		page.buttons = [{"text": "Play again", "main": true, "whole": true, "do": again}, {"text": "Quick match", "do": show_quick}, {"text": "Home", "do": home}]
		page.back = home
		_pages.open(page)
		return
	var who := rival
	page.art = func(on: CanvasItem, box: Rect2) -> void:
		draw_head(on, who, box.get_center(), box.size.y * 0.46, won)
	if not won:
		lines.append("Tip: %s" % rival.tip)
	elif _tally.also:
		lines.append("Both stars: you won, and you did it: %s." % _also_goal(rival))
	else:
		lines.append("One star. For the other: %s." % _also_goal(rival))
	var whole: bool = won and _tally.new_beaten and rival.cup.rivals.all(func(each): return _beaten.has(each.id))
	if whole:
		page.title = "The %s is yours" % rival.cup.name
	elif won and _tally.new_beaten and _open_cup + 1 < _cups().size() and _beaten_in(_open_cup) == 2:
		lines.append("The %s is open." % _cups()[_open_cup + 1].name)
	var next := _next_rival()
	var buttons := []
	if won and not next.is_empty():
		buttons.append({"text": "Next: %s" % next.name, "note": next.about, "rival": next, "main": true, "whole": true, "do": show_rival.bind(next)})
	buttons.append({"text": "Play again", "main": not won, "do": again})
	buttons.append({"text": "Cups", "do": func() -> void: show_cups(_open_cup)})
	page.buttons = buttons
	page.back = func() -> void: show_cups(_open_cup)
	_pages.open(page)


func _drill_over() -> void:
	_let_go()
	if drill.about.kind == "first":
		_learned = true
		_checkpoint()
		var next := _next_rival()
		var second := _second_lesson()
		var buttons := []
		if not second.is_empty():
			buttons.append({"text": "Drill: %s" % second.name, "note": "One more thing to learn", "main": true, "whole": true, "do": start_drill.bind(second)})
		if not next.is_empty():
			buttons.append({"text": "Play %s" % next.name, "note": next.about, "rival": next, "main": second.is_empty(), "whole": true, "do": show_rival.bind(next)})
		buttons.append({"text": "Quick match", "main": next.is_empty(), "do": show_quick})
		buttons.append({"text": "Drills", "do": show_drills})
		var clock := int(Variations.rule("shot.clock", 10.0))
		_pages.open({"title": "That's the game", "lines": ["A ring closing round the puck means it is about to go."] + (["Keep it at your end longer than %d seconds and the other side gets it." % clock] if clock > 0 else []), "buttons": buttons, "wait": 0.7, "wide": 2, "tall": 1, "back": home})
		return
	var medal: int = drill.medal()
	var better := medal > int(_medals.get(drill.about.id, 0))
	if better:
		_medals[drill.about.id] = medal
		_checkpoint()
	Variations.emit_event("drill.ended", {"id": str(drill.about.id), "good": drill.good, "medal": medal})
	var needs := ""
	if medal < 3:
		needs = "%s for %s." % [int(drill.about.medals[medal]), ["bronze", "silver", "gold"][medal]]
	var at := -1
	var all := _drills()
	for i in all.size():
		if all[i].id == drill.about.id:
			at = i
	var buttons := [{"text": "Try again", "main": medal == 0, "do": again}]
	if at >= 0 and at + 1 < all.size():
		buttons.append({"text": "Next: %s" % all[at + 1].name, "main": medal > 0, "do": start_drill.bind(all[at + 1])})
	buttons.append({"text": "Drills", "do": show_drills})
	_pages.open({"title": ["Not yet", "Bronze", "Silver", "Gold"][medal], "lines": ["%d of %d. %s" % [drill.good, drill.total(), needs]], "buttons": buttons, "wait": 0.7, "wide": 3, "tall": 1, "back": show_drills})


# --- Cups and stars -----------------------------------------------------------

func _cups() -> Array:
	return Variations.rule("cups", [])


func _drills() -> Array:
	return Variations.rule("drills", [])


func _beaten_in(cup: int) -> int:
	return _cups()[cup].rivals.filter(func(who): return _beaten.has(who.id)).size()


## A cup opens when two rivals in the one before it are beaten, or when it
## says `open`.
func _cup_open(cup: int) -> bool:
	var cups := _cups()
	return cup == 0 or cups[cup].get("open", false) or _beaten_in(cup - 1) >= mini(2, cups[cup - 1].rivals.size()) or _beaten_in(cup) > 0


func _next_rival() -> Dictionary:
	for i in _cups().size():
		if not _cup_open(i):
			continue
		for who in _cups()[i].rivals:
			if not _beaten.has(who.id):
				var full: Dictionary = who.duplicate()
				full.cup = _cups()[i]
				return full
	return {}


func _count_rivals() -> int:
	return _cups().reduce(func(sum, cup): return sum + cup.rivals.size(), 0)


func _count_beaten() -> int:
	return range(_cups().size()).reduce(func(sum, i): return sum + _beaten_in(i), 0)


func _count_stars() -> int:
	return _cups().reduce(func(sum, cup): return sum + cup.rivals.filter(func(who): return _stars.has(who.id)).size(), 0)


func _also_goal(who: Dictionary) -> String:
	var n := int(who.also.get("n", 0))
	match str(who.also.do):
		"let_in": return "let in no more than %d" % n
		"bank": return "score %s off the boards" % ("once" if n == 1 else "%d times" % n)
		"time": return "win within %d seconds" % n
		"row": return "score %d in a row" % n
		"lead": return "never be behind"
	return ""


func _also_done() -> bool:
	if not rival.has("also"):
		return false
	var n := int(rival.also.get("n", 0))
	match str(rival.also.do):
		"let_in": return game.score[1] <= n
		"bank": return _tally.bank >= n
		"time": return game.clock <= n
		"row": return _tally.best_row >= n
		"lead": return not _tally.behind
	return false


## Under your score: how the second star is going.
func also_words() -> String:
	if not rival.has("also"):
		return "First to %d" % int(rival.to)
	var n := int(rival.also.get("n", 0))
	var lost := false
	var done := false
	match str(rival.also.do):
		"let_in": lost = game.score[1] > n
		"bank": done = _tally.bank >= n
		"time": lost = game.clock > n
		"row": done = _tally.best_row >= n
		"lead": lost = _tally.behind
	var goal := _also_goal(rival)
	return "%s%s%s" % [goal[0].to_upper(), goal.substr(1), ": done" if done else (": missed" if lost else "")]


func habit_words() -> String:
	if game.rivals.is_empty():
		return ""
	if game.rivals[0].asleep:
		return "Nodded off"
	return str(HABITS.get(game.rivals[0].habit, ""))


func _time(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


# --- Faces --------------------------------------------------------------------

## A rival seen from the front, for the pages.
func draw_head(on: CanvasItem, who: Dictionary, at: Vector2, r: float, dim: bool) -> void:
	var colour: Color = tint.bot.darkened(0.45) if dim else tint.bot
	for one in ([-0.55, 0.55] if who.has("second") else [0.0]):
		var small := r * (0.62 if who.has("second") else 1.0)
		var where := at + Vector2(r * one, 0)
		on.draw_circle(where, small, colour.darkened(0.3))
		on.draw_circle(where, small * 0.92, colour)
		on.draw_circle(where, small * 0.7, colour.darkened(0.2))
		draw_face(on, who, where, small * 0.8, false, Vector2(0, 0.2), false)


## The face: eyes that follow the puck, and brows that say what it is like.
func draw_face(on: CanvasItem, who: Dictionary, at: Vector2, r: float, shut: bool, look_: Vector2, on_ice: bool) -> void:
	var habit := str(who.get("plays", {}).get("style", "plain"))
	# On a rink turned upright the face is turned back.
	var up := Transform2D(PI / 2.0 if on_ice and upright else 0.0, at)
	var ink: Color = tint.ink
	var dark: Color = tint.ice.darkened(0.5)
	for side in [-1.0, 1.0]:
		var eye := Vector2(side * r * 0.36, -r * 0.05)
		var eye_r := r * (0.3 if habit in ["mirror", "all"] else 0.25)
		if shut:
			on.draw_line(up * (eye - Vector2(eye_r, 0)), up * (eye + Vector2(eye_r, 0)), ink, r * 0.09)
			continue
		on.draw_circle(up * eye, eye_r, ink)
		on.draw_circle(up * (eye + look_ * eye_r * 0.45), eye_r * 0.5, dark)
		var tilt: float = {"charger": 0.5, "trapper": 0.25, "wall": 0.0, "dozer": -0.35, "banker": -0.2, "feinter": 0.4 * side, "all": 0.35, "drifter": -0.4}.get(habit, 0.0)
		var brow := Vector2(side * r * 0.36, -r * 0.42)
		var half := Vector2(r * 0.24, r * 0.24 * tilt * -side)
		if habit != "plain":
			on.draw_line(up * (brow - half), up * (brow + half), ink, r * 0.09)
	match habit:
		"plain", "drifter":
			on.draw_arc(up * Vector2(0, r * 0.32), r * 0.22, up.get_rotation() + 0.3, up.get_rotation() + PI - 0.3, 10, ink, r * 0.07)
		"mirror", "dozer":
			on.draw_circle(up * Vector2(0, r * 0.48), r * 0.09, ink)
		_:
			on.draw_line(up * Vector2(-r * 0.2, r * 0.48), up * Vector2(r * 0.2, r * 0.48), ink, r * 0.07)


# --- The save -----------------------------------------------------------------

func _use_settings() -> void:
	_noise.on = _settings.sound
	_court.calm = _settings.calm


func _checkpoint() -> void:
	if _keep and Variations.saving_mode() != "":
		Variations.checkpoint("%d of %d rivals beaten" % [_count_beaten(), _count_rivals()] if _count_rivals() > 0 else "Rinkside")


func _save() -> Dictionary:
	return {"version": VERSION, "beaten": _beaten.keys(), "stars": _stars.keys(), "medals": _medals, "quick": _quick, "learned": _learned, "settings": _settings}


## Takes what makes sense from the save and leaves the rest. A save from a
## newer version is never written over.
func _load() -> void:
	var kept: Variant = Variations.loaded(SAVE, {})
	if not kept is Dictionary:
		return
	if kept.get("version") is int and kept.version > VERSION:
		_keep = false
	for pair in [["beaten", _beaten], ["stars", _stars]]:
		var list: Variant = kept.get(pair[0])
		if list is Array:
			for id in list:
				if id is String:
					pair[1][id] = true
	for id in _stars.keys():
		if not _beaten.has(id):
			_stars.erase(id)
	var medals: Variant = kept.get("medals")
	if medals is Dictionary:
		for id in medals:
			if id is String and medals[id] is int and medals[id] >= 1 and medals[id] <= 3:
				_medals[id] = medals[id]
	var quick: Variant = kept.get("quick")
	if quick is Dictionary:
		for id in Content.QUICK:
			var pair: Variant = quick.get(id)
			if pair is Array and pair.size() == 2 and pair[0] is int and pair[1] is int:
				_quick[id] = [maxi(0, pair[0]), maxi(0, pair[1])]
	_learned = kept.get("learned") is bool and kept.learned
	var settings: Variant = kept.get("settings")
	if settings is Dictionary:
		for key in _settings:
			if settings.get(key) is bool:
				_settings[key] = settings[key]
