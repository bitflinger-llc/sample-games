extends Node
## Kinesis: the story, and only the story. The Kinesis Kit supplies the rules
## and Wrenfield supplies the school. This layer names the students, writes
## the Planner, and listens for what happens so the right people can say the
## right thing about it.

const Story := preload("res://layers/kinesis/story.gd")
const Cast := preload("res://layers/kinesis/cast.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")

const ABE_AT := Vector3(16.2, 0, 2.6)
const COACH_AT := Vector3(-17.4, 0, -4.4)
const WREN_AT := Vector3(12.6, 0, 4.4)
const FERRANT_AT := Vector3(7.2, 0, 1.2)
const WREN_LOOK := {"skin": "dcb692", "hair": "8a8790", "coat": "2b2836", "trim": "7b4fe0", "legs": "1f1d27", "cut": "part", "wear": "coat", "manner": "steady"}

## Who else is in each room, and where they stand: a few at a time, as the
## story needs them, never all eight. Whoever the player is, is left out.
const WITH := {
	"courtyard": {"who": ["imani", "teo", "june"], "at": [Vector3(-11.0, 0, 2.6), Vector3(-9.6, 0, -2.4)]},
	"atrium": {"who": ["vik", "tamsin", "bo"], "at": [Vector3(-10.5, 0, -3.6), Vector3(-9.2, 0, 4.6), Vector3(-7.6, 0, -1.4)]},
	"corridor": {"who": ["lali", "jonah", "bo"], "at": [Vector3(-12.2, 0, 0.6), Vector3(-13.2, 0, -0.6)]},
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
var _told: Dictionary = {}


func _ready() -> void:
	Variations.set_rule("kinesis.cast", Cast.everyone())
	Variations.set_rule("kinesis.tasks", [
		{"id": "advisor", "text": "Find your pod advisor"},
		{"id": "inside", "text": "Get in out of the rain"},
		{"id": "atrium", "text": "Get through the atrium"},
		{"id": "boathouse", "text": "Find Pod 8: the boathouse"},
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
	Variations.set_rule("kinesis.pod", Story.POD)
	Variations.set_rule("kinesis.title", {"title": "K I N E S I S",
		"line": "Wrenfield Academy. Arrival day. Who are you?",
		"foot": "Arrival day, and the first day of classes."})
	# The story keeps who you are and what has already been said to you.
	Variations.save_part("kinesis-story", func() -> Dictionary: return {"you": _you, "told": _told.keys()})
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"student.chosen":
			_you = str(payload.get("id", ""))
			_told = {}
			if bool(payload.get("resumed", false)):
				for key in Variations.loaded("kinesis-story", {}).get("told", []):
					_told[str(key)] = true
		"student.swapped":
			# The story is told through whoever the player is now.
			_you = str(payload.get("id", ""))
		"room.entered":
			_entered(str(payload.get("room", "")), payload.get("node"), bool(payload.get("first", false)))
		"spot.used":
			_used(str(payload.get("spot", "")))
		"said":
			_said(str(payload.get("tag", "")))
		"student.winded":
			_say(Story.WINDED_AGAIN if str(payload.get("room", "")) == "drillhall" else Story.WINDED)
		"atrium.iced", "enginehouse.iced":
			if _once("ice"):
				_usher("That's ice now, which is still a slip hazard. I have to keep the doors sealed. Sorry.", 6.0)
				_note("Freezing a puddle doesn't count as dry. The Usher just files it under ice.")
		"atrium.refilled", "enginehouse.refilled":
			if _once("leak"):
				_usher("The floor under the pipe is wet again. I don't think that's your fault.", 5.0)
				_note("The puddle under the pipe comes back. Stop the drip first.")
		"atrium.dried", "enginehouse.dried":
			_usher("Thank you. Wet places left: %d. The doors stay sealed for now." % int(payload.get("left", 0)), 4.0)
		"atrium.opened":
			Variations.emit_event("task.finish", {"id": "atrium"})
			_say(Story.pick(Story.DRY, _you))
		"enginehouse.opened":
			_usher("That's the whole floor dry. It hasn't been since I was switched on. The upper door is open.", 6.0)
			_note("The engine house floor: dry, for the first time on record. The Usher checked the record.")
		"door.sealed":
			_usher("I can't open that while the floor is wet. I'm sorry.", 3.5)
		"usher.seized":
			if bool(payload.get("porter", false)):
				_usher("My lift has come down, and I'm not sure why. You should be able to get past.", 4.0)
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
			Variations.emit_event("toast", {"text": "Dr. Ferrant: \"One has wandered. Begin again.\"", "seconds": 4.0})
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
			Variations.emit_event("toast", {"text": "Every valve shut at once. The relief valve disagreed, and put them all back.", "seconds": 6.0})
			if _once("blew"):
				_note("Never shut all three. Open the feed before the last bypass goes cold.")
		"boiler.dry":
			Variations.emit_event("toast", {"text": "The pump turns over and stops. Nothing is reaching it yet.", "seconds": 5.0})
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
	# A few of the pod are in every room, never all of them. Who they are
	# depends on where you are, and you are never one of them.
	var here: Dictionary = WITH.get(room, {})
	var places: Array = here.get("at", [])
	if bool(here.get("only", false)) and not (here.who as Array).has(_you):
		# Not one of the students this room is for: walk in as the first.
		Variations.emit_event("become", {"id": here.who[0]})
	var placed := 0
	for id in here.get("who", []):
		if id != _you and placed < places.size():
			var at: Vector3 = places[placed]
			var door: Vector3 = (node as Node3D).get("entrance")
			Variations.emit_event("join", {"id": id, "at": at, "yaw": atan2(-(door.x - at.x), -(door.z - at.z))})
			placed += 1
	match room:
		"courtyard":
			# Abe waits under the porch every time the yard is built.
			Build.person(node, ABE_AT, PI / 2.0, 1.82,
				{"skin": "b98a66", "hair": "5a5148", "coat": "55604a", "trim": "c9772b", "legs": "2b2b33"})
			node.spots.append({"id": "abe", "at": ABE_AT, "radius": 2.2, "prompt": "Talk"})
			# The owner is on the steps, shaking hands, and his son is
			# waiting four feet away with a trunk.
			Build.person(node, WREN_AT, -2.2, 1.88, WREN_LOOK)
			Build.person(node, WREN_AT + Vector3(1.3, 0, 0.9), -2.6, 0.0, Cast.ALL.jonah)
			node.spots.append({"id": "wren", "at": WREN_AT + Vector3(-0.6, 0, -0.6), "radius": 1.8, "prompt": "Talk"})
			if first:
				_say(Story.pick(Story.OPENING, _you), "opening")
		"enginehouse":
			if first:
				_say(Story.ENGINE_HOUSE, "enginehouse")
		"drillhall":
			# Coach Tuala stands by the first bench every time.
			Build.person(node, COACH_AT, 2.3, 1.74,
				{"skin": "8a6248", "hair": "2a2422", "coat": "2e4a44", "trim": "d8d2e6", "legs": "26242e", "cut": "bun", "wear": "jacket", "manner": "steady"})
			node.spots.append({"id": "coach", "at": COACH_AT, "radius": 2.2, "prompt": "Talk"})
			if first:
				_say(Story.drill(_you, _short()), "drill")
		"maproom":
			Build.person(node, Vector3(1.6, 0, -2.3), 2.6, 0.0, Cast.ALL.tamsin)
			node.spots.append({"id": "tamsin", "at": Vector3(1.4, 0, -1.6), "radius": 1.6, "prompt": "Talk"})
			if first:
				_say(Story.QUIET, "quiet")
		"boilerhouse":
			if first:
				_say(Story.duty(_you, _short()), "duty")
		"dininghall":
			# The owner eats with the first-years, and June is beside him.
			Build.person(node, Vector3(-10.7, 0, -2.0), -PI / 2.0, 1.88, WREN_LOOK)
			Build.person(node, Vector3(-10.4, 0, -3.3), -2.4, 0.0, Cast.ALL.june)
			node.spots.append({"id": "wren", "at": Vector3(-11.4, 0, -1.6), "radius": 1.6, "prompt": "Talk"})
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
				_say(Story.pick(Story.SEALED, _you), "sealed")


func _used(spot: String) -> void:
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
			_say(Story.pick(Story.PORTER, _you))
		"coach":
			_say(Story.COACH if _once("coach") else Story.COACH_AGAIN)
		"ring":
			if _once("ring"):
				_say(Story.BOUT, "bout")
		"boathouse":
			Variations.emit_event("task.finish", {"id": "boathouse"})
			_say(Story.boathouse(_you, str(Cast.ALL.get(_you, {}).get("short", "You"))), "boathouse")


func _said(tag: String) -> void:
	match tag:
		"opening":
			Variations.emit_event("toast", {"text": "Others from your pod are here. Swap to walk as one of them. Each tires on their own.", "seconds": 7.0})
		"enginehouse":
			Variations.emit_event("toast", {"text": "Too much here for one of you. Swap when your Strain climbs.", "seconds": 7.0})
		"sealed":
			Variations.emit_event("toast", {"text": "Aim at a puddle and hold Excite to boil it away. Watch your Strain.", "seconds": 6.0})
		"boathouse":
			Variations.emit_event("prologue.done", {})
			_say(Story.MORNING, "morning")
		"morning":
			Variations.emit_event("go", {"room": "drillhall"})
		"drill":
			Variations.emit_event("learn", {"id": "push"})
			Variations.emit_event("learn", {"id": "pull"})
			Variations.emit_event("toast", {"text": "Two slots. Put Push or Pull in one from the menu.", "seconds": 7.0})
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
			Variations.emit_event("toast", {"text": "A Push or a Pull moves a trolley out of its gap. The arms put them back.", "seconds": 7.0})
		"lesson":
			Variations.emit_event("toast", {"text": "Each flask has a brass band on its gauge. Get the bead inside it: all three, for ten seconds.", "seconds": 8.0})
		"bout":
			Variations.emit_event("toast", {"text": "When his hand glows, get behind something. Then Push.", "seconds": 6.0})
		"end":
			Variations.emit_event("title", {})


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
