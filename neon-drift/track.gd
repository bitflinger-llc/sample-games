extends RefCounted
## The circuit: one closed loop around the origin, described by its distance
## from the centre at every angle. Everything that needs to know where the
## road is (walls, cells, rivals, lap counting) asks this file.

const HALF_WIDTH := 5.5
const SEGMENTS := 120


## Distance from the centre to the middle of the road at `angle`.
static func radius(angle: float) -> float:
	return 44.0 + 10.0 * sin(3.0 * angle) + 5.0 * cos(2.0 * angle)


## A point on the road. `lane` runs from -1 (inside wall) to 1 (outside wall).
static func point(angle: float, lane := 0.0) -> Vector3:
	var r := radius(angle)
	var centre := Vector3(cos(angle) * r, 0, sin(angle) * r)
	return centre + side(angle) * lane * HALF_WIDTH


## The way the race runs at `angle`: angles count down, so the start faces up
## the screen.
static func forward(angle: float) -> Vector3:
	var step := 0.01
	var a := Vector3(cos(angle) * radius(angle), 0, sin(angle) * radius(angle))
	var b := Vector3(cos(angle - step) * radius(angle - step), 0, sin(angle - step) * radius(angle - step))
	return (b - a).normalized()


## Unit vector across the road, pointing away from the centre.
static func side(angle: float) -> Vector3:
	var f := forward(angle)
	var out := Vector3(-f.z, 0, f.x)
	return out if out.dot(Vector3(cos(angle), 0, sin(angle))) > 0.0 else -out


static func angle_of(at: Vector3) -> float:
	return atan2(at.z, at.x)
