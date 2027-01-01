extends RefCounted
## The judges' secret: three different leaves in three layers. Each try says
## how many leaves are right and in place, and how many belong elsewhere.

const Art := preload("art.gd")
const LAYERS := ["Bottom", "Middle", "Top"]

var on: Node
var plan := {}
var _secret: Array = []
var _try: Array = ["", "", ""]
var _past: Array = []      # {leaves, here, near}
var _at := 0
var _over := false


func begin(works: Node, stage: Dictionary) -> void:
	on = works
	plan = stage
	var jars: Array = on.teas.keys().slice(0, 6)
	jars.shuffle()
	_secret = jars.slice(0, 3)


func tries() -> int:
	return int(plan.tries) + (1 if on.relaxed else 0)


func put(leaf: String) -> void:
	if _over:
		return
	on.play("leaf")
	if leaf in _try:
		_try[_try.find(leaf)] = ""
	_try[_at] = leaf
	for i in 3:
		if _try[(_at + i) % 3] == "":
			_at = (_at + i) % 3
			return


func lift(layer: int) -> void:
	_at = layer
	_try[layer] = ""
	on.play("tap")


func taste() -> void:
	var here := 0
	var near := 0
	for i in 3:
		if _try[i] == _secret[i]:
			here += 1
		elif _try[i] in _secret:
			near += 1
	_past.append({"leaves": _try.duplicate(), "here": here, "near": near})
	_over = here == 3 or _past.size() >= tries()
	on.play("win" if here == 3 else ("meh" if not _over else "bad"))
	if not _over:
		_try = ["", "", ""]
		_at = 0


func done() -> void:
	var won: bool = _past[-1].here == 3
	var stars := 1
	if won:
		stars = 3 if _past.size() <= 4 else (2 if _past.size() <= 6 else 1)
	on.stage_over({"stars": stars, "coins": 25 * stars, "won": won, "tries": _past.size()})


func tick(_delta: float) -> void:
	pass


func _parts() -> Dictionary:
	var page: Vector2 = on.page
	if on.upright:
		return {"book": Rect2(8, 98, page.x - 16, page.y - 98 - 300), "pot": Rect2(8, page.y - 294, page.x - 16, 92), "jars": Rect2(8, page.y - 196, page.x - 16, 132), "go": Rect2(8, page.y - 58, page.x - 16, 50)}
	var half := page.x * 0.47
	return {"book": Rect2(8, 52, half - 8, page.y - 60), "pot": Rect2(half + 8, 52, page.x - half - 16, 92), "jars": Rect2(half + 8, 150, page.x - half - 16, page.y - 150 - 64), "go": Rect2(half + 8, page.y - 58, page.x - half - 16, 50)}


func layout() -> void:
	var parts := _parts()
	if _over:
		on.button("done", parts.go, "Go on", done, {"main": true})
		return
	for i in 3:
		on.button("layer%d" % i, Rect2(parts.pot.position + Vector2(i * parts.pot.size.x / 3, 0), Vector2(parts.pot.size.x / 3, parts.pot.size.y)).grow(-3), "", lift.bind(i), {"draws": false})
	var i := 0
	for leaf in on.teas.keys().slice(0, 6):
		var cell := Vector2(parts.jars.size.x / 3, parts.jars.size.y / 2)
		on.button("jar" + leaf, Rect2(parts.jars.position + Vector2(i % 3, i / 3) * cell, cell).grow(-3), "", put.bind(leaf), {"draws": false, "key": KEY_1 + i})
		i += 1
	on.button("taste", parts.go, "Let the judges taste it", taste, {"main": true, "on": not "" in _try})


func draw() -> void:
	var parts := _parts()
	on.box(parts.book, Color(on.tint.panel, 0.93), on.tint.brass, 2)
	var book: Rect2 = parts.book.grow(-8)
	on.words(Rect2(book.position, Vector2(book.size.x, 34)), "A tick: right leaf, right layer. A ring: right leaf, wrong layer.", 13, on.tint.ink)
	var row := minf((book.size.y - 38) / tries(), 52.0)
	for i in tries():
		var y := book.position.y + 38 + i * row
		var rect := Rect2(book.position.x, y, book.size.x, row - 3)
		on.box(rect, Color(on.tint.card, 0.75 if i < _past.size() else 0.25), Color.TRANSPARENT, 1, 7)
		on.words(Rect2(rect.position.x + 6, y, 18, row - 3), str(i + 1), 14, on.tint.ink)
		if i >= _past.size():
			continue
		var big := minf(row * 0.32, 13)
		for n in 3:
			Art.leaf(on, _past[i].leaves[n], Vector2(rect.position.x + 42 + n * big * 3.0, y + row * 0.46), big, Color(str(on.teas[_past[i].leaves[n]].colour)))
		var x := rect.position.x + 42 + 3 * big * 3.0
		for n in 3:
			var spot := Vector2(x + n * big * 2.3, y + row * 0.46)
			if n < _past[i].here:
				on.draw_circle(spot, big * 0.72, on.tint.good)
				on.draw_line(spot + Vector2(-big * 0.3, 0), spot + Vector2(-big * 0.05, big * 0.3), on.tint.back, 2.5)
				on.draw_line(spot + Vector2(-big * 0.05, big * 0.3), spot + Vector2(big * 0.35, -big * 0.3), on.tint.back, 2.5)
			elif n < _past[i].here + _past[i].near:
				on.draw_arc(spot, big * 0.66, 0, TAU, 20, on.tint.steam, 3)
			else:
				on.draw_circle(spot, 2.5, on.tint.dim)
		var left := rect.end.x - x - big * 7.0
		if left > 60.0:
			on.words(Rect2(x + big * 7.0, y, left - 4, row - 3), "%d right, %d misplaced" % [_past[i].here, _past[i].near], 12, on.tint.ink)
	if _over:
		var won: bool = _past[-1].here == 3
		var rect := Rect2(parts.pot.position, Vector2(parts.pot.size.x, parts.go.position.y - parts.pot.position.y - 8))
		on.box(rect, Color(on.tint.panel, 0.95), on.tint.good if won else on.tint.steam, 2)
		on.words(Rect2(rect.position + Vector2(10, 6), Vector2(rect.size.x - 20, rect.size.y * 0.45)), "\"That's it,\" say all three judges at once." if won else "The judges take pity and show you their tin. Here is the blend:", 17, on.tint.ink, 0.5)
		for i in 3:
			var at := rect.position + Vector2(rect.size.x * (0.22 + i * 0.28), rect.size.y * 0.68)
			Art.leaf(on, _secret[i], at, 17, Color(str(on.teas[_secret[i]].colour)))
			on.words(Rect2(at + Vector2(-45, 20), Vector2(90, 20)), str(on.teas[_secret[i]].name), 13, on.tint.ink, 0.5)
		return
	for i in 3:
		var rect := Rect2(parts.pot.position + Vector2(i * parts.pot.size.x / 3, 0), Vector2(parts.pot.size.x / 3, parts.pot.size.y)).grow(-3)
		on.box(rect, Color(on.tint.panel, 0.93), on.tint.ink if i == _at else Color(on.tint.ink, 0.3), 3.0 if i == _at else 1.2)
		if on.focused("layer%d" % i):
			on.box(rect.grow(2), Color.TRANSPARENT, on.tint.ink, 3)
		on.words(Rect2(rect.position + Vector2(4, 3), Vector2(rect.size.x - 8, 18)), LAYERS[i], 13, on.tint.ink, 0.5)
		if _try[i] != "":
			Art.leaf(on, _try[i], rect.get_center() + Vector2(0, 2), 17, Color(str(on.teas[_try[i]].colour)))
			on.words(Rect2(rect.position + Vector2(4, rect.size.y - 21), Vector2(rect.size.x - 8, 18)), str(on.teas[_try[i]].name), 13, on.tint.ink, 0.5)
	for b in on._buttons:
		if str(b.id).begins_with("jar"):
			var leaf := str(b.id).trim_prefix("jar")
			var used: bool = leaf in _try
			on.box(b.rect, Color(on.tint.card, 0.4 if used else 0.92), Color(on.tint.ink, 0.3), 1.2)
			if on.focused(b.id):
				on.box(b.rect.grow(2), Color.TRANSPARENT, on.tint.ink, 3)
			var big := minf(b.rect.size.y * 0.26, 15.0)
			Art.leaf(on, leaf, Vector2(b.rect.position.x + big * 1.7, b.rect.get_center().y), big, Color(str(on.teas[leaf].colour)))
			on.words(Rect2(b.rect.position.x + big * 3.1, b.rect.position.y, b.rect.size.x - big * 3.1 - 4, b.rect.size.y), str(on.teas[leaf].name), 15, on.tint.ink)
