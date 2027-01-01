extends Node
## Wrenfield: the campus. It adds the places to the Kinesis Kit and makes
## them work: doors that lead somewhere, a flask to pick up, an Usher that
## seals the atrium until its floor is dry. It has no story and no words.
## On its own it is a school to walk through on a quiet, wet morning.
##
## Sent: atrium.dried {left}, atrium.iced {left}, atrium.refilled {left},
## atrium.opened, the same four for `enginehouse`, door.sealed {room, why}
## where `why` is "wet" or "leak",
## door.shut {room, door} for a way the story has not opened yet,
## boathouse.warmed when its stove is brought up,
## and from the drill hall drillhall.gate {bay, open}, drillhall.cleared,
## drillhall.bout, drillhall.done and drillhall.left.

const Rooms := preload("res://layers/wrenfield/rooms.gd")
const Works := preload("res://layers/wrenfield/works.gd")
const Drill := preload("res://layers/wrenfield/drill.gd")
const Lessons := preload("res://layers/wrenfield/lessons.gd")
const Dining := preload("res://layers/wrenfield/dining.gd")
const Boathouse := preload("res://layers/wrenfield/boathouse.gd")
const Boilers := preload("res://layers/wrenfield/boilers.gd")

var _room: Node3D


func _ready() -> void:
	# The yard inside the gate, in the rain.
	Variations.register_zone("courtyard", Rooms.courtyard)
	# The atrium: three puddles, a leaking pipe, and an Usher with a mop.
	Variations.register_zone("atrium", Rooms.atrium)
	# The east corridor, and a porter waiting in the middle of it.
	Variations.register_zone("corridor", Rooms.corridor)
	# The boathouse at the far end of it: a stove, a table and eight bunks.
	Variations.register_zone("boathouse", Boathouse.boathouse)
	# The engine house, down the cellar steps: boilers, engines and six wet places.
	Variations.register_zone("enginehouse", Works.enginehouse)
	# The drill hall, through the atrium's west door: four bays, a plate, a
	# pane, three droids and a bout.
	Variations.register_zone("drillhall", Drill.drillhall)
	# Room 14: three benches, a flask on each, and a warmth each one wants.
	Variations.register_zone("classroom", Lessons.classroom)
	# Where the classroom door leads. "" leaves it to a game on top.
	Variations.set_rule("wrenfield.after_class", "courtyard")
	# The dining hall: tables, two walls of tray racks, two kitchen arms
	# that put every trolley back, and the hatch behind them.
	Variations.register_zone("dininghall", Dining.dininghall)
	Variations.set_rule("wrenfield.after_dining", "courtyard")
	# The old map room: small, warm, and the only room with two doors.
	Variations.register_zone("maproom", Rooms.maproom)
	Variations.set_rule("wrenfield.after_maproom", "courtyard")
	# The boiler house: three bays, three valves, two vents and a pump.
	Variations.register_zone("boilerhouse", Boilers.boilerhouse)
	Variations.set_rule("wrenfield.after_boilers", "courtyard")
	# Offer every room in the storybook look, but don't change a descendant's
	# look: only a game that asks for a room by name gets it drawn that way.
	var offered: Dictionary = Variations.rule("kinesis.storybook_providers", {}).duplicate()
	for id in ["courtyard", "atrium", "corridor", "boathouse", "enginehouse", "drillhall", "classroom", "dininghall", "maproom", "boilerhouse"]:
		offered[id] = "wrenfield"
	Variations.set_rule("kinesis.storybook_providers", offered)
	# Where the drill hall's far door leads. "" leaves it to a game on top.
	Variations.set_rule("wrenfield.after_drill", "courtyard")
	# Whether the atrium's west door, to the drill hall, may open once the
	# floor is dry. A story that isn't there yet says false.
	Variations.set_rule("wrenfield.west_open", true)
	# Whether the boiler house pump starts only for a Spark. False lets heat
	# start it too, for a game that never teaches Spark.
	Variations.set_rule("wrenfield.pump_needs_spark", false)
	Variations.set_rule("kinesis.start", "courtyard")
	Variations.set_rule("kinesis.tasks", [{"id": "look", "text": "Look around the school"}])
	Variations.set_rule("kinesis.title", {"title": "W R E N F I E L D", "line": "A school on a cold coast. Nobody has told you anything yet.", "foot": ""})
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"room.entered":
			_room = payload.get("node")
		"spot.used":
			_used(str(payload.get("room", "")), str(payload.get("spot", "")))


func _used(room: String, spot: String) -> void:
	match [room, spot]:
		["courtyard", "door"]:
			Variations.emit_event("go", {"room": "atrium"})
		["courtyard", "cellar"]:
			Variations.emit_event("go", {"room": "enginehouse"})
		["enginehouse", "out"]:
			Variations.emit_event("go", {"room": "courtyard"})
		["enginehouse", "up"]:
			# The upper door leads back to the yard by the kitchen stair.
			if (_room.get_meta("open") as Callable).call():
				Variations.emit_event("go", {"room": "courtyard"})
			else:
				Variations.emit_event("door.sealed", {"room": "enginehouse"})
		["corridor", "boathouse"]:
			Variations.emit_event("go", {"room": "boathouse"})
		["boathouse", "out"]:
			Variations.emit_event("go", {"room": "corridor"})
		["atrium", "flask"]:
			var flask: Node3D = _room.get_meta("flask")
			if not flask.visible:
				return
			# Taken first and given second, and saved with both done.
			flask.visible = false
			Variations.emit_event("give", {"id": "flask", "name": "Warm flask", "shed": 40.0,
				"about": "Someone's tea, still hot. Drink it to shed 40 Strain. One use."})
			Variations.emit_event("toast", {"text": "Warm flask added to your Satchel"})
			Variations.emit_event("checkpoint", {})
		["atrium", "east"]:
			if (_room.get_meta("open") as Callable).call():
				Variations.emit_event("go", {"room": "corridor"})
			else:
				Variations.emit_event("door.sealed", {"room": "atrium", "why": (_room.get_meta("why") as Callable).call()})
		["atrium", "west"]:
			if (_room.get_meta("west_open") as Callable).call():
				Variations.emit_event("go", {"room": "drillhall"})
			elif not bool(Variations.rule("wrenfield.west_open", true)):
				Variations.emit_event("door.shut", {"room": "atrium", "door": "west"})
			else:
				Variations.emit_event("door.sealed", {"room": "atrium", "why": (_room.get_meta("why") as Callable).call()})
		["drillhall", "ring"]:
			if (_room.get_meta("bout") as Callable).call():
				Variations.emit_event("rival.begin", {})
				Variations.emit_event("drillhall.bout", {})
		["classroom", "out"]:
			Variations.emit_event("classroom.left", {})
			var after := str(Variations.rule("wrenfield.after_class", "courtyard"))
			if after != "":
				Variations.emit_event("go", {"room": after})
		["dininghall", "hatch"]:
			if (_room.get_meta("serve") as Callable).call():
				Variations.emit_event("give", {"id": "flask", "name": "Warm flask", "shed": 40.0,
					"about": "Tea from the kitchen hatch, still hot. Drink it to shed 40 Strain. One use."})
				Variations.emit_event("toast", {"text": "Warm flask filled and in your Satchel"})
				Variations.emit_event("dining.served", {})
		["dininghall", "out"]:
			Variations.emit_event("dining.left", {})
			var later := str(Variations.rule("wrenfield.after_dining", "courtyard"))
			if later != "":
				Variations.emit_event("go", {"room": later})
		["maproom", "out"]:
			Variations.emit_event("maproom.left", {})
			var onward := str(Variations.rule("wrenfield.after_maproom", "courtyard"))
			if onward != "":
				Variations.emit_event("go", {"room": onward})
		["boilerhouse", "out"]:
			Variations.emit_event("boiler.left", {})
			var then := str(Variations.rule("wrenfield.after_boilers", "courtyard"))
			if then != "":
				Variations.emit_event("go", {"room": then})
		["drillhall", "out"]:
			Variations.emit_event("drillhall.left", {})
			var next := str(Variations.rule("wrenfield.after_drill", "courtyard"))
			if next != "":
				Variations.emit_event("go", {"room": next})
