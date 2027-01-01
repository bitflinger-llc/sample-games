extends Control
## Deepmark's map and the relic strip, drawn in dp over the cave. The strip
## is always there: a gem for each relic, lit once found. The map opens with
## the Map button or M and shows the rooms you have been in, where you are,
## the relics and the beacon in rooms you have seen, and checkpoints.

const Kit := preload("res://layers/paper-run/kit.gd")
const Relic := preload("res://layers/deepmark/relic.gd")
const POWERS := ["dash", "climb", "lift"]
const NAMES := {"dash": "Dash", "climb": "Climb", "lift": "Lift"}

## Set by Deepmark.
var found: Array = []
var rooms := {}
var room_size := Vector2(1200, 750)
var cave := Rect2()
var marks: Array = []   # [{"at": Vector2, "kind": "relic"/"beacon"/"checkpoint", "power": ""}]
var hero_at := Vector2.ZERO
var open := false
var _u := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().size_changed.connect(fit)
	fit()


func fit() -> void:
	_u = Kit.units(self)
	scale = Vector2(_u, _u)
	size = get_viewport().get_visible_rect().size / _u
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# The relic strip, under the top bar on the right.
	var x := size.x - 12.0
	for i in range(POWERS.size() - 1, -1, -1):
		var power: String = POWERS[i]
		var has := power in found
		var colour: Color = Relic.COLOURS[power]
		var w := 62.0
		x -= w
		var box := Rect2(x, 70, w - 6, 26)
		draw_rect(box, Color(Jewel.INK, 0.7))
		var gem := PackedVector2Array([box.position + Vector2(12, 4), box.position + Vector2(20, 13), box.position + Vector2(12, 22), box.position + Vector2(4, 13)])
		if has:
			draw_colored_polygon(gem, colour)
		else:
			gem.append(gem[0])
			draw_polyline(gem, Color(colour, 0.7), 1.5)
		draw_string(font, box.position + Vector2(24, 18), NAMES[power], HORIZONTAL_ALIGNMENT_LEFT, w - 28, 12, Jewel.PEARL if has else Color(Jewel.PEARL, 0.5))
	if not open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Jewel.INK, 0.85))
	var across := int(ceil(cave.size.x / room_size.x))
	var down := int(ceil(cave.size.y / room_size.y))
	var cell := minf((size.x - 40.0) / across, (size.y - 190.0) / down)
	cell = minf(cell, 150.0)
	var map_size := Vector2(across, down) * cell
	var origin := Vector2((size.x - map_size.x) / 2.0, 110.0)
	draw_string(font, Vector2(0, 80), "Map", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Jewel.CITRINE)
	for cx in across:
		for cy in down:
			var rect := Rect2(origin + Vector2(cx, cy) * cell, Vector2(cell, cell)).grow(-3)
			var seen := rooms.has("%d,%d" % [cx, cy])
			draw_rect(rect, Color(Jewel.AMETHYST, 0.55) if seen else Color(Jewel.PEARL, 0.06))
			draw_rect(rect, Color(Jewel.PEARL, 0.25), false, 1.0)
	var scale_to := cell / room_size.x
	for mark in marks:
		var room := Vector2i(int(mark.at.x / room_size.x), int(mark.at.y / room_size.y))
		if not rooms.has("%d,%d" % [room.x, room.y]):
			continue
		var p: Vector2 = origin + Vector2(mark.at.x, mark.at.y) * Vector2(scale_to, cell / room_size.y)
		match mark.kind:
			"relic":
				var colour: Color = Relic.COLOURS.get(mark.power, Jewel.AQUA)
				var gem := PackedVector2Array([p + Vector2(0, -8), p + Vector2(7, 0), p + Vector2(0, 8), p + Vector2(-7, 0)])
				if mark.power in found:
					gem.append(gem[0])
					draw_polyline(gem, colour, 1.5)
				else:
					draw_colored_polygon(gem, colour)
			"beacon":
				draw_circle(p, 7.0, Jewel.CITRINE)
			"checkpoint":
				draw_rect(Rect2(p + Vector2(-1, -10), Vector2(2, 10)), Jewel.PEARL)
				draw_colored_polygon(PackedVector2Array([p + Vector2(1, -10), p + Vector2(9, -7), p + Vector2(1, -4)]), Jewel.RUBY)
	var you: Vector2 = origin + hero_at * Vector2(scale_to, cell / room_size.y)
	draw_circle(you, 6.0, Jewel.PEARL)
	draw_arc(you, 10.0, 0, TAU, 24, Jewel.CITRINE, 2.0)
	var key := "Gems are relics, the gold dot is the beacon, flags are checkpoints. Tap or press a key to close."
	draw_string(font, Vector2(20, origin.y + map_size.y + 30), key, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40, 15, Jewel.PEARL)
