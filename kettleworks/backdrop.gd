extends Control
## The place behind the works: a view outside over the workshop's own wall.
## Drawn when it changes, not every frame.

const Art := preload("art.gd")

var where := "works"
var tint := {}
var line := 0.4            # how far down the wall begins


func show_place(place: String, colours: Dictionary, from: float) -> void:
	if place == where and colours == tint and is_equal_approx(from, line):
		return
	where = place
	tint = colours
	line = from
	queue_redraw()


func _draw() -> void:
	if tint.is_empty():
		return
	var day: bool = tint.back.get_luminance() > 0.45
	var sill := size.y * line
	var unit := maxf(0.3, minf(size.x, size.y) / 390.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(unit, unit))
	Art.place(self, Rect2(Vector2.ZERO, Vector2(size.x, sill) / unit), where, day)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, sill, size.x, size.y - sill), tint.wall)
	var plank := 46.0 * unit
	var x := plank * 0.5
	while x < size.x:
		draw_line(Vector2(x, sill), Vector2(x, size.y), tint.wall.darkened(0.12), 2.0 * unit)
		x += plank
	draw_rect(Rect2(0, sill - 4 * unit, size.x, 9 * unit), tint.brass.darkened(0.35))
	draw_rect(Rect2(0, sill - 4 * unit, size.x, 3 * unit), tint.brass)
	draw_rect(Rect2(0, size.y - 16 * unit, size.x, 16 * unit), tint.floor)
