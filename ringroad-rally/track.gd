extends RefCounted
## The circuit's shape: an ellipse. Shared by the layer, the kart and rivals.

const A := 62.0
const B := 38.0
const HALF_WIDTH := 6.5


## The point on the centre line at angle `t`. Karts drive with `t` falling.
static func point(t: float, offset := 0.0) -> Vector3:
	return Vector3(cos(t) * (A + offset), 0, sin(t) * (B + offset))


static func angle_of(at: Vector3) -> float:
	return atan2(at.z / B, at.x / A)


static func on_road(at: Vector3) -> bool:
	var nearest := point(angle_of(at))
	return Vector2(at.x - nearest.x, at.z - nearest.z).length() < HALF_WIDTH
