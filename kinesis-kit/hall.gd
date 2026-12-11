extends RefCounted
## The practice hall: one room with a puddle, a leaking pipe, an Usher, a
## crate, a small droid, and a board that teaches a spell each time it is
## read, for trying everything with nothing at stake.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")


static func build() -> Node3D:
	var room := Room.new()
	Build.shell(room, Vector3(-10, 0, -6), Vector3(10, 7, 6), Look.FLOOR, Look.WALL)
	room.entrance = Vector3(-6, 0, 2)
	room.entrance_yaw = -PI / 2.0
	Build.air(room, Color("16151e"), Color("70728c"), 2.0, 0.008)
	Build.sun(room, Vector3(-46, 172, 0), Look.DAYLIGHT, 1.5)
	Build.lamp(room, Vector3(0, 5, 2), Color("8a96b8"), 1.4, 12.0)
	for i in 4:
		Build.window(room, Vector3(-7.5 + i * 5.0, 3.4, -5.98), Vector2(2.2, 4.0))
	Look.block(room, Vector3(1.4, 0.8, 1.4), Vector3(5, 0.4, -3), Look.WOOD)
	Look.drum(room, 0.1, 0.1, 18.0, Vector3(0, 4.6, -5.6), Look.paint(Color("5b4a3a")), Vector3(0, 0, 90))
	var leak := Things.Leak.new()
	leak.position = Vector3(2, 4.6, -5.6)
	leak.drop = 4.3
	room.add_child(leak)
	var puddles: Array = []
	for spot in [[Vector3(-1, 0, 1), null], [Vector3(2, 0, -5.0), leak]]:
		var puddle := Things.Puddle.new()
		puddle.position = spot[0]
		puddle.source = spot[1]
		room.add_child(puddle)
		puddles.append(puddle)
	var usher := Things.Usher.new()
	usher.position = Vector3(0, 0, 4)
	usher.from = Vector3(-7, 0, 4)
	usher.to = Vector3(7, 0, 4)
	room.add_child(usher)
	# Something to try skills on: a crate to shove about, and a small droid
	# that keeps to its corner unless you come near.
	var crate := Things.Block.new()
	crate.position = Vector3(-3.0, 0, -3.0)
	room.add_child(crate)
	var droid := Foes.Droid.new()
	droid.size = "small"
	droid.position = Vector3(7.5, 0, -3.5)
	droid.leash = 4.5
	droid.sight = 4.0
	room.add_child(droid)
	# A board with the term's spells chalked on it. Reading it teaches the
	# next one, which is how a game on the kit would hand them out too.
	Look.box(room, Vector3(2.6, 1.3, 0.06), Vector3(-6.0, 1.9, -5.94), Look.paint(Color("1f2a26"), false, 0.1), Vector3(0, 0, 0.7))
	Look.box(room, Vector3(2.8, 0.07, 0.12), Vector3(-6.0, 1.2, -5.9), Look.surface(Look.paint(Look.WOOD), "timber"), Vector3(0, 0, 0.7))
	for i in 4:
		Look.box(room, Vector3(1.6 - i * 0.3, 0.025, 0.01), Vector3(-6.3 + i * 0.1, 2.3 - i * 0.22, -5.9), Look.paint(Color("c8c4b8"), false, 0.0), Vector3(0, 0, 0.7 + i))
	room.spots = [{"id": "board", "at": Vector3(-6.0, 0, -4.6), "radius": 1.8, "prompt": "Read the board"}]
	var done := {"dry": false}
	room.tick = func(_delta: float) -> void:
		if done.dry:
			return
		for puddle in puddles:
			if puddle.is_wet() or puddle.is_ice():
				return
		done.dry = true
		Variations.emit_event("task.finish", {"id": "dry"})
		Variations.emit_event("toast", {"text": "Dry. That's the whole idea.", "seconds": 5.0})
	return room
