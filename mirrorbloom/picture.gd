extends RefCounted
## A picture, kept as plain data: {name, paper, dials, strokes}. The page is a
## square from -1000 to 1000 both ways, whatever the size of the screen.
##
## A stroke is {brush, colour, wide, wedges, flip, points}, and never changes
## once it is finished, so an undo only has to keep a list of them.

const HALF := 1000.0
const FIRST := ["Moon", "Honey", "Winter", "Velvet", "Little", "Secret", "Golden", "Sleepy", "Paper", "Coral", "Midnight", "Misty"]
const SECOND := ["rose", "star", "wheel", "window", "thistle", "crown", "daisy", "lantern", "shell", "compass", "clover", "web"]


static func fresh(paper: String, dials: Dictionary, named: String) -> Dictionary:
	return {"name": named, "paper": paper, "dials": dials.duplicate(), "strokes": []}


static func a_name(taken: Array) -> String:
	for i in 40:
		var made: String = "%s %s" % [FIRST[randi() % FIRST.size()], SECOND[randi() % SECOND.size()]]
		if not made in taken:
			return made
	return "Another picture"


## How much of a save it takes, in points. Each stroke costs a few by itself.
static func weight(picture: Dictionary) -> int:
	var total := 0
	for stroke: Dictionary in picture.strokes:
		total += (stroke.points as PackedVector2Array).size() + 8
	return total


## Fewer points for the same line: any that lie within `near` of it can go.
static func fewer(points: PackedVector2Array, near := 1.6) -> PackedVector2Array:
	if points.size() < 3:
		return points
	var keep := PackedByteArray()
	keep.resize(points.size())
	keep[0] = 1
	keep[-1] = 1
	var spans: Array = [Vector2i(0, points.size() - 1)]
	while not spans.is_empty():
		var span: Vector2i = spans.pop_back()
		var most := near
		var at := -1
		for i in range(span.x + 1, span.y):
			var off := points[i].distance_to(Geometry2D.get_closest_point_to_segment(points[i], points[span.x], points[span.y]))
			if off > most:
				most = off
				at = i
		# A long straight run keeps a point here and there, so the curve
		# through them has nowhere to swing.
		if at < 0 and span.y - span.x > 1 and points[span.x].distance_to(points[span.y]) > 260.0:
			at = (span.x + span.y) / 2
		if at > 0:
			keep[at] = 1
			spans.append(Vector2i(span.x, at))
			spans.append(Vector2i(at, span.y))
	var out := PackedVector2Array()
	for i in points.size():
		if keep[i] == 1:
			out.append(points[i])
	return out


# --- Saving --------------------------------------------------------------------

static func pack(picture: Dictionary) -> Dictionary:
	return {"name": picture.name, "paper": picture.paper, "dials": picture.dials.duplicate(), "strokes": picture.strokes.map(_pack_stroke)}


## A stroke as one short piece of text: a save has room for only so much.
static func _pack_stroke(stroke: Dictionary) -> String:
	var letters := PackedByteArray()
	for point: Vector2 in stroke.points:
		for value in [point.x, point.y]:
			var whole := clampi(roundi((value + HALF) * 2.0), 0, 4095)
			letters.append(_letter(whole / 64))
			letters.append(_letter(whole % 64))
	return "|".join([stroke.brush, stroke.colour, "%.1f" % stroke.wide, str(stroke.wedges), "1" if stroke.flip else "0", letters.get_string_from_ascii()])


## 64 plain letters from 0 to p, without the backslash. Two of them hold a
## place to the nearest half unit, which is less than a pixel.
static func _letter(value: int) -> int:
	return 48 + value + int(value >= 44)


## What can be used of a picture from a save, or null when there is none.
static func unpack(from: Variant, base: Dictionary, brushes: Array, dials: Array, most: int) -> Variant:
	if not from is Dictionary or not from.get("strokes") is Array:
		return null
	var out: Dictionary = base.duplicate(true)
	if from.get("name") is String and from.name.strip_edges() != "":
		out.name = str(from.name).left(40)
	if from.get("paper") is String and Color.html_is_valid(from.paper):
		out.paper = from.paper
	if from.get("dials") is Dictionary:
		for dial: Dictionary in dials:
			var value: Variant = from.dials.get(dial.key)
			if (value is int or value is float) and is_finite(value):
				out.dials[dial.key] = clampf(value, dial.low, dial.high)
	var total := 0
	for one in from.strokes:
		var stroke := _unpack_stroke(one, brushes)
		if stroke.is_empty():
			continue
		total += stroke.points.size()
		if total > most:
			break
		out.strokes.append(stroke)
	return out


static func _unpack_stroke(from: Variant, brushes: Array) -> Dictionary:
	if not from is String:
		return {}
	var parts: PackedStringArray = from.split("|")
	if parts.size() != 6 or not (parts[1] == "paper" or Color.html_is_valid(parts[1])) or not parts[2].is_valid_float() or not parts[3].is_valid_int():
		return {}
	var letters := parts[5].to_ascii_buffer()
	if letters.is_empty() or letters.size() % 4 != 0:
		return {}
	var values: Array[int] = []
	for letter in letters:
		if letter < 48 or letter > 112 or letter == 92:
			return {}
		values.append(letter - 48 - int(letter > 92))
	var points := PackedVector2Array()
	for i in range(0, values.size(), 4):
		points.append(Vector2(values[i] * 64 + values[i + 1], values[i + 2] * 64 + values[i + 3]) / 2.0 - Vector2.ONE * HALF)
	return {"brush": parts[0] if parts[0] in brushes else brushes[0], "colour": parts[1], "wide": clampf(parts[2].to_float(), 1.0, 400.0),
		"wedges": clampi(parts[3].to_int(), 1, 48), "flip": parts[4] == "1", "points": points}
