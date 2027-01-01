extends RefCounted
## The grounds behind the main house: a lawn with paths, eight ways into the
## school round the edge of it, and eight corners where somebody in
## particular tends to be. Everything after the first day starts from here.
##
## What is open is up to the game on top, through three rules:
##   wrenfield.doors   {place: prompt}, the rooms that can be gone into now
##   wrenfield.marks   {place: "main" or "side"}, which of them to mark
##   wrenfield.nooks   {student: prompt}, whose corner has something in it
##   wrenfield.season  "autumn", "winter", "spring" or "summer"

const Plan := preload("res://layers/wrenfield/plan.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Gear := preload("res://layers/kinesis-kit/gear.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")

## Each way in, where it is, which way it faces and the rooms behind it.
const WAYS := [
	{"id": "drill", "at": Vector3(-23.9, 0, -7.0), "face": 1.0, "rooms": ["trials", "cleanrun"]},
	{"id": "science", "at": Vector3(-23.9, 0, 7.0), "face": 1.0, "rooms": ["lab", "labnight", "serverroom", "gallery"]},
	{"id": "house", "at": Vector3(23.9, 0, -7.0), "face": -1.0, "rooms": ["library", "office", "boardroom", "greathall", "thirteenth", "mirrors"]},
	{"id": "chapel", "at": Vector3(23.9, 0, 7.0), "face": -1.0, "rooms": ["chapel", "belltower", "clockroom"]},
	{"id": "glasshouse", "at": Vector3(-9.0, 0, -13.4), "face": 0.0, "rooms": ["greenhouse", "frostnight", "fogyard", "pond"]},
	{"id": "cellar", "at": Vector3(9.0, 0, -13.4), "face": 0.0, "rooms": ["cellars", "infirmary", "tunnels", "machinehall"]},
	{"id": "shore", "at": Vector3(-9.0, 0, 13.4), "face": 0.0, "rooms": ["boathouse", "lawn", "culvert", "terrace"]},
	{"id": "gate", "at": Vector3(9.0, 0, 13.4), "face": 0.0, "rooms": ["garage", "courtyard"]},
]
## Whose corner is where.
const NOOKS := {
	"teo": Vector3(17.5, 0, -11.6), "imani": Vector3(-18.0, 0, 11.6), "june": Vector3(2.0, 0, 11.8), "bo": Vector3(-16.5, 0, -11.4),
	"tamsin": Vector3(-2.0, 0, -11.8), "jonah": Vector3(18.0, 0, 11.6), "vik": Vector3(-20.5, 0, 0.0), "lali": Vector3(20.5, 0, 0.0),
}
## Every place, for a game that doesn't say what is open.
const NAMES := {"trials": "The trials course", "cleanrun": "The empty drill hall", "lab": "Lab 3", "labnight": "Lab 3, at night", "serverroom": "The server room", "gallery": "The glass wing",
	"library": "The library", "office": "The Dean's office", "boardroom": "The board room", "greathall": "The great hall", "thirteenth": "A door behind a door", "mirrors": "Backstage",
	"chapel": "The chapel", "belltower": "The bell tower", "clockroom": "The clock room", "greenhouse": "The glasshouse", "frostnight": "The glasshouse, at night", "fogyard": "The yard, in fog", "pond": "The pond",
	"cellars": "The coal cellar", "infirmary": "The infirmary", "tunnels": "The steam tunnels", "machinehall": "The machine hall", "boathouse": "The boathouse", "lawn": "The iced lawn", "culvert": "The culvert", "terrace": "The terrace",
	"garage": "The bus garage", "courtyard": "The front yard"}
const LOOKS := {
	"autumn": {"floor": Color("5a5f42"), "wall": Color("4a4654"), "sky": Color("6a7280"), "fill": Color("98a0aa"), "light": 2.1},
	"winter": {"floor": Color("b4c0cc"), "wall": Color("454860"), "sky": Color("7a8698"), "fill": Color("a0acc0"), "light": 2.0},
	"spring": {"floor": Color("587a48"), "wall": Color("56525e"), "sky": Color("93b0c8"), "fill": Color("b0bcc0"), "light": 2.3},
	"summer": {"floor": Color("6a8a44"), "wall": Color("5e5862"), "sky": Color("a8c4dc"), "fill": Color("c4c4b8"), "light": 2.5},
}


static func grounds() -> Node3D:
	var season := str(Variations.rule("wrenfield.season", "autumn"))
	var look: Dictionary = LOOKS.get(season, LOOKS.autumn).duplicate()
	look.roof = false
	look.fog = 0.008
	var p := Plan.new("grounds", Vector3(-24, 0, -14), Vector3(24, 12, 14), look)
	p.room.entrance = Vector3(0, 0, 4.0)
	p.room.entrance_yaw = 0.0
	Build.sun(p.room, Vector3(-50, 35, 0), Color("ffe2b8") if season in ["spring", "summer"] else Color("cdd6e6"), 1.2)
	# Paths, crossing at a round bed with an old sundial in it.
	var gravel := Look.built(Look.paint(Color("8a8478") if season != "winter" else Color("d4dce4"), false, 0.3), "tiles")
	Look.box(p.room, Vector3(46, 0.03, 2.2), Vector3(0, 0.02, 0), gravel)
	for z in [-7.0, 7.0]:
		Look.box(p.room, Vector3(46, 0.03, 1.8), Vector3(0, 0.025, z), gravel)
	for x in [-9.0, 9.0]:
		Look.box(p.room, Vector3(2.0, 0.03, 26), Vector3(x, 0.03, 0), gravel)
	Look.solid(p.room, Vector3(1.0, 1.0, 1.0), Vector3(0, 0.5, 0))
	Look.hewn(p.room, [[0.0, 0.55, 0.55], [0.15, 0.5, 0.5], [0.2, 0.26, 0.26], [0.85, 0.22, 0.22], [0.95, 0.42, 0.42], [1.0, 0.42, 0.42]], Vector3.ZERO, Look.paint(Look.STONE), 8)
	Look.box(p.room, Vector3(0.03, 0.26, 0.34), Vector3(0, 1.12, 0), p.iron(Look.BRASS), Vector3(20, 0, 0))
	for i in 10:
		var x := -21.0 + i * 4.6
		var z := -4.0 if i % 2 == 0 else 4.0
		if absf(absf(x) - 9.0) < 1.6:
			continue
		p.tree(Vector3(x, 0, z), 3.6 + 0.3 * (i % 3), {"autumn": Color("a8622c"), "winter": Color.WHITE, "spring": Color("6a9a4a"), "summer": Color("3f7a3c")}[season], season == "winter")
	for x in [-4.5, 4.5]:
		p.bench(Vector3(x, 0, -2.0), 2.0)
		p.bench(Vector3(x, 0, 2.0), 2.0)
	if season == "winter":
		p.snow(300)
	for way in WAYS:
		_way(p, way)
	for who in NOOKS:
		_nook(p, who, NOOKS[who])
	return p.finish()


static func _open() -> Dictionary:
	var doors: Variant = Variations.rule("wrenfield.doors", {})
	return doors if doors is Dictionary else {}


static func _marks() -> Dictionary:
	var marks: Variant = Variations.rule("wrenfield.marks", {})
	return marks if marks is Dictionary else {}


## The room behind `way` that matters now: a marked one before any other.
static func behind(way: Dictionary) -> String:
	var open := _open()
	var marks := _marks()
	var last := ""
	for room in way.rooms:
		if open.has(room):
			if marks.has(room):
				return room
			last = room
	return last


static func _way(p: Node, way: Dictionary) -> void:
	var at: Vector3 = way.at
	var in_front := at + Vector3(float(way.face) * 1.2, 0, 0 if way.face != 0.0 else -signf(at.z) * 0.8)
	if way.face != 0.0:
		Build.door(p.room, at, way.face, true)
	else:
		# An arch in the long walls, with steps down or up into the dark.
		Look.box(p.room, Vector3(2.4, 3.0, 0.3), at + Vector3(0, 1.5, signf(at.z) * 0.35), Look.paint(Look.INK, false, 0.2))
		for side in [-1.35, 1.35]:
			Look.block(p.room, Vector3(0.5, 3.2, 0.8), at + Vector3(side, 1.6, 0), Look.STONE)
		Look.box(p.room, Vector3(3.4, 0.5, 0.9), at + Vector3(0, 3.4, 0), Look.built(Look.paint(Look.STONE), "blocks"), Vector3(0, 0, 0.8))
		Look.ball(p.room, Vector3.ONE * 0.12, at + Vector3(0, 2.9, -signf(at.z) * 0.5), Look.glow(Look.LAMP))
		Build.lamp(p.room, at + Vector3(0, 2.7, -signf(at.z) * 0.9), Look.LAMP, 1.2, 5.0)
	var mark := Gear.Marker.new()
	mark.position = in_front + Vector3(0, 1.0, 0)
	p.room.add_child(mark)
	var spot := {"id": "to:", "at": in_front, "radius": 1.9, "prompt": "", "when": func() -> bool: return behind(way) != ""}
	p.room.spots.append(spot)
	p.ticks.append(func(_delta: float) -> void:
		var room := behind(way)
		spot.id = "to:" + room
		spot.prompt = str(_open().get(room, ""))
		mark.visible = str(_marks().get(room, "")) == "main")


## A corner with something of theirs in it.
static func _nook(p: Node, who: String, at: Vector3) -> void:
	var back := Vector3(0, 0, signf(at.z) * 1.2) if absf(at.z) > 6.0 else Vector3(signf(at.x) * 1.4, 0, 0)
	match who:
		"teo":
			p.crate(at + back, Vector3(1.1, 0.9, 1.1), Color("3a4a5a"))
		"imani":
			Look.block(p.room, Vector3(1.8, 0.8, 0.8), at + back, Look.WOOD)
			for i in 3:
				Look.box(p.room, Vector3(0.3, 0.05, 0.4), at + back + Vector3(-0.5 + i * 0.5, 0.44, 0), Look.paint(Color("e4dcc6")), Vector3(0, 0, 0))
		"june":
			p.crate(at + back, Vector3(1.4, 0.7, 0.9), Color("8a4b2a"))
			p.pipe(at + back + Vector3(0, 0.8, 0), 1.6)
		"bo":
			for i in 3:
				Look.hewn(p.room, [[0.0, 0.24, 0.24], [0.5, 0.34, 0.34], [0.55, 0.3, 0.3]], at + back + Vector3(-0.9 + i * 0.9, 0, 0), Look.paint(Color("a5603a")), 8)
				Look.chunk(p.room, Vector3(0.4, 0.35, 0.4), at + back + Vector3(-0.9 + i * 0.9, 0.8, 0), Look.paint(Color("4a7a3c"), true), 6)
		"tamsin":
			p.bench(at + back, 2.2)
			Look.drum(p.room, 0.03, 0.03, 2.4, at + back + Vector3(1.4, 1.2, 0), p.iron())
			Look.ball(p.room, Vector3(0.18, 0.26, 0.18), at + back + Vector3(1.4, 2.4, 0), p.iron(Look.BRASS))
		"jonah":
			p.bench(at + back, 1.6)
			Look.box(p.room, Vector3(0.4, 0.2, 0.3), at + back + Vector3(0.3, 0.55, 0), Look.paint(Color("242038")))
		"vik":
			for i in 2:
				p.crate(at + back + Vector3(0, 0.0, -0.8 + i * 1.6), Vector3(1.0, 0.8, 1.0), Color("7a3b2c"))
		"lali":
			Look.block(p.room, Vector3(0.12, 2.0, 1.2), at + back, Color("b9832a"))
			Look.box(p.room, Vector3(0.04, 1.7, 0.95), at + back + Vector3(-signf(at.x) * 0.09, 0, 0), Look.glow(Color("c8d8e8", 0.7)))
	var mark := Gear.Marker.new()
	mark.colour = Jewel.AQUA
	mark.position = at + Vector3(0, 0.6, 0)
	p.room.add_child(mark)
	var nooks := func() -> Dictionary:
		var named: Variant = Variations.rule("wrenfield.nooks", {})
		return named if named is Dictionary else {}
	var spot := {"id": "nook:" + who, "at": at, "radius": 1.7, "prompt": "", "when": func() -> bool: return nooks.call().has(who)}
	p.room.spots.append(spot)
	p.ticks.append(func(_delta: float) -> void:
		var named: Dictionary = nooks.call()
		mark.visible = named.has(who)
		spot.prompt = str(named.get(who, "")))
