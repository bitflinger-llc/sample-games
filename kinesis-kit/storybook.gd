extends RefCounted
## The storybook miniature look: a room built from chunky shapes with soft
## corners, no two of them quite alike, as if cut and painted by hand for a
## model. The irregularity is in the shapes. Nothing is bent by a texture.
##
## It is made to be cheap on a phone. Everything in a room that never moves
## is gathered into a few meshes, one for each stretch of the room, with
## colour, lamplight and the dark of corners worked out once and stored at
## the corners of each plane (`settle`). Only what moves is lit as it is
## drawn, and only what moves throws a shadow.
##
## What stops a student, a crate or the camera is never made here: the
## simple boxes a room has always had stay as they are.

## How much of the picture's own light a wall keeps before any lamp.
const Sculpted := preload("res://layers/kinesis-kit/sculpted.gd")

const DIM := Color(0.33, 0.265, 0.37)
## Furthest a stone stands out of the plane that stops a student.
const PROUD := 0.05
## How long a stretch of room is drawn in one go, in metres.
const STRETCH := 8.0
## Beyond this many metres a stretch is drawn with simpler stones.
const FAR := 16.0

## True while a room is being put together: shapes wait to be gathered.
static var gathering := false
## Where a room puts what never moves. `settle` places it.
static var shell: Shell

static var _still: ShaderMaterial
static var _moving: ShaderMaterial

const STILL := """
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Colour and light were settled when the room was made. Only the daylight
// is added here, so that what moves can throw a shadow.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 laid;
void vertex() {
	vec3 n = abs(NORMAL);
	laid = n.y > 0.6 ? VERTEX.xz * vec2(0.34, 3.20) : (n.x > n.z ? VERTEX.zy : VERTEX.xy) * 0.65;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float g = 0.94 + 0.12 * texture(grain, laid).r;
	float glow = 1.0 - COLOR.a;
	ALBEDO = c * g * (1.0 - glow);
	EMISSION = c * mix(g * 0.67, 1.24, glow);
	ROUGHNESS = 1.0;
}
void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT) * 0.85 + 0.15, 0.0, 1.0) * 0.73 * ATTENUATION * LIGHT_COLOR / PI;
}
"""

const MOVING := """
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 laid;
void vertex() {
	vec3 n = abs(NORMAL);
	// The crate grain follows each plank, with no warped normals.
	laid = n.y > 0.6 ? VERTEX.xz * vec2(0.55, 3.0) : (n.x > n.z ? VERTEX.zy : VERTEX.xy) * vec2(0.55, 2.8);
}
void fragment() {
	vec3 c = COLOR.rgb;
	float g = 0.94 + 0.12 * texture(grain, laid).r;
	ALBEDO = c * g;
	EMISSION = c * (1.0 - COLOR.a);
	ROUGHNESS = 1.0;
}
void light() {
	float lit = clamp(dot(NORMAL, LIGHT) * 0.7 + 0.3, 0.0, 1.0);
	DIFFUSE_LIGHT += lit * lit * 0.4 * ATTENUATION * LIGHT_COLOR / PI;
}
"""


## Chance that repeats, and the lamplight of the room being made.
class Lay:
	## What lights the room being made: [where, colour, strength, reach].
	static var lights: Array = []
	## Walls across the room that lamplight doesn't pass: their x.
	static var walls: Array = []
	## The room's own floor, walls and ceiling, as `Build.shell` asked for
	## them: low, high, floor, wall, roof. Empty when there is none.
	static var room := {}
	## Windows and doors in those walls: [centre, width, height].
	static var openings: Array = []
	## True when the room draws its own walls, as the drill hall does.
	static var dressed := false
	## Inside of the walls, for the dark in the corners by the floor.
	static var bounds := AABB(Vector3(-22, 0, -6), Vector3(44, 8.4, 12))

	## A number from 0 to 1 that is always the same for the same three.
	static func chance(a: int, b: int, c := 0) -> float:
		return float(posmod(hash(Vector3i(a, b, c)), 10007)) / 10006.0

	## The lights that can reach a two-metre slice of the room, found once.
	static var _slices := {}

	static func _near(x: float) -> Array:
		var key := floori(x / 2.0)
		if not _slices.has(key):
			_slices[key] = lights.filter(func(one: Array) -> bool: return absf(one[0].x - key * 2.0 - 1.0) < one[3] + 1.0)
		return _slices[key]

	static func start() -> void:
		lights = []
		walls = []
		room = {}
		openings = []
		dressed = false
		bounds = AABB(Vector3(-22, 0, -6), Vector3(44, 8.4, 12))
		_slices = {}

	## Lamplight and dimness at `p` on a plane facing `n`.
	static func lit(p: Vector3, n: Vector3) -> Color:
		var up := 0.86 + 0.14 * n.y
		# Corners by the floor hold the dark.
		var low := lerpf(0.63, 1.0, smoothstep(0.0, 0.95, p.y)) if absf(n.y) < 0.6 else 1.0
		# Baked contact shade at the floor beside the masonry, not a moving shadow.
		if n.y > 0.7 and p.y < bounds.position.y + 0.08:
			var edge := maxf(0.0, minf(minf(p.z - bounds.position.z, bounds.end.z - p.z), minf(p.x - bounds.position.x, bounds.end.x - p.x)))
			# Contact shading where the bay walls meet the planks. Keep the
			# archway clear so the path remains visually legible.
			if absf(p.z) > 1.6:
				for wall: float in walls:
					edge = minf(edge, maxf(0.0, absf(p.x - wall) - 0.30))
			low *= lerpf(0.49, 1.0, smoothstep(0.0, 0.82, edge))
		var out := DIM * (up * low)
		for one: Array in _near(p.x):
			var to: Vector3 = one[0] - p
			var far := to.length()
			var reach: float = one[3]
			if far >= reach:
				continue
			var shut := false
			for x: float in walls:
				shut = shut or (p.x - x) * (one[0].x - x) < -0.2
			var fall := 1.0 - far / reach
			var strength: float = one[2] * fall * fall * clampf(n.dot(to) / maxf(far, 0.01) * 0.75 + 0.25, 0.0, 1.0)
			if shut:
				strength *= 0.25 if p.y > 4.0 else 0.06
			out += (one[1] as Color) * strength
		return out

## Shapes gathered into one mesh.
class Pile:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	## Whether light is settled into the colours as shapes are added.
	var settled := false
	## Seen only from far off: square edges, and fewer sides on what is round.
	var plain := false

	func _shade(colour: Color, p: Vector3, n: Vector3) -> Color:
		if not settled or colour.a < 0.99:
			return colour
		var light: Color = Lay.lit(p, n)
		# Colour is stored as it is seen, so light goes in by its square root.
		return Color(minf(colour.r * sqrt(light.r), 1.0), minf(colour.g * sqrt(light.g), 1.0), minf(colour.b * sqrt(light.b), 1.0), 1.0)

	func empty() -> bool:
		return points.is_empty()

	## A flat four-cornered plane, corners in order round it.
	func plane(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
		var n := (c - a).cross(b - a).normalized()
		var s := points.size()
		for p in [a, b, c, d]:
			points.append(p)
			normals.append(n)
			colours.append(_shade(colour, p, n))
		indices.append_array(PackedInt32Array([s, s + 1, s + 2, s, s + 2, s + 3]))

	## A block with its edges cut off. Light runs smoothly over the cut, so
	## it looks worn round. `key` knocks it out of true; `narrow` is how
	## much smaller its top is.
	func block(size: Vector3, at: Transform3D, colour: Color, bevel := 0.03, key := 0, narrow := 0.0) -> void:
		var h := size / 2.0
		bevel = minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.6)
		var corners := []
		for i in 8:
			var way := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
			var p := way * h
			if narrow != 0.0 and way.y > 0.0:
				p.x *= 1.0 - narrow
				p.z *= 1.0 - narrow
			if key != 0:
				var off := Vector3(Lay.chance(key, i, 1) - 0.5, Lay.chance(key, i, 2) - 0.5, Lay.chance(key, i, 3) - 0.5)
				p += off * Vector3(minf(size.x, 0.5), minf(size.y, 0.5), minf(size.z, 0.5)) * 0.1
			corners.append([p, way])
		if plain:
			for axis in 3:
				var b := 1 << ((axis + 1) % 3)
				var c := 1 << ((axis + 2) % 3)
				for side in 2:
					var base := side << axis
					var q := [base, base | b, base | b | c, base | c]
					if side == 1:
						q.reverse()
					plane(at * corners[q[0]][0], at * corners[q[1]][0], at * corners[q[2]][0], at * corners[q[3]][0], colour)
			return
		var s := points.size()
		# Three points at each corner, one on each face that meets there.
		for corner: Array in corners:
			for axis in 3:
				var p: Vector3 = corner[0]
				var way: Vector3 = corner[1]
				var n := Vector3.ZERO
				n[axis] = way[axis]
				var inset := p - way * bevel
				inset[axis] = p[axis]
				points.append(at * inset)
				var out := (at.basis * (n + way * 0.16)).normalized()
				normals.append(out)
				if settled:
					colours.append(_shade(colour, at * inset, out))
				else:
					colours.append(colour)
		for axis in 3:
			var b := (axis + 1) % 3
			var c := (axis + 2) % 3
			for side in 2:
				var base := side << axis
				var q := [base, base | (1 << b), base | (1 << b) | (1 << c), base | (1 << c)]
				if side == 1:
					q.reverse()
				indices.append_array(PackedInt32Array([s + q[0] * 3 + axis, s + q[1] * 3 + axis, s + q[2] * 3 + axis, s + q[0] * 3 + axis, s + q[2] * 3 + axis, s + q[3] * 3 + axis]))
			# The four cut edges that run along this axis.
			for u in 2:
				for v in 2:
					var low := (u << b) | (v << c)
					var high := low | (1 << axis)
					var one := s + low * 3 + b
					var two := s + low * 3 + c
					var three := s + high * 3 + c
					var four := s + high * 3 + b
					if (u + v) % 2 == 0:
						indices.append_array(PackedInt32Array([one, three, two, one, four, three]))
					else:
						indices.append_array(PackedInt32Array([one, two, three, one, three, four]))
		for i in 8:
			var odd := (int(i & 1 != 0) + int(i & 2 != 0) + int(i & 4 != 0)) % 2 == 1
			var t := [s + i * 3, s + i * 3 + 1, s + i * 3 + 2]
			if odd:
				t.reverse()
			indices.append_array(PackedInt32Array(t))

	## A shape turned on a lathe: `profile` is [radius, height, colour] from
	## the bottom up, each colour filling the band above it.
	func turned(profile: Array, at: Transform3D, sides := 10, squash := 1.0) -> void:
		if plain:
			sides = maxi(5, sides / 2)
		for i in profile.size() - 1:
			var lo: Array = profile[i]
			var hi: Array = profile[i + 1]
			var s := points.size()
			for ring in 2:
				var here: Array = lo if ring == 0 else hi
				# The slope either side of this ring, so bands meet softly.
				var j := i + ring
				var before: Array = profile[maxi(j - 1, 0)]
				var after: Array = profile[mini(j + 1, profile.size() - 1)]
				var own := Vector2(hi[1] - lo[1], lo[0] - hi[0]).normalized()
				var both := Vector2(after[1] - before[1], before[0] - after[0]).normalized()
				var slope := both if own.dot(both) > 0.55 else own
				for k in sides + 1:
					var a := TAU * k / sides
					var p := at * Vector3(cos(a) * here[0], here[1], sin(a) * here[0] * squash)
					var n := (at.basis * Vector3(cos(a) * slope.x, slope.y, sin(a) * slope.x)).normalized()
					points.append(p)
					normals.append(n)
					colours.append(_shade(lo[2], p, n))
			for k in sides:
				var a := s + k
				var b := s + k + sides + 1
				indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))

	## A squared timber that follows a line of points, `wide` across and
	## `deep` the other way. `side` is the way across.
	func timber(path: Array, wide: float, deep: float, side: Vector3, colour: Color, key := 0) -> void:
		var s := points.size()
		var last := path.size() - 1
		var across := side.normalized()
		for i in path.size():
			var along: Vector3 = (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
			var up := across.cross(along).normalized()
			var fat := 1.0 + (Lay.chance(key, i, 5) - 0.5) * 0.14
			var w := wide * 0.5 * fat
			var d := deep * 0.5 * fat
			for q in [Vector2(-1, -0.7), Vector2(-0.7, -1), Vector2(0.7, -1), Vector2(1, -0.7), Vector2(1, 0.7), Vector2(0.7, 1), Vector2(-0.7, 1), Vector2(-1, 0.7)]:
				var p: Vector3 = path[i] + across * q.x * w + up * q.y * d
				var n: Vector3 = (across * (signf(q.x) if absf(q.x) > 0.9 else q.x * 0.4) + up * (signf(q.y) if absf(q.y) > 0.9 else q.y * 0.4)).normalized()
				points.append(p)
				normals.append(n)
				colours.append(_shade(colour, p, n))
		for i in last:
			for k in 8:
				var a := s + i * 8 + k
				var b := s + i * 8 + (k + 1) % 8
				indices.append_array(PackedInt32Array([a, a + 8, b, b, a + 8, b + 8]))
		for end in 2:
			var at := s + (0 if end == 0 else last * 8)
			for k in range(1, 7):
				indices.append_array(PackedInt32Array([at, at + k, at + k + 1] if end == 0 else [at, at + k + 1, at + k]))

	## One stone in a wall. `rim` is its outline, going round; `out` is the
	## way the wall faces and `proud` how far the stone stands from it. A
	## `plain` one is a single flat face.
	func stone(rim: PackedVector3Array, out: Vector3, proud: float, colour: Color, plain := false) -> void:
		var middle := Vector3.ZERO
		for p in rim:
			middle += p
		middle /= rim.size()
		var tone := _shade(colour, middle, out)
		var s := points.size()
		var count := rim.size()
		for p in rim:
			var way := p - middle
			var far := maxf(way.length(), 0.001)
			points.append(p + out * proud - (Vector3.ZERO if plain else way * minf(0.05 / far, 0.3)))
			normals.append(out if plain else (out + way / far * 0.2).normalized())
			# A little paler along the top, the way a brush would catch it.
			colours.append(tone * (1.0 + 0.09 * clampf(way.y / 0.2, -1.0, 1.0)) if not plain else tone * 0.94)
			colours[-1].a = 1.0
		for k in range(1, count - 1):
			indices.append_array(PackedInt32Array([s, s + k + 1, s + k]))
		if plain:
			return
		for p in rim:
			var way := (p - middle).normalized()
			points.append(p - out * 0.03)
			normals.append((out * 0.45 + way).normalized())
			var edge := tone * 0.78
			edge.a = 1.0
			colours.append(edge)
		for k in count:
			var n := (k + 1) % count
			indices.append_array(PackedInt32Array([s + k, s + n, s + count + k, s + n, s + count + n, s + count + k]))

	## The sculpt is an authored, normalized stone. Install it on the
	## actual course, preserving the irregular placement without new bodies.
	func sculpted_stone(quad: PackedVector3Array, out: Vector3, proud: float, colour: Color, seed: int) -> void:
		var choices := Sculpted.stone_shapes()
		if choices.is_empty():
			stone(quad, out, proud, colour)
			return
		var data: Array = choices[posmod(seed, choices.size())]
		var right := Vector3.UP.cross(out).normalized()
		var middle := Vector3.ZERO
		for p in quad:
			middle += p / float(quad.size())
		var corners := Array(quad)
		corners.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
		var bottom := [corners[0], corners[1]]
		var top := [corners[2], corners[3]]
		bottom.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(right) < b.dot(right))
		top.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(right) < b.dot(right))
		var x_span := ((bottom[1] as Vector3).distance_to(bottom[0]) + (top[1] as Vector3).distance_to(top[0])) * 0.5
		var y_span := ((top[0] as Vector3).distance_to(bottom[0]) + (top[1] as Vector3).distance_to(bottom[1])) * 0.5
		var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var cs: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var s := points.size()
		var tone := _shade(colour, middle, out)
		for i in v.size():
			var p := v[i]
			var n := ns[i]
			var lo: Vector3 = (bottom[0] as Vector3).lerp(bottom[1], p.x + 0.5)
			var hi: Vector3 = (top[0] as Vector3).lerp(top[1], p.x + 0.5)
			points.append(lo.lerp(hi, p.y + 0.5) - out * p.z * proud / 0.048)
			# Correct normals for nonuniform scaling of the authored shape.
			normals.append((right * n.x / maxf(x_span, 0.01) + Vector3.UP * n.y / maxf(y_span, 0.01) - out * n.z * 0.048 / maxf(proud, 0.005)).normalized())
			var baked := cs[i].r if i < cs.size() else 1.0
			colours.append(Color(tone.r * baked, tone.g * baked, tone.b * baked, 1.0))
		# Negating the model's Z to orient its outward Blender face reverses
		# handedness; keep triangle winding outward in the installed course.
		for i in range(0, faces.size(), 3):
			indices.append_array(PackedInt32Array([s + faces[i], s + faces[i+2], s + faces[i+1]]))

	func arrays() -> Array:
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_COLOR] = colours
		all[Mesh.ARRAY_INDEX] = indices
		return all

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays())
		return out

	## Takes in another shape's arrays, set down at `at`.
	func take(from: Array, at: Transform3D) -> void:
		var s := points.size()
		var turn := at.basis.inverse().transposed()
		var their: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var ways: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		var tones: PackedColorArray = from[Mesh.ARRAY_COLOR]
		for i in their.size():
			var p := at * their[i]
			var n := (turn * ways[i]).normalized()
			points.append(p)
			normals.append(n)
			colours.append(_shade(tones[i], p, n))
		for i: int in from[Mesh.ARRAY_INDEX]:
			indices.append(s + i)


## The walls, floors and trim of a room, kept in stretches along x so that
## what is behind the camera is not drawn. Each has a near and a far pile.
class Shell:
	var near := {}
	var far := {}

	func pile(x: float, distant := false) -> Pile:
		var of: Dictionary = far if distant else near
		var key := int(floorf(x / STRETCH))
		if not of.has(key):
			of[key] = Pile.new()
			of[key].settled = true
			of[key].plain = distant
		return of[key]

	## A stone wall. `from` is its lower corner, `along` the way it runs,
	## `out` the way it faces. `gaps` are openings, as Rect2(along, up).
	func wall(from: Vector3, along: Vector3, out: Vector3, size: Vector2, seed: int, gaps: Array = [], palette: Array = STONES) -> void:
		var flip := along.cross(Vector3.UP).dot(out) < 0.0
		# Mortar: one dark plane behind everything, cut to the openings.
		var y := 0.0
		var row := 0
		while y < size.y - 0.05:
			var tall := lerpf(0.43, 0.57, Lay.chance(seed, row, 11)) * (1.0 if y < 4.4 else 1.35)
			if size.y - y - tall < 0.25:
				tall = size.y - y
			var spans := [Vector2(0.0, size.x)]
			for gap: Rect2 in gaps:
				if y + tall * 0.5 > gap.position.y and y + tall * 0.5 < gap.end.y:
					var next := []
					for span: Vector2 in spans:
						if gap.end.x <= span.x or gap.position.x >= span.y:
							next.append(span)
							continue
						if gap.position.x > span.x + 0.05:
							next.append(Vector2(span.x, gap.position.x))
						if gap.end.x < span.y - 0.05:
							next.append(Vector2(gap.end.x, span.y))
					spans = next
			for span: Vector2 in spans:
				_course(from, along, out, size.y, y, tall, span, seed, row, flip, palette)
			y += tall
			row += 1

	func _rise(seed: int, row_y: float, x: float, top: float) -> float:
		# Courses wander, but the first starts on the floor and the last
		# ends level.
		if row_y <= 0.01 or row_y >= top - 0.01:
			return row_y
		return row_y + (sin(x * 1.7 + row_y * 5.0 + seed) + sin(x * 3.9 + row_y * 9.0)) * 0.028

	func _course(from: Vector3, along: Vector3, out: Vector3, top: float, y: float, tall: float, span: Vector2, seed: int, row: int, flip: bool, palette: Array) -> void:
		var x := span.x
		var n := 0
		var high := y > 4.4
		var lean := 0.0
		while x < span.y - 0.01:
			var wide := lerpf(0.68, 1.17, Lay.chance(seed, row * 131 + n, 12)) * (1.4 if high else 1.0)
			if n == 0 and row % 2 == 1:
				wide *= 0.6
			if span.y - x - wide < 0.35:
				wide = span.y - x
			var end := x + wide >= span.y - 0.01
			var next := 0.0 if end else (Lay.chance(seed, row * 131 + n, 13) - 0.5) * 0.11
			var gap := 0.014
			var a := Vector2(x + gap - lean, _rise(seed, y, x, top) + gap)
			var b := Vector2(x + wide - gap - next, _rise(seed, y, x + wide, top) + gap)
			var c := Vector2(x + wide - gap + next, _rise(seed, y + tall, x + wide, top) - gap)
			var d := Vector2(x + gap + lean, _rise(seed, y + tall, x, top) - gap)
			var pick := Lay.chance(seed, row * 131 + n, 14)
			var colour: Color = palette[int(pick * palette.size()) % palette.size()]
			colour = colour.lightened(0.08 * Lay.chance(seed, n, row + 50)) if pick * 37.0 - floorf(pick * 37.0) > 0.5 else colour.darkened(0.12 * Lay.chance(seed, n, row + 50))
			var where := from + along * (x + wide * 0.5)
			var quad := [a, b, c, d]
			var rim := PackedVector3Array()
			var flat := PackedVector3Array()
			for k in 4:
				var p: Vector2 = quad[k]
				flat.append(from + along * p.x + Vector3.UP * p.y)
				if high:
					continue
				# Each corner is worn off, some more than others.
				var worn := lerpf(0.033, 0.085, Lay.chance(seed, row * 131 + n, 20 + k))
				var back := (quad[(k + 3) % 4] as Vector2) - p
				var on := (quad[(k + 1) % 4] as Vector2) - p
				var one := p + back.normalized() * minf(worn, back.length() * 0.35)
				var two := p + on.normalized() * minf(worn * 1.2, on.length() * 0.35)
				rim.append(from + along * one.x + Vector3.UP * one.y)
				rim.append(from + along * two.x + Vector3.UP * two.y)
			if high:
				rim = flat.duplicate()
			if flip:
				rim.reverse()
				flat.reverse()
			var proud_amount := PROUD * lerpf(0.5, 1.0, Lay.chance(seed, row * 131 + n, 15))
			if high:
				pile(where.x).stone(rim, out, proud_amount, colour)
			else:
				pile(where.x).sculpted_stone(flat, out, proud_amount, colour, seed + row * 131 + n)
			pile(where.x, true).stone(rim, out, PROUD * 0.5, colour, true)
			x += wide
			lean = next
			n += 1

	## Floorboards from `low` to `high`, running along x.
	func boards(low: Vector3, high: Vector3, seed: int) -> void:
		var z := low.z
		var row := 0
		while z < high.z - 0.01:
			var wide := lerpf(0.24, 0.36, Lay.chance(seed, row, 31))
			if high.z - z - wide < 0.15:
				wide = high.z - z
			var x := low.x - 1.6 * Lay.chance(seed, row, 32)
			var n := 0
			while x < high.x:
				var long := lerpf(1.5, 2.9, Lay.chance(seed, row * 97 + n, 33))
				var from := maxf(x, low.x) + 0.008
				var to := minf(x + long, high.x) - 0.008
				if to - from > 0.05:
					var colour: Color = BOARDS[int(Lay.chance(seed, row * 97 + n, 34) * 0.999 * BOARDS.size())]
					_board(from, to, z + 0.008, z + wide - 0.008, low.y + 0.004 * Lay.chance(seed, n, row), colour)
				x += long
				n += 1
			z += wide
			row += 1

	func _board(from: float, to: float, left: float, right: float, y: float, colour: Color) -> void:
		var steps := maxi(1, int((to - from) / 1.1))
		var p := pile((from + to) / 2.0)
		var s := p.points.size()
		for i in steps + 1:
			var x := lerpf(from, to, float(i) / steps)
			var mid := p._shade(colour, Vector3(x, y, (left + right) / 2.0), Vector3.UP)
			var edge := mid * 0.70
			edge.a = 1.0
			for q in [[left, -0.012, edge, -0.7], [left + 0.02, 0.0, mid, -0.12], [right - 0.02, 0.0, mid, 0.12], [right, -0.012, edge, 0.7]]:
				p.points.append(Vector3(x, y + q[1], q[0]))
				p.normals.append(Vector3(0, 1, q[3]).normalized())
				p.colours.append(q[2])
		for i in steps:
			for k in 3:
				var a := s + i * 4 + k
				p.indices.append_array(PackedInt32Array([a, a + 4, a + 1, a + 1, a + 4, a + 5]))
		pile((from + to) / 2.0, true).plane(Vector3(from, y, left), Vector3(to, y, left), Vector3(to, y, right), Vector3(from, y, right), colour.darkened(0.06))

	## Bake immutable mesh resources, with the same bounds for paired LODs.
	## No nodes, game state or mutable materials enter the cache.
	func bake() -> Array:
		var baked := []
		for key: int in near:
			if (near[key] as Pile).empty():
				continue
			var close: ArrayMesh = near[key].mesh()
			var distant: ArrayMesh = far[key].mesh() if far.has(key) and not (far[key] as Pile).empty() else null
			var bounds := close.get_aabb()
			if distant != null:
				bounds = bounds.merge(distant.get_aabb())
				close.custom_aabb = bounds
				distant.custom_aabb = bounds
			baked.append([close, distant, bounds])
		for key: int in far:
			if not near.has(key) and not (far[key] as Pile).empty():
				var mesh: ArrayMesh = far[key].mesh()
				baked.append([mesh, null, mesh.get_aabb()])
		return baked

	func place(room: Node3D, material: Material) -> void:
		mount(room, material, bake())

	## Puts the shell in the room. New instance nodes each visit; resources
	## are shared. The collision-free holder marks structural visuals to camera.
	static func mount(room: Node3D, material: Material, baked: Array, named := "Shell") -> void:
		var holder := ShellDisplay.new()
		holder.name = named
		holder.collision_layer = 0
		holder.collision_mask = 0
		room.add_child(holder)
		for pair: Array in baked:
			var nodes := []
			for i in 2:
				if pair[i] == null:
					continue
				var instance := MeshInstance3D.new()
				instance.mesh = pair[i]
				instance.custom_aabb = pair[2]
				instance.material_override = material
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				instance.visible = i == 0
				holder.add_child(instance)
				nodes.append(instance)
			if nodes.size() == 2:
				holder.pairs.append([nodes[0], nodes[1], (pair[2] as AABB).get_center(), false])
		holder.set_process(not holder.pairs.is_empty())


## Switch both meshes as a single pair. Native visibility ranges use each
## mesh's distance and hysteresis independently; staggered switches can leave
## a whole wall invisible for a frame. One shared center and one bit of state
## per stretch keeps the far and near representations mutually exclusive.
class ShellDisplay extends StaticBody3D:
	var pairs: Array = []

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			select(camera.global_position)

	func select(camera_at: Vector3) -> void:
		for pair: Array in pairs:
			var distance := camera_at.distance_to(to_global(pair[2]))
			var distant: bool = pair[3]
			if distant and distance < FAR - 0.6:
				distant = false
			elif not distant and distance > FAR + 0.6:
				distant = true
			if distant != pair[3]:
				(pair[0] as MeshInstance3D).visible = not distant
				(pair[1] as MeshInstance3D).visible = distant
				pair[3] = distant


## Stone: muted violet, lavender and slate, with a few warm ones.
const STONES := [Color("8c7197"), Color("80658b"), Color("947aa0"), Color("78657f"), Color("8b7196"), Color("745f82"), Color("9a7b94"), Color("83718f"), Color("a17b8e"), Color("715e7d")]
## Honey-brown boards.
const BOARDS := [Color("9c704d"), Color("916543"), Color("a37650"), Color("916343"), Color("9a6948"), Color("865c42"), Color("a47653")]
const TIMBER := Color("84543c")
const BRASS := Color("d0a052")
const TEAL := Color("3f8f8c")
const IRON := Color("5b566b")


static func still() -> ShaderMaterial:
	if _still == null:
		_still = ShaderMaterial.new()
		_still.shader = Shader.new()
		_still.shader.code = STILL
		_still.set_shader_parameter("grain", _grain())
	return _still


static func moving() -> ShaderMaterial:
	if _moving == null:
		_moving = ShaderMaterial.new()
		_moving.shader = Shader.new()
		_moving.shader.code = MOVING
		_moving.set_shader_parameter("grain", still().get_shader_parameter("grain"))
	return _moving


## A soft mottle, like gouache on card. Made here, so it costs no picture.
static func _grain() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.12
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(128, 128)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## A pile as something in the room that moves, or that the camera may take
## out of its way.
static func put(parent: Node3D, pile: Pile, shadow := true) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = pile.mesh()
	instance.material_override = still() if pile.settled else moving()
	instance.layers = 1 if pile.settled else 3
	if pile.settled or not shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


## A few big stones laid in courses to fill `size`, centred on the origin.
static func masonry(pile: Pile, size: Vector3, at: Transform3D, seed: int) -> void:
	var rows := maxi(1, roundi(size.y / 0.43))
	var long := 0 if size.x >= size.z else 2
	for row in rows:
		var tall := size.y / rows
		var x := -size[long] / 2.0
		var n := 0
		while x < size[long] / 2.0 - 0.01:
			var wide := lerpf(0.55, 0.95, Lay.chance(seed, row * 17 + n, 41)) * (0.6 if n == 0 and row % 2 == 1 else 1.0)
			if size[long] / 2.0 - x - wide < 0.35:
				wide = size[long] / 2.0 - x
			var one := Vector3(size.x, tall, size.z)
			one[long] = wide
			var where := Vector3(0, -size.y / 2.0 + (row + 0.5) * tall, 0)
			where[long] = x + wide / 2.0
			var grow := 0.03 * Lay.chance(seed, row, n + 60)
			pile.block(one - Vector3.ONE * 0.012 + Vector3(grow, 0, grow), at * Transform3D(Basis.IDENTITY, where), STONES[int(Lay.chance(seed, row * 17 + n, 42) * 9.99)], 0.055, seed + row * 31 + n + 1)
			x += wide
			n += 1


## A packing crate: chunky frames, sunk boards, a brace and brass studs.
static func crate(pile: Pile, size: Vector3, colour: Color) -> void:
	var parts := Sculpted.crate_parts()
	if not parts.is_empty():
		for part: Array in parts:
			var arrays: Array = part[1].duplicate()
			var old: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var tones := PackedColorArray()
			for c: Color in old:
				if str(part[0]).begins_with("metal"):
					var brass := c.linear_to_srgb()
					tones.append(Color(brass.r, brass.g, brass.b, 1.0))
				else:
					var shade := 0.55 + 0.45 * sqrt(clampf(c.r, 0.0, 1.0))
					tones.append(colour.lightened(0.06) * Color(shade, shade, shade, 1.0))
			arrays[Mesh.ARRAY_COLOR] = tones
			pile.take(arrays, Transform3D(Basis.from_scale(size), Vector3.ZERO) * part[2])
		return
	var frame := colour.lightened(0.1)
	var board := colour
	var beam := minf(size.x, minf(size.y, size.z)) * 0.15
	pile.block(size - Vector3.ONE * beam * 0.75, Transform3D.IDENTITY, board.darkened(0.25), 0.01)
	var h := size / 2.0
	for turn in 4:
		var face := Transform3D(Basis(Vector3.UP, turn * PI / 2.0), Vector3.ZERO)
		var wide := size.x if turn % 2 == 0 else size.z
		var out := h.z if turn % 2 == 0 else h.x
		var count := 4
		for i in count:
			var tall := (size.y - beam * 1.6) / count
			pile.block(Vector3(wide - beam * 1.6, tall - 0.014, 0.05), face * Transform3D(Basis.IDENTITY, Vector3(0, -h.y + beam * 0.8 + (i + 0.5) * tall, out - 0.055)), board.lightened(0.05 * Lay.chance(turn, i, 3)), 0.012, turn * 7 + i + 1)
		for y in [-1.0, 1.0]:
			pile.block(Vector3(wide - beam * 1.5, beam, beam * 0.6), face * Transform3D(Basis.IDENTITY, Vector3(0, y * (h.y - beam / 2.0), out - beam * 0.3 - 0.004)), frame, 0.022, turn * 5 + 2)
		pile.block(Vector3(beam, size.y, beam), face * Transform3D(Basis.IDENTITY, Vector3(wide / 2.0 - beam / 2.0, 0, out - beam / 2.0)), frame.lightened(0.05), 0.026, turn + 3)
		var inner := Vector2(wide - beam * 2.0, size.y - beam * 2.0)
		pile.block(Vector3(inner.length() - beam * 0.3, beam * 0.85, 0.05), face * Transform3D(Basis(Vector3.BACK, atan2(inner.y, inner.x) * (1.0 if turn % 2 == 0 else -1.0)), Vector3(0, 0, out - 0.038)), frame.darkened(0.04), 0.016, turn + 11)
		for x in [-1.0, 1.0]:
			for y in [-1.0, 1.0]:
				stud(pile, face * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x * (wide / 2.0 - beam / 2.0), y * (h.y - beam / 2.0), out)), 0.032)
	# The lid: boards in a frame.
	for i in 4:
		var wide := (size.x - beam * 1.6) / 4.0
		pile.block(Vector3(wide - 0.014, 0.05, size.z - beam * 1.6), Transform3D(Basis.IDENTITY, Vector3(-h.x + beam * 0.8 + (i + 0.5) * wide, h.y - 0.05, 0)), board.lightened(0.06 + 0.05 * Lay.chance(i, 9, 3)), 0.012, i + 21)
	for side in [-1.0, 1.0]:
		pile.block(Vector3(beam, beam * 0.5, size.z - beam * 1.7), Transform3D(Basis.IDENTITY, Vector3(side * (h.x - beam / 2.0), h.y - beam * 0.25, 0)), frame.lightened(0.05), 0.02)
		pile.block(Vector3(size.x - beam * 1.7, beam * 0.5, beam), Transform3D(Basis.IDENTITY, Vector3(0, h.y - beam * 0.25, side * (h.z - beam / 2.0))), frame.lightened(0.05), 0.02)


## A brass stud, standing up from `at`.
static func stud(pile: Pile, at: Transform3D, radius: float, colour := BRASS) -> void:
	pile.turned([[radius, -0.004, colour], [radius * 0.8, radius * 0.5, colour.lightened(0.12)], [0.0, radius * 0.7, colour]], at, 6)


## Turns one of the kit's own shapes into a pile's arrays: same size and
## place, with its edges worn. Called by Look for everything it makes.
static func soften(mesh: Mesh, colour: Color, key: int) -> Array:
	if mesh is BoxMesh:
		var pile := Pile.new()
		var size: Vector3 = (mesh as BoxMesh).size
		pile.block(size, Transform3D.IDENTITY, colour, clampf(minf(size.x, minf(size.y, size.z)) * 0.24, 0.004, 0.05), key | 1)
		return pile.arrays()
	var arrays: Array = (mesh as PrimitiveMesh).get_mesh_arrays() if mesh is PrimitiveMesh else mesh.surface_get_arrays(0)
	var tones := PackedColorArray()
	tones.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	tones.fill(colour)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for kind in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		out[kind] = arrays[kind]
	out[Mesh.ARRAY_COLOR] = tones
	return out


## Starts a room: from now until `settle`, shapes wait to be gathered.
static func begin() -> void:
	gathering = true
	Lay.start()
	shell = Shell.new()


## Gathers everything made since `begin`. What stands still for good and
## nobody can get behind goes into the shell's stretches; everything else
## becomes one mesh for each thing it belongs to.
static func settle(room: Node3D) -> void:
	gathering = false
	var loose := {}
	for part: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta("shape"):
			var above: Node = part.get_parent()
			var fixed := true
			var solid := false
			while above != room and above != null:
				if above is Skeleton3D or above is BoneAttachment3D or above.is_in_group("thermal") or above.is_in_group("figure") or above.is_in_group("usher") or above.is_in_group("gate"):
					fixed = false
					break
				solid = solid or above is CollisionObject3D
				above = above.get_parent()
			var arrays: Array = part.get_meta("shape")
			if not fixed:
				var key := [part.get_parent(), "moving"]
				if not loose.has(key):
					loose[key] = Pile.new()
				loose[key].take(arrays, part.transform)
				part.free()
				continue
			var at: Transform3D = _within(room, part)
			var box := at * _box(arrays[Mesh.ARRAY_VERTEX])
			var clear := solid or box.size.y < 0.12 or box.position.y > 4.4 or box.end.z > 5.7 or box.position.z < -5.7
			if not Lay.dressed:
				# In a room the kit walls, only what lies flat against a wall,
				# lies flat, or is up out of the way can't come between the
				# camera and the student. The rest can still be moved aside.
				var inside := Lay.bounds.grow(-0.6)
				var against := box.end.z < inside.position.z or box.position.z > inside.end.z or box.end.x < inside.position.x or box.position.x > inside.end.x
				clear = solid or box.size.y < 0.12 or box.position.y > Lay.bounds.end.y - 1.2 or against
			if clear:
				for distant in [false, true]:
					shell.pile(box.get_center().x, distant).take(arrays, at)
			else:
				var key := [part.get_parent(), "still"]
				if part.get_parent() == room:
					key = [room, int(part.get_meta("batch", part.get_instance_id()))]
				if not loose.has(key):
					loose[key] = Pile.new()
					loose[key].settled = true
				loose[key].take(arrays, at)
			part.free()
		elif part.material_override is StandardMaterial3D and part.mesh is PrimitiveMesh and part.get_child_count() == 0 and not part.has_meta("alone"):
			# Lamps on one thing that share a colour are one thing to draw.
			var key := [part.get_parent(), part.material_override]
			if not loose.has(key):
				loose[key] = []
			loose[key].append(part)
	for key: Array in loose:
		if loose[key] is Pile:
			var pile: Pile = loose[key]
			var instance := put(key[0] if not pile.settled else room, pile)
			instance.name = "Gathered"
		elif (loose[key] as Array).size() > 1:
			var pile := Pile.new()
			var parts: Array = loose[key]
			for part: MeshInstance3D in parts:
				pile.take(soften_plain(part.mesh), part.transform)
				part.visible = false
			var one := MeshInstance3D.new()
			one.mesh = pile.mesh()
			one.material_override = key[1]
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(key[0] as Node3D).add_child(one)
			for part: MeshInstance3D in parts:
				part.free()
	if not Lay.dressed and not Lay.room.is_empty():
		Shell.mount(room, still(), _walls_for(str(room.get("id"))), "RoomShell")
	shell.place(room, still())
	shell = null


static func soften_plain(mesh: Mesh) -> Array:
	var arrays: Array = (mesh as PrimitiveMesh).get_mesh_arrays()
	var tones := PackedColorArray()
	tones.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	tones.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = tones
	return arrays


static func _within(room: Node3D, node: Node3D) -> Transform3D:
	var at := node.transform
	var up := node.get_parent()
	while up != room and up is Node3D:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at


static func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	return box


# Rooms that leave their walls to the kit: what was baked for each, kept
# while the room is asked for the same way. No nodes or game state.
static var _walls_key := {}
static var _walls_baked := {}


## The floor, walls and ceiling of a room that `Build.shell` made, in hand-cut
## stone, boards or flags, with its windows and doors left open.
static func _walls_for(id: String) -> Array:
	var key := [Lay.room.duplicate(), Lay.openings.duplicate(true), Lay.lights.duplicate(true)]
	if _walls_baked.has(id) and _walls_key[id] == key:
		return _walls_baked[id]
	var out := Shell.new()
	var low: Vector3 = Lay.room.low
	var high: Vector3 = Lay.room.high
	var size := high - low
	var seed := posmod(hash(id), 997)
	# Each wall: its lower corner, the way it runs, the way it faces, length.
	var sides := [
		[Vector3(low.x, low.y, low.z), Vector3.RIGHT, Vector3.BACK, size.x],
		[Vector3(low.x, low.y, high.z), Vector3.RIGHT, Vector3.FORWARD, size.x],
		[Vector3(low.x, low.y, low.z), Vector3.BACK, Vector3.RIGHT, size.z],
		[Vector3(high.x, low.y, low.z), Vector3.BACK, Vector3.LEFT, size.z],
	]
	var dark := Color("5a4a61")
	for i in sides.size():
		var side: Array = sides[i]
		var from: Vector3 = side[0]
		var along: Vector3 = side[1]
		var facing: Vector3 = side[2]
		var gaps := []
		for one: Array in Lay.openings:
			var at: Vector3 = one[0]
			if absf((at - from).dot(facing)) > 0.7:
				continue
			var x := (at - from).dot(along)
			if x < -0.5 or x > side[3] + 0.5:
				continue
			gaps.append(Rect2(x - one[1] / 2.0, at.y - low.y - one[2] / 2.0, one[1], one[2]))
		# Mortar: the dark between the stones, and in every way through.
		var step := 0.0
		while step < side[3] - 0.01:
			var long := minf(STRETCH, side[3] - step)
			var a := from + along * step - facing * 0.02
			var b := from + along * (step + long) - facing * 0.02
			for distant in [false, true]:
				var p := out.pile((a.x + b.x) / 2.0, distant)
				if along.cross(Vector3.UP).dot(facing) < 0.0:
					p.plane(a, a + Vector3(0, size.y, 0), b + Vector3(0, size.y, 0), b, dark)
				else:
					p.plane(b, b + Vector3(0, size.y, 0), a + Vector3(0, size.y, 0), a, dark)
			step += long
		out.wall(from, along, facing, Vector2(side[3], size.y), seed + i * 13, gaps)
	var floor_colour: Color = Lay.room.floor
	if floor_colour.r > floor_colour.b + 0.02:
		out.boards(Vector3(low.x, low.y + 0.012, low.z), Vector3(high.x, low.y + 0.012, high.z), seed)
	else:
		_flags(out, low, high, seed)
	if Lay.room.roof:
		_ceiling(out, low, high, seed)
	_walls_key[id] = key
	_walls_baked[id] = out.bake()
	return _walls_baked[id]


## Flagstones: big worn stones over a dark bed, none quite square.
static func _flags(out: Shell, low: Vector3, high: Vector3, seed: int) -> void:
	var y := low.y + 0.012
	var bed := Color("4a3f4f")
	var x := low.x
	while x < high.x - 0.01:
		var long := minf(STRETCH, high.x - x)
		for distant in [false, true]:
			out.pile(x + long / 2.0, distant).plane(Vector3(x, y - 0.01, low.z), Vector3(x + long, y - 0.01, low.z), Vector3(x + long, y - 0.01, high.z), Vector3(x, y - 0.01, high.z), bed)
		x += long
	var z := low.z
	var row := 0
	while z < high.z - 0.01:
		var wide := lerpf(0.75, 1.15, Lay.chance(seed, row, 51))
		if high.z - z - wide < 0.4:
			wide = high.z - z
		x = low.x - 0.6 * Lay.chance(seed, row, 52)
		var n := 0
		while x < high.x - 0.01:
			var long := lerpf(0.8, 1.5, Lay.chance(seed, row * 89 + n, 53))
			var from := maxf(x, low.x) + 0.025
			var to := minf(x + long, high.x) - 0.025
			if to - from > 0.1:
				var tone: Color = STONES[int(Lay.chance(seed, row * 89 + n, 54) * 9.99)].darkened(0.12)
				var lift := 0.006 * Lay.chance(seed, n, row + 7)
				var skew := (Lay.chance(seed, row * 89 + n, 55) - 0.5) * 0.05
				var a := Vector3(from + skew, y + lift, z + 0.025)
				var b := Vector3(to, y + lift, z + 0.025 - skew * 0.5)
				var c := Vector3(to - skew, y + lift, z + wide - 0.025)
				var d := Vector3(from, y + lift, z + wide - 0.025 + skew * 0.5)
				out.pile((from + to) / 2.0).plane(a, b, c, d, tone)
				out.pile((from + to) / 2.0, true).plane(a, b, c, d, tone)
			x += long
			n += 1
		z += wide
		row += 1


## A boarded ceiling on fat beams that run across the room.
static func _ceiling(out: Shell, low: Vector3, high: Vector3, seed: int) -> void:
	var top := high.y - 0.01
	var x := low.x
	while x < high.x - 0.01:
		var long := minf(STRETCH, high.x - x)
		for distant in [false, true]:
			out.pile(x + long / 2.0, distant).plane(Vector3(x, top, high.z), Vector3(x + long, top, high.z), Vector3(x + long, top, low.z), Vector3(x, top, low.z), TIMBER.darkened(0.45))
		x += long
	var count := maxi(2, int((high.x - low.x) / 3.2))
	for i in count:
		var at := lerpf(low.x, high.x, (i + 0.5) / count)
		var lean := (Lay.chance(seed, i, 61) - 0.5) * 0.04
		for distant in [false, true]:
			out.pile(at, distant).block(Vector3(0.34, 0.4, high.z - low.z), Transform3D(Basis(Vector3.UP, lean), Vector3(at, top - 0.2, (low.z + high.z) / 2.0)), TIMBER.darkened(0.1 * Lay.chance(seed, i, 62)), 0.05, seed + i)
