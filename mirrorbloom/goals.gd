extends RefCounted
## Whether a project's goal is met by the picture as it stands. A goal is data:
## {say, kind, ...}, and asks for a way of working to be tried. Nothing here
## judges how a picture looks.
##
##   strokes  at least `least` (and at most `most`) strokes. Only those with
##            `brush` (a name), `mirrors`, `wide` (at least), `thin` (at most),
##            `short` (at most so long) or `ring` (all of it between two
##            distances from the middle) count, when those are given
##   mirrors, colours, brushes, widths   at least `least` and at most `most`
##            different ones used
##   empty    no ink from `ring[0]` to `ring[1]` from the middle
##   reach    ink at least `far` from the middle
##   follow   the line `line` has been painted along, with `mirrors` mirrors
##   over     at least `least` strokes of `brush` lie over an earlier stroke
##            that isn't one of them
##   turns    the brush changes at least `least` times from stroke to stroke
##   paper    the paper isn't the one it began with
##   dial     the dial `key` is from `low` to `high`
##   watch    the picture was watched painting itself since the rest was done

const FOLLOWED := 0.8


static func met(goal: Dictionary, picture: Dictionary, start: Dictionary, watched: bool) -> bool:
	# The rubber takes ink away, so it only counts where it is asked for.
	var strokes: Array = picture.strokes
	var ink := strokes.filter(func(stroke: Dictionary) -> bool: return stroke.colour != "paper")
	match str(goal.kind):
		"strokes":
			var count := (strokes if goal.has("brush") else ink).filter(_fits.bind(goal)).size()
			return count >= int(goal.get("least", 0)) and count <= int(goal.get("most", 100000))
		"mirrors", "colours", "brushes", "widths":
			var what: String = {"mirrors": "wedges", "colours": "colour", "brushes": "brush", "widths": "wide"}[goal.kind]
			var seen := {}
			for stroke: Dictionary in ink:
				seen[stroke[what]] = true
			return seen.size() >= int(goal.get("least", 1)) and seen.size() <= int(goal.get("most", 100000))
		"empty":
			return not ink.any(func(stroke: Dictionary) -> bool: return _enters(stroke, goal.ring[0], goal.ring[1]))
		"reach":
			return ink.any(func(stroke: Dictionary) -> bool: return _far(stroke) >= float(goal.far))
		"follow":
			return followed(goal, ink) >= FOLLOWED
		"over":
			var under := false
			var count := 0
			for stroke: Dictionary in strokes:
				if stroke.brush == goal.brush:
					count += int(under)
				else:
					under = true
			return count >= int(goal.least)
		"turns":
			var turns := 0
			for i in range(1, ink.size()):
				turns += int(ink[i].brush != ink[i - 1].brush)
			return turns >= int(goal.least)
		"paper":
			return picture.paper != start.paper
		"dial":
			var value: float = picture.dials.get(goal.key, 0.0)
			return value >= float(goal.get("low", -INF)) and value <= float(goal.get("high", INF))
		"watch":
			return watched
	return false


static func _fits(stroke: Dictionary, goal: Dictionary) -> bool:
	if goal.has("brush") and stroke.brush != goal.brush:
		return false
	if goal.has("mirrors") and stroke.wedges != int(goal.mirrors):
		return false
	if goal.has("wide") and stroke.wide < float(goal.wide) or goal.has("thin") and stroke.wide > float(goal.thin):
		return false
	if goal.has("short") and long(stroke) > float(goal.short):
		return false
	if goal.has("long") and long(stroke) < float(goal.long):
		return false
	if goal.has("ring"):
		for point: Vector2 in stroke.points:
			if point.length() < goal.ring[0] or point.length() > goal.ring[1]:
				return false
	return true


static func long(stroke: Dictionary) -> float:
	var total := 0.0
	for i in range(1, stroke.points.size()):
		total += stroke.points[i].distance_to(stroke.points[i - 1])
	return total


static func _far(stroke: Dictionary) -> float:
	var far := 0.0
	for point: Vector2 in stroke.points:
		far = maxf(far, point.length())
	return far


static func _enters(stroke: Dictionary, from: float, to: float) -> bool:
	var points: PackedVector2Array = stroke.points
	for i in points.size():
		var far := points[i].length()
		if far >= from and far <= to:
			return true
		if i > 0:
			var near := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, points[i - 1], points[i]).length()
			var most := maxf(far, points[i - 1].length())
			if near <= to and most >= from:
				return true
	return false


## How much of a line has been painted along, 0 to 1. Any of its mirrors will
## do, so every point is first folded into the same wedge.
static func followed(goal: Dictionary, strokes: Array) -> float:
	var mirrors := int(goal.mirrors)
	var near: float = goal.get("near", 60.0)
	var line: Array = goal.line
	var spots: Array = []
	for i in range(1, line.size()):
		for k in 6:
			spots.append(fold(Vector2(line[i - 1][0], line[i - 1][1]).lerp(Vector2(line[i][0], line[i][1]), k / 6.0), mirrors))
	var found := {}
	for stroke: Dictionary in strokes:
		if stroke.wedges != mirrors:
			continue
		var points: PackedVector2Array = stroke.points
		for i in points.size():
			var last := points[maxi(0, i - 1)]
			var parts := maxi(1, int(points[i].distance_to(last) / 25.0))
			for k in parts:
				var at := fold(last.lerp(points[i], (k + 1.0) / parts), mirrors)
				for s in spots.size():
					if not found.has(s) and at.distance_to(spots[s]) < near:
						found[s] = true
	return found.size() / float(maxi(1, spots.size()))


static func fold(point: Vector2, mirrors: int) -> Vector2:
	var wedge := TAU / mirrors
	var turn := fposmod(point.angle(), wedge)
	return Vector2.from_angle(minf(turn, wedge - turn)) * point.length()
