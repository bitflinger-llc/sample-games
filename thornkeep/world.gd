extends Node2D
## One keep, played: the map, the hero, the creatures, and their drawing, in
## the keep's own coordinates (48 to a tile). The screen (game.gd) moves and
## scales this node like a camera, reads the hero's state for the HUD, and
## feeds it `way` (where the hero walks) and `swing()`.
##
## The map is text, one string a row. The keep's own marks:
##   #  wall              .  floor              @  where the hero starts
##   D  locked door (a key opens it)            k  key
##   L  lever: a swing or a bump flips every gate, G shut and O open
##   T  bramble: a swing cuts it away           X  stairs down: the keep is done
##   h  heart              $  gem (optional; the result counts them)
##   e  imp: chases        a  wisp: throws sparks from afar
##   B  brute: winds up, then charges           W  the Thorn Warden
## A child adds marks of its own with the `tiles` rule (see _tile()).

signal hurt(hearts: int)
signal fell
signal cleared
signal said(text: String)

const TILE := 48.0
const HERO_R := 13.0
const WAKE_AFTER := 1.5        # nothing stirs in the first moments of a keep
const WAKE_TILES := 6.0
const TELL := 0.6              # a creature shows "!" this long before it acts
const SOLID := "#DGTL"

const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const RUBY := Color("e3386b")
const AQUA := Color("2ee6c5")
const AMETHYST := Color("7b4fe0")
const SAPPHIRE := Color("2f6bea")
const EMERALD := Color("2ecc71")

var keep: Dictionary = {}
var rows: Array = []            # terrain only, one string a row
var tiles: Dictionary = {}      # a child's own marks
var tint: Dictionary = {}
var map_size := Vector2.ZERO
var state := "play"             # play, fell, cleared
var time := 0.0
var god := false                # tests only: nothing hurts

var hero := Vector2.ZERO
var face := Vector2.RIGHT
var way := Vector2.ZERO         # set by the screen each frame, length up to 1
var hearts := 5
var most_hearts := 5
var keys := 0
var gems := 0
var gems_total := 0
var foes: Array[Dictionary] = []
var things: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var warden_alive := false
var gentle := false

var _speed := 230.0
var _reach := 78.0
var _imp_hp := 2
var _imp_speed := 95.0
var _brute_hp := 6
var _swing := 0.0
var _rest := 0.0
var _safe := 0.0
var _swing_asked := false
var _lever_rest := 0.0
var _locked_said := 0.0
var _trap_rest := 0.0


func colour(name: String, fallback: Color) -> Color:
	return Color(str(tint[name])) if tint.has(name) else fallback


func setup(new_keep: Dictionary, rules: Dictionary) -> void:
	keep = new_keep.duplicate(true)
	tiles = rules.get("tiles", {})
	tint = rules.get("colours", {})
	gentle = bool(rules.get("gentle", false))
	most_hearts = int(rules.get("hero.hearts", 5)) * (2 if gentle else 1)
	hearts = most_hearts
	_speed = float(rules.get("hero.speed", 230.0))
	_reach = float(rules.get("blade.reach", 78.0))
	_imp_hp = int(rules.get("creature.hp", 2))
	_imp_speed = float(rules.get("creature.speed", 95.0)) * (0.75 if gentle else 1.0)
	_brute_hp = int(rules.get("brute.hp", 6))
	var y := 0
	for row in keep.get("rows", []):
		var line := ""
		for x in str(row).length():
			var mark: String = str(row)[x]
			var at := Vector2(x + 0.5, y + 0.5) * TILE
			var ground := "."
			match mark:
				"@": hero = at
				"e": _add_foe("imp", at, _imp_hp)
				"a": _add_foe("wisp", at, 1)
				"B": _add_foe("brute", at, _brute_hp)
				"W":
					_add_foe("warden", at, 8 if gentle else 12)
					warden_alive = true
				"k", "h", "$":
					things.append({"at": at, "kind": mark})
					if mark == "$":
						gems_total += 1
				_:
					if mark in "#DGOLTX" or tiles.has(mark):
						ground = mark
			line += ground
		rows.append(line)
		y += 1
	map_size = Vector2(str(rows[0]).length(), rows.size()) * TILE


func _add_foe(kind: String, at: Vector2, hp: int) -> void:
	foes.append({"kind": kind, "at": at, "home": at, "hp": hp, "most": hp, "state": "sleep", "t": 0.0, "push": Vector2.ZERO, "aim": Vector2.ZERO, "moves": 0})


func radius_of(foe: Dictionary) -> float:
	match str(foe.kind):
		"brute": return 24.0
		"warden": return 34.0
		"wisp": return 14.0
	return 15.0


# --- The map ----------------------------------------------------------------

func cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE).floor())


func mark_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= str(rows[cell.y]).length():
		return "#"
	return str(rows[cell.y])[cell.x]


func set_mark(cell: Vector2i, mark: String) -> void:
	var line: String = rows[cell.y]
	rows[cell.y] = line.substr(0, cell.x) + mark + line.substr(cell.x + 1)
	queue_redraw()


## A child's own mark: `colour`, and any of `solid`, `hurts` (hearts lost on
## stepping in), `slows` (1 is full speed) and `cycle` ([seconds, up, start]:
## it only hurts while up, and shows it is about to rise).
func _tile(point: Vector2) -> Dictionary:
	return tiles.get(mark_at(cell_of(point)), {})


func solid_at(point: Vector2) -> bool:
	var mark := mark_at(cell_of(point))
	if mark in SOLID:
		return true
	if tiles.has(mark):
		return bool(tiles[mark].get("solid", false))
	return false


func clear_at(point: Vector2, r: float) -> bool:
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if solid_at(point + corner * r):
			return false
	return true


## Moves a round body one axis at a time. When a wall stops it on one axis,
## and an opening is close by along the other, it slides toward the opening,
## so a doorway is easy to walk through without lining up exactly.
func move_body(from: Vector2, step: Vector2, r: float, assist := true) -> Vector2:
	var to := from
	for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if axis.length() < 0.0001:
			continue
		var next: Vector2 = to + axis
		if clear_at(next, r):
			to = next
			continue
		if not assist:
			continue
		var side := Vector2(axis.y, axis.x).abs().normalized()
		var reach := TILE * 0.45
		for d in [4.0, 8.0, 12.0, 16.0, 20.0]:
			if d > reach:
				break
			var found := false
			for s in [1.0, -1.0]:
				var shifted: Vector2 = to + side * d * s
				if clear_at(shifted, r) and clear_at(shifted + axis, r):
					to = to + side * s * minf(d, axis.length() + 1.0)
					found = true
					break
			if found:
				break
	return to


func sees(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) / (TILE * 0.25)) + 1
	for i in range(1, steps):
		var p := a.lerp(b, float(i) / steps)
		var mark := mark_at(cell_of(p))
		if mark in "#DGT" or (tiles.has(mark) and bool(tiles[mark].get("solid", false))):
			return false
	return true


# --- Each frame ---------------------------------------------------------------

func swing() -> void:
	_swing_asked = true


func _physics_process(delta: float) -> void:
	if state != "play":
		return
	time += delta
	_swing = maxf(0.0, _swing - delta)
	_rest = maxf(0.0, _rest - delta)
	_safe = maxf(0.0, _safe - delta)
	_lever_rest = maxf(0.0, _lever_rest - delta)
	_locked_said = maxf(0.0, _locked_said - delta)
	_trap_rest = maxf(0.0, _trap_rest - delta)
	var w := way.limit_length(1.0)
	if w.length() > 0.2:
		face = w.normalized()
		var pace := _speed * float(_tile(hero).get("slows", 1.0))
		var before := hero
		hero = move_body(hero, w * pace * delta, HERO_R)
		if hero.distance_to(before) < w.length() * pace * delta * 0.5:
			_bump(face)
	if _swing_asked and _rest <= 0.0:
		_swing = 0.2
		_rest = 0.35
		Variations.emit_event("blade.swung", {})
		_strike()
	_swing_asked = false
	_traps()
	if state != "play":
		return
	_foes_move(delta)
	_sparks_move(delta)
	_collect()
	queue_redraw()


## Walking into something: a door takes a key, a lever flips.
func _bump(dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	for off in [0.0, 10.0, -10.0]:
		var cell := cell_of(hero + dir * (HERO_R + 8.0) + side * off)
		var mark := mark_at(cell)
		if mark == "D":
			if keys > 0:
				keys -= 1
				set_mark(cell, ".")
				said.emit("The door opens")
				Variations.emit_event("door.opened", {})
			elif _locked_said <= 0.0:
				_locked_said = 2.0
				said.emit("Locked. A key opens it")
			return
		if mark == "L":
			_flip(cell)
			return


func _flip(_cell: Vector2i) -> void:
	if _lever_rest > 0.0:
		return
	_lever_rest = 0.6
	var hero_cell := cell_of(hero)
	for y in rows.size():
		var line: String = rows[y]
		var out := ""
		for x in line.length():
			var m := line[x]
			var here := Vector2i(x, y)
			if m == "G":
				m = "O"
			elif m == "O" and here != hero_cell and not _foe_in(here):
				m = "G"
			out += m
		rows[y] = out
	keep["flipped"] = not bool(keep.get("flipped", false))
	said.emit("A lever: the gates change")
	Variations.emit_event("lever.pulled", {})
	queue_redraw()


func _foe_in(cell: Vector2i) -> bool:
	for foe in foes:
		if cell_of(foe.at) == cell:
			return true
	return false


func _strike() -> void:
	# A little help aiming: the blade turns to the nearest creature in reach
	# anywhere in front of the hero, not only straight ahead.
	var aim := Vector2.ZERO
	var nearest := INF
	for foe in foes:
		var off: Vector2 = foe.at - hero
		if off.length() < _reach + radius_of(foe) and off.normalized().dot(face) > -0.1 and off.length() < nearest:
			nearest = off.length()
			aim = off.normalized()
	if aim != Vector2.ZERO:
		face = aim
	for foe in foes.duplicate():
		var off: Vector2 = foe.at - hero
		if off.length() < _reach + radius_of(foe) and off.normalized().dot(face) > 0.3:
			if foe.kind in ["brute", "warden"] and foe.state != "stunned":
				# Thick bark: only a stumbling brute or Warden can be hurt.
				if _locked_said <= 0.0:
					_locked_said = 2.5
					said.emit("The blade glances off. Wait for it to stumble into a wall")
				Variations.emit_event("blade.turned", {"kind": foe.kind})
				continue
			foe.hp -= 2 if foe.kind == "brute" else 1
			foe.push = off.normalized() * (60.0 if foe.kind in ["brute", "warden"] else 380.0)
			if foe.state == "sleep":
				foe.state = "act"
			if foe.hp <= 0:
				foes.erase(foe)
				Variations.emit_event("creature.felled", {"brute": foe.kind == "brute", "kind": foe.kind})
				if foe.kind == "warden":
					warden_alive = false
					said.emit("The Thorn Warden falls. The stairs are open")
	for spark in sparks.duplicate():
		var off: Vector2 = spark.at - hero
		if off.length() < _reach and off.normalized().dot(face) > 0.0:
			sparks.erase(spark)
	# Brambles and levers within reach, in front.
	for d in [TILE * 0.6, TILE * 1.2]:
		for s in [0.0, 14.0, -14.0]:
			var cell := cell_of(hero + face * d + Vector2(-face.y, face.x) * s)
			match mark_at(cell):
				"T":
					set_mark(cell, ".")
					Variations.emit_event("bramble.cut", {})
				"L":
					_flip(cell)


func _traps() -> void:
	var t := _tile(hero)
	var hurts := int(t.get("hurts", 0))
	if hurts > 0 and trap_up(t) and _safe <= 0.0:
		hurt_hero(hurts, Vector2.ZERO)


## Whether a tile that hurts is hurting now (a `cycle` tile only while up).
func trap_up(t: Dictionary) -> bool:
	if not t.has("cycle"):
		return true
	var c: Array = t.cycle
	var phase := fposmod(time + float(c[2] if c.size() > 2 else 0.0), float(c[0]))
	return phase < float(c[1])


## 0 while down, rising toward 1 in the 0.5 s before it comes up.
func trap_warning(t: Dictionary) -> float:
	if not t.has("cycle"):
		return 0.0
	var c: Array = t.cycle
	var phase := fposmod(time + float(c[2] if c.size() > 2 else 0.0), float(c[0]))
	var until := float(c[0]) - phase
	return clampf(1.0 - until / 0.5, 0.0, 1.0) if phase >= float(c[1]) else 0.0


func hurt_hero(amount: int, push: Vector2) -> void:
	if god or _safe > 0.0 or state != "play":
		return
	hearts -= amount
	_safe = 1.2
	hero = move_body(hero, push, HERO_R, false)
	Variations.emit_event("hero.hurt", {"hearts": maxi(hearts, 0)})
	hurt.emit(maxi(hearts, 0))
	if hearts <= 0:
		state = "fell"
		fell.emit()


func _foes_move(delta: float) -> void:
	for foe in foes.duplicate():
		if not foes.has(foe):
			continue
		var off: Vector2 = hero - foe.at
		var dist := off.length()
		var r := radius_of(foe)
		var step: Vector2 = foe.push * delta
		foe.push = foe.push.move_toward(Vector2.ZERO, 1400.0 * delta)
		foe.t += delta
		match str(foe.state):
			"sleep":
				var wake := WAKE_TILES + (1.0 if foe.kind == "warden" else 0.0)
				if time > WAKE_AFTER and dist < wake * TILE and sees(foe.at, hero):
					foe.state = "tell"
					foe.t = 0.0
			"tell":
				if foe.t >= TELL:
					foe.state = "act"
					foe.t = 0.0
			"rest":
				step -= off.normalized() * 40.0 * delta
				if foe.t > 0.8:
					foe.state = "act"
					foe.t = 0.0
			"stunned":
				if foe.t > (2.0 if gentle else 1.6):
					foe.state = "act"
					foe.t = 0.0
			"windup":
				if foe.kind == "imp":
					# An imp crouches, then lunges where the hero was.
					if foe.t > (0.55 if gentle else 0.4):
						foe.state = "lunge"
						foe.t = 0.0
				elif foe.t > 0.9:
					foe.state = "charge"
					foe.t = 0.0
			"lunge":
				step += foe.aim * 250.0 * delta
				if foe.t > 0.25:
					foe.state = "rest"
					foe.t = 0.0
			"glow":
				if foe.t > (1.0 if foe.kind == "warden" else 0.9):
					_throw(foe)
					foe.state = "act"
					foe.t = 0.0
			"charge":
				var before: Vector2 = foe.at
				foe.at = move_body(foe.at, foe.aim * 330.0 * delta, r, false)
				if foe.at.distance_to(before) < 330.0 * delta * 0.5 or foe.t > 1.6:
					foe.state = "stunned" if foe.at.distance_to(before) < 330.0 * delta * 0.5 else "act"
					foe.t = 0.0
					if foe.kind == "warden":
						_warden_calls(foe)
			"act":
				_act(foe, off, dist, delta)
		if foe.state != "charge":
			step += _apart(foe) * delta
			foe.at = move_body(foe.at, step, r, foe.kind == "imp")
		# Only a lunge or a charge hurts, and each is shown first ("!" and a
		# shake): a creature that is just close, crouching or resting doesn't.
		var hurts: bool = foe.state in ["lunge", "charge"]
		if dist < r + HERO_R and _safe <= 0.0 and hurts:
			hurt_hero(2 if foe.state == "charge" else 1, off.normalized() * 44.0)
			if foe.kind == "imp":
				foe.state = "rest"
				foe.t = 0.0
			if state != "play":
				return


func _act(foe: Dictionary, off: Vector2, dist: float, delta: float) -> void:
	var seen := sees(foe.at, hero)
	match str(foe.kind):
		"imp":
			if dist < radius_of(foe) + HERO_R + 26.0 and foe.t > 0.3:
				foe.state = "windup"
				foe.aim = off.normalized()
				foe.t = 0.0
			elif dist < 9.0 * TILE:
				foe.at = move_body(foe.at, off.normalized() * _imp_speed * delta, radius_of(foe), true)
		"wisp":
			foe.at = foe.at.lerp(foe.home + Vector2(sin(time * 1.3 + foe.home.x), cos(time * 1.1)) * 10.0, 0.05)
			if seen and dist < 8.0 * TILE and foe.t > (2.4 if gentle else 1.8):
				foe.state = "glow"
				foe.t = 0.0
		"brute":
			if seen and dist < 4.5 * TILE and foe.t > 1.0:
				foe.state = "windup"
				foe.aim = off.normalized()
				foe.t = 0.0
			elif dist < 10.0 * TILE:
				foe.at = move_body(foe.at, off.normalized() * _imp_speed * 0.55 * delta, radius_of(foe), true)
		"warden":
			if foe.t > 2.2:
				foe.moves += 1
				foe.t = 0.0
				if foe.moves % 2 == 1:
					foe.state = "glow"
				else:
					foe.state = "windup"
					foe.aim = off.normalized()
			elif dist > 2.0 * TILE:
				foe.at = move_body(foe.at, off.normalized() * _imp_speed * 0.45 * delta, radius_of(foe), true)


## Creatures keep a little apart, so they don't stack into one blob.
func _apart(foe: Dictionary) -> Vector2:
	var push := Vector2.ZERO
	for other in foes:
		if other == foe:
			continue
		var d: Vector2 = foe.at - other.at
		var need := radius_of(foe) + radius_of(other) + 6.0
		if d.length() < need and d.length() > 0.01:
			push += d.normalized() * (need - d.length()) * 6.0
	return push


func _throw(foe: Dictionary) -> void:
	var aim: Vector2 = (hero - foe.at).normalized()
	var speed := 150.0 if gentle else 180.0
	if foe.kind == "warden":
		# Three sparks; five once it's below half its strength (never in gentle).
		var fan := [-0.3, 0.0, 0.3]
		if foe.hp * 2 < foe.most and not gentle:
			fan = [-0.5, -0.25, 0.0, 0.25, 0.5]
		for a in fan:
			sparks.append({"at": foe.at, "v": aim.rotated(a) * speed, "life": 5.0})
	else:
		sparks.append({"at": foe.at, "v": aim * speed, "life": 5.0})


func _warden_calls(foe: Dictionary) -> void:
	if foe.hp > foe.most * 0.6:
		return
	var imps := 0
	for f in foes:
		if f.kind == "imp":
			imps += 1
	if imps >= 2:
		return
	# An imp comes out of the floor beside the Warden, away from the hero.
	for a in 8:
		var at: Vector2 = foe.at + Vector2.RIGHT.rotated(a * TAU / 8.0) * TILE * 1.6
		if clear_at(at, 15.0) and at.distance_to(hero) > 3.0 * TILE:
			_add_foe("imp", at, 1)
			foes[-1].state = "tell"
			said.emit("The Warden calls an imp")
			return


func _sparks_move(delta: float) -> void:
	for spark in sparks.duplicate():
		spark.at += spark.v * delta
		spark.life -= delta
		if spark.life <= 0.0 or solid_at(spark.at):
			sparks.erase(spark)
		elif spark.at.distance_to(hero) < HERO_R + 7.0:
			sparks.erase(spark)
			hurt_hero(1, spark.v.normalized() * 30.0)
			if state != "play":
				return


func _collect() -> void:
	for thing in things.duplicate():
		if thing.at.distance_to(hero) < 32.0:
			match str(thing.kind):
				"k":
					keys += 1
					said.emit("A key")
				"h":
					if hearts >= most_hearts:
						continue
					hearts += 1
				"$":
					gems += 1
					if keep.get("treasure", false):
						things.erase(thing)
						state = "cleared"
						cleared.emit()
						return
					said.emit("A gem")
			things.erase(thing)
			queue_redraw()
	if mark_at(cell_of(hero)) == "X":
		if warden_alive:
			if _locked_said <= 0.0:
				_locked_said = 2.0
				said.emit("The stairs are sealed while the Warden stands")
		else:
			state = "cleared"
			cleared.emit()


func foes_awake() -> int:
	var n := 0
	for foe in foes:
		if foe.state != "sleep":
			n += 1
	return n


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	var floor_c := colour("floor", Color("3a2f6e"))
	var wall_c := colour("wall", Color("211b33"))
	draw_rect(Rect2(Vector2.ZERO, map_size).grow(TILE * 6), wall_c.darkened(0.3))
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			var m := line[x]
			var box := Rect2(Vector2(x, y) * TILE, Vector2(TILE, TILE))
			if m == "#":
				draw_rect(box, wall_c)
				if mark_at(Vector2i(x, y + 1)) != "#":
					draw_rect(Rect2(box.position + Vector2(0, TILE - 10), Vector2(TILE, 10)), wall_c.lightened(0.18))
				continue
			draw_rect(box, floor_c.darkened(0.06 * ((x + y) % 2)))
			match m:
				"D":
					draw_rect(box.grow(-3), colour("door", Color("c99835")))
					draw_rect(Rect2(box.position + Vector2(TILE * 0.5 - 2, 4), Vector2(4, TILE - 8)), colour("door", Color("c99835")).darkened(0.3))
					draw_circle(box.get_center() + Vector2(8, 0), 5.0, CITRINE)
				"G":
					for i in 4:
						draw_rect(Rect2(box.position + Vector2(5 + i * 11, 2), Vector2(5, TILE - 4)), PEARL.darkened(0.25))
					draw_rect(Rect2(box.position + Vector2(2, 8), Vector2(TILE - 4, 5)), PEARL.darkened(0.25))
				"O":
					draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(TILE - 4, 5)), PEARL.darkened(0.45))
				"L":
					draw_rect(Rect2(box.position + Vector2(14, 30), Vector2(20, 12)), wall_c.lightened(0.3))
					var lean := 0.5 if bool(keep.get("flipped", false)) else -0.5
					var top := box.position + Vector2(24, 34) + Vector2(0, -26).rotated(lean)
					draw_line(box.position + Vector2(24, 34), top, PEARL, 4.0)
					draw_circle(top, 6.0, RUBY)
				"T":
					draw_rect(box.grow(-2), EMERALD.darkened(0.55))
					for i in 5:
						var p := box.position + Vector2(8 + (i * 17) % 34, 8 + (i * 11) % 30)
						draw_colored_polygon(PackedVector2Array([p, p + Vector2(8, 3), p + Vector2(3, 9)]), EMERALD)
				"X":
					for i in 4:
						draw_rect(Rect2(box.position + Vector2(4, 4 + i * 10), Vector2(TILE - 8, 8)), INK.lightened(0.1 + i * 0.08))
					if warden_alive:
						draw_rect(box.grow(-2), Color(RUBY, 0.35))
				_:
					if tiles.has(m):
						_draw_tile(box, tiles[m])
	for thing in things:
		var at: Vector2 = thing.at + Vector2(0, sin(time * 3.0 + thing.at.x) * 2.0)
		match str(thing.kind):
			"k":
				draw_circle(at + Vector2(-7, 0), 8.0, CITRINE)
				draw_circle(at + Vector2(-7, 0), 3.0, floor_c)
				draw_rect(Rect2(at + Vector2(0, -3), Vector2(16, 6)), CITRINE)
				draw_rect(Rect2(at + Vector2(10, 3), Vector2(4, 6)), CITRINE)
			"h": heart(at, 11.0)
			"$":
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -12), at + Vector2(10, 0), at + Vector2(0, 12), at + Vector2(-10, 0)]), AQUA)
				draw_colored_polygon(PackedVector2Array([at + Vector2(0, -12), at + Vector2(4, 0), at + Vector2(0, 12), at + Vector2(-4, 0)]), AQUA.lightened(0.4))
	for spark in sparks:
		draw_circle(spark.at, 8.0, Color(CITRINE, 0.35))
		draw_circle(spark.at, 5.0, CITRINE)
	for foe in foes:
		_draw_foe(foe)
	if _safe <= 0.0 or int(_safe * 12.0) % 2 == 0:
		draw_circle(hero, HERO_R + 2.0, INK)
		draw_circle(hero, HERO_R, colour("hero", AQUA))
		draw_circle(hero + face * 7.0, 4.0, INK)
	if _swing > 0.0:
		draw_arc(hero, _reach * 0.8, face.angle() - 1.1, face.angle() + 1.1, 14, colour("blade", PEARL), 8.0)


func _draw_tile(box: Rect2, t: Dictionary) -> void:
	var c := Color(str(t.get("colour", "f0ecfa")))
	if float(t.get("slows", 1.0)) < 1.0:
		draw_rect(box.grow(-1), c)
		for i in 3:
			draw_arc(box.position + Vector2(12 + i * 12, 20 + (i % 2) * 10), 5.0, PI, TAU, 6, c.lightened(0.3), 2.0)
		return
	draw_rect(box.grow(-3), c.darkened(0.4))
	if int(t.get("hurts", 0)) > 0:
		var up := trap_up(t)
		var warn := trap_warning(t)
		var tall := 22.0 if up else 6.0 + 10.0 * warn
		var tip := RUBY if warn > 0.0 and not up else colour("blade", PEARL)
		for i in 3:
			for j in 2:
				var foot := box.position + Vector2(5 + i * 13, 18 + j * 22)
				draw_colored_polygon(PackedVector2Array([foot, foot + Vector2(12, 0), foot + Vector2(6, -tall * 0.7)]), tip if up or warn > 0.0 else c.lightened(0.2))
	elif bool(t.get("solid", false)):
		draw_rect(box.grow(-3), c)


func _draw_foe(foe: Dictionary) -> void:
	var r := radius_of(foe)
	var at: Vector2 = foe.at
	var body: Color
	match str(foe.kind):
		"brute": body = colour("brute", AMETHYST)
		"warden": body = EMERALD.darkened(0.2)
		"wisp": body = CITRINE.lightened(0.3)
		_: body = colour("creature", RUBY)
	if foe.state == "sleep":
		body = body.darkened(0.35)
	if foe.state == "windup":
		at += Vector2(sin(time * 60.0) * 2.5, 0)
		r *= 1.0 + 0.15 * clampf(foe.t / (0.4 if foe.kind == "imp" else 0.9), 0.0, 1.0)
	if foe.state == "stunned":
		body = body.lerp(PEARL, 0.3)
	body = body.lightened(clampf(foe.push.length() / 400.0, 0.0, 0.5))
	if foe.kind == "wisp":
		var glow: float = clampf(foe.t / 0.9, 0.0, 1.0) if foe.state == "glow" else 0.0
		draw_circle(at, r + 8.0 + glow * 10.0, Color(CITRINE, 0.18 + glow * 0.4))
	if foe.kind == "warden":
		for i in 8:
			var p: Vector2 = at + Vector2.RIGHT.rotated(i * TAU / 8.0 + time * 0.5) * (r + 4.0)
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(8, 0).rotated(i * TAU / 8.0), p + Vector2(0, 8).rotated(i * TAU / 8.0)]), EMERALD)
		if foe.state == "glow":
			draw_circle(at, r + 14.0 * clampf(foe.t, 0.0, 1.0), Color(CITRINE, 0.3))
	draw_circle(at, r + 2.0, INK)
	draw_circle(at, r, body)
	if foe.state == "sleep":
		draw_line(at + Vector2(-r * 0.5, -3), at + Vector2(-r * 0.15, -3), INK, 2.0)
		draw_line(at + Vector2(r * 0.15, -3), at + Vector2(r * 0.5, -3), INK, 2.0)
	else:
		draw_circle(at + Vector2(-r * 0.35, -4), 3.5, PEARL)
		draw_circle(at + Vector2(r * 0.35, -4), 3.5, PEARL)
	if foe.state == "tell" or foe.state == "windup":
		var p := at + Vector2(0, -r - 18)
		draw_rect(Rect2(p + Vector2(-3, -12), Vector2(6, 14)), CITRINE)
		draw_rect(Rect2(p + Vector2(-3, 5), Vector2(6, 6)), CITRINE)
	if foe.most > 2:
		var w := r * 2.0
		draw_rect(Rect2(at + Vector2(-w / 2, r + 6), Vector2(w, 5)), INK)
		draw_rect(Rect2(at + Vector2(-w / 2, r + 6), Vector2(w * float(foe.hp) / foe.most, 5)), RUBY)


func heart(at: Vector2, r: float) -> void:
	draw_circle(at + Vector2(-r * 0.5, -r * 0.3), r * 0.6, RUBY)
	draw_circle(at + Vector2(r * 0.5, -r * 0.3), r * 0.6, RUBY)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-r, 0), at + Vector2(r, 0), at + Vector2(0, r * 1.1)]), RUBY)
