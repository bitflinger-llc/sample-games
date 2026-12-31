extends Control
## Table-space physics and responsive screen-space HUD are kept separate.
const Circuit := preload("circuit.gd")
const TABLE := Vector2(420, 720)
const RADIUS := 9.0
const STEPS := 10
const FLIPPER := 64.0
const REST := 0.5
const RAISED := -0.55
const SHAPE := [Vector2(40,110), Vector2(110,30), Vector2(310,30), Vector2(380,110), Vector2(380,720), Vector2(40,720)]
const RAILS := [
	[40,110,110,30], [110,30,310,30], [310,30,380,110],
	[40,110,40,505], [380,110,380,505],
	[40,505,135,597], [380,505,285,597],
]

var points := 0
var balls_left := 0
var _ball := Vector2.ZERO
var _speed := Vector2.ZERO
var _in_play := false
var _turn := [REST, REST]
var _held := [false, false]
var _touches := {}
var _keys := {}
var _lit: Array[bool] = []
var _flash: Array[float] = []
var _over := false
var _over_at := 0
var _note := ""
var _note_for := 0.0
var _tint := {}
var _rng := RandomNumberGenerator.new()
var _skin: Node2D
var _night_theme := false
var _upper_time := 0.0
var _last_bumper := -1
var _repeated_bumper := 0
var _hit_delay := 0.0
var _ball_age := 0.0
var _save_used := false
var _popup := Vector2.ZERO
var _popup_value := 0
var _popup_for := 0.0
var _circuit := false
var _stage := 0
var _unlocked := 0
var _progress := Circuit.empty_progress()
var _saved_progress := Circuit.empty_progress()
var _best := 0
var _cup_best := 0
var _stage_cleared := false
var _paused := false
var _save_supported := true
var _save_status := ""
var _save_status_for := 0.0
var _combo_for := 0.0
var _return_for := 0.0
var _aim_lane := 1
var _charging := false
var _charge_time := 0.0
var _charge_touch := -1
var _charge_aim := 0
var _mode_confirm_for := 0.0
var _rally_open := false
var _rally_lane_open := false
var _rally_gate_open := false
var _skill_open := false
var _targets: Array = []
var _profile_bumpers: Array = []
var _profile_lights: Array = []
var _profile_rails: Array = []
var _stage_title := ""
var _stage_hint := ""
var _stage_goals: Array = []
var _motion_anchor := Vector2.ZERO
var _motion_sample := 0.0
var _still_for := 0.0
var _lane_inside: Array[bool] = []
var _target_inside: Array[bool] = []
var _combo_mask := 0
var _combo_count := 0
var _last_return_side := -1
var _ball_score_start := 0
const LANE_ORDERS := [[0,2,1],[2,1,0],[1,0,2]]
const GATE_ORDERS := [[0,3,1,2],[2,0,3,1],[1,2,0,3]]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("brass_table")
	for key in Variations.rule("colours"):
		_tint[key] = Color(str(Variations.rule("colours")[key]))
	_rng.randomize()
	_night_theme = str(Variations.rule("table.theme","orchard"))=="night"
	var skin := Variations.slot("skin")
	if not skin.is_empty():
		_skin = skin.build.call()
		_skin.show_behind_parent = true
		add_child(_skin)
	Variations.rule_changed.connect(func(key:String,_value:Variant):
		if key in ["bumpers","lights"] and not _circuit:
			_set_profile()
			_lit.resize(_profile_lights.size())
			_lit.fill(false)
			_lane_inside.resize(_profile_lights.size())
			_lane_inside.fill(false)
			_flash.resize(_profile_bumpers.size())
			_flash.fill(0.0))
	_restore_progress()
	Variations.save_part("brass-orchard", func(): return _saved_state())
	Variations.saved.connect(func(_label_text: String):
		_save_status = "Checkpoint saved"
		_save_status_for = 2.5)
	_begin()

func _restore_progress() -> void:
	var raw: Variant = Variations.loaded("brass-orchard", {})
	if not raw is Dictionary or raw.is_empty():
		return
	if _safe_int(raw.get("schema", 1), 0, 10000) != 1:
		_save_supported = false
		_save_status = "Newer save; play this session only"
		_save_status_for = 999999
		return
	_best = _safe_int(raw.get("best", 0), 0, 100000000)
	_cup_best = _safe_int(raw.get("cup_best", 0), 0, 100000000)
	_unlocked = _safe_int(raw.get("unlocked", 0), 0, Circuit.STAGES.size())
	_saved_progress = Circuit.sanitize_progress(raw.get("progress", {})) if _unlocked < Circuit.STAGES.size() else Circuit.empty_progress()
	if Circuit.complete(_unlocked, _saved_progress):
		_unlocked += 1
		_saved_progress = Circuit.empty_progress()

func _safe_int(value: Variant, lo: int, hi: int) -> int:
	return clampi(int(value), lo, hi) if value is int or value is float else lo

func _saved_state() -> Dictionary:
	return {"schema":1, "best":_best, "cup_best":_cup_best, "unlocked":_unlocked, "progress":_saved_progress.duplicate()}

func _has_goal(name: String) -> bool:
	for goal in _stage_goals:
		if goal[0]==name:
			return true
	return false

func _next_lane() -> int:
	return int(LANE_ORDERS[int(_progress.sequences)%LANE_ORDERS.size()][int(_progress.sequence_step)])

func _next_target() -> int:
	return int(GATE_ORDERS[int(_progress.banks)%GATE_ORDERS.size()][int(_progress.bank_step)])

func _route_lane(index: int) -> void:
	if _circuit and _has_goal("sequences") and index==_next_lane():
		_progress.sequence_step = int(_progress.sequence_step)+1
		if int(_progress.sequence_step)>=3:
			_progress.sequence_step=0
			_record_progress("sequences")
			_score_at(350,Vector2(_profile_lights[index][0],_profile_lights[index][1]))
			_message("LANE ROUTE +350")
		else:
			_message("Next route lane: "+["L","M","R"][_next_lane()],1.6)

func _route_target(index: int,pos: Vector2) -> void:
	if not _circuit:
		return
	if _rally_gate_open:
		_record_progress("rally_gates")
		_rally_gate_open=false
	if _has_goal("banks"):
		if index!=_next_target():
			return
		_mark_unique("target",index)
		_progress.bank_step=int(_progress.bank_step)+1
		_score_at(180,pos)
		if int(_progress.bank_step)>=4:
			_progress.bank_step=0
			_progress.target_mask=0
			_progress.targets=0
			_record_progress("banks")
			_score_at(400,pos)
			_message("GATE BANK +400")
		else:
			_message("Next gate: %d" % (_next_target()+1),1.6)
	elif not (int(_progress.target_mask) & (1<<index)):
		_mark_unique("target",index)
		_score_at(180,pos)
		_message("Gate target %d collected" % (index+1))

func _save_checkpoint(label_text: String) -> void:
	if not _save_supported or Variations.save_slot() == 0:
		_save_status = "Session only — newer save preserved" if not _save_supported else "Session only — no save slot"
		_save_status_for = 4.0
		return
	if not Variations.checkpoint(label_text):
		_save_status = "Could not save checkpoint"
		_save_status_for = 4.0

func _set_profile() -> void:
	_profile_bumpers = Variations.rule("bumpers")
	_profile_lights = Variations.rule("lights")
	_profile_rails = RAILS.duplicate()
	_targets = []
	_stage_goals = []
	_stage_title = ""
	_stage_hint = ""
	if _circuit:
		var spec: Dictionary = Circuit.STAGES[_stage]
		var layout := int(spec.layout)
		_stage_title = str(spec.night if _night_theme else spec.name)
		_stage_hint = str(spec.hint)
		_stage_goals = spec.goals
		if layout != 0:
			_profile_bumpers = Circuit.BUMPERS[layout]
			_profile_lights = Circuit.LIGHTS[layout]
		_targets = Circuit.TARGETS[layout]
		_profile_rails.append_array(Circuit.GUIDES[layout])

func _open_circuit() -> void:
	_circuit = true
	_stage = mini(_unlocked, Circuit.STAGES.size()-1)
	if _unlocked >= Circuit.STAGES.size():
		# A completed circuit may be replayed without deleting the cup record.
		_stage = 0
	_progress = _saved_progress.duplicate() if _stage == _unlocked else Circuit.empty_progress()
	_begin()

func _open_classic() -> void:
	_circuit = false
	_begin()

func _advance_stage() -> void:
	if _stage + 1 >= Circuit.STAGES.size():
		_open_classic()
		return
	_stage += 1
	_progress = _saved_progress.duplicate() if _stage == _unlocked else Circuit.empty_progress()
	_begin()

func _complete_stage() -> void:
	_in_play = false
	_over = true
	_stage_cleared = true
	_clear_holds()
	_over_at = Time.get_ticks_msec()
	_cup_best = maxi(_cup_best, points)
	if _stage == _unlocked:
		_unlocked += 1
		_saved_progress = Circuit.empty_progress()
	_save_checkpoint("Circuit complete" if _unlocked >= Circuit.STAGES.size() else "Circuit: stage %d cleared" % (_stage + 1))

func _record_progress(name: String, amount: int = 1) -> void:
	if _circuit:
		_progress[name] = mini(100000000, int(_progress.get(name,0)) + amount)

func _mark_unique(name: String, index: int) -> void:
	if not _circuit or index < 0 or index > 3:
		return
	var mask_name := name + "_mask"
	var stat := name + "s" if name != "skill" else name
	if (int(_progress[mask_name]) & (1 << index)) == 0:
		_progress[mask_name] = int(_progress[mask_name]) | (1 << index)
		_record_progress(stat)

func _finish_ball() -> void:
	if _circuit:
		_cup_best = maxi(_cup_best, points)
		if _stage == _unlocked:
			_saved_progress = _progress.duplicate()
		_save_checkpoint("Circuit: %s" % _stage_title)
	else:
		_best = maxi(_best, points)
		_save_checkpoint("Classic: best %d" % _best)

func _clear_holds() -> void:
	_touches.clear()
	_keys.clear()
	_held = [false, false]
	_turn = [REST, REST]

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_holds()
		_charging = false
		_charge_touch = -1

func _begin() -> void:
	points = 0
	_set_profile()
	balls_left = int(Circuit.STAGES[_stage].balls) if _circuit else int(Variations.rule("balls", 3))
	_lit.resize(_profile_lights.size())
	_lit.fill(false)
	_lane_inside.resize(_profile_lights.size())
	_lane_inside.fill(false)
	_target_inside.resize(_targets.size())
	_target_inside.fill(false)
	_flash.resize(_profile_bumpers.size())
	_flash.fill(0.0)
	_in_play = false
	_over = false
	_stage_cleared = false
	_charging = false
	_charge_touch = -1
	_mode_confirm_for = 0.0
	_paused = false
	_combo_for = 0.0
	_return_for = 0.0
	_clear_holds()
	_note = ""
	_note_for = 0.0
	_popup_for = 0.0

func _wide() -> bool:
	return size.x >= size.y * 1.22

func _ui_scale() -> float:
	return maxf(0.1, minf(size.x / (900.0 if _wide() else 420.0), size.y / (480.0 if _wide() else 720.0)))

func _fit() -> float:
	# Reserve separate screen space for the text/buttons; both bounds matter.
	var available := size - Vector2(24, 0) * _ui_scale()
	if _wide():
		available.x *= 0.43
		available.y -= 16 * _ui_scale()
	else:
		available.y -= 232 * _ui_scale()
	return maxf(0.05, minf(available.x / TABLE.x, available.y / TABLE.y))

func _origin() -> Vector2:
	var top := (size.y - TABLE.y * _fit()) / 2.0 if _wide() else (173 * _ui_scale() + (size.y - 232 * _ui_scale() - TABLE.y * _fit()) / 2.0)
	return Vector2((size.x - TABLE.x * _fit()) / 2.0, top)

func _pivot(side: int) -> Vector2:
	return Vector2(135,600) if side == 0 else Vector2(285,600)

func _along(side: int) -> Vector2:
	return Vector2(cos(_turn[side]), sin(_turn[side])) if side == 0 else Vector2(-cos(_turn[side]), sin(_turn[side]))

func _message(note: String, duration := 2.5) -> void:
	_note = note
	_note_for = duration

func _charge_start(aim: int, touch := -1) -> void:
	if not _charging:
		_charge_aim = aim
		_charge_touch = touch
		_charge_time = 0.0
		_charging = true

func _charge_value() -> float:
	return 1.0-absf(fmod(_charge_time / 0.65,2.0)-1.0)

func _charge_release() -> void:
	if not _charging:
		return
	var power := _charge_value()
	_charging = false
	_charge_touch = -1
	_serve(_charge_aim,false,power)

func _serve(aim := 0, saved := false, power := 0.0) -> void:
	# Controlled serve: choose an aimed lane, no immediate random drain.
	_aim_lane = clampi(aim + 1,0,2)
	# Charge timing controls launch alignment. A casual tap still serves;
	# a circuit precision shot asks for a deliberate release in the gold band.
	var lamp: Vector2 = Vector2(_profile_lights[_aim_lane][0], _profile_lights[_aim_lane][1]) if _profile_lights.size() >= 3 else Vector2(210.0 + 74.0 * aim, 110.0)
	var precision := absf(power-0.74)<=0.14
	var offset := (power-0.74)*59.0 if _circuit and not saved else 0.0
	_ball = Vector2(clampf(lamp.x+offset,104.0,316.0), maxf(52.0, lamp.y - 47.0))
	_speed = Vector2(_rng.randf_range(-12.0, 12.0), 75.0)
	_skill_open = not saved and (not _circuit or precision)
	_rally_open = false
	_rally_lane_open = false
	_rally_gate_open = false
	if _circuit and not saved:
		_message("Gold-band release!" if precision else "Try releasing in the gold band",1.5)
	_combo_for = 0.0
	_combo_mask=0
	_combo_count=0
	_last_return_side=-1
	_ball_score_start=points
	_lane_inside.fill(false)
	_target_inside.fill(false)
	_in_play = true
	_ball_age = 0.0
	_motion_anchor = _ball
	_motion_sample = 0.0
	_still_for = 0.0
	_upper_time = 0.0
	_last_bumper = -1
	_repeated_bumper = 0
	_hit_delay = 0.0
	_save_used = saved
	if not _circuit or saved:
		_note = ""
		_note_for = 0.0

func _side_key(code: int) -> int:
	if code in [KEY_LEFT, KEY_A]:
		return 0
	if code in [KEY_RIGHT, KEY_D]:
		return 1
	return -1

func _mode_rect() -> Rect2:
	var u := _ui_scale()
	return Rect2(Vector2(size.x - 150*u - 12*u, 9*u), Vector2(150,34)*u)

func _pause_rect() -> Rect2:
	var u := _ui_scale()
	return Rect2(Vector2(size.x - 150*u - 12*u, 48*u), Vector2(150,29)*u) if _wide() else Rect2(Vector2(size.x-76*u-12*u,48*u),Vector2(76,29)*u)

func _toggle_pause() -> void:
	if not _over and _in_play:
		_paused = not _paused
		_clear_holds()

func _toggle_mode() -> void:
	if _over or not _in_play or _paused:
		# A second deliberate press is required before abandoning a live
		# Classic round, including between balls. Completed best is retained.
		if not _circuit and not _over and points>0 and _mode_confirm_for<=0:
			_mode_confirm_for=3.0
			_message("Press Circuit again to leave this round.",3.0)
			return
		_charging=false
		_charge_touch=-1
		_mode_confirm_for=0.0
		# Circuit progress since the last drained ball is not silently discarded.
		if _circuit and _stage == _unlocked and not _stage_cleared:
			_saved_progress = _progress.duplicate()
			_save_checkpoint("Circuit: %s" % _stage_title)
		if _circuit:
			_open_classic()
		else:
			_open_circuit()

func _primary_action() -> void:
	if _over:
		if Time.get_ticks_msec() - _over_at <= 650:
			return
		if _circuit and _stage_cleared:
			_advance_stage()
		else:
			_begin()
	elif _paused:
		_toggle_pause()
	elif not _in_play:
		_serve(int(_keys.values().has(1)) - int(_keys.values().has(0)))

func _touch_release(index: int) -> void:
	_touches.erase(index)
	if _charging and _charge_touch == index:
		_charge_release()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			_touch_release(event.index)
			return
		if _mode_rect().has_point(event.position):
			_toggle_mode()
			return
		if _pause_rect().has_point(event.position):
			_toggle_pause()
			return
		if _over or _paused:
			if _replay_rect().has_point(event.position):
				_primary_action()
			return
		if not _in_play:
			var at: float = (event.position.x - size.x * 0.5) / maxf(1.0, TABLE.x * _fit())
			var aim := -1 if at < -0.14 else (1 if at > 0.14 else 0)
			if _circuit:
				_charge_start(aim,event.index)
			else:
				_serve(aim)
		else:
			_touches[event.index] = 0 if event.position.x < size.x * 0.5 else 1
	elif event is InputEventKey:
		var code: int = event.keycode if event.keycode != 0 else event.physical_keycode
		if not event.pressed:
			_keys.erase(code)
			if code == KEY_SPACE and _charging and _charge_touch == -1:
				_charge_release()
			return
		if event.echo:
			return
		if code == KEY_C:
			_toggle_mode()
			return
		if code in [KEY_ESCAPE, KEY_P]:
			_toggle_pause()
			return
		if _over or _paused:
			if code in [KEY_SPACE,KEY_ENTER]:
				_primary_action()
			return
		if _side_key(code) != -1:
			_keys[code] = _side_key(code)
		if code == KEY_SPACE and not _in_play:
			if _circuit:
				_charge_start(int(_keys.values().has(1))-int(_keys.values().has(0)))
			else:
				_primary_action()

## Resolve each collision from actual line geometry, including exact contacts.
func _strike(from: Vector2, to: Vector2, bounce: float, carry: Vector2) -> bool:
	var span := to - from
	var near := from + span * clampf((_ball - from).dot(span) / span.length_squared(), 0.0, 1.0)
	var gap := _ball - near
	var apart := gap.length()
	if apart >= RADIUS:
		return false
	var out := gap / apart if apart > 0.0001 else Vector2(-span.y, span.x).normalized()
	if apart <= 0.0001 and (_speed - carry).dot(out) > 0.0:
		out = -out
	_ball = near + out * RADIUS
	var against := _speed - carry
	var into := against.dot(out)
	if into < 0.0:
		_speed = against - out * into * (1.0 + bounce) + carry
	return true

func _score_at(value: int, at: Vector2) -> void:
	points += value
	_record_progress("score",value)
	if _circuit:
		_progress.round_best=maxi(int(_progress.round_best),points)
		_progress.ball_best=maxi(int(_progress.ball_best),points-_ball_score_start)
	_popup = at
	_popup_value = value
	_popup_for = 0.65

func _relieve_stuck_ball() -> void:
	# A bounded fallback to normal play, never another scoring collision.
	_ball = Vector2(clampf(_ball.x, 110.0, 310.0), 375.0) if _ball.y < 370.0 else Vector2(210,465)
	_speed = Vector2((210.0 - _ball.x) * 0.8, 220.0)
	_upper_time = 0.0
	_last_bumper = -1
	_repeated_bumper = 0
	_motion_sample = 0.0
	_still_for = 0.0
	_motion_anchor = _ball
	_message("Ball returned to the playfield")

func _process(delta: float) -> void:
	if _skin:
		_skin.position = _origin()
		_skin.scale = Vector2(_fit(), _fit())
	queue_redraw()
	for i in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - delta)
	_note_for = maxf(0.0, _note_for - delta)
	_mode_confirm_for = maxf(0.0,_mode_confirm_for-delta)
	_save_status_for = maxf(0.0, _save_status_for - delta)
	_popup_for = maxf(0.0, _popup_for - delta)
	if _over or _paused or delta <= 0.0:
		return
	if _charging:
		_charge_time += minf(delta,0.05)
	_held[0] = _touches.values().has(0) or _keys.values().has(0)
	_held[1] = _touches.values().has(1) or _keys.values().has(1)
	var swing := float(Variations.rule("flipper.speed", 20.0))
	var step := minf(delta, 0.05) / STEPS
	var tilt := float(Variations.rule("table.tilt", 950.0))
	var bumpers: Array = _profile_bumpers
	var lights: Array = _profile_lights
	for i in STEPS:
		var spin := [0.0, 0.0]
		for side in 2:
			var want: float = RAISED if _held[side] else REST
			var before: float = _turn[side]
			_turn[side] = move_toward(before, want, swing * step)
			spin[side] = (_turn[side] - before) / step
		if not _in_play:
			continue
		_ball_age += step
		_combo_for = maxf(0.0,_combo_for-step)
		if _combo_for<=0:
			_combo_mask=0
			_combo_count=0
		_return_for = maxf(0.0,_return_for-step)
		if _ball_age > 1.0:
			_skill_open = false
		_hit_delay = maxf(0.0, _hit_delay - step)
		_upper_time = _upper_time + step if _ball.y < 370.0 else 0.0
		if _ball.y > 370.0:
			_repeated_bumper = 0
		_speed.y += tilt * step
		_speed = _speed.limit_length(1500.0)
		_ball += _speed * step
		_motion_sample += step
		if _motion_sample >= 0.6:
			_still_for = _still_for + _motion_sample if _ball.distance_to(_motion_anchor) < 22.0 else 0.0
			_motion_anchor = _ball
			_motion_sample = 0.0
		for rail in _profile_rails:
			_strike(Vector2(rail[0], rail[1]), Vector2(rail[2], rail[3]), 0.45, Vector2.ZERO)
		if _ball.y >= 597.0:
			var lower_x := clampf(_ball.x, 49.0, 371.0)
			if not is_equal_approx(lower_x,_ball.x):
				_ball.x = lower_x
				_speed.x *= -0.45
		for side in 2:
			var pivot := _pivot(side)
			var arm: Vector2 = _ball - pivot
			var turning: float = spin[side] if side == 0 else -spin[side]
			var carry := Vector2(-arm.y, arm.x) * turning
			var before_y := _speed.y
			if _strike(pivot, pivot + _along(side) * FLIPPER, 0.35, carry):
				if _held[side] and absf(turning)>5.0 and before_y>-50.0 and _return_for<=0.0:
					# A moving paddle gives a deliberate, energetic return. A
					# ball cradled by a stationary paddle is not a scored return.
					var reach := clampf(arm.length()/FLIPPER,0.3,1.0)
					_speed.y = minf(_speed.y,-(520.0+490.0*reach))
					_speed.x += (150.0 if side==0 else -150.0)*reach
					_record_progress("returns")
					_record_progress("left_returns" if side == 0 else "right_returns")
					# Mastery credits require a deliberately selected flipper, not
					# simultaneously flapping both paddles.
					if not _held[1-side]:
						_rally_open = true
						_rally_lane_open = true
						_rally_gate_open = true
						if _last_return_side != -1 and _last_return_side != side:
							_record_progress("alternates")
						_last_return_side = side
					_return_for = 0.5
					_message("Flipper return!",1.3)
		for b in bumpers.size():
			var bumper: Array = bumpers[b]
			var middle := Vector2(float(bumper[0]), float(bumper[1]))
			var reach := float(bumper[2]) + RADIUS
			if _ball.distance_to(middle) < reach:
				var out := (_ball - middle).normalized()
				if out.is_zero_approx():
					out = Vector2.DOWN
				_ball = middle + out * reach
				# A little variation prevents a stable rail/bumper orbit.
				_speed = out.rotated(_rng.randf_range(-0.24, 0.24)) * float(Variations.rule("bumper.kick", 520.0))
				if _hit_delay <= 0.0:
					_repeated_bumper = _repeated_bumper + 1 if _last_bumper == b else 1
					_last_bumper = b
					_hit_delay = 0.13
					_score_at(int(Variations.rule("bumper.points", 100)), middle)
					_mark_unique("bumper",b)
					if _rally_open:
						_record_progress("rallies")
						_rally_open=false
						_message("Skill rally!",1.3)
					if _combo_for > 0.0:
						_record_progress("combo")
						_score_at(75,middle)
						_message("BUMPER COMBO +75",1.6)
					_combo_count += 1
					_combo_mask |= 1<<b
					if _circuit:
						_progress.streak=maxi(int(_progress.streak),_combo_count)
						if _combo_mask & 7 == 7:
							_record_progress("chains")
							_score_at(200,middle)
							_message("THREE-BUMPER CHAIN +200",1.6)
							_combo_mask=0
					_combo_for = 2.1 if _circuit else 1.7
					_flash[b] = 0.18
					Variations.emit_event("bumper.hit", {"points": points})
		if (_still_for > 4.0 and (_ball.y < 500.0 or not (_held[0] or _held[1]))) or _upper_time > 12.0 or (_ball.y < 500.0 and (_ball.x < 12.0 or _ball.x > 408.0 or _ball.y < 0.0)):
			_relieve_stuck_ball()
		for i_target in _targets.size():
			var pos := Vector2(_targets[i_target][0],_targets[i_target][1])
			var near_target := _ball.distance_to(pos) < RADIUS+13.0
			if near_target and not _target_inside[i_target]:
				_route_target(i_target,pos)
			_target_inside[i_target]=near_target
		for light in lights.size():
			var at := Vector2(float(lights[light][0]), float(lights[light][1]))
			var near_lane := _ball.distance_to(at)<RADIUS+12.0
			if near_lane and not _lane_inside[light]:
				_route_lane(light)
				if _rally_lane_open:
					_record_progress("rally_lanes")
					_rally_lane_open=false
				if _skill_open and light==_aim_lane:
					_mark_unique("skill",light)
					_score_at(100,at)
					_message("SKILL SHOT +100",1.3)
				_skill_open=false
				if not _lit[light]:
					_lit[light]=true
					_score_at(50,at)
					if not _lit.has(false):
						_lit.fill(false)
						var bonus := int(Variations.rule("lights.bonus",1000))
						_score_at(bonus,at)
						_record_progress("jackpots")
						_message("JACKPOT! +%d"%bonus)
						Variations.emit_event("lights.completed",{"points":points})
			_lane_inside[light]=near_lane
		if _circuit and Circuit.complete(_stage,_progress):
			_complete_stage()
			break
		if _ball.y > TABLE.y + 30.0:
			if _ball_age < (6.0 if _circuit else 4.5) and not _save_used:
				_serve(0, true)
				_message("Ball saved! Try again")
				break
			_in_play = false
			balls_left -= 1
			_clear_holds()
			_finish_ball()
			Variations.emit_event("ball.drained", {"left": balls_left})
			if balls_left <= 0:
				_over = true
				_over_at = Time.get_ticks_msec()
				Variations.emit_event("game.ended", {"points": points})
			_note = ""
			_note_for = 0.0
			break

func _replay_rect() -> Rect2:
	var u := _ui_scale()
	return Rect2(size * Vector2(0.5, 0.56) - Vector2(160, 30) * u, Vector2(320, 62) * u)

func _label(at: Vector2, message: String, px: int, tint: Color, width: float = -1.0) -> void:
	draw_string(ThemeDB.fallback_font, at, message, HORIZONTAL_ALIGNMENT_LEFT, width, maxi(1, int(px * _ui_scale())), tint)

func _draw_table() -> void:
	draw_set_transform(_origin(), 0.0, Vector2(_fit(), _fit()))
	if not _skin:
		draw_colored_polygon(PackedVector2Array(SHAPE), _tint.table)
		# Subtle brass inlay: these marks are decorative, below the targets.
		var border := PackedVector2Array([Vector2(55,118),Vector2(117,45),Vector2(303,45),Vector2(365,118),Vector2(365,516),Vector2(290,610),Vector2(290,702),Vector2(130,702),Vector2(130,610),Vector2(55,516),Vector2(55,118)])
		draw_polyline(border,_tint.rail.darkened(0.57),2.0,true)
		var stem := Color("c59754").darkened(0.48)
		draw_arc(Vector2(210,445),88,0.0,TAU,64,_tint.rail.darkened(0.65),1.5,true)
		draw_arc(Vector2(210,445),78,0.0,TAU,64,_tint.rail.darkened(0.72),1,true)
		for side in [-1,1]:
			draw_line(Vector2(210,550),Vector2(210+side*75,360),stem,2,true)
			for row in 5:
				var at := Vector2(210+side*(16+row*12),522-row*34)
				var direction := Vector2(float(side),-0.35).normalized()
				var leaf := PackedVector2Array([at,at+direction*15+Vector2(0,-6),at+direction*28,at+direction*10+Vector2(0,7)])
				draw_colored_polygon(leaf,stem.darkened(0.19))
		for corner in [Vector2(63,135),Vector2(357,135),Vector2(63,505),Vector2(357,505),Vector2(120,48),Vector2(300,48)]:
			draw_circle(corner,4,stem)
			draw_line(corner-Vector2(2,0),corner+Vector2(2,0),_tint.table,1)

	for rail in _profile_rails:
		var a := Vector2(rail[0], rail[1])
		var b := Vector2(rail[2], rail[3])
		draw_line(a + Vector2(0,3), b + Vector2(0,3), _tint.rail.darkened(0.6), 10.0, true)
		draw_line(a, b, _tint.rail, 5.0, true)
		draw_line(a - Vector2(0,1), b - Vector2(0,1), _tint.rail.lightened(0.35), 1.4, true)
	# The visible outer gutter contains balls until they reach the drain.
	for x in [40.0,380.0]:
		draw_line(Vector2(x,597),Vector2(x,720),_tint.rail.darkened(0.45),3,true)
	var lights: Array = _profile_lights
	for light in lights.size():
		var at := Vector2(float(lights[light][0]), float(lights[light][1]))
		draw_circle(at, 12, _tint.rail.darkened(0.65))
		draw_circle(at, 8, _tint.lit if _lit[light] else _tint.rail.darkened(0.35))
		if _has_goal("sequences") and light==_next_lane():
			draw_arc(at,17,0.0,TAU,24,_tint.flipper,3,true)
			draw_string(ThemeDB.fallback_font,at+Vector2(-7,-20),"NEXT",HORIZONTAL_ALIGNMENT_LEFT,-1,13,_tint.flipper)
		if _lit[light]:
			draw_line(at + Vector2(-4,0), at + Vector2(-1,4), _tint.back, 2)
			draw_line(at + Vector2(-1,4), at + Vector2(5,-4), _tint.back, 2)
	var bumpers: Array = _profile_bumpers
	for i in bumpers.size():
		var bumper: Array = bumpers[i]
		var at := Vector2(float(bumper[0]), float(bumper[1]))
		var r := float(bumper[2])
		var body: Color = _tint.bumper.lightened(0.4) if _flash[i] > 0.0 else _tint.bumper
		draw_circle(at + Vector2(0,4), r + 3, _tint.back)
		draw_circle(at, r + 1, _tint.rail.darkened(0.3))
		draw_circle(at, r - 2, body)
		draw_arc(at, r * 0.60, 0.0, TAU, 24, _tint.rail.lightened(0.25), 2.0, true)
		draw_arc(at, r - 4, PI, TAU, 16, body.lightened(0.5), 1.7, true)
	for target in _targets.size():
		var pos := Vector2(_targets[target][0], _targets[target][1])
		var collected := (int(_progress.target_mask) & (1 << target)) != 0
		draw_rect(Rect2(pos-Vector2(12,12),Vector2(24,24)), _tint.back if collected else _tint.flipper)
		draw_rect(Rect2(pos-Vector2(12,12),Vector2(24,24)), _tint.rail, false, 2.0)
		if _has_goal("banks") and target==_next_target():
			draw_rect(Rect2(pos-Vector2(18,18),Vector2(36,36)),_tint.lit,false,3.0)
			draw_string(ThemeDB.fallback_font,pos+Vector2(-8,-22),"NEXT",HORIZONTAL_ALIGNMENT_LEFT,-1,13,_tint.lit)
		draw_string(ThemeDB.fallback_font,pos+Vector2(-5,5),"✓" if collected else str(target+1),HORIZONTAL_ALIGNMENT_LEFT,-1,15,_tint.lit if collected else _tint.back)
	for side in 2:
		var a := _pivot(side)
		var b := a + _along(side) * FLIPPER
		draw_line(a + Vector2(0,3), b + Vector2(0,3), _tint.flipper.darkened(0.62), 15.0, true)
		draw_line(a, b, _tint.flipper, 12.0, true)
		draw_circle(a, 8.0, _tint.flipper)
		draw_circle(a, 3.5, _tint.rail)
	if _in_play:
		draw_circle(_ball + Vector2(2, 4), RADIUS + 1, Color(0, 0, 0, 0.45))
		draw_circle(_ball, RADIUS, _tint.ball)
		draw_circle(_ball + Vector2(-3,-3), 3.0, Color.WHITE)
	if _popup_for > 0.0:
		draw_string(ThemeDB.fallback_font, _popup + Vector2(-10, -34 - 12*(0.65-_popup_for)), "+%d" % _popup_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, _tint.lit)
	draw_set_transform(Vector2.ZERO)

func _button(rect: Rect2, text: String, enabled := true) -> void:
	var u := _ui_scale()
	var fill: Color = _tint.rail.darkened(0.40 if enabled else 0.75)
	draw_rect(rect,fill)
	draw_rect(rect,_tint.rail if enabled else _tint.rail.darkened(0.55),false,maxf(1.0,u))
	_label(rect.position+Vector2(9,23)*u,text,14 if text.length()<18 else 12,_tint.ink if enabled else _tint.ink.darkened(0.4),rect.size.x-14*u)

func _wrapped_label(at: Vector2, message: String, px: int, tint: Color, width: float, line_height: float) -> void:
	var font := ThemeDB.fallback_font
	var sz := maxi(1,int(px*_ui_scale()))
	var line := ""
	var y := at.y
	for word in message.split(" ",false):
		var test := line+" "+word if not line.is_empty() else word
		if not line.is_empty() and font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x > width:
			draw_string(font,Vector2(at.x,y),line,HORIZONTAL_ALIGNMENT_LEFT,width,sz,tint)
			y += line_height
			line = word
		else:
			line = test
	draw_string(font,Vector2(at.x,y),line,HORIZONTAL_ALIGNMENT_LEFT,width,sz,tint)

func _goal_text(goal: Array) -> String:
	return "%s  %d/%d" % [Circuit.STAT_NAMES[goal[0]],mini(int(_progress.get(goal[0],0)),int(goal[1])),int(goal[1])]

func _draw() -> void:
	if _tint.is_empty():
		return
	_draw_table()
	var u := _ui_scale()
	var ink: Color = _tint.ink
	var accent: Color = _tint.lit
	var title := "Night Garden" if _night_theme else "Brass Orchard"
	var mode_text := "Classic [C]" if _circuit else ("Replay cup [C]" if _unlocked >= Circuit.STAGES.size() else "Circuit %d/%d [C]" % [_unlocked+1,Circuit.STAGES.size()])
	_button(_mode_rect(),mode_text, _over or not _in_play or _paused)
	_button(_pause_rect(), "Resume" if _paused else ("Pause [P]" if _wide() else "Pause"),_in_play and not _over)
	if _wide():
		var left := 16*u
		var panel_end := minf(size.x/2-TABLE.x*_fit()/2-10*u, size.x/2-160*u)
		var panel := maxf(60*u,panel_end-left)
		_label(Vector2(left,43*u),title,24,accent,panel)
		_label(Vector2(left,82*u),"SCORE",14,ink)
		_label(Vector2(left,119*u),str(points),34,ink,panel)
		_label(Vector2(left,150*u),"Balls left   %d" % balls_left,19,ink)
		_label(Vector2(left,178*u),"Lanes lit   %d / %d" % [_lit.count(true),_lit.size()],17,accent)
		_label(Vector2(left,206*u),"Best  %d" % (_cup_best if _circuit else _best),17,ink)
		_label(Vector2(left,size.y-80*u),"Hold left / right to flip",16,ink,panel)
		_label(Vector2(left,size.y-56*u),"Arrow keys or A / D",14,ink,panel)
		_label(Vector2(left,size.y-32*u),"Hold / release to serve" if _circuit else "Tap / Space to serve",14,accent,panel)
		if _note_for > 0.0:
			_wrapped_label(Vector2(left,244*u),_note,15,accent,panel,19*u)
		if _save_status_for > 0.0:
			_wrapped_label(Vector2(left,296*u),_save_status,12,ink,panel,17*u)
		var right := maxf(size.x/2 + TABLE.x*_fit()/2+12*u,size.x/2+160*u)
		var width := size.x-right-12*u
		_label(Vector2(right,102*u),"CIRCUIT  %d/%d" % [_stage+1,Circuit.STAGES.size()] if _circuit else "CLASSIC TABLE",17,accent,width)
		_wrapped_label(Vector2(right,130*u),_stage_title if _circuit else "Light every lane for a jackpot.",19,ink,width,22*u)
		if _circuit:
			for i in _stage_goals.size():
				var goal: Array = _stage_goals[i]
				_wrapped_label(Vector2(right,(183+31*i)*u),_goal_text(goal),15,accent if int(_progress.get(goal[0],0))>=int(goal[1]) else ink,width,16*u)
			_wrapped_label(Vector2(right,332*u),_stage_hint,14,ink,width,18*u)
		else:
			_wrapped_label(Vector2(right,194*u),"Try the full orchard circuit for new goals, table layouts and a tournament cup.",16,ink,width,21*u)
	else:
		_label(Vector2(12*u,29*u),title,21,accent,size.x-175*u)
		_label(Vector2(12*u,58*u),"Score %d" % points,22,ink)
		_label(Vector2(size.x*0.53,60*u),"Balls %d" % balls_left,16,ink,size.x*0.47-92*u)
		_label(Vector2(12*u,82*u),"%d/%d lanes" % [_lit.count(true),_lit.size()],16,accent)
		_label(Vector2(size.x*0.45,82*u),"Best %d" % (_cup_best if _circuit else _best),16,ink)
		if _circuit:
			_label(Vector2(12*u,104*u),"%d/%d  %s" % [_stage+1,Circuit.STAGES.size(),_stage_title],17,accent,size.x-24*u)
			for i in _stage_goals.size():
				var goal: Array = _stage_goals[i]
				_label(Vector2(12*u + size.x*0.5*(i%2),(124+18*floori(float(i)/2.0))*u),_goal_text(goal),13,accent if int(_progress.get(goal[0],0))>=int(goal[1]) else ink,size.x*0.5-18*u)
		else:
			_label(Vector2(12*u,104*u),"Light all lanes for jackpot",15,accent)
			_label(Vector2(12*u,126*u),"Try Circuit for new goals and tables",15,ink)
		_label(Vector2(12*u,size.y-35*u),_note if _note_for>0 else (_save_status if _save_status_for>0 else "Hold sides: flip • ← → / A D"),14,accent if _note_for>0 else ink,size.x-24*u)
		_label(Vector2(12*u,size.y-12*u),"Hold / release: serve" if _circuit else "Tap / Space: serve",14,accent,size.x-24*u)
	if not _in_play and not _over:
		var card := Rect2(size * Vector2(0.5,0.51)-Vector2(150,79 if _circuit else 62)*u,Vector2(300,158 if _circuit else 124)*u)
		draw_rect(card,Color(0.07,0.06,0.12,0.92))
		draw_rect(card,accent,false,2*u)
		_label(card.position+Vector2(15,25)*u,"HOLD TO AIM, RELEASE" if _circuit else "TAP OR SPACE TO SERVE",18,accent)
		_label(card.position+Vector2(15,50)*u,"Aim left, middle or right",15,ink)
		if _circuit and _charging:
			var meter := Rect2(card.position+Vector2(15,65)*u,Vector2(270,14)*u)
			draw_rect(meter,_tint.rail.darkened(0.75))
			draw_rect(Rect2(meter.position+Vector2(meter.size.x*0.60,0),Vector2(meter.size.x*0.28,meter.size.y)),Color("e8bd71"))
			draw_line(meter.position+Vector2(meter.size.x*_charge_value(),0),meter.position+Vector2(meter.size.x*_charge_value(),meter.size.y),Color.WHITE,3*u)
			_label(card.position+Vector2(15,102)*u,"Release in the gold band",15,ink)
		else:
			_wrapped_label(card.position+Vector2(15,74)*u,_stage_hint if _circuit else "Hold the left or right side to swing that flipper. A lost quick serve is saved once.",14,ink,270*u,17*u)
	if _over or _paused:
		var box := Rect2(size*Vector2(0.5,0.48)-Vector2(160,106)*u,Vector2(320,212)*u)
		draw_rect(box,Color(0.075,0.06,0.12,0.97))
		draw_rect(box,accent,false,2*u)
		var heading := "PAUSED" if _paused else ("CUP WON!" if _stage_cleared and _stage==Circuit.STAGES.size()-1 else ("STAGE CLEARED!" if _stage_cleared else ("ROUND FINISHED" if _circuit else "GAME OVER")))
		_label(box.position+Vector2(20,34)*u,heading,22,accent,304*u)
		_label(box.position+Vector2(20,66)*u,"Score  %d" % points,22,ink)
		if _circuit and not _stage_cleared:
			_label(box.position+Vector2(20,91)*u,"Stage progress carries; best is per round.",13,ink,304*u)
		var button := _replay_rect()
		draw_rect(button,_tint.rail.darkened(0.23))
		var action := "Resume" if _paused else ("Back to classic" if _stage_cleared and _stage==Circuit.STAGES.size()-1 else ("Next stage" if _stage_cleared else ("Continue stage" if _circuit else "Play again")))
		_label(button.position+Vector2(15,36)*u,action+"  •  Space / tap",18,ink,button.size.x-20*u)
