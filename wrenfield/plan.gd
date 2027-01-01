extends Node
## How the later rooms are put together. A Plan is a room that runs along x,
## in bays, with a list of steps to get through it. Each step is something
## that has to become true, and what it opens. The Plan keeps them, puts
## them back when the room is built again, says which is next, and sends:
##
##   place.step {room, step}   one was done, for the first time
##   place.done {room}         the last of them was
##   place.sat {room, spot}    someone used a spot that is for talking at
##   place.settled {room, at}  one of a row of gauges was fixed for good
##   place.walked {room}       the student was walked back to somewhere safe
##   place.left {room, by}     someone went out by the spot `by`
##
## It has no words but the names of things: what a step means is for the
## game on top to say.

const Room := preload("res://layers/kinesis-kit/room.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Gear := preload("res://layers/kinesis-kit/gear.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")

var room: Node3D
var low: Vector3
var high: Vector3
var paint: Dictionary
## {id, text, test, put, at, hold, after, done, held}
var steps: Array = []
## Run every step of play, whatever has been done.
var ticks: Array = []
var _gates: Array = []
var _exits: Array = []
var _keeps: Dictionary = {}
var _tips: Array = []
var _more := Callable()
var _on: Dictionary = {}


## `look` may give floor, wall, sky, fill, light (energy), lamp, fog, roof.
func _init(id: String, from: Vector3, to: Vector3, look := {}) -> void:
	room = Room.new()
	room.id = id
	low = from
	high = to
	paint = {"floor": Look.FLOOR, "wall": Look.WALL, "sky": Color("16151e"), "fill": Color("7c7a90"), "light": 2.0, "lamp": Look.LAMP, "fog": 0.008, "roof": true}
	paint.merge(look, true)
	Build.shell(room, low, high, paint.floor, paint.wall, paint.roof)
	Build.air(room, paint.sky, paint.fill, paint.light, paint.fog)
	room.entrance = Vector3(low.x + 1.6, maxf(low.y, 0.0), 0)
	room.entrance_yaw = -PI / 2.0


func lamps(xs: Array, y := -1.0, energy := 1.5, reach := 12.0) -> void:
	for x in xs:
		var at := Vector3(x, (high.y - 1.3) if y < 0.0 else y, 0.4)
		Build.lamp(room, at, paint.lamp, energy, reach)
		Look.ball(room, Vector3.ONE * 0.1, at + Vector3(0, 0.15, 0), Look.glow(paint.lamp))
		Look.drum(room, 0.05, 0.22, 0.16, at + Vector3(0, 0.3, 0), Look.surface(Look.paint(Color("2b2a34")), "iron"))


## Raised ground: for a room with something lower than the floor in it.
func ground(from_x: float, to_x: float, colour: Color, from := "tiles") -> void:
	var wide := to_x - from_x
	var body := Look.solid(room, Vector3(wide, -low.y, high.z - low.z), Vector3((from_x + to_x) / 2.0, low.y / 2.0, 0))
	Look.box(body, Vector3(wide, -low.y, high.z - low.z), Vector3.ZERO, Look.built(Look.paint(colour, false, 0.45), from))


## A cross wall at `x` with a way through at `z`, `gap` wide.
func wall(x: float, gap := 2.8, z := 0.0, tall := -1.0) -> void:
	var top := high.y if tall < 0.0 else tall
	var foot := 0.0
	for side in [[low.z, z - gap / 2.0], [z + gap / 2.0, high.z]]:
		var wide: float = side[1] - side[0]
		if wide > 0.05:
			Look.block(room, Vector3(0.6, top - foot, wide), Vector3(x, (top + foot) / 2.0, (side[0] + side[1]) / 2.0), (paint.wall as Color).lightened(0.05), 1 | 16, "blocks")
	if top > 3.2:
		Look.block(room, Vector3(0.6, top - 3.0, gap), Vector3(x, 3.0 + (top - 3.0) / 2.0, z), (paint.wall as Color).darkened(0.08), 1 | 16, "blocks")


## A cross wall with bars in it that open once `step` is done.
func gate(x: float, step: String, gap := 2.8, z := 0.0, seals := 0) -> Node3D:
	wall(x, gap, z)
	var bars := Things.Gate.new()
	bars.size = Vector3(0.16, 2.6, gap)
	bars.seals = seals
	bars.left = seals
	bars.position = Vector3(x, 0, z)
	room.add_child(bars)
	_gates.append([bars, step])
	return bars


func add(node: Node3D, at: Vector3, with := {}, turn := 0.0) -> Node3D:
	for key in with:
		node.set(key, with[key])
	node.position = at
	node.rotation.y = turn
	room.add_child(node)
	return node


## Something to do. `test` says whether it is so. `more` may give `put`
## (make it so without anyone doing it), `at` (where someone who had done
## it stands), `hold` (seconds it has to stay so) and `after` (a step that
## has to come first; the one before it unless given, "" for none).
func step(id: String, text: Variant, test: Callable, more := {}) -> void:
	var one := {"id": id, "text": text, "test": test, "put": Callable(), "at": null, "hold": 0.0,
		"after": steps[-1].id if not steps.is_empty() else "", "done": false, "held": 0.0}
	one.merge(more, true)
	steps.append(one)


func done(id: String) -> bool:
	for one in steps:
		if one.id == id:
			return one.done
	return id == ""


## A step that is every one of `nodes` being done with: bridged, shut,
## thrown, broken, written, settled or down, whichever each of them can be.
## The ones already done are remembered, not only the whole.
func each(id: String, text: String, nodes: Array, more := {}) -> void:
	step(id, text, func() -> bool: return nodes.all(is_done), more)
	var one: Dictionary = steps[-1]
	one.count = func() -> String: return "  %d/%d" % [nodes.filter(is_done).size(), nodes.size()] if nodes.size() > 1 else ""
	if not (one.put as Callable).is_valid():
		one.put = func() -> void: nodes.map(put_done)
	keep("each:" + id, func() -> Array: return range(nodes.size()).filter(func(i: int) -> bool: return is_done(nodes[i])),
		func(was: Variant) -> void:
			if was is Array:
				for i in was:
					if int(i) >= 0 and int(i) < nodes.size():
						put_done(nodes[int(i)]))


static func is_done(node: Node3D) -> bool:
	if node.has_meta("settled"):
		return true
	if node is Gear.Gap or node is Things.Keypad:
		return node.done
	if node is Gear.Seam:
		return node.shut
	if node is Gear.Lever:
		return node.thrown
	if node is Gear.Order:
		return node.settled
	if node is Things.Brittle:
		return node.broken
	if node is Foes.Droid:
		return node.down
	return false


static func put_done(node: Node3D) -> Node3D:
	if is_done(node):
		return node
	if node is Gear.Gap:
		node.bridge()
	elif node is Things.Keypad:
		node.put_done()
	elif node is Gear.Seam:
		node.close()
	elif node is Gear.Lever:
		node.throw()
	elif node is Gear.Order:
		node.settle()
	elif node is Things.Brittle:
		node.put_broken()
	elif node is Gear.Steward:
		node.kneel()
	elif node is Foes.Droid:
		node.put_down()
	else:
		settle(node)
	return node


## Fixes a gauge, a flask or anything warm where it should be, for good.
static func settle(node: Node3D) -> void:
	node.set_meta("settled", true)
	if node is Gear.Gauge:
		node.settle()
		return
	if node is Things.Vessel:
		node.heat = (node.low + node.high) / 2.0
	node.drift = 0.0
	node.live = false


## Each of `nodes` settles for good once it has been where it should be for
## `seconds`. With `chain`, the next can't be worked until the last is done.
func settling(nodes: Array, seconds: float, chain := false) -> void:
	var so_far := {}
	ticks.append(func(delta: float) -> void:
		for i in nodes.size():
			var node: Node3D = nodes[i]
			if is_done(node):
				continue
			if node.held:
				so_far[i] = float(so_far.get(i, 0.0)) + delta
				if so_far[i] >= seconds:
					settle(node)
					Variations.emit_event("place.settled", {"room": room.id, "at": i})
			else:
				so_far[i] = 0.0
			if chain:
				for j in range(i + 1, nodes.size()):
					nodes[j].live = false
				node.live = true
				return)


## How long a held step has been held, from 0 to 1.
func part(id: String) -> float:
	for one in steps:
		if one.id == id:
			return 1.0 if one.done else clampf(float(one.held) / maxf(float(one.hold), 0.01), 0.0, 1.0)
	return 0.0


func all_done() -> bool:
	return steps.all(func(one: Dictionary) -> bool: return one.done)


## Something to use. `when` hides it; `then` runs as it is used.
func spot(id: String, at: Vector3, prompt: String, when := Callable(), then := Callable(), radius := 1.5) -> void:
	var one := {"id": id, "at": at, "radius": radius, "prompt": prompt}
	if when.is_valid():
		one["when"] = when
	if then.is_valid():
		one["then"] = then
	room.spots.append(one)


## A way out at the end of the room, shut until every step is done.
func way_out(at: Vector3, facing := -1.0, needs := "*", id := "out", prompt := "Go on") -> void:
	var door := Build.door(room, at, facing, false)
	_exits.append([door, needs, false])
	spot(id, at + Vector3(facing * 0.9, 0, 0), prompt, func() -> bool: return all_done() if needs == "*" else done(needs), Callable(), 1.5)


func way_in(at: Vector3, facing := 1.0) -> void:
	Build.door(room, at, facing, true)
	spot("back", at + Vector3(facing * 0.8, 0, 0), "Go back out", Callable(), Callable(), 1.0)


## Remembers a value of the room's own along with its steps.
func keep(key: String, save: Callable, put: Callable) -> void:
	_keeps[key] = [save, put]


## What to show under the objective instead of a step's own text.
func says(more: Callable) -> void:
	_more = more


## A step that ends when the game on top has said what it wanted to here:
## the spot `id` sends `place.sat` {room, spot}, and `place.talked` {spot} ends it. If the rule `wrenfield.talk` is false
## there is no story to wait for, and using the spot is enough.
func talk(id: String, text: String, at: Vector3, prompt: String, more := {}) -> void:
	var over := {"yes": false}
	on("place.talked", func(payload: Dictionary) -> void:
		if str(payload.get("spot", "")) == id:
			over.yes = true)
	step(id, text, func() -> bool: return over.yes, more)
	var after := str(steps[-1].after)
	spot(id, at, prompt, func() -> bool: return done(after) and not done(id), func() -> void:
		Variations.emit_event("place.sat", {"room": room.id, "spot": id})
		if not bool(Variations.rule("wrenfield.talk", false)):
			over.yes = true)


func you() -> Node3D:
	return room.get_tree().get_first_node_in_group("student") if room.is_inside_tree() else null


## Where the student is, in the room's own space.
func at() -> Vector3:
	var who := you()
	return who.position if who != null else room.entrance


## Puts the student back at `to`, for a small price: they went in the water,
## or were walked back to where it was safe.
func back_to(to: Vector3, cost := 8.0) -> void:
	var who := you()
	if who == null or who.locked:
		return
	who.global_position = room.to_global(to)
	who.velocity = Vector3.ZERO
	who.add_strain(cost)
	Variations.emit_event("place.walked", {"room": room.id})


func _finish_step(one: Dictionary) -> void:
	one.done = true
	Variations.emit_event("place.step", {"room": room.id, "step": one.id})
	if all_done():
		Variations.emit_event("place.done", {"room": room.id})
	Variations.emit_event("checkpoint", {})


func _tick(delta: float) -> void:
	for each in ticks:
		each.call(delta)
	for one in steps:
		if one.done or not done(str(one.after)):
			continue
		if (one.test as Callable).call():
			one.held += delta
			if one.held >= one.hold:
				_finish_step(one)
		else:
			one.held = maxf(0.0, one.held - delta * 2.0)
	for pair in _gates:
		var opened := done(pair[1])
		if opened:
			pair[0].left = 0
		pair[0].open = opened
	for way in _exits:
		if not way[2] and (all_done() if way[1] == "*" else done(way[1])):
			way[2] = true
			Build.open_door(way[0])


func _keep() -> Dictionary:
	var out := {"steps": steps.filter(func(one: Dictionary) -> bool: return one.done).map(func(one: Dictionary) -> String: return one.id)}
	for key in _keeps:
		out[key] = _keeps[key][0].call()
	return out


func _restore(was: Dictionary) -> void:
	var had: Array = was.get("steps", []) if was.get("steps", []) is Array else []
	for one in steps:
		if had.has(one.id):
			one.done = true
			if (one.put as Callable).is_valid():
				one.put.call()
			if one.at != null:
				room.entrance = one.at
				room.moved_in = true
	for key in _keeps:
		if was.has(key):
			_keeps[key][1].call(was[key])
	for pair in _gates:
		if done(pair[1]):
			pair[0].put_open()
			pair[0].left = 0
	for way in _exits:
		if all_done() if way[1] == "*" else done(way[1]):
			way[2] = true
			Build.open_door(way[0], true)
	if not steps.is_empty() and all_done():
		# Back in a room that is finished with: come in by the door.
		room.entrance = Vector3(low.x + 1.6, room.entrance.y, 0)
		room.moved_in = false


func _status() -> Dictionary:
	var out := {}
	for one in steps:
		if not one.done and done(str(one.after)):
			var words: Variant = one.text
			out["detail"] = str((words as Callable).call()) if words is Callable else str(words)
			if one.has("count"):
				out["detail"] = str(out.detail) + str(one.count.call())
			if one.hold > 0.0 and one.held > 0.0:
				out["detail"] = "%s  %d%%" % [out.detail, int(100.0 * one.held / one.hold)]
			break
	if _more.is_valid():
		out.merge(_more.call(), true)
	return out


func finish() -> Node3D:
	room.tick = _tick
	room.keep = _keep
	room.restore = _restore
	room.status = _status
	room.set_meta("plan", self)
	room.add_child(self)
	Variations.event.connect(_heard)
	return room


## Runs `then` with what came with it whenever the event `what` is sent
## while this room is the one being played.
func on(what: String, then: Callable) -> void:
	if not _on.has(what):
		_on[what] = []
	_on[what].append(then)


func _heard(what: String, payload: Dictionary) -> void:
	if _on.has(what) and room.is_inside_tree():
		for then in _on[what]:
			then.call(payload)
	if what != "spot.used" or not is_instance_valid(room) or not room.is_inside_tree() or str(payload.get("room", "")) != room.id:
		return
	var id := str(payload.get("spot", ""))
	for one in room.spots:
		if str(one.id) == id:
			if one.has("then"):
				one.then.call()
			if id == "out" or id == "back" or id.begins_with("to:"):
				Variations.emit_event("place.left", {"room": room.id, "by": id})
			return


# ------------------------------------------------------------- odds and ends

func iron(colour := Color("3f3d49")) -> Material:
	return Look.surface(Look.paint(colour), "iron")


func pipe(at: Vector3, length: float, along := "x", thick := 0.12, colour := Color("9a5a3a")) -> void:
	Look.drum(room, thick, thick, length, at, iron(colour), Vector3(0, 0, 90.3) if along == "x" else (Vector3(90.3, 0, 0) if along == "z" else Vector3(0.4, 0, 0)))


func crate(at: Vector3, size := Vector3(1.2, 1.0, 1.2), colour := Color("6b4a2c")) -> void:
	Look.crate(room, size, at + Vector3(0, size.y / 2.0, 0), colour)


## A row of shelves with books, or racks with lamps, along z.
func shelf(at: Vector3, long: float, tall := 2.6, books := true, along_x := true) -> void:
	var size := Vector3(long, tall, 0.6) if along_x else Vector3(0.6, tall, long)
	var body := Look.solid(room, size, at + Vector3(0, tall / 2.0, 0), 1 | 16)
	Look.box(body, size, Vector3.ZERO, Look.surface(Look.paint(Look.WOOD if books else Color("1f1e27")), "timber" if books else "iron"))
	var hues := [Color("7a3b2c"), Color("2e4a5a"), Color("55604a"), Color("a8843c"), Color("4a3358")]
	for row in int(tall / 0.6):
		var y := -tall / 2.0 + 0.36 + row * 0.6
		for i in int(long / 0.9):
			var off := Look._chance(i, row, int(at.x), int(at.z))
			var x := -long / 2.0 + 0.5 + i * 0.9
			var wide := 0.6 + 0.2 * off
			for face in [-1.0, 1.0]:
				if books:
					var place := Vector3(x, y, face * 0.24) if along_x else Vector3(face * 0.24, y, x)
					Look.box(body, Vector3(wide, 0.38 + 0.05 * off, 0.16) if along_x else Vector3(0.16, 0.38 + 0.05 * off, wide), place, Look.paint(hues[posmod(i + row * 2, 5)], false, 0.5), Vector3(0, 0, 1.5 * off))
				else:
					var place := Vector3(x, y, face * 0.31) if along_x else Vector3(face * 0.31, y, x)
					Look.box(body, Vector3(0.5, 0.05, 0.02) if along_x else Vector3(0.02, 0.05, 0.5), place, Look.glow([Jewel.EMERALD, Jewel.CITRINE, Color("d8d2e6")][posmod(i + row, 3)].darkened(0.2)))


func bench(at: Vector3, long := 2.4, along_x := true) -> void:
	var size := Vector3(long, 0.45, 0.45) if along_x else Vector3(0.45, 0.45, long)
	var body := Look.solid(room, size, at + Vector3(0, 0.23, 0))
	Look.box(body, Vector3(size.x, 0.08, size.z), Vector3(0, 0.18, 0), Look.surface(Look.paint(Look.WOOD), "timber"), Vector3(0, 0.8, 0))
	for side in [-0.4, 0.4]:
		Look.box(body, Vector3(0.08, 0.4, 0.36) if along_x else Vector3(0.36, 0.4, 0.08), Vector3(side * long, 0, 0) if along_x else Vector3(0, 0, side * long), Look.surface(Look.paint(Look.WOOD.darkened(0.2)), "timber"))


func tree(at: Vector3, tall := 3.4, leaf := Color("2f5a3c"), icy := false) -> void:
	Look.solid(room, Vector3(0.4, tall, 0.4), at + Vector3(0, tall / 2.0, 0))
	Look.hewn(room, [[0.0, 0.2, 0.2], [tall * 0.4, 0.13, 0.14], [tall * 0.8, 0.08, 0.08], [tall, 0.03, 0.03]], at, Look.surface(Look.paint(Color("4a382a")), "timber"), 6)
	for i in 4:
		var a := TAU * i / 4.0 + at.x
		var off := Vector3(cos(a) * 0.5, tall * (0.74 + 0.08 * i), sin(a) * 0.5)
		if icy:
			Look.spike(room, 0.05, 1.3, at + off, Look.glow(Color("cfe6f2", 0.7)), Vector3(50 * sin(a), 0, -50 * cos(a)), 4)
		else:
			Look.chunk(room, Vector3(0.75, 0.6, 0.75), at + off, Look.paint(leaf.lightened(0.06 * (i % 3)), true), 6, Vector3(12.0 * i, 40.0 * i, 0))


## Water in a channel: from `from_x` to `to_x`, moving along z.
func water(from_x: float, to_x: float, y := -0.35) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("1f4a4c", 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.12
	mat.metallic = 0.3
	Look.quad(room, Vector2(to_x - from_x, high.z - low.z), Vector3((from_x + to_x) / 2.0, y, 0), mat, Vector3(-90, 0, 0))
	for i in 10:
		var off := Look._chance(i, 7, 1, 3)
		Look.quad(room, Vector2(0.05, 1.6), Vector3(lerpf(from_x, to_x, (i + 0.5) / 10.0), y + 0.012, off * high.z * 0.8), Look.glow(Color(0.75, 0.9, 0.9, 0.22)), Vector3(-90, 0, 0))


func snow(amount := 260) -> void:
	var fall := CPUParticles3D.new()
	fall.amount = amount
	fall.lifetime = 3.0
	fall.position = Vector3((low.x + high.x) / 2.0, 8, 0)
	fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fall.emission_box_extents = Vector3((high.x - low.x) / 2.0, 0.2, high.z)
	fall.direction = Vector3(-0.35, -1, 0.1)
	fall.gravity = Vector3.ZERO
	fall.initial_velocity_min = 2.4
	fall.initial_velocity_max = 3.4
	var flake := QuadMesh.new()
	flake.size = Vector2(0.05, 0.05)
	var white := Look.glow(Color(0.92, 0.95, 1.0, 0.7))
	white.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flake.material = white
	fall.mesh = flake
	room.add_child(fall)
