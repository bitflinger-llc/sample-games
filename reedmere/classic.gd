extends RefCounted
## One quick outing: the lake as it has always been. Hold to sink the hook, let
## go to reel in, and whatever the hook touches takes it. The fish, points and
## speeds are the ones in the rules; what the hook takes is now what you see it
## touch, a new cast needs a new press, and a fish on the hook at the end counts.

signal happened(what: String, info: Dictionary)

const Species := preload("species.gd")
const TICK := 1.0 / 60.0
const HOOK := 8.0              # the size of the hook as it is drawn

var width := 1280.0
var deep := 540.0
var rng := RandomNumberGenerator.new()
var phase := "fish"            # fish, over
var plan := {"id": "quick"}
var fishes: Array[Dictionary] = []
var on_hook := {}
var boat_x := 640.0
var aim_x := 640.0
var d := 0.0
var flow := 0.0
var clock := 0.0
var left := 90.0
var length := 90.0
var points := 0
var landed := 0
var catches := {}
var last_light := false
var message := ""
var tone := ""
var message_left := 0.0
var twitch := 0.0
var twists: Array = []
var suitor := {}
var fight := {}
var holding := false

var _held := false
var _fresh := true             # this press hasn't brought anything up yet
var _touch := false
var _deepest := 1.0
var _row := 0
var _spare := 0.0
var _told := 0.0


func start(list: Array, seed_number := 0) -> void:
	if seed_number != 0:
		rng.seed = seed_number
	else:
		rng.randomize()
	length = float(Variations.rule("outing.seconds", 90.0))
	left = length
	for kind: Dictionary in list:
		for i in int(kind.get("count", 1)):
			fishes.append(_spawn(kind, rng.randf()))
	for i in int(Variations.rule("snags", 4)):
		fishes.append(_spawn({"name": "boot", "colour": "", "depth": [0.2, 0.9], "speed": 25.0, "length": 40.0, "points": 0, "shape": "boot"}, rng.randf()))
	say("Hold to lower the line", "", 4.0)


func _spawn(kind: Dictionary, across: float) -> Dictionary:
	return {"name": str(kind.name), "kind": kind, "x": across * width, "d": rng.randf_range(float(kind.depth[0]), float(kind.depth[1])),
		"length": float(kind.length), "way": 1.0 if rng.randf() < 0.5 else -1.0, "pace": float(kind.speed) * rng.randf_range(0.75, 1.25), "beat": rng.randf() * TAU, "mood": "cruise"}


func say(text: String, how := "", seconds := 3.0) -> void:
	message = text
	tone = how
	message_left = seconds


func hook_x() -> float:
	return boat_x


func hook() -> Vector2:
	return Vector2(boat_x, d * deep)


func visible(_fish: Dictionary) -> bool:
	return true


func press(x: float, depth: float) -> void:
	_hold(true)
	_touch = true
	move(x, depth)


func move(x: float, depth: float) -> void:
	if not _touch:
		return
	aim_x = clampf(x, 40.0, width - 40.0)
	_deepest = clampf(depth, 0.06, 0.985)


func release() -> void:
	_touch = false
	_hold(false)


func row(way: int) -> void:
	_row = way


func sink(way: int) -> void:
	if way > 0:
		_deepest = 0.985
	_hold(way > 0)


func main_key(down: bool) -> void:
	if down:
		_deepest = 0.985
	_hold(down)


func reel_in() -> void:
	pass


func let_go() -> void:
	_touch = false
	_row = 0
	_hold(false)
	aim_x = boat_x


func line_is_out() -> bool:
	return d > 0.08


func _hold(on: bool) -> void:
	if on and not _held:
		_fresh = true
	_held = on


func step(delta: float) -> void:
	_spare += minf(delta, 0.25)
	while _spare >= TICK - 0.00001:
		_spare -= TICK
		_tick(TICK)


func _tick(dt: float) -> void:
	if phase == "over":
		return
	clock += dt
	message_left = maxf(0.0, message_left - dt)
	_told = maxf(0.0, _told - dt)
	left = maxf(0.0, left - dt)
	if left <= 0.0:
		if on_hook.is_empty():
			phase = "over"
			happened.emit("over", {})
			return
		if not last_light:
			last_light = true
			say("The light has gone. This last one still counts", "warn", 4.0)
	if _row != 0:
		aim_x = clampf(boat_x + _row * 60.0, 40.0, width - 40.0)
	# The boat only rows while the line is up, or nearly.
	if d < 0.08:
		boat_x = move_toward(boat_x, aim_x, float(Variations.rule("boat.speed", 420.0)) * dt)
		if _row == 0 and not _touch:
			aim_x = boat_x
	elif (absf(aim_x - boat_x) > 70.0 or _row != 0) and _told <= 0.0 and on_hook.is_empty():
		_told = 6.0
		say("Reel in to row", "warn", 2.0)
	var pace := float(Variations.rule("line.speed", 0.55))
	if not on_hook.is_empty():
		d -= pace * dt * (0.5 if on_hook.name == "boot" else 1.0)
	elif _held and _fresh:
		if d >= 0.08 or absf(aim_x - boat_x) < 8.0:
			d = move_toward(d, _deepest, pace * (1.0 if _deepest > d else 1.6) * dt)
	else:
		d -= pace * 1.6 * dt
	d = clampf(d, 0.0, 1.0)
	for fish in fishes:
		fish.x += fish.way * fish.pace * dt
		fish.beat += dt * 2.0
		if fish.x > width * 1.04:
			fish.way = -1.0
		elif fish.x < -width * 0.04:
			fish.way = 1.0
	if on_hook.is_empty():
		if d > 0.05:
			for fish in fishes:
				if touches(fish):
					on_hook = fish
					fishes.erase(fish)
					happened.emit("hooked", {"fish": fish})
					break
	elif d <= 0.0:
		_land()


## Whether the hook, as drawn, touches the fish, as drawn.
func touches(fish: Dictionary) -> bool:
	var off := hook() - Vector2(fish.x, float(fish.d) * deep)
	var long: float = fish.length
	if fish.name == "boot":
		return absf(off.x) < long * 0.35 + HOOK * 0.5 and absf(off.y) < long * 0.45 + HOOK * 0.5
	var tall := 0.15
	if Species.SHAPES.get(fish.kind.shape, {}).has("back"):
		tall = float(Species.SHAPES[fish.kind.shape].back)
	return pow(off.x / (long * 0.46 + HOOK * 0.5), 2.0) + pow(off.y / (long * tall + HOOK * 0.5), 2.0) < 1.0


func _land() -> void:
	var fish := on_hook
	on_hook = {}
	_fresh = false             # let go, then press again, for the next cast
	var worth := int(fish.kind.points)
	points += worth
	if worth > 0:
		landed += 1
		catches[fish.name] = int(catches.get(fish.name, 0)) + 1
		say("%s: %d" % [Species.capital(Species.one(fish.kind)), worth], "good")
	else:
		say("An old boot: worth nothing, and slow to bring up", "bad")
	happened.emit("landed", {"fish": fish, "points": worth})
	# Another of the same comes in from the side.
	fishes.append(_spawn(fish.kind, -0.03 if rng.randf() < 0.5 else 1.03))
