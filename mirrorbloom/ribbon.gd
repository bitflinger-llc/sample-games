extends RefCounted
## Turns a stroke's points into one mesh, and holds that mesh once for every
## mirror. The graphics chip draws all the copies together, so a stroke that is
## finished costs the game nothing more. While a finger still paints, only the
## newest end of its line is worked out again.

const FEATHER := 2.6            # how soft an edge is, in page units

var mesh := ArrayMesh.new()
var copies := MultiMesh.new()

var _brush := {}
var _wide := 10.0
var _colour := Color.WHITE
var _points := PackedVector2Array()
var _done := false
var _spots := PackedVector2Array()     # along the smoothed line
var _ways := PackedVector2Array()      # which way it runs there
var _along := PackedFloat32Array()     # how far from the start
var _settled := 0                      # spots that later points can't move
var _segments := 0
var _verts := PackedVector2Array()
var _shades := PackedColorArray()
var _marks := PackedVector2Array()     # texture places, for a brush's shader
var _order := PackedInt32Array()


func _init(brush: Dictionary, wide: float, colour: Color, wedges: int, flip: bool) -> void:
	_brush = brush
	_wide = wide
	_colour = Color(colour, colour.a * float(brush.get("alpha", 1.0)))
	copies.transform_format = MultiMesh.TRANSFORM_2D
	copies.mesh = mesh
	copies.instance_count = wedges * (2 if flip else 1)
	for i in copies.instance_count:
		var turn := Transform2D(TAU * (i / 2 if flip else i) / wedges, Vector2.ZERO)
		copies.set_instance_transform_2d(i, turn.scaled_local(Vector2(1, -1 if flip and i % 2 == 1 else 1)))


## Make the mesh for these points. `done` when no more will come.
func shape(points: PackedVector2Array, done: bool) -> void:
	_points = points
	_done = done
	var kept := _settled
	_smooth()
	# A plain line keeps what is settled: four corners a spot, and three
	# strips between one spot and the next. The rest is laid again.
	var line: bool = not _brush.has("stamp") and not (_brush.get("fill", false) and done)
	var spots := kept if line else 0
	_verts.resize(spots * 4)
	_shades.resize(spots * 4)
	_marks.resize(spots * 4)
	_order.resize(maxi(0, spots - 1) * 18)
	if _brush.get("fill", false) and done and _spots.size() > 2:
		_fill()
	elif _brush.has("stamp"):
		_stamps()
	else:
		_line(spots)
	mesh.clear_surfaces()
	if _order.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_COLOR] = _shades
	arrays[Mesh.ARRAY_TEX_UV] = _marks
	arrays[Mesh.ARRAY_INDEX] = _order
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## A curve through every point (Catmull-Rom).
func _smooth() -> void:
	_spots.resize(_settled)
	_ways.resize(_settled)
	_along.resize(_settled)
	var last := _points.size() - 1
	if last < 1:
		_spots = _points.duplicate()
		_ways = PackedVector2Array([Vector2.RIGHT])
		_along = PackedFloat32Array([0.0])
		return
	for i in range(_segments, last):
		var a := _points[i]
		var b := _points[i + 1]
		var before := _points[i - 1] if i > 0 else a - (b - a)
		var after := _points[i + 2] if i + 2 <= last else b + (b - a)
		var parts := clampi(int(a.distance_to(b) / 14.0) + 1, 1, 12)
		for k in range(0, parts + (1 if i == last - 1 else 0)):
			var t := k / float(parts)
			var spot := a.cubic_interpolate(b, before, after, t)
			var way := a.cubic_interpolate(b, before, after, minf(1.0, t + 0.05)) - a.cubic_interpolate(b, before, after, maxf(0.0, t - 0.05))
			_along.append(_along[-1] + _spots[-1].distance_to(spot) if not _spots.is_empty() else 0.0)
			_spots.append(spot)
			_ways.append(way.normalized() if way.length() > 0.001 else (b - a).normalized())
		if i + 2 <= last and not _done:
			_segments = i + 1
			_settled = _spots.size()


func _corner(at: Vector2, alpha: float, mark: Vector2) -> int:
	_verts.append(at)
	_shades.append(Color(_colour, _colour.a * alpha))
	_marks.append(mark)
	return _verts.size() - 1


func _line(from: int) -> void:
	var half := _wide * 0.5
	var soft := float(_brush.get("soft", 0.0))
	var taper := float(_brush.get("taper", 0.0))
	var whole := _along[-1]
	var run := minf(_wide * 14.0, maxf(whole * 0.45, 1.0)) if _done else _wide * 14.0
	if _spots.size() == 1:
		_disc(_spots[0], half, soft)
		return
	for i in range(from, _spots.size()):
		var at := half
		if taper > 0.0:
			var near := _along[i] / run
			if _done:
				near = minf(near, (whole - _along[i]) / run)
			at *= 1.0 - taper * (1.0 - smoothstep(0.0, 1.0, near))
		var side := _ways[i].orthogonal()
		var core := maxf(0.0, at - FEATHER * 0.5) * (1.0 - soft)
		var edge := at + FEATHER * 0.5
		var u := _along[i] / _wide
		_corner(_spots[i] - side * edge, 0.0, Vector2(u, 0.0))
		_corner(_spots[i] - side * core, 1.0, Vector2(u, 0.5 - 0.5 * core / edge))
		_corner(_spots[i] + side * core, 1.0, Vector2(u, 0.5 + 0.5 * core / edge))
		var to := _corner(_spots[i] + side * edge, 0.0, Vector2(u, 1.0))
		if i > 0:
			for strip in 3:
				var here := to - 3 + strip
				_order.append_array(PackedInt32Array([here - 4, here - 3, here, here - 3, here + 1, here]))
	if taper == 0.0:
		_cap(_spots[0], -_ways[0], half, soft)
		_cap(_spots[-1], _ways[-1], half, soft)
	if soft == 0.0 and _colour.a >= 1.0 and taper == 0.0:
		# A round joint wherever the line turns sharply.
		for i in range(1, _spots.size()):
			if _ways[i].dot(_ways[i - 1]) < 0.5:
				_disc(_spots[i], half, 0.0)


func _cap(at: Vector2, way: Vector2, half: float, soft: float) -> void:
	_round(at, way.angle() - PI / 2, PI, half, soft)


func _disc(at: Vector2, half: float, soft: float) -> void:
	_round(at, 0.0, TAU, half, soft)


func _round(at: Vector2, from: float, sweep: float, half: float, soft: float) -> void:
	var core := maxf(0.0, half - FEATHER * 0.5) * (1.0 - soft)
	var edge := half + FEATHER * 0.5
	var parts := clampi(int(half * sweep / 12.0), 4, 24)
	var middle := _corner(at, 1.0, Vector2(0, 0.5))
	for i in parts + 1:
		var out := Vector2.from_angle(from + sweep * i / parts)
		_corner(at + out * core, 1.0, Vector2(0, 0.5))
		var rim := _corner(at + out * edge, 0.0, Vector2(0, 1.0))
		if i > 0:
			_order.append_array(PackedInt32Array([middle, rim - 3, rim - 1, rim - 3, rim - 2, rim, rim - 3, rim, rim - 1]))


## One shape after another along the line, like a rubber stamp.
func _stamps() -> void:
	var gap := maxf(4.0, _wide * float(_brush.get("gap", 2.0)))
	var next := 0.0
	var side := 1.0
	for i in _spots.size():
		if _along[i] + 0.001 < next:
			continue
		next = _along[i] + gap
		if str(_brush.stamp) == "leaf":
			_leaf(_spots[i], _ways[i].rotated(side * 0.75), _wide * 2.6, _wide * 0.62)
			side = -side
		else:
			_disc(_spots[i], _wide * 0.62, 0.0)


func _leaf(at: Vector2, way: Vector2, long: float, half: float) -> void:
	var middle := _corner(at + way * long * 0.5, 1.0, Vector2(0.5, 0.5))
	var ring: Array[int] = []
	for i in 12:
		var t := i / 12.0
		var along := t * 2.0 if t <= 0.5 else 2.0 - t * 2.0
		var out := sin(along * PI) * half * (1.0 if t <= 0.5 else -1.0)
		ring.append(_corner(at + way * long * along + way.orthogonal() * out, 1.0, Vector2(along, 0.5)))
	for i in 12:
		_order.append_array(PackedInt32Array([middle, ring[i], ring[(i + 1) % 12]]))


## The inside of the line, as if its ends met. Coloured glass.
func _fill() -> void:
	var round_it := _spots.duplicate()
	while round_it.size() > 3 and round_it[0].distance_to(round_it[-1]) < 2.0:
		round_it.remove_at(round_it.size() - 1)
	var order := Geometry2D.triangulate_polygon(round_it)
	if order.is_empty():
		# The line crosses itself: fill all that it goes round.
		round_it = Geometry2D.convex_hull(round_it)
		if round_it.size() > 1:
			round_it.remove_at(round_it.size() - 1)
		order = Geometry2D.triangulate_polygon(round_it)
	for spot in round_it:
		_corner(spot, 1.0, spot / 1000.0)
	_order.append_array(order)
