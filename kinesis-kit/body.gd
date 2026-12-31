extends RefCounted
## Gathers every plane of one figure into a single mesh that bends on a
## skeleton. Each corner says which bones carry it and how much, so a knee
## or an elbow folds the mesh instead of two stiff parts passing through
## each other. One mesh is also one thing to draw, where a figure made of
## separate parts is a hundred.
##
## Colour is stored at the corners (a whole plane shares one colour), and
## the fourth colour number is how heavy the ink line is there: 1 for the
## body, less for small things like eyes that a full line would swallow.

const Look := preload("res://layers/kinesis-kit/look.gd")

## The outline of a head seen from above: a flat face at the front, cheeks
## that angle back, a flat back. Front is -Z.
const SKULL := [Vector2(1, -0.25), Vector2(0.75, 1), Vector2(-0.75, 1), Vector2(-1, -0.25), Vector2(-0.6, -1), Vector2(0.6, -1)]
## The back and sides of a head only, for hair.
const NAPE := [Vector2(1.02, -0.12), Vector2(0.78, 1), Vector2(-0.78, 1), Vector2(-1.02, -0.12)]

## How heavy the ink line is on whatever is added next.
var line := 1.0
## Everything added next is placed inside this: a head's own space, say.
var space := Transform3D.IDENTITY

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()
var _indices := PackedInt32Array()
var _faces := PackedVector2Array()
var _mores := PackedVector2Array()
var _marks := PackedFloat32Array()
var _face := 0
var _authored_normals := {}
var torso_rings: Array = []

## Paint laid on the planes added next, the way a texture would be: it
## costs no triangles. `mark` is which pattern, `other` its second colour
## and `more` two numbers the pattern reads. 1 a band along the bottom
## (`more.x` of the height), 8 a band along the top, 2 and 3 the plane cut
## corner to corner, 4 stripes (`more.x` of them), 5 a checker, 7 an eye
## under a brow (`more.x` tilts the brow, `more.y` lowers the lid), 9 a
## dot, 10 a frame. Patterns 7, 9 and 10 show nothing outside themselves.
var mark := 0
var other := Color.BLACK
var more := Vector2.ZERO
## Above zero, most plain planes are cut in two tones, corner to corner,
## so a figure looks to have twice the planes it has.
var split := 0.0
## How much of the material's texture and bump map the planes added next
## take: 1 for cloth and metal, less for skin and hair.
var weave := 1.0
## Which feature the planes added next belong to, and how many triangles
## each feature has taken so far.
var tag := "other"
var counts := {}
## In a storybook room shapes have their corners cut and light runs smoothly
## over them.
var soft := Look.story()


## A shape with `sides` equal sides. Four make a box and five a limb.
static func ring(sides: int, spin := 0.0) -> Array:
	var out := []
	for j in sides:
		var angle := spin + TAU * (float(j) + 0.5) / float(sides)
		out.append(Vector2(cos(angle), sin(angle)))
	return out


func _tris(n: int) -> void:
	counts[tag] = int(counts.get(tag, 0)) + n


func _corner(at: Vector3, normal: Vector3, colour: Color, weights: Dictionary, xform: Transform3D, face := Vector2(0.5, 0.5), id := 0, second := Color.BLACK, numbers := Vector2.ZERO) -> void:
	_faces.append(face)
	# A plain plane has no use for `more`, so it carries how much of the
	# material's surface map shows: all of it on cloth, little on skin.
	_mores.append(Vector2(weave, 0.0) if id in [0, 2, 3] else numbers)
	_marks.append_array(PackedFloat32Array([second.r, second.g, second.b, float(id)]))
	_vertices.append(space * (xform * at))
	_normals.append((space.basis * (xform.basis * normal)).normalized())
	_colours.append(Color(colour.r, colour.g, colour.b, line))
	var bones := weights.keys()
	for k in 4:
		_bones.append(int(bones[k]) if k < bones.size() else 0)
		_weights.append(float(weights[bones[k]]) if k < bones.size() else 0.0)


func _round(cut: Array, shape: Array, colour: Color, xform: Transform3D) -> void:
	var forward: float = cut[5] if cut.size() > 5 else 0.0
	var across: float = cut[6] if cut.size() > 6 else 0.0
	for p: Vector2 in shape:
		var out := Vector3(p.x * maxf(cut[2], 0.001), 0.0, p.y * maxf(cut[1], 0.001))
		_corner(Vector3(across + p.x * cut[1], cut[0], forward + p.y * cut[2]), out.normalized(), colour, cut[4], xform)


## A shape cut from flat planes. `cuts` runs from the bottom up; each is
## [height, half width, half depth, colour, {bone: weight}], and may add
## [forward, across] to move that cut off the axis. A cut's colour fills
## the band above it. `shape` is the outline every cut shares.
func loft(cuts: Array, shape: Array, xform := Transform3D.IDENTITY) -> void:
	var sides := shape.size()
	_tris(sides * 2 * cuts.size())
	for i in cuts.size() - 1:
		var start := _vertices.size()
		_round(cuts[i], shape, cuts[i][3], xform)
		_round(cuts[i + 1], shape, cuts[i][3], xform)
		for j in sides:
			var a := start + j
			var b := start + (j + 1) % sides
			_indices.append_array(PackedInt32Array([a, b, a + sides, b, b + sides, a + sides]))
	# Close both ends.
	for end in 2:
		var cut: Array = cuts[0] if end == 0 else cuts[cuts.size() - 1]
		var colour: Color = cuts[0][3] if end == 0 else cuts[cuts.size() - 2][3]
		var start := _vertices.size()
		_round(cut, shape, colour, xform)
		_corner(Vector3(cut[6] if cut.size() > 6 else 0.0, cut[0], cut[5] if cut.size() > 5 else 0.0), Vector3.DOWN if end == 0 else Vector3.UP, colour, cut[4], xform)
		for j in sides:
			var next := (j + 1) % sides
			if end == 0:
				_indices.append_array(PackedInt32Array([start + next, start + j, start + sides]))
			else:
				_indices.append_array(PackedInt32Array([start + j, start + next, start + sides]))


## A shape whose outline changes from cut to cut: a head, with its jaw,
## cheekbones and brow. `rows` runs from the bottom up; each is
## [height, outline, colour, {bone: weight}], and every outline is the same
## number of Vector2(across, forward) points, going round the same way as
## `ring` does. A row's colour fills the band above it.
func sculpt(rows: Array, xform := Transform3D.IDENTITY) -> void:
	var sides: int = rows[0][1].size()
	_tris(sides * 2 * rows.size())
	for i in rows.size() - 1:
		var start := _vertices.size()
		_row(rows[i], rows[i][2], xform)
		_row(rows[i + 1], rows[i][2], xform)
		for j in sides:
			var a := start + j
			var b := start + (j + 1) % sides
			_indices.append_array(PackedInt32Array([a, b, a + sides, b, b + sides, a + sides]))
	for end in 2:
		var row: Array = rows[0] if end == 0 else rows[rows.size() - 1]
		var colour: Color = rows[0][2] if end == 0 else rows[rows.size() - 2][2]
		var start := _vertices.size()
		var middle := _row(row, colour, xform)
		_corner(Vector3(middle.x, row[0], middle.y), Vector3.DOWN if end == 0 else Vector3.UP, colour, row[3], xform)
		for j in sides:
			var next := (j + 1) % sides
			if end == 0:
				_indices.append_array(PackedInt32Array([start + next, start + j, start + sides]))
			else:
				_indices.append_array(PackedInt32Array([start + j, start + next, start + sides]))


func _row(row: Array, colour: Color, xform: Transform3D) -> Vector2:
	var middle := Vector2.ZERO
	for p: Vector2 in row[1]:
		middle += p / float(row[1].size())
	for p: Vector2 in row[1]:
		var out := Vector3(p.x - middle.x, 0.0, p.y - middle.y)
		_corner(Vector3(p.x, row[0], p.y), out.normalized() if out.length() > 0.0001 else Vector3.FORWARD, colour, row[3], xform)
	return middle


static func _placed(at: Vector3, turn: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * PI / 180.0), at)


## A box. `turn` is in degrees.
func box(size: Vector3, at: Vector3, colour: Color, weights: Dictionary, turn := Vector3.ZERO) -> void:
	var x := size.x * 0.7071
	var z := size.z * 0.7071
	loft([[-size.y / 2.0, x, z, colour, weights], [size.y / 2.0, x, z, colour, weights]], ring(4), _placed(at, turn))


## A rough lump: a tuft of hair, a bun, a fist.
func lump(radius: Vector3, at: Vector3, colour: Color, weights: Dictionary, sides := 5, turn := Vector3.ZERO) -> void:
	loft([[-radius.y, radius.x * 0.45, radius.z * 0.45, colour, weights], [-radius.y * 0.3, radius.x, radius.z, colour, weights], [radius.y * 0.45, radius.x * 0.9, radius.z * 0.9, colour, weights], [radius.y, radius.x * 0.4, radius.z * 0.4, colour, weights]], ring(sides), _placed(at, turn))


## A point, standing up from `at` until `turn` leans it.
func point(radius: float, length: float, at: Vector3, colour: Color, weights: Dictionary, turn := Vector3.ZERO, sides := 4) -> void:
	loft([[0.0, radius, radius, colour, weights], [length * 0.45, radius * 0.75, radius * 0.75, colour, weights], [length, 0.003, 0.003, colour, weights]], ring(sides), _placed(at, turn))


## A flat shape that faces forward: the white of an eye, an iris.
## `turn` spins it and `yaw` swings it to one side, both in degrees.
func plate(radius: Vector2, at: Vector3, colour: Color, weights: Dictionary, sides := 6, turn := 0.0, thick := 0.005, yaw := 0.0) -> void:
	var xform := Transform3D(Basis(Vector3.UP, yaw * PI / 180.0) * Basis(Vector3.BACK, turn * PI / 180.0) * Basis(Vector3.RIGHT, PI / 2.0), at)
	loft([[-thick / 2.0, radius.x, radius.y, colour, weights], [thick / 2.0, radius.x, radius.y, colour, weights]], ring(sides, -PI / float(sides)), xform)


## Rings of corners joined by planes that each stand alone, so each can
## carry its own paint. A ring is {at, out, colour, weights} and may name
## its own mark, other and more for the band above it.
func _bands(rings: Array, xform: Transform3D) -> void:
	var sides: int = rings[0].at.size()
	_tris(sides * 2 * rings.size())
	for i in rings.size() - 1:
		var lo: Dictionary = rings[i]
		var hi: Dictionary = rings[i + 1]
		var colour: Color = lo.colour
		for j in sides:
			var k := (j + 1) % sides
			var id := int(lo.get("mark", mark))
			var second: Color = lo.get("other", other)
			var numbers: Vector2 = lo.get("more", more)
			if id == 0 and split > 0.0 and not soft:
				_face += 1
				var h := posmod(hash(_face * 7919 + sides), 100)
				if h < 64:
					id = 2 if h % 2 == 0 else 3
					second = colour.darkened(split) if h % 3 != 0 else colour.lightened(split * 0.7)
			var s := _vertices.size()
			_corner(lo.at[j], lo.out[j], colour, lo.weights, xform, Vector2(0, 0), id, second, numbers)
			_corner(lo.at[k], lo.out[k], colour, lo.weights, xform, Vector2(1, 0), id, second, numbers)
			_corner(hi.at[j], hi.out[j], colour, hi.weights, xform, Vector2(0, 1), id, second, numbers)
			_corner(hi.at[k], hi.out[k], colour, hi.weights, xform, Vector2(1, 1), id, second, numbers)
			_indices.append_array(PackedInt32Array([s, s + 1, s + 2, s + 1, s + 3, s + 2]))
	for end in 2:
		var ring: Dictionary = rings[0] if end == 0 else rings[rings.size() - 1]
		var colour: Color = rings[0].colour if end == 0 else rings[rings.size() - 2].colour
		var start := _vertices.size()
		var middle := Vector3.ZERO
		for j in sides:
			middle += ring.at[j] / float(sides)
			_corner(ring.at[j], ring.out[j], colour, ring.weights, xform)
		_corner(middle, Vector3.DOWN if end == 0 else Vector3.UP, colour, ring.weights, xform)
		for j in sides:
			var next := (j + 1) % sides
			if end == 0:
				_indices.append_array(PackedInt32Array([start + next, start + j, start + sides]))
			else:
				_indices.append_array(PackedInt32Array([start + j, start + next, start + sides]))


## `loft`, but every plane stands alone and can be painted. A cut may end
## with a dictionary naming the mark, other and more of the band above it.
func facets(cuts: Array, shape: Array, xform := Transform3D.IDENTITY, cut_by := 0.25) -> void:
	if soft and shape.size() <= 8:
		shape = _worn(shape, 0.38 if tag == "hair" else cut_by)
	var rings := []
	for cut: Array in cuts:
		var forward: float = cut[5] if cut.size() > 5 else 0.0
		var across: float = cut[6] if cut.size() > 6 else 0.0
		var ring := {"at": [], "out": [], "colour": cut[3], "weights": cut[4]}
		if cut.size() > 7:
			ring.merge(cut[7])
		for q: Vector2 in shape:
			ring.at.append(Vector3(across + q.x * cut[1], cut[0], forward + q.y * cut[2]))
			ring.out.append(Vector3(q.x * maxf(cut[2], 0.001), 0.0, q.y * maxf(cut[1], 0.001)).normalized())
		rings.append(ring)
	_bands(rings, xform)


## Cut and sewn cloth rather than an axisymmetric loft. The broad front
## and back panels keep a small chamfer at the side seam. Bend the outline
## through the existing cut rows, with a few local sculpted folds; UV
## paint and the original skin weights are carried through unchanged.
func tailored(cuts: Array, fallback: Array, kind: String, xform := Transform3D.IDENTITY) -> void:
	if not soft:
		facets(cuts, fallback, xform)
		return
	var section := [
		Vector2(.98,.24), Vector2(.84,.60), Vector2(.49,.91), Vector2(-.49,.91),
		Vector2(-.84,.60), Vector2(-.98,.24), Vector2(-.98,-.24), Vector2(-.84,-.60),
		Vector2(-.49,-.91), Vector2(.49,-.91), Vector2(.84,-.60), Vector2(.98,-.24)]
	var rings := []
	for i in cuts.size():
		var cut: Array = cuts[i]
		var forward: float = cut[5] if cut.size() > 5 else 0.0
		var across: float = cut[6] if cut.size() > 6 else 0.0
		var ring := {"at": [], "out": [], "colour": cut[3], "weights": cut[4]}
		if cut.size() > 7:
			ring.merge(cut[7])
		var crease := 0.0
		if kind == "sleeve":
			# Alternate compression and release at the bent forearm;
			# leave the wrist, shoulder and upper sleeve seams quiet.
			crease = .055 if i == 3 or i == 6 else (-.055 if i == 4 or i == 7 else 0.0)
		elif kind == "trouser":
			crease = .075 if i == 1 or i == 3 else (-.045 if i == 2 else 0.0)
		elif kind == "torso":
			crease = .036 if i == 2 or i == 4 else (-.025 if i == 3 else 0.0)
		elif kind == "coat":
			crease = .055 if i == 1 else 0.0
		for j in section.size():
			var q: Vector2 = section[j]
			# The side seam is stiffer than the panel; small asymmetry in
			# the seam gives an angled fold. Preserve the front depth so
			# buttons, eyes of pockets and straps still sit on the cloth.
			var k := 1.0 + crease * (1.0 if j in [0,2,5,7,9,11] else -0.35)
			var lift := crease * float(cut[1]) * (1.0 if j in [0,1,2,8,9,11] else -0.5)
			ring.at.append(Vector3(across + q.x * cut[1] * k, cut[0] + lift, forward + q.y * cut[2] * k))
			ring.out.append(Vector3(q.x * maxf(cut[2], 0.001), 0.0, q.y * maxf(cut[1], 0.001)).normalized())
		rings.append(ring)
	_bands(rings, xform)
	if kind == "torso":
		torso_rings = rings

## Place a soft garment detail on the exact cut panels and skin weights.
## Each row [ring index, left fraction, right fraction] traces the panel
## between two corners. A shallow relief follows the bend of the cloth
## instead of floating as a straight rectangular bar.
func sewn_panel(rows: Array, colour: Color, relief := .002, behind := false) -> void:
	if torso_rings.is_empty() or rows.size() < 2:
		return
	var start := _vertices.size()
	for row: Array in rows:
		var r: Dictionary = torso_rings[row[0]]
		var left: Vector3 = r.at[3 if behind else 8]
		var right: Vector3 = r.at[2 if behind else 9]
		for x: float in [float(row[1]), float(row[2])]:
			var p := left.lerp(right, x)
			p.z += relief if behind else -relief
			_corner(p, Vector3.BACK if behind else Vector3.FORWARD, colour, r.weights, Transform3D.IDENTITY)
	for j in rows.size() - 1:
		var k := start + j * 2
		if behind:
			_indices.append_array(PackedInt32Array([k, k+2, k+1, k+1, k+2, k+3]))
		else:
			_indices.append_array(PackedInt32Array([k, k+1, k+2, k+1, k+3, k+2]))
	_tris(2 * (rows.size() - 1))


## An outline with each corner cut off, `by` of the way along its sides.
static func _worn(shape: Array, by := 0.25) -> Array:
	var out := []
	for i in shape.size():
		var p: Vector2 = shape[i]
		# Cut from a slightly larger shape, so nothing gets thinner.
		out.append(p.lerp(shape[(i + shape.size() - 1) % shape.size()], by) * (1.0 + by * 0.25))
		out.append(p.lerp(shape[(i + 1) % shape.size()], by) * (1.0 + by * 0.25))
	return out


## `sculpt`, but every plane stands alone and can be painted.
func carve(rows: Array, xform := Transform3D.IDENTITY) -> void:
	var rings := []
	for row: Array in rows:
		var ring := {"at": [], "out": [], "colour": row[2], "weights": row[3]}
		if row.size() > 4:
			ring.merge(row[4])
		var middle := Vector2.ZERO
		for q: Vector2 in row[1]:
			middle += q / float(row[1].size())
		for q: Vector2 in row[1]:
			var out := Vector3(q.x - middle.x, 0.0, q.y - middle.y)
			ring.at.append(Vector3(q.x, row[0], q.y))
			ring.out.append(out.normalized() if out.length() > 0.0001 else Vector3.FORWARD)
		rings.append(ring)
	_bands(rings, xform)


## A block of a few big planes: a tuft of hair, a bag, an ear.
func knob(radius: Vector3, at: Vector3, colour: Color, weights: Dictionary, sides := 4, turn := Vector3.ZERO) -> void:
	facets([[-radius.y, radius.x * 0.5, radius.z * 0.5, colour, weights], [0.0, radius.x, radius.z, colour, weights], [radius.y, radius.x * 0.45, radius.z * 0.45, colour, weights]], ring(sides), _placed(at, turn))


## A lock of hair: thick at the root, bending on its way to a point.
## `out` is the way the scalp faces there, so the lock lies flat against
## it, and `bend` pushes its middle off the straight line.
func lock(root: Vector3, tip: Vector3, width: float, thick: float, out: Vector3, colour: Color, weights: Dictionary, bend := Vector3.ZERO, tip_weights := {}) -> void:
	var along := tip - root
	var length := along.length()
	var y := along / length
	var x := y.cross(out)
	if x.length() < 0.2:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var xform := Transform3D(Basis(x, y, x.cross(y)), root)
	var b := xform.basis.inverse() * bend
	var end: Dictionary = weights if tip_weights.is_empty() else tip_weights
	facets([
		[-0.012, width * 0.75, thick * 0.7, colour, weights],
		[length * 0.3, width, thick, colour, weights, b.z * 0.7, b.x * 0.7],
		[length * 0.7, width * 0.62, thick * 0.7, colour, end, b.z, b.x],
		[length, 0.003, 0.003, colour, end, b.z * 0.2, b.x * 0.2],
	], ring(8 if soft else 4), xform)


## A box whose planes can be painted.
func slab(size: Vector3, at: Vector3, colour: Color, weights: Dictionary, turn := Vector3.ZERO) -> void:
	facets([[-size.y / 2.0, size.x * 0.7071, size.z * 0.7071, colour, weights], [size.y / 2.0, size.x * 0.7071, size.z * 0.7071, colour, weights]], ring(4), _placed(at, turn), 0.12)


## One flat plane, facing forward until `turn` (degrees) swings it, laid
## just proud of whatever is behind it: an eye, a button, a pocket, a zip.
## It is the cheapest detail there is: two triangles.
func patch(size: Vector2, at: Vector3, colour: Color, weights: Dictionary, id := 0, second := Color.BLACK, numbers := Vector2.ZERO, turn := Vector3.ZERO) -> void:
	var xform := _placed(at, turn)
	var keep := line
	line = 0.0
	var s := _vertices.size()
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_corner(Vector3(corner.x * size.x / 2.0, corner.y * size.y / 2.0, 0.0), Vector3.FORWARD, colour, weights, xform, corner * 0.5 + Vector2(0.5, 0.5), id, second, numbers)
	_indices.append_array(PackedInt32Array([s, s + 1, s + 2, s + 1, s + 3, s + 2]))
	line = keep
	_tris(2)


## Knocks every corner a little out of true, so nothing looks machined.
## Corners that share a place move together, so no seam opens.
func rough(amount: float, key := 0) -> void:
	for i in _vertices.size():
		var q := Vector3i((_vertices[i] * 1000.0).round())
		var push := Vector3.ZERO
		for axis in 3:
			push[axis] = float(posmod(hash(Vector4i(q.x, q.y, q.z, key + axis)), 20001)) / 10000.0 - 1.0
		_vertices[i] += push * amount


## The mesh on a skeleton, ready to draw. `material` is a painted one
## (`Look.paint`); its own colour is set aside for the colours at the
## corners.
func skinned(skeleton: Skeleton3D, material: ShaderMaterial) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh()
	material.set_shader_parameter("colour", Color.WHITE)
	instance.material_override = material
	instance.extra_cull_margin = 1.0
	skeleton.add_child(instance)
	instance.skeleton = NodePath("..")
	instance.skin = skeleton.create_skin_from_rest_transforms()
	return instance


## An offline-authored head or hair mesh can enter the same rig as the rest
## of the figure. Vertex colour carries a baked neutral occlusion factor;
## the roster supplies the actual pigment. Authored normals are retained.
func authored(data: Array, tint: Color, on: Dictionary, xform := Transform3D.IDENTITY, morph := {}, upper_on := {}, weights_at := Callable()) -> bool:
	if data.is_empty():
		return false
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var start := _vertices.size()
	for i in verts.size():
		var shade := sqrt(clampf(colors[i].r, 0.0, 1.0)) if i < colors.size() else 1.0
		var v := verts[i]
		var weights: Dictionary = weights_at.call(v) if weights_at.is_valid() else on
		if not upper_on.is_empty():
			var t := smoothstep(0.10, 0.19, v.y)
			weights = {}
			for bone in on:
				weights[bone] = float(on[bone]) * (1.0 - t)
			for bone in upper_on:
				weights[bone] = float(weights.get(bone, 0.0)) + float(upper_on[bone]) * t
		if not morph.is_empty():
			var lower := 1.0 - smoothstep(0.04, 0.12, v.y)
			var jaw := float(morph.get("jaw", 1.0))
			var cheek := float(morph.get("cheek", 1.0))
			var chin := float(morph.get("chin", 1.0))
			v.x *= lerpf(1.0, jaw, lower * 0.65)
			v.x *= lerpf(1.0, cheek, maxf(0.0, 1.0 - absf(v.y - 0.085) / 0.045) * 0.30)
			v.z -= 0.009 * (chin - 1.0) * lower
			var tip := maxf(0.0, 1.0 - absf(v.x) / 0.024) * maxf(0.0, 1.0 - absf(v.y - 0.102) / 0.024)
			if v.z < -0.075:
				v.z -= 0.012 * (float(morph.get("nose", 1.0)) - 1.0) * tip
		_corner(v, norms[i], tint * Color(shade, shade, shade, 1.0), weights, xform)
		_authored_normals[start + i] = true
	for i: int in indices:
		_indices.append(start + i)
	_tris(indices.size() / 3)
	return true


## Turns every corner to face the way the shape does there, taking in the
## planes that meet it unless they turn sharply away.
func _smooth() -> void:
	var at := {}
	var ways := PackedVector3Array()
	ways.resize(_vertices.size())
	for i in range(0, _indices.size(), 3):
		var a := _indices[i]
		var b := _indices[i + 1]
		var c := _indices[i + 2]
		var n := (_vertices[c] - _vertices[a]).cross(_vertices[b] - _vertices[a])
		if n.length_squared() < 1e-14:
			continue
		for k: int in [a, b, c]:
			ways[k] += n
	for i in _vertices.size():
		var key := Vector3i((_vertices[i] * 2000.0).round())
		if at.has(key):
			at[key].append(ways[i])
		else:
			at[key] = [ways[i]]
	for i in _vertices.size():
		if _authored_normals.has(i):
			continue
		var own := ways[i].normalized()
		if own == Vector3.ZERO:
			continue
		var sum := Vector3.ZERO
		for way: Vector3 in at[Vector3i((_vertices[i] * 2000.0).round())]:
			if way.normalized().dot(own) > 0.73:
				sum += way.normalized()
		_normals[i] = sum.normalized()


func mesh() -> ArrayMesh:
	if soft:
		_smooth()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_BONES] = _bones
	arrays[Mesh.ARRAY_WEIGHTS] = _weights
	arrays[Mesh.ARRAY_INDEX] = _indices
	arrays[Mesh.ARRAY_TEX_UV] = _faces
	arrays[Mesh.ARRAY_TEX_UV2] = _mores
	arrays[Mesh.ARRAY_CUSTOM0] = _marks
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out
