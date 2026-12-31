extends Node2D
## Cinder Road: a sealed 320x180 picture, with a data-driven five-chapter journey.
const PixelFont = preload("res://layers/cinder-road/pixel_font.gd")
const Campaign = preload("res://layers/cinder-road/campaign.gd")
const TILE := 16
const WAYS := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const MENU := ["Strike", "Spark", "Mend", "Guard", "Flee"]
const VERSION := 2
const SAVE_PART := "cinder-road"
var overlay: Control
var _ink: Array[Color] = []
var _areas: Dictionary
var _puzzles: Dictionary
var _goals: Array
var _rows: Array
var _campaign := true
var _area := "trailhead"
var _at := Vector2i(2, 7)
var _home_area := "trailhead"
var _home := Vector2i(2, 7)
var _face := Vector2i.RIGHT
var _mode := "map"
var _before_pause := "map"
var _before_pause_cursor := 0
var _expose := 0
var _native_panel := false
var _key_way := Vector2i.ZERO
var _touch_way := Vector2i.ZERO
var _touch_index := -1
var _next_step_msec := 0
var _time := 0.0
var _text := ""
var _notice := ""
var _opened := {}
var _flags := {}
var _progress := {}
var _coins := 0
var _gear := ""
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
var _selected_touch := -1
var _busy := false
var _boss := false
var _won := false
var _rematch := false
var _phase := 1
var _turns := 0
var _result := ""
var _point := {}
var _point_key := ""
var _choice := ""
var _snapshot: Variant = {}
var _save_blocked := false
var _game_rect := Rect2()
var _control_rects := {}

func _ready() -> void:
	for hex in Variations.rule("palette"):
		_ink.append(Color(hex))
	_areas = Variations.rule("campaign.areas", Campaign.AREAS).duplicate(true)
	_puzzles = Variations.rule("campaign.puzzles", Campaign.PUZZLES).duplicate(true)
	_goals = Variations.rule("campaign.objectives", Campaign.OBJECTIVES).duplicate(true)
	var first: Array = Variations.rule("map.rows")
	_campaign = bool(Variations.rule("campaign.enabled", true)) and _areas.has("trailhead") and _has_campaign_start(first)
	if _campaign:
		_areas["trailhead"]["rows"] = first.duplicate()
	else:
		if first == Campaign.AREAS.trailhead.rows:
			first = Campaign.CLASSIC_MAP
		_areas = {"trailhead": {"name": "Cinder Road", "zone": 1, "rows": first.duplicate(), "spawn": [2, 7], "points": {}, "doors": {}}}
	_rows = _areas[_area]["rows"]
	_at = _find_start(_rows)
	_home = _at
	_stats()
	_hp = _hp_max
	_spirit = _spirit_max
	var saved: Variant = Variations.loaded(SAVE_PART, null)
	if saved != null:
		if _load_saved(saved):
			_notice = "Checkpoint loaded."
			_say("Welcome back. " + _goal())
		else:
			_save_blocked = true
			_notice = "Slot untouched."
			_say("This save cannot be read safely. Your existing slot is untouched. Play without saving, or choose another slot.")
	else:
		_say("Welcome to Cinder Road. Walk with arrows or WASD; use A or Space at a landmark. Find Old Ferrin." if _campaign else "The road to the Wyrm's cave runs north-east.")
	_snapshot = saved if _save_blocked else _state()
	Variations.saved.connect(_saved)

func _has_campaign_start(rows: Array) -> bool:
	var chars := "".join(rows)
	return "a" in chars and "b" in chars and "c" in chars and ">" in chars

func _find_start(rows: Array) -> Vector2i:
	for y in rows.size():
		var x: int = rows[y].find("@")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(2, 7)

func _stats() -> void:
	_hp_max = int(Variations.rule("hero.hp")) + 8 * (_level - 1)
	_spirit_max = int(Variations.rule("hero.spirit")) + 2 * (_level - 1) + (4 if _gear == "charm" else 0) + (3 if _flag("ward_reserve") else 0)
	_attack = int(Variations.rule("hero.attack")) + 2 * (_level - 1) + (2 if _gear == "blade" else 0)

func _state() -> Dictionary:
	return {"version": VERSION, "campaign": _campaign, "area": _area, "at": [_at.x, _at.y],
		"home_area": _home_area, "home": [_home.x, _home.y], "level": _level, "xp": _xp,
		"hp": _hp, "spirit": _spirit, "coins": _coins, "gear": _gear,
		"flags": _flags.duplicate(), "opened": _opened.duplicate(), "progress": _progress.duplicate(), "won": _won}

func stable_save() -> Variant:
	return _snapshot.duplicate(true) if _snapshot is Dictionary or _snapshot is Array else _snapshot

func _saved(_label: String) -> void:
	_notice = "Checkpoint saved."

func _checkpoint() -> void:
	if _save_blocked:
		_notice = "Existing slot untouched."
		return
	_snapshot = _state()
	if Variations.save_slot() == 0:
		_notice = "No save slot"
		return
	_notice = "Saving..."
	if not Variations.checkpoint(_areas[_area]["name"] + (" - complete" if _won else "")):
		_notice = "Save failed - retry."

func _int_ok(v: Variant, lo: int, hi: int) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v)) and float(v) >= lo and float(v) <= hi

func _position_ok(id: String, value: Variant) -> bool:
	if not _areas.has(id) or not value is Array or value.size() != 2 or not _int_ok(value[0], 0, 200) or not _int_ok(value[1], 0, 200):
		return false
	var rows: Array = _areas[id]["rows"]
	var x := int(value[0])
	var y := int(value[1])
	if y >= rows.size() or x >= rows[y].length():
		return false
	return rows[y][x] in [".", "=", ",", "@"]

func _known_flags() -> Dictionary:
	var known := {"won": true, "gear": true, "seed_forest": true, "seed_market": true, "ward_shield": true, "ward_reserve": true}
	for area in _areas.values():
		for info in area["points"].values():
			if not str(info.get("flag", "")).is_empty():
				known[info.flag] = true
	for info in _puzzles.values():
		known[info.flag] = true
	return known

func _load_saved(s: Variant) -> bool:
	if not s is Dictionary or not s.get("version") in [1, VERSION] or s.get("campaign") != _campaign:
		return false
	var area: String = str(s.get("area", ""))
	var home_area: String = str(s.get("home_area", ""))
	if not _position_ok(area, s.get("at")) or not _position_ok(home_area, s.get("home")):
		return false
	if not _int_ok(s.get("level"), 1, 99) or not _int_ok(s.get("xp"), 0, int(s.level) * 10 - 1) or not _int_ok(s.get("coins"), 0, 9999):
		return false
	if not s.get("gear") in ["", "blade", "charm"] or not s.get("won") is bool:
		return false
	var max_hp := int(Variations.rule("hero.hp")) + 8 * (int(s.level) - 1)
	var max_sp := int(Variations.rule("hero.spirit")) + 2 * (int(s.level) - 1) + (4 if s.gear == "charm" else 0) + (3 if s.get("flags",{}) is Dictionary and s.flags.get("ward_reserve",false)==true else 0)
	if not _int_ok(s.get("hp"), 1, max_hp) or not _int_ok(s.get("spirit"), 0, max_sp):
		return false
	if not s.get("flags") is Dictionary or not s.get("opened") is Dictionary or not s.get("progress") is Dictionary:
		return false
	var known := _known_flags()
	for key in s.flags:
		if not key is String or not known.has(key) or s.flags[key] != true:
			return false
	if s.won != bool(s.flags.get("won", false)) or bool(s.flags.get("gear", false)) != (s.gear != ""):
		return false
	for key in s.opened:
		if not key is String or s.opened[key] != true:
			return false
		var parts: PackedStringArray = key.split(":")
		if parts.size() != 3 or not _areas.has(parts[0]) or not parts[1].is_valid_int() or not parts[2].is_valid_int():
			return false
		var x := int(parts[1])
		var y := int(parts[2])
		var rows: Array = _areas[parts[0]]["rows"]
		if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length() or rows[y][x] != "P":
			return false
	for key in s.progress:
		if not key is String or not _puzzles.has(key) or not _int_ok(s.progress[key], 0, _puzzle_limit(_puzzles[key])):
			return false
		var p: Dictionary = _puzzles[key]
		if p.get("kind","sequence")=="sequence" and int(s.progress[key])==p.pattern.size() and not s.flags.get(p.flag,false):return false
		if p.get("kind", "") == "push":
			var boxes := _decode(int(s.progress[key]),p.initial.size(),int(p.width)*int(p.height))
			var seen := {}
			for b in boxes:
				var pos := [int(b)%int(p.width),floori(float(b)/int(p.width))]
				if not _position_ok(key,pos) or seen.has(b):return false
				seen[b]=true
	# Validate and repair legacy overlaps before changing any live state.
	var progress: Dictionary = s.progress.duplicate() if s.version != 1 else {}
	var at := _safe_position(area, s.at, progress)
	var home := _safe_position(home_area, s.home, progress)
	if at.x < 0 or home.x < 0:
		return false
	_area = area
	_rows = _areas[area]["rows"]
	_at = at
	_home_area = home_area
	_home = home
	_level = int(s.level)
	_xp = int(s.xp)
	_coins = int(s.coins)
	_gear = s.gear
	_flags = s.flags.duplicate()
	_opened = s.opened.duplicate()
	# Version 1 used ordinal progress for different mechanics. Preserve its quests,
	# but restart unfinished puzzles rather than interpreting old positions.
	_progress = progress
	_won = s.won
	_stats()
	_hp = int(s.hp)
	_spirit = int(s.spirit)
	return true

func _flag(id: String) -> bool:
	return bool(_flags.get(id, false))

func _goal() -> String:
	if not _campaign:
		return "The road is open." if _won else "Find the Wyrm’s cave."
	for goal in _goals:
		if not _flag(goal[0]):
			return goal[1]
	return "Journey complete. Explore or revisit your friends."

func _require(info: Dictionary) -> bool:
	for flag in info.get("requires", []):
		if not _flag(flag):
			return false
	return true

func _grant_xp(amount: int) -> String:
	_xp += maxi(amount, 0)
	var old := _level
	while _level < 99 and _xp >= _level * 10:
		_xp -= _level * 10
		_level += 1
		_stats()
		_hp = _hp_max
		_spirit = _spirit_max
	if _level == 99:
		_xp = mini(_xp, _level * 10 - 1)
	return " +%d XP. Level %d! Restored." % [amount, _level] if _level > old else (" +%d XP." % amount if amount > 0 else "")

func _reward(info: Dictionary, text: String) -> void:
	var flag: String = info.get("flag", "")
	if flag != "" and not _flag(flag):
		_flags[flag] = true
		var money := int(info.get("coins", 0))
		_coins = mini(9999, _coins + money)
		text += _grant_xp(int(info.get("xp", 0)))
		if money > 0:
			text += " +%d coins." % money
		_checkpoint()
	_say(text)

func _clear_input() -> void:
	_key_way = Vector2i.ZERO
	_touch_way = Vector2i.ZERO
	_touch_index = -1
	_next_step_msec = 0
	_selected_touch = -1

func set_layout(game_rect: Rect2, controls: Dictionary, native_panel := false) -> void:
	_game_rect = game_rect
	_control_rects = controls
	_native_panel = native_panel

func _way_for(code: int) -> Vector2i:
	match code:
		KEY_W, KEY_UP: return Vector2i.UP
		KEY_S, KEY_DOWN: return Vector2i.DOWN
		KEY_A, KEY_LEFT: return Vector2i.LEFT
		KEY_D, KEY_RIGHT: return Vector2i.RIGHT
	return Vector2i.ZERO

func handle_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		var way := _way_for(code)
		if way == Vector2i.ZERO:
			way = _way_for(event.keycode)
		if not event.pressed:
			if way == _key_way:
				_key_way = Vector2i.ZERO
			return
		if event.echo:
			return
		if code in [KEY_ESCAPE, KEY_P]:
			_pause()
		elif code in [KEY_SPACE, KEY_ENTER, KEY_Z]:
			_act()
		elif way != Vector2i.ZERO:
			_direction(way, true)
	elif event is InputEventScreenDrag and event.index == _touch_index:
		if _mode != "map":
			_touch_way = Vector2i.ZERO
			return
		var next_way := Vector2i.ZERO
		for id in ["up","down","left","right"]:
			if _control_rects.has(id) and _control_rects[id].has_point(event.position):
				next_way = {"up":Vector2i.UP,"down":Vector2i.DOWN,"left":Vector2i.LEFT,"right":Vector2i.RIGHT}[id]
		if next_way != _touch_way:
			_touch_way = next_way
			if next_way != Vector2i.ZERO:
				_direction(next_way,false)
	elif event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == _touch_index:
				_touch_way = Vector2i.ZERO
				_touch_index = -1
			return
		for id in _control_rects:
			if _control_rects[id].has_point(event.position):
				if str(id).begins_with("cmd") and _mode == "battle":
					_select_command(int(str(id).substr(3)))
					return
				if str(id).begins_with("choice") and _mode in ["choice","paused"]:
					_cursor = int(str(id).substr(6))
					_act()
					return
				if id == "act":
					_act()
				elif id == "pause":
					_pause()
				else:
					var way: Vector2i = {"up":Vector2i.UP,"down":Vector2i.DOWN,"left":Vector2i.LEFT,"right":Vector2i.RIGHT}[id]
					_touch_index = event.index
					_direction(way, false)
				return
		if _game_rect.has_point(event.position):
			var pos: Vector2 = (event.position - _game_rect.position) / _game_rect.size * Vector2(320, 180)
			if _mode == "battle" and not _busy:
				for i in MENU.size():
					if _menu_rect(i).has_point(pos):
						_select_command(i)
						return
			if _mode in ["talk", "result"]:
				_act()
			elif _mode in ["choice", "paused"]:
				var count := _pause_labels().size() if _mode == "paused" else 2
				for i in count:
					var rect := _pause_choice_rect(i) if _mode == "paused" else _choice_rect(i)
					if rect.has_point(pos):
						_cursor = i
						_act()
						return

func _select_command(i: int) -> void:
	if _selected_touch == i:
		_act()
	else:
		_cursor = i
		_selected_touch = i

func _direction(way: Vector2i, key: bool) -> void:
	if _mode == "map":
		if key:
			_key_way = way
		else:
			_touch_way = way
		# A quick tap can press and release between rendered frames. Move on
		# the press, then repeat only after the normal held-input delay.
		_face = way
		_next_step_msec = Time.get_ticks_msec() + 250
		_step(_at + way)
	elif _mode == "battle" and not _busy:
		_cursor = posmod(_cursor + (way.y * 2 if way.y else way.x), MENU.size())
		_selected_touch = -1
	elif _mode == "choice":
		_cursor = 1 - _cursor
	elif _mode == "paused":
		_cursor = posmod(_cursor + (way.y if way.y else way.x), _pause_labels().size())

func _act() -> void:
	match _mode:
		"map": _interact(_at + _face)
		"talk": _mode = "map"; _clear_input()
		"battle":
			if not _busy:
				_turn(_cursor)
		"result": _advance_result()
		"choice": _choose()
		"paused":
			if _cursor == 2 and _pause_labels().size() > 2:
				_ask("reset_crates", "Return you and the crates to the entrance? All other progress stays.")
				return
			if _cursor == 1:
				if _before_pause in ["map", "talk"]:
					_checkpoint()
				else:
					_notice = "Finish or retreat before saving."
			_mode = _before_pause
			_cursor = _before_pause_cursor
			_clear_input()

func _pause() -> void:
	if _mode == "paused":
		_mode = _before_pause
		_cursor = _before_pause_cursor
	else:
		_before_pause = _mode
		_before_pause_cursor = _cursor
		_mode = "paused"
		_cursor = 0
	_clear_input()

func _process(delta: float) -> void:
	if _mode != "paused":
		_time += delta
		_enemy_shake = maxf(0.0, _enemy_shake - delta)
		_hero_shake = maxf(0.0, _hero_shake - delta)
	if _mode == "map":
		var way := _key_way if _key_way != Vector2i.ZERO else _touch_way
		if way != Vector2i.ZERO and Time.get_ticks_msec() >= _next_step_msec:
			_next_step_msec = Time.get_ticks_msec() + 170
			_face = way
			_step(_at + way)
	queue_redraw()

func _tile(at: Vector2i) -> String:
	if at.y < 0 or at.y >= _rows.size() or at.x < 0 or at.x >= _rows[at.y].length():
		return "T"
	return _rows[at.y][at.x]

func _spot_key(at: Vector2i) -> String:
	return "%s:%d:%d" % [_area, at.x, at.y]

func _push_id() -> String:
	return str(_areas[_area].get("push",""))

func _boxes(id: String) -> Array:
	return _boxes_from(id, _progress)

func _boxes_from(id: String, progress: Dictionary) -> Array:
	var p: Dictionary = _puzzles[id]
	var base:=int(p.width)*int(p.height)
	return _decode(int(progress.get(id,_encode(p.initial,base))),p.initial.size(),base)

func _safe_position(id: String, requested: Array, progress: Dictionary) -> Vector2i:
	var at := Vector2i(int(requested[0]), int(requested[1]))
	var push: String = _areas[id].get("push", "")
	if push.is_empty():
		return at
	var p: Dictionary = _puzzles[push]
	var boxes := _boxes_from(push, progress)
	if not boxes.has(_grid_index(at,p)):
		return at
	# Old saves can contain a crate at the player or camp position. Pick the
	# nearest free floor deterministically; keep every crate and quest intact.
	var best := Vector2i(-1,-1)
	var distance := 100000
	var rows: Array = _areas[id].rows
	for y in rows.size():
		for x in rows[y].length():
			var pos := Vector2i(x,y)
			var d := absi(x-at.x)+absi(y-at.y)
			if d < distance and _position_ok(id,[x,y]) and not boxes.has(_grid_index(pos,p)):
				best=pos
				distance=d
	return best

func _reserved_entry(id: String, pos: Vector2i) -> bool:
	var coord := [pos.x,pos.y]
	if _areas[id].spawn == coord:
		return true
	for area in _areas.values():
		for door in area.doors.values():
			if door.target == id and door.spawn == coord:
				return true
	return false

func _can_reset_push() -> bool:
	var id := _push_id()
	return id != "" and _require(_puzzles[id]) and not _flag(_puzzles[id].flag)

func _reset_push() -> void:
	if not _can_reset_push():
		_mode="map"
		return
	var id := _push_id()
	_progress.erase(id)
	_at = _safe_position(_area, _areas[_area].spawn, _progress)
	_home_area = _area
	_home = _at
	_checkpoint()
	_say("Crates and you returned to the entrance. All other progress stays.")

func _pause_labels() -> Array:
	var options := ["Resume","Save & resume" if _before_pause in ["map","talk"] else "Resume (no battle save)"]
	if _before_pause in ["map","talk"] and _can_reset_push():
		options.append("Reset crates")
	return options

func _grid_index(pos: Vector2i, p: Dictionary) -> int:
	return pos.y*int(p.width)+pos.x

func _try_push(to: Vector2i, id: String) -> bool:
	var p: Dictionary=_puzzles[id]
	var boxes:=_boxes(id)
	var index:=boxes.find(_grid_index(to,p))
	if index<0:return false
	if not _require(p):
		_notice="Ask the keeper first."
		return true
	if _flag(p.flag):
		_notice="Aligned drum; leave it in its socket."
		return true
	var next:=to+(to-_at)
	var dest:=_grid_index(next,p)
	if not _tile(next) in [".","=",",","@"] or boxes.has(dest):
		_notice="Blocked. Push from another side, or use Pause > Reset crates."
		return true
	if _reserved_entry(_area,next) or (_home_area==_area and _home==next):
		_notice="Keep the entrance clear. Push another way."
		return true
	boxes[index]=dest
	_progress[id]=_encode(boxes,int(p.width)*int(p.height))
	_at=to
	var all_set:=true
	for b in boxes:
		all_set=all_set and p.sockets.has(b)
	if all_set:
		_reward({"flag":p.flag,"xp":5},p.reward)
	else:
		_checkpoint()
	return true

func _step(to: Vector2i) -> void:
	var id:=_push_id()
	if id!="" and _try_push(to,id):return
	var tile := _tile(to)
	if tile in ["T", "~"]:
		return
	if tile in [".", "=", ",", "@"]:
		_at = to
		if tile == "," and randf() < float(Variations.rule("encounters.chance")):
			var pool: Array = Variations.rule("encounters.grass")
			if not pool.is_empty():
				_fight(pool[randi() % pool.size()], false, {})
		return
	_interact(to)

func _interact(to: Vector2i) -> void:
	var tile := _tile(to)
	var area: Dictionary = _areas[_area]
	if area["doors"].has(tile):
		var door: Dictionary = area["doors"][tile]
		if not _require(door):
			_say("The way is not ready. " + _goal())
			return
		_enter(door.target, door.spawn)
		return
	if area["points"].has(tile):
		_point_key = tile
		_interact_point(area["points"][tile], to)
		return
	match tile:
		"H": _rest()
		"P": _flask(to)
		"N": _say("Old Ferrin: Rest at my house when you are hurt. Spark burns the Wyrm best.")
		"C":
			if _won:
				_ask("rematch", "The road is open. Rematch the Wyrm for fun? No quest reward.")
			else:
				_fight(Variations.rule("encounters.boss"), true, {"flag":"won"})
		_:
			if not tile in [".", "=", ",", "@", "T", "~"]:
				_say("There is nothing to do here.")

func _enter(id: String, spawn: Array) -> void:
	if not _position_ok(id, spawn):
		_say("That road is unavailable.")
		return
	var at := _safe_position(id, spawn, _progress)
	if at.x < 0:
		_say("That road is blocked.")
		return
	_area = id
	_rows = _areas[id]["rows"]
	_at = at
	_home_area = id
	_home = _at
	_clear_input()
	_checkpoint()
	_say(_areas[id]["name"] + ". " + _goal())

func _rest() -> void:
	_hp = _hp_max
	_spirit = _spirit_max
	_home_area = _area
	_home = _at
	_checkpoint()
	_say("The fire is warm. Health and spirit restored.")

func _flask(to: Vector2i) -> void:
	var key := _spot_key(to)
	if _opened.has(key):
		_say("The flask is empty.")
	elif _hp == _hp_max and _spirit == _spirit_max:
		_say("You are already whole. Leave the tea for later.")
	else:
		_opened[key] = true
		_hp = _hp_max
		_spirit = _spirit_max
		_checkpoint()
		_say("Ember tea restores your health and spirit.")

func _interact_point(info: Dictionary, to: Vector2i) -> void:
	if info.get("rest", false):
		_rest()
		return
	if info.get("flask", false):
		_flask(to)
		return
	var flag: String = info.get("flag", "")
	if not _require(info) and not _flag(flag):
		_say(info.get("locked", "Not ready yet. " + _goal()))
		return
	if flag != "" and _flag(flag):
		if info.get("boss", false):
			_ask("rematch", "The Wyrm is gone. Rematch for fun? No quest reward.")
		else:
			_say(info.get("reward", info.text))
		return
	if info.has("puzzle"):
		_puzzle(info)
	elif info.has("choice"):
		_ask(info.choice, info.text)
	elif info.has("battle"):
		_fight(str(Variations.rule("encounters.boss")) if info.get("boss", false) else info.battle, bool(info.get("boss", false)), info)
	else:
		var dialogue: String = info.text
		if _area == "epilogue" and flag == "epilogue":
			dialogue = "Your courage opened the road. Hearthwick has bread again. " + ("The forest nursery flourishes." if _flag("seed_forest") else "The village’s seed reserve is full.") + (" The restored carvings are displayed in the archive." if _flag("ward_choice") else "")
		elif _area == "epilogue" and flag == "farewell" and _flag("memory"):
			dialogue = "You found the memory shard. Its story will live in the village archive. The road remembers you."
		elif _area == "epilogue" and flag == "dawn" and _flag("kite_return"):
			dialogue = "Mina: My kite flies over Hearthwick again! Thank you for bringing it home."
		_reward(info, dialogue)

func _puzzle_limit(puzzle: Dictionary) -> int:
	match puzzle.get("kind", "sequence"):
		"push": return int(pow(int(puzzle.width)*int(puzzle.height),puzzle.initial.size()))-1
		"vector": return int(pow(int(puzzle.modulus), puzzle.labels.size()))-1
		"load": return (1 << puzzle.pattern.size()) - 1
		_: return puzzle.pattern.size()

func _encode(values: Array, modulus: int) -> int:
	var code := 0
	var place := 1
	for n in values:
		code += int(n) * place
		place *= modulus
	return code

func _decode(code: int, count: int, modulus: int) -> Array:
	var values := []
	for i in count:
		values.append(code % modulus)
		code = floori(float(code) / modulus)
	return values

func _puzzle_status(id: String) -> String:
	var p: Dictionary = _puzzles[id]
	var kind: String = p.get("kind","sequence")
	if kind == "push":
		var count:=0
		for b in _boxes(id):
			if p.sockets.has(b):count+=1
		return "%d/%d sockets occupied" % [count,p.sockets.size()]
	if kind == "vector":
		var code: int = _progress.get(id,_encode(p.initial,p.modulus))
		var values := _decode(code,p.labels.size(),p.modulus)
		var words := []
		for i in values.size():
			words.append(str(p.labels[i])+":"+str(p.values[values[i]] if p.has("values") else values[i]))
		return "  ".join(words)
	if kind == "load":
		var mask: int = _progress.get(id,0)
		var total := 0
		var names := []
		for i in p.pattern.size():
			if mask & (1 << i):
				total += int(p.weights[i])
				names.append(str(p.pattern[i]))
		return "Loaded %d/%d, %d/%d selected: %s" % [total,int(p.target_sum),names.size(),int(p.target_count),", ".join(names)]
	return "%d/%d" % [int(_progress.get(id,0)),p.pattern.size()]

func _puzzle(info: Dictionary) -> void:
	var id: String = info.puzzle
	var puzzle: Dictionary = _puzzles[id]
	if _flag(puzzle.flag):
		_say(puzzle.reward)
		return
	if not _require(puzzle):
		_say("Find the missing clue before trying this. " + _goal())
		return
	if info.get("reset",false) and puzzle.get("kind","")=="push":
		_reset_push()
		return
	var action := int(info.step)
	var kind: String = puzzle.get("kind","sequence")
	var solved := false
	var message := str(info.title) + ". "
	match kind:
		"answer":
			solved = action == int(puzzle.answer)
			message = "That does not match both accounts. Review the clues."
		"vector":
			var modulus := int(puzzle.modulus)
			var values := _decode(int(_progress.get(id,_encode(puzzle.initial,modulus))),puzzle.labels.size(),modulus)
			for i in values.size():
				values[i] = posmod(int(values[i])+int(puzzle.effects[action][i]),modulus)
			_progress[id] = _encode(values,modulus)
			solved = values == puzzle.target or puzzle.get("alternatives", []).has(values)
			message += _puzzle_status(id)
		"load":
			var mask := int(_progress.get(id,0)) ^ (1 << action)
			_progress[id] = mask
			var total := 0
			var count := 0
			for i in puzzle.pattern.size():
				if mask & (1<<i):
					total += int(puzzle.weights[i]); count+=1
			solved = total == int(puzzle.target_sum) and count == int(puzzle.target_count)
			for i in puzzle.get("include",[]):
				solved = solved and bool(mask & (1<<int(i)))
			for i in puzzle.get("exclude",[]):
				solved = solved and not bool(mask & (1<<int(i)))
			message = _puzzle_status(id)
			if total==int(puzzle.target_sum) and not solved:message += ". The load also needs the right items."
		_:
			var progress := int(_progress.get(id,0))
			var order: Array = puzzle.pattern
			var wanted := int(order[progress]) if order[progress] is int or order[progress] is float else progress
			if action != wanted:
				var first := int(order[0]) if order[0] is int or order[0] is float else 0
				_progress[id] = 1 if action == first else 0
				message = "The sequence resets. Return to the clues. " + _puzzle_status(id)
			else:
				_progress[id] = progress+1
				solved = progress+1 >= order.size()
				message += _puzzle_status(id)
	if solved:
		_reward({"flag":puzzle.flag,"xp":4},puzzle.reward)
	else:
		_checkpoint()
		_say(message)

func _say(text: String) -> void:
	_text = text
	_mode = "talk"
	_clear_input()

func _ask(choice: String, text: String) -> void:
	_choice = choice
	_text = text
	_mode = "choice"
	_cursor = 0
	_clear_input()

func _choose() -> void:
	match _choice:
		"reset_crates":
			if _cursor == 1:
				_reset_push()
			else:
				_mode = "map"
				_clear_input()
		"gear":
			_gear = "blade" if _cursor == 0 else "charm"
			_flags["gear"] = true
			_stats()
			_spirit = _spirit_max
			_checkpoint()
			_say("You take the " + _gear + ". Use it to make your own path.")
		"ward":
			_flags["ward_shield" if _cursor==0 else "ward_reserve"]=true
			_stats()
			_spirit=_spirit_max
			_reward({"flag":"ward_choice","xp":4},"The reinforced ward softens heavy blows further." if _cursor==0 else "Hearthlight grants three more spirit. Save it for the Wyrm.")
		"seed":
			var destination := "seed_market" if _cursor == 0 else "seed_forest"
			_flags[destination] = true
			_reward({"flag":"seed_sent","coins":2 if _cursor==0 else 0,"xp":3},"Seed reserve sent to Hearthwick; two coins for your care." if _cursor==0 else "Seed reserve sent to Ivo’s nursery. Meet the keeper in Fog Grove.")
		"shop":
			if _cursor == 1:
				_say("Come back any time.")
			elif _coins >= 4:
				_coins -= 4
				_flags["ring"] = true
				_checkpoint()
				_say("You wear the ember ring. Heavy hits are softer.")
			else:
				_say("You need 4 coins. Helping someone may earn a reward.")
		"rematch":
			if _cursor == 1:
				_rematch = true
				_hp = _hp_max
				_spirit = _spirit_max
				_fight(str(Variations.rule("encounters.boss")), true, {})
			else:
				_say("The Wyrm stays gone. The road is open.")
		_: _mode = "map"

func _fight(id: String, boss: bool, point: Dictionary) -> void:
	var facts: Variant = Variations.rule("enemy." + id, {})
	if not facts is Dictionary or facts.is_empty() or int(facts.get("hp", 0)) <= 0:
		_say("That encounter is unavailable.")
		return
	if _campaign and boss and id=="wyrm" and facts == {"name":"Cinder Wyrm","hp":64,"attack":7,"xp":50,"shape":"wyrm"}:
		facts = Variations.rule("enemy.campaign-wyrm",facts)
	_enemy = facts.duplicate(true)
	if _campaign and _enemy.get("tactic", "") in ["ward","wyrm"]:
		_enemy.hp = maxi(int(_enemy.hp),_attack*(10 if boss else 5))
	_enemy_hp = int(_enemy.hp)
	_expose = 0
	_boss = boss
	_point = point
	_cursor = 0
	_turns = 0
	_phase = 1
	_busy = false
	_mode = "battle"
	_result = ""
	_text = "%s approaches. %s" % [_enemy.name, _weakness()]
	_clear_input()

func _weakness() -> String:
	if _expose > 0:
		return "Ward open! %d turn(s). Spark or Strike." % _expose
	match _enemy.get("tactic", ""):
		"ward", "wyrm": return "Ward closed. Guard a charged blow to open it."
		"mirror": return "Reflects Spark. Use Strike."
		"charge": return "Watch for the charge; Guard it."
	match _enemy.get("weak", ""):
		"spark": return "Weak to Spark."
		"strike": return "Use Strike; resists Spark."
	return "Watch the next attack."

func _heavy() -> bool:
	return bool(_enemy.get("heavy",false)) and (_turns + 1) % (2 if _boss and _phase == 2 else 3) == 0

func _available(choice: int) -> bool:
	return not (choice == 1 and _spirit < 4 or choice == 2 and (_spirit < 3 or _hp == _hp_max) or choice == 4 and _boss)

func _turn(choice: int) -> void:
	if choice < 0 or choice >= MENU.size():return
	var command: String = MENU[choice]
	if not _available(choice):
		_text = "Already at full health. No turn spent." if command=="Mend" and _hp==_hp_max else ("No retreat from this challenge; Guard instead." if command=="Flee" else "Not enough spirit. Strike or Guard restores it.")
		_selected_touch = -1
		return
	var heavy := _heavy()
	var guard := false
	var damage := 0
	var tactic: String = _enemy.get("tactic", "")
	var warded := tactic in ["ward","wyrm"] and _expose==0
	var reflected := false
	_text = ""
	match command:
		"Strike":
			damage = _attack + randi_range(0, 2) + (4 if _enemy.get("weak", "") == "strike" else 0)
			if warded:damage=maxi(1,floori(damage*0.32))
			var restore := mini(_spirit_max-_spirit,1) if _campaign else 0
			_spirit += restore
			_text = "Strike: %d damage%s." % [damage, ", +%d SP" % restore if restore else ""]
		"Spark":
			_spirit -= 4
			damage = _attack*2+randi_range(2,4)+(5 if _enemy.get("weak", "")=="spark" else 0)
			if tactic=="mirror" or (tactic=="wyrm" and _phase==2 and warded):
				damage=maxi(1,floori(damage*0.10));reflected=true
			elif warded:damage=maxi(1,floori(damage*0.18))
			elif _enemy.get("weak", "")=="strike":damage=maxi(1,floori(damage*0.4))
			_text = "Spark %s%d damage." % ["reflected: " if reflected else ": ",damage]
		"Mend":
			_spirit -= 3
			var heal := mini(_hp_max-_hp, maxi(14+_level,roundi(_hp_max*0.38)) if _campaign else 14)
			_hp += heal
			_text = "Mend: +%d HP." % heal
		"Guard":
			guard=true
			var restore:=mini(_spirit_max-_spirit,3 if _campaign else 2)
			_spirit += restore
			_text="Guard: +%d SP." % restore
		"Flee":
			if not _point.is_empty() or randf()<0.75:
				_text="You retreat safely.";_result="retreat";_mode="result";_clear_input();return
			_text="The way is blocked."
	if damage>0:
		_enemy_hp=maxi(0,_enemy_hp-damage);_enemy_shake=0.25
	if _campaign and _boss and _phase==1 and _enemy_hp<=float(_enemy.hp)/2.0:
		_enemy_hp=maxi(_enemy_hp,ceili(float(_enemy.hp)/2.0));_phase=2;_expose=0
		# Phase transition is a new telegraph, not an immediate unguardable blow.
		_text+=" The Wyrm sheds its shell. Mirror ward rises!"
	elif _enemy_hp==0:
		_result="win";_text+=" %s falls!" % _enemy.name;_mode="result";_clear_input();return
	var harm:=maxi(1,int(_enemy.attack)+randi_range(-1,1))
	if _campaign and tactic!="":
		harm=maxi(harm,roundi(_hp_max*(0.12 if tactic in ["ward","wyrm"] else 0.08)))
	if heavy:
		harm=maxi(harm+5,roundi(_hp_max*(0.68 if tactic=="wyrm" else (0.51 if tactic in ["ward","charge"] else 0.32)))) if _campaign else harm+5
		if _flag("ring"):harm=maxi(1,harm-2)
		if _flag("ward"):harm=maxi(1,harm-roundi(_hp_max*(0.13 if _flag("ward_shield") else 0.08)))
	if reflected:harm+=maxi(3,roundi(_hp_max*0.12))
	if guard:
		harm=maxi(1,ceili(harm*(0.22 if heavy else 0.32)))
		if heavy and tactic in ["ward","wyrm"]:
			_expose=2
			_text+=" Open ward!"
		elif _expose>0:_expose-=1
	elif _expose>0:_expose-=1
	_hp=maxi(0,_hp-harm);_hero_shake=0.25
	_text+=" %s hits for %d." % [_enemy.name,harm]
	_turns+=1
	_result="loss" if _hp==0 else "turn"
	_mode="result";_clear_input()

func _advance_result() -> void:
	match _result:
		"win": _victory()
		"loss":
			_area = _home_area
			_rows = _areas[_area]["rows"]
			_at = _home
			_hp = _hp_max
			_spirit = _spirit_max
			_rematch = false
			_checkpoint()
			_say("You wake at your last camp, rested. Your lessons and quests remain.")
		"retreat":
			_mode = "map"
			_checkpoint()
		_:
			_mode = "battle"
			_text = "What will you do? " + _weakness()
	_result = ""
	_clear_input()

func _victory() -> void:
	if _rematch:
		_rematch = false
		_say("A worthy rematch! The story and rewards are unchanged.")
		return
	var msg: String = str(_enemy.name) + " falls."
	msg += _grant_xp(int(_enemy.get("xp", 0)))
	if _boss:
		if not _won:
			_won = true
			_flags["won"] = true
			_checkpoint()
			Variations.emit_event("quest.done", {"quest": "wyrm"})
		_say("The Cinder Wyrm is ash. The road is open. " + ("Return to Hearthwick." if _campaign else "The end."))
	elif not _point.is_empty():
		_reward(_point, _point.get("reward", msg) + " " + msg)
	else:
		_checkpoint()
		_say(msg)

# Drawing stays at the sealed pixel resolution. Touch controls live outside it.
func _draw() -> void:
	if _ink.size() < 4:
		return
	draw_rect(Rect2(0, 0, 320, 180), _ink[0])
	var battle := _mode in ["battle", "result"] or (_mode == "paused" and _before_pause in ["battle", "result"])
	if battle:
		_draw_battle()
	else:
		_draw_map()
		if _mode == "talk" and not _native_panel:
			_box(Rect2(5, 112, 310, 63))
			_write(_text, Vector2(12, 124), 295, 3, 4)
			_write("A / tap message to continue", Vector2(12, 170), 295, 2)
		elif _mode == "choice" and not _native_panel:
			_draw_choice()
	if not _native_panel:_draw_status()
	if _mode == "paused" and not _native_panel:
		_box(Rect2(14, 55, 292, 113))
		_write("Paused — " + _areas[_area]["name"], Vector2(22, 71), 276)
		_write(_goal(), Vector2(22, 85), 276, 3, 2)
		var options := _pause_labels()
		for i in options.size():
			_draw_option(_pause_choice_rect(i), options[i], _cursor == i)
		_write(_notice, Vector2(22, 161), 276, 2)

func _draw_status() -> void:
	draw_rect(Rect2(0, 0, 320, 20), _ink[0])
	draw_line(Vector2(0, 19), Vector2(320,19), _ink[2])
	_write("LV%d  HP%d/%d  SP%d/%d   XP%d/%d  Coin%d" % [_level,_hp,_hp_max,_spirit,_spirit_max,_xp,_level*10,_coins], Vector2(4,8),312)
	_write(_areas[_area]["name"] + ("  / Complete" if _won else "  / Ch %d/5" % int(_areas[_area]["zone"])),Vector2(4,18),183,2)
	_write(_notice,Vector2(190,18),126,2)

func _write(text: String, at: Vector2, width: float, shade := 3, lines := 1) -> void:
	PixelFont.paint(self,text,at,width,lines,_ink[shade])

func _box(rect: Rect2) -> void:
	draw_rect(rect,_ink[0])
	draw_rect(rect.grow(-0.5),_ink[3],false,1.0)

func _draw_map() -> void:
	var scale := minf(308.0 / (float(_rows[0].length())*TILE),142.0/(float(_rows.size())*TILE))
	var origin := Vector2((320.0 - float(_rows[0].length())*TILE*scale)*0.5,21)
	draw_set_transform(origin,0,Vector2(scale,scale))
	for y in _rows.size():
		for x in _rows[y].length():
			var at := Vector2(x*TILE,y*TILE)
			var tile: String = _rows[y][x]
			draw_rect(Rect2(at,Vector2(TILE,TILE)),_ink[1])
			match tile:
				",":
					for i in 3:
						draw_rect(Rect2(at+Vector2(2+i*5,5+(i%2)*3),Vector2(2,5)),_ink[2])
						draw_rect(Rect2(at+Vector2(1+i*5,8+(i%2)*3),Vector2(4,1)),_ink[2])
				"=","@":
					draw_rect(Rect2(at,Vector2(TILE,TILE)),_ink[2])
					draw_rect(Rect2(at+Vector2(3+(x*5+y*3)%8,5+(x*3)%7),Vector2(2,2)),_ink[1])
				"~":
					draw_rect(Rect2(at,Vector2(TILE,TILE)),_ink[0])
					var slide := float(int(_time*2.0+x)%2)*4.0
					draw_rect(Rect2(at+Vector2(2+slide,5),Vector2(6,1)),_ink[2])
					draw_rect(Rect2(at+Vector2(8-slide,11),Vector2(6,1)),_ink[1])
				"T":
					draw_rect(Rect2(at+Vector2(7,10),Vector2(2,6)),_ink[0])
					draw_circle(at+Vector2(8,7),6.5,_ink[0])
					draw_circle(at+Vector2(6,5),2.0,_ink[1])
					draw_rect(Rect2(at+Vector2(10,5),Vector2(2,1)),_ink[2])
				"H":
					draw_rect(Rect2(at+Vector2(2,7),Vector2(12,9)),_ink[3])
					draw_colored_polygon(PackedVector2Array([at+Vector2(0,8),at+Vector2(8,0),at+Vector2(16,8)]),_ink[0])
					draw_rect(Rect2(at+Vector2(7,11),Vector2(3,5)),_ink[0])
					draw_rect(Rect2(at+Vector2(3,10),Vector2(3,2)),_ink[1])
				"P":
					if not _opened.has(_spot_key(Vector2i(x,y))):
						draw_rect(Rect2(at+Vector2(3,6),Vector2(10,8)),_ink[3])
						draw_rect(Rect2(at+Vector2(3,9),Vector2(10,1)),_ink[0])
						draw_rect(Rect2(at+Vector2(7,8),Vector2(2,3)),_ink[0])
				"N": _figure(at,3,0)
				"C":
					draw_rect(Rect2(at,Vector2(TILE,TILE)),_ink[2])
					draw_circle(at+Vector2(8,9),7,_ink[0])
					draw_rect(Rect2(at+Vector2(1,9),Vector2(14,7)),_ink[0])
					if not _won and int(_time*3.0)%2==0:
						draw_rect(Rect2(at+Vector2(5,8),Vector2(2,2)),_ink[3])
						draw_rect(Rect2(at+Vector2(10,8),Vector2(2,2)),_ink[3])
					elif _won:
						draw_rect(Rect2(at+Vector2(6,5),Vector2(4,3)),_ink[2])
				_:
					var a: Dictionary = _areas[_area]
					if a["doors"].has(tile):
						var door: Dictionary = a["doors"][tile]
						draw_rect(Rect2(at+Vector2(1,1),Vector2(14,14)),_ink[0])
						_write(tile,at+Vector2(5,11),12,3 if _require(door) else 2)
					elif a["points"].has(tile):
						_draw_landmark(at,a.points[tile])
					elif (x*11+y*7)%5==0:
						draw_rect(Rect2(at+Vector2(10,12),Vector2(2,1)),_ink[2])
	var push_id:=_push_id()
	if push_id!="":
		var p: Dictionary=_puzzles[push_id]
		for b in p.sockets:
			var at:=Vector2(int(b)%int(p.width),floori(float(b)/int(p.width)))*TILE
			draw_rect(Rect2(at+Vector2(2,2),Vector2(12,12)),_ink[3],false,2)
			draw_rect(Rect2(at+Vector2(5,5),Vector2(6,6)),_ink[2],false,1)
		for b in _boxes(push_id):
			var at:=Vector2(int(b)%int(p.width),floori(float(b)/int(p.width)))*TILE
			draw_rect(Rect2(at+Vector2(1,1),Vector2(14,14)),_ink[0])
			draw_rect(Rect2(at+Vector2(2,2),Vector2(12,12)),_ink[2],false,2)
			draw_line(at+Vector2(3,3),at+Vector2(13,13),_ink[3],1)
			draw_line(at+Vector2(13,3),at+Vector2(3,13),_ink[3],1)
			if p.sockets.has(b):draw_rect(Rect2(at+Vector2(6,6),Vector2(4,4)),_ink[3])
	var face_at := Vector2((_at+_face)*TILE)
	var face_tile := _tile(_at+_face)
	if not face_tile in [".","=",",","@","T","~"]:
		draw_rect(Rect2(face_at+Vector2.ONE,Vector2(14,14)),_ink[3],false,1)
	var player_at := Vector2(_at*TILE)
	draw_rect(Rect2(player_at+Vector2(2,1),Vector2(12,14)),_ink[0])
	_figure(player_at,3,2)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,164,320,16),_ink[0])
	var hint := _label_at(_at+_face)
	if _won and _flag("epilogue"):
		_write("Journey complete. " + ("A: "+hint if hint!="" else "Explore freely."),Vector2(4,175),312)
	elif hint != "":
		_write("A: "+hint,Vector2(4,175),312)
	else:
		_write(_goal(),Vector2(4,175),312)

func _label_at(at: Vector2i) -> String:
	var tile := _tile(at)
	var area: Dictionary = _areas[_area]
	var id:=_push_id()
	if id!="" and _boxes(id).has(_grid_index(at,_puzzles[id])):
		return "Push crate · "+_puzzle_status(id)
	if area.points.has(tile):
		var info: Dictionary = area.points[tile]
		return str(info.title) + (" · " + _puzzle_status(info.puzzle) if info.has("puzzle") and not _flag(_puzzles[info.puzzle].flag) else "")
	if area.doors.has(tile):
		return str(area.doors[tile].title)
	return {"H":"Rest","P":"Ember tea","C":"Wyrm’s cave","N":"Old Ferrin"}.get(tile,"")

func _draw_landmark(at: Vector2, info: Dictionary) -> void:
	var done := _flag(info.get("flag",""))
	if info.has("battle") and not done:
		draw_colored_polygon(PackedVector2Array([at+Vector2(8,1),at+Vector2(15,13),at+Vector2(1,13)]),_ink[0])
		draw_rect(Rect2(at+Vector2(6,6),Vector2(4,6)),_ink[3])
	elif info.has("puzzle"):
		draw_rect(Rect2(at+Vector2(3,2),Vector2(10,12)),_ink[0])
		# Decorative glyphs distinguish controls, never reveal their solution order.
		var mark := int(info.step)%4
		match mark:
			0: draw_rect(Rect2(at+Vector2(6,5),Vector2(4,5)),_ink[3],false,1)
			1: draw_line(at+Vector2(5,9),at+Vector2(10,4),_ink[3],2)
			2: draw_circle(at+Vector2(8,7),2.5,_ink[3])
			3: draw_line(at+Vector2(5,7),at+Vector2(11,7),_ink[3],1);draw_line(at+Vector2(8,4),at+Vector2(8,10),_ink[3],1)
	elif info.has("choice"):
		draw_rect(Rect2(at+Vector2(2,4),Vector2(12,10)),_ink[0])
		draw_rect(Rect2(at+Vector2(1,3),Vector2(14,3)),_ink[2])
		draw_rect(Rect2(at+Vector2(6,8),Vector2(4,4)),_ink[3])
	else:
		_figure(at,3,0)
	if done:
		draw_rect(Rect2(at+Vector2(12,1),Vector2(3,3)),_ink[2])

func _figure(at: Vector2, shade: int, cloak: int) -> void:
	draw_rect(Rect2(at+Vector2(5,2),Vector2(6,5)),_ink[shade])
	draw_rect(Rect2(at+Vector2(4,7),Vector2(8,6)),_ink[cloak])
	draw_rect(Rect2(at+Vector2(4,7),Vector2(8,6)),_ink[0],false,1)
	draw_rect(Rect2(at+Vector2(5,13),Vector2(2,2)),_ink[0])
	draw_rect(Rect2(at+Vector2(9,13),Vector2(2,2)),_ink[0])
	draw_rect(Rect2(at+Vector2(6,4),Vector2(1,1)),_ink[0])
	draw_rect(Rect2(at+Vector2(9,4),Vector2(1,1)),_ink[0])

func _menu_rect(index: int) -> Rect2:
	return Rect2(166+(index%2)*75,106+floori(index/2.0)*22,73,21)

func _choice_rect(index: int) -> Rect2:
	return Rect2(22,116+index*19,276,18)

func _pause_choice_rect(index: int) -> Rect2:
	return Rect2(22,100+index*19,276,18) if _pause_labels().size()>2 else _choice_rect(index)

func _draw_option(rect: Rect2, text: String, chosen: bool) -> void:
	draw_rect(rect,_ink[2] if chosen else _ink[0])
	draw_rect(rect.grow(-0.5),_ink[3] if chosen else _ink[2],false,1.0)
	_write(("> " if chosen else "  ")+text,rect.position+Vector2(4,13),rect.size.x-8,0 if chosen else 3)

func _choice_labels() -> Array:
	match _choice:
		"reset_crates":return ["Keep current","Reset crates"]
		"gear":return ["Blade: +2 attack","Charm: +4 spirit"]
		"shop":return ["Buy: 4 coins","Not now"]
		"seed":return ["Village reserve","Forest nursery"]
		"ward":return ["Reinforce ward","+3 spirit reserve"]
	return ["Continue exploring","Rematch (no reward)"]

func _command_labels() -> Array:
	return ["Strike +1SP" if _campaign else "Strike","Spark -4SP","Mend -3SP","Guard +3SP" if _campaign else "Guard +2SP","Flee"]

func _tell() -> String:
	return "Heavy charge next! Guard." if _heavy() else (("Phase %d/2. " % _phase if _boss and _campaign else "") + _weakness())

func _draw_choice() -> void:
	_box(Rect2(13,50,294,119))
	_write(_text,Vector2(22,64),276,3,4)
	var opts := _choice_labels()
	for i in 2:
		_draw_option(_choice_rect(i),opts[i],_cursor==i)
	_write("Touch an option or use A / Space",Vector2(22,163),276,2)

func _draw_battle() -> void:
	for i in 4:
		draw_rect(Rect2(0,83+i*3,320,1),_ink[1])
	var shake := Vector2(sin(_time*80.0)*4.0,0) if _enemy_shake>0 else Vector2.ZERO
	draw_set_transform(Vector2(160,63)+shake,0,Vector2(0.76,0.76))
	if _enemy_hp>0 or _enemy_shake>0:
		_draw_enemy(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	_write(_enemy.get("name",""),Vector2(8,30),120)
	draw_rect(Rect2(8,34,70,4),_ink[1])
	draw_rect(Rect2(8,34,70.0*_enemy_hp/maxf(1,float(_enemy.get("hp",1))),4),_ink[3])
	if _native_panel:return
	var tell := _tell()
	_write(tell,Vector2(8,98),304,3)
	_box(Rect2(5,106,156,68))
	_write(_text,Vector2(10,118),145,3,4)
	if _mode=="result":
		_write("A / tap to continue",Vector2(10,169),145,2)
	else:
		_write("Tap twice or A to act",Vector2(10,169),145,2)
	var labels := _command_labels()
	for i in MENU.size():
		var rect := _menu_rect(i)
		var selected := _cursor==i and _mode=="battle"
		_draw_option(rect,labels[i],selected)
		if not _available(i):
			draw_rect(rect.grow(-1),_ink[0])
			_write(("Mend: full" if i==2 and _hp==_hp_max else labels[i])+ (" (locked)" if i==4 else ""),rect.position+Vector2(3,13),rect.size.x-5,2)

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
		"boar":
			draw_rect(Rect2(c+Vector2(-27,-8),Vector2(50,35)),_ink[2])
			draw_circle(c+Vector2(20,7),18,_ink[3])
			draw_colored_polygon(PackedVector2Array([c+Vector2(30,12),c+Vector2(42,17),c+Vector2(29,24)]),_ink[3])
			draw_circle(c+Vector2(24,1),3,_ink[0])
		"stone":
			draw_rect(Rect2(c+Vector2(-18,-23),Vector2(36,47)),_ink[1])
			draw_rect(Rect2(c+Vector2(-12,-17),Vector2(24,18)),_ink[2])
			draw_rect(Rect2(c+Vector2(-6,-11),Vector2(12,4)),_ink[3])
			draw_rect(Rect2(c+Vector2(-29,-3),Vector2(10,30)),_ink[2])
			draw_rect(Rect2(c+Vector2(19,-3),Vector2(10,30)),_ink[2])
		"fox":
			draw_colored_polygon(PackedVector2Array([c+Vector2(-25,15),c+Vector2(-34,-21),c+Vector2(-6,-10),c+Vector2(12,-20),c+Vector2(27,15),c+Vector2(0,28)]),_ink[2])
			draw_rect(Rect2(c+Vector2(-12,1),Vector2(5,3)),_ink[0])
			draw_rect(Rect2(c+Vector2(10,1),Vector2(5,3)),_ink[0])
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
