extends RefCounted
## The drill droids as they look in a storybook room: a round-bellied
## warden, a small teapot of a chaser and a big slow kettle of a hauler.
## Each is the same height, reach and width as it is everywhere else, moves
## on the same five bones and wears its temper on the same band. Only the
## shapes are different.

const Look := preload("res://layers/kinesis-kit/look.gd")
const Body := preload("res://layers/kinesis-kit/body.gd")

const SHELL := Color("87766f")
const DARK := Color("3c3540")
const FACE := Color("26202a")
const BRASS := Color("b98b48")


## A round lump: `radius` each way, soft all over.
static func egg(body: Body, radius: Vector3, at: Vector3, colour: Color, on: Dictionary, sides := 10, rows := 5, turn := Vector3.ZERO) -> void:
	var cuts := []
	for i in rows + 1:
		var a := -PI / 2.0 + PI * i / rows
		cuts.append([sin(a) * radius.y, maxf(cos(a), 0.02) * radius.x, maxf(cos(a), 0.02) * radius.z, colour, on])
	body.loft(cuts, Body.ring(sides), Body._placed(at, turn))


## A belly on a lathe. `rows` are [height, radius, colour] and may add a
## dictionary of paint for the band above.
static func belly(body: Body, rows: Array, on: Dictionary, sides := 16, deep := 1.0) -> void:
	var cuts := []
	for row: Array in rows:
		var cut := [row[0], row[1], row[1] * deep, row[2], on, 0.0, 0.0]
		if row.size() > 3:
			cut.append(row[3])
		cuts.append(cut)
	body.loft(cuts, Body.ring(sides + 2 if sides >= 14 else sides))


static func wheel(body: Body, at: Vector3, radius: float, wide: float, on: Dictionary) -> void:
	var axle := Transform3D(Basis(Vector3.BACK, PI / 2.0), at)
	body.facets([[-wide, radius * 0.8, radius * 0.8, DARK, on], [-wide * 0.6, radius, radius, DARK, on], [wide * 0.6, radius, radius, DARK, on], [wide, radius * 0.8, radius * 0.8, DARK, on]], Body.ring(12), axle)
	body.facets([[-wide * 1.15, radius * 0.4, radius * 0.4, BRASS, on], [wide * 1.15, radius * 0.4, radius * 0.4, BRASS, on]], Body.ring(8), axle)


## The dark plate two eyes look out of, `out` in front of the head's axis.
static func face(body: Body, at: Vector3, wide: float, tall: float, deep: float, on: Dictionary) -> void:
	egg(body, Vector3(wide * 1.1, tall * 1.14, deep), at + Vector3(0, 0, 0.012), BRASS.darkened(0.12), on, 16, 6)
	egg(body, Vector3(wide, tall, deep * 1.12), at, FACE, on, 16, 6)


static func rivets(body: Body, count: int, radius: float, y: float, on: Dictionary, size := 0.018) -> void:
	for i in count:
		var a := TAU * (i + 0.5) / count
		egg(body, Vector3.ONE * size, Vector3(cos(a) * radius, y, sin(a) * radius), BRASS.lightened(0.15), on, 5, 2)


static func arm(body: Body, x: float, side: float, shoulder: float, low: float, fat: float, colour: Color, on: Dictionary) -> void:
	egg(body, Vector3(fat * 1.25, fat * 1.3, fat * 1.35), Vector3(x, shoulder, 0), colour, on, 10, 5)
	var hand := low + fat * 0.9
	var mid := (shoulder + hand) / 2.0
	var out := x + fat * 0.35 * side
	body.facets([[hand, fat * 0.8, fat * 0.8, colour, on, 0.0, out], [mid - 0.02, fat * 0.92, fat * 0.95, colour, on, 0.0, out], [shoulder - fat * 0.5, fat * 0.8, fat * 0.8, colour, on, 0.0, x]], Body.ring(10))
	body.facets([[hand + fat * 0.1, fat * 0.92, fat * 0.92, BRASS, on, 0.0, out], [hand + fat * 0.42, fat * 0.96, fat * 0.96, BRASS, on, 0.0, out]], Body.ring(10))
	# A mitten: a fist and a thumb, for shoving and not for gripping.
	egg(body, Vector3(fat * 0.95, fat * 0.95, fat * 1.05), Vector3(out, low + fat * 0.7, 0), DARK, on, 10, 4)
	egg(body, Vector3(fat * 0.4, fat * 0.5, fat * 0.4), Vector3(out - fat * 0.7 * side, low + fat * 0.9, -fat * 0.5), DARK, on, 6, 3)


## Builds the mesh for `size` into `body`. `bones` are base, torso, head,
## arm_a and arm_b. Returns where its eyes go, as [where, radius] on the
## head, in the droid's own space.
static func build(body: Body, size: String, temper: String, colour: Color, band: Color, tall: float, wide: float, reach: float, shoulder: float, bones: Array) -> Array:
	var base := {bones[0]: 1.0}
	var torso := {bones[1]: 1.0}
	var head := {bones[2]: 1.0}
	var arms := [{bones[3]: 1.0}, {bones[4]: 1.0}]
	var shell := SHELL.lerp(colour, 0.17)
	# Shape and light give the shell its tone, not abrupt painted bands.
	var pale := shell
	body.weave = 0.0
	match size:
		"small":
			# A squat teapot on four castors with a dome for a head.
			for i in 4:
				var a := TAU * i / 4.0 + PI / 4.0
				wheel(body, Vector3(cos(a) * wide * 0.66, 0.075, sin(a) * wide * 0.62), 0.075, 0.032, base)
			belly(body, [[0.07, wide * 0.5, DARK], [0.12, wide * 0.8, DARK], [0.2, wide * 0.99, DARK], [0.25, wide * 1.03, DARK]], base, 16)
			belly(body, [[0.24, wide * 1.04, band], [0.255, wide * 1.09, band], [0.32, wide * 1.08, band], [0.335, wide * 1.03, band]], torso, 16)
			belly(body, [[0.33, wide * 1.0, shell], [0.4, wide * 0.94, shell], [0.45, wide * 0.84, pale], [0.47, wide * 0.8, pale]], torso, 16)
			belly(body, [[0.45, wide * 0.78, shell], [0.52, wide * 0.76, shell], [0.6, wide * 0.66, pale], [0.66, wide * 0.46, pale], [0.69, wide * 0.22, pale]], head, 16)
			belly(body, [[0.675, wide * 0.3, BRASS], [0.69, wide * 0.31, BRASS], [0.705, wide * 0.2, BRASS], [0.72, 0.02, BRASS]], head, 10)
			face(body, Vector3(0, 0.535, -wide * 0.56), 0.15, 0.085, wide * 0.24, head)
			# An aerial with a bead on it.
			body.facets([[0.7, 0.012, 0.012, BRASS, head], [tall - 0.02, 0.009, 0.009, BRASS, head, 0.0, 0.012]], Body.ring(6))
			egg(body, Vector3.ONE * 0.036, Vector3(0.012, tall + 0.005, 0), Color("f0cf7c") if temper != "patrol" else band.lightened(0.35), head, 8, 4)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				arm(body, reach * side * 1.12, side, shoulder - 0.08, 0.16, 0.052, shell, arms[i])
			# A lunchbox of a pack, off to one side.
			body.slab(Vector3(0.16, 0.12, 0.08), Vector3(0.06, 0.42, wide * 0.92), BRASS.darkened(0.25), torso, Vector3(-12, 8, 0))
			if temper == "patrol":
				# The sweeper wears a skirt of bristles.
				for i in 14:
					var a := TAU * i / 14.0
					body.facets([[0.012, 0.05, 0.03, Color("c9a873"), base], [0.12, 0.034, 0.022, Color("a5845a"), base]], Body.ring(4), Transform3D(Basis(Vector3.UP, PI / 2.0 - a), Vector3(cos(a) * wide * 0.98, 0, sin(a) * wide * 0.98)))
			return [Vector3(0, 0.54, -wide * 0.56 - wide * 0.24 * 1.0), Vector3(0.029, 0.044, 0.015), 0.055]
		"large":
			# A kettle big enough to cook in, on a pair of fat rollers.
			for side in [-1.0, 1.0]:
				for z in [-0.42, 0.0, 0.42]:
					wheel(body, Vector3(side * 0.52, 0.2, z), 0.2, 0.15, base)
				body.slab(Vector3(0.34, 0.2, 1.3), Vector3(side * 0.52, 0.42, 0), DARK.lightened(0.12), base)
			body.slab(Vector3(0.9, 0.24, 1.0), Vector3(0, 0.42, 0), DARK, base)
			belly(body, [[0.5, 0.42, DARK], [0.56, 0.6, DARK], [0.66, 0.68, DARK]], torso, 18)
			belly(body, [[0.62, 0.66, shell], [0.8, wide * 0.94, shell], [1.02, wide * 1.0, shell], [1.06, wide * 1.0, shell]], torso, 18, 0.96)
			belly(body, [[1.04, wide * 1.0, band], [1.06, wide * 1.035, band], [1.2, wide * 1.035, band], [1.22, wide * 1.0, band]], torso, 18, 0.96)
			belly(body, [[1.2, wide * 1.0, shell], [1.45, wide * 0.96, pale], [1.64, wide * 0.85, pale], [1.7, wide * 0.78, pale]], torso, 18, 0.96)
			belly(body, [[1.66, wide * 0.8, BRASS], [1.68, wide * 0.84, BRASS], [1.77, wide * 0.82, BRASS], [1.79, wide * 0.76, BRASS]], torso, 18, 0.96)
			rivets(body, 12, wide * 0.83, 1.725, torso, 0.026)
			belly(body, [[1.76, wide * 0.74, shell], [1.95, wide * 0.7, pale], [2.1, wide * 0.58, pale], [2.2, wide * 0.42, pale], [2.24, wide * 0.3, pale]], head, 16)
			belly(body, [[2.2, wide * 0.44, BRASS], [2.22, wide * 0.47, BRASS], [2.27, wide * 0.36, BRASS], [2.3, wide * 0.1, BRASS]], head, 14)
			# The handle of the lid.
			for i in 5:
				var a := PI * (i + 0.5) / 5.0
				body.slab(Vector3(0.085, 0.05, 0.06), Vector3(cos(a) * 0.14, 2.29 + sin(a) * 0.13, 0), BRASS, head, Vector3(0, 0, rad_to_deg(a) + 90.0))
			face(body, Vector3(0, 1.94, -wide * 0.52), 0.33, 0.13, wide * 0.24, head)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				arm(body, reach * side * 1.02, side, shoulder - 0.3, 0.62, 0.155, shell, arms[i])
			# Vents across its front, and a spout.
			for i in 3:
				body.slab(Vector3(0.42 - 0.04 * i, 0.035, 0.05), Vector3(0, 0.78 + i * 0.075, -wide * (0.9 + 0.022 * i)), FACE, torso)
			body.facets([[0.0, 0.1, 0.1, shell, torso], [0.2, 0.07, 0.07, shell, torso], [0.26, 0.09, 0.09, BRASS, torso], [0.3, 0.09, 0.09, BRASS, torso]], Body.ring(10), Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(0, 1.36, wide * 0.84)))
			return [Vector3(0, 1.95, -wide * 0.52 - wide * 0.24), Vector3(0.050, 0.077, 0.025), 0.13]
		_:
			# The warden: an egg in a brass collar, with a shield on its chest.
			for side in [-1.0, 1.0]:
				wheel(body, Vector3(side * wide * 0.5, 0.12, 0.02), 0.12, 0.05, base)
			wheel(body, Vector3(0, 0.08, -wide * 0.52), 0.08, 0.04, base)
			belly(body, [[0.12, wide * 0.4, DARK], [0.17, wide * 0.64, DARK], [0.24, wide * 0.78, DARK]], base, 16)
			belly(body, [[0.2, wide * 0.72, shell], [0.3, wide * 0.9, shell], [0.42, wide * 1.02, shell], [0.44, wide * 1.03, shell]], torso, 18)
			belly(body, [[0.43, wide * 1.03, band], [0.44, wide * 1.06, band], [0.48, wide * 1.07, band], [0.49, wide * 1.05, shell], [0.52, wide * 1.06, band], [0.53, wide * 1.085, band], [0.57, wide * 1.085, band], [0.58, wide * 1.06, band]], torso, 18)
			belly(body, [[0.57, wide * 1.06, shell], [0.74, wide * 1.07, shell], [0.92, wide * 1.02, pale], [1.06, wide * 0.93, pale], [1.1, wide * 0.9, pale]], torso, 18)
			belly(body, [[1.05, wide * 0.93, BRASS], [1.065, wide * 0.985, BRASS], [1.15, wide * 0.95, BRASS], [1.165, wide * 0.88, BRASS]], torso, 18)
			rivets(body, 12, wide * 0.965, 1.108, torso)
			belly(body, [[1.13, wide * 0.86, shell], [1.26, wide * 0.84, shell], [1.38, wide * 0.74, pale], [1.48, wide * 0.56, pale], [1.52, wide * 0.46, pale]], head, 18)
			belly(body, [[1.49, wide * 0.55, BRASS], [1.505, wide * 0.58, BRASS], [1.54, wide * 0.5, BRASS], [1.58, wide * 0.24, BRASS], [1.6, wide * 0.1, BRASS]], head, 14)
			egg(body, Vector3(0.05, 0.05, 0.05), Vector3(0, tall - 0.085, 0), BRASS, head, 10, 5)
			face(body, Vector3(0, 1.29, -wide * 0.6), 0.235, 0.125, wide * 0.3, head)
			# The shield: a brass plate that comes to a point.
			body.sculpt([[-0.012, [Vector2(-0.075, -0.09), Vector2(0.075, -0.09), Vector2(0.075, 0.03), Vector2(0.0, 0.105), Vector2(-0.075, 0.03)], BRASS, torso], [0.014, [Vector2(-0.066, -0.08), Vector2(0.066, -0.08), Vector2(0.066, 0.026), Vector2(0.0, 0.092), Vector2(-0.066, 0.026)], BRASS, torso]], Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 - 0.14), Vector3(0, 0.86, -wide * 1.05)))
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				arm(body, reach * side * 1.03, side, shoulder - 0.28, 0.42, 0.1, shell, arms[i])
			return [Vector3(0, 1.3, -wide * 0.6 - wide * 0.3), Vector3(0.035, 0.066, 0.020), 0.081]
