extends Node2D
## Fills the backdrop slot: a dusk sky in bands, a moon, a far skyline and the
## sea the plane must not touch.

var scroll := 0.0

const BANDS := [Color("2b2d5c"), Color("4a3a78"), Color("84508a"), Color("c9638a"), Color("f27c5a"), Color("f7a868")]


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	var band := 660.0 / BANDS.size()
	for i in BANDS.size():
		draw_rect(Rect2(0, i * band, size.x, band + 1.0), BANDS[i])
	draw_circle(Vector2(size.x * 0.2, 130), 46, Color("ffe9a8"))
	draw_circle(Vector2(size.x * 0.2 + 18, 118), 40, BANDS[0])
	var x := -fmod(scroll * 0.2, 90.0) - 90.0
	var block := int(scroll * 0.2 / 90.0)
	while x < size.x:
		var tall := 60.0 + float((block * 37) % 11) * 16.0
		draw_rect(Rect2(x, 660.0 - tall, 74, tall), Color("3a2a5e"))
		for row in int(tall / 26.0):
			if (block + row) % 3 != 0:
				draw_rect(Rect2(x + 12 + (row % 2) * 30, 660.0 - tall + 10 + row * 26, 12, 10), Color("ffe9a8", 0.8))
		x += 90.0
		block += 1
	draw_rect(Rect2(0, 660, size.x, size.y - 660.0), Color("1d1f45"))
	var wave := -fmod(scroll, 120.0)
	while wave < size.x:
		draw_rect(Rect2(wave, 672, 60, 4), Color("4a3a78"))
		wave += 120.0
