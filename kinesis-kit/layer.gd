extends Node
## Kinesis Kit: the rules and machinery of Kinesis, with no story in it.
##
## A mind can add energy to a thing or take it away, and nothing else. The
## kit gives a game the student and the camera behind them, Excite and Draw,
## reach and Strain, things that react to heat, the Ushers, conversations,
## the pause menu and the title screen. On its own it plays as a practice
## hall.
##
## A game built on the kit adds places as zones (a zone is a Room), names
## its cast and its to-do list in rules, and tells its story by listening
## to what happens and asking for things by event:
##
##   heard:  say {lines, tag}, go {room}, note {text}, give {id, name, about,
##           shed}, task.finish {id}, toast {text, seconds},
##           usher.say {text, seconds}, join {id, at, yaw}, leave {id},
##           become {id}, learn {id}, equip {student, slot, id},
##           rival.begin, title, checkpoint, room.state {room, state},
##           finish {label}, unfinish, plan {tasks}, order.set {id}, gather,
##           room.forget {room}
##   sent:   student.chosen {id, resumed, version, tasks, items, room,
##           spells, seen},
##           checkpoint.taken, checkpoint.saved {label},
##           student.swapped {id, from}, room.entered {room, node, first},
##           spot.used {room, spot}, said {tag, picked}, student.winded {room},
##           target.changed {name, state}, task.done {id},
##           usher.seized {usher, porter}, usher.bumped {usher},
##           skill.used {id, student, target, hit}, ward.spent {student},
##           spell.learned {id}, slot.changed {student, slot, id},
##           thing.moved, thing.held, thing.broken {name, node},
##           plate.changed {name, node, down}, panel.written {name, node},
##           droid.hurt {droid, name, left, how}, droid.down {droid, name,
##           size}, droid.reached {droid, name, intent}, rival.hurt
##           {rival, name, left}, rival.pushed {rival, name}, rival.down
##           {rival, name}, thing.anchored {name, node, way}, order.asked
##           {id, node}, gap.bridged, lever.thrown, lever.early, lever.stuck,
##           lever.freed, seam.shut, floe.laid, floe.tore, gauge.changed,
##           lure.changed, ram.held, ram.shut, panel.missed, cue.called,
##           steward.down (see gear.gd)
##
## The game is one of four things at any moment: on the title screen,
## playing, in a conversation, or in the pause menu. Only while playing does
## the room run, so nothing can hit a student who is reading, and no press
## meant for a menu reaches the world.

const Students := preload("res://layers/kinesis-kit/students.gd")
const Controls := preload("res://layers/kinesis-kit/controls.gd")
const Player := preload("res://layers/kinesis-kit/player.gd")
const Hall := preload("res://layers/kinesis-kit/hall.gd")
const Hud := preload("res://layers/kinesis-kit/hud.gd")
const Talk := preload("res://layers/kinesis-kit/talk.gd")
const Menu := preload("res://layers/kinesis-kit/menu.gd")
const Title := preload("res://layers/kinesis-kit/title.gd")
const Figure := preload("res://layers/kinesis-kit/figure.gd")
const Skills := preload("res://layers/kinesis-kit/skills.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Story := preload("res://layers/kinesis-kit/storybook.gd")

## The shape of the kit's part of a save. Raise it when an older kit could
## no longer read what this one writes.
const SAVE_VERSION := 3
## Seconds to wait for word that a save was written before saying it wasn't.
const SAVE_WAIT := 4.0

var controls: CanvasLayer
var hud: Control
var talk: Control
var menu: Control
var title: Control
var room: Node3D
var player: CharacterBody3D
var student_id := ""
var _gather_tries := 0
var state := "title"
var items: Array = []
var tasks: Array = []
var notes: Array = []
## The spells that have been taught so far, by id. Nobody starts with any.
var spells: Array = []

var _shade: ColorRect
var _talk_tag := ""
var _room_id := ""
var _seen: Dictionary = {}
var _reset_after_talk := false
var _orbit: Camera3D
var _orbit_turn := 0.0
## The other students in this room: [{id, node, strain}]. The player can
## become any of them. The first is who Swap picks.
var _others: Array = []
## Strain each student was left with, so a tired one stays tired.
var _strains: Dictionary = {}
## What each student has in their two slots: {student id: [id, id]}. An id
## is "excite", "draw", a spell's or an item's, or "" for an empty slot.
## Everyone starts with Excite and Draw in them.
var _slots: Dictionary = {}
## How many of the notes have been looked at.
var _read := 0
## Who the day was started as.
var _starter := ""
## What to call the story once it has been played to its end, or "" before.
var _finished := ""
## What each room had solved, taken or beaten, by id: what its `keep` gave.
var _rooms: Dictionary = {}
## The last checkpoint taken, all of a piece, and its label. A save is
## written up to a second after it is asked for, so what is written is this
## copy and never whatever the game has moved on to since.
var _taken: Dictionary = {}
var _taken_label := ""
## The last checkpoint known to have been written. Continue plays from it.
var _kept: Dictionary = {}
var _kept_label := ""
## "" before any, then "saving", "saved" or "failed", or "session" where
## nothing can be written and a checkpoint lasts until the game is closed.
var _saving := ""
var _asked := 0
## True when the save was made by a newer kit, or can't be made sense of.
## It is left exactly as it is, and nothing is written over it.
var _hands_off := false


func _ready() -> void:
	# How fast a student walks, in metres a second.
	Variations.set_rule("player.speed", 4.3)
	# How fast a student leaves the ground when they jump, in metres a second.
	Variations.set_rule("player.jump", 6.6)
	# How hard everything falls, in metres a second squared.
	Variations.set_rule("world.gravity", 22.0)
	# Multiplies how far every student can reach.
	Variations.set_rule("kinesis.reach", 1.0)
	# Multiplies how fast casting fills the Strain bar.
	Variations.set_rule("kinesis.strain", 1.0)
	# Multiplies how fast Strain drains at rest.
	Variations.set_rule("kinesis.recovery", 1.0)
	# Seconds a frozen pipe or a seized Usher stays that way.
	Variations.set_rule("usher.patience", 30.0)
	# The room a new game starts in: the name of a zone.
	Variations.set_rule("kinesis.start", "hall")
	# The students: a list of Dictionaries. Empty means one newcomer.
	Variations.set_rule("kinesis.cast", [])
	# The Planner's lines, in order: [{"id": "...", "text": "..."}].
	Variations.set_rule("kinesis.tasks", [{"id": "dry", "text": "Dry the hall floor"}])
	# The Pod tab's lines: [{"title": "...", "about": "..."}].
	Variations.set_rule("kinesis.pod", [{"title": "Nobody yet", "about": "A game built on the kit says who you live with."}])
	# The words on the title screen: {"title", "line", "foot"}.
	Variations.set_rule("kinesis.title", {"title": "K I N E S I S   K I T", "line": "A practice hall. Warm things. Chill things.", "foot": ""})
	# Pictures of the people who speak: {"Abe Falk": a Texture2D}.
	Variations.set_rule("kinesis.faces", {})
	# Spells a game adds or changes, by id: {"name", "about", "strain"}.
	Variations.set_rule("kinesis.skills", {})
	# Spells already taught when a new game starts: a list of ids.
	Variations.set_rule("kinesis.spells", [])
	# Orders a game has something to say about when one is Reworded: a list
	# of ids. Any other order is settled as soon as it is asked about.
	Variations.set_rule("kinesis.orders", [])
	# How everything is drawn: one of Look.LOOKS.
	Variations.set_rule("kinesis.look", "jewel")
	# The rooms drawn as a storybook miniature instead, by zone.
	Variations.set_rule("kinesis.storybook", [])
	# The kit's own hall can be drawn in the storybook look too.
	Variations.set_rule("kinesis.storybook_providers", {"hall": "kinesis-kit"})
	# The practice hall. A game replaces it by registering its own zones.
	Variations.register_zone("hall", Hall.build)
	# The room a finished story opens in, to look round in. Empty is wherever
	# it ended.
	Variations.set_rule("kinesis.revisit", "")
	# Endings that have more after them now: a save finished with one of
	# these labels, by an older version, carries on from where it was.
	Variations.set_rule("kinesis.continues", [])
	# When it is, for the title and the save slot, such as "Day 1". Empty
	# leaves it out.
	Variations.set_rule("kinesis.day", "")
	# What rooms are called on the title and in the save slot, by zone.
	Variations.set_rule("kinesis.places", {})
	# What a save keeps: who the player is, where they are, what they carry,
	# have done and have noted, and what each room has had solved in it. The
	# game saves by itself on reaching a room, on finishing a task and
	# whenever a layer sends `checkpoint`.
	Variations.save_part("kinesis", func() -> Dictionary: return _taken)
	Variations.saved.connect(_written)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"start":
			_build()
		"say":
			say(payload.get("lines", []), str(payload.get("tag", "")))
		"go":
			go(str(payload.get("room", "")))
		"note":
			note(str(payload.get("text", "")))
		"give":
			give(payload)
		"plan":
			plan(payload.get("tasks", []))
		"gather":
			gather()
		"task.finish":
			finish_task(str(payload.get("id", "")))
		"toast":
			if hud != null:
				# {routines} and the like become the button for it, on whatever
				# the player is holding.
				var words := str(payload.get("text", ""))
				for action in ["routines", "use", "swap", "jump"]:
					words = words.replace("{%s}" % action, controls.button_name(action))
				hud.toast(words, float(payload.get("seconds", 3.5)))
		"usher.say":
			# One Usher answers for the room: whichever is nearest the student.
			var nearest: Node3D = null
			for usher: Node3D in get_tree().get_nodes_in_group("usher"):
				if nearest == null or player == null or usher.global_position.distance_squared_to(player.global_position) < nearest.global_position.distance_squared_to(player.global_position):
					nearest = usher
			if nearest != null:
				nearest.say(str(payload.get("text", "")), float(payload.get("seconds", 4.5)))
		"join":
			join(str(payload.get("id", "")), payload.get("at", Vector3.ZERO), float(payload.get("yaw", 0.0)))
		"leave":
			leave(str(payload.get("id", "")))
		"become":
			become(str(payload.get("id", "")))
		"learn":
			learn(str(payload.get("id", "")))
		"equip":
			equip(str(payload.get("student", student_id)), int(payload.get("slot", 0)), str(payload.get("id", "")))
		"spot.used":
			# The practice hall's board teaches one spell each time it is read.
			if str(payload.get("room", "")) == "hall" and str(payload.get("spot", "")) == "board":
				for id in Skills.all():
					if not spells.has(id):
						learn(id)
						return
				hud.toast("Nothing left on the board", 2.5)
		"finish":
			# The story has been played to its end. That is kept, and shown on
			# the title in place of somewhere to carry on from.
			_finished = str(payload.get("label", "Complete"))
		"unfinish":
			# There is more of it after all: it carries on from where it was.
			_finished = ""
		"title":
			if controls != null:
				_leave()
		"checkpoint":
			_checkpoint()
		"room.state":
			# What a layer knows about a room from an older save.
			var about: Variant = payload.get("state", {})
			if about is Dictionary:
				var state_now: Dictionary = _rooms.get(str(payload.get("room", "")), {})
				state_now.merge(about, true)
				_rooms[str(payload.get("room", ""))] = state_now
		"room.forget":
			# To be done again from the start, the next time it is gone into.
			_rooms.erase(str(payload.get("room", "")))
		"rival.begin":
			for rival in get_tree().get_nodes_in_group("rival"):
				rival.begin()
		"skill.used":
			# A Mend lands on everyone who is with the caster, not on them.
			if str(payload.get("id", "")) == "mend" and bool(payload.get("hit", false)):
				for other in _others:
					other.strain = maxf(0.0, float(other.strain) - Skills.MEND)
				if hud != null:
					hud.toast("Nobody here to mend" if _others.is_empty() else "The others breathe easier", 2.5)


func _build() -> void:
	# The kit keeps the jewel tones for Kinesis itself and wants true skin
	# tones, so it takes only part of the shared finish.
	Jewel.set_bloom(0.25)
	if Jewel.has_method("set_finish"):
		Jewel.set_finish(0.3)
	controls = Controls.new()
	add_child(controls)
	var screen := CanvasLayer.new()
	screen.layer = 20
	add_child(screen)
	hud = Hud.new()
	hud.controls = controls
	screen.add_child(hud)
	talk = Talk.new()
	talk.controls = controls
	talk.finished.connect(_talk_finished)
	screen.add_child(talk)
	menu = Menu.new()
	menu.controls = controls
	menu.closed.connect(_resume)
	menu.use_item.connect(func(id: String) -> void:
		_use_item(id)
		_checkpoint()
		menu.open(_journal(), false))
	menu.equip.connect(func(slot: int, id: String) -> void:
		equip(student_id, slot, id)
		menu.say("%s equipped in slot %s." % [_slot_label(student_id, slot), "AB"[slot]] if id != "" else "Slot %s is empty." % "AB"[slot])
		_checkpoint()
		menu.open(_journal(), false))
	menu.quit_to_title.connect(_leave)
	menu.save_again.connect(_checkpoint)
	menu.notes_read.connect(func() -> void: _read = notes.size())
	screen.add_child(menu)
	title = Title.new()
	title.controls = controls
	title.chosen.connect(_chosen)
	title.carry_on.connect(func() -> void: _resume_from(_kept))
	screen.add_child(title)
	_shade = ColorRect.new()
	_shade.color = Color(Jewel.INK, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(_shade)
	_to_title()
	_carry_on()


func _start_room() -> String:
	var wanted := str(Variations.rule("kinesis.start", "hall"))
	return wanted if Variations.zones().has(wanted) else "hall"


func _make_room(id: String) -> Node3D:
	# A room made for the storybook look is drawn in it, and so is everyone
	# in it. The rest of the game keeps the game's own look.
	var requested: Array = Variations.rule("kinesis.storybook", [])
	var providers: Dictionary = Variations.rule("kinesis.storybook_providers", {})
	var zone: Dictionary = Variations.zones()[id]
	Look.here = "storybook" if id in requested and providers.get(id, "") == zone.get("by", "") and providers.has(id) else ""
	if Look.story():
		Story.begin()
	var made: Node3D = Variations.zones()[id].build.call()
	made.id = id
	return made


## Puts a room in the game. Things in it are made as they go in, so only
## then can what stands still be gathered up.
func _add_room() -> void:
	add_child(room)
	if Look.story():
		Story.settle(room)


## The title screen sits over the first room, seen from a slow camera.
func _to_title() -> void:
	_clear_room()
	state = "title"
	hud.visible = false
	hud.player = null
	menu.visible = false
	title.visible = true
	room = _make_room(_start_room())
	_add_room()
	_orbit = Camera3D.new()
	_orbit.fov = 55.0
	room.add_child(_orbit)
	_orbit.make_current()
	_place_orbit()
	controls.menu_mode = true
	controls.flush()


func _place_orbit() -> void:
	var box: AABB = room.bounds
	var middle := box.get_center()
	middle.y = box.position.y + 4.5
	var swing := sin(_orbit_turn) * minf(box.size.x * 0.22, 6.0)
	_orbit.position = middle + Vector3(swing, 0.5, minf(box.size.z * 0.3, 4.0))
	_orbit.look_at(middle + Vector3(swing * 0.4, -1.6, -box.size.z * 0.3))


func _chosen(id: String) -> void:
	student_id = id
	_starter = id
	_finished = ""
	_rooms = {}
	_read = 0
	items = []
	notes = []
	tasks = []
	_seen = {}
	_strains = {}
	_slots = {}
	spells = []
	var taught: Variant = Variations.rule("kinesis.spells", [])
	if taught is Array:
		for spell in taught:
			spells.append(str(spell))
	for student in Students.cast():
		for spell in Skills.known(student, spells):
			_auto_equip(str(student.get("id", "")), spell)
	var planned: Variant = Variations.rule("kinesis.tasks", [])
	if planned is Array:
		for task in planned:
			tasks.append({"id": str(task.get("id", "")), "text": str(task.get("text", "")), "done": false})
	title.visible = false
	hud.visible = true
	Variations.emit_event("student.chosen", {"id": id})
	_enter(_start_room(), 0.0)


## Picks up from the save the player chose, if there is one: no title, the
## same student in the room they had reached.
func _carry_on() -> void:
	var kept: Variant = Variations.loaded("kinesis", {})
	if not Variations.has_save():
		return
	if not kept is Dictionary or not _readable(kept):
		_hands_off = true
		_show_place()
		return
	_kept = (kept as Dictionary).duplicate(true)
	if (Variations.rule("kinesis.continues", []) as Array).has(str(_kept.get("finished", ""))):
		_kept.finished = ""
	_taken = _kept.duplicate(true)
	_saving = "saved"
	if str(_kept.get("finished", "")) != "":
		# Nothing is left to carry on with, so it asks before going back in.
		_show_place()
		return
	_resume_from(_kept)


## Whether this kit can play from `kept`. If not, it is left alone.
func _readable(kept: Dictionary) -> bool:
	var who := str(kept.get("student", ""))
	return int(kept.get("version", 1)) <= SAVE_VERSION and who != "" and str(Students.get_student(who).get("id", "")) == who


static func _list(from: Variant) -> Array:
	return (from as Array).duplicate(true) if from is Array else []


## Plays on from a checkpoint: the one the game was opened with, or the last
## one written since. `student.chosen` is sent with `resumed` true, so a
## layer above can put its own part back, and with what the save says about
## itself, so it can also bring an old one up to date.
func _resume_from(checkpoint: Dictionary) -> void:
	if checkpoint.is_empty():
		return
	var kept := checkpoint.duplicate(true)
	student_id = str(kept.student)
	_starter = str(kept.get("starter", student_id))
	_finished = str(kept.get("finished", ""))
	items = _list(kept.get("items")).filter(func(item: Variant) -> bool: return item is Dictionary and str(item.get("id", "")) != "")
	for item in items:
		item.merge({"name": item.id, "about": "", "shed": 0.0, "count": 1})
	notes = _list(kept.get("notes"))
	_read = clampi(int(kept.get("read", notes.size())), 0, notes.size())
	# The Planner is this version's, ticked as the save has it ticked.
	var done := {}
	for task in _list(kept.get("tasks")):
		if task is Dictionary:
			done[str(task.get("id", ""))] = bool(task.get("done", false))
	tasks = []
	for task in _list(Variations.rule("kinesis.tasks", [])):
		tasks.append({"id": str(task.get("id", "")), "text": str(task.get("text", "")), "done": bool(done.get(str(task.get("id", "")), false))})
	_rooms = {}
	if kept.get("rooms") is Dictionary:
		for id in kept.rooms:
			if kept.rooms[id] is Dictionary:
				_rooms[str(id)] = kept.rooms[id]
	_strains = {}
	spells = []
	for id in _list(kept.get("spells")):
		spells.append(str(id))
	_slots = {}
	var slotted: Variant = kept.get("slots", {})
	if slotted is Dictionary:
		for who in slotted:
			var pair: Array = slotted[who] if slotted[who] is Array else []
			_slots[str(who)] = [str(pair[0]) if pair.size() > 0 else "", str(pair[1]) if pair.size() > 1 else ""]
	_seen = {}
	for id in _list(kept.get("seen")):
		_seen[str(id)] = true
	title.visible = false
	hud.visible = true
	var where := str(kept.get("room", ""))
	if _finished != "" and Variations.zones().has(str(Variations.rule("kinesis.revisit", ""))):
		where = str(Variations.rule("kinesis.revisit"))
	Variations.emit_event("student.chosen", {"id": student_id, "resumed": true, "version": int(kept.get("version", 1)),
		"tasks": tasks.duplicate(true), "items": items.duplicate(true), "room": where, "spells": spells.duplicate(), "seen": _seen.keys()})
	_enter(where if Variations.zones().has(where) else _start_room(), 0.0)


## What this room says is worth remembering, put with the others.
func _note_room() -> void:
	if room != null and room.get("keep") is Callable and (room.keep as Callable).is_valid() and state != "title":
		_rooms[_room_id] = (room.keep.call() as Dictionary).duplicate(true)


func place_name(id: String) -> String:
	var places: Variant = Variations.rule("kinesis.places", {})
	return str(places.get(id, id.capitalize())) if places is Dictionary else id.capitalize()


## Takes a checkpoint: a copy of everything at this moment, handed over to
## be written. `checkpoint.taken` is sent as the copy is made, so a layer
## with a part of its own can copy that part at the same moment, and
## `checkpoint.saved` only once it has been written.
func _checkpoint() -> void:
	if state == "title" or student_id == "" or room == null:
		return
	_note_room()
	var day := str(Variations.rule("kinesis.day", ""))
	_taken_label = ("%s · %s" % [day, place_name(_room_id)]) if day != "" else place_name(_room_id)
	if _finished != "":
		_taken_label = _finished
	_taken = {"version": SAVE_VERSION, "student": student_id, "starter": _starter, "finished": _finished, "room": _room_id, "label": _taken_label,
		"items": items, "tasks": tasks, "notes": notes, "read": _read, "seen": _seen.keys(), "spells": spells, "slots": _slots, "rooms": _rooms}.duplicate(true)
	Variations.emit_event("checkpoint.taken", {})
	if _hands_off:
		_saving = "held"
	elif Variations.save_slot() == 0:
		# Nowhere to write, as on the web: it lasts until the game is closed.
		_kept = _taken
		_kept_label = _taken_label
		_saving = "session"
		Variations.emit_event("checkpoint.saved", {"label": _taken_label})
	else:
		_saving = "saving"
		_asked = Time.get_ticks_msec()
		var who: Dictionary = Students.get_student(student_id)
		if not Variations.checkpoint("%s: %s" % [str(who.get("short", student_id)), _taken_label]):
			_saving = "failed"
	_show_place()


## The runtime wrote the save, and this is the only word that it did.
func _written(_label: String) -> void:
	if _taken.is_empty():
		return
	_kept = _taken
	_kept_label = _taken_label
	_saving = "saved"
	Variations.emit_event("checkpoint.saved", {"label": _kept_label})
	_show_place()
	if hud != null:
		hud.saved(_kept_label)


## Tells the title and the menu how things stand with the save.
func _show_place() -> void:
	if _kept_label == "":
		_kept_label = str(_kept.get("label", place_name(str(_kept.get("room", "")))))
	var place := {"state": _saving, "label": _kept_label if not _kept.is_empty() else "", "held": _hands_off, "finished": not _kept.is_empty() and str(_kept.get("finished", "")) != ""}
	if title != null:
		title.place = place
	if menu != null:
		menu.place = place


## Back to the title, with a checkpoint taken first.
func _leave() -> void:
	_checkpoint()
	_to_title()


# ------------------------------------------------------- what a game asks for

## Starts a conversation. The room stops until it ends, then `said` is sent
## with the same tag, and with the answer `picked` to its last question.
func say(lines: Array, tag := "") -> void:
	if controls == null or lines.is_empty() or state == "title":
		return
	_talk_tag = tag
	state = "talk"
	_hold(true)
	talk.start(lines)


func note(text: String) -> void:
	if text != "" and not notes.has(text):
		notes.append(text)
		if hud != null:
			hud.toast("Noted")


## Puts something in the Satchel. `shed` is the Strain it takes off when
## used, from 0 to 100.
func give(item: Dictionary) -> void:
	var id := str(item.get("id", ""))
	if id == "":
		return
	for held in items:
		if held.id == id:
			held.count = mini(held.count + 1, 9)
			return
	items.append({"id": id, "name": str(item.get("name", id)), "about": str(item.get("about", "")),
		"shed": clampf(float(item.get("shed", 0.0)), 0.0, 100.0), "count": 1})
	# A new thing goes straight into a free slot, so it can be used at once.
	_auto_equip(student_id, id)


## Teaches everyone the spell `id`. Each student who takes to it can use it
## from now on, and it goes into a free slot of theirs. `spell.learned` is
## sent the first time.
func learn(id: String) -> void:
	var every := Skills.all()
	if not every.has(id) or spells.has(id):
		return
	spells.append(id)
	for student in Students.cast():
		if Skills.suited(student).has(id):
			_auto_equip(str(student.get("id", "")), id)
	if player != null:
		player.known = Skills.known(player.student, spells)
		if hud != null and state != "title":
			var word := str(every[id].get("name", id))
			var at := _slot_of(student_id, id)
			if not player.known.has(id):
				var who := []
				for other in Students.cast():
					if Skills.suited(other).has(id):
						who.append(str(other.get("short", "")))
				hud.toast("%s: taught, but not one %s takes to.%s" % [word, str(player.student.get("short", "you")),
					(" %s can use it." % ", ".join(who)) if not who.is_empty() else ""], 5.0)
			elif at >= 0:
				hud.toast("Learned %s. It is in slot %s." % [word, "AB"[at]], 4.0)
				hud.flash_slots()
			else:
				hud.toast("Learned %s. Press %s to put it in a slot." % [word, controls.button_name("routines")], 6.0)
	Variations.emit_event("spell.learned", {"id": id})
	_checkpoint()


## Puts the spell or item `id` in one of `who`'s two slots: 0 or 1. An
## empty `id` clears the slot. Something already in the other slot changes
## places with whatever was here.
func equip(who: String, slot: int, id: String) -> void:
	if slot < 0 or slot > 1 or who == "":
		return
	var pair: Array = _pair(who)
	if id != "" and pair[1 - slot] == id:
		pair[1 - slot] = pair[slot]
	pair[slot] = id
	_slots[who] = pair
	Variations.emit_event("slot.changed", {"student": who, "slot": slot, "id": id})


## `who`'s two slots. Excite and Draw until they choose otherwise.
func _pair(who: String) -> Array:
	if not _slots.has(who):
		_slots[who] = ["excite", "draw"]
	return _slots[who]


## Which of `who`'s slots holds `id`: 0, 1 or -1.
func _slot_of(who: String, id: String) -> int:
	return _pair(who).find(id)


func _auto_equip(who: String, id: String) -> void:
	if _slot_of(who, id) >= 0:
		return
	var free: int = _pair(who).find("")
	if free >= 0:
		equip(who, free, id)


## What to call whatever `who` has in `slot`, for a button: "" if empty.
func _slot_label(who: String, slot: int) -> String:
	var id := str(_pair(who)[slot])
	if id == "":
		return ""
	if id == "excite" or id == "draw":
		return id.capitalize()
	var every := Skills.all()
	if every.has(id):
		return str(every[id].get("name", id))
	for item in items:
		if item.id == id:
			return str(item.name) if int(item.count) < 2 else "%s x%d" % [item.name, item.count]
	return ""


## A slot button was pressed while playing.
func _slot_pressed(slot: int) -> void:
	if state != "play" or player == null:
		return
	var id := str(_pair(student_id)[slot])
	if id == "excite" or id == "draw":
		# Held, not pressed: the student is already warming or chilling.
		return
	if id == "":
		hud.toast("Slot %s is empty. Press %s to fill it." % ["AB"[slot], controls.button_name("routines")], 3.5)
	elif Skills.all().has(id):
		player.cast_spell(id)
	else:
		_use_item(id)


## Writes the Planner's lines afresh: each {id, text, done, side}. One with
## `side` set is optional: it is listed apart, and is only ever the
## objective once nothing else is left to do, or while it also has `now` set
## because it is what is being done. A game that goes on for
## longer than a day uses this to keep the list to what matters now.
func plan(lines: Array) -> void:
	tasks = []
	for line in lines:
		if line is Dictionary and str(line.get("id", "")) != "":
			tasks.append({"id": str(line.id), "text": str(line.get("text", "")), "done": bool(line.get("done", false)), "side": bool(line.get("side", false)), "now": bool(line.get("now", false))})


func finish_task(id: String) -> void:
	for task in tasks:
		if task.id == id and not task.done:
			task.done = true
			Variations.emit_event("task.done", {"id": id})
			_checkpoint()


## Puts another student in this room, standing at `at`. The player can
## swap to anyone here, whenever they like: the two change places in the
## story, not in the room. Each keeps their own Strain, and whoever is not
## being played rests.
func join(id: String, at: Vector3, yaw := 0.0) -> void:
	if room == null or state == "title" or id == "" or id == student_id:
		return
	for other in _others:
		if other.id == id:
			return
	var who: Dictionary = Students.get_student(id)
	if str(who.get("id", "")) != id:
		return
	var figure := Figure.new()
	figure.colours = who
	figure.position = at
	figure.rotation.y = yaw
	# A Plate feels anyone left standing on it.
	figure.add_to_group("standing")
	room.add_child(figure)
	_others.append({"id": id, "node": figure, "strain": float(_strains.get(id, 0.0))})


## Brings everyone else in the room to the student's side: for a long room,
## where a swap would otherwise be a walk back to where they were left. It
## waits for the room to be running: in a conversation nothing in it is solid,
## so there is no telling where there is room to stand.
func gather() -> void:
	_gather_tries = 10


func _gather_now() -> void:
	if player == null or room == null or _others.is_empty():
		_gather_tries = 0
		return
	_gather_tries -= 1
	var back := Basis(Vector3.UP, player.yaw).z
	var side := Basis(Vector3.UP, player.yaw).x
	var space := player.get_world_3d().direct_space_state
	var taken: Array = []
	for i in _others.size():
		var found := false
		var foot := Vector3.ZERO
		# To either side and a little behind, and never straight behind, which
		# is where the camera is. By a wall, everyone goes on the open side.
		for place: Vector2 in [Vector2(1.1, 1.3), Vector2(-1.1, 1.3), Vector2(2.0, 1.3), Vector2(-2.0, 1.3), Vector2(1.2, 0.2), Vector2(-1.2, 0.2), Vector2(2.1, 0.2), Vector2(-2.1, 0.2), Vector2(1.1, -0.9), Vector2(-1.1, -0.9)]:
			if taken.has(place):
				continue
			var to: Vector3 = player.position + side * place.x + back * place.y
			var over := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.7, 0), room.to_global(to) + Vector3(0, 0.7, 0), 1)
			var under := PhysicsRayQueryParameters3D.create(room.to_global(to) + Vector3(0, 0.7, 0), room.to_global(to) - Vector3(0, 0.6, 0), 1)
			var ground := space.intersect_ray(under)
			if space.intersect_ray(over).is_empty() and not ground.is_empty():
				foot = room.to_local(ground.position)
				taken.append(place)
				found = true
				break
		if not found:
			# Nowhere yet, so try again. Failing that they stay where they are.
			continue
		(_others[i].node as Node3D).position = foot
		(_others[i].node as Node3D).rotation.y = player.yaw
	if taken.size() == _others.size():
		_gather_tries = 0


## Takes a student out of the player's hands. They are still in the room
## and in the story; the player just can't become them for now. `join`
## gives them back. Whoever is being played can't be taken.
func leave(id: String) -> void:
	for other in _others:
		if other.id == id:
			_strains[id] = other.strain
			_others.erase(other)
			return


## Puts the player in `id`'s shoes where they stand, with nobody left
## behind: for a room that only some of the students are in. If `id` is
## already in the room, this is a swap to them. `student.swapped` is sent.
func become(id: String) -> void:
	if state != "play" or player == null or id == "" or id == student_id:
		return
	if str(Students.get_student(id).get("id", "")) != id:
		return
	for other in _others:
		if other.id == id:
			_others.erase(other)
			_others.push_front(other)
			swap()
			return
	var was := student_id
	var at: Vector3 = player.position
	var yaw: float = player.yaw
	_strains[was] = player.strain
	room.remove_child(player)
	player.queue_free()
	student_id = id
	_spawn(float(_strains.get(id, 0.0)), at, yaw)
	_tell_slots(was)
	Variations.emit_event("student.swapped", {"id": student_id, "from": was})
	_checkpoint()


## Become the next student in the room. The one you were stays where they
## stood. `student.swapped` is sent, so a story can change whose eyes it
## is told through.
func swap() -> void:
	if state != "play" or player == null or _others.is_empty():
		return
	if not player.is_on_floor():
		hud.toast("Land first", 1.5)
		return
	var next: Dictionary = _others.pop_front()
	var was := student_id
	var was_at: Vector3 = player.position
	var was_yaw: float = player.yaw
	_strains[was] = player.strain
	var to_at: Vector3 = (next.node as Node3D).position
	(next.node as Node3D).queue_free()
	room.remove_child(player)
	player.queue_free()
	student_id = str(next.id)
	# The camera keeps looking the way it was, so the room stays put.
	_spawn(float(next.strain), to_at, was_yaw)
	join(was, was_at, was_yaw)
	_tell_slots(was)
	Variations.emit_event("student.swapped", {"id": student_id, "from": was})
	_checkpoint()


## After a swap: says who you are now, what is in their two slots and any
## taught routine their mind doesn't take to, with a pulse on the slots and
## a chime, so a change of slots never looks like something broke. The
## first time, it also says why.
func _tell_slots(was: String) -> void:
	var short := str(player.student.get("short", student_id))
	var line := "%s hands over to %s. Slots: %s, %s." % [str(Students.get_student(was).get("short", was)), short, _slot_label(student_id, 0) if _slot_label(student_id, 0) != "" else "empty",
		_slot_label(student_id, 1) if _slot_label(student_id, 1) != "" else "empty"]
	var knows := []
	for id in player.known:
		if _slot_of(student_id, id) < 0:
			knows.append(str(Skills.all()[id].get("name", id)))
	if not knows.is_empty():
		line += " %s also knows %s." % [short, ", ".join(knows)]
	var locked := _locked(player.student)
	if not locked.is_empty():
		var names := []
		for spell in locked:
			names.append(str(spell.name))
		line += " Not %s's: %s." % [short, ", ".join(names)]
	if not _seen.has("told:slots") and not locked.is_empty():
		_seen["told:slots"] = true
		note("Each of us has our own two slots, and only the routines our own mind takes to. Locked ones show in the menu with who can use them.")
	hud.toast(line, 5.5)
	hud.flash_slots()


## The routines taught so far that `student` doesn't take to, with who in
## the pod does: [{id, name, about, who: [short]}].
func _locked(student: Dictionary) -> Array:
	var every := Skills.all()
	var known := Skills.known(student, spells)
	var out := []
	for id in spells:
		if known.has(id) or not every.has(id):
			continue
		var who := []
		for other in Students.cast():
			if Skills.suited(other).has(id):
				who.append(str(other.get("short", other.get("id", ""))))
		out.append({"id": id, "name": str(every[id].get("name", id)), "about": str(every[id].get("about", "")), "who": who})
	return out


## Moves to another room, through a short fade.
func go(id: String) -> void:
	if state != "play" or not Variations.zones().has(id):
		return
	state = "fade"
	_hold(true)
	var keep: float = player.strain
	var fade := create_tween()
	fade.tween_property(_shade, "color:a", 1.0, 0.3)
	fade.tween_callback(_enter.bind(id, keep))
	fade.tween_property(_shade, "color:a", 0.0, 0.3)


# ------------------------------------------------------------------- inside

func _clear_room() -> void:
	_note_room()
	if room != null:
		room.queue_free()
		room = null
		player = null
		_orbit = null
	_others = []
	_gather_tries = 0


func _enter(id: String, strain: float) -> void:
	_clear_room()
	_room_id = id
	room = _make_room(id)
	_add_room()
	# What was solved here before is put back before anything has moved.
	if _rooms.get(id) is Dictionary and room.get("restore") is Callable and (room.restore as Callable).is_valid():
		room.restore.call((_rooms[id] as Dictionary).duplicate(true))
	_spawn(strain)
	state = "play"
	_hold(false)
	var first := not _seen.has(id)
	_seen[id] = true
	Variations.emit_event("room.entered", {"room": id, "node": room, "first": first})
	_checkpoint()


func _spawn(strain: float, at: Variant = null, yaw := 0.0) -> void:
	player = Player.new()
	player.student = Students.get_student(student_id)
	player.controls = controls
	player.bounds = room.bounds
	player.entrance = room.entrance
	player.entrance_yaw = room.entrance_yaw
	player.start_at = at
	player.start_yaw = yaw
	player.strain = strain
	player.known = Skills.known(player.student, spells)
	player.winded.connect(_winded)
	player.slot_pressed.connect(_slot_pressed)
	room.add_child(player)
	hud.player = player


## Stops or starts the room. A stopped room does not move, think or hurt.
func _hold(stop: bool) -> void:
	if room != null:
		room.process_mode = Node.PROCESS_MODE_DISABLED if stop else Node.PROCESS_MODE_INHERIT
	if player != null:
		player.locked = stop
		if stop:
			player.stop_casting()
	controls.menu_mode = stop
	# Nothing from before is left on screen to be read as if it were now.
	hud.hushed = stop
	hud.prompt = ""
	hud.detail = ""
	hud.panel = {}
	hud.tip = ""
	hud.signs = []
	controls.use_prompt = ""
	controls.swap_prompt = ""
	controls.slot_labels = ["", ""]
	controls.flush()


func _resume() -> void:
	state = "play"
	_hold(false)


func _talk_finished(picked: int) -> void:
	var tag := _talk_tag
	var picks: Array = talk.picks.duplicate()
	_talk_tag = ""
	_resume()
	if _reset_after_talk:
		_reset_after_talk = false
		_enter(_room_id, 30.0)
		_say_rested()
	Variations.emit_event("said", {"tag": tag, "picked": picked, "picks": picks})


## Strain reached the top. The room is built again, so nothing half-done
## carries over, but what was solved in it stays solved, and the student
## starts rested enough to try. A game that wants to say something about it
## calls `say` when it hears `student.winded`, and the room is rebuilt after
## that.
func _winded() -> void:
	if state != "play":
		return
	_reset_after_talk = true
	Variations.emit_event("student.winded", {"room": _room_id})
	if state == "play":
		_reset_after_talk = false
		_enter(_room_id, 30.0)
		_say_rested()


func _say_rested() -> void:
	hud.toast("%s needs a moment.%s What was finished here stays finished." % [str(player.student.get("short", student_id)),
		" Your pod can take over." if not _others.is_empty() else ""], 5.0)


func _use_item(id: String) -> void:
	for item in items:
		if item.id == id and item.count > 0 and player != null:
			item.count -= 1
			player.strain = maxf(0.0, player.strain - float(item.shed))
			Variations.emit_event("item.used", {"id": id, "student": student_id})
			if state == "play":
				hud.toast("%s: used" % str(item.name), 2.0)
	items = items.filter(func(item: Dictionary) -> bool: return item.count > 0)
	# Something used up leaves every slot it was in.
	if not items.any(func(item: Dictionary) -> bool: return item.id == id):
		for who in _slots:
			for slot in 2:
				if _slots[who][slot] == id:
					_slots[who][slot] = ""


func _journal() -> Dictionary:
	var student: Dictionary = Students.get_student(student_id)
	var every := Skills.all()
	var known := []
	for id in Skills.known(student, spells):
		known.append({"id": id, "name": str(every[id].get("name", id)), "about": str(every[id].get("about", "")),
			"strain": float(every[id].get("strain", 10.0))})
	return {
		"student": student,
		"strain": player.strain if player != null else 0.0,
		"spells": known, "locked": _locked(student), "slots": _pair(student_id).duplicate(),
		"items": items, "tasks": tasks, "notes": notes, "read": _read, "objective": hud.objective, "pod": Variations.rule("kinesis.pod", []),
	}


func _process(delta: float) -> void:
	if _saving == "saving":
		# The runtime says when a save is written, and says nothing when a
		# late one can't be.
		if Time.get_ticks_msec() - _asked > SAVE_WAIT * 1000.0:
			_saving = "failed"
			_show_place()
	if state == "title" and _orbit != null:
		_orbit_turn += delta * 0.12
		_place_orbit()
		return
	if state != "play" or player == null:
		return
	if _gather_tries > 0:
		_gather_now()
	hud.objective = ""
	for task in tasks:
		if not task.done and (hud.objective == "" or not task.get("side", false)):
			hud.objective = ("Optional: " if task.get("side", false) else "") + task.text
			if not task.get("side", false):
				break
	for task in tasks:
		if task.get("now", false) and not task.done:
			hud.objective = "Optional: " + task.text
	# Whoever is not being played gets their breath back.
	for other in _others:
		other.strain = maxf(0.0, float(other.strain) - Students.recovery(Students.get_student(str(other.id))) * delta)
	hud.others = _others
	controls.swap_prompt = "" if _others.is_empty() else str(Students.get_student(str(_others[0].id)).get("short", ""))
	controls.slot_labels = [_slot_label(student_id, 0), _slot_label(student_id, 1)]
	hud.slots = controls.slot_labels
	player.slots = _pair(student_id)
	if controls.take("swap"):
		swap()
		return
	var stands: Dictionary = room.status.call() if room.get("status") is Callable and (room.status as Callable).is_valid() else {}
	hud.detail = str(stands.get("detail", ""))
	hud.panel = stands.get("panel", {})
	hud.tip = str(stands.get("tip", ""))
	if hud.tip != "" and stands.has("tip_key") and controls.device != "touch":
		hud.tip = "%s  %s" % [controls.button_name(str(stands.tip_key)), hud.tip]
	hud.signs = room.spots.filter(func(one: Dictionary) -> bool: return one.has("sign") and (not one.has("when") or (one.when as Callable).call())).map(func(one: Dictionary) -> Dictionary: return {"text": str(one.sign), "at": one.at})
	var spot := _nearest_spot()
	hud.prompt = spot.get("prompt", "")
	controls.use_prompt = hud.prompt
	if controls.take("pause"):
		_checkpoint()
		state = "menu"
		_hold(true)
		menu.open(_journal())
		return
	if controls.take("routines"):
		state = "menu"
		_hold(true)
		menu.open(_journal(), true, true)
		return
	var tap: Variant = controls.take_tap()
	if tap != null:
		player.select_on_screen(tap)
	if not spot.is_empty() and controls.take("use"):
		Variations.emit_event("spot.used", {"room": _room_id, "spot": str(spot.get("id", ""))})


func _nearest_spot() -> Dictionary:
	var best := {}
	var gap := INF
	for spot in room.spots:
		if spot.has("when") and not (spot.when as Callable).call():
			continue
		var offset: Vector3 = player.global_position - spot.at
		var d := Vector2(offset.x, offset.z).length()
		if d < float(spot.radius) and absf(offset.y) < 1.6 and d < gap:
			gap = d
			best = spot
	return best
