extends RefCounted
## The loop's shape: an oval with three gentle bulges, sampled into points.
## Shared by the layer, the skimmers and the bots. `t` runs from 0 to 1 once
## round the loop, in the direction of the race; the start line is at 0.

const SAMPLES := 160
const HALF_WIDTH := 7.0
const PADS := [0.2, 0.52, 0.8]

static var _points := PackedVector3Array()


## The centre line at `t`, nudged `offset` metres to the right of the way on.
static func point(t: float, offset := 0.0) -> Vector3:
	var a := TAU * t
	var r := 1.0 + 0.14 * sin(3.0 * a)
	var at := Vector3(cos(a) * 48.0 * r, 0, sin(a) * 32.0 * r)
	if offset != 0.0:
		var way := direction(t)
		at += Vector3(-way.z, 0, way.x) * offset
	return at


## The way the race goes at `t`, one metre long.
static func direction(t: float) -> Vector3:
	return (point(t + 0.001) - point(t)).normalized()


## The heading that faces the way on at `t` (forward is -sin, -cos).
static func heading_at(t: float) -> float:
	var way := direction(t)
	return atan2(-way.x, -way.z)


static func _samples() -> PackedVector3Array:
	if _points.is_empty():
		for i in SAMPLES:
			_points.append(point(float(i) / SAMPLES))
	return _points


## The nearest `t` on the centre line to `at`.
static func nearest(at: Vector3) -> float:
	var points := _samples()
	var best := 0
	var best_gap := INF
	for i in points.size():
		var gap := Vector2(points[i].x - at.x, points[i].z - at.z).length_squared()
		if gap < best_gap:
			best_gap = gap
			best = i
	return float(best) / SAMPLES


## How far `at` is from the centre line, in metres.
static func off_centre(at: Vector3) -> float:
	var centre := point(nearest(at))
	return Vector2(at.x - centre.x, at.z - centre.z).length()


static func on_road(at: Vector3) -> bool:
	return off_centre(at) < HALF_WIDTH


## The grid: where the racer in `slot` starts, behind the line.
static func grid(slot: int) -> Vector3:
	var row := slot / 2
	var side := -2.8 if slot % 2 == 0 else 2.8
	return point(1.0 - 0.018 - 0.022 * row, side)
