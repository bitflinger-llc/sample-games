extends RefCounted
## Every kind of fish in Reedmere: the list the `fish` rule starts with, what
## to use for anything a game's own list leaves out, and how each is drawn.

## The first four are the lake of the quick outing, with the numbers they have
## always had. The rest have a `count` of 0: the quick outing leaves them out,
## and the season's outings say for themselves how many swim.
static func first_list() -> Array:
	return [
		{"name": "minnow", "colour": "f6b93b", "depth": [0.08, 0.35], "speed": 150.0, "length": 34.0, "points": 5, "count": 7,
			"cm": 0.25, "shape": "minnow", "taste": {"bread": 0.8, "worm": 0.9, "fly": 0.6}, "fight": "none", "nibbles": 1,
			"about": "Travels in a crowd and has never once agreed on a direction."},
		{"name": "perch", "colour": "2ee6c5", "depth": [0.3, 0.6], "speed": 110.0, "length": 54.0, "points": 15, "count": 5,
			"cm": 0.5, "shape": "perch", "taste": {"worm": 1.0, "spoon": 0.7, "bread": 0.15}, "fight": "dart", "nibbles": 2,
			"about": "Wears its stripes to every occasion. Curious about worms, and about you."},
		{"name": "bream", "colour": "c9bfff", "depth": [0.5, 0.8], "speed": 85.0, "length": 72.0, "points": 30, "count": 4,
			"cm": 0.62, "shape": "bream", "taste": {"bread": 1.0, "worm": 0.28}, "fight": "heavy", "nibbles": 3,
			"about": "Wide as a dinner plate and just as hard to hurry. It dives when it is cross."},
		{"name": "old pike", "colour": "e3386b", "depth": [0.8, 0.96], "speed": 60.0, "length": 110.0, "points": 80, "count": 2,
			"cm": 0.85, "shape": "pike", "taste": {"spoon": 1.0, "worm": 0.12}, "fight": "pike", "nibbles": 1,
			"about": "Waits like a fallen branch. The branch has teeth and excellent patience."},
		{"name": "gudgeon", "colour": "e0b070", "depth": [0.8, 0.96], "speed": 60.0, "length": 38.0, "points": 8, "count": 0,
			"cm": 0.36, "shape": "gudgeon", "taste": {"worm": 0.9, "bread": 0.4}, "fight": "none", "nibbles": 2,
			"about": "Sweeps the bottom with its whiskers, and leaves it no tidier."},
		{"name": "roach", "colour": "8fb7ff", "depth": [0.25, 0.55], "speed": 115.0, "length": 50.0, "points": 12, "count": 0,
			"cm": 0.5, "shape": "roach", "taste": {"bread": 1.0, "worm": 0.25}, "fight": "dart", "nibbles": 3,
			"about": "Red fins, nervous manners. If one leaves, they all remember somewhere to be."},
		{"name": "rudd", "colour": "ffb35c", "depth": [0.08, 0.28], "speed": 120.0, "length": 50.0, "points": 14, "count": 0,
			"cm": 0.52, "shape": "rudd", "taste": {"fly": 1.0, "bread": 0.6}, "fight": "leap", "nibbles": 2,
			"about": "Looks up all day. Anything that lands on the water is probably lunch."},
		{"name": "trout", "colour": "8ce0b0", "depth": [0.25, 0.55], "speed": 45.0, "length": 66.0, "points": 35, "count": 0,
			"cm": 0.62, "shape": "trout", "taste": {"fly": 1.0, "worm": 0.18, "spoon": 0.5}, "fight": "leaper", "nibbles": 1, "habit": "holds",
			"about": "Picks one good place in the current and dares the river to move it."},
		{"name": "grayling", "colour": "b39cff", "depth": [0.42, 0.7], "speed": 60.0, "length": 60.0, "points": 28, "count": 0,
			"cm": 0.6, "shape": "grayling", "taste": {"worm": 0.3, "fly": 0.9}, "fight": "leap", "nibbles": 2, "habit": "holds",
			"about": "Raises a fin like a sail and pretends the wind did it."},
		{"name": "tench", "colour": "4fc88a", "depth": [0.66, 0.92], "speed": 50.0, "length": 68.0, "points": 40, "count": 0,
			"cm": 0.6, "shape": "tench", "taste": {"worm": 1.0, "bread": 0.4}, "fight": "weeder", "nibbles": 3,
			"about": "Round, green and shy. Knows every stem in the weed by name."},
		{"name": "eel", "colour": "8a9bd8", "depth": [0.74, 0.95], "speed": 55.0, "length": 100.0, "points": 45, "count": 0,
			"cm": 0.7, "shape": "eel", "taste": {"worm": 1.0, "bread": 0.15}, "fight": "twist", "nibbles": 2,
			"about": "One long muscle with an opinion. It ties itself in knots to make a point."},
		{"name": "zander", "colour": "c8f0e4", "depth": [0.5, 0.88], "speed": 95.0, "length": 88.0, "points": 60, "count": 0,
			"cm": 0.8, "shape": "zander", "taste": {"spoon": 1.0, "worm": 0.15}, "fight": "hunter", "nibbles": 1,
			"about": "Eyes like two moons. It sees you long before you see it."},
		{"name": "Old Mossback", "colour": "d9a441", "depth": [0.82, 0.93], "speed": 40.0, "length": 150.0, "points": 200, "count": 0,
			"cm": 0.7, "shape": "carp", "taste": {"bread": 1.0}, "fight": "legend", "nibbles": 3, "legend": true, "article": "",
			"about": "Older than the jetty. Has met every bait on the lake, and still likes bread."},
	]


## What a fish has when its line in the list doesn't say.
const PLAIN := {
	"name": "fish", "colour": "c9bfff", "depth": [0.3, 0.7], "speed": 90.0, "length": 56.0, "points": 10, "count": 0,
	"cm": 0.6, "shape": "", "taste": {}, "fight": "", "nibbles": 2, "habit": "", "legend": false, "article": null, "about": "Nobody has written about this one yet.",
}

## Body plans, in parts of the fish's length: how far the back and the belly
## bulge, where the bulge sits (under 1 is nearer the head), how thick the tail
## stem is, the tail (length, spread, fork), the fins on the back and under the
## belly as [from, to, height, lean], and marks.
const SHAPES := {
	"minnow": {"back": 0.1, "belly": 0.1, "hump": 0.8, "stem": 0.03, "tail": [0.16, 0.12, 0.09], "top": [[0.02, -0.12, 0.09, 0.05]], "under": [[-0.08, -0.2, 0.06, 0.04]], "marks": "line"},
	"gudgeon": {"back": 0.13, "belly": 0.07, "hump": 0.6, "stem": 0.03, "tail": [0.16, 0.13, 0.07], "top": [[0.06, -0.08, 0.12, 0.06]], "under": [[-0.02, -0.12, 0.07, 0.04]], "marks": "spots", "whiskers": true},
	"perch": {"back": 0.2, "belly": 0.15, "hump": 0.68, "stem": 0.04, "tail": [0.17, 0.15, 0.06], "top": [[0.2, -0.06, 0.16, 0.0], [-0.08, -0.24, 0.1, 0.04]], "under": [[-0.08, -0.22, 0.1, 0.05], [0.12, 0.02, 0.09, 0.06]], "marks": "stripes", "fins": "ff8a5c"},
	"roach": {"back": 0.17, "belly": 0.16, "hump": 0.75, "stem": 0.04, "tail": [0.19, 0.17, 0.12], "top": [[0.04, -0.1, 0.16, 0.08]], "under": [[-0.1, -0.24, 0.09, 0.05], [0.06, -0.02, 0.09, 0.06]], "marks": "scales", "fins": "ff6b7a"},
	"rudd": {"back": 0.19, "belly": 0.2, "hump": 0.82, "stem": 0.04, "tail": [0.2, 0.18, 0.13], "top": [[-0.08, -0.2, 0.15, 0.08]], "under": [[-0.12, -0.26, 0.11, 0.05], [0.04, -0.05, 0.1, 0.06]], "marks": "scales", "fins": "ff5d5d"},
	"trout": {"back": 0.14, "belly": 0.13, "hump": 0.75, "stem": 0.05, "tail": [0.15, 0.15, 0.03], "top": [[0.06, -0.08, 0.12, 0.05], [-0.22, -0.27, 0.05, 0.04]], "under": [[-0.14, -0.24, 0.08, 0.05], [0.0, -0.06, 0.07, 0.05]], "marks": "spots"},
	"grayling": {"back": 0.14, "belly": 0.12, "hump": 0.72, "stem": 0.04, "tail": [0.18, 0.16, 0.11], "top": [[0.18, -0.1, 0.24, 0.12]], "under": [[-0.12, -0.22, 0.08, 0.05], [0.02, -0.05, 0.08, 0.05]], "marks": "line"},
	"bream": {"back": 0.29, "belly": 0.24, "hump": 0.7, "stem": 0.045, "tail": [0.2, 0.22, 0.14], "top": [[0.0, -0.1, 0.17, 0.1]], "under": [[-0.04, -0.27, 0.12, 0.08], [0.12, 0.05, 0.09, 0.06]], "marks": "scales"},
	"tench": {"back": 0.19, "belly": 0.18, "hump": 0.76, "stem": 0.09, "tail": [0.16, 0.16, 0.0], "top": [[0.05, -0.1, 0.15, 0.03]], "under": [[-0.1, -0.22, 0.11, 0.03], [0.08, 0.0, 0.12, 0.05]], "marks": "none", "round": true},
	"zander": {"back": 0.13, "belly": 0.1, "hump": 0.7, "stem": 0.04, "tail": [0.17, 0.15, 0.08], "top": [[0.16, -0.02, 0.15, 0.02], [-0.06, -0.24, 0.11, 0.04]], "under": [[-0.1, -0.22, 0.08, 0.05], [0.14, 0.08, 0.08, 0.06]], "marks": "bars", "big_eye": true},
	"pike": {"back": 0.095, "belly": 0.095, "hump": 1.05, "stem": 0.04, "tail": [0.15, 0.16, 0.08], "top": [[-0.18, -0.3, 0.13, 0.04]], "under": [[-0.18, -0.29, 0.11, 0.04], [0.02, -0.05, 0.07, 0.05]], "marks": "spots", "snout": true},
	"carp": {"back": 0.24, "belly": 0.2, "hump": 0.68, "stem": 0.07, "tail": [0.19, 0.21, 0.1], "top": [[0.1, -0.2, 0.15, 0.04]], "under": [[-0.16, -0.26, 0.12, 0.06], [0.1, 0.02, 0.12, 0.07]], "marks": "scales", "whiskers": true, "moss": true},
	"catfish": {"back": 0.15, "belly": 0.17, "hump": 0.52, "stem": 0.05, "tail": [0.13, 0.13, 0.0], "top": [[0.12, 0.05, 0.1, 0.05]], "under": [[-0.02, -0.3, 0.09, 0.02], [0.16, 0.08, 0.1, 0.08]], "marks": "spots", "whiskers": true, "round": true},
	"eel": {},
}


## The game's own list with every gap filled in, by name. A kind the list
## leaves out keeps what is written above, so an outing never asks for a fish
## that doesn't exist; a kind only the list has comes along too.
static func all(list: Variant) -> Dictionary:
	var out := {}
	for kind: Dictionary in first_list():
		out[kind.name] = _whole(kind)
	if list is Array:
		for kind: Variant in list:
			if kind is Dictionary and kind.has("name"):
				var name := str(kind.name)
				var base: Dictionary = out.get(name, PLAIN)
				var made := base.duplicate(true)
				made.merge(kind, true)
				out[name] = _whole(made)
	return out


## The list as it stands, whole, in its own order: what the quick outing uses.
static func listed(list: Variant) -> Array:
	var known := all(list)
	var out := []
	if list is Array:
		for kind: Variant in list:
			if kind is Dictionary and kind.has("name"):
				out.append(known[str(kind.name)])
	return out


static func _whole(kind: Dictionary) -> Dictionary:
	var made := PLAIN.duplicate(true)
	made.merge(kind, true)
	if not (made.depth is Array and made.depth.size() == 2):
		made.depth = PLAIN.depth
	made.length = maxf(float(made.length), 8.0)
	made.speed = maxf(float(made.speed), 1.0)
	if not (made.taste is Dictionary) or made.taste.is_empty():
		made.taste = {"bread": 0.7, "worm": 0.8, "fly": 0.4, "spoon": 0.3}
	if not SHAPES.has(str(made.shape)):
		# A shape by size, so a fish with only the old keys still has one.
		made.shape = "minnow" if made.length < 44.0 else ("roach" if made.length < 64.0 else ("bream" if made.length < 95.0 else "pike"))
	if str(made.fight) == "":
		made.fight = "none" if made.length < 44.0 else ("dart" if made.length < 64.0 else ("heavy" if made.length < 95.0 else "pike"))
	return made


## "a perch", "an old pike", "Old Mossback".
static func one(kind: Dictionary) -> String:
	var name := str(kind.name)
	if kind.get("article") != null:
		return (str(kind.article) + " " + name).strip_edges()
	return ("an " if name.left(1).to_lower() in ["a", "e", "i", "o", "u"] else "a ") + name


static func capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## A size, in centimetres, of a fish `scale` times its kind's length.
static func centimetres(kind: Dictionary, scale: float) -> int:
	return maxi(1, roundi(float(kind.length) * float(kind.cm) * scale))


## Kilograms from centimetres, near enough for a lake.
static func kilos(cm: float) -> float:
	return snappedf(1.6 * pow(cm / 50.0, 1.8), 0.01)


# ----------------------------------------------------------------- drawing

var _made := {}


## The outline of a body plan with its nose at x 0.5 and its tail to the left,
## one part long. Worked out once for each shape.
func _plan(shape: String) -> Dictionary:
	if _made.has(shape):
		return _made[shape]
	var s: Dictionary = SHAPES[shape]
	var back := PackedVector2Array()
	var belly := PackedVector2Array()
	var steps := 13
	for i in steps + 1:
		var t := float(i) / steps
		var x := 0.5 - t * 0.84
		var bulge := pow(maxf(sin(PI * pow(t, float(s.hump))), 0.0), 0.75)
		if s.get("snout", false) and t < 0.3:
			bulge *= 0.55 + t * 1.5
		var stem := float(s.stem) * smoothstep(0.3, 1.0, t)
		back.append(Vector2(x, -maxf(float(s.back) * bulge, stem)))
		belly.append(Vector2(x, maxf(float(s.belly) * bulge, stem)))
	var body := back.duplicate()
	for i in range(steps, 0, -1):
		body.append(belly[i])
	# The pale underside: from a line below the middle down to the belly.
	var pale := PackedVector2Array()
	for i in range(1, steps):
		pale.append(Vector2(back[i].x, belly[i].y * 0.3))
	for i in range(steps - 1, 0, -1):
		pale.append(belly[i])
	var root := -0.33
	var tail_length := float(s.tail[0])
	var spread := float(s.tail[1])
	var fork := float(s.tail[2])
	var stem_now := float(s.stem)
	var tail := PackedVector2Array([Vector2(root, -stem_now), Vector2(root - tail_length * (0.8 if s.get("round", false) else 1.0), -spread), Vector2(root - tail_length + fork, 0), Vector2(root - tail_length * (0.8 if s.get("round", false) else 1.0), spread), Vector2(root, stem_now)])
	if s.get("round", false):
		tail = PackedVector2Array([Vector2(root, -stem_now), Vector2(root - tail_length * 0.6, -spread), Vector2(root - tail_length, -spread * 0.6), Vector2(root - tail_length, spread * 0.6), Vector2(root - tail_length * 0.6, spread), Vector2(root, stem_now)])
	var fins: Array[PackedVector2Array] = []
	for side in 2:
		for fin: Array in s["top" if side == 0 else "under"]:
			var edge := back if side == 0 else belly
			var up := -1.0 if side == 0 else 1.0
			var a := _edge(edge, float(fin[0]))
			var b := _edge(edge, float(fin[1]))
			var inside := Vector2(0, -up * 0.02)
			fins.append(PackedVector2Array([a + inside, Vector2(a.x - float(fin[3]) * 0.6, a.y + up * float(fin[2])), Vector2(b.x - float(fin[3]), b.y + up * float(fin[2]) * 0.55), b + inside]))
	_made[shape] = {"back": back, "body": body, "pale": pale, "tail": tail, "fins": fins, "spec": s}
	return _made[shape]


func _edge(edge: PackedVector2Array, x: float) -> Vector2:
	for i in edge.size() - 1:
		if x <= edge[i].x and x >= edge[i + 1].x:
			return edge[i].lerp(edge[i + 1], (edge[i].x - x) / maxf(edge[i].x - edge[i + 1].x, 0.0001))
	return edge[-1]


## Draws a fish `length` long on `c` with its middle at `at`, facing `way`.
## `flat` paints it all one colour: a silhouette. `beat` moves the tail.
func draw(c: CanvasItem, kind: Dictionary, at: Vector2, length: float, way: float, beat: float, angle := 0.0, flat: Variant = null, alpha := 1.0, on_belly := false) -> void:
	var colour := Color(str(kind.colour))
	if flat != null:
		colour = flat
	colour.a *= alpha
	var across := -length if way < 0.0 else length
	var flip := -1.0 if on_belly else 1.0
	if str(kind.shape) == "eel":
		_eel(c, colour, at, length, way, beat, angle, flat != null, alpha)
		return
	var plan := _plan(str(kind.shape))
	var spec: Dictionary = plan.spec
	var dark := colour.darkened(0.35)
	var fin_colour := dark
	if flat == null and spec.has("fins"):
		fin_colour = Color(Color(str(spec.fins)), alpha)
	elif flat != null:
		fin_colour = colour
	# The tail swings: drawn narrower and wider about its root.
	var swing := 1.0 + sin(beat * 4.0) * 0.16
	c.draw_set_transform(at, angle, Vector2(across, length * flip))
	for fin: PackedVector2Array in plan.fins:
		c.draw_colored_polygon(fin, fin_colour)
	c.draw_set_transform(at + Vector2(-0.33 * across * (1.0 - swing), 0).rotated(angle), angle + sin(beat * 4.0) * 0.06, Vector2(across * swing, length * flip))
	c.draw_colored_polygon(plan.tail, fin_colour)
	c.draw_set_transform(at, angle, Vector2(across, length * flip))
	c.draw_colored_polygon(plan.body, colour)
	if flat != null:
		c.draw_set_transform(Vector2.ZERO)
		return
	c.draw_colored_polygon(plan.pale, Color(colour.lightened(0.35), alpha))
	match str(spec.marks):
		"stripes":
			for i in 5:
				var x := 0.24 - i * 0.12
				var top := _edge(plan.back, x)
				c.draw_line(top * 0.95, Vector2(x - 0.02, -top.y * 0.35), Color(dark.darkened(0.25), alpha), 0.035)
		"bars":
			for i in 7:
				var x := 0.28 - i * 0.085
				var top := _edge(plan.back, x)
				c.draw_line(top * 0.95, Vector2(x, 0.0), dark, 0.022)
		"spots":
			for i in 9:
				c.draw_circle(Vector2(0.2 - i * 0.055, -0.035 - 0.035 * float((i * 7) % 3 - 1)), 0.013, dark.darkened(0.2))
		"line":
			c.draw_line(Vector2(0.28, 0.0), Vector2(-0.32, 0.0), dark, 0.022)
		"scales":
			for i in 8:
				var x := 0.2 - i * 0.065
				var top := _edge(plan.back, x)
				c.draw_arc(Vector2(x, top.y * (0.45 if i % 2 == 0 else 0.1)), 0.035, -1.2, 1.2, 5, dark, 0.012)
	if spec.get("moss", false):
		for i in 7:
			var top := _edge(plan.back, 0.24 - i * 0.075)
			c.draw_circle(top + Vector2(0, 0.012), 0.02 + 0.01 * (i % 3), Color(Color("3fae6a"), alpha))
	# The gill, the fin on the side, a light edge along the back, and the eye.
	c.draw_arc(Vector2(0.31, 0.01), float(spec.back) * 0.55, 1.9, 4.4, 6, dark, 0.016)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0.2, 0.03), Vector2(0.06, 0.05 + 0.02 * sin(beat * 3.0)), Vector2(0.08, 0.1 + 0.03 * sin(beat * 3.0)), Vector2(0.18, 0.07)]), fin_colour)
	c.draw_polyline(plan.back, Color(colour.lightened(0.55), 0.75 * alpha), 0.014)
	if spec.has("whiskers"):
		c.draw_line(Vector2(0.47, 0.03), Vector2(0.43, 0.09), dark, 0.012)
		c.draw_line(Vector2(0.45, 0.03), Vector2(0.4, 0.08), dark, 0.012)
	var eye := Vector2(0.4 if not spec.get("snout", false) else 0.33, -0.025)
	var big := 0.036 if spec.get("big_eye", false) else 0.026
	c.draw_circle(eye, big, Color(0.97, 0.95, 1.0, alpha))
	c.draw_circle(eye + Vector2(0.004, 0), big * 0.6, Color(0.06, 0.05, 0.1, alpha))
	c.draw_set_transform(Vector2.ZERO)


## An eel is a ribbon that never stops bending.
func _eel(c: CanvasItem, colour: Color, at: Vector2, length: float, way: float, beat: float, angle: float, flat: bool, alpha: float) -> void:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 15:
		var t := i / 14.0
		var thick := length * 0.05 * pow(maxf(sin(PI * lerpf(0.16, 1.0, t)), 0.0), 0.6) + 0.4
		var mid := Vector2((0.5 - t) * length * signf(way), sin(t * 7.0 - beat * 3.0) * length * 0.05 * (0.3 + t))
		top.append(mid + Vector2(0, -thick))
		low.append(mid + Vector2(0, thick))
	var body := top.duplicate()
	for i in range(14, -1, -1):
		body.append(low[i])
	c.draw_set_transform(at, angle)
	c.draw_colored_polygon(body, colour)
	if not flat:
		c.draw_polyline(top, Color(colour.lightened(0.5), 0.8 * alpha), maxf(1.0, length * 0.014))
		var eye := Vector2(length * 0.45 * signf(way), top[1].y * 0.4)
		c.draw_circle(eye, maxf(1.6, length * 0.017), Color(0.97, 0.95, 1.0, alpha))
		c.draw_circle(eye, maxf(0.9, length * 0.009), Color(0.06, 0.05, 0.1, alpha))
	c.draw_set_transform(Vector2.ZERO)


## An old boot, `length` tall.
func boot(c: CanvasItem, at: Vector2, length: float, colour: Color, angle := 0.0) -> void:
	c.draw_set_transform(at, angle, Vector2(length, length))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-0.22, -0.5), Vector2(0.14, -0.5), Vector2(0.14, 0.05), Vector2(0.42, 0.16), Vector2(0.5, 0.34), Vector2(-0.24, 0.34)]), colour)
	c.draw_rect(Rect2(-0.27, 0.34, 0.8, 0.09), colour.darkened(0.45))
	c.draw_rect(Rect2(-0.25, -0.52, 0.42, 0.1), colour.lightened(0.25))
	for i in 3:
		c.draw_line(Vector2(0.02, -0.3 + i * 0.14), Vector2(0.15, -0.26 + i * 0.14), colour.darkened(0.45), 0.035)
	c.draw_set_transform(Vector2.ZERO)
