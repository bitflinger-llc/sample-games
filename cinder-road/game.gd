extends Node2D
## The whole of Cinder Road: the map, walking, talking and turn-based battles.
## Drawn with rectangles, circles and the built-in font in four colours.

const TILE := 16
const WAYS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const MENU := ["Strike", "Spark", "Mend", "Flee"]

var overlay: Control

var _ink: Array[Color] = []
var _rows: Array = []
var _at := Vector2i(2, 7)
var _home := Vector2i(2, 7)
var _mode := "map"
var _held := Vector2i.ZERO
var _step_wait := 0.0
var _time := 0.0
var _text := ""
var _opened := {}

var _level := 1
var _xp := 0
var _hp := 30
var _hp_max := 30
var _spirit := 8
var _spirit_max := 8
var _attack := 6

var _enemy := {}
var _enemy_hp := 0
var _enemy_shake := 0.0
var _hero_shake := 0.0
var _cursor := 0
var _busy := false
var _boss := false
var _act_queued := false
var _touch_way := Vector2i.ZERO
var _won := false


func _ready() -> void:
	for hex in Variations.rule("palette"):
		_ink.append(Color(hex))
	_rows = Variations.rule("map.rows").duplicate()
	for y in _rows.size():
		var x: int = _rows[y].find("@")
		if x >= 0:
			_at = Vector2i(x, y)
			_home = _at
	_hp_max = Variations.rule("hero.hp")
	_spirit_max = Variations.rule("hero.spirit")
	_attack = Variations.rule("hero.attack")
	_hp = _hp_max
	_spirit = _spirit_max
	_say("The road to the Wyrm's cave runs north-east.")


func way_centre(way: Vector2i, size: Vector2) -> Vector2:
	return Vector2(170, size.y - 170) + Vector2(way) * 86.0


func act_centre(size: Vector2) -> Vector2:
	return size - Vector2(150, 150)


## Called by the layer: a bare SubViewport is not handed input.
func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_Z]:
			_act_queued = true
		elif _mode == "battle":
			if event.physical_keycode in [KEY_W, KEY_UP]:
				_cursor = posmod(_cursor - 1, MENU.size())
			elif event.physical_keycode in [KEY_S, KEY_DOWN]:
				_cursor = posmod(_cursor + 1, MENU.size())
	elif event is InputEventScreenTouch and overlay != null:
		_touch_way = Vector2i.ZERO
		if not event.pressed:
			return
		if event.position.distance_to(act_centre(overlay.size)) < 80.0:
			_act_queued = true
		for way in WAYS:
			if event.position.distance_to(way_centre(way, overlay.size)) < 56.0:
				_touch_way = way
				if _mode == "battle" and way.y != 0:
					_cursor = posmod(_cursor + way.y, MENU.size())


func _process(delta: float) -> void:
	_time += delta
	_enemy_shake = maxf(0.0, _enemy_shake - delta)
	_hero_shake = maxf(0.0, _hero_shake - delta)
	var act := _act_queued
	_act_queued = false
	match _mode:
		"map":
			_walk(delta)
		"talk":
			if act:
				_mode = "map"
		"battle":
			if act and not _busy:
				_turn(_cursor)
	queue_redraw()


func _walk(delta: float) -> void:
	_step_wait -= delta
	var way := _touch_way
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		way = Vector2i.UP
	elif Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		way = Vector2i.DOWN
	elif Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		way = Vector2i.LEFT
	elif Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		way = Vector2i.RIGHT
	if way == Vector2i.ZERO or _step_wait > 0.0:
		return
	_step_wait = 0.15
	var to := _at + way
	match _tile(to):
		"T", "~":
			return
		"N":
			_say("Old Ferrin: Rest at my house when you are hurt. Spark burns the Wyrm best.")
		"H":
			_hp = _hp_max
			_spirit = _spirit_max
			_say("You rest by the fire. Health and spirit are full.")
		"P":
			if not _opened.has(to):
				_opened[to] = true
				_hp = _hp_max
				_spirit = _spirit_max
				_say("A flask of ember tea. You feel whole again.")
			else:
				_at = to
		"C":
			_fight(Variations.rule("encounters.boss"), true)
		_:
			_at = to
			if _tile(to) == "," and randf() < float(Variations.rule("encounters.chance")):
				var pool: Array = Variations.rule("encounters.grass")
				_fight(pool[randi() % pool.size()], false)


func _tile(at: Vector2i) -> String:
	if at.y < 0 or at.y >= _rows.size() or at.x < 0 or at.x >= _rows[at.y].length():
		return "T"
	return _rows[at.y][at.x]


func _say(text: String) -> void:
	_text = text
	_mode = "talk"


func _fight(id: String, boss: bool) -> void:
	_enemy = Variations.rule("enemy." + id)
	_enemy_hp = _enemy.hp
	_boss = boss
	_cursor = 0
	_mode = "battle"
	_busy = true
	await _tell("%s blocks the road!" % _enemy.name)
	_busy = false
	_text = "What will you do?"


func _tell(text: String) -> void:
	_text = text
	await get_tree().create_timer(1.0).timeout


func _turn(choice: int) -> void:
	_busy = true
	match MENU[choice]:
		"Strike":
			await _hit_enemy(_attack + randi_range(0, 3), "You strike")
		"Spark":
			if _spirit < 4:
				await _tell("Not enough spirit.")
				_busy = false
				_text = "What will you do?"
				return
			_spirit -= 4
			await _hit_enemy(_attack * 2 + randi_range(2, 6), "Sparks leap from your hands")
		"Mend":
			if _spirit < 3:
				await _tell("Not enough spirit.")
				_busy = false
				_text = "What will you do?"
				return
			_spirit -= 3
			_hp = mini(_hp_max, _hp + 14)
			await _tell("Warmth knits your wounds.")
		"Flee":
			if not _boss and randf() < 0.65:
				await _tell("You slip away.")
				_mode = "map"
				_busy = false
				return
			await _tell("There is no way past!")
	if _enemy_hp <= 0:
		await _victory()
		return
	var harm: int = maxi(1, int(_enemy.attack) + randi_range(-1, 2))
	_hp = maxi(0, _hp - harm)
	_hero_shake = 0.3
	await _tell("%s hits you for %d." % [_enemy.name, harm])
	if _hp <= 0:
		await _tell("Everything goes dark...")
		_at = _home
		_hp = _hp_max
		_spirit = _spirit_max
		_busy = false
		_say("You wake at the trailhead, rested.")
		return
	_busy = false
	_text = "What will you do?"


func _hit_enemy(harm: int, how: String) -> void:
	_enemy_hp = maxi(0, _enemy_hp - harm)
	_enemy_shake = 0.3
	await _tell("%s for %d." % [how, harm])


func _victory() -> void:
	await _tell("%s falls." % _enemy.name)
	_xp += int(_enemy.xp)
	while _xp >= _level * 10:
		_xp -= _level * 10
		_level += 1
		_hp_max += 8
		_spirit_max += 2
		_attack += 2
		_hp = _hp_max
		_spirit = _spirit_max
		await _tell("Level %d! You feel stronger." % _level)
	_busy = false
	if _boss:
		_won = true
		Variations.emit_event("quest.done", {"quest": "wyrm"})
		_say("The Cinder Wyrm is ash. The road is open. The end.")
	else:
		_mode = "map"


# Drawing.

func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 180), _ink[0])
	if _mode == "battle":
		_draw_battle()
	else:
		_draw_map()
		if _mode == "talk":
			_box(Rect2(8, 122, 304, 50))
			_write(_text, Vector2(16, 136), 288)
	_write("LV%d  HP %d/%d  SP %d/%d" % [_level, _hp, _hp_max, _spirit, _spirit_max], Vector2(4, 9), 312, 1 if _mode == "battle" else 3)


func _write(text: String, at: Vector2, width: float, shade := 3) -> void:
	draw_multiline_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, 9, 4, _ink[shade])


func _box(rect: Rect2) -> void:
	draw_rect(rect, _ink[0])
	draw_rect(rect.grow(-1), _ink[3], false, 1.0)


func _draw_map() -> void:
	for y in _rows.size():
		for x in _rows[y].length():
			var at := Vector2(x * TILE, y * TILE + 2)
			var tile: String = _rows[y][x]
			draw_rect(Rect2(at, Vector2(TILE, TILE)), _ink[1])
			match tile:
				",":
					for i in 3:
						draw_rect(Rect2(at + Vector2(2 + i * 5, 4 + (i % 2) * 4), Vector2(2, 7)), _ink[2])
				"=", "@":
					draw_rect(Rect2(at, Vector2(TILE, TILE)), _ink[2])
					draw_rect(Rect2(at + Vector2(3 + (x * 5 + y * 3) % 8, 5 + (x * 3) % 7), Vector2(2, 2)), _ink[1])
				"~":
					draw_rect(Rect2(at, Vector2(TILE, TILE)), _ink[0])
					var slide := float(int(_time * 2.0 + x) % 2) * 4.0
					draw_rect(Rect2(at + Vector2(2 + slide, 5), Vector2(6, 1)), _ink[2])
					draw_rect(Rect2(at + Vector2(8 - slide, 11), Vector2(6, 1)), _ink[1])
				"T":
					draw_rect(Rect2(at + Vector2(7, 10), Vector2(2, 6)), _ink[0])
					draw_circle(at + Vector2(8, 7), 6.5, _ink[0])
					draw_circle(at + Vector2(6, 5), 2.0, _ink[1])
				"H":
					draw_rect(Rect2(at + Vector2(2, 7), Vector2(12, 9)), _ink[3])
					draw_colored_polygon(PackedVector2Array([at + Vector2(0, 8), at + Vector2(8, 0), at + Vector2(16, 8)]), _ink[0])
					draw_rect(Rect2(at + Vector2(7, 11), Vector2(3, 5)), _ink[0])
				"N":
					_figure(at, 3, 0)
				"C":
					draw_rect(Rect2(at, Vector2(TILE, TILE)), _ink[2])
					draw_circle(at + Vector2(8, 9), 7.0, _ink[0])
					draw_rect(Rect2(at + Vector2(1, 9), Vector2(14, 7)), _ink[0])
					if int(_time * 3.0) % 2 == 0:
						draw_rect(Rect2(at + Vector2(5, 8), Vector2(2, 2)), _ink[3])
						draw_rect(Rect2(at + Vector2(10, 8), Vector2(2, 2)), _ink[3])
				"P":
					if not _opened.has(Vector2i(x, y)):
						draw_rect(Rect2(at + Vector2(3, 6), Vector2(10, 8)), _ink[3])
						draw_rect(Rect2(at + Vector2(3, 9), Vector2(10, 1)), _ink[0])
						draw_rect(Rect2(at + Vector2(7, 8), Vector2(2, 3)), _ink[0])
	_figure(Vector2(_at.x * TILE, _at.y * TILE + 2 - absf(sin(_time * 6.0))), 3, 2)


## A small person: `shade` for the body, `cloak` for the clothes.
func _figure(at: Vector2, shade: int, cloak: int) -> void:
	draw_rect(Rect2(at + Vector2(5, 2), Vector2(6, 5)), _ink[shade])
	draw_rect(Rect2(at + Vector2(4, 7), Vector2(8, 6)), _ink[cloak])
	draw_rect(Rect2(at + Vector2(4, 7), Vector2(8, 6)), _ink[0], false, 1.0)
	draw_rect(Rect2(at + Vector2(5, 13), Vector2(2, 2)), _ink[0])
	draw_rect(Rect2(at + Vector2(9, 13), Vector2(2, 2)), _ink[0])
	draw_rect(Rect2(at + Vector2(6, 4), Vector2(1, 1)), _ink[0])
	draw_rect(Rect2(at + Vector2(9, 4), Vector2(1, 1)), _ink[0])


func _draw_battle() -> void:
	draw_rect(Rect2(0, 0, 320, 12), _ink[3])
	for i in 9:
		draw_rect(Rect2(0, 96 + i * 3, 320, 1), _ink[1])
	var shake := Vector2(sin(_time * 80.0) * 4.0, 0) if _enemy_shake > 0.0 else Vector2.ZERO
	var centre := Vector2(160, 62 + sin(_time * 2.0) * 2.0) + shake
	if _enemy_hp > 0 or _enemy_shake > 0.0:
		_draw_enemy(centre)
	_write(_enemy.get("name", ""), Vector2(12, 28), 120)
	draw_rect(Rect2(12, 32, 72, 5), _ink[1])
	draw_rect(Rect2(12, 32, 72.0 * _enemy_hp / maxf(1.0, float(_enemy.get("hp", 1))), 5), _ink[3])
	var jolt := Vector2(randf_range(-2, 2), 0) if _hero_shake > 0.0 else Vector2.ZERO
	_box(Rect2(8, 124, 200, 50).grow_individual(0, 0, 0, 0))
	_write(_text, Vector2(16, 138) + jolt, 184)
	_box(Rect2(214, 108, 98, 66))
	for i in MENU.size():
		_write(MENU[i], Vector2(234, 122 + i * 14), 80, 3 if not _busy else 1)
		if i == _cursor and not _busy:
			draw_colored_polygon(PackedVector2Array([Vector2(222, 115 + i * 14), Vector2(229, 119 + i * 14), Vector2(222, 123 + i * 14)]), _ink[3])


func _draw_enemy(c: Vector2) -> void:
	match _enemy.get("shape", "blob"):
		"blob":
			draw_circle(c + Vector2(0, 8), 22, _ink[2])
			draw_rect(Rect2(c + Vector2(-22, 8), Vector2(44, 20)), _ink[2])
			draw_circle(c + Vector2(-8, 4), 4, _ink[0])
			draw_circle(c + Vector2(8, 4), 4, _ink[0])
			draw_rect(Rect2(c + Vector2(-6, 16), Vector2(12, 2)), _ink[0])
		"bat":
			var flap := sin(_time * 12.0) * 8.0
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(-40, -10 + flap), c + Vector2(-26, 14)]), _ink[1])
			draw_colored_polygon(PackedVector2Array([c, c + Vector2(40, -10 + flap), c + Vector2(26, 14)]), _ink[1])
			draw_circle(c, 12, _ink[2])
			draw_rect(Rect2(c + Vector2(-6, -3), Vector2(3, 3)), _ink[3])
			draw_rect(Rect2(c + Vector2(3, -3), Vector2(3, 3)), _ink[3])
		_:
			for i in 6:
				var seg := c + Vector2(-50 + i * 18, 14 + sin(_time * 3.0 + i) * 6.0)
				draw_circle(seg, 13.0 - i * 0.6, _ink[1] if i % 2 == 0 else _ink[2])
			var head := c + Vector2(52, -8)
			draw_circle(head, 20, _ink[2])
			draw_colored_polygon(PackedVector2Array([head + Vector2(-14, -14), head + Vector2(-8, -32), head + Vector2(0, -16)]), _ink[3])
			draw_colored_polygon(PackedVector2Array([head + Vector2(4, -16), head + Vector2(12, -32), head + Vector2(16, -12)]), _ink[3])
			draw_rect(Rect2(head + Vector2(2, -6), Vector2(8, 4)), _ink[3])
			draw_rect(Rect2(head + Vector2(4, 8), Vector2(18, 3)), _ink[0])
			if int(_time * 4.0) % 3 == 0:
				draw_circle(head + Vector2(30, 10), 4, _ink[3])
