extends RefCounted
## More things that react to heat: what the eight signature routines are for,
## and the fittings later rooms are made from. Like things.gd, each sends
## what happened as an event and has no words of its own.

const Thermal := preload("res://layers/kinesis-kit/thermal.gd")
const Look := preload("res://layers/kinesis-kit/look.gd")
const Things := preload("res://layers/kinesis-kit/things.gd")
const Foes := preload("res://layers/kinesis-kit/foes.gd")

const IRON := Color("3f3d49")
const SHOWN := 14.0


## Marks something only a Trace shows: which way the heat goes, where the
## catch is, where the footing is under the water. It glows for a while and
## fades. A room's hints can also be shown for good, with `keep`.
class Hint extends Node3D:
	var size := Vector3(0.5, 0.04, 0.5)
	var colour := Jewel.CITRINE
	var keep := false
	var left := 0.0
	var _glow: StandardMaterial3D

	func _ready() -> void:
		add_to_group("hint")
		_glow = Look.glow(Color(colour, 0.0), true)
		Look.box(self, size, Vector3.ZERO, _glow)

	func show_now(seconds := SHOWN) -> void:
		left = maxf(left, seconds)

	func seen() -> bool:
		return keep or left > 0.0

	func _process(delta: float) -> void:
		left = maxf(0.0, left - delta)
		var on := 1.0 if keep else clampf(left / 3.0, 0.0, 1.0)
		visible = on > 0.0
		_glow.albedo_color = Color(colour, on * (0.45 + 0.15 * sin(Time.get_ticks_msec() / 260.0)))


## A gauge that has to be kept inside its band while something else keeps
## knocking it about: a latch being rattled, a sensor on a hot pipe. `rough`
## is how hard it is shoved, in heat a second. A Steady takes most of that
## out of it. It sends `gauge.changed` {name, node, held}.
class Gauge extends Thermal:
	var low := -0.15
	var high := 0.15
	var held := false
	var rough := 0.0
	## Seconds for one shove hot and one cold.
	var beat := 2.2
	## Where it rests when nobody is holding it.
	var rest := 0.0
	var _needle: Node3D
	var _bulb: StandardMaterial3D
	var _t := 0.0

	func _init() -> void:
		mass = 1.8
		drift = 0.05

	func _ready() -> void:
		if title == "something":
			title = "gauge"
		heat = rest if heat == 0.0 else heat
		add_to_group("gauge")
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.drum(self, 0.42, 0.44, 0.12, Vector3.ZERO, iron, Vector3(90, 0, 0))
		Look.drum(self, 0.36, 0.36, 0.03, Vector3(0, 0, 0.07), Look.paint(Color("d8d2c0"), false, 0.2), Vector3(90, 0, 0))
		# The band, as a brass wedge round the face.
		for i in 7:
			var a := _angle(lerpf(low, high, i / 6.0))
			Look.box(self, Vector3(0.05, 0.1, 0.012), Vector3(sin(a) * 0.3, cos(a) * 0.3, 0.09), Look.paint(Look.BRASS, false, 0.3), Vector3(0, 0, -rad_to_deg(a)))
		_needle = Node3D.new()
		_needle.position = Vector3(0, 0, 0.11)
		add_child(_needle)
		Look.box(_needle, Vector3(0.035, 0.33, 0.015), Vector3(0, 0.14, 0), Look.paint(Jewel.RUBY.darkened(0.2), false, 0.0))
		_bulb = Look.glow(Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.07, Vector3(0, 0.56, 0.04), _bulb)

	static func _angle(at: float) -> float:
		return clampf(at, -1.0, 1.0) * 2.1

	func _tick(delta: float) -> void:
		_t += delta
		if live and rough > 0.0:
			var shove := signf(sin(_t * TAU / beat)) * rough * (0.12 if steadied > 0.0 else 1.0)
			heat = clampf(heat + shove * delta, -1.0, 1.0)
		if live and rest != 0.0 and _touched <= 0.0 and steadied <= 0.0:
			# `drift` pulls everything to nought: this one's nought is elsewhere.
			heat = move_toward(heat, rest, (drift * 2.0) * delta)
		var now := heat >= low and heat <= high
		if now != held:
			held = now
			_bulb.albedo_color = Jewel.EMERALD if held else Jewel.CITRINE
			Variations.emit_event("gauge.changed", {"name": title, "node": self, "held": held})

	## Settled for good: it stays where it belongs.
	func settle() -> void:
		live = false
		rough = 0.0
		rest = 0.0
		drift = 0.0
		heat = (low + high) / 2.0
		held = true
		_bulb.albedo_color = Jewel.EMERALD

	func _process(_delta: float) -> void:
		_needle.rotation.z = -_angle(heat)


## A break in a circuit: a blown fuse, a cut wire, a dead lock. Jury-rig
## bridges it. It sends `gap.bridged` {name, node}.
class Gap extends Thermal:
	var done := false
	var _spark: MeshInstance3D
	var _wire: Node3D
	var _bulb: StandardMaterial3D

	func _init() -> void:
		mass = 30.0

	func _ready() -> void:
		if title == "something":
			title = "blown fuse"
		add_to_group("gap")
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.box(self, Vector3(0.7, 0.5, 0.14), Vector3.ZERO, iron, Vector3(0, 0, 1.5))
		for side in [-1.0, 1.0]:
			Look.drum(self, 0.05, 0.06, 0.12, Vector3(side * 0.2, 0, 0.12), Look.paint(Look.BRASS, false, 0.3), Vector3(90, 0, 0))
		_wire = Node3D.new()
		_wire.visible = false
		add_child(_wire)
		for i in 5:
			var t := (i - 2) / 2.0
			Look.box(_wire, Vector3(0.12, 0.03, 0.03), Vector3(t * 0.17, 0.05 * (1.0 - t * t) + 0.02 * (i % 2), 0.17), Look.paint(Color("c4793f"), false, 0.3), Vector3(0, 0, -34.0 * t + 14.0 * (i % 2)))
		_spark = Look.ball(self, Vector3.ONE * 0.05, Vector3(0, 0, 0.16), Look.glow(Color(Jewel.CITRINE, 0.9)))
		_bulb = Look.glow(Jewel.RUBY)
		Look.ball(self, Vector3.ONE * 0.05, Vector3(0.28, 0.32, 0.05), _bulb)

	func takes(skill: String) -> bool:
		return skill == "jury" and not done

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "jury" or done:
			return false
		bridge()
		Variations.emit_event("gap.bridged", {"name": title, "node": self})
		return true

	func bridge() -> void:
		done = true
		live = false
		_wire.visible = true
		_bulb.albedo_color = Jewel.EMERALD

	func _process(_delta: float) -> void:
		_spark.visible = not done and int(Time.get_ticks_msec() / 90.0) % 11 == 0


## A long lever in a slot. A Push throws it, or a Pull, if it is free. While
## `stuck` it takes nothing: hold Excite on it until it frees. A `cue` that
## returns false means now isn't the time, and throwing it then sends
## `lever.early`. It sends `lever.freed` and `lever.thrown` {name, node}.
class Lever extends Thermal:
	var stuck := false
	var thrown := false
	var cue := Callable()
	var _arm: Node3D
	var _bulb: StandardMaterial3D
	var _to := 0.0
	var colour := Jewel.RUBY.darkened(0.2)

	func _init() -> void:
		mass = 2.6
		drift = 0.05

	func _ready() -> void:
		if title == "something":
			title = "lever"
		anchor = Vector3(0, 0.9, 0)
		add_to_group("lever")
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.solid(self, Vector3(0.5, 0.5, 0.9), Vector3(0, 0.25, 0))
		Look.box(self, Vector3(0.5, 0.5, 0.9), Vector3(0, 0.25, 0), iron, Vector3(0, 1.5, 0))
		_arm = Node3D.new()
		_arm.position = Vector3(0, 0.45, 0)
		add_child(_arm)
		Look.box(_arm, Vector3(0.09, 1.1, 0.09), Vector3(0, 0.55, 0), Look.surface(Look.paint(colour), "iron"))
		Look.ball(_arm, Vector3.ONE * 0.1, Vector3(0, 1.12, 0), Look.paint(Look.INK, false, 0.2))
		_bulb = Look.glow(Jewel.RUBY if stuck else Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.06, Vector3(0.27, 0.42, 0.3), _bulb)
		_arm.rotation.x = -0.6

	func takes(skill: String) -> bool:
		return (skill == "push" or skill == "pull") and not stuck and not thrown

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if thrown or not skill in ["push", "pull"]:
			return false
		if stuck:
			Variations.emit_event("lever.stuck", {"name": title, "node": self})
			return false
		if cue.is_valid() and not cue.call():
			Variations.emit_event("lever.early", {"name": title, "node": self})
			return false
		throw()
		Variations.emit_event("lever.thrown", {"name": title, "node": self})
		return true

	func throw() -> void:
		thrown = true
		stuck = false
		live = false
		_to = 1.0
		_bulb.albedo_color = Jewel.EMERALD

	func _crossed(now: String) -> void:
		if stuck and now == "hot":
			free_up()

	func free_up() -> void:
		stuck = false
		_bulb.albedo_color = Jewel.CITRINE
		Variations.emit_event("lever.freed", {"name": title, "node": self})

	func _process(delta: float) -> void:
		_arm.rotation.x = move_toward(_arm.rotation.x, 0.6 if _to > 0.0 else -0.6, delta * 3.0)


## A tile of water that can carry someone while it is ice. Rime lays a skin
## on it for `hold` seconds; holding Draw on it does too, for a few. Only
## over something firm (`firm`) does it hold: anywhere else it tears.
class Floe extends Thermal:
	var size := Vector2(1.7, 1.7)
	var firm := true
	var hold := 16.0
	var left := 0.0
	var _body: StaticBody3D
	var _shape: CollisionShape3D
	var _skin: MeshInstance3D
	var _mat: StandardMaterial3D
	var hint: Node3D

	func _init() -> void:
		mass = 1.3
		drift = 0.3

	func _ready() -> void:
		if title == "something":
			title = "quiet water" if firm else "fast water"
		add_to_group("floe")
		_body = Look.solid(self, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0))
		_shape = _body.get_child(0)
		_shape.disabled = true
		_mat = Look.glow(Color("d6ecf5", 0.0))
		_skin = Look.box(self, Vector3(size.x * 0.98, 0.06, size.y * 0.98), Vector3(0, -0.02, 0), _mat)
		if firm:
			hint = Hint.new()
			hint.size = Vector3(size.x * 0.7, 0.04, size.y * 0.7)
			hint.position = Vector3(0, 0.03, 0)
			hint.colour = Jewel.AQUA
			add_child(hint)

	func is_ice() -> bool:
		return left > 0.0

	func takes(skill: String) -> bool:
		return skill == "rime" and left <= 0.0

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "rime":
			return false
		lay(hold)
		return true

	func lay(seconds: float) -> void:
		if not firm:
			Variations.emit_event("floe.tore", {"name": title, "node": self})
			return
		left = seconds
		Variations.emit_event("floe.laid", {"name": title, "node": self})

	func _crossed(now: String) -> void:
		if now == "frozen" and left <= 0.0:
			lay(6.0)
			heat = 0.0
			state = "ambient"

	func _tick(delta: float) -> void:
		var had := left > 0.0
		left = maxf(0.0, left - delta)
		_shape.disabled = left <= 0.0
		if had and left <= 0.0:
			Variations.emit_event("floe.melted", {"name": title, "node": self})

	func _process(_delta: float) -> void:
		var on := clampf(left / 4.0, 0.0, 1.0)
		_skin.visible = on > 0.0
		_mat.albedo_color = Color("d6ecf5", 0.25 + 0.65 * on)


## A gap that damp gets into: a door's edge, a split pipe, a cracked main.
## Brace freezes it shut at once and it stays shut. Anyone can hold Draw on
## it instead, which takes a while. With `wall` it throws a wall of ice
## across the way, `wall` wide. It sends `seam.shut` {name, node}.
class Seam extends Thermal:
	var shut := false
	var wall := Vector3.ZERO
	var _mat: StandardMaterial3D
	var _drops: Array = []

	func _init() -> void:
		mass = 5.0
		drift = 0.08

	func _ready() -> void:
		if title == "something":
			title = "damp gap"
		add_to_group("seam")
		_mat = Look.glow(Color("7f98b0", 0.8))
		Look.box(self, Vector3(0.12, 0.7, 0.12), Vector3.ZERO, _mat, Vector3(0, 0, 3))
		for i in 3:
			_drops.append(Look.ball(self, Vector3.ONE * 0.04, Vector3.ZERO, Look.glow(Color("a9c0d2"))))

	func takes(skill: String) -> bool:
		return skill == "brace" and not shut

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "brace" or shut:
			return false
		close()
		Variations.emit_event("seam.shut", {"name": title, "node": self})
		return true

	func _crossed(now: String) -> void:
		if now == "frozen" and not shut:
			close()
			Variations.emit_event("seam.shut", {"name": title, "node": self})

	func close() -> void:
		if shut:
			return
		shut = true
		live = false
		_mat.albedo_color = Color("d6ecf5", 0.95)
		if wall != Vector3.ZERO:
			var ice := Look.glow(Color("cfe6f2", 0.82))
			var body := Look.solid(self, wall, Vector3(0, wall.y / 2.0 - position.y, -position.z), 1 | 16)
			for i in 7:
				var z := (i / 6.0 - 0.5) * wall.z
				Look.spike(body, 0.42, wall.y * (0.96 + 0.05 * Look._chance(i, 2, 2, 5)), Vector3(0.12 * Look._chance(i, 1, 4, 4), 0, z), ice, Vector3(4.0 * Look._chance(i, 6, 1, 0), 40.0 * i, 180 if i % 2 == 0 else 0), 4)
			Look.box(body, Vector3(wall.x * 0.5, wall.y, wall.z), Vector3.ZERO, Look.glow(Color("cfe6f2", 0.45)))

	func _process(_delta: float) -> void:
		var t := fmod(Time.get_ticks_msec() / 1000.0, 0.9) / 0.9
		for i in 3:
			var fall := fmod(t + i / 3.0, 1.0)
			_drops[i].visible = not shut
			_drops[i].position = Vector3(0.05 * (i - 1), -0.3 - fall * fall * 1.2, 0.05)


## Stone or iron that holds warmth: a bench, a wall, a rack. Machines that
## look for people by their heat go to it while it is warm enough, instead
## of to anyone else. An Anchor keeps it warming with nobody near.
class Lure extends Thermal:
	var size := Vector3(1.8, 0.5, 0.7)
	var colour := Color("5b5663")
	var warm := false
	var _halo: StandardMaterial3D

	func _init() -> void:
		mass = 2.0
		drift = 0.03

	func _ready() -> void:
		if title == "something":
			title = "stone bench"
		anchor = Vector3(0, size.y, 0)
		add_to_group("lure")
		var body := Look.solid(self, size, Vector3(0, size.y / 2.0, 0))
		Look.box(body, size, Vector3.ZERO, Look.surface(Look.paint(colour), "stone"), Vector3(0, 1.0, 0))
		_halo = Look.glow(Color(Jewel.CITRINE, 0.0), true)
		Look.box(body, Vector3(size.x * 1.02, 0.05, size.z * 1.02), Vector3(0, size.y / 2.0 + 0.03, 0), _halo)

	func _tick(_delta: float) -> void:
		var now := heat >= 0.4
		if now != warm:
			warm = now
			Variations.emit_event("lure.changed", {"name": title, "node": self, "warm": warm})

	func _process(_delta: float) -> void:
		_halo.albedo_color = Color(glow_colour(), clampf(heat, 0.0, 1.0) * 0.7)


## Someone else's instruction, on a card on a machine or a door. Reword
## asks what it means, and sends `order.asked` {id, node}. A game puts the
## question, and answers with `order.set` {id}. If the rule
## `kinesis.orders` doesn't list `id`, there is no question to put, and it
## is settled at once.
class Order extends Thermal:
	var id := ""
	var settled := false
	var _bulb: StandardMaterial3D

	func _ready() -> void:
		if title == "something":
			title = "standing order"
		mass = 40.0
		add_to_group("order")
		Look.box(self, Vector3(0.44, 0.56, 0.04), Vector3.ZERO, Look.paint(Color("e4dcc6"), false, 0.2), Vector3(0, 0, -2))
		for i in 4:
			Look.box(self, Vector3(0.3 - 0.05 * (i % 2), 0.025, 0.01), Vector3(-0.02, 0.16 - i * 0.09, 0.03), Look.paint(Look.INK, false, 0.0), Vector3(0, 0, -2))
		_bulb = Look.glow(Jewel.RUBY)
		Look.ball(self, Vector3.ONE * 0.05, Vector3(0.16, 0.34, 0), _bulb)
		Variations.event.connect(_heard)

	func _heard(what: String, payload: Dictionary) -> void:
		if what == "order.set" and str(payload.get("id", "")) == id and is_inside_tree():
			settle()

	func takes(skill: String) -> bool:
		return skill == "reword" and not settled

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if skill != "reword" or settled:
			return false
		var known: Variant = Variations.rule("kinesis.orders", [])
		Variations.emit_event("order.asked", {"id": id, "node": self})
		if not (known is Array and known.has(id)):
			settle()
		return true

	func settle() -> void:
		settled = true
		live = false
		_bulb.albedo_color = Jewel.EMERALD


## A slab of a door on a ram, always trying to close. A Push drives it back
## a little. A Lean holds it where it is for `LEAN` seconds. Somebody can
## stand in the way of it and be moved, gently, but never shut in it. It
## sends `ram.held` {node} and `ram.shut` {node}, and opens again after.
class Ram extends Thermal:
	const LEAN := 16.0
	var size := Vector3(0.5, 3.0, 3.0)
	var open := 1.0
	var pace := 0.07
	var held := 0.0
	var on := false
	var _slab: StaticBody3D
	var _shape: CollisionShape3D

	func _init() -> void:
		mass = 40.0

	func _ready() -> void:
		title = "ram door"
		anchor = Vector3(0, 1.5, 0)
		add_to_group("ram")
		_slab = Look.solid(self, size, Vector3(0, size.y / 2.0, 0))
		_shape = _slab.get_child(0)
		Look.box(_slab, size, Vector3.ZERO, Look.surface(Look.paint(Color("55535f")), "iron"))
		for i in 3:
			Look.box(_slab, Vector3(size.x + 0.06, 0.12, size.z), Vector3(0, -1.0 + i, 0), Look.surface(Look.paint(Jewel.CITRINE.darkened(0.4)), "iron"))
		_place()

	func _place() -> void:
		_slab.position.z = open * (size.z + 0.1)
		anchor = Vector3(0, 1.5, clampf(_slab.position.z - size.z / 2.0, -size.z / 2.0, size.z / 2.0))

	func takes(skill: String) -> bool:
		return on and (skill == "lean" or skill == "push")

	func struck(skill: String, _by: Node3D, _strength: float) -> bool:
		if not takes(skill):
			return false
		if skill == "lean":
			held = LEAN
			Variations.emit_event("ram.held", {"node": self})
		else:
			open = minf(1.0, open + 0.12)
			held = maxf(held, 1.5)
		return true

	func _tick(delta: float) -> void:
		held = maxf(0.0, held - delta)
		if on and held <= 0.0:
			open = maxf(0.0, open - pace * delta)
			if open <= 0.0:
				Variations.emit_event("ram.shut", {"node": self})
				open = 0.75
		elif not on:
			open = move_toward(open, 1.0, delta * 0.5)
		_place()


## A thing for hands and not for heat: a wheel to turn, a drawer to pull. It
## is only something to look at; the room gives it a spot.
class Marker extends Node3D:
	var colour := Jewel.CITRINE
	var tall := 2.7
	var _gem: Node3D
	var _mat: StandardMaterial3D

	func _ready() -> void:
		add_to_group("marker")
		_mat = Look.glow(Color(colour, 0.9))
		_gem = Node3D.new()
		add_child(_gem)
		Look.spike(_gem, 0.16, 0.26, Vector3(0, 0.13, 0), _mat, Vector3.ZERO, 4)
		Look.spike(_gem, 0.16, 0.26, Vector3(0, -0.13, 0), _mat, Vector3(180, 0, 0), 4)

	func _process(_delta: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		_gem.position.y = tall + 0.1 * sin(t * 2.0)
		_gem.rotation.y = t * 1.2


## A weight on a chain that swings across the way. It knocks whoever it
## meets, and a Ward takes one knock. It can't be stopped, only timed.
class Swing extends Node3D:
	var wide := 2.4
	var beat := 2.6
	var from := 0.0
	var cost := 9.0
	var _bag: Node3D
	var _t := 0.0

	func _ready() -> void:
		_t = from
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.box(self, Vector3(0.2, 0.2, wide * 2.0 + 0.6), Vector3(0, 4.4, 0), iron)
		_bag = Node3D.new()
		_bag.position = Vector3(0, 4.4, 0)
		add_child(_bag)
		Look.drum(_bag, 0.025, 0.025, 2.8, Vector3(0, -1.4, 0), iron)
		Look.hewn(_bag, [[-0.55, 0.26, 0.26], [-0.4, 0.38, 0.38], [0.4, 0.36, 0.36], [0.6, 0.12, 0.12]], Vector3(0, -3.25, 0), Look.surface(Look.paint(Color("7a4a34")), "cloth"), 7)

	func at() -> float:
		return sin(_t * TAU / beat) * wide

	func _physics_process(delta: float) -> void:
		_t += delta
		var z := at()
		_bag.rotation.x = -asin(clampf(z / 3.3, -0.95, 0.95))
		for node: Node3D in get_tree().get_nodes_in_group("student"):
			var gap := to_local(node.global_position)
			if absf(gap.x) < 0.75 and absf(gap.z - z) < 0.7 and gap.y < 2.4:
				node.knock(global_position + Vector3(0, 0, z), cost)


## Steam that blows across the way and stops, over and over. `every` is one
## round of it and `blow` is how much of that it blows for. While it blows
## nobody gets through. A Trace shows it coming.
class Gust extends Node3D:
	var every := 6.0
	var blow := 3.2
	var from := 0.0
	var wide := 2.6
	var stopped := false
	var on := false
	var _t := 0.0
	var _shape: CollisionShape3D
	var _steam: CPUParticles3D
	var _lamp: StandardMaterial3D

	func _ready() -> void:
		_t = from
		var body := Look.solid(self, Vector3(0.7, 2.6, wide), Vector3(0, 1.3, 0))
		_shape = body.get_child(0)
		Look.drum(self, 0.1, 0.1, 0.5, Vector3(0, 1.0, -wide / 2.0 - 0.1), Look.surface(Look.paint(Color("9a5a3a")), "iron"), Vector3(90, 0, 0))
		_lamp = Look.glow(Jewel.CITRINE)
		Look.ball(self, Vector3.ONE * 0.07, Vector3(0, 1.5, -wide / 2.0), _lamp)
		_steam = CPUParticles3D.new()
		_steam.amount = 40
		_steam.lifetime = 0.45
		_steam.position = Vector3(0, 1.0, -wide / 2.0)
		_steam.direction = Vector3(0, 0.05, 1)
		_steam.spread = 9.0
		_steam.gravity = Vector3.ZERO
		_steam.initial_velocity_min = wide / 0.45
		_steam.initial_velocity_max = wide / 0.4
		_steam.scale_amount_min = 0.6
		_steam.scale_amount_max = 1.4
		var puff := SphereMesh.new()
		puff.radius = 0.16
		puff.height = 0.32
		puff.radial_segments = 6
		puff.rings = 3
		puff.material = Look.glow(Color(0.94, 0.92, 0.98, 0.35))
		_steam.mesh = puff
		add_child(_steam)

	func _physics_process(delta: float) -> void:
		_t += delta
		var at := fmod(_t, every)
		on = not stopped and at < blow
		_shape.disabled = not on
		_steam.emitting = on
		# It goes white just before it blows: that is what Tamsin hears.
		_lamp.albedo_color = Jewel.EMERALD if stopped else (Jewel.RUBY if on else (Jewel.PEARL if every - at < 0.9 else Jewel.CITRINE))
		if on:
			for node: Node3D in get_tree().get_nodes_in_group("student"):
				var gap := to_local(node.global_position)
				if absf(gap.x) < 0.8 and absf(gap.z) < wide / 2.0 + 0.2:
					node.knock(global_position - Vector3(signf(gap.x) * -0.3, 0, 0) if absf(gap.x) < 0.01 else global_position, 7.0)


## A door panel that changes its mind: it can only be written to while its
## lamps are lit bright, for `window` seconds out of every `every`. Writing
## at any other time sends `panel.missed` {name, node}.
class Rolling extends Things.Keypad:
	var every := 4.0
	var window := 1.6
	var from := 0.0
	var ready_now := false
	var _t := 0.0

	func _tick(delta: float) -> void:
		_t += delta
		ready_now = not done and fmod(_t + from, every) < window
		if not done:
			for i in _lamps.size():
				var on := bits[i] == "E"
				var colour := Jewel.CITRINE if on else Jewel.AQUA
				(_lamps[i].material_override as StandardMaterial3D).albedo_color = colour if ready_now else colour.darkened(0.75)

	func struck(skill: String, by: Node3D, strength: float) -> bool:
		if skill == "write" and not done and not ready_now:
			Variations.emit_event("panel.missed", {"name": title, "node": self})
			return false
		return super(skill, by, strength)


## A lamp on a post that says when: ruby for wait, citrine for nearly, and
## emerald for now. `word` is "wait", "and" or "now", and each change sends
## `cue.called` {node, word}.
class Cue extends Node3D:
	var wait := 2.6
	var nearly := 1.0
	var now := 1.5
	var word := "wait"
	var _t := 0.0
	var _lamp: StandardMaterial3D

	func _ready() -> void:
		add_to_group("cue")
		var iron := Look.surface(Look.paint(IRON), "iron")
		Look.drum(self, 0.05, 0.07, 1.9, Vector3(0, 0.95, 0), iron, Vector3(0, 0, 0.8))
		Look.box(self, Vector3(0.34, 0.34, 0.2), Vector3(0, 2.0, 0), iron, Vector3(0, 0, -1.5))
		_lamp = Look.glow(Jewel.RUBY)
		Look.ball(self, Vector3(0.13, 0.13, 0.16), Vector3(0, 2.0, 0), _lamp)

	func go() -> bool:
		return word == "now"

	func _physics_process(delta: float) -> void:
		_t = fmod(_t + delta, wait + nearly + now)
		var next := "wait" if _t < wait else ("and" if _t < wait + nearly else "now")
		if next != word:
			word = next
			_lamp.albedo_color = {"wait": Jewel.RUBY, "and": Jewel.CITRINE, "now": Jewel.EMERALD}[word]
			Variations.emit_event("cue.called", {"node": self, "word": word})


## A great slow machine that wants warm things about it and nothing else. It
## goes to whatever is warmest. It can't be stunned, shoved or worn down. It
## has one weak place, its knee, which is out of reach until `open` is true,
## and when that freezes it kneels, and is no trouble to anyone. It sends
## `steward.down` {node}.
class Steward extends Foes.Droid:
	var open := false
	var knee: Node3D

	func _ready() -> void:
		size = "large"
		temper = "hunter"
		by_heat = true
		sight = 14.0
		super()
		core.live = false
		knee = Things.Thermal.new()
		knee.title = "left knee"
		knee.mass = 4.0
		knee.drift = 0.03
		knee.position = Vector3(-0.5, 0.75, -0.4)
		knee.live = false
		add_child(knee)
		Look.ball(knee, Vector3.ONE * 0.2, Vector3.ZERO, Look.surface(Look.paint(Look.BRASS), "iron"))
		knee.state_changed.connect(func(_node: Node3D, now: String) -> void:
			if now == "frozen" and not down:
				kneel()
				Variations.emit_event("steward.down", {"node": self}))

	func takes(_skill: String) -> bool:
		return false

	func struck(_skill: String, _by: Node3D, _strength: float) -> bool:
		return false

	func kneel() -> void:
		put_down()
		knee.live = false

	func _physics_process(delta: float) -> void:
		knee.live = open and not down
		super(delta)
