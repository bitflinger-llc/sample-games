extends Node2D
## A course built from rows of text, one character a tile of 50 pixels:
##
##   #  ground          =  a plank ledge       S  where the hero starts
##   F  the flag        C  a checkpoint        *  a star
##   ^  spikes          w  a walker            a-h  a sign (its words are in "signs")
##   !  a spring: solid, and a jump from it goes far higher
##
## Any other character is looked up in the `course.legend` rule, which names
## the item it places, so a game built on Paper Run adds a tile by adding a
## line there. A legend entry "relic:dash" places a `relic` and calls
## `setup("dash")` on it.

const Kit := preload("res://layers/paper-run/kit.gd")
const TILE := 50.0
const SOLID := "#=!"

var data: Dictionary = {}
var rows: Array = []
var spawn := Vector2(125, 600)
## The course's edges, in world pixels.
var bounds := Rect2()
var colours := {}
## The stars, in reading order. Each knows its place in it as `index`.
var stars: Array = []
var checkpoints: Array = []
var _solid: Array = []


## Builds the course in `data` ({"rows", "signs"}) with the items in `items`
## (Variations.items()) and the characters in `legend`.
func build(course: Dictionary, legend: Dictionary, items: Dictionary) -> void:
	data = course
	rows = course.get("rows", [])
	var wide := 0
	for row in rows:
		wide = maxi(wide, str(row).length())
	bounds = Rect2(0, 0, wide * TILE, rows.size() * TILE)
	colours = {"ground": Color("3f7d6b"), "lip": Color("6fae96"), "ledge": Color("d99a3c"),
		"ledge_lip": Color("f0c66e")}
	var custom: Variant = Variations.rule("course.colours", {})
	if custom is Dictionary:
		for key in custom:
			colours[key] = Color(custom[key])
	_solid = []
	for r in rows.size():
		var line := PackedByteArray()
		line.resize(wide)
		for c in wide:
			line[c] = 1 if _at(c, r) in SOLID else 0
		_solid.append(line)
	_bodies()
	var signs: Dictionary = course.get("signs", {})
	for r in rows.size():
		for c in wide:
			var ch := _at(c, r)
			var feet := Vector2(c * TILE + TILE / 2.0, (r + 1) * TILE)
			match ch:
				".", " ", "#", "=", "!":
					pass
				"S":
					spawn = feet
				"*":
					var star: Node2D = _place(items, "star", Vector2(feet.x, r * TILE + TILE / 2.0), "")
					if star:
						star.set_meta("index", stars.size())
						stars.append(star)
				"F":
					_place(items, "flag", feet, "")
				"C":
					var flag: Node2D = _place(items, "checkpoint", feet, "")
					if flag:
						flag.set_meta("index", checkpoints.size())
						checkpoints.append(flag)
				"^":
					_place(items, "spike", feet, "")
				"w":
					var walker: Node2D = _place(items, "walker", feet, "")
					if walker and walker.has_method("patrol"):
						var span := _ledge(c, r + 1)
						walker.patrol(span.x + 23.0, span.y - 23.0)
				_:
					if signs.has(ch):
						_place(items, "sign", feet, signs[ch])
					elif legend.has(ch):
						var entry: String = str(legend[ch])
						var parts := entry.split(":", true, 1)
						_place(items, parts[0], feet if parts[0] != "star" else Vector2(feet.x, r * TILE + TILE / 2.0), parts[1] if parts.size() > 1 else "")


func _at(c: int, r: int) -> String:
	if r < 0 or r >= rows.size():
		return "."
	var row: String = rows[r]
	return row[c] if c >= 0 and c < row.length() else "."


## Whether the hero standing with its feet at `feet` is on a spring.
func spring_under(feet: Vector2, half_width: float) -> bool:
	var r := int(floor((feet.y + 2.0) / TILE))
	for x in [feet.x - half_width + 4.0, feet.x, feet.x + half_width - 4.0]:
		if _at(int(floor(x / TILE)), r) == "!":
			return true
	return false


func solid(c: int, r: int) -> bool:
	if r < 0 or r >= _solid.size() or c < 0 or c >= _solid[r].size():
		return false
	return _solid[r][c] == 1


func _place(items: Dictionary, item_name: String, at: Vector2, arg: String) -> Node2D:
	if not items.has(item_name):
		push_warning("the course names an item nobody registered: " + item_name)
		return null
	var item: Node2D = items[item_name].build.call()
	item.position = at
	if arg != "":
		if item.has_method("setup"):
			item.setup(arg)
		item.set_meta("arg", arg)
	add_child(item)
	return item


## The open ground a walker standing on row `r` can pace: from the wall or
## edge on its left to the one on its right, in world pixels.
func _ledge(c: int, r: int) -> Vector2:
	var from := c
	while from > 0 and solid(from - 1, r) and not solid(from - 1, r - 1):
		from -= 1
	var to := c
	while solid(to + 1, r) and not solid(to + 1, r - 1):
		to += 1
	return Vector2(from * TILE, (to + 1) * TILE)


## One collision box for each run of solid tiles, runs of the same width in
## rows below joined to it.
func _bodies() -> void:
	var taken := {}
	for r in _solid.size():
		var c := 0
		while c < _solid[r].size():
			if _solid[r][c] == 0 or taken.has(Vector2i(c, r)):
				c += 1
				continue
			var end := c
			while end + 1 < _solid[r].size() and _solid[r][end + 1] == 1 and not taken.has(Vector2i(end + 1, r)):
				end += 1
			var bottom := r
			while bottom + 1 < _solid.size() and _run(bottom + 1, c, end):
				bottom += 1
			for rr in range(r, bottom + 1):
				for cc in range(c, end + 1):
					taken[Vector2i(cc, rr)] = true
			var body := StaticBody2D.new()
			body.position = Vector2(c * TILE, r * TILE)
			var box := RectangleShape2D.new()
			box.size = Vector2((end - c + 1) * TILE, (bottom - r + 1) * TILE)
			var collider := CollisionShape2D.new()
			collider.shape = box
			collider.position = box.size / 2.0
			body.add_child(collider)
			add_child(body)
			c = end + 1


func _run(r: int, from: int, to: int) -> bool:
	if from > 0 and _solid[r][from - 1] == 1:
		return false
	if to + 1 < _solid[r].size() and _solid[r][to + 1] == 1:
		return false
	for c in range(from, to + 1):
		if _solid[r][c] == 0:
			return false
	return true


func _draw() -> void:
	for r in rows.size():
		var row: String = rows[r]
		for c in row.length():
			var ch := row[c]
			if not ch in SOLID:
				continue
			var cell := Rect2(c * TILE, r * TILE, TILE, TILE)
			draw_rect(Rect2(cell.position + Vector2(8, 8), cell.size), Color(Kit.INK, 0.18))
	for r in rows.size():
		var row: String = rows[r]
		for c in row.length():
			var ch := row[c]
			if not ch in SOLID:
				continue
			var plank := ch == "="
			var cell := Rect2(c * TILE, r * TILE, TILE + 0.5, TILE + 0.5)
			if ch == "!":
				_draw_spring(cell)
				continue
			var fill: Color = colours.ledge if plank else colours.ground
			# A little paper grain: every other tile a shade darker.
			if (c + r) % 2 == 1:
				fill = fill.darkened(0.05)
			draw_rect(cell, fill)
			if not solid(c, r - 1):
				draw_rect(Rect2(cell.position, Vector2(cell.size.x, 14)), colours.ledge_lip if plank else colours.lip)
			if plank:
				draw_line(cell.position + Vector2(0, TILE - 2), cell.position + Vector2(TILE, TILE - 2), Color(Kit.INK, 0.3), 3.0)


## A spring: a jewel-coloured pad on a folded paper coil.
func _draw_spring(cell: Rect2) -> void:
	var base: Color = colours.get("spring", Color("c2417a"))
	draw_rect(Rect2(cell.position + Vector2(0, 30), Vector2(TILE, 20)), colours.ground)
	var coil := PackedVector2Array()
	for i in 7:
		coil.append(cell.position + Vector2(10 + (30 if i % 2 == 0 else 0), 30 - i * 3.0))
	draw_polyline(coil, Color(Kit.INK, 0.6), 4.0)
	draw_rect(Rect2(cell.position + Vector2(2, 4), Vector2(TILE - 4, 10)), base)
	draw_rect(Rect2(cell.position + Vector2(2, 4), Vector2(TILE - 4, 3)), base.lightened(0.35))
