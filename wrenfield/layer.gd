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
## the `place.` events of the rooms made with plan.gd,
## and from the drill hall drillhall.gate {bay, open}, drillhall.cleared,
## drillhall.bout, drillhall.done and drillhall.left.

const Rooms := preload("res://layers/wrenfield/rooms.gd")
const Works := preload("res://layers/wrenfield/works.gd")
const Drill := preload("res://layers/wrenfield/drill.gd")
const Lessons := preload("res://layers/wrenfield/lessons.gd")
const Dining := preload("res://layers/wrenfield/dining.gd")
const Boathouse := preload("res://layers/wrenfield/boathouse.gd")
const Boilers := preload("res://layers/wrenfield/boilers.gd")
const Grounds := preload("res://layers/wrenfield/grounds.gd")
const Trials := preload("res://layers/wrenfield/trials.gd")
const Winter := preload("res://layers/wrenfield/winter.gd")
const Spring := preload("res://layers/wrenfield/spring.gd")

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
	# The grounds behind the main house: eight ways in, and eight corners.
	Variations.register_zone("grounds", Grounds.grounds)
	# The trials course: weights on chains, crates, frost glass and two droids.
	Variations.register_zone("trials", Trials.trials)
	# The empty drill hall: three crates to move only on green.
	Variations.register_zone("cleanrun", Trials.cleanrun)
	# The glasshouse: fuses, vents that open in one order, and a gardener.
	Variations.register_zone("greenhouse", Trials.greenhouse)
	# The glasshouse on a night of frost: six root beds to keep warm.
	Variations.register_zone("frostnight", Trials.frostnight)
	# Lab 3: two door panels and a cascade of eight vessels.
	Variations.register_zone("lab", Trials.lab)
	# Lab 3 at night: five flasks, and one that won't sit still.
	Variations.register_zone("labnight", Trials.labnight)
	# The library: boards that creak, a cold aisle and an old office.
	Variations.register_zone("library", Winter.library)
	# The coal cellar: tubs, a hatch on a ram and two warmers.
	Variations.register_zone("cellars", Winter.cellars)
	# The chapel: a proctor, five organ pipes and a stair.
	Variations.register_zone("chapel", Winter.chapel)
	# The iced lawn at night: four stone benches and a frozen chute.
	Variations.register_zone("lawn", Winter.lawn)
	# The infirmary: an Usher with seized wrists and four beds to warm.
	Variations.register_zone("infirmary", Winter.infirmary)
	# The steam tunnels: jets, a fork, quick machines and ice walls.
	Variations.register_zone("tunnels", Winter.tunnels)
	# The machine hall: a steward that wants warm things about it.
	Variations.register_zone("machinehall", Winter.machinehall)
	# The pond in January: ice that holds only where something is under it.
	Variations.register_zone("pond", Winter.pond)
	# The glass wing on open day: three show flasks and one small crate.
	Variations.register_zone("gallery", Spring.gallery)
	# The Dean's office: a proctor and five locks.
	Variations.register_zone("office", Spring.office)
	# The board room: three questions and four pieces of evidence.
	Variations.register_zone("boardroom", Spring.boardroom)
	# Under the boathouse: boards, a sunken gate and the sea.
	Variations.register_zone("culvert", Spring.culvert)
	# The great hall, with everyone told to sit still.
	Variations.register_zone("greathall", Spring.greathall)
	# The terrace: two hunters, two benches and a key in a vent.
	Variations.register_zone("terrace", Spring.terrace)
	# The yard full of fog, with one warm line through it.
	Variations.register_zone("fogyard", Spring.fogyard)
	# The bell tower: a red door, a gutter in the wind and a latch.
	Variations.register_zone("belltower", Spring.belltower)
	# The clock room and the main breaker.
	Variations.register_zone("clockroom", Spring.clockroom)
	# The bus garage in the town: a heater to mend.
	Variations.register_zone("garage", Spring.garage)
	# The server room: four racks to keep cool.
	Variations.register_zone("serverroom", Spring.serverroom)
	# Backstage: four faces to match and a stage door.
	Variations.register_zone("mirrors", Spring.mirrors)
	# A way across the school that is on no plan.
	Variations.register_zone("thirteenth", Spring.thirteenth)
	# Where a room made with plan.gd leads when someone goes out of it. ""
	# leaves it to a game on top.
	Variations.set_rule("wrenfield.after_place", "grounds")
	# Whether the way from the front yard round to the grounds is open.
	Variations.set_rule("wrenfield.grounds_open", true)
	# What time of year the grounds are drawn in.
	Variations.set_rule("wrenfield.season", "autumn")
	# The rooms that can be gone into from the grounds: {place: prompt}.
	Variations.set_rule("wrenfield.doors", Grounds.NAMES)
	# Which of those are marked: {place: "main" or "side"}.
	Variations.set_rule("wrenfield.marks", {})
	# Whose corner of the grounds has something in it: {student: prompt}.
	Variations.set_rule("wrenfield.nooks", {})
	# Whether a game on top answers `place.sat` with `place.talked`.
	Variations.set_rule("wrenfield.talk", false)
	# Offer every room in the storybook look, but don't change a descendant's
	# look: only a game that asks for a room by name gets it drawn that way.
	var offered: Dictionary = Variations.rule("kinesis.storybook_providers", {}).duplicate()
	for id: String in Variations.zones():
		if Variations.zones()[id].get("by", "") == "wrenfield":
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
		"place.left":
			_left(str(payload.get("room", "")), str(payload.get("by", "")))
		"spot.used":
			_used(str(payload.get("room", "")), str(payload.get("spot", "")))


## Out of a room made with plan.gd: on to wherever a door in the grounds
## leads, or back to them. On its own Wrenfield walks people through every
## room a door has behind it, one after another.
func _left(room: String, by: String) -> void:
	var after := str(Variations.rule("wrenfield.after_place", "grounds"))
	if after == "":
		return
	if by.begins_with("to:"):
		after = by.trim_prefix("to:")
	elif by == "out":
		for way in Grounds.WAYS:
			var at: int = way.rooms.find(room)
			if at >= 0 and at + 1 < way.rooms.size():
				after = way.rooms[at + 1]
	Variations.emit_event("go", {"room": after})


func _used(room: String, spot: String) -> void:
	match [room, spot]:
		["courtyard", "door"]:
			Variations.emit_event("go", {"room": "atrium"})
		["courtyard", "grounds"]:
			Variations.emit_event("go", {"room": "grounds"})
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
