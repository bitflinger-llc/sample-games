extends Node
## Kinesis: the story, and only the story. The Kinesis Kit supplies the rules
## and Wrenfield supplies the school. This layer names the students, writes
## the Planner, and listens for what happens so the right people can say the
## right thing about it.

const Story := preload("res://layers/kinesis/story.gd")
const Cast := preload("res://layers/kinesis/cast.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Year := preload("res://layers/kinesis/year.gd")

## The shape of the story's part of a save.
const SAVE_VERSION := 3
## What each room is called on the title and in the save slot.
const PLACES := {"courtyard": "Courtyard", "atrium": "Atrium", "corridor": "East corridor", "boathouse": "Boathouse", "enginehouse": "Engine house",
	"drillhall": "Drill hall", "classroom": "Room 14", "dininghall": "Dining hall", "maproom": "Map room", "boilerhouse": "Boiler house",
	"grounds": "The grounds", "trials": "The Winter Trials", "greenhouse": "The glasshouse", "lab": "Lab 3", "library": "The library", "cellars": "The coal cellar", "chapel": "The chapel",
	"lawn": "The iced lawn", "infirmary": "The infirmary", "tunnels": "The steam tunnels", "machinehall": "The machine hall", "gallery": "The glass wing", "office": "The Dean's office", "boardroom": "The board room",
	"culvert": "The culvert", "greathall": "The great hall", "terrace": "The terrace", "fogyard": "The yard, in fog", "belltower": "The bell tower", "clockroom": "The clock room",
	"frostnight": "The glasshouse, at night", "cleanrun": "The empty drill hall", "serverroom": "The server room", "garage": "The bus garage, Ness", "labnight": "Lab 3, at night", "thirteenth": "The thirteenth way",
	"pond": "The pond", "mirrors": "Backstage"}
## The Planner lines that belong to the first day of classes.
const DAY_TWO := ["drill", "class", "lunch", "duty"]
## What is said on first walking into a room, by the tag it is said with.
const INTROS := {"courtyard": "opening", "atrium": "sealed", "boathouse": "boathouse", "enginehouse": "enginehouse", "drillhall": "drill", "classroom": "lesson",
	"dininghall": "lunch", "maproom": "quiet", "boilerhouse": "duty"}

const ABE_AT := Vector3(16.2, 0, 2.6)
const COACH_AT := Vector3(-17.4, 0, -4.4)
const WREN_AT := Vector3(12.6, 0, 4.4)
const FERRANT_AT := Vector3(7.2, 0, 1.2)
## Where Mr. Hollis stands in the engine house. He is there until his crew is
## moved, on the first day of classes.
const HOLLIS_AT := Vector3(-19.6, 0, 0.8)
const HOLLIS_LOOK := {"skin": "cf9f82", "hair": "8f8a84", "coat": "3f4f5c", "trim": "a5452f", "legs": "3a4854", "cut": "bald", "wear": "jacket", "manner": "steady"}
const ADE_AT := Vector3(13.55, 0, 0.1)
const ADE_LOOK := {"skin": "5e3d2b", "hair": "17141a", "coat": "d8d2c4", "trim": "5a3f7a", "legs": "26242e", "cut": "crop", "wear": "overalls", "manner": "steady"}
## A few people with somewhere else to be. Nobody has to walk round them.
const PASSING := {
	"courtyard": [[Vector3(9.6, 0, 6.4), 1.9, 1.7, "bob", "coat", "5a5148"], [Vector3(10.5, 0, 6.9), -1.2, 1.5, "fringe", "jacket", "7a3b2c"],
		[Vector3(-1.2, 0, 7.2), 2.6, 1.8, "part", "coat", "3a4a5a"], [Vector3(-0.3, 0, 7.6), -2.2, 1.62, "curls", "hoodie", "55604a"]],
	"dininghall": [[Vector3(-8.2, 0, 3.0), 2.4, 1.66, "bob", "cardigan", "1f4390"], [Vector3(-7.4, 0, 3.2), -2.0, 1.72, "crop", "sweater", "7d2746"],
		[Vector3(-2.6, 0, -2.9), 0.5, 1.6, "tail", "blazer", "242038"], [Vector3(-1.8, 0, -3.2), 1.4, 1.75, "flop", "hoodie", "125c48"], [Vector3(-0.2, 0, 5.4), 3.0, 1.58, "curls", "vest", "b9832a"]],
}
const WREN_LOOK := {"skin": "dcb692", "hair": "8a8790", "coat": "2b2836", "trim": "7b4fe0", "legs": "1f1d27", "cut": "part", "wear": "coat", "manner": "steady"}

## Who else is in each room, and where they stand: a few at a time, as the
## story needs them, never all eight. Whoever the player is, is left out.
const WITH := {
	# The same three from the gate to the boathouse door: they get locked in
	# together, and get out together.
	"courtyard": {"who": ["imani", "teo", "june"], "at": [Vector3(-11.0, 0, 2.6), Vector3(-9.6, 0, -2.4)]},
	"atrium": {"who": ["imani", "teo", "june"], "at": [Vector3(-10.5, 0, -3.6), Vector3(-9.2, 0, 4.6)]},
	"corridor": {"who": ["imani", "teo", "june"], "at": [Vector3(-12.2, 0, 0.6), Vector3(-13.2, 0, -0.6)]},
	# First period. Coach picks the three who can move things, and each of
	# them can get through the hall. `only` means the player is one of them:
	# who a room offers is the hint to what it wants.
	"drillhall": {"who": ["vik", "tamsin", "teo"], "only": true, "at": [Vector3(-19.4, 0, 2.4), Vector3(-18.2, 0, -1.8)]},
	# Second period. Dr. Ferrant picks the three who can hold a thing still.
	"classroom": {"who": ["imani", "jonah", "june"], "only": true, "at": [Vector3(-5.4, 0, 0.8), Vector3(-1.6, 0, -3.6)]},
	# Lunch. Getting to the hatch means moving trolleys, so it is the ones
	# who shove and drag, and Bo.
	"dininghall": {"who": ["bo", "tamsin", "vik"], "only": true, "at": [Vector3(-11.8, 0, 2.2), Vector3(-10.8, 0, 0.9)]},
	# A free period, and Teo's alone. Tamsin is there, and not to be walked as.
	"maproom": {"who": ["teo"], "only": true, "at": []},
	# Evening duty. The ones who can read a machine, and the one who can
	# hear what it is doing.
	"boilerhouse": {"who": ["june", "imani", "tamsin"], "only": true, "at": [Vector3(-13.6, 0, 2.2), Vector3(-12.6, 0, -1.6)]},
	# The engine house takes more than one of them, so four come down.
	"enginehouse": {"who": ["imani", "teo", "june", "vik", "tamsin"], "at": [Vector3(-20.6, 0, 4.8), Vector3(-21.2, 0, -0.4), Vector3(-18.6, 0, 6.2), Vector3(-18.4, 0, 2.8)]},
}

var _you := ""
var _room := ""
var _node: Node3D
var _told: Dictionary = {}
## "arrival" until the first night, then "day2", then "year".
var _phase := "arrival"
## The rest of the year, once the first day is over.
var _year: Node
## The story's part of the last checkpoint, copied as the kit takes it, so
## the two parts of a save are always from the same moment.
var _taken: Dictionary = {}
## The same, for the last checkpoint that is known to have been written.
var _kept: Dictionary = {}
## Things the others say in passing, waiting for the last one to be read.
var _barks: Array = []
var _hush := 0.0


func _ready() -> void:
	# Every room of the academy is drawn as a storybook miniature.
	Variations.set_rule("kinesis.storybook", Variations.zones().keys())
	Variations.set_rule("kinesis.cast", Cast.everyone())
	Variations.set_rule("kinesis.tasks", [
		{"id": "advisor", "text": "Find your pod advisor"},
		{"id": "inside", "text": "Get in out of the rain"},
		{"id": "atrium", "text": "Get through the atrium"},
		{"id": "boathouse", "text": "Find Pod 8: the boathouse"},
		{"id": "settle", "text": "Rest at your bunk until morning"},
		{"id": "drill", "text": "First period: get through the drill hall"},
		{"id": "class", "text": "Second period: hold three flasks for Dr. Ferrant"},
		{"id": "lunch", "text": "Lunch: get your flask filled at the kitchen hatch"},
		{"id": "duty", "text": "Evening duty: get steam to the number two pump"},
	])
	# The story decides what is behind the drill hall's far door.
	Variations.set_rule("wrenfield.after_drill", "")
	Variations.set_rule("wrenfield.after_class", "")
	Variations.set_rule("wrenfield.after_dining", "")
	Variations.set_rule("wrenfield.after_boilers", "")
	Variations.set_rule("wrenfield.after_maproom", "")
	# The duty card teaches Spark, and the pump wants it.
	Variations.set_rule("wrenfield.pump_needs_spark", true)
	Variations.set_rule("kinesis.title", {"title": "K I N E S I S",
		"line": "Wrenfield Academy. Arrival day. Who are you?",
		"foot": "A freshman year, from the gate to the end of June.", "everyone": "The whole pod is yours to play."})
	# The story keeps who you are and what has already been said to you.
	Variations.set_rule("kinesis.places", PLACES)
	# From the yard every room can be walked to again.
	Variations.set_rule("kinesis.revisit", "grounds")
	# 0.6.0 ended with the first day. There is a year after it now.
	Variations.set_rule("kinesis.continues", ["First day complete"])
	_year = Year.new()
	_year.story = self
	add_child(_year)
	_set_phase("arrival")
	Variations.save_part("kinesis-story", func() -> Dictionary: return _taken)
	Variations.event.connect(_on_event)
	_tell_pod()


func _process(delta: float) -> void:
	_hush = maxf(0.0, _hush - delta)
	if _hush <= 0.0 and not _barks.is_empty():
		Variations.emit_event("toast", {"text": _barks.pop_front(), "seconds": 5.0})
		_hush = 5.2


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"student.chosen":
			_you = str(payload.get("id", ""))
			_told = {}
			_barks = []
			_set_phase("arrival")
			if bool(payload.get("resumed", false)):
				_pick_up(payload)
			_tell_pod()
		"checkpoint.taken":
			_taken = {"version": SAVE_VERSION, "you": _you, "phase": _phase, "beat": _year.beat, "told": _told.keys()}
		"checkpoint.saved":
			_kept = _taken
		"student.swapped":
			# The story is told through whoever the player is now.
			_you = str(payload.get("id", ""))
		"room.entered":
			if _year.entered(str(payload.get("room", "")), payload.get("node")):
				_room = str(payload.get("room", ""))
				_node = payload.get("node")
				_barks = []
				return
			_entered(str(payload.get("room", "")), payload.get("node"), not _told.has("heard:" + str(INTROS.get(str(payload.get("room", "")), ""))))
		"spot.used":
			_used(str(payload.get("spot", "")))
		"said":
			_said(str(payload.get("tag", "")), payload.get("picks", []))
		"student.winded":
			if _phase == "year":
				return
			_say(Story.WINDED_AGAIN if str(payload.get("room", "")) == "drillhall" else Story.WINDED)
		"atrium.iced", "enginehouse.iced":
			if _once("ice"):
				_usher("That's ice now, which is still a slip hazard. I have to keep the doors sealed. Sorry.", 6.0)
				_note("Freezing a puddle doesn't count as dry. The Usher just files it under ice.")
		"atrium.refilled", "enginehouse.refilled":
			if _once("leak"):
				_usher("The floor under the pipe is wet again. I don't think that's your fault.", 5.0)
				_note("The puddle under the pipe comes back. Stop the drip first.")
			if event_name == "atrium.refilled":
				_aside("joint", Story.JOINT)
		"atrium.dried", "enginehouse.dried":
			_usher("Thank you. Wet places left: %d. The doors stay sealed for now." % int(payload.get("left", 0)), 4.0)
			if event_name == "atrium.dried":
				_aside("burst", Story.BURST)
				_aside("joint", Story.JOINT)
		"target.changed":
			if _room == "atrium" and str(payload.get("name", "")) == "leaking joint" and str(payload.get("state", "")) == "frozen":
				_aside("freeze", Story.FREEZE)
		"boathouse.warmed":
			if _you == "tamsin":
				Variations.emit_event("toast", {"text": Story.WARMED_AS, "seconds": 5.0})
			else:
				Variations.emit_event("toast", {"text": Story.WARMED, "seconds": 5.0})
			Variations.emit_event("checkpoint", {})
		"atrium.opened":
			Variations.emit_event("task.finish", {"id": "atrium"})
			_barks = []
			_say(Story.dry(_you))
		"enginehouse.opened":
			_usher("That's the whole floor dry. It hasn't been since I was switched on. The upper door is open.", 6.0)
			_note("The engine house floor: dry, for the first time on record. The Usher checked the record.")
		"door.shut":
			Variations.emit_event("toast", {"text": "The drill hall opens tomorrow morning.", "seconds": 4.0})
		"door.sealed":
			if str(payload.get("why", "")) == "leak":
				_usher("The floor must be dry and the leak stopped. That pipe is still dripping. I'm sorry.", 4.5)
			else:
				_usher("I can't open that while the floor is wet. I'm sorry.", 3.5)
		"usher.seized":
			if bool(payload.get("porter", false)):
				_usher("My lift has come down, and I'm not sure why. You should be able to get past.", 4.0)
				_aside("lift", Story.LIFT_DOWN)
			else:
				_usher("I seem to have stopped. Give me a moment.", 4.0)
		"usher.bumped":
			if _once("bump"):
				_usher("Careful. I'd rather you didn't walk through the wet part.", 3.5)
		"drillhall.gate":
			if int(payload.get("bay", 0)) == 1 and bool(payload.get("open", false)) and _once("plate"):
				_note("The plate wants weight and isn't fussy whose. A crate moves one step for a Push or a Pull.")
				Variations.emit_event("learn", {"id": "shatter"})
				_note("Coach, from two bays back: \"Shatter. Cold first, then break it. Some of you.\"")
		"thing.held":
			if _once("held"):
				Variations.emit_event("toast", {"text": "It flexes and holds. Glass only cracks when it's cold.", "seconds": 5.0})
		"thing.broken":
			if _once("broken"):
				_note("Cold first, then Shatter. Whatever can't flex, breaks.")
		"panel.written":
			if _once("written"):
				_note("A machine reads warm and cold as ones and noughts. Tap what its lamps show and it thinks you're in charge.")
		"ward.spent":
			if _once("ward"):
				Variations.emit_event("toast", {"text": "The Ward took that one. It's gone now.", "seconds": 4.0})
		"droid.reached":
			if _once("tagged"):
				_usher("Tag. That's one to me. I'm required to keep count.", 4.0)
		"droid.hurt":
			if str(payload.get("how", "")) == "spark" and int(payload.get("left", 0)) > 0 and _once("sparked"):
				_usher("I've lost a moment. Did you take it? I'd like it back.", 4.0)
			elif str(payload.get("how", "")) == "slam" and int(payload.get("left", 0)) > 0 and _once("slammed"):
				_usher("That was the wall. I know where the wall is. I'm embarrassed.", 4.0)
		"droid.down":
			var droid: Variant = payload.get("droid")
			if droid != null:
				droid.say(str(Story.DROID_DOWN.get(str(payload.get("name", "")), "Shutting down. It was nice to be included.")), 5.0)
		"drillhall.bay":
			if int(payload.get("bay", 0)) == 3:
				Variations.emit_event("toast", {"text": "Two red lamps on the far gate: the warden and the chaser. Put one down and its lamp goes out.", "seconds": 7.0})
			else:
				Variations.emit_event("toast", {"text": "The way out stays shut until someone wins a bout in the ring.", "seconds": 6.0})
		"drillhall.locked":
			var waiting: Array = payload.get("waiting", [])
			if int(payload.get("bay", 0)) == 4:
				Variations.emit_event("toast", {"text": "Shut. Win the bout in the ring first.", "seconds": 3.5})
			elif waiting.size() == 2:
				Variations.emit_event("toast", {"text": "Two lamps still lit: the warden and the chaser. Both have to go down.", "seconds": 4.5})
			elif waiting.size() == 1:
				Variations.emit_event("toast", {"text": "One lamp still lit: the %s. Put it down." % str(waiting[0]), "seconds": 4.5})
		"drillhall.cleared":
			_say(Story.CLEARED)
		"rival.pushed":
			var rival: Variant = payload.get("rival")
			if rival != null and _once("pushed"):
				rival.say("Too slow, boathouse.", 3.0)
		"rival.blocked":
			if _once("mat"):
				Variations.emit_event("toast", {"text": "The mat took that one. He needs a moment before the next.", "seconds": 4.0})
		"rival.hurt":
			var hurt: Variant = payload.get("rival")
			var left := int(payload.get("left", 0))
			if hurt != null and left > 0:
				hurt.say("Lucky." if left == 2 else "Okay. Ow. Lucky twice.", 3.0)
		"drillhall.done":
			Variations.emit_event("task.finish", {"id": "drill"})
			_say(Story.drilled(_you, _short()))
		"drillhall.left":
			_say(Story.TO_CLASS, "toclass")
		"classroom.flasks":
			if int(payload.get("held", 0)) >= 1 and _once("counting"):
				# Imani stops picturing and starts counting, whoever is watching.
				Variations.emit_event("learn", {"id": "steady"})
				if _you == "imani":
					Variations.emit_event("toast", {"text": "Imani: \"Bead's in the brass. Now count it, and don't stop counting.\"", "seconds": 5.0})
					_note("Steady: count a thing's heat and it stays put. Ferrant's method is to picture it. Mine works.")
				else:
					_note("Imani has stopped trying to picture it. She's counting under her breath, and her flask isn't moving.")
		"classroom.slipped":
			Variations.emit_event("toast", {"text": "Dr. Ferrant: \"Number %d has wandered. Begin again.\"" % int(payload.get("flask", 1)), "seconds": 4.0})
		"classroom.done":
			Variations.emit_event("task.finish", {"id": "class"})
			_say(Story.CLASS_DONE)
			_note("Ferrant took two marks off Imani for holding three flasks perfectly, the wrong way.")
		"classroom.left":
			_say(Story.END, "tolunch")
		"dining.tidied":
			if _once("tidied"):
				_note("The arm put the trolley back in the gap. It isn't blocking me. It's tidying, and I'm in the tidy.")
				Variations.emit_event("toast", {"text": "The arm puts it back. Chill its elbow until it seizes, or be quick.", "seconds": 6.0})
		"dining.seized":
			if _once("armseized"):
				Variations.emit_event("toast", {"text": "The arm has stopped mid-thought. It will thaw.", "seconds": 4.0})
		"dining.served":
			Variations.emit_event("task.finish", {"id": "lunch"})
			_say(Story.served(_short()))
			_note("Ade Okafor, Pod 5, works the kitchen hatch. Breakfast shift starts at five. It comes off his fees.")
		"dining.left":
			Variations.emit_event("go", {"room": "maproom"})
		"maproom.left":
			_say(Story.LUNCH_END, "toduty")
		"boiler.valve":
			if _once("valve"):
				_note("Hot opens a valve. Frozen shuts it. In between it stays how I left it.")
		"boiler.blew":
			Variations.emit_event("toast", {"text": "Pressure released. The relief valve put every valve back. Try again.", "seconds": 6.0})
			if _once("blew"):
				_note("Never shut all three. Open the feed before the last bypass goes cold.")
		"boiler.dry":
			Variations.emit_event("toast", {"text": "The pump turns over and stops. Nothing is reaching it yet.", "seconds": 5.0})
		"boiler.nospark":
			Variations.emit_event("toast", {"text": "Pump needs a spark. The duty card says how.", "seconds": 5.0})
		"boiler.routed":
			if _once("routed"):
				_say(Story.ROUTED)
				_note("Steam's going to the pump and nowhere else. The pump still isn't turning.")
		"boiler.pumping":
			Variations.emit_event("task.finish", {"id": "duty"})
			_say(Story.PUMPING)
		"boiler.left":
			_say(Story.DUTY_END, "end")


func _entered(room: String, node: Variant, first: bool) -> void:
	_room = room
	_node = node as Node3D
	_barks = []
	# A few of the pod are in every room, never all of them. Who they are
	# depends on where you are, and you are never one of them.
	var here: Dictionary = WITH.get(room, {})
	var places: Array = here.get("at", [])
	if bool(here.get("only", false)) and not (here.who as Array).has(_you):
		# Not one of the students this room is for: walk in as the first.
		Variations.emit_event("become", {"id": here.who[0]})
	var placed := 0
	# Coming back to a room partway through it: the others are at your
	# side, and not back where the room begins.
	var moved_in: bool = bool((node as Node3D).get("moved_in"))
	for id in here.get("who", []):
		if id != _you and placed < places.size():
			var at: Vector3 = places[placed]
			var door: Vector3 = (node as Node3D).get("entrance")
			if moved_in:
				at = door + Vector3(0.3, 0, 0.9 if placed == 0 else -0.9)
			Variations.emit_event("join", {"id": id, "at": at, "yaw": atan2(-(door.x - at.x), -(door.z - at.z))})
			placed += 1
			if _phase == "day2":
				_meet(id)
	_meet(_you)
	if _told.has("carry"):
		_told.erase("carry")
		_say(Story.DUTY_END, "end")
		return
	for one in PASSING.get(room, []):
		Build.person(node, one[0], one[1], one[2], {"skin": ["c99a72", "8a5a3c", "e0b896", "5b3a29"][int(absf(one[0].x) * 10.0) % 4], "hair": "2a2420", "coat": one[5], "trim": "8a8790", "legs": "26242e", "cut": one[3], "wear": one[4]})
	match room:
		"courtyard":
			# Abe waits under the porch every time the yard is built.
			Build.person(node, ABE_AT, PI / 2.0, 1.82,
				{"skin": "b98a66", "hair": "5a5148", "coat": "55604a", "trim": "c9772b", "legs": "2b2b33"})
			node.spots.append({"id": "abe", "at": ABE_AT, "radius": 2.2, "prompt": "Talk to Abe Falk"})
			# The owner is on the steps, shaking hands, and his son is
			# waiting four feet away with a trunk.
			Build.person(node, WREN_AT, -2.2, 1.88, WREN_LOOK)
			Build.person(node, WREN_AT + Vector3(1.3, 0, 0.9), -2.6, 0.0, Cast.ALL.jonah)
			node.spots.append({"id": "wren", "at": WREN_AT + Vector3(-0.6, 0, -0.6), "radius": 1.8, "prompt": "Talk to Mr. Wren"})
			if first:
				_say(Story.pick(Story.OPENING, _you), "opening")
		"boathouse":
			Variations.emit_event("task.finish", {"id": "boathouse"})
			_settle_in(node)
			if first:
				_say(Story.boathouse(_you, _short(), Story.TRIO if Story.TRIO.has(_you) else []), "boathouse")
		"enginehouse":
			if _phase == "arrival":
				Build.person(node, HOLLIS_AT, 1.9, 1.7, HOLLIS_LOOK)
				node.spots.append({"id": "hollis", "at": HOLLIS_AT, "radius": 2.0, "prompt": "Talk to Mr. Hollis"})
			if first:
				_say(Story.ENGINE_HOUSE, "enginehouse")
		"drillhall":
			# Coach Tuala stands by the first bench every time.
			Build.person(node, COACH_AT, 2.3, 1.74,
				{"skin": "8a6248", "hair": "2a2422", "coat": "2e4a44", "trim": "d8d2e6", "legs": "26242e", "cut": "bun", "wear": "jacket", "manner": "steady"})
			node.spots.append({"id": "coach", "at": COACH_AT, "radius": 2.2, "prompt": "Talk to Coach Tuala"})
			if first:
				_say(Story.drill(_you, _short()), "drill")
		"maproom":
			Build.person(node, Vector3(1.6, 0, -2.3), 2.6, 0.0, Cast.ALL.tamsin)
			node.spots.append({"id": "tamsin", "at": Vector3(1.4, 0, -1.6), "radius": 1.6, "prompt": "Talk to Tamsin"})
			if first:
				_say(Story.QUIET, "quiet")
		"boilerhouse":
			if first:
				_say(Story.duty(_you, _short(), _wren_said()), "duty")
		"dininghall":
			# The owner eats with the first-years, and June is beside him.
			Build.person(node, Vector3(-10.7, 0, -2.0), -PI / 2.0, 1.88, WREN_LOOK)
			Build.person(node, Vector3(-10.4, 0, -3.3), -2.4, 0.0, Cast.ALL.june)
			# Behind the counter, where anyone at the hatch can see him.
			Build.person(node, ADE_AT, PI / 2.0, 1.78, ADE_LOOK)
			node.spots.append({"id": "wren", "at": Vector3(-11.4, 0, -1.6), "radius": 1.6, "prompt": "Talk to Mr. Wren"})
			if first:
				_say(Story.lunch(_you, _short()), "lunch")
		"classroom":
			Build.person(node, FERRANT_AT, PI / 2.0, 1.63,
				{"skin": "c9a184", "hair": "b8b4ae", "coat": "5a3d1e", "trim": "d8d2e6", "legs": "2a2630", "cut": "bun", "wear": "cardigan", "manner": "precise"})
			if first:
				_say(Story.lesson(_you, _short()), "lesson")
		"atrium":
			Variations.emit_event("task.finish", {"id": "inside"})
			if first:
				_say(Story.sealed(_you), "sealed")


func _used(spot: String) -> void:
	if _phase == "year" and _year.used(_room, spot):
		return
	match spot:
		"abe":
			if _once("abe"):
				_note("Abe Falk, pod advisor: \"They mean well. Write that down.\"")
				Variations.emit_event("task.finish", {"id": "advisor"})
				_say(Story.pick(Story.ABE, _you))
			else:
				_say(Story.ABE_AGAIN)
		"wren":
			if _room == "dininghall":
				_say(Story.WREN_LUNCH)
			elif _once("wren"):
				_note("Calder Wren, on the steps: knew my name before I said it. Greeted his own son last, by his full name.")
				_say(Story.wren(_you))
			else:
				_say(Story.WREN_AGAIN)
		"tamsin":
			_say(Story.QUIET_ASK if _once("which") else Story.QUIET_AGAIN)
		"card":
			_say(Story.CARD)
			if _once("card"):
				Variations.emit_event("learn", {"id": "spark"})
				_note("Spark: flick a wire warm, cold, warm, till it rings. The card says that restarts a stalled pump. The pencil says find out why it stalls.")
		"ferrant":
			_say(Story.FERRANT if _once("ferrant") else Story.FERRANT_AGAIN)
		"paper":
			if _once("news"):
				_note("The paper under the porch: Lattice closed a record round. The owner's name is Wren, like the school.")
			_say(Story.NEWS)
		"porter":
			if _once("porter"):
				_note("The porter is waiting for rooms to be assigned. It stands on a hydraulic lift.")
			_say(Story.porter(_you))
		"coach":
			_say(Story.COACH if _once("coach") else Story.COACH_AGAIN)
		"ring":
			if _once("ring"):
				_say(Story.BOUT, "bout")
		"hollis":
			if _once("hollis"):
				_note("Mr. Hollis runs the boilers with three others. He started at nineteen. He calls them the girls.")
				_say(Story.HOLLIS)
			else:
				_say(Story.HOLLIS_AGAIN)
		"rest":
			if _phase == "arrival":
				_say(Story.night(_warm()), "night")
		_:
			if spot.begins_with("meet:"):
				var id := spot.trim_prefix("meet:")
				if _told.has("met:" + id):
					_say([{"who": str(Cast.ALL[id].short), "text": Story.MET_AGAIN[id]}])
				else:
					_meet(id)
					_say(Story.MEET_AGAIN[id] if Story.TRIO.has(id) and Story.TRIO.has(_you) else Story.MEET[id], "meet")


func _said(tag: String, picks: Array = []) -> void:
	# Heard once it has been heard, not once it has begun: someone who stops
	# playing in the middle of it hears it again.
	if _year.said(tag, picks):
		return
	if INTROS.values().has(tag):
		_told["heard:" + tag] = true
	match tag:
		"opening":
			Variations.emit_event("toast", {"text": "Others from your pod are here. Swap to walk as one of them. Each tires on their own.", "seconds": 7.0})
		"enginehouse":
			Variations.emit_event("toast", {"text": "Too much here for one of you. Swap when your Strain climbs.", "seconds": 7.0})
		"sealed":
			Variations.emit_event("toast", {"text": "Aim at a puddle and hold Excite to boil it away. Watch your Strain.", "seconds": 6.0})
		"boathouse":
			Variations.emit_event("toast", {"text": "Say hello, warm your hands at the stove, or find your bunk. Rest when you're ready.", "seconds": 7.0})
		"meet":
			if _met() >= Cast.ORDER.size() and _once("everyone"):
				_note("Pod 8: all eight of us, in a boathouse. Worst room in the school.")
				_say(Story.EVERYONE)
		"night":
			Variations.emit_event("prologue.done", {})
			Variations.emit_event("task.finish", {"id": "settle"})
			_set_phase("day2")
			_say(Story.MORNING, "morning")
		"morning":
			Variations.emit_event("go", {"room": "drillhall"})
		"drill":
			Variations.emit_event("learn", {"id": "push"})
			Variations.emit_event("learn", {"id": "pull"})
			Variations.emit_event("toast", {"text": "You carry two routines. Press {routines} to swap one for Push or Pull.", "seconds": 7.0})
		"toclass":
			Variations.emit_event("go", {"room": "classroom"})
		"quiet":
			_note("Map room, top of the east stair. Two doors, one window. Tamsin's in it. We don't talk. Best room in the school.")
		"toduty":
			Variations.emit_event("go", {"room": "boilerhouse"})
		"duty":
			Variations.emit_event("toast", {"text": "Steam to the pump and nowhere else. Hot opens a valve, frozen shuts it.", "seconds": 7.0})
		"tolunch":
			Variations.emit_event("go", {"room": "dininghall"})
		"lunch":
			# What June told him, for her to think about later.
			if not picks.is_empty() and _wren_said() < 0:
				_told["fix:%d" % int(picks[0])] = true
			Variations.emit_event("toast", {"text": "A Push or a Pull moves a trolley out of its gap. The arms put them back.", "seconds": 7.0})
		"lesson":
			Variations.emit_event("toast", {"text": "Each flask has a brass band on its gauge. Get the bead inside it: all three, for ten seconds.", "seconds": 8.0})
		"bout":
			Variations.emit_event("toast", {"text": "When his hand glows, get behind a mat, or Push first and spoil it.", "seconds": 6.0})
		"end":
			# The first day is over, and the year goes on from the grounds.
			_set_phase("year")
			_year.begin()
			return
	Variations.emit_event("checkpoint", {})


## Something one of the three says while the player is busy, once each, and
## only while those three are who is there.
func _aside(key: String, text: String) -> void:
	if Story.TRIO.has(_you) and _once("aside:" + key):
		_barks.append(text)


## Everyone who isn't being played, somewhere in the boathouse and up for a
## word, and the player's own bunk.
func _settle_in(node: Node3D) -> void:
	for id in Cast.ORDER:
		if id == _you:
			continue
		var home: Dictionary = Story.AT_HOME[id]
		Build.person(node, home.at, home.yaw, 0.0, Cast.ALL[id])
		node.spots.append({"id": "meet:" + id, "at": home.at, "radius": 1.5, "prompt": "Talk to " + str(Cast.ALL[id].short) if _told.has("met:" + id) else "Say hello to " + str(Cast.ALL[id].short)})
	# Boys to the left of the new wall and girls to the right of it, and
	# Teo by the door.
	var order: Array = ["teo", "vik", "bo", "jonah", "imani", "june", "tamsin", "lali"]
	var bunks: Array = node.get_meta("bunks", [])
	var mine := order.find(_you)
	if mine >= 0 and mine < bunks.size():
		node.spots.append({"id": "rest", "at": bunks[mine], "radius": 1.1, "prompt": "Rest until morning", "sign": "Your bunk", "when": func() -> bool: return _phase == "arrival"})
	node.status = func() -> Dictionary:
		return {"detail": "Past the curtains, on the %s. Say hello first if you like: %d/%d met." % ["left" if mine < 4 else "right", _met(), Cast.ORDER.size()]} if _phase == "arrival" else {}


func _warm() -> bool:
	return is_instance_valid(_node) and _node.has_meta("warm") and (_node.get_meta("warm") as Callable).call()


## Which of the three answers June gave Mr. Wren, or -1.
func _wren_said() -> int:
	for i in Story.WREN_FIX.size():
		if _told.has("fix:%d" % i):
			return i
	return -1


func _meet(id: String) -> void:
	if id != "" and _once("met:" + id):
		_tell_pod()


func _met() -> int:
	return Cast.ORDER.filter(func(id: String) -> bool: return _told.has("met:" + id)).size()


func _tell_pod() -> void:
	Variations.set_rule("kinesis.pod", Story.pod(Cast.ALL, Cast.ORDER, func(id: String) -> bool: return _told.has("met:" + id)))


## Moves the story on a day, and with it what the west door does.
func _set_phase(phase: String) -> void:
	_phase = phase
	if phase != "year":
		Variations.set_rule("kinesis.day", "Day 2" if phase == "day2" else "Day 1")
	Variations.set_rule("wrenfield.west_open", phase != "arrival")
	Variations.set_rule("wrenfield.grounds_open", phase == "year")


## Puts the story's own part back: from the last checkpoint written while
## the game has been open, or from the save it was opened with.
func _pick_up(kit: Dictionary) -> void:
	var from: Variant = _kept if not _kept.is_empty() else Variations.loaded("kinesis-story", {})
	var was: Dictionary = from if from is Dictionary else {}
	_kept = was.duplicate(true)
	var told: Variant = was.get("told", [])
	if told is Array:
		for key in told:
			_told[str(key)] = true
	if int(was.get("version", 1)) >= 2:
		var phase := str(was.get("phase", ""))
		_set_phase(phase if phase in ["day2", "year"] else "arrival")
	else:
		_bring_up(kit)
	_year.pick_up(str(was.get("beat", "")))
	# A save that had finished the first day before there was any more of it
	# goes on to the rest from wherever it was left.
	if _phase == "day2" and int(was.get("version", 1)) < 3:
		for task in kit.get("tasks", []):
			if str(task.get("id", "")) == "duty" and bool(task.get("done", false)):
				_told["carry"] = true


## A save from 0.5.1 or before says which tasks are done and which rooms
## have been seen, and nothing about what was solved in them. This works out
## the rest, so nobody has to dry a floor twice or is handed a second flask.
func _bring_up(kit: Dictionary) -> void:
	var done := {}
	for task in kit.get("tasks", []):
		if bool(task.get("done", false)):
			done[str(task.id)] = true
	var room := str(kit.get("room", ""))
	var seen: Array = kit.get("seen", [])
	for id in INTROS:
		if seen.has(id):
			_told["heard:" + str(INTROS[id])] = true
	# What Coach teaches is taught at the end of her speech, so a save made
	# during it has the hall seen and nothing learned. It is heard again.
	if not (kit.get("spells", []) as Array).has("push"):
		_told.erase("heard:drill")
	var second := done.has("boathouse") or seen.has("drillhall")
	for id in DAY_TWO:
		second = second or done.has(id)
	_set_phase("day2" if second else "arrival")
	if second and not done.has("boathouse"):
		# The west door used to let people through a day early, past the
		# boathouse. They keep the place they reached.
		Variations.emit_event("task.finish", {"id": "boathouse"})
		_note("Pod 8 is the boathouse, at the far end of the east corridor.")
	if second:
		# They have slept in the same room as everyone.
		Variations.emit_event("task.finish", {"id": "settle"})
		for id in Cast.ORDER:
			_told["met:" + id] = true
	var holding: bool = (kit.get("items", []) as Array).any(func(item: Dictionary) -> bool: return str(item.get("id", "")) == "flask")
	# Before lunch there was only one flask to have.
	_room_state("atrium", {"open": done.has("atrium"), "flask": holding and not done.has("lunch")})
	if done.has("boathouse"):
		_room_state("corridor", {"past": true})
	if done.has("drill"):
		_room_state("drillhall", {"done": true})
	if done.has("class"):
		_room_state("classroom", {"done": true})
	if done.has("lunch"):
		_room_state("dininghall", {"served": true})
	if done.has("duty"):
		_room_state("boilerhouse", {"done": true, "routed": true})


func _room_state(room: String, state: Dictionary) -> void:
	Variations.emit_event("room.state", {"room": room, "state": state})


func _short() -> String:
	return str(Cast.ALL.get(_you, {}).get("short", "You"))


func _once(key: String) -> bool:
	if _told.has(key):
		return false
	_told[key] = true
	return true


func _say(lines: Array, tag := "") -> void:
	Variations.emit_event("say", {"lines": lines, "tag": tag})


func _note(text: String) -> void:
	Variations.emit_event("note", {"text": text})


func _usher(text: String, seconds: float) -> void:
	Variations.emit_event("usher.say", {"text": text, "seconds": seconds})
