extends Control
## Draws the panes. It only draws again when a pane changes or moves, since a
## window is a few hundred shapes and most frames change none of them.

const LETTERS := {"r": "e3386b", "o": "f0813a", "y": "f6b93b", "g": "1fb588", "a": "2ee6c5", "s": "6fb7f5", "b": "2f6bea", "p": "8a5cf0", "w": "e6e0f7", "k": "5d5672"}
const EDGE := Color("0c0a13")

var board: Control
var tint := {}
var shine := 0.0


## A pane's colour: its letter's, or on the old wall the shade for how many
## knocks it still takes.
func shade(letter: String, knocks: int) -> Color:
	var glass: Dictionary = tint.get("glass", {})
	if letter != "":
		return Color(str(glass.get(letter, LETTERS.get(letter, "f0ecfa"))))
	var shades: Array = tint.get("panes", ["2ee6c5"])
	return Color(str(shades[clampi(knocks - 1, 0, shades.size() - 1)]))


func _draw() -> void:
	var table: RefCounted = board.table
	draw_set_transform(board.origin(), 0.0, Vector2.ONE * board.fit())
	var shape: Dictionary = table.shape
	draw_rect(Rect2(shape.left, shape.top, shape.size.x - shape.left * 2.0, shape.size.y - shape.top), Color(0.03, 0.02, 0.07, 0.55))
	draw_rect(Rect2(shape.left, shape.top, shape.size.x - shape.left * 2.0, shape.size.y - shape.top), Color(tint.ink, 0.16), false, 2.0)
	for pane in board.picture():
		if not table.cells.has(pane.cell):
			# Where a pane stood, its light stays: faint, then all of it.
			var colour := shade(pane.colour, pane.full)
			draw_rect(table.rect(pane), Color(colour.lightened(0.15 * shine), lerpf(0.1, 0.95, shine)))
	for pane in table.cells.values():
		paint(pane, table.rect(pane), table.locked(pane))


func paint(pane: Dictionary, box: Rect2, locked: bool) -> void:
	var c := shade(pane.colour, pane.knocks)
	var a := box.position
	var b := box.end
	var mid := box.get_center()
	match pane.kind:
		"lead":
			draw_rect(box, Color("2b2838"))
			draw_line(a + Vector2(2, 2), Vector2(b.x - 2, a.y + 2), Color("6a6580"), 3.0)
			draw_line(Vector2(a.x + 2, b.y - 2), b - Vector2(2, 2), Color("100e18"), 3.0)
			for x in [a.x + 9.0, b.x - 9.0]:
				draw_circle(Vector2(x, mid.y), 3.5, Color("6a6580"))
			return
		"iron":
			draw_rect(box, Color("3a2a2a"))
			for i in 5:
				var x := lerpf(a.x + 5.0, b.x - 5.0, i / 4.0)
				draw_line(Vector2(x, a.y + 3), Vector2(x, b.y - 3), Color("8d6b5c"), 4.0)
			draw_rect(box, Color("ff8a3d"), false, 3.0)
			return
		"bright":
			c = tint.bright
	# The glass: a colour, a lit facet and a dark one, in a lead frame.
	var cut := 0.3 + 0.4 * fposmod(sin(pane.cell.x * 12.9 + pane.cell.y * 78.2) * 43.7, 1.0)
	var top := Vector2(lerpf(a.x, b.x, cut), a.y)
	var low := Vector2(lerpf(b.x, a.x, cut), b.y)
	draw_rect(box, c.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([a, top, low, Vector2(a.x, b.y)]), c.lightened(0.16))
	draw_line(a + Vector2(3, 3), Vector2(b.x - 3, a.y + 3), c.lightened(0.5), 2.0)
	var line := EDGE
	match pane.kind:
		"mend": line = Color("35f0a0")
		"cold": line = Color("ffffff")
	draw_rect(box, line, false, 4.0 if pane.kind in ["mend", "cold"] else 2.0)
	# Lead across it says how many knocks are left: none, one line, a cross.
	if pane.kind in ["plain", "mend", "cold"]:
		if pane.knocks >= 2:
			draw_line(Vector2(a.x, b.y), Vector2(b.x, a.y), EDGE, 4.0)
		if pane.knocks >= 3:
			draw_line(a, b, EDGE, 4.0)
		if pane.knocks < pane.full:
			var crack := PackedVector2Array([Vector2(mid.x - 6, a.y + 2), mid + Vector2(5, -5), mid + Vector2(-5, 4), Vector2(mid.x + 7, b.y - 2)])
			draw_polyline(crack, Color(1, 1, 1, 0.9), 2.0)
			draw_polyline(PackedVector2Array([mid + Vector2(5, -5), Vector2(b.x - 5, mid.y - 3)]), Color(1, 1, 1, 0.7), 2.0)
	match pane.kind:
		"bright":
			_star(mid, 13.0, 4, Jewel.AMETHYST)
		"hidden":
			_star(mid + Vector2(box.size.x * 0.25, -5), 6.0, 4, Color(1, 1, 1, 0.9))
		"burst":
			_star(mid, 16.0, 8, EDGE)
			_star(mid, 11.0, 8, Jewel.CITRINE.lightened(0.3))
		"jewel":
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -15), mid + Vector2(17, 0), mid + Vector2(0, 15), mid + Vector2(-17, 0)]), EDGE)
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -11), mid + Vector2(13, 0), mid + Vector2(0, 11), mid + Vector2(-13, 0)]), Color("ffffff"))
			draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -11), mid + Vector2(13, 0), mid]), c.lightened(0.3))
		"key":
			draw_rect(box, Color("6a6580") if locked else Jewel.CITRINE, false, 6.0)
			draw_circle(mid - Vector2(0, 4), 6.0, EDGE)
			draw_colored_polygon(PackedVector2Array([mid - Vector2(3, 2), mid + Vector2(3, -2), mid + Vector2(6, 12), mid + Vector2(-6, 12)]), EDGE)
		"echo":
			if pane.lit > 0.0:
				draw_rect(box, Color(1, 1, 1, 0.55))
				draw_arc(mid, 15.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(pane.lit / board.table.echo_time(), 0.0, 1.0), 24, EDGE, 5.0)
			else:
				draw_arc(mid, 14.0, 0.0, TAU, 24, EDGE, 3.0)
				draw_arc(mid, 7.0, 0.0, TAU, 18, EDGE, 3.0)


func _star(at: Vector2, reach: float, points: int, colour: Color) -> void:
	var out := PackedVector2Array()
	for i in points * 2:
		out.append(at + Vector2.UP.rotated(PI * i / points) * (reach if i % 2 == 0 else reach * 0.42))
	draw_colored_polygon(out, colour)
