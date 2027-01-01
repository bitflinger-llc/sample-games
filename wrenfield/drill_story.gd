extends RefCounted
## The drill hall as a storybook miniature: the same hall, bay for bay and
## step for step, built of hand-cut stone, fat timbers and brass. What can
## be bumped into is made in drill.gd or is the same size as it is there.
## This file only makes what is seen.

const Look := preload("res://layers/kinesis-kit/look.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")
const Story := preload("res://layers/kinesis-kit/storybook.gd")

const TALL := 4.2
const HIGH := 8.4
const GLOW := Color("ffb35c")
const BULB := Color(1.0, 0.93, 0.74, 0.0)
const TRUSSES := [-18.0, -9.0, 0.0, 9.0, 18.0]
## Where the lanterns hang: [x, which side of the hall].
const LANTERNS := [[-20.4, -1], [-13.4, 1], [-10.9, -1], [-3.0, -1], [-3.2, 1], [3.6, -1], [10.7, 1], [13.6, -1], [20.6, 1]]
const WINDOWS := 8

# Single-room cache of immutable baked geometry. Replaced if the layout
# parameters change; no puzzle objects, collisions or students are retained.
static var _shell_key: Array = []
static var _shell_meshes: Array = []


static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))


static func light(room: Node3D, walls: Array) -> void:
	Story.Lay.walls = walls
	Story.Lay.dressed = true
	for x: float in TRUSSES:
		Story.Lay.lights.append([Vector3(x, 5.1, 0.0), Color("ffc891"), 2.0, 9.5])
	for one: Array in LANTERNS:
		Story.Lay.lights.append([Vector3(one[0], 2.75, one[1] * 5.35), GLOW, 3.35, 5.2])
	# Cool daylight falls from each window.
	for i in WINDOWS:
		Story.Lay.lights.append([Vector3(-19.0 + i * 5.4, 5.6, -5.0), Color("a9b4ff"), 0.5, 7.0])


static func dress(room: Node3D, walls: Array, gap: float) -> void:
	var key := [walls.duplicate(), gap]
	if _shell_meshes.is_empty() or key != _shell_key:
		var shell := Story.Shell.new()
		_build_shell(shell, walls, gap)
		_shell_meshes = shell.bake()
		_shell_key = key
	Story.Shell.mount(room, Story.still(), _shell_meshes, "AcademyShell")
	for i in TRUSSES.size():
		_lamp(room, TRUSSES[i])
		Build.lamp(room, Vector3(TRUSSES[i], 4.9, 0.0), Color("ffd09b"), 2.25, 11.0)
	# Local amber fill on the living models (static walls are baked).
	# The small reach uses only nearby fixtures and none casts a shadow.
	for one: Array in LANTERNS:
		Build.lamp(room, Vector3(one[0], 2.75, one[1] * 5.35), Color("ffd19a"), 1.85, 5.2)
	# Props are not part of the switching wall mesh: they retain their form
	# at every distance, and collision-bearing props are created each visit.
	var props := Story.Shell.new()
	_things(room, props)
	Story.Shell.mount(room, Story.still(), props.bake(), "AcademyProps")


static func _build_shell(shell: Story.Shell, walls: Array, gap: float) -> void:
	# Behind everything, mortar: the dark between the stones.
	var dark := Color("5a4a61")
	for x in range(-22, 22, 11):
		for far in [false, true]:
			var p := shell.pile(x + 5.0, far)
			p.plane(Vector3(x, 0, -6.02), Vector3(x, HIGH, -6.02), Vector3(x + 11, HIGH, -6.02), Vector3(x + 11, 0, -6.02), dark)
			p.plane(Vector3(x + 11, 0, 6.02), Vector3(x + 11, HIGH, 6.02), Vector3(x, HIGH, 6.02), Vector3(x, 0, 6.02), dark)
			p.plane(Vector3(x, -0.012, -6), Vector3(x + 11, -0.012, -6), Vector3(x + 11, -0.012, 6), Vector3(x, -0.012, 6), Color("5a3d2e"))
	var ends := [[-22.02, -1.0], [22.02, 1.0]]
	for end: Array in ends:
		var a := Vector3(end[0], 0, -6.0 * end[1])
		var b := Vector3(end[0], 0, 6.0 * end[1])
		for far in [false, true]:
			shell.pile(end[0], far).plane(b, b + Vector3(0, HIGH, 0), a + Vector3(0, HIGH, 0), a, dark)
	# The four walls of the hall. The windows are left open in the north one.
	var panes := []
	for i in WINDOWS:
		panes.append(Rect2(22.0 - 19.0 + i * 5.4 - 1.12, 4.3, 2.24, 2.9))
	shell.wall(Vector3(-22, 0, -6), Vector3.RIGHT, Vector3.BACK, Vector2(44, HIGH), 3, panes)
	shell.wall(Vector3(-22, 0, 6), Vector3.RIGHT, Vector3.FORWARD, Vector2(44, HIGH), 17)
	shell.wall(Vector3(-22, 0, -6), Vector3.BACK, Vector3.RIGHT, Vector2(12, HIGH), 29)
	shell.wall(Vector3(22, 0, -6), Vector3.BACK, Vector3.LEFT, Vector2(12, HIGH), 41, [Rect2(4.7, 0, 2.6, 3.2)])
	for i in walls.size():
		_cross(shell, walls[i], gap, i == 1, 53 + i * 7)
	shell.boards(Vector3(-22, 0.012, -6), Vector3(22, 0.012, 6), 5)
	_lines(shell)
	_ceiling(shell)
	for far in [false, true]:
		for i in WINDOWS:
			_window(shell, far, -19.0 + i * 5.4)
			_pier(shell, far, -19.0 + i * 5.4 + 2.7, i)
		for i in TRUSSES.size():
			_truss(shell, far, TRUSSES[i], i)
		for one: Array in LANTERNS:
			_lantern(shell, far, one[0], one[1])
		for x: float in [-18.5, -15.5, -8.5, -5.5, 2.5, 8.5, 15.5, 18.5]:
			_ladder(shell, far, x)


## A wall across the hall, with a way through and a coping along the top.
static func _cross(shell: Story.Shell, x: float, gap: float, side_gap: bool, seed: int) -> void:
	var gaps := [Rect2(6.0 - gap / 2.0, 0, gap, 2.7)]
	if side_gap:
		gaps.append(Rect2(6.0 - 4.4, 0, 1.6, 2.5))
	var dark := Color("5a4a61")
	for side in [-1.0, 1.0]:
		shell.wall(Vector3(x + side * 0.3, 0, -6), Vector3.BACK, Vector3(side, 0, 0), Vector2(12, TALL), seed + int(side), gaps)
	# The core: mortar, and the dark inside each way through.
	var core := [[-6.0, -1.5, 0.0], [1.5, 6.0, 0.0], [-1.5, 1.5, 2.72]]
	if side_gap:
		core = [[-6.0, -4.4, 0.0], [-4.4, -2.8, 2.52], [-2.8, -1.5, 0.0], [1.5, 6.0, 0.0], [-1.5, 1.5, 2.72]]
	for far in [false, true]:
		for one: Array in core:
			shell.pile(x, far).block(Vector3(0.57, TALL - one[2], one[1] - one[0]), _at(x, (TALL + one[2]) / 2.0, (one[0] + one[1]) / 2.0), dark, 0.004)
	for far in [false, true]:
		_dressed(shell.pile(x, far), x, gap, side_gap, seed)


## What a cross wall is finished with.
static func _dressed(p: Story.Pile, x: float, gap: float, side_gap: bool, seed: int) -> void:
	# Dressed stones up each side of the way through, and an arch of them over it.
	var ways := [[-gap / 2.0, 2.7], [gap / 2.0, 2.7]]
	if side_gap:
		ways += [[-4.4, 2.5], [-2.8, 2.5]]
	for way: Array in ways:
		var out := -1.0 if (way[0] < 0.0 and way[0] != -2.8) else 1.0
		for i in 6:
			var tall: float = way[1] / 6.0
			p.block(Vector3(0.7, tall - 0.014, 0.3 + 0.14 * (i % 2)), _at(x, (i + 0.5) * tall, way[0] + out * (0.17 + 0.07 * (i % 2))), Story.STONES[(i * 3 + seed) % 10].lightened(0.08), 0.05, seed + i * 5 + int(way[0] * 10.0) + 60)
	for over: Array in [[0.0, gap, 2.7]] + ([[-3.6, 1.6, 2.5]] if side_gap else []):
		var count := int(over[1] / 0.42)
		if count % 2 == 0:
			count += 1
		for i in count:
			var t := (i + 0.5) / count - 0.5
			var tall := 0.4 + (0.12 if i == count / 2 else 0.0)
			p.block(Vector3(0.72, tall, over[1] / count - 0.012), Transform3D(Basis(Vector3.RIGHT, t * 0.34), Vector3(x, over[2] + tall / 2.0 + 0.05 * (1.0 - 4.0 * t * t), over[0] + t * over[1])), Story.STONES[(i * 7 + seed) % 10].lightened(0.1), 0.05, seed + i + 90, -0.08)
	# The coping: flat stones, each laid by hand.
	var z := -6.0
	var n := 0
	while z < 5.95:
		var long := lerpf(0.7, 1.25, Story.Lay.chance(seed, n, 71))
		if 6.0 - z - long < 0.5:
			long = 6.0 - z
		p.block(Vector3(0.84, 0.2, long - 0.02), _at(x, TALL + 0.09 + 0.02 * Story.Lay.chance(seed, n, 72), z + long / 2.0, 0.03 * (Story.Lay.chance(seed, n, 73) - 0.5)), Story.STONES[(n * 3 + seed) % 10].lightened(0.12), 0.055, seed + n + 120)
		z += long
		n += 1


## A line painted on the boards from `a` to `b`, and rings.
static func _lines(shell: Story.Shell) -> void:
	var white := Color("d8d0c0")
	var red := Color("b3304c")
	for z in [-4.6, 4.6]:
		for x in range(-21, 21, 2):
			for far in [false, true]:
				shell.pile(x + 1.0, far).plane(Vector3(x, 0.021, z - 0.05), Vector3(x + 2.0, 0.021, z - 0.05), Vector3(x + 2.0, 0.021, z + 0.05), Vector3(x, 0.021, z + 0.05), white)
	for x in [-17.0, -7.0, 5.0]:
		for i in 40:
			var a := TAU * i / 40.0
			var b := TAU * (i + 1) / 40.0
			var way := [Vector3(cos(a), 0, sin(a)), Vector3(cos(b), 0, sin(b))]
			var mid := Vector3(x, 0.022, 0.2)
			for far in [false, true]:
				shell.pile(x, far).plane(mid + way[0] * 1.75, mid + way[0] * 1.85, mid + way[1] * 1.85, mid + way[1] * 1.75, red)


static func _ceiling(shell: Story.Shell) -> void:
	for x in range(-22, 22, 11):
		for far in [false, true]:
			shell.pile(x + 5.0, far).plane(Vector3(x, HIGH + 0.03, 6), Vector3(x + 11, HIGH + 0.03, 6), Vector3(x + 11, HIGH + 0.03, -6), Vector3(x, HIGH + 0.03, -6), Color("35262a"))
	for i in range(-10, 10):
		for row in 12:
			var x := i * 2.2
			var z := -6.0 + row
			var y := HIGH - 0.03 * Story.Lay.chance(i + 20, row, 81)
			var colour: Color = Story.TIMBER.darkened(0.3 + 0.12 * Story.Lay.chance(i + 20, row, 82))
			for far in [false, true]:
				shell.pile(x + 1.0, far).plane(Vector3(x, y, z + 0.985), Vector3(x + 2.2, y, z + 0.985), Vector3(x + 2.2, y, z + 0.015), Vector3(x, y, z + 0.015), colour)


## A window with a round top: panes that glow, bars, and stones round it.
static func _window(shell: Story.Shell, far: bool, x: float) -> void:
	var p := shell.pile(x, far)
	var z := -5.97
	var wide := 0.86
	var low := 4.55
	var spring := 6.15
	var rim := [Vector2(-wide, low), Vector2(wide, low)]
	for i in 9:
		var a := PI * i / 8.0
		rim.append(Vector2(cos(a) * wide, spring + sin(a) * wide * 0.85))
	for i in range(1, rim.size() - 1):
		var one: Vector2 = rim[0]
		var two: Vector2 = rim[i]
		var three: Vector2 = rim[i + 1]
		var s := p.points.size()
		for v: Vector2 in [one, two, three]:
			var t := clampf((v.y - low) / 2.3, 0.0, 1.0)
			p.points.append(Vector3(x + v.x, v.y, z + 0.03))
			p.normals.append(Vector3.BACK)
			p.colours.append(Color("8f8fd0").lerp(Color("cfc6f2"), t) * Color(1, 1, 1, 0.0) + Color(0, 0, 0, 0.35))
		p.indices.append_array(PackedInt32Array([s, s + 2, s + 1]))
	var lead := Color("51465e")
	for bar in [-0.3, 0.3]:
		p.block(Vector3(0.07, 2.25, 0.08), _at(x + bar, 5.65, z + 0.07), lead, 0.018, 3)
	for bar in [5.1, 5.7, 6.25]:
		p.block(Vector3(wide * 2.0, 0.07, 0.08), _at(x, bar, z + 0.075), lead, 0.018, 5)
	# The stones round it, and a deep sill.
	for side in [-1.0, 1.0]:
		for i in 4:
			p.block(Vector3(0.3 + 0.08 * (i % 2), 0.39, 0.3), _at(x + side * (wide + 0.13), low + 0.2 + i * 0.4, z + 0.13), Story.STONES[(i * 3 + int(x + 30)) % 10].lightened(0.14), 0.045, i + int(x * 7.0) + 300)
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		p.block(Vector3(0.32, 0.42, 0.3), Transform3D(Basis(Vector3.BACK, a - PI / 2.0), Vector3(x + cos(a) * (wide + 0.15), spring + 0.02 + sin(a) * (wide * 0.85 + 0.17), z + 0.13)), Story.STONES[(i * 7 + int(x + 30)) % 10].lightened(0.14), 0.045, i + int(x * 5.0) + 340)
	p.block(Vector3(2.35, 0.2, 0.5), _at(x, low - 0.08, z + 0.2), Story.STONES[2].lightened(0.16), 0.05, int(x) + 380)


## A stone pier between two windows, as wide as the one it stands for.
static func _pier(shell: Story.Shell, far: bool, x: float, seed: int) -> void:
	if x > 21.0:
		return
	var p := shell.pile(x, far)
	var y := 0.0
	var n := 0
	while y < 4.3:
		var tall := lerpf(0.42, 0.62, Story.Lay.chance(seed, n, 91))
		p.block(Vector3(0.66 + 0.06 * (n % 2), tall - 0.015, 0.42), _at(x, y + tall / 2.0, -5.79), Story.STONES[(n * 3 + seed) % 10].lightened(0.04), 0.06, seed * 40 + n + 400)
		y += tall
		n += 1
	p.block(Vector3(0.86, 0.2, 0.56), _at(x, y + 0.1, -5.74), Story.STONES[4].lightened(0.14), 0.05, seed + 460)


## A frame of the roof: posts on brackets, a beam, and curved braces.
static func _truss(shell: Story.Shell, far: bool, x: float, seed: int) -> void:
	var p := shell.pile(x, far)
	var wood: Color = Story.TIMBER
	p.timber([Vector3(x, 7.0, -6.0), Vector3(x + 0.03, 7.04, -3.0), Vector3(x, 7.1, 0.0), Vector3(x - 0.03, 7.05, 3.0), Vector3(x, 7.0, 6.0)], 0.36, 0.42, Vector3.RIGHT, wood, seed + 1)
	for side in [-1.0, 1.0]:
		p.timber([Vector3(x, 7.1, side * 5.9), Vector3(x, 7.75, side * 3.0), Vector3(x, 8.3, 0.0)], 0.28, 0.32, Vector3.RIGHT, wood.darkened(0.1), seed + 3)
		p.timber([Vector3(x, 4.3, side * 5.76), Vector3(x + 0.02, 5.7, side * 5.74), Vector3(x, 7.0, side * 5.76)], 0.36, 0.36, Vector3.RIGHT, wood, seed + 5)
		var curve := []
		for i in 7:
			var a := PI / 2.0 * i / 6.0
			curve.append(Vector3(x, 4.75 + sin(a) * 2.15, side * (5.55 - (1.0 - cos(a)) * 2.7)))
		p.timber(curve, 0.26, 0.3, Vector3.RIGHT, wood.lightened(0.05), seed + 7)
		p.block(Vector3(0.52, 0.3, 0.5), _at(x, 4.2, side * 5.75), wood.lightened(0.08), 0.05, seed + 9)
		p.block(Vector3(0.44, 0.12, 0.44), _at(x, 6.2, side * 5.74), Story.BRASS.darkened(0.15), 0.02)
	p.timber([Vector3(x, 7.1, 0.0), Vector3(x, 8.3, 0.0)], 0.26, 0.26, Vector3.RIGHT, wood, seed + 11)


## A lamp on a chain: a teal shade with brass on top. It is one thing on
## its own, so the camera can put it out of its way.
static func _lamp(room: Node3D, x: float) -> void:
	var p := Story.Pile.new()
	p.settled = true
	p.turned([[0.018, 5.66, Story.IRON], [0.018, 6.95, Story.IRON]], _at(x, 0, 0), 6)
	var shade := Story.TEAL.lightened(0.12)
	p.turned([[0.46, 5.26, shade], [0.47, 5.3, shade], [0.4, 5.42, shade], [0.22, 5.54, shade], [0.1, 5.58, Story.BRASS], [0.11, 5.64, Story.BRASS], [0.06, 5.72, Story.BRASS], [0.02, 5.74, Story.BRASS]], _at(x, 0, 0), 16)
	# The inside of the shade is lit.
	p.turned([[0.1, 5.5, Color(1.0, 0.85, 0.6, 0.45)], [0.44, 5.27, Color(1.0, 0.85, 0.6, 0.45)]], _at(x, 0, 0), 16)
	p.turned([[0.0, 5.08, BULB], [0.09, 5.12, BULB], [0.13, 5.21, BULB], [0.1, 5.31, BULB], [0.05, 5.38, BULB]], _at(x, 0, 0), 10)
	Story.put(room, p)


## A brass lantern on a bracket.
static func _lantern(shell: Story.Shell, far: bool, x: float, side: int) -> void:
	var p := shell.pile(x, far)
	var wall := side * 5.95
	var out := -side
	p.block(Vector3(0.2, 0.52, 0.08), _at(x, 3.05, wall + out * 0.05), Story.BRASS.darkened(0.1), 0.025, 7)
	var arm := []
	for i in 6:
		var a := PI * i / 5.0
		arm.append(Vector3(x, 3.1 + sin(a) * 0.2, wall + out * (0.1 + (1.0 - cos(a)) * 0.17)))
	p.timber(arm, 0.05, 0.05, Vector3.RIGHT, Story.BRASS, 3)
	var at := _at(x, 0, wall + out * 0.44)
	var brass: Color = Story.BRASS
	p.turned([[0.02, 3.12, brass], [0.05, 3.06, brass], [0.17, 2.98, brass], [0.18, 2.95, brass]].map(func(r: Array) -> Array: return r), at, 8)
	p.turned([[0.04, 2.5, brass], [0.13, 2.53, brass], [0.15, 2.58, brass], [0.14, 2.6, brass]], at, 8)
	p.turned([[0.115, 2.6, Color(1.0, 0.84, 0.5, 0.0)], [0.14, 2.95, Color(1.0, 0.92, 0.66, 0.0)]], at, 8)
	for i in 6:
		var a := TAU * i / 6.0
		p.timber([at * Vector3(cos(a) * 0.13, 2.59, sin(a) * 0.13), at * Vector3(cos(a) * 0.155, 2.96, sin(a) * 0.155)], 0.026, 0.026, Vector3(-sin(a), 0, cos(a)), brass.darkened(0.1))


## The ladders every old gym has along one side.
static func _ladder(shell: Story.Shell, far: bool, x: float) -> void:
	var p := shell.pile(x, far)
	var wood: Color = Story.TIMBER.lightened(0.16)
	for side in [-0.75, 0.75]:
		p.timber([Vector3(x + side, 0.02, 5.8), Vector3(x + side * 0.985, 1.7, 5.83), Vector3(x + side * 0.96, 3.3, 5.86)], 0.13, 0.11, Vector3.RIGHT, wood, int(x * 3.0 + side) + 70)
	for i in 10:
		var tip := 0.02 * (Story.Lay.chance(int(x * 3.0), i, 95) - 0.5)
		p.timber([Vector3(x - 0.76, 0.35 + i * 0.31 + tip, 5.82), Vector3(x + 0.76, 0.35 + i * 0.31 - tip, 5.82)], 0.075, 0.06, Vector3.BACK, wood.darkened(0.06), i + 80)


## A bench, 2.4 m long, as solid as the one it stands for.
static func _bench(room: Node3D, shell: Story.Shell, at: Vector3, turn: float) -> void:
	var here := Transform3D(Basis(Vector3.UP, turn), at)
	var holder := Node3D.new()
	holder.transform = here
	room.add_child(holder)
	Look.solid(holder, Vector3(2.4, 0.44, 0.4), Vector3(0, 0.22, 0))
	var p := shell.pile(at.x)
	for i in 3:
		p.block(Vector3(2.4, 0.07, 0.125), here * _at(0, 0.41, (i - 1) * 0.135), Story.TIMBER.lightened(0.14 + 0.05 * (i % 2)), 0.02, i + int(at.x) + 500)
	for side in [-1.0, 1.0]:
		p.block(Vector3(0.12, 0.38, 0.36), here * _at(side * 0.95, 0.19, 0), Story.TIMBER, 0.03, int(side) + 520, 0.12)


static func _things(room: Node3D, shell: Story.Shell) -> void:
	# Climbing ropes, tied off, and one that has come loose. Each can be put
	# out of the camera's way.
	for at: Vector3 in [Vector3(-16.4, 0, -4.8), Vector3(-15.6, 0, -4.9), Vector3(6.0, 0, -5.1), Vector3(15.0, 0, -5.0)]:
		var loose := at.x > 5.0 and at.x < 7.0
		var foot := 1.8 if loose else 0.62
		var p := Story.Pile.new()
		p.settled = true
		var rope := Color("cfb185")
		var line := []
		for i in 7:
			var t := i / 6.0
			line.append(at + Vector3(sin(t * 5.0) * 0.03, lerpf(foot, 7.0, t), sin(t * 3.0 + 1.0) * (0.12 if loose else 0.04)))
		p.timber(line, 0.075, 0.075, Vector3.RIGHT, rope, int(at.x) + 90)
		p.turned([[0.0, foot - 0.16, rope], [0.075, foot - 0.12, rope], [0.085, foot - 0.02, rope], [0.03, foot + 0.05, rope]], _at(at.x, 0, line[0].z), 8)
		Story.put(room, p)
	_bench(room, shell, Vector3(-19.0, 0, -5.2), 0.02)
	_bench(room, shell, Vector3(-9.0, 0, 5.1), -0.03)
	_bench(room, shell, Vector3(16.5, 0, -5.2), 0.04)
	# Mats, a vaulting horse nobody has moved in years, and a scoreboard.
	var mats := shell.pile(-19.6)
	mats.block(Vector3(2.0, 0.12, 1.2), _at(-19.6, 0.075, 4.6, 0.07), Color("5a7fa3"), 0.045, 61)
	mats.block(Vector3(2.0, 0.12, 1.2), _at(-19.5, 0.19, 4.65, -0.05), Color("a8405c"), 0.045, 62)
	Look.solid(room, Vector3(1.6, 1.1, 0.5), Vector3(-3.6, 0.55, 4.7))
	var horse := shell.pile(-3.6)
	horse.block(Vector3(1.6, 0.36, 0.48), _at(-3.6, 0.92, 4.7), Color("a8643f"), 0.12, 63)
	for x in [-0.45, 0.45]:
		horse.block(Vector3(0.09, 0.38, 0.5), _at(-3.6 + x, 0.92, 4.7), Color("7a4530"), 0.03)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			horse.timber([Vector3(-3.6 + x * 0.7, 0.0, 4.7 + z * 0.22), Vector3(-3.6 + x * 0.58, 0.78, 4.7 + z * 0.14)], 0.1, 0.1, Vector3.RIGHT, Story.TIMBER, 64)
	var board := shell.pile(5.0)
	board.block(Vector3(2.5, 1.2, 0.12), Transform3D(Basis(Vector3.BACK, -0.014), Vector3(5.0, 5.4, 5.88)), Story.TIMBER.darkened(0.1), 0.04, 65)
	board.block(Vector3(2.24, 0.94, 0.06), Transform3D(Basis(Vector3.BACK, -0.014), Vector3(5.0, 5.4, 5.81)), Color("3a3348"), 0.02)
	for i in 2:
		board.block(Vector3(0.7, 0.7, 0.05), Transform3D(Basis(Vector3.BACK, 0.035 - 0.07 * i), Vector3(4.3 + i * 1.4, 5.4, 5.76)), Color("e6dcc8"), 0.02, 66 + i)
	# Somebody's trunk, up on the wall where nobody can reach it.
	var trunk := shell.pile(12.0)
	var up := _at(12.0, TALL + 0.2, -3.9, PI / 2.0 + 0.06)
	trunk.block(Vector3(1.1, 0.42, 0.6), up * _at(0, 0.21, 0), Story.TEAL, 0.04, 67)
	trunk.block(Vector3(1.13, 0.2, 0.63), up * _at(0, 0.5, 0), Story.TEAL.lightened(0.1), 0.08, 68)
	for x in [-0.36, 0.36]:
		trunk.block(Vector3(0.09, 0.62, 0.66), up * _at(x, 0.3, 0), Story.BRASS.darkened(0.2), 0.02)
	# The mat of the ring, with a hem.
	var ring := shell.pile(17.0)
	ring.block(Vector3(7.0, 0.05, 8.6), _at(17.0, 0.03, 0), Color("4d5b78"), 0.02)
	for z in [-1.0, 1.0]:
		ring.plane(Vector3(13.7, 0.057, z * 4.0 - 0.06), Vector3(20.3, 0.057, z * 4.0 - 0.06), Vector3(20.3, 0.057, z * 4.0 + 0.06), Vector3(13.7, 0.057, z * 4.0 + 0.06), Color("d8d0c0"))
