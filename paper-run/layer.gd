extends Node
## Paper Run: a 2D root. Short side-scrolling courses made of cut paper. Each
## course is rows of text (see course.gd), so a game built on this one adds
## or replaces courses by changing one rule, `courses`, and adds tiles with
## `course.legend`.
##
## The root also runs what every game on it needs: a menu of courses, a
## ready card, pause (Esc, the pause button, or leaving the app), a result
## card, and saving at checkpoints. A game that runs its own rounds, such as
## a fighting game, sets `menu` to "none" and uses the same cards through the
## `ui.open` event.
##
## Events: start, game.ready {game, hud, pad}, world.ready {world, hero, pad, camera, course, game},
## hero.physics, hero.jumped, hero.sprung, hero.hurt, collected {item, index}, stomped,
## checkpoint.reached {at, index}, course.done {course, seconds, stars, falls},
## score.reset, hud.message {text}, hud.status {title, goal, stars}, ui.open
## {kind, title, body, choices, any_key}, ui.chose {id}, game.pause,
## game.paused, game.resumed, game.restart.

const Kit := preload("res://layers/paper-run/kit.gd")
const Hero := preload("res://layers/paper-run/hero.gd")
const Pad := preload("res://layers/paper-run/pad.gd")
const Backdrop := preload("res://layers/paper-run/backdrop.gd")
const Course := preload("res://layers/paper-run/course.gd")
const Walker := preload("res://layers/paper-run/walker.gd")
const Hud := preload("res://layers/paper-run/hud.gd")
const Courses := preload("res://layers/paper-run/courses.gd")

const SAVE_VERSION := 2
const STEP := 1.0 / 60.0

var world: Node2D
var hero: CharacterBody2D
var pad: CanvasLayer
var camera: Camera2D
var hud: Control
## The course being played: a Course, or whatever a `course` zone built.
var course: Node2D
## Where the game is: "menu", "ready", "play", "paused", "result" or "own"
## (a game with `menu` "none" is running its own screens).
var state := ""
## Which course in `courses` is being played.
var index := 0
## Physics steps played on this course, and how often the hero was sent back.
var ticks := 0
var falls := 0
## The stars taken on this run, by their place in the course.
var taken: Array = []
var _backdrop: Node2D
var _records := {}
var _run: Variant = null
var _blocked: Variant = null
var _notice := ""
var _done := false
var _was := ""
var _own_course := true
var _course_zone: Callable
var _look := 0.0
var _last_flag := -1


func _ready() -> void:
	Variations.set_rule("hero.speed", 330.0)
	Variations.set_rule("hero.jump", 720.0)
	Variations.set_rule("hero.double_jump", false)
	Variations.set_rule("hero.coyote", 0.1)
	Variations.set_rule("hero.jump_buffer", 0.12)
	Variations.set_rule("hero.short_hop", 0.45)
	Variations.set_rule("hero.spawn", Vector2(125, 600))
	Variations.set_rule("world.gravity", 1700.0)
	Variations.set_rule("world.fall_limit", 900.0)
	Variations.set_rule("camera.follow", true)
	Variations.set_rule("camera.centre", Vector2(640, 360))
	Variations.set_rule("camera.height", 760.0)
	Variations.set_rule("camera.width", 560.0)
	# A height to hold the camera at, for a game that only scrolls sideways.
	Variations.set_rule("camera.y", null)
	Variations.set_rule("courses", Courses.ALL.duplicate(true))
	Variations.set_rule("course.legend", {})
	Variations.set_rule("course.colours", {})
	Variations.set_rule("menu", "courses")
	Variations.set_rule("title", "Paper Run")
	Variations.set_rule("ready.extra", "")
	Variations.set_rule("walker.bounce", 520.0)
	Variations.set_rule("spring.jump", 1180.0)
	Variations.fill_slot("hero", func() -> Node2D: return Hero.new())
	Variations.fill_slot("backdrop", func() -> Node2D: return Backdrop.new())
	Variations.register_item("star", _star)
	Variations.register_item("spike", _spike)
	Variations.register_item("walker", func() -> Node2D: return Walker.new())
	Variations.register_item("flag", _flag)
	Variations.register_item("checkpoint", _checkpoint)
	Variations.register_item("sign", _sign)
	_course_zone = _course
	Variations.register_zone("course", _course_zone)
	Variations.save_part("paper-run", _snapshot)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"start":
			if world == null:
				_begin()
		"collected":
			if payload.get("item", "") == "star" and payload.has("index") and not payload.index in taken:
				taken.append(payload.index)
			_show_status()
		"score.reset":
			taken.clear()
			_show_status()
		"hud.message":
			if hud:
				hud.say(str(payload.get("text", "")), float(payload.get("seconds", 4.0)))
		"hud.status":
			if hud:
				hud.status(str(payload.get("title", "")), str(payload.get("goal", "")), str(payload.get("stars", "")))
		"hero.hurt":
			falls += 1
		"checkpoint.reached":
			if _own_course and state == "play":
				_last_flag = int(payload.get("index", -1))
				_keep_run(_last_flag)
		"course.done":
			if state == "play" and not _done and not payload.has("course"):
				_finish()
		"ui.open":
			if hud:
				hud.open(str(payload.get("kind", "own")), str(payload.get("title", "")), str(payload.get("body", "")),
					payload.get("choices", []), str(payload.get("any_key", "")))
				_set_paused(true)
		"game.pause":
			_pause()


# --- Building --------------------------------------------------------------

func _begin() -> void:
	_load()
	var behind := CanvasLayer.new()
	behind.layer = -10
	add_child(behind)
	_backdrop = Variations.slot("backdrop").build.call()
	behind.add_child(_backdrop)
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	camera = Camera2D.new()
	camera.position = Variations.rule("camera.centre")
	world.add_child(camera)
	camera.make_current()
	pad = Pad.new()
	add_child(pad)
	var top := CanvasLayer.new()
	top.layer = 5
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(top)
	hud = Hud.new()
	top.add_child(hud)
	hud.chose.connect(_chose)
	get_viewport().size_changed.connect(_fit_camera)
	_own_course = Variations.zones().get("course", {}).get("build", _course_zone) == _course_zone
	Variations.emit_event("game.ready", {"game": self, "hud": hud, "pad": pad})
	var menu: String = Variations.rule("menu", "courses")
	if menu == "none":
		state = "own"
		_build(0)
		return
	if not _own_course or menu == "single" or courses().size() <= 1:
		_build(_run_index())
		_ready_card()
		return
	_menu()


func courses() -> Array:
	var list: Variant = Variations.rule("courses", [])
	return list if list is Array else []


## The course a saved run was on, or the first.
func _run_index() -> int:
	if _run is Dictionary:
		var at := _find(str(_run.get("course", "")))
		if at >= 0:
			return at
	return 0


func _find(id: String) -> int:
	var list := courses()
	for i in list.size():
		if str(list[i].get("id", "")) == id:
			return i
	return -1


func course_id(at: int) -> String:
	var list := courses()
	if at < 0 or at >= list.size():
		return "course"
	return str(list[at].get("id", "course-%d" % (at + 1)))


func course_name(at: int) -> String:
	var list := courses()
	if not _own_course or list.is_empty():
		return str(Variations.rule("title", "Paper Run"))
	return str(list[clampi(at, 0, list.size() - 1)].get("name", "Course %d" % (at + 1)))


## Takes the old course away and builds course `at`, carrying on from the
## saved run when it was on this course.
func _build(at: int) -> void:
	index = at
	if course:
		course.queue_free()
		world.remove_child(course)
	if hero:
		hero.queue_free()
		world.remove_child(hero)
	if pad:
		pad.clear()
	ticks = 0
	falls = 0
	taken = []
	_done = false
	_last_flag = -1
	course = Variations.zones()["course"].build.call()
	course.name = "course"
	world.add_child(course)
	world.move_child(course, 0)
	hero = Variations.slot("hero").build.call()
	hero.pad = pad
	hero.spawn = course.spawn if "spawn" in course and _own_course else Variations.rule("hero.spawn")
	var run: Dictionary = _run if _run is Dictionary and str(_run.get("course", "")) == course_id(at) else {}
	if not run.is_empty() and _own_course:
		ticks = int(run.get("ticks", 0))
		falls = int(run.get("falls", 0))
		var stars: Array = course.stars if "stars" in course else []
		for i in run.get("stars", []):
			if int(i) >= 0 and int(i) < stars.size():
				taken.append(int(i))
				stars[int(i)].queue_free()
		var flag := int(run.get("checkpoint", -1))
		_last_flag = flag
		if "checkpoints" in course and flag >= 0 and flag < course.checkpoints.size():
			var mark: Node2D = course.checkpoints[flag]
			hero.spawn = mark.position
			if mark.has_meta("cloth"):
				mark.get_meta("cloth").color = Color("e3386b")
	world.add_child(hero)
	_look = 0.0
	_fit_camera()
	_snap_camera()
	_show_status()
	Variations.emit_event("world.ready", {"world": world, "hero": hero, "pad": pad, "camera": camera,
		"course": course, "game": self})


func stars_in_course() -> int:
	if "stars" in course:
		return course.stars.size()
	return get_tree().get_nodes_in_group("star").size() + taken.size()


func _show_status() -> void:
	if hud == null or course == null or state == "own":
		return
	var total := stars_in_course()
	var goal := str(course.data.get("goal", "Reach the flag")) if "data" in course else "Reach the flag"
	hud.status(course_name(index), goal, ("★ %d/%d" % [taken.size(), total]) if total > 0 else "")


# --- Camera ------------------------------------------------------------------

func _fit_camera() -> void:
	if camera == null:
		return
	var view := get_viewport().get_visible_rect().size
	var zoom := minf(view.y / float(Variations.rule("camera.height", 760.0)), view.x / float(Variations.rule("camera.width", 560.0)))
	camera.zoom = Vector2(zoom, zoom)


func _process(delta: float) -> void:
	if camera == null or hero == null:
		return
	if Variations.rule("camera.follow", true):
		var target := _camera_target()
		camera.position = camera.position.lerp(target, 1.0 - exp(-8.0 * delta))
	else:
		camera.position = Variations.rule("camera.centre")
	if "scroll" in _backdrop:
		_backdrop.scroll = camera.position.x


func _snap_camera() -> void:
	if camera and hero:
		camera.position = _camera_target() if Variations.rule("camera.follow", true) else Variations.rule("camera.centre")


func _camera_target() -> Vector2:
	var half := get_viewport().get_visible_rect().size / camera.zoom / 2.0
	_look = lerpf(_look, hero.facing * minf(half.x * 0.35, 220.0), 0.05)
	var target := Vector2(hero.position.x + _look, hero.position.y - 60.0)
	if Variations.rule("camera.y", null) != null:
		target.y = float(Variations.rule("camera.y"))
	if "bounds" in course:
		var box: Rect2 = course.bounds
		var left := box.position.x - 50.0 + half.x
		var right := box.end.x + 50.0 - half.x
		target.x = clampf(target.x, left, right) if left <= right else box.get_center().x
		var bottom := box.end.y + 40.0 - half.y
		var top := box.position.y - 300.0 + half.y
		target.y = clampf(target.y, top, bottom) if top <= bottom else bottom
	return target


func _physics_process(_delta: float) -> void:
	if state == "play" and not get_tree().paused:
		ticks += 1


# --- Screens -----------------------------------------------------------------

func _menu() -> void:
	state = "menu"
	_set_paused(true)
	var choices := []
	if _run is Dictionary and _find(str(_run.get("course", ""))) >= 0:
		var at := _find(str(_run.course))
		choices.append({"id": "carry", "text": "Carry on: %s" % course_name(at)})
	var list := courses()
	for i in list.size():
		var record: Dictionary = _records.get(course_id(i), {})
		var total := _star_count(list[i])
		var got: int = record.get("stars", []).size()
		var line := "%d  %s" % [i + 1, course_name(i)]
		var under := "Locked"
		if unlocked(i):
			under = "★ %d/%d" % [got, total] if total > 0 else "New"
			if record.get("done", false):
				under += "   " + clock(float(record.get("best", 0.0)))
		choices.append({"id": "course:%d" % i, "text": line + "\n" + under, "enabled": unlocked(i)})
	var body := _notice if _notice != "" else "Run to the flag. Stars are extra."
	_notice = ""
	hud.open("menu", str(Variations.rule("title", "Paper Run")), body, choices)


func unlocked(at: int) -> bool:
	if at <= 0 or Variations.rule("courses.open", false):
		return true
	return _records.get(course_id(at - 1), {}).get("done", false)


func _star_count(entry: Dictionary) -> int:
	var count := 0
	for row in entry.get("rows", []):
		count += str(row).count("*")
	return count


func _ready_card() -> void:
	state = "ready"
	_set_paused(true)
	var goal := "Reach the flag."
	if "data" in course and course.data.has("goal"):
		goal = str(course.data.goal) + "."
	var go := "Tap, or press a key, to go." if pad.touch() else "Press a key to go."
	var moves := "Move with the stick on the left; tap the right side to jump." if pad.touch() else "Move with ← → or A D. Jump with %s." % pad.how("jumps")
	var body := goal
	if ticks > 0:
		body += " Carrying on from the checkpoint."
	var extra := str(Variations.rule("ready.extra", ""))
	if extra != "":
		moves += "\n" + _words(extra)
	hud.open("ready", course_name(index), body + "\n" + moves + "\n" + go, [{"id": "go", "text": "Go"}], "go")


func _pause() -> void:
	if state != "play" and state != "own":
		return
	if hud.kind != "":
		return
	_was = state
	state = "paused"
	_set_paused(true)
	var choices := [{"id": "resume", "text": "Carry on"}, {"id": "restart", "text": "Start this course again"}]
	if _was == "play" and Variations.rule("menu", "courses") == "courses" and _own_course and courses().size() > 1:
		choices.append({"id": "menu", "text": "Courses"})
	var keys := "" if pad.touch() else "\nEsc or P pauses. ← → / A D move; %s jumps." % pad.how("jumps")
	hud.open("pause", "Paused", (course_name(index) if _was == "play" else str(Variations.rule("title", ""))) + keys, choices)
	Variations.emit_event("game.paused", {})


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if pad:
		pad.clear()


func _chose(id: String) -> void:
	if id == "pause":
		_pause()
		return
	var kind: String = hud.kind
	hud.close()
	if kind == "pause":
		match id:
			"resume":
				state = _was
				_set_paused(false)
				Variations.emit_event("game.resumed", {})
			"restart":
				if _was == "own":
					state = "own"
					_set_paused(false)
					Variations.emit_event("game.restart", {})
				else:
					_forget_run()
					_start(index)
			"menu":
				_menu()
		return
	if state == "own":
		_set_paused(false)
		Variations.emit_event("ui.chose", {"id": id})
		return
	if id.begins_with("course:"):
		_start(int(id.get_slice(":", 1)))
		return
	match id:
		"carry":
			_build(_run_index())
			_ready_card()
		"go":
			state = "play"
			_set_paused(false)
			_show_status()
			if "data" in course and course.data.has("hint"):
				hud.say(_words(str(course.data.hint)), 5.0)
		"menu":
			_menu()
		"next":
			_start(mini(index + 1, courses().size() - 1))
		"again":
			_start(index)


func _start(at: int) -> void:
	if _run is Dictionary and str(_run.get("course", "")) != course_id(at):
		_forget_run()
	_build(at)
	_ready_card()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_P]:
		if state == "play" or state == "own":
			_pause()
			get_viewport().set_input_as_handled()
		elif state == "paused" and hud.armed():
			_chose("resume")
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == "play" or state == "own":
			_pause()


func _finish() -> void:
	_done = true
	state = "result"
	_set_paused(true)
	var seconds := ticks * STEP
	var id := course_id(index)
	var record: Dictionary = _records.get(id, {})
	var first: bool = not record.get("done", false)
	var best := float(record.get("best", 0.0))
	var faster: bool = first or seconds < best
	var stars: Array = record.get("stars", []).duplicate()
	for i in taken:
		if not i in stars:
			stars.append(i)
	stars.sort()
	_records[id] = {"done": true, "best": seconds if faster else best, "stars": stars}
	_run = null
	Variations.emit_event("course.done", {"course": id, "seconds": seconds, "stars": taken.size(), "falls": falls})
	Variations.checkpoint("%s done" % course_name(index))
	var total := stars_in_course()
	var lines := ["Time %s%s" % [clock(seconds), "  (best!)" if faster and not first else ""]]
	if total > 0:
		lines.append("Stars %d of %d on this run, %d of %d found" % [taken.size(), total, stars.size(), total])
	lines.append("Sent back %d time%s" % [falls, "" if falls == 1 else "s"])
	if not faster:
		lines.append("Best %s" % clock(best))
	var choices := []
	var last := index >= courses().size() - 1
	var many: bool = _own_course and courses().size() > 1 and Variations.rule("menu", "courses") == "courses"
	if many and not last:
		choices.append({"id": "next", "text": "Next course"})
	choices.append({"id": "again", "text": "Play it again"})
	if many:
		choices.append({"id": "menu", "text": "Courses"})
	var title := str(course.data.get("done", "Course clear!")) if "data" in course else "Course clear!"
	if many and last:
		title = "Every course clear!" if _all_done() else "Last course clear!"
	hud.open("result", title, "\n".join(lines), choices)


func _all_done() -> bool:
	for i in courses().size():
		if not _records.get(course_id(i), {}).get("done", false):
			return false
	return true


static func clock(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d.%d" % [whole / 60, whole % 60, int(fmod(seconds, 1.0) * 10.0)]


# --- Saving --------------------------------------------------------------------

func _keep_run(flag: int) -> void:
	_run = {"course": course_id(index), "checkpoint": flag, "stars": taken.duplicate(), "ticks": ticks, "falls": falls}
	Variations.checkpoint("%s, checkpoint %d" % [course_name(index), flag + 1])


## Saves the run as it is now, from the last checkpoint: for a game built on
## this one whose own progress (a relic found, a door opened) should be kept.
func save_now(label: String) -> void:
	if _own_course and (state == "play" or state == "map"):
		_keep_run(_last_flag)
		Variations.checkpoint(label)


func _forget_run() -> void:
	_run = null


## What is saved: records for each course and the run in progress, if any.
func _snapshot() -> Variant:
	if _blocked != null:
		return _blocked
	return {"version": SAVE_VERSION, "records": _records.duplicate(true), "run": _run}


func _load() -> void:
	if not Variations.has_save():
		return
	var saved: Variant = Variations.loaded("paper-run", null)
	if saved == null:
		return
	if not saved is Dictionary or not saved.get("version") is int:
		_notice = "The save couldn't be read, so this is a fresh start."
		return
	if saved.version > SAVE_VERSION:
		_blocked = saved
		_notice = "This save is from a newer Paper Run. It is left as it is, and nothing here is saved over it."
		return
	if saved.version < SAVE_VERSION:
		_notice = "This save is from an older Paper Run, so this is a fresh start."
		return
	if saved.get("records") is Dictionary:
		for id in saved.records:
			var record: Variant = saved.records[id]
			if record is Dictionary:
				var stars := []
				for i in record.get("stars", []):
					if (i is int or i is float) and not int(i) in stars:
						stars.append(int(i))
				_records[str(id)] = {"done": bool(record.get("done", false)), "best": float(record.get("best", 0.0)), "stars": stars}
	if saved.get("run") is Dictionary:
		_run = saved.run


## The records, for tests and for games built on this one: {course id: {done, best, stars}}.
func records() -> Dictionary:
	return _records


# --- Items -------------------------------------------------------------------

## Builds the course the player picked. A layer that registers its own
## `course` zone replaces this, and the game then plays that one course.
func _course() -> Node2D:
	var built := Course.new()
	var list := courses()
	var entry: Dictionary = list[clampi(index, 0, list.size() - 1)] if not list.is_empty() else {"rows": ["S.....F", "#######"]}
	var legend: Variant = Variations.rule("course.legend", {})
	built.build(entry, legend if legend is Dictionary else {}, Variations.items())
	Variations.set_rule("world.fall_limit", built.bounds.end.y + 200.0)
	return built


func _star() -> Node2D:
	var star := Node2D.new()
	star.add_to_group("star")
	var look := Node2D.new()
	star.add_child(look)
	look.add_child(Kit.shape(Kit.star_points(22, 10), Color(Kit.INK, 0.18), Vector2(4, 4)))
	look.add_child(Kit.shape(Kit.star_points(22, 10), Color("f2b930")))
	star.add_child(Kit.trigger(Vector2(44, 44), func(_hero: Node) -> void:
		if star.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "star", "index": star.get_meta("index", -1)})
		star.queue_free()))
	star.tree_entered.connect(func() -> void:
		var bob := look.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(look, "position:y", -8.0, 0.7)
		bob.tween_property(look, "position:y", 0.0, 0.7))
	return star


## Two spikes, a tile wide. Touching them sends the hero back.
func _spike() -> Node2D:
	var spike := Node2D.new()
	spike.add_to_group("hazard")
	for i in 2:
		var x := -25.0 + i * 25.0
		spike.add_child(Kit.shape(PackedVector2Array([Vector2(x, 0), Vector2(x + 12.5, -34), Vector2(x + 25, 0)]), Kit.INK))
	var touch := Kit.trigger(Vector2(40, 22), func(body: Node) -> void: body.hurt())
	touch.position = Vector2(0, -12)
	spike.add_child(touch)
	return spike


## The flag at the end of a course.
func _flag() -> Node2D:
	var flag := Node2D.new()
	flag.add_to_group("goal")
	flag.add_child(Kit.shape(Kit.rect_points(Vector2(10, 260)), Kit.INK, Vector2(0, -260)))
	flag.add_child(Kit.shape(PackedVector2Array([Vector2(10, 0), Vector2(120, 40), Vector2(10, 80)]), Color("e8503a"), Vector2(0, -260)))
	var finish := Kit.trigger(Vector2(70, 300), func(_hero: Node) -> void:
		Variations.emit_event("course.done", {}))
	finish.position = Vector2(0, -150)
	flag.add_child(finish)
	return flag


## A checkpoint banner. Touch it and a fall brings you back here, and the
## game saves.
func _checkpoint() -> Node2D:
	var banner := Node2D.new()
	banner.add_to_group("checkpoint")
	banner.add_child(Kit.shape(Kit.rect_points(Vector2(6, 90)), Kit.INK, Vector2(-3, -90)))
	var cloth := Kit.shape(PackedVector2Array([Vector2(3, -90), Vector2(46, -78), Vector2(3, -62)]), Color("f0ecfa"))
	banner.add_child(cloth)
	banner.set_meta("cloth", cloth)
	var touch := Kit.trigger(Vector2(60, 100), func(body: Node) -> void:
		if body.spawn != banner.global_position:
			body.spawn = banner.global_position
			cloth.color = Color("e3386b")
			Variations.emit_event("hud.message", {"text": "Checkpoint", "seconds": 2.0})
			Variations.emit_event("checkpoint.reached", {"at": banner.global_position, "index": banner.get_meta("index", -1)}))
	touch.position = Vector2(0, -50)
	banner.add_child(touch)
	return banner


## A sign: a card on a post. Its words show while the hero stands by it.
func _sign() -> Node2D:
	var sign := Node2D.new()
	sign.add_child(Kit.shape(Kit.rect_points(Vector2(6, 40)), Kit.INK, Vector2(-3, -40)))
	sign.add_child(Kit.shape(Kit.rect_points(Vector2(46, 32)), Color(Kit.INK, 0.2), Vector2(-19, -68)))
	sign.add_child(Kit.shape(Kit.rect_points(Vector2(46, 32)), Color("f3ead7"), Vector2(-23, -72)))
	for i in 3:
		sign.add_child(Kit.shape(Kit.rect_points(Vector2(30 - i * 6, 3)), Color(Kit.INK, 0.6), Vector2(-15, -64 + i * 8)))
	var touch := Kit.trigger(Vector2(120, 140), func(_body: Node) -> void:
		Variations.emit_event("hud.message", {"text": _words(str(sign.get_meta("arg", ""))), "seconds": 5.0}))
	touch.position = Vector2(0, -60)
	sign.add_child(touch)
	return sign


## A sign's words with the keys put in: {jump} becomes "Space" on a keyboard
## and "the Jump button" on a touch screen, and {dash} and the like the same.
func _words(text: String) -> String:
	if pad == null:
		return text
	var out := text
	var touching: bool = pad.touch()
	out = out.replace("{move}", "the stick on the left" if touching else "← → or A D")
	out = out.replace("{jump}", pad.how("jumps"))
	out = out.replace("{down}", "pull the stick down" if touching else "press ↓ or S")
	for button in ["dash", "punch", "kick", "guard", "map"]:
		out = out.replace("{%s}" % button, pad.how(button))
	return out
