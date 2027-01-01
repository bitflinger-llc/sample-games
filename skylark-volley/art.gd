extends RefCounted
## Every shape in the sky, cut like a jewel: a few flat facets of one colour
## with a thin pale edge. A shape is a list of facets, each
## `[tone, [x, y, x, y, ...]]`, about one unit from the middle, facing down.
## A tone is a shade of the raider's own colour (base, light, dark, deep), ink,
## pearl, or a hex colour. A third entry, true, repeats the facet mirrored.
## A game built on this one adds shapes of its own with the `art` rule.

const SHAPES := {
	"gnat": [["base", [0, 1, 1, -0.6, 0, -0.2]], ["light", [0, 1, -1, -0.6, 0, -0.2]], ["pearl", [0.1, 0.12, 0.34, -0.02, 0.2, 0.26], true]],
	"wasp": [["light", [0.15, -0.35, 1.2, -0.95, 1.05, -0.3, 0.2, 0.1], true], ["base", [0, 1.2, 0.4, 0.15, 0.32, -0.6, 0, -0.9]], ["light", [0, 1.2, -0.4, 0.15, -0.32, -0.6, 0, -0.9]],
		["ink", [-0.37, 0.0, 0.37, 0.0, 0.34, -0.22, -0.34, -0.22]], ["ink", [-0.32, 0.4, 0.32, 0.4, 0.38, 0.2, -0.38, 0.2]], ["pearl", [0.06, -0.5, 0.24, -0.58, 0.2, -0.36], true]],
	"barge": [["base", [-1.05, -0.3, -0.6, -0.8, 0.6, -0.8, 1.05, -0.3, 0.72, 0.5, 0, 0.85, -0.72, 0.5]], ["light", [-1.05, -0.3, -0.6, -0.8, 0.6, -0.8, 0.4, -0.35, -0.4, -0.35]], ["dark", [0.4, -0.35, 1.05, -0.3, 0.72, 0.5, 0, 0.85, 0, 0.3]],
		["ink", [-0.4, -0.2, 0.4, -0.2, 0.28, 0.24, -0.28, 0.24]], ["ff9db0", [-0.2, -0.08, 0.2, -0.08, 0.12, 0.12, -0.12, 0.12]], ["ink", [0.5, 0.1, 0.78, 0.1, 0.72, 0.62, 0.56, 0.62], true]],
	"queen": [["base", [-1.1, -0.75, -0.52, -0.25, 0, -1.1, 0.52, -0.25, 1.1, -0.75, 0.86, 0.45, 0, 1, -0.86, 0.45]], ["light", [-1.1, -0.75, -0.52, -0.25, 0, -1.1, 0, 0.2, -0.86, 0.45]], ["dark", [0, 0.2, 0.86, 0.45, 0, 1, -0.86, 0.45]],
		["ff9db0", [0, -0.35, 0.22, 0, 0, 0.35, -0.22, 0]], ["ink", [0.3, 0.02, 0.66, -0.12, 0.6, 0.18, 0.36, 0.22], true], ["pearl", [0.42, 0.04, 0.58, -0.02, 0.54, 0.12], true]],
	"moth": [["light", [0.1, -0.2, 0.95, -0.9, 1.15, -0.1, 0.15, 0.15], true], ["base", [0.1, 0.1, 0.85, 0.2, 0.6, 0.85, 0.1, 0.45], true], ["deep", [0, 0.75, 0.16, 0.1, 0, -0.6, -0.16, 0.1]], ["ff9db0", [0.6, -0.5, 0.78, -0.32, 0.6, -0.16, 0.44, -0.32], true]],
	"lancer": [["base", [0, 1.45, 0.22, 0.2, 0.55, -0.75, 0, -0.35]], ["light", [0, 1.45, -0.22, 0.2, -0.55, -0.75, 0, -0.35]], ["pearl", [0, 1.45, 0.1, 0.85, -0.1, 0.85]], ["ink", [0.05, -0.1, 0.24, -0.24, 0.18, 0.04], true]],
	"archer": [["base", [0, 0.35, 0.52, 0.25, 1.05, -0.4, 0.98, -0.85, 0.45, -0.15, 0, -0.1], true], ["light", [0, 1.05, 0.18, 0.35, 0.12, -0.75, -0.12, -0.75, -0.18, 0.35]], ["ink", [0.24, 0.02, 0.44, -0.1, 0.4, 0.12], true]],
	"drummer": [["base", [-0.42, -1, 0.42, -1, 1, -0.42, 1, 0.42, 0.42, 1, -0.42, 1, -1, 0.42, -1, -0.42]], ["light", [-0.42, -1, 0.42, -1, 0.26, -0.62, -0.26, -0.62, -0.62, -0.26, -1, -0.42]], ["deep", [-0.26, -0.62, 0.26, -0.62, 0.62, -0.26, 0.62, 0.26, 0.26, 0.62, -0.26, 0.62, -0.62, 0.26, -0.62, -0.26]],
		["ff9db0", [0, -0.34, 0.34, 0, 0, 0.34, -0.34, 0]]],
	"hook": [["base", [0.15, -0.25, 0.95, -0.55, 1.1, 0.3, 0.62, 1, 0.72, 0.3, 0.5, 0.02, 0.2, 0.2], true], ["light", [0, 0.6, 0.36, -0.2, 0, -0.85, -0.36, -0.2]], ["ink", [0, 0.25, 0.16, -0.1, 0, -0.4, -0.16, -0.1]]],
	"fin": [["base", [0, 1.2, 0.44, 0.1, 0, -0.35]], ["light", [0, 1.2, -0.44, 0.1, 0, -0.35]], ["dark", [0, -0.15, 0.66, -1.05, 0.2, -0.7], true], ["ink", [0.08, 0.42, 0.24, 0.28, 0.2, 0.5], true]],
	"shade": [["base", [0, -1.05, 0.72, -0.5, 0.84, 0.55, 0.46, 0.95, 0.2, 0.5, 0, 1]], ["dark", [0, -1.05, -0.72, -0.5, -0.84, 0.55, -0.46, 0.95, -0.2, 0.5, 0, 1]], ["ink", [-0.5, -0.35, 0.5, -0.35, 0.4, 0.15, 0, 0.3, -0.4, 0.15]], ["ffd98a", [0.1, -0.02, 0.36, -0.2, 0.3, 0.06], true]],
	"captain": [["base", [0, 1.05, 1.15, -0.4, 0.62, -0.32, 0.6, -1, 0.24, -0.5, 0, -1.15]], ["light", [0, 1.05, -1.15, -0.4, -0.62, -0.32, -0.6, -1, -0.24, -0.5, 0, -1.15]], ["ffd98a", [0, -0.6, 0.17, -0.36, 0, -0.12, -0.17, -0.36]], ["ink", [0.14, 0.12, 0.5, -0.12, 0.34, 0.26], true], ["pearl", [0.24, 0.1, 0.4, 0, 0.32, 0.17], true]],
	"twin": [["base", [0, 1.25, 1, -0.35, 0, -1.05]], ["light", [0, 1.25, -1, -0.35, 0, -1.05]], ["dark", [0, -0.35, 1, -0.35, 0, -1.05]], ["pearl", [0, -0.12, 0.2, -0.35, 0, -0.58, -0.2, -0.35]]],
	"duskmoth": [["light", [0.1, -0.25, 0.7, -1, 1.5, -0.95, 1.45, -0.1, 0.2, 0.15], true], ["base", [0.1, 0.1, 1.05, 0.1, 0.95, 0.75, 0.5, 1.1, 0.1, 0.5], true], ["deep", [0, 0.95, 0.2, 0.1, 0.14, -0.6, -0.14, -0.6, -0.2, 0.1]], ["ink", [0.95, -0.82, 1.25, -0.55, 0.95, -0.28, 0.66, -0.55], true], ["ff6f91", [0.95, -0.7, 1.1, -0.55, 0.95, -0.4, 0.8, -0.55], true], ["pearl", [0.03, -0.42, 0.13, -0.5, 0.1, -0.34], true]],
	"ray": [["base", [0, -0.75, 0.5, -0.5, 1.6, -0.15, 0.62, 0.35, 0, 0.75]], ["light", [0, -0.75, -0.5, -0.5, -1.6, -0.15, -0.62, 0.35, 0, 0.75]], ["dark", [0, -0.2, 0.3, 0.1, 0, 0.75, -0.3, 0.1]], ["base", [-0.08, -0.7, 0.08, -0.7, 0, -1.6]], ["ink", [0.2, 0.3, 0.48, 0.12, 0.36, 0.42], true], ["pearl", [0.28, 0.3, 0.4, 0.22, 0.35, 0.36], true]],
	"gatekeeper": [["base", [0.5, -0.7, 1.15, -0.75, 1.05, 0.95, 0.55, 0.95], true], ["light", [-1.15, -0.75, -0.5, -1.2, 0.5, -1.2, 1.15, -0.75, 0.5, -0.45, -0.5, -0.45]], ["dark", [0.86, -0.6, 1.1, -0.68, 1.02, 0.9, 0.8, 0.9], true], ["deep", [-0.5, -0.4, 0.5, -0.4, 0.55, 0.9, -0.55, 0.9]], ["ffd98a", [0, -0.2, 0.3, 0.12, 0, 0.44, -0.3, 0.12]], ["ink", [0, -0.05, 0.1, 0.12, 0, 0.29, -0.1, 0.12]]],
	"drum": [["base", [-0.45, -1.05, 0.45, -1.05, 1.05, -0.45, 1.05, 0.45, 0.45, 1.05, -0.45, 1.05, -1.05, 0.45, -1.05, -0.45]], ["light", [-0.45, -1.05, 0.45, -1.05, 0.32, -0.76, -0.32, -0.76, -0.76, -0.32, -1.05, -0.45]], ["deep", [-0.32, -0.76, 0.32, -0.76, 0.76, -0.32, 0.76, 0.32, 0.32, 0.76, -0.32, 0.76, -0.76, 0.32, -0.76, -0.32]],
		["ffd98a", [0.12, -0.6, -0.34, 0.1, -0.04, 0.08, -0.14, 0.6, 0.34, -0.12, 0.04, -0.08]]],
	"kite": [["base", [0, -1.2, 1, 0.4, 0, 0.4]], ["light", [0, -1.2, -1, 0.4, 0, 0.4]], ["dark", [0, 0.4, 1, 0.4, 0, 1.1]], ["base", [0, 0.4, -1, 0.4, 0, 1.1]]],
}
var extra := {}
var _made := {}


static func tone(name: String, colour: Color) -> Color:
	match name:
		"base": return colour
		"light": return colour.lightened(0.28)
		"dark": return colour.darkened(0.28)
		"deep": return colour.darkened(0.58)
		"ink": return Color("17102b")
		"pearl": return Color("fff6fb")
	return Color(name) if Color.html_is_valid(name) else colour


func has(name: String) -> bool:
	return extra.get(name) is Array or SHAPES.has(name)


## A shape in a colour, as one mesh to draw in one go.
func shape(name: String, colour: Color, edge := Color("ffc9d6")) -> ArrayMesh:
	var key := name + colour.to_html() + edge.to_html()
	if not _made.has(key):
		_made[key] = build(extra[name] if extra.get(name) is Array else SHAPES.get(name, SHAPES.gnat), colour, edge)
	return _made[key]


static func build(facets: Array, colour: Color, edge := Color(0, 0, 0, 0), wide := 0.085) -> ArrayMesh:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var polygons := []
	for facet: Array in facets:
		var one := PackedVector2Array()
		for i in range(0, facet[1].size() - 1, 2):
			one.append(Vector2(facet[1][i], facet[1][i + 1]))
		polygons.append([one, tone(str(facet[0]), colour)])
		if facet.size() > 2 and facet[2]:
			var other := PackedVector2Array()
			for point in one:
				other.append(Vector2(-point.x, point.y))
			polygons.append([other, tone(str(facet[0]), colour)])
	if edge.a > 0.0:
		for polygon: Array in polygons:
			for grown in Geometry2D.offset_polygon(polygon[0], wide):
				_fill(grown, edge, points, colours)
	for polygon: Array in polygons:
		_fill(polygon[0], polygon[1], points, colours)
	return mesh(points, colours)


static func _fill(polygon: PackedVector2Array, colour: Color, points: PackedVector2Array, colours: PackedColorArray) -> void:
	for i in Geometry2D.triangulate_polygon(polygon):
		points.append(polygon[i])
		colours.append(colour)


static func mesh(points: PackedVector2Array, colours: PackedColorArray) -> ArrayMesh:
	var made := ArrayMesh.new()
	if points.is_empty():
		return made
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


static func disc(reach: float, sides := 14) -> Array:
	var out := []
	for i in sides:
		out.append(cos(i * TAU / sides) * reach)
		out.append(sin(i * TAU / sides) * reach)
	return out
