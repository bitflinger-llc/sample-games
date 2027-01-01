extends Node
## Dojo Duel: a one-on-one fighter built on Paper Run. The course becomes an
## arena, the camera stops following, the hero slot holds a fighter, and the
## layer adds rivals, three buttons on the parent's pad, health bars, rounds,
## a ladder of seven rivals and an endless run. Running, jumping, gravity,
## pause and the cards are still the parent's: this game sets `menu` to
## "none" and opens its own cards with `ui.open`.
##
## It is cartoon sparring: nobody is hurt, a knocked-down fighter sees stars.

const Kit := preload("res://layers/paper-run/kit.gd")
const Fighter := preload("res://layers/dojo-duel/fighter.gd")
const Hall := preload("res://layers/dojo-duel/hall.gd")

const LEFT := Vector2(420, 600)
const RIGHT := Vector2(860, 600)
const ROUND_SECONDS := 45.0
const SAVE_VERSION := 1
const RIVALS := [
	{"name": "Pip", "about": "Slow, and easy to read. Watch for the mark over the head, then guard.",
		"colour": "6b4f9a", "trim": "f6b93b",
		"style": {"wind": 0.5, "guard": 0.05, "aggression": 0.7, "speed": 0.6, "kicks": 0.3}},
	{"name": "Rook", "about": "Guards a lot. When Rook guards your hit, guard at once: a strike back is coming. Mix your moves up.",
		"colour": "3b3b46", "trim": "d9362b",
		"style": {"wind": 0.4, "guard": 0.45, "aggression": 0.9, "speed": 0.7, "kicks": 0.3, "reads": true}},
	{"name": "Vale", "about": "Kicks from far away and jumps in.",
		"colour": "1f5f6b", "trim": "2ee6c5",
		"style": {"wind": 0.34, "guard": 0.2, "aggression": 1.0, "speed": 0.85, "kicks": 0.7, "range": 100.0, "jumps": 0.01, "reads": true}},
	{"name": "Juno", "about": "Fast, with a punch straight after a punch.",
		"colour": "7a2a4a", "trim": "f0ecfa",
		"style": {"wind": 0.28, "guard": 0.25, "aggression": 1.3, "speed": 1.0, "kicks": 0.3, "combo": 1, "reads": true}},
	{"name": "Moss", "about": "Fakes. Moss winds up and stops short, then strikes for real. Don't guard too soon: wait for the real one.",
		"colour": "3f7d6b", "trim": "ff6fa8",
		"style": {"wind": 0.3, "guard": 0.25, "aggression": 1.1, "speed": 0.85, "kicks": 0.4, "feints": 0.45, "reads": true}},
	{"name": "Tally", "about": "Hits and runs. Tally strikes, skips back out of reach, then rushes in. Meet the rush: guard, then strike back.",
		"colour": "c2417a", "trim": "f6b93b",
		"style": {"wind": 0.3, "guard": 0.2, "aggression": 1.2, "speed": 0.9, "kicks": 0.5, "retreat": 1.1, "rush": 1.6, "reads": true}},
	{"name": "Sensei Oda", "about": "Reads you. Mix your moves up, guard the tell, strike back.",
		"colour": "f0ecfa", "trim": "12a87e",
		"style": {"wind": 0.24, "guard": 0.35, "aggression": 1.2, "speed": 0.95, "kicks": 0.45, "combo": 1, "reads": true}},
]

var game: Node
var you: CharacterBody2D
var rival: CharacterBody2D
var pad: CanvasLayer
var mode := ""          # "ladder" or "endless"
var at := 0             # which rival
var wins := [0, 0]
var round_no := 0
var ticks_left := 0
var fighting := false
var beaten := 0         # ladder rivals beaten, saved
var best_streak := 0    # endless, saved
var streak := 0
var _bars: Control
var _u := 1.0
var _blocked: Variant = null
var _notice := ""


func _ready() -> void:
	Variations.set_rule("hero.speed", 290.0)
	Variations.set_rule("hero.jump", 640.0)
	Variations.set_rule("hero.spawn", LEFT)
	Variations.set_rule("camera.follow", false)
	Variations.set_rule("camera.width", 1000.0)
	Variations.set_rule("menu", "none")
	Variations.set_rule("title", "Dojo Duel")
	Variations.set_rule("fight.punch", 8.0)
	Variations.set_rule("fight.kick", 13.0)
	Variations.set_rule("fight.guard", 0.2)
	# Each fighter's health at the start of a round.
	Variations.set_rule("fight.health", 100.0)
	Variations.fill_slot("hero", func() -> Node2D: return Fighter.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Hall.new())
	Variations.register_zone("course", _arena)
	Variations.save_part("dojo-duel", _snapshot)
	_load()
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"game.ready":
			game = payload.game
			pad = payload.pad
		"world.ready":
			if rival != null:
				return
			you = payload.hero
			you.frozen = true
			rival = Fighter.new()
			rival.rival = true
			rival.spawn = RIGHT
			rival.foe = you
			rival.frozen = true
			you.foe = rival
			payload.world.add_child(rival)
			pad.add_button("punch", "Punch", KEY_J)
			pad.add_button("kick", "Kick", KEY_K)
			pad.add_button("guard", "Guard", KEY_L)
			var layer := CanvasLayer.new()
			layer.layer = 3
			add_child(layer)
			_bars = Control.new()
			_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_bars.draw.connect(_draw_bars)
			layer.add_child(_bars)
			get_viewport().size_changed.connect(_fit)
			_fit()
			_title()
		"fight.hit":
			_bars.queue_redraw()
			if payload.get("guarded", false):
				Variations.emit_event("hud.message", {"text": "Guarded", "seconds": 0.8})
		"fight.ko":
			_round_over(payload.loser == rival)
		"ui.chose":
			_chose(str(payload.id))
		"game.restart":
			if mode != "":
				_match(at)


func _fit() -> void:
	_u = Kit.units(_bars)
	_bars.scale = Vector2(_u, _u)
	_bars.size = get_viewport().get_visible_rect().size / _u
	_bars.queue_redraw()


# --- Cards -------------------------------------------------------------------

func _title() -> void:
	fighting = false
	you.frozen = true
	rival.frozen = true
	var ladder := "Ladder: %d of %d beaten" % [beaten, RIVALS.size()] if beaten < RIVALS.size() else "Ladder: all beaten. Go again?"
	var body := "Cartoon sparring: seven rivals, best of three rounds each."
	if _notice != "":
		body = _notice + "\n" + body
		_notice = ""
	Variations.emit_event("hud.status", {"title": "Dojo Duel", "goal": "", "stars": ""})
	Variations.emit_event("ui.open", {"kind": "title", "title": "Dojo Duel", "body": body, "choices": [
		{"id": "ladder", "text": ladder},
		{"id": "endless", "text": "Endless (best %d in a row)" % best_streak},
		{"id": "how", "text": "How to fight"},
	]})


func _how() -> void:
	var keys := "Move with ← → or A D, jump with %s. Punch with J, kick with K, hold L to guard." % pad.how("jumps")
	if pad.touch():
		keys = "Move with the stick on the left, jump on the right. Punch, Kick and Guard are the buttons."
	Variations.emit_event("ui.open", {"kind": "how", "title": "How to fight", "body": keys + "\n\nA punch is quick and short. A kick is slow and long.\nWhen a rival winds up, a gold mark shows over its head: guard, or step back, then strike while it recovers.\nRivals notice a move used again and again, and guard it. Mix them up.\nA round ends when a bar is empty, or after 45 seconds (more health wins). Two rounds win the match.", "choices": [{"id": "title", "text": "Back"}]})


func _chose(id: String) -> void:
	match id:
		"ladder":
			mode = "ladder"
			_match(beaten % RIVALS.size())
		"endless":
			mode = "endless"
			streak = 0
			_match(0)
		"how":
			_how()
		"title":
			mode = ""
			_title()
		"next":
			_match(mini(at + 1, RIVALS.size() - 1) if mode == "ladder" else at + 1)
		"again":
			_match(at)


func rival_info(index: int) -> Dictionary:
	var entry: Dictionary = RIVALS[index % RIVALS.size()].duplicate(true)
	if mode == "endless" and index >= RIVALS.size():
		# Round the ladder again, a little sharper each time.
		var lap := index / RIVALS.size()
		entry.style.wind = maxf(0.16, float(entry.style.wind) - 0.04 * lap)
		entry.style.aggression = float(entry.style.get("aggression", 1.0)) + 0.15 * lap
		entry.style.reads = true
	return entry


# --- A match -------------------------------------------------------------------

func _match(index: int) -> void:
	at = index
	wins = [0, 0]
	round_no = 0
	var info := rival_info(at)
	rival.style = info.style
	rival.colour = Color(info.colour)
	rival.trim = Color(info.trim)
	Variations.emit_event("hud.status", {"title": "%s  ·  %s" % ["Ladder %d/%d" % [at + 1, RIVALS.size()] if mode == "ladder" else "Endless, %d in a row" % streak, info.name], "goal": info.about, "stars": ""})
	_round()


func _round() -> void:
	round_no += 1
	rival.rng.seed = 1000 * (at + 1) + round_no
	you.stand(LEFT)
	rival.stand(RIGHT)
	you.frozen = true
	rival.frozen = true
	fighting = false
	ticks_left = int(ROUND_SECONDS * 60.0)
	_bars.queue_redraw()
	Variations.emit_event("hud.message", {"text": "Round %d" % round_no, "seconds": 1.2})
	await _wait(1.2)
	Variations.emit_event("hud.message", {"text": "Fight!", "seconds": 0.8})
	you.frozen = false
	rival.frozen = false
	fighting = true


## Waits this long while the game runs: a pause stops the wait too.
func _wait(seconds: float) -> void:
	var steps := int(seconds * 60.0)
	while steps > 0:
		await get_tree().physics_frame
		steps -= 1


func _physics_process(_delta: float) -> void:
	if not fighting:
		return
	ticks_left -= 1
	if ticks_left % 30 == 0:
		_bars.queue_redraw()
	if ticks_left <= 0:
		var you_ahead: bool = you.health > rival.health
		var level: bool = is_equal_approx(you.health, rival.health)
		_round_over(not level and you_ahead, level)


func _round_over(you_won: bool, level := false) -> void:
	if not fighting:
		return
	fighting = false
	you.frozen = true
	rival.frozen = true
	if level:
		Variations.emit_event("hud.message", {"text": "Time! Level, so the round goes again", "seconds": 2.0})
	else:
		wins[0 if you_won else 1] += 1
		var how := "Knocked down" if (rival.down if you_won else you.down) else "Time"
		Variations.emit_event("hud.message", {"text": "%s: %s takes the round" % [how, "you" if you_won else rival_info(at).name], "seconds": 2.2})
	_bars.queue_redraw()
	await _wait(2.4)
	if wins[0] >= 2 or wins[1] >= 2 or round_no >= 5:
		_match_over(wins[0] > wins[1])
	else:
		_round()


func _match_over(you_won: bool) -> void:
	var name: String = rival_info(at).name
	var title := "You beat %s!" % name if you_won else "%s wins this one" % name
	var lines := ["Rounds %d to %d" % [wins[0], wins[1]]]
	var choices := []
	if mode == "ladder":
		if you_won and at == beaten:
			beaten = mini(at + 1, RIVALS.size())
		if you_won and at == RIVALS.size() - 1:
			title = "Ladder clear! You beat all seven."
			choices.append({"id": "title", "text": "Back to the dojo"})
		elif you_won:
			lines.append("Next: %s" % RIVALS[at + 1].name)
			choices.append({"id": "next", "text": "Fight %s" % RIVALS[at + 1].name})
			choices.append({"id": "title", "text": "Back to the dojo"})
		else:
			lines.append("Tip: " + str(RIVALS[at].about))
			choices.append({"id": "again", "text": "Try again"})
			choices.append({"id": "title", "text": "Back to the dojo"})
	else:
		if you_won:
			streak += 1
			best_streak = maxi(best_streak, streak)
			lines.append("%d in a row" % streak)
			choices.append({"id": "next", "text": "Next rival"})
			choices.append({"id": "title", "text": "Stop here"})
		else:
			lines.append("%d in a row. Best %d." % [streak, best_streak])
			streak = 0
			choices.append({"id": "endless", "text": "Start again"})
			choices.append({"id": "title", "text": "Back to the dojo"})
	Variations.emit_event("match.over", {"won": you_won, "rival": name, "mode": mode})
	Variations.checkpoint("Dojo Duel: %s" % title)
	Variations.emit_event("ui.open", {"kind": "result", "title": title, "body": "\n".join(lines), "choices": choices})


# --- Saving ----------------------------------------------------------------------

func _snapshot() -> Variant:
	if _blocked != null:
		return _blocked
	return {"version": SAVE_VERSION, "beaten": beaten, "best_streak": best_streak}


func _load() -> void:
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded("dojo-duel", null)
	if saved == null:
		return
	if not saved is Dictionary or not saved.get("version") is int:
		_notice = "The save couldn't be read, so this is a fresh start."
		return
	if saved.version > SAVE_VERSION:
		_blocked = saved
		_notice = "This save is from a newer Dojo Duel. It is left as it is."
		return
	beaten = clampi(int(saved.get("beaten", 0)), 0, RIVALS.size())
	best_streak = maxi(0, int(saved.get("best_streak", 0)))


# --- Drawing -----------------------------------------------------------------------

func _draw_bars() -> void:
	if you == null or mode == "":
		return
	var width := _bars.size.x
	var long := minf(width * 0.36, 300.0)
	var font := ThemeDB.fallback_font
	var top := 72.0
	for side in 2:
		var fighter: CharacterBody2D = you if side == 0 else rival
		var x := 14.0 if side == 0 else width - 14.0 - long
		_bars.draw_rect(Rect2(x - 3, top - 3, long + 6, 22), Color("24120f"))
		var full := float(Variations.rule("fight.health", 100.0))
		var fill: float = long * fighter.health / full
		var left := x if side == 0 else x + long - fill
		_bars.draw_rect(Rect2(left, top, fill, 16), Jewel.CITRINE if fighter.health > 0.3 * full else Jewel.RUBY)
		var name: String = "You" if side == 0 else str(rival_info(at).name)
		var dots := "●".repeat(wins[side]) + "○".repeat(maxi(0, 2 - wins[side]))
		_bars.draw_string(font, Vector2(x, top + 38), name + "  " + dots, HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT, long, 16, Jewel.PEARL)
	var seconds := ceili(maxf(0.0, ticks_left) / 60.0)
	_bars.draw_string(font, Vector2(0, top + 16), str(seconds), HORIZONTAL_ALIGNMENT_CENTER, width, 22, Jewel.PEARL)


func _arena() -> Node2D:
	var zone := Node2D.new()
	zone.add_child(Kit.block(Rect2(-600, 600, 2480, 400), Color("8a5a35"), Color("b07a48")))
	for x in range(-600, 1880, 124):
		zone.add_child(Kit.shape(Kit.rect_points(Vector2(4, 386)), Color("6f4526"), Vector2(x, 614)))
	var wall_left := Kit.block(Rect2(-140, -400, 200, 1000), Color.TRANSPARENT)
	var wall_right := Kit.block(Rect2(1220, -400, 200, 1000), Color.TRANSPARENT)
	for wall in [wall_left, wall_right]:
		wall.get_child(0).visible = false
		zone.add_child(wall)
	return zone
