extends RefCounted
## The game itself, with nothing on the screen: panes, beads, the bat, boons
## and the one clock they all run on. Nothing here uses the physics engine: a
## bead is a point with a radius, moved in steps so short that even the
## fastest one can't skip through a pane.
##
## Every time in the game counts down in `_step`, so pausing, a slow frame or
## a new window can never leave a boon running.

## Something happened: the board sends these on as the game's events.
signal told(event_name: String, payload: Dictionary)
## Something to show or say that isn't an event: `what` and where.
signal sparked(what: String, at: Vector2, colour: String)

const STEP := 1.0 / 240.0
## A frame longer than this slows the game rather than letting it leap.
const LONGEST := 0.1
## The two shapes of the board: beside each other's walls, and what fits.
const WIDE := {"size": Vector2(1280, 720), "left": 30.0, "top": 60.0, "bat_y": 660.0, "cells": Vector2(50, 90), "across": 1180.0, "row": 40.0, "radius": 10.0, "bat": 1.0, "pace": 1.0}
const TALL := {"size": Vector2(720, 1080), "left": 10.0, "top": 10.0, "bat_y": 1000.0, "cells": Vector2(18, 44), "across": 684.0, "row": 48.0, "radius": 12.0, "bat": 0.76, "pace": 1.15}
const BEADS_MOST := 12
const MEND_AFTER := 8.0
const HOLD_LONGEST := 4.0

var shape := WIDE
var window := {}                      # the window being played; {} is the old wall
var cells := {}                       # Vector2i -> pane
var beads: Array[Dictionary] = []     # {at, way, inside, free, held}
var boons: Array[Dictionary] = []     # {at, kind}
var timers := {}                      # boon -> seconds left
var spans := {}                       # boon -> seconds it began with
var bat := 640.0
var points := 0
var lives := 0
var returns := 0                      # times a bead came off the bat
var lost := 0                         # beads lost in this window
var clock := 0.0                      # seconds a bead has been in play
var served := false
var over := false
var cleared := false
var aim := 0.0                        # where the next serve goes, in radians
var fallen := 0.0                     # how far a sinking wall has come down
var pace := 1.0                       # what the way of playing does to the speed
var girth := 1.0                      # and to the bat
var spare := 0                        # and beads added
var push := 0.0                       # the arrow keys, -1 to 1

var _columns := 1
var _rows := 1
var _left_over := 0.0
var _quick := 1.0
var _dry := 0.0                       # seconds since a pane was last hit
var _gift := 0.0
var _echo_time := 9.0
var _aim_clock := 0.0
var _needed := 0
var _rng := RandomNumberGenerator.new()


# --- Setting up -------------------------------------------------------------

func start(from: Dictionary, seed_: int = 0) -> void:
	if seed_ == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_
	window = from
	cells.clear()
	_end_boons()
	var rows: Array = _grid()
	_rows = rows.size()
	_columns = 1
	for row in rows:
		_columns = maxi(_columns, row.size())
	for y in rows.size():
		for x in rows[y].size():
			var pane := _pane(str(rows[y][x]))
			if not pane.is_empty():
				pane.cell = Vector2i(x, y)
				cells[pane.cell] = pane
	points = 0
	returns = 0
	lost = 0
	clock = 0.0
	fallen = 0.0
	_echo_time = float(window.get("echo", 9.0))
	_gift = 0.0
	_dry = 0.0
	_left_over = 0.0
	lives = most_lives()
	over = false
	cleared = false
	_count()
	ready_bead()


func most_lives() -> int:
	return int(Variations.rule("lives", 3)) + spare + int(window.get("beads", 0))


## A window's rows are two letters a pane: what it is, then its colour. With
## `fold`, only the left half is written: 1 when the last column is the
## middle, 2 when the halves meet. The old wall's rows are one letter a pane.
func _grid() -> Array:
	if not window.is_empty():
		return grid_of(window)
	return Array(Variations.rule("panes", [])).map(func(row: Variant) -> Array: return Array(str(row).split("")))


static func grid_of(from: Dictionary) -> Array:
	var out := []
	for row in from.get("rows", []):
		var line := Array(str(row).split(" ", false))
		var fold := int(from.get("fold", 0))
		if fold > 0:
			var half := line.duplicate()
			if fold == 1:
				half.pop_back()
			half.reverse()
			line.append_array(half)
		out.append(line)
	return out


func _pane(mark: String) -> Dictionary:
	var kinds := {"1": "plain", "2": "plain", "3": "plain", "+": "bright", "?": "hidden", "#": "lead", "*": "jewel", "K": "key", "E": "echo", "M": "mend", "B": "burst", "I": "iron", "C": "cold"}
	if mark == "" or not kinds.has(mark[0]):
		return {}
	var knocks := {"2": 2, "3": 3, "M": 3, "C": 2}.get(mark[0], 1) as int
	return {"kind": kinds[mark[0]], "colour": mark[1] if mark.length() > 1 else "", "knocks": knocks, "full": knocks, "rest": 0.0, "lit": 0.0}


## Turns the board for a tall or a wide screen, keeping everything where it
## was in the picture.
func turn(tall: bool) -> void:
	var next := TALL if tall else WIDE
	if next == shape:
		return
	var by: Vector2 = next.size / shape.size
	bat *= by.x
	for bead in beads:
		bead.at *= by
		bead.free = 0.0
	for boon in boons:
		boon.at *= by
	shape = next


func radius() -> float:
	return shape.radius


func half_bat() -> float:
	return float(Variations.rule("bat.width", 170.0)) * shape.bat * girth * (1.6 if timers.has("wide") else 1.0) / 2.0


func speed() -> float:
	return float(Variations.rule("bead.speed", 560.0)) * shape.pace * pace * float(window.get("speed", 1.0)) * _quick * (0.6 if timers.has("slow") else 1.0)


func rect(pane: Dictionary) -> Rect2:
	var wide: float = shape.across / _columns
	return Rect2(shape.cells.x + pane.cell.x * wide + slide(pane.cell.y), shape.cells.y + pane.cell.y * shape.row + fallen, wide, shape.row).grow(-3.0)


## How far a row has slid from where it was made. `slides` in a window gives
## a row's reach in panes and the seconds it takes there and back.
func slide(row: int) -> float:
	var slides: Dictionary = window.get("slides", {})
	if not slides.has(row):
		return 0.0
	return float(slides[row][0]) * shape.across / _columns * sin(clock * TAU / float(slides[row][1]))


# --- What is left to do -----------------------------------------------------

func _count() -> void:
	_needed = 0
	for pane in cells.values():
		if needs(pane):
			_needed += 1


## Whether this pane has to go before the window is done.
func needs(pane: Dictionary) -> bool:
	if pane.kind == "lead":
		return false
	return window.get("goal", "clear") != "jewels" or pane.kind == "jewel"


func left() -> int:
	return _needed


## A keystone lets nothing through until it is the last pane standing.
func locked(pane: Dictionary) -> bool:
	if pane.kind != "key":
		return false
	for other in cells.values():
		if other.kind != "lead" and other.kind != "key":
			return true
	return false


# --- What the player does ---------------------------------------------------

func ready_bead() -> void:
	beads.clear()
	served = false
	_quick = 1.0
	_aim_clock = 0.0


func serve() -> void:
	if over:
		return
	if not served:
		served = true
		_dry = 0.0
		beads.append({"at": Vector2(bat, shape.bat_y - radius() - 2.0), "way": Vector2.UP.rotated(aim), "inside": {}, "free": 0.0, "held": 0.0})
		return
	for bead in beads:
		if bead.held > 0.0:
			bead.held = 0.0
			bead.way = Vector2.UP.rotated(aim)
			return


func holding() -> bool:
	return beads.any(func(bead: Dictionary) -> bool: return bead.held > 0.0)


# --- The clock --------------------------------------------------------------

func advance(delta: float) -> void:
	if over:
		return
	_left_over += minf(delta, LONGEST)
	while _left_over >= STEP and not over:
		_left_over -= STEP
		_step()


func _step() -> void:
	var half := half_bat()
	bat = clampf(bat + push * 900.0 * STEP, shape.left + half, shape.size.x - shape.left - half)
	_aim_clock += STEP
	aim = 0.85 * sin(_aim_clock * TAU / 2.6)
	if not served:
		return
	clock += STEP
	_dry += STEP
	for kind in timers.keys():
		timers[kind] -= STEP
		if timers[kind] <= 0.0:
			_end_boon(kind)
	_tend_panes()
	for bead in beads.duplicate():
		_fly(bead, half)
	_drop_boons(half)
	if _needed <= 0:
		_finish(true)
	elif beads.is_empty():
		_lose()


func _fly(bead: Dictionary, half: float) -> void:
	var r := radius()
	if bead.held > 0.0:
		bead.held -= STEP
		bead.at = Vector2(clampf(bat + bead.off, shape.left + r, shape.size.x - shape.left - r), shape.bat_y - r - 1.0)
		if bead.held <= 0.0:
			bead.way = Vector2.UP.rotated(aim)
		return
	bead.free += STEP
	_guide(bead)
	bead.at += bead.way * speed() * STEP
	if bead.at.x < shape.left + r:
		bead.at.x = shape.left + r
		bead.way.x = absf(bead.way.x)
	elif bead.at.x > shape.size.x - shape.left - r:
		bead.at.x = shape.size.x - shape.left - r
		bead.way.x = -absf(bead.way.x)
	if bead.at.y < shape.top + r:
		bead.at.y = shape.top + r
		bead.way.y = absf(bead.way.y)
	# Off the bat: where it lands on the bat sets the angle it leaves at.
	if bead.way.y > 0.0 and bead.at.y > shape.bat_y - r and bead.at.y < shape.bat_y + 14.0 and absf(bead.at.x - bat) < half + r:
		bead.way = Vector2((bead.at.x - bat) / half * 0.9, -1.0).normalized()
		bead.at.y = shape.bat_y - r
		bead.free = 0.0
		bead.inside.clear()
		returns += 1
		_quick = minf(_quick + float(window.get("quickens", 0.0)), 1.35)
		sparked.emit("bat", bead.at, "")
		if timers.has("hold") and not holding():
			bead.held = HOLD_LONGEST
			bead.off = bead.at.x - bat
			_aim_clock = 0.0
		return
	if bead.at.y > shape.bat_y + 40.0 and timers.has("net"):
		bead.at.y = shape.bat_y + 40.0
		bead.way.y = -absf(bead.way.y)
		_end_boon("net")
	if bead.at.y > shape.size.y + 20.0:
		beads.erase(bead)
		return
	_touch(bead)
	# A bead that has gone round and round without the bat is let out.
	if bead.free > 9.0:
		bead.free = 6.0
		bead.way = bead.way.rotated(0.35)
	if absf(bead.way.y) < 0.18:
		bead.way = Vector2(bead.way.x, 0.18 if bead.way.y >= 0.0 else -0.18).normalized()


## The few cells a bead could be touching, whatever its row has slid.
func _touch(bead: Dictionary) -> void:
	var r := radius()
	var wide: float = shape.across / _columns
	var top: float = shape.cells.y + fallen
	var pierces: bool = Variations.rule("bead.pierces", false)
	var nearest := {}
	var gap := Vector2.ZERO
	var touching := {}
	var slips: bool = bead.way.y < 0.0 and slipping()
	for y in range(floori((bead.at.y - r - top) / shape.row), floori((bead.at.y + r - top) / shape.row) + 1):
		if y < 0 or y >= _rows:
			continue
		var from: float = shape.cells.x + slide(y)
		for x in range(floori((bead.at.x - r - from) / wide), floori((bead.at.x + r - from) / wide) + 1):
			var pane: Dictionary = cells.get(Vector2i(x, y), {})
			if pane.is_empty() or (slips and (pane.kind == "lead" or locked(pane))):
				continue
			var box := rect(pane)
			var away: Vector2 = bead.at - bead.at.clamp(box.position, box.end)
			if away.length() >= r:
				continue
			touching[pane.cell] = true
			if pierces and not pane.kind in ["lead", "cold"] and not locked(pane):
				_knock(pane, pane.knocks, bead)
				continue
			if nearest.is_empty() or away.length() < gap.length():
				nearest = pane
				gap = away
	if not nearest.is_empty():
		var box := rect(nearest)
		if absf(gap.x) > absf(gap.y):
			bead.way.x = absf(bead.way.x) * signf(gap.x)
			bead.at.x = box.end.x + r if gap.x > 0.0 else box.position.x - r
		else:
			var up: bool = gap.y < 0.0 or (gap.y == 0.0 and bead.way.y > 0.0)
			bead.way.y = -absf(bead.way.y) if up else absf(bead.way.y)
			bead.at.y = box.position.y - r if up else box.end.y + r
		# One touch is one knock, however many steps it lasts.
		if not bead.inside.has(nearest.cell):
			_bounced(nearest, pierces, bead)
	bead.inside = touching


func _bounced(pane: Dictionary, pierces: bool, bead: Dictionary) -> void:
	match pane.kind:
		"lead":
			sparked.emit("lead", bead.at, "")
		"iron":
			sparked.emit("lead", bead.at, "")
		"cold" when pierces:
			pane.knocks = mini(pane.knocks + 1, 3)
			sparked.emit("cold", rect(pane).get_center(), "")
		"key" when locked(pane):
			sparked.emit("lead", bead.at, "")
		"echo":
			_dry = 0.0
			pane.lit = _echo_time
			sparked.emit("knock", bead.at, pane.colour)
			for other in cells.values():
				if other.kind == "echo" and other.lit <= 0.0:
					return
			for other in cells.values():
				if other.kind == "echo":
					_break(other)
		_:
			_knock(pane, 1, bead)


func _knock(pane: Dictionary, by: int, bead: Dictionary) -> void:
	_dry = 0.0
	pane.knocks -= by
	pane.rest = 0.0
	if pane.knocks > 0:
		sparked.emit("knock", bead.at, pane.colour)
	else:
		_break(pane)


func _break(pane: Dictionary) -> void:
	if not cells.has(pane.cell):
		return
	cells.erase(pane.cell)
	_dry = 0.0
	if needs(pane):
		_needed -= 1
	points += 30 if pane.kind in ["bright", "hidden", "jewel"] else 10
	var at := rect(pane).get_center()
	sparked.emit("break", at, pane.colour)
	told.emit("pane.broken", {"left": _needed, "points": points})
	if pane.kind == "burst":
		sparked.emit("burst", at, pane.colour)
		for y in [-1, 0, 1]:
			for x in [-1, 0, 1]:
				var near: Dictionary = cells.get(pane.cell + Vector2i(x, y), {})
				if not near.is_empty() and not near.kind in ["lead", "key", "iron", "cold", "echo"]:
					near.knocks -= 2
					near.rest = 0.0
					if near.knocks <= 0:
						_break(near)
	var kinds := _kinds()
	if pane.kind in ["bright", "hidden"] and not kinds.is_empty():
		boons.append({"at": at, "kind": str(kinds[_rng.randi() % kinds.size()])})


## The boons that may fall here: the window's own list, or the rule.
func _kinds() -> Array:
	return window.get("boons", Variations.rule("boons", []) + window.get("extra", []))


## Panes that change by themselves: glass that mends, echoes that fade, a
## wall that sinks, and the help a window gives when it is slow going.
func _tend_panes() -> void:
	var missed := false
	for pane in cells.values():
		if pane.kind == "mend" and pane.knocks < pane.full:
			pane.rest += STEP
			if pane.rest > MEND_AFTER:
				pane.rest = 0.0
				pane.knocks += 1
				sparked.emit("mend", rect(pane).get_center(), pane.colour)
		elif pane.kind == "echo" and pane.lit > 0.0:
			pane.lit -= STEP
			missed = missed or pane.lit <= 0.0
	if missed:
		# Each miss rings a little longer, so nobody is stuck here.
		_echo_time = minf(_echo_time + 1.5, 30.0)
	var gift: Array = window.get("gift", [])
	if not gift.is_empty() and boons.is_empty() and not timers.has(gift[0]):
		_gift += STEP
		if _gift > float(gift[1]):
			_gift = 0.0
			boons.append({"at": Vector2(shape.size.x * _rng.randf_range(0.2, 0.8), shape.top + 20.0), "kind": str(gift[0])})
	var sinks := float(window.get("sinks", 0.0))
	if sinks > 0.0:
		fallen += sinks * STEP
		var lowest := 0.0
		for pane in cells.values():
			lowest = maxf(lowest, rect(pane).end.y)
		if lowest > shape.bat_y - 110.0:
			sparked.emit("sunk", Vector2(shape.size.x / 2.0, lowest), "")
			beads.clear()


## When nothing has been hit for a while and little is left, a rising bead
## bends towards the nearest pane it can break. `guide.after` is how long.
func _guide(bead: Dictionary) -> void:
	if not guiding() or bead.way.y > 0.0:
		return
	var to := guide_to(bead.at)
	if to == Vector2.INF:
		return
	var turn_by := clampf(bead.way.angle_to(to - bead.at), -1.0, 1.0)
	bead.way = bead.way.rotated(clampf(turn_by, -1.6 * STEP, 1.6 * STEP))


func echo_time() -> float:
	return _echo_time


func guiding() -> bool:
	var after := float(Variations.rule("guide.after", 7.0))
	return after > 0.0 and served and not over and _dry > (after if _needed <= 8 else after * 2.0)


## After three times as long, a rising bead slips through lead as well, so a
## pane behind it can never keep a window from ending.
func slipping() -> bool:
	return guiding() and _dry > 3.0 * float(Variations.rule("guide.after", 7.0))


func guide_to(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var pierces: bool = Variations.rule("bead.pierces", false)
	for pane in cells.values():
		if not needs(pane) or locked(pane) or (pane.kind == "iron" and not pierces) or (pane.kind == "cold" and pierces) or (pane.kind == "echo" and pane.lit > 1.0):
			continue
		var at := rect(pane).get_center()
		if at.y < from.y and (best == Vector2.INF or from.distance_to(at) < from.distance_to(best)):
			best = at
	return best


# --- Boons ------------------------------------------------------------------

func _drop_boons(half: float) -> void:
	for boon in boons.duplicate():
		boon.at.y += 220.0 * STEP
		if boon.at.y > shape.bat_y - 14.0 and boon.at.y < shape.bat_y + 20.0 and absf(boon.at.x - bat) < half + 18.0:
			boons.erase(boon)
			catch_boon(str(boon.kind))
		elif boon.at.y > shape.size.y + 20.0:
			boons.erase(boon)


## How long a boon lasts: its own rule, such as `fire.seconds`, or
## `boon.seconds` for the ones made here. 0 for one that is over at once.
func lasts(kind: String) -> float:
	var own: Variant = Variations.rule(kind + ".seconds")
	if own is float or own is int:
		return float(own)
	return float(Variations.rule("boon.seconds", 10.0)) if kind in ["wide", "slow", "hold"] else 0.0


func catch_boon(kind: String) -> void:
	if kind == "split":
		for bead in beads.duplicate():
			if beads.size() < BEADS_MOST and bead.held <= 0.0:
				beads.append({"at": bead.at, "way": Vector2(-bead.way.x if absf(bead.way.x) > 0.1 else 0.5, bead.way.y).normalized(), "inside": bead.inside.duplicate(), "free": 0.0, "held": 0.0})
	elif kind == "net":
		# Stays until it has caught one bead.
		timers.net = INF
		spans.net = INF
	else:
		# Caught again while it lasts, a boon starts its time over.
		var seconds := lasts(kind)
		if seconds > 0.0:
			timers[kind] = seconds
			spans[kind] = seconds
	# Any other boon is one a game built on this one adds. It hears
	# `boon.caught`, does the rest, and puts things back at `boon.ended`.
	sparked.emit("caught", Vector2(bat, shape.bat_y), kind)
	told.emit("boon.caught", {"boon": kind})


func _end_boon(kind: String) -> void:
	timers.erase(kind)
	spans.erase(kind)
	told.emit("boon.ended", {"boon": kind})


func _end_boons() -> void:
	boons.clear()
	for kind in timers.keys():
		_end_boon(kind)


# --- Endings ----------------------------------------------------------------

func _lose() -> void:
	lives -= 1
	lost += 1
	_end_boons()
	# A wall that sinks goes back up.
	fallen = 0.0
	told.emit("bead.lost", {"lives": lives})
	if lives <= 0:
		_finish(false)
	else:
		ready_bead()


func _finish(won: bool) -> void:
	over = true
	cleared = won
	beads.clear()
	_end_boons()
	told.emit("game.ended", {"cleared": won, "points": points})


# --- Keeping a window half played -------------------------------------------

func keep() -> Dictionary:
	var panes := []
	for pane in cells.values():
		panes.append([pane.cell.x, pane.cell.y, pane.knocks])
	return {"panes": panes, "points": points, "lives": lives, "returns": returns, "lost": lost, "clock": clock}


## Puts back what `keep` gave, a bead waiting on the bat. False, with the
## window as new, when it doesn't fit this window.
func bring_back(kept: Dictionary) -> bool:
	if not kept.get("panes") is Array:
		return false
	var standing := {}
	for entry in kept.panes:
		if not entry is Array or entry.size() != 3 or not entry.all(func(n: Variant) -> bool: return n is int or n is float):
			return false
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if not cells.has(cell):
			return false
		standing[cell] = clampi(int(entry[2]), 1, 3)
	var gone := cells.keys().filter(func(cell: Vector2i) -> bool: return not standing.has(cell))
	var needed_left := 0
	for cell in standing:
		if needs(cells[cell]):
			needed_left += 1
	if needed_left == 0:
		return false
	for cell in gone:
		cells.erase(cell)
	for cell in standing:
		cells[cell].knocks = standing[cell]
	points = maxi(0, whole(kept.get("points"), 0))
	lives = clampi(whole(kept.get("lives"), 1), 1, most_lives())
	returns = maxi(0, whole(kept.get("returns"), 0))
	lost = maxi(0, whole(kept.get("lost"), 0))
	clock = maxf(0.0, float(whole(kept.get("clock"), 0)))
	_count()
	return true


static func whole(value: Variant, fallback: int) -> int:
	return int(value) if value is int or (value is float and is_finite(value)) else fallback
