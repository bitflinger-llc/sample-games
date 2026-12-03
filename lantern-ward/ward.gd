extends Control
## The road, the lanterns, the gloom and the purse. Touch a lantern in the tray
## to choose it, a stone to build it, a built lantern to brighten it, and Send
## to call the next wave. Keys: 1 to 9 choose, space sends.

const Lantern := preload("lantern.gd")

var coins := 0
var lives := 0
var wave := 0
var _rows: Array = []
var _road: Array[Vector2] = []        # square centres, start to gate
var _stones := {}                     # Vector2i -> a lantern (lantern.gd), or null
var _gloom: Array[Dictionary] = []    # {along, health, full, speed, bounty, slow}
var _flashes: Array[Dictionary] = []  # {from, to, colour, left}
var _to_send := 0
var _send_wait := 0.0
var _names: Array = []
var _chosen := 0
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_begin()


func _begin() -> void:
	_rows = Variations.rule("map")
	_names = (Variations.rule("lanterns") as Dictionary).keys()
	_stones.clear()
	_gloom.clear()
	_flashes.clear()
	var start := Vector2i(-1, -1)
	for y in _rows.size():
		for x in str(_rows[y]).length():
			var mark: String = str(_rows[y])[x]
			if mark == "S":
				start = Vector2i(x, y)
			elif mark == "o":
				_stones[Vector2i(x, y)] = null
	# Walk the road from the start to the gate, never turning back.
	_road.clear()
	var at := start
	var came := Vector2i(-9, -9)
	while at.x >= 0 and _road.size() < 400:
		_road.append(Vector2(at) + Vector2(0.5, 0.5))
		if _mark(at) == "G":
			break
		var next := Vector2i(-1, -1)
		for way in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var to: Vector2i = at + way
			if to != came and _mark(to) in [".", "G"]:
				next = to
				break
		came = at
		at = next
	coins = int(Variations.rule("purse.start", 30))
	lives = int(Variations.rule("gate.lives", 10))
	wave = 0
	_to_send = 0
	_over = false
	_note = "Build on the pale stones, then send the first wave"
	queue_redraw()


func _mark(at: Vector2i) -> String:
	if at.y < 0 or at.y >= _rows.size() or at.x < 0 or at.x >= str(_rows[at.y]).length():
		return "#"
	return str(_rows[at.y])[at.x]


func _lantern(kind: String) -> Dictionary:
	return (Variations.rule("lanterns") as Dictionary).get(kind, {})


func _cell() -> float:
	return minf(size.x * 0.96 / str(_rows[0]).length(), size.y * 0.72 / _rows.size())


func _origin() -> Vector2:
	var cell := _cell()
	return Vector2((size.x - cell * str(_rows[0]).length()) / 2.0, size.y * 0.1)


func _tray_rect(index: int) -> Rect2:
	var wide := minf(size.x * 0.2, (size.x * 0.76 - size.x * 0.012 * (_names.size() - 1)) / maxi(_names.size(), 1))
	return Rect2(size.x * 0.03 + index * (wide + size.x * 0.012), size.y * 0.85, wide, size.y * 0.12)


func _send_rect() -> Rect2:
	return Rect2(size.x * 0.81, size.y * 0.85, size.x * 0.16, size.y * 0.12)


# What a lantern may use. Each takes a gloom from `glooms()`.

## Every gloom on the road, as a list a lantern can go through.
func glooms() -> Array:
	return _gloom.duplicate()


## Where a gloom is, in squares.
func place(gloom: Dictionary) -> Vector2:
	return _place(gloom.along)


## Take health off a gloom. At none left it fades and pays its bounty.
func hurt(gloom: Dictionary, amount: float) -> void:
	if not _gloom.has(gloom):
		return
	gloom.health -= amount
	if gloom.health <= 0.0:
		_gloom.erase(gloom)
		coins += int(gloom.bounty)
		Variations.emit_event("gloom.faded", {"bounty": int(gloom.bounty)})


## Slow a gloom by `by` (0 to 1) for some seconds.
func slow(gloom: Dictionary, by: float, seconds: float) -> void:
	gloom.slow = seconds
	gloom.by = clampf(by, 0.0, 1.0)


## Draw a beam from one place to another, with a ring when it splashes.
func flash(from: Vector2, to: Vector2, colour: Color, splash := 0.0) -> void:
	_flashes.append({"from": from, "to": to, "colour": colour, "left": 0.12, "splash": splash})


## Where a gloom is, in squares, from how far along the road it has come.
func _place(along: float) -> Vector2:
	var index := clampi(int(along), 0, _road.size() - 2)
	return _road[index].lerp(_road[index + 1], clampf(along - index, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	if _over:
		var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_send()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and event.keycode - KEY_1 < _names.size():
			_chosen = event.keycode - KEY_1
	elif event is InputEventScreenTouch and event.pressed:
		if _send_rect().has_point(event.position):
			_send()
			return
		for i in _names.size():
			if _tray_rect(i).has_point(event.position):
				_chosen = i
				return
		var square := Vector2i(((event.position - _origin()) / _cell()).floor())
		if _stones.has(square):
			_build(square)


func _build(square: Vector2i) -> void:
	var there: Variant = _stones[square]
	if there == null:
		var kind: String = _names[_chosen]
		var cost := int(_lantern(kind).get("cost", 0))
		if cost > coins:
			_note = "A %s lantern costs %d" % [kind, cost]
			return
		coins -= cost
		var facts := _lantern(kind)
		var lantern: RefCounted = (facts["script"] as Script).new() if facts.get("script") is Script else Lantern.new()
		lantern.kind = kind
		lantern.facts = facts
		lantern.at = Vector2(square) + Vector2(0.5, 0.5)
		_stones[square] = lantern
		_note = "Built a %s lantern" % kind
		Variations.emit_event("lantern.built", {"lantern": kind, "level": 1})
	else:
		var cost := int(_lantern(there.kind).get("cost", 0)) * int(there.level)
		if there.level > int(Variations.rule("brighten.most", 2)):
			_note = "That lantern is as bright as it gets"
		elif cost > coins:
			_note = "Brightening it costs %d" % cost
		else:
			coins -= cost
			there.level += 1
			_note = "Brightened to level %d" % there.level
			Variations.emit_event("lantern.built", {"lantern": there.kind, "level": there.level})


func _send() -> void:
	var waves: Array = Variations.rule("waves")
	if _to_send > 0 or not _gloom.is_empty():
		_note = "Finish this wave first"
	elif wave < waves.size():
		wave += 1
		_to_send = int(waves[wave - 1][0])
		_send_wait = 0.0
		_note = "Wave %d of %d" % [wave, waves.size()]
		Variations.emit_event("wave.sent", {"wave": wave})


func _end(held: bool) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_note = ("The ward held with %d lives. Touch to play again" % lives) if held else "The gate fell. Touch to try again"
	Variations.emit_event("ward.ended", {"held": held, "lives": lives})


func _process(delta: float) -> void:
	queue_redraw()
	for flash in _flashes.duplicate():
		flash.left -= delta
		if flash.left <= 0.0:
			_flashes.erase(flash)
	if _over or _road.size() < 2:
		return
	var waves: Array = Variations.rule("waves")
	if _to_send > 0:
		_send_wait -= delta
		if _send_wait <= 0.0:
			var facts: Array = waves[wave - 1]
			_gloom.append({"along": 0.0, "health": float(facts[1]), "full": float(facts[1]), "speed": float(facts[2]), "bounty": int(facts[3]), "slow": 0.0})
			_to_send -= 1
			_send_wait = 0.7
	for gloom in _gloom.duplicate():
		gloom.slow = maxf(0.0, gloom.slow - delta)
		gloom.along += gloom.speed * delta * (1.0 - float(gloom.get("by", 0.0)) if gloom.slow > 0.0 else 1.0)
		if gloom.along >= _road.size() - 1:
			_gloom.erase(gloom)
			lives -= 1
			Variations.emit_event("gate.reached", {"lives": lives})
			if lives <= 0:
				_end(false)
				return
	for square in _stones:
		var lantern: Variant = _stones[square]
		if lantern == null:
			continue
		lantern.wait -= delta
		if lantern.wait > 0.0:
			continue
		var target: Variant = lantern.aim(self)
		if target == null:
			continue
		lantern.wait = float(lantern.facts.get("beats", 1.0))
		lantern.strike(self, target)
	if _to_send == 0 and _gloom.is_empty() and wave >= waves.size():
		_end(true)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var cell := _cell()
	var origin := _origin()
	draw_rect(Rect2(Vector2.ZERO, size), _tint.moor)
	for y in _rows.size():
		for x in str(_rows[y]).length():
			var mark := _mark(Vector2i(x, y))
			var rect := Rect2(origin + Vector2(x, y) * cell, Vector2(cell, cell))
			if mark in [".", "S", "G"]:
				draw_rect(rect, _tint.road)
			if mark == "G":
				draw_rect(rect.grow(-cell * 0.2), _tint.gate)
			elif mark == "o":
				draw_circle(rect.get_center(), cell * 0.36, _tint.stone)
	for square in _stones:
		var lantern: Variant = _stones[square]
		if lantern == null:
			continue
		var middle: Vector2 = origin + (Vector2(square) + Vector2(0.5, 0.5)) * cell
		var colour: Color = lantern.colour()
		draw_circle(middle, cell * 0.28, colour)
		for pip in int(lantern.level):
			draw_circle(middle + Vector2((pip - (int(lantern.level) - 1) / 2.0) * cell * 0.2, cell * 0.4), cell * 0.06, ink)
	for gloom in _gloom:
		var middle: Vector2 = origin + _place(gloom.along) * cell
		var body: Color = _tint.gloom
		draw_circle(middle, cell * 0.26, body.lightened(0.4) if gloom.slow > 0.0 else body)
		draw_rect(Rect2(middle + Vector2(-cell * 0.3, -cell * 0.42), Vector2(cell * 0.6 * clampf(gloom.health / gloom.full, 0.0, 1.0), cell * 0.07)), ink)
	for flash in _flashes:
		draw_line(origin + flash.from * cell, origin + flash.to * cell, flash.colour, 4.0)
		if flash.splash > 0.0:
			draw_arc(origin + flash.to * cell, flash.splash * cell, 0.0, TAU, 32, flash.colour, 3.0)
	var waves: Array = Variations.rule("waves")
	var top := "Wave %d of %d     Coins %d     Gate %d" % [wave, waves.size(), coins, lives]
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.055), top, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.09), _note, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink.darkened(0.2))
	for i in _names.size():
		var rect := _tray_rect(i)
		var facts := _lantern(_names[i])
		draw_rect(rect, _tint.button)
		if i == _chosen:
			draw_rect(rect, ink, false, 3.0)
		draw_circle(rect.position + Vector2(rect.size.y * 0.45, rect.size.y * 0.5), rect.size.y * 0.24, Color(str(facts.get("colour", "f0ecfa"))))
		draw_string(font, Vector2(rect.position.x + rect.size.y * 0.85, rect.position.y + rect.size.y * 0.62), "%s  %d" % [_names[i], int(facts.get("cost", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	var send := _send_rect()
	draw_rect(send, _tint.gate)
	draw_string(font, Vector2(send.position.x, send.position.y + send.size.y * 0.62), "Send", HORIZONTAL_ALIGNMENT_CENTER, send.size.x, 26, _tint.moor)
