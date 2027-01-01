extends RefCounted
## An empty shed and a tray of machines. Lay them out so the line makes what
## the ship wants, then keep the boiler in the green while it runs.
##
## A kettle needs steam: it touches the boiler, or a pipe that leads to it. It
## makes 2 crates a minute, 1 more for each press it touches, and 1 fewer for
## each kettle it touches. Green tea also needs a cooler beside its kettle.

const Art := preload("art.gd")
const NAMES := {"kettle": "Kettle", "pipe": "Pipe", "press": "Press", "cooler": "Cooler"}
const ABOUT := {"kettle": "Makes 2. Needs steam.", "pipe": "Carries steam from the boiler.", "press": "+1 for each kettle it touches.", "cooler": "Lets kettles beside it make green tea."}
const WAYS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const RUN := 30.0

var on: Node
var plan := {}
var laid := {}             # Vector2i to {kind, tea}
var running := false
var held := false
var _tool := "kettle"
var _tea := "black"
var _heat := 0.4
var _left := RUN
var _good := 0.0
var _vent := 0.0
var _advice := 0
var _hint := ""
var _made := {}
var _full_of := {}


func begin(works: Node, stage: Dictionary) -> void:
	on = works
	plan = stage
	_tea = stage.want.keys()[0]


func count(kind: String) -> int:
	return laid.values().filter(func(piece: Dictionary) -> bool: return piece.kind == kind).size()


func spare(kind: String) -> int:
	return int(plan.tray.get(kind, 0)) - count(kind)


func blocked(cell: Vector2i) -> bool:
	return cell == boiler() or [cell.x, cell.y] in (plan.pillars as Array).map(func(p: Array) -> Array: return [int(p[0]), int(p[1])])


func boiler() -> Vector2i:
	return Vector2i(int(plan.boiler[0]), int(plan.boiler[1]))


## Every place steam reaches: the boiler, and pipes that lead back to it.
func steamed() -> Dictionary:
	var out := {boiler(): true}
	var look := [boiler()]
	while not look.is_empty():
		var cell: Vector2i = look.pop_back()
		for way in WAYS:
			var next: Vector2i = cell + way
			if not out.has(next) and laid.get(next, {}).get("kind", "") == "pipe":
				out[next] = true
				look.append(next)
	return out


## What one kettle makes, and what is wrong when it makes nothing.
func output(cell: Vector2i, steam: Dictionary) -> Dictionary:
	var piece: Dictionary = laid[cell]
	var makes := 2
	var hot := false
	var cool := false
	for way in WAYS:
		hot = hot or steam.has(cell + way)
		match laid.get(cell + way, {}).get("kind", ""):
			"kettle": makes -= 1
			"press": makes += 1
			"cooler": cool = true
	if not hot:
		return {"makes": 0, "why": "No steam"}
	if piece.tea == "green" and not cool:
		return {"makes": 0, "why": "Too hot"}
	return {"makes": maxi(0, makes), "why": "" if makes > 0 else "Crowded"}


func totals() -> Dictionary:
	var out := {}
	for tea in plan.want:
		out[tea] = 0
	var steam := steamed()
	for cell in laid:
		if laid[cell].kind == "kettle":
			out[laid[cell].tea] = int(out.get(laid[cell].tea, 0)) + int(output(cell, steam).makes)
	return out


func enough() -> bool:
	var made := totals()
	for tea in plan.want:
		if made[tea] < int(plan.want[tea]):
			return false
	return true


func choose(kind: String) -> void:
	on.play("tap")
	if _tool == kind and kind == "kettle" and plan.want.size() > 1:
		_tea = "green" if _tea == "black" else "black"
	_tool = kind
	_hint = ABOUT.get(kind, "Press a machine to put it back in the tray.")


func press(cell: Vector2i) -> void:
	if blocked(cell) or running:
		return
	if laid.has(cell):
		var piece: Dictionary = laid[cell]
		if _tool != "away" and piece.kind == "kettle" and plan.want.size() > 1:
			piece.tea = "green" if piece.tea == "black" else "black"
			on.play("leaf")
		else:
			laid.erase(cell)
			on.play("tap")
		return
	if _tool == "away":
		return
	if spare(_tool) <= 0:
		_hint = "No more of those in the tray. Choose Take away to move one."
		on.play("meh")
		return
	laid[cell] = {"kind": _tool, "tea": _tea if _tool == "kettle" else ""}
	on.play("fill")


## Nan puts one machine where it works. Asking costs the third star.
func ask() -> void:
	var plans: Array = plan.get("answer", [])
	for step in plans:
		var cell := Vector2i(int(step[0]), int(step[1]))
		var want := {"kind": str(step[2]), "tea": str(step[3])}
		if laid.get(cell, {}) == want:
			continue
		laid.erase(cell)
		if spare(want.kind) <= 0:
			# Take back one that isn't in the answer.
			for other in laid.keys():
				if laid[other].kind == want.kind and not plans.any(func(s: Array) -> bool: return Vector2i(int(s[0]), int(s[1])) == other and str(s[2]) == want.kind):
					laid.erase(other)
					break
		laid[cell] = want
		_advice += 1
		_hint = "\"Try this one here,\" says Nan."
		on.play("leaf")
		return
	_hint = "\"That's how I'd do it,\" says Nan. \"Start her up.\""


func start() -> void:
	running = true
	_made = totals()
	on.play("train")


func tick(delta: float) -> void:
	if not running:
		return
	if _vent > 0.0:
		_vent -= delta
		_heat = move_toward(_heat, 0.3, delta * 0.5)
		return
	_heat = clampf(_heat + (0.42 if held else -0.34) * delta, 0.0, 1.0)
	if _heat >= 0.995 and not on.relaxed:
		_vent = 2.5
		held = false
		on.play("boil")
		return
	if in_green():
		_good += delta
	_left -= delta
	if _left <= 0.0:
		running = false
		var made := 0
		for tea in _made:
			made += int(_made[tea])
		on.stage_over({"share": clampf(_good / RUN * 1.12, 0.0, 1.0), "advice": _advice, "coins": int(40 + 60 * clampf(_good / RUN * 1.12, 0.0, 1.0)), "made": made})


func green() -> Vector2:
	var mid := 0.6 + 0.17 * sin((RUN - _left) * 0.45) + 0.05 * sin((RUN - _left) * 1.1)
	var half := 0.24 if on.relaxed else 0.13
	return Vector2(mid - half, mid + half)


func in_green() -> bool:
	return _vent <= 0.0 and _heat >= green().x and _heat <= green().y


func release() -> void:
	held = false


# --- where things are -------------------------------------------------------

func _shed() -> Rect2:
	var page: Vector2 = on.page
	var space := Rect2(8, 98, page.x - 16, page.y - 98 - 262) if on.upright else Rect2(8, 52, page.x * 0.55, page.y - 60)
	var cell := minf(space.size.x / int(plan.wide), space.size.y / int(plan.tall))
	var whole := Vector2(cell * int(plan.wide), cell * int(plan.tall))
	return Rect2(space.position + (space.size - whole) * 0.5, whole)


func _cell(cell: Vector2i) -> Rect2:
	var shed := _shed()
	var wide := shed.size.x / int(plan.wide)
	return Rect2(shed.position + Vector2(cell) * wide, Vector2(wide, wide))


func _side() -> Rect2:
	var page: Vector2 = on.page
	return Rect2(8, page.y - 254, page.x - 16, 246) if on.upright else Rect2(page.x * 0.55 + 18, 52, page.x * 0.45 - 26, page.y - 60)


func layout() -> void:
	var side := _side()
	if running:
		on.button("stoke", Rect2(side.position + Vector2(0, side.size.y * 0.42), Vector2(side.size.x, side.size.y * 0.58)), "Hold to stoke the boiler", func() -> void: held = true, {"key": KEY_SPACE, "main": true})
		return
	for y in int(plan.tall):
		for x in int(plan.wide):
			if not blocked(Vector2i(x, y)):
				on.button("cell%d,%d" % [x, y], _cell(Vector2i(x, y)), "", press.bind(Vector2i(x, y)), {"draws": false})
	var kinds: Array = plan.tray.keys() + ["away"]
	var top := side.position.y + 62.0
	var tall := (side.size.y - 62 - 34 - 50) / (1 if on.upright else 2)
	var across := kinds.size() if on.upright else int(ceil(kinds.size() / 2.0))
	for i in kinds.size():
		var kind: String = kinds[i]
		var rect := Rect2(side.position.x + (i % across) * side.size.x / across, top + (i / across) * tall, side.size.x / across, tall).grow(-2)
		on.button("tool" + kind, rect, "", choose.bind(kind), {"draws": false, "key": KEY_1 + i})
	var low := side.end.y - 46
	on.button("ask", Rect2(side.position.x, low, side.size.x * 0.34, 46), "Ask Nan", ask)
	on.button("start", Rect2(side.position.x + side.size.x * 0.36, low, side.size.x * 0.64, 46), "Start the works", start, {"main": true, "on": enough()})


# --- drawing ----------------------------------------------------------------

func draw() -> void:
	var shed := _shed()
	on.box(shed.grow(4), on.tint.floor, on.tint.brass, 2, 6)
	var steam := steamed()
	for y in int(plan.tall):
		for x in int(plan.wide):
			_draw_cell(Vector2i(x, y), steam)
	var side := _side()
	if running:
		_draw_run(side)
		return
	var made := totals()
	var i := 0
	for tea in plan.want:
		var part: float = side.size.x / plan.want.size()
		var rect := Rect2(side.position.x + i * part, side.position.y, part, 58).grow(-2)
		var done: bool = made[tea] >= int(plan.want[tea])
		on.box(rect, Color(on.tint.panel, 0.92), on.tint.good if done else Color(on.tint.ink, 0.3), 2)
		Art.leaf(on, tea, rect.position + Vector2(20, 20), 11, Color(str(on.teas[tea].colour)))
		on.words(Rect2(rect.position + Vector2(38, 5), Vector2(rect.size.x - 44, 30)), "%s: %d of %d%s" % [on.teas[tea].name, made[tea], int(plan.want[tea]), ", enough" if done else ""], 16, on.tint.ink)
		on.meter(Rect2(rect.position + Vector2(8, 42), Vector2(rect.size.x - 16, 8)), float(made[tea]) / int(plan.want[tea]), on.tint.good if done else on.tint.steam)
		i += 1
	for b in on._buttons:
		if str(b.id).begins_with("tool"):
			_draw_tool(b.rect, str(b.id).trim_prefix("tool"))
	on.words(Rect2(side.position.x + 4, side.end.y - 82, side.size.x - 8, 34), _hint if _hint != "" else "Choose a machine, then press the floor.", 13.5, on.tint.ink, 0.5)


func _draw_tool(rect: Rect2, kind: String) -> void:
	var picked := kind == _tool
	on.box(rect, on.tint.card.lightened(0.12) if picked else Color(on.tint.card, 0.85), on.tint.ink if picked else Color(on.tint.ink, 0.25), 3.0 if picked else 1.2)
	if on.focused("tool" + kind):
		on.box(rect.grow(2), Color.TRANSPARENT, on.tint.ink, 3)
	var spot := Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.36)
	if kind == "away":
		on.draw_line(spot - Vector2(9, 9), spot + Vector2(9, 9), on.tint.ink, 4)
		on.draw_line(spot + Vector2(-9, 9), spot + Vector2(9, -9), on.tint.ink, 4)
		on.words(Rect2(rect.position.x + 2, rect.position.y + rect.size.y * 0.6, rect.size.x - 4, rect.size.y * 0.38), "Take away", 13, on.tint.ink, 0.5)
		return
	_draw_piece(kind, spot, minf(rect.size.y * 0.5, rect.size.x * 0.6), _tea, true, {})
	on.words(Rect2(rect.position.x + 2, rect.position.y + rect.size.y * 0.62, rect.size.x - 4, rect.size.y * 0.36), "%s ×%d" % [NAMES[kind], spare(kind)], 13, on.tint.ink if spare(kind) > 0 else Color(on.tint.ink, 0.5), 0.5)


func _draw_cell(cell: Vector2i, steam: Dictionary) -> void:
	var rect := _cell(cell)
	on.box(rect.grow(-1.5), on.tint.floor.lightened(0.07 if (cell.x + cell.y) % 2 == 0 else 0.12), Color.TRANSPARENT, 1, 4)
	var mid := rect.get_center()
	var big := rect.size.x
	if cell == boiler():
		on.box(rect.grow(-4), on.tint.brass.darkened(0.3), on.tint.brass, 2, 12)
		on.draw_circle(mid - Vector2(0, big * 0.08), big * 0.25, Color("2a1a18"))
		Art.flame(on, mid + Vector2(0, big * 0.12), big * 0.5)
		on.words(Rect2(rect.position + Vector2(4, big * 0.68), Vector2(big - 8, big * 0.25)), "Boiler", 13, Color("fff3da"), 0.5)
	elif blocked(cell):
		on.box(rect.grow(-big * 0.14), Color("8b8392"), Color("5c5566"), 2, 4)
		on.box(rect.grow(-big * 0.26), Color("a39bab"), Color.TRANSPARENT, 1, 3)
	elif laid.has(cell):
		var piece: Dictionary = laid[cell]
		var links := {}
		for way in WAYS:
			var other := cell + (way as Vector2i)
			links[way] = other == boiler() or laid.get(other, {}).get("kind", "") in ["pipe", "kettle"]
		_draw_piece(piece.kind, mid, big * 0.8, piece.tea, steam.has(cell), links)
		if piece.kind == "kettle":
			var out := output(cell, steam)
			var tag := Rect2(rect.position + Vector2(3, big - 21), Vector2(big - 6, 18))
			on.box(tag, Color(on.tint.back, 0.85), Color.TRANSPARENT, 1, 5)
			on.words(tag.grow(-1), "%s" % out.why if out.why != "" else "Makes %d" % out.makes, 12.5, on.tint.bad if out.why != "" else on.tint.good, 0.5)
	if on.focused("cell%d,%d" % [cell.x, cell.y]):
		on.box(rect.grow(-1), Color.TRANSPARENT, on.tint.ink, 3, 5)


func _draw_piece(kind: String, mid: Vector2, big: float, tea: String, hot: bool, links: Dictionary) -> void:
	match kind:
		"kettle":
			Art.kettle(on, mid - Vector2(big * 0.07, big * 0.06), big * 0.44, on.tint.kettle, Color(str(on.teas.get(tea, {"colour": "888888"}).colour)), 0.8)
			if on.teas.has(tea):
				var spot := mid + Vector2(-big * 0.44, -big * 0.42)
				on.draw_circle(spot, big * 0.15, Color(on.tint.back, 0.8))
				Art.leaf(on, tea, spot, big * 0.11, Color(str(on.teas[tea].colour)))
		"pipe":
			var colour: Color = on.tint.brass if hot else Color("7d7585")
			var ends := []
			for way in links:
				if links[way]:
					ends.append(way)
			if ends.is_empty():
				ends = [Vector2i(1, 0), Vector2i(-1, 0)]
			for way in ends:
				on.draw_line(mid, mid + Vector2(way) * big * 0.62, colour.darkened(0.35), big * 0.3)
				on.draw_line(mid, mid + Vector2(way) * big * 0.62, colour, big * 0.18)
			on.draw_circle(mid, big * 0.2, colour)
			if hot and not links.is_empty():
				Art.steam(on, mid, big * 0.25, 0.8)
		"press":
			on.box(Rect2(mid - Vector2(big * 0.38, big * 0.38), Vector2(big * 0.76, big * 0.14)), Color("66758f"), Color.TRANSPARENT, 1, 3)
			var down := sin(on.clock * 4.0) * big * 0.05
			on.draw_rect(Rect2(mid.x - big * 0.07, mid.y - big * 0.26, big * 0.14, big * 0.24 + down), on.tint.brass)
			on.box(Rect2(mid.x - big * 0.27, mid.y - big * 0.04 + down, big * 0.54, big * 0.13), Color("93a3bd"), Color.TRANSPARENT, 1, 3)
			on.box(Rect2(mid - Vector2(big * 0.38, -big * 0.2), Vector2(big * 0.76, big * 0.17)), Color("66758f"), Color.TRANSPARENT, 1, 3)
		"cooler":
			on.box(Rect2(mid - Vector2(big * 0.34, big * 0.36), Vector2(big * 0.68, big * 0.72)), Color("4f9fc4"), Color("bfe8f7"), 2, 6)
			for i in 3:
				var way := Vector2.from_angle(i * PI / 3.0 + PI / 6.0) * big * 0.23
				on.draw_line(mid - way, mid + way, Color("f2fbff"), big * 0.055)


func _draw_run(side: Rect2) -> void:
	var top := Rect2(side.position, Vector2(side.size.x, side.size.y * 0.4))
	on.box(top, Color(on.tint.panel, 0.94), on.tint.good if in_green() else Color(on.tint.ink, 0.3), 2.5)
	var text := "Too much steam! Letting it out..." if _vent > 0.0 else ("In the green: crates are flying" if in_green() else ("Too cool: hold to stoke" if _heat < green().x else "Too hot: let go"))
	on.words(Rect2(top.position + Vector2(8, 4), Vector2(top.size.x - 16, top.size.y * 0.32)), "%s   %d s" % [text, int(ceil(_left))], 15, on.tint.ink, 0.5)
	var bar := Rect2(top.position + Vector2(12, top.size.y * 0.42), Vector2(top.size.x - 24, top.size.y * 0.26))
	on.box(bar, Color(on.tint.back, 0.85), Color(on.tint.ink, 0.3), 1, 8)
	var zone := green()
	on.box(Rect2(bar.position.x + bar.size.x * zone.x, bar.position.y, bar.size.x * (zone.y - zone.x), bar.size.y), on.tint.good, Color.TRANSPARENT, 1, 6)
	var x := bar.position.x + bar.size.x * _heat
	on.draw_line(Vector2(x, bar.position.y - 5), Vector2(x, bar.end.y + 5), on.tint.ink, 5)
	on.words(Rect2(top.position.x + 12, bar.end.y + 5, 90, top.end.y - bar.end.y - 8), "Shipped", 13, on.tint.ink)
	on.meter(Rect2(top.position.x + 78, bar.end.y + (top.end.y - bar.end.y) * 0.5 - 2, top.size.x - 92, 9), _good / RUN * 1.12, on.tint.steam)
