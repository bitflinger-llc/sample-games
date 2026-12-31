extends Control
## The den uses ordinary input and a safe per-layer save part. Classic keeps
## the original short day; Journey links eight separate, varied chapters.
const Journey := preload("journey.gd")
const Club := preload("club.gd")
const VERSION := 1
const JOURNEY_SECONDS := 330.0
const NEED_LABEL := {"food":"Food", "clean":"Clean", "fun":"Fun", "rest":"Rest"}
const CARE_DETAIL := {"Feed":"Food up • a little mess", "Wash":"Clean up • costs a little fun", "Play":"Fun up • uses energy", "Nap":"Rest up • slow need decay"}
var _levels := {}
var _asked := {}
var _doing := ""
var _doing_left := 0.0
var _left := 0.0
var _sum := 0.0
var _seen := 0.0
var _time := 0.0
var _over := false
var _over_at := 0
var _tint := {}
# The den's own violets, from the look every Bitflinger demo shares.
const WALL := Color("241c45")
const PANEL := Color("2a2150")
const EDGE := Color("7b4fe0")
var _mode := "menu"
var _replay_day := -1
var _paused := false
var _locks := {}
var _save_blocked := false
var _save_status := ""
var _toast := ""
var _toast_left := 0.0
var _counts := {}
var _skill := 0
var _activity := {}
var _activity_index := 0
var _activity_left := 0.0
var _activity_success := false
var _activity_hint := false
var _activity_misses := 0
var _activity_hits: Array[int] = []
var _activity_cooldown := 0.0
var _activity_quality := 0
var _preference := -1
var _workshop := {}
var _work_index := 0
var _work_selected: Array[int] = []
var _work_cell := 0
var _work_elapsed := 0.0
var _work_notice := ""
var _work_done := false
var _rug := 0
var _confirm_fresh := false
var _care_total := 0.0
var _pet_name := ""
var _journal := {"version":VERSION, "day":0, "album":[], "decor":[], "club":[], "complete":false, "classic_best":0, "rug":0, "snapshot":{}}
var _club := Club.new()
var _buttons: Array[Dictionary] = []
var _last_auto := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_load(Variations.loaded("burrowmate"))
	Variations.event.connect(_on_event)
	Variations.saved.connect(_on_saved)
	_begin(false)
	_mode = "menu"

func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"den.modal":
			var owner := str(payload.get("owner", "overlay"))
			if bool(payload.get("open", false)):
				_locks[owner] = true
			else:
				_locks.erase(owner)
		"den.save.blocked":
			_save_blocked = true
			_save_status = "Older game • saving disabled"
		"den.checkpoint":
			_checkpoint(str(payload.get("label", "Burrowmate")))
		"pet.named", "pet.name.present":
			_pet_name = str(payload.get("name", "")).strip_edges().left(40)

func _on_saved(_label: String) -> void:
	_save_status = "Checkpoint kept"

func _load(raw: Variant) -> void:
	if raw == null:
		return
	if not raw is Dictionary:
		return
	if _integer(raw.get("version"), 0, 0, 1000000) > VERSION:
		_save_blocked = true
		_save_status = "Newer game save • saving disabled"
		return
	if _integer(raw.get("version"), 0, 0, 1000000) != VERSION:
		return
	_journal.day = _integer(raw.get("day"), 0, 0, Journey.DAYS.size()-1)
	_journal.complete = raw.get("complete", false) == true
	_journal.classic_best = _integer(raw.get("classic_best"), 0, 0, 100)
	_journal.rug = _integer(raw.get("rug"),0,0,2)
	_rug = _journal.rug
	var album: Variant = raw.get("album", [])
	if album is Array:
		for i in mini(album.size(), Journey.DAYS.size()):
			if album[i] is Dictionary:
				_journal.album.append({"score":_integer(album[i].get("score"),0,0,100),"skills":_integer(album[i].get("skills"),0,0,200),"goals":album[i].get("goals",false)==true,"rating":_integer(album[i].get("rating"),0,0,3),"workshop":album[i].get("workshop",false)==true,"preference":_integer(album[i].get("preference"),-1,-1,2)})
	var decor: Variant = raw.get("decor", [])
	if decor is Array:
		for item in decor:
			var id := _integer(item,-1,-1,Journey.DAYS.size()-1)
			if id >= 0 and id < Journey.DAYS.size() and not _journal.decor.has(id):
				_journal.decor.append(id)
	var book: Variant = raw.get("club", [])
	if book is Array:
		for i in mini(book.size(),Journey.DAYS.size()):
			_journal.club.append(_integer(book[i],0,0,5))
	_journal.complete = _journal.complete and _journal.album.size()==Journey.DAYS.size()
	_journal.day = mini(_journal.day, _journal.album.size())
	var snapshot: Variant = raw.get("snapshot", {})
	if snapshot is Dictionary and not _journal.complete:
		_journal.snapshot = snapshot.duplicate(true)

func save_data() -> Variant:
	# When a newer save is loaded, return it unchanged even if another layer
	# requests a write. The entire game normally disables writes as well.
	if _save_blocked and Variations.loaded("burrowmate") != null:
		return Variations.loaded("burrowmate")
	return _journal.duplicate(true)

func _number(raw: Variant, fallback: float, low: float, high: float) -> float:
	if not (raw is float or raw is int) or not is_finite(float(raw)):
		return fallback
	return clampf(float(raw), low, high)

func _integer(raw: Variant, fallback: int, low: int, high: int) -> int:
	return int(_number(raw,float(fallback),float(low),float(high)))

func _begin(journey: bool) -> void:
	_levels.clear()
	_asked.clear()
	_counts.clear()
	var needs: Dictionary = Variations.rule("needs")
	for need in needs:
		_levels[need] = 0.7
	_doing = ""
	_doing_left = 0.0
	_activity.clear()
	_activity_index = 0
	_activity_left = 0.0
	_activity_success = false
	_activity_hint = false
	_activity_misses = 0
	_activity_hits.clear()
	_activity_cooldown = 0
	_activity_quality = 0
	_preference = -1
	_workshop.clear()
	_work_done = false
	_work_index = 0
	_work_selected.clear()
	_work_cell = 0
	_work_elapsed = 0.0
	_work_notice = ""
	_rug = int(_journal.rug)
	_care_total = 0.0
	_sum = 0.0
	_seen = 0.0
	_skill = 0
	_over = false
	_paused = false
	_last_auto = 0.0
	_left = JOURNEY_SECONDS if journey else float(Variations.rule("day.seconds", 150.0))

func _snapshot() -> Dictionary:
	return {"day": _day(), "left": maxf(_left, 0.0), "levels": _levels.duplicate(), "sum": _sum, "seen": _seen,
		"counts": _counts.duplicate(), "skill": _skill, "over": _over, "doing": _doing, "doing_left": _doing_left, "care_total": _care_total,
		"activity": _activity.duplicate(true), "activity_index": _activity_index, "activity_left": _activity_left, "activity_success":_activity_success,"activity_misses":_activity_misses,"activity_hits":_activity_hits.duplicate(),"activity_cooldown":_activity_cooldown,
		"activity_quality":_activity_quality,"preference":_preference,"work_done":_work_done,"rug":_rug}

func _restore(data: Dictionary) -> void:
	if _integer(data.get("day"),-1,-1,7) != _day():
		return
	_left = _number(data.get("left"), JOURNEY_SECONDS, 0, JOURNEY_SECONDS)
	var levels: Variant = data.get("levels", {})
	if levels is Dictionary:
		for need in _levels:
			_levels[need] = _number(levels.get(need), 0.7, 0.0, 1.0)
	_seen = _number(data.get("seen"), 0, 0, JOURNEY_SECONDS + 1)
	_sum = _number(data.get("sum"), 0, 0, _seen)
	_skill = _integer(data.get("skill"),0,0,200)
	_activity_quality = _integer(data.get("activity_quality"),0,0,600)
	_preference = _integer(data.get("preference"),-1,-1,2)
	_work_done = data.get("work_done",false)==true
	_rug = _integer(data.get("rug"),int(_journal.rug),0,2)
	var counts: Variant = data.get("counts", {})
	var care: Dictionary = Variations.rule("care")
	if counts is Dictionary:
		for name in care:
			_counts[name] = _integer(counts.get(name),0,0,200)
	_over = data.get("over",false)==true or _left <= 0
	if _over:
		_left = 0
		_over_at = Time.get_ticks_msec()
		return
	# Restore only care types in the current rules; an interrupted activity
	# simply finishes care, rather than trusting an arbitrary saved prompt.
	_doing = str(data.get("doing", ""))
	if care.has(_doing):
		_care_total = maxf(0.1, float(care[_doing].get("seconds", 2.0)))
		_doing_left = _number(data.get("doing_left"), 0.0, 0.0, _care_total)
		if _doing_left <= 0:
			_doing = ""
		else:
			# Reconstruct the activity from today's trusted rule/goal, rather
			# than execute arbitrary option text or saved sequence data.
			var saved_activity: Variant = data.get("activity", {})
			var restored := Journey.activity(_doing,_day(),int(_counts.get(_doing,0)))
			if saved_activity is Dictionary and saved_activity.get("kind","") == restored.get("kind","") and not restored.is_empty():
				_activity = restored
				_activity_index = _integer(data.get("activity_index"),0,0,restored.sequence.size()-1)
				_activity_left = _number(data.get("activity_left"),18,0,18)
				_activity_misses = _integer(data.get("activity_misses"),0,0,3)
				_activity_cooldown = _number(data.get("activity_cooldown"),0,0,1)
				var hits: Variant = data.get("activity_hits",[])
				if hits is Array:
					for hit in hits:
						var h := _integer(hit,-1,-1,8)
						if restored.sequence.has(h) and not _activity_hits.has(h):
							_activity_hits.append(h)
				if _activity_left <= 0:
					_activity.clear()
			_activity_success = data.get("activity_success",false)==true
	else:
		_doing = ""

func _day() -> int:
	return _replay_day if _replay_day>=0 else int(_journal.day)

func _start_journey() -> void:
	_replay_day = -1
	_mode = "journey"
	_begin(true)
	if _journal.snapshot is Dictionary and not _journal.snapshot.is_empty():
		_restore(_journal.snapshot)
	elif _journal.complete:
		_mode = "album"
	if _mode == "journey":
		_checkpoint("Burrowmate • Day %d" % (_day()+1))

func _start_classic() -> void:
	_replay_day = -1
	_mode = "classic"
	_begin(false)

func _checkpoint(label: String) -> void:
	if _mode == "journey" and _replay_day<0:
		_journal.snapshot = _snapshot()
	if _save_blocked:
		return
	if Variations.save_slot() == 0:
		_save_status = "Session only • no save slot"
		return
	_save_status = "Checkpoint requested"
	if not Variations.checkpoint(label):
		_save_status = "Could not keep checkpoint"

func _wellbeing() -> float:
	var total := 0.0
	for need in _levels:
		total += float(_levels[need])
	return total / maxf(1.0, _levels.size())

func _lowest() -> String:
	var worst := ""
	for need in _levels:
		if worst == "" or float(_levels[need]) < float(_levels[worst]):
			worst = need
	return worst

func _goal() -> Dictionary:
	return Journey.chapter(_day()).goal

func _goals_done() -> bool:
	var goal := _goal()
	var care: Dictionary = Variations.rule("care")
	for name in goal:
		if care.has(name) and int(_counts.get(name,0)) < int(goal[name]):
			return false
	return _skill >= _skill_goal() and _work_done

func _skill_goal() -> int:
	return 3 + floori(float(_day())/3.0)

func _score() -> int:
	return roundi(100.0 * _sum / maxf(0.01, _seen))

func _say(words: String) -> void:
	_toast = words
	_toast_left = 3.0

func _care(care_name: String) -> void:
	if _doing != "" or not _activity.is_empty():
		_say("One care at a time. %s is underway." % _doing)
		return
	if _over or _paused or not _locks.is_empty():
		return
	var care: Dictionary = Variations.rule("care")
	if not care.has(care_name):
		return
	_doing = care_name
	_care_total = maxf(0.1, float(care[care_name].get("seconds", 2.0)))
	_doing_left = _care_total
	Variations.emit_event("pet.cared", {"care":care_name})
	if _mode == "journey":
		_activity = Journey.activity(care_name, _day(), int(_counts.get(care_name,0)))
		_toast_left=0.0
		_activity_index = 0
		_activity_left = 18.0
		_activity_misses = 0
		_activity_hits.clear()
		_activity_cooldown = 0.0
		_activity_success = false
		_activity_hint = false

func _pick(index: int) -> void:
	if _paused or _over or not _locks.is_empty(): return
	if _activity.is_empty() or _activity_cooldown>0:
		return
	if index<0 or index>=_activity.options.size():
		return
	var kind: String = _activity.kind
	var good := false
	match kind:
		"food":
			# All food is useful, but the actual observed preference gives
			# extra bond. Choose by current needs rather than a printed answer.
			if index==0:
				_levels.food=clampf(float(_levels.food)+0.10,0,1)
			elif index==1:
				_levels.fun=clampf(float(_levels.fun)+0.12,0,1)
				_levels.clean=clampf(float(_levels.clean)-0.07,0,1)
			else:
				_levels.clean=clampf(float(_levels.clean)+0.08,0,1)
			good=index==int(Journey.chapter(_day()).favourite)
			if good:
				_preference=index
			_finish_activity(2 if good else 1, "%s! %s" % [Journey.FRUITS[index],"Happy squeak — a favourite!" if good else "A little nibble, then a smile."])
			return
		"scrub":
			if _activity_hits.has(index): return
			good=_activity.sequence.has(index)
			if good:
				_activity_hits.append(index)
				_activity_index+=1
		"catch":
			good=index==_catch_lane()
			if good: _activity_index+=1
		"rhythm":
			good=_rhythm_ready()
			if good: _activity_index+=1
	_activity_cooldown=0.8 if kind!="scrub" else 0.15
	if not good:
		_activity_misses+=1
		_say("Oops! %d tries left."%maxi(0,3-_activity_misses))
		if _activity_misses>=3:
			_finish_activity(0,"Let's finish care gently. Try again next time.")
	elif _activity_index>=_activity.sequence.size():
		_finish_activity(3 if _activity_misses==0 else 2,"Lovely! A little extra bond.")
	else:
		_say("Nice! %d/%d"%[_activity_index,_activity.sequence.size()])

func _finish_activity(quality: int, words: String) -> void:
	_activity_success=quality>0
	_activity.clear()
	_activity_quality+=quality
	if quality>0: _skill+=1
	_say(words)

func _catch_lane() -> int:
	var elapsed:=18.0-_activity_left
	# Bouncing marker changes lanes smoothly; a short refractory interval
	# prevents blind rapid presses from sweeping the successful window.
	return clampi(floori((sin(elapsed*(2.0+_day()*0.13))*0.5+0.5)*3),0,2)

func _rhythm_ready() -> bool:
	var pos:=fposmod((18.0-_activity_left)*(0.65+0.04*_day()),1.0)
	return pos>0.35 and pos<0.65

func _rating() -> int:
	if not _goals_done(): return 0
	var games:=0
	for key in _counts: games+=int(_counts[key])
	var avg:=float(_activity_quality)/maxi(1,games)
	return 3 if avg>=2.45 and _score()>=55 else (2 if avg>=1.55 else 1)


func _finish() -> void:
	if _over:
		return
	_over = true
	_over_at = Time.get_ticks_msec()
	_doing = ""
	_activity.clear()
	_left = maxf(0.0, _left)
	Variations.emit_event("day.ended", {"wellbeing":_sum/maxf(0.01,_seen)})
	if _mode == "classic":
		_journal.classic_best = maxi(int(_journal.classic_best), _score())
	_checkpoint("Burrowmate • Bedtime")

func _next() -> void:
	if not _over or Time.get_ticks_msec() - _over_at < 300:
		return
	if _mode == "classic":
		_start_classic()
		return
	var i := _day()
	if _replay_day>=0:
		if i<_journal.album.size():
			var old: Dictionary = _journal.album[i]
			old.score = maxi(int(old.score),_score())
			old.skills = maxi(int(old.skills),_skill)
			old.goals = bool(old.goals) or _goals_done()
			old.rating = maxi(int(old.get("rating",0)),_rating())
			old.workshop = bool(old.get("workshop",false)) or _work_done
			if _preference>=0: old.preference=_preference
			if _work_done and i==4: _journal.rug=_rug
			if _goals_done() and not _journal.decor.has(i):
				_journal.decor.append(i)
		_replay_day = -1
		_mode = "album"
		_checkpoint("Burrowmate • Album")
		return
	if _journal.album.size() == i:
		_journal.album.append({"score":_score(),"skills":_skill,"goals":_goals_done(),"rating":_rating(),"workshop":_work_done,"preference":_preference})
		if _work_done and i==4: _journal.rug=_rug
		if _goals_done() and not _journal.decor.has(i):
			_journal.decor.append(i)
	if i >= Journey.DAYS.size()-1:
		_journal.complete = true
		_journal.snapshot = {}
		_mode = "album"
		_checkpoint("Burrowmate • Festival album")
	else:
		_journal.day = i+1
		_begin(true)
		_checkpoint("Burrowmate • Day %d" % (_day()+1))

func _club_progress(day: int) -> int:
	return int(_journal.club[day]) if day<_journal.club.size() else 0

func _club_start(day: int) -> void:
	if day<0 or day>=_journal.album.size():
		return
	_club.start(day, _club_progress(day)%5)
	_mode="club"

func _club_pick(index: int) -> void:
	if _club.done:
		return
	_club.pick(index)
	if _club.done:
		while _journal.club.size()<=_club.day:
			_journal.club.append(0)
		_journal.club[_club.day]=maxi(_club_progress(_club.day), _club.stage+1)
		_checkpoint("Burrowmate • Activity book")

func _choose(action: String) -> void:
	if not _locks.is_empty():
		return
	if action.begins_with("work:"):
		_work_pick(int(action.trim_prefix("work:")))
	elif action.begins_with("club:"):
		_club_start(int(action.trim_prefix("club:")))
	elif action.begins_with("club-pick:"):
		_club_pick(int(action.trim_prefix("club-pick:")))
	elif action.begins_with("replay:"):
		var chapter := int(action.trim_prefix("replay:"))
		if chapter>=0 and chapter<_journal.album.size():
			_replay_day = chapter
			_mode = "journey"
			_begin(true)
	elif action.begins_with("care:"):
		_care(action.trim_prefix("care:"))
	elif action == "hint":
		_activity_hint = true
	elif action.begins_with("pick:"):
		_pick(int(action.trim_prefix("pick:")))
	else:
		match action:
			"journey": _start_journey()
			"fresh": _confirm_fresh=true
			"fresh-cancel": _confirm_fresh=false
			"fresh-confirm":
				_confirm_fresh=false
				_journal.day=0
				_journal.album=[]
				_journal.decor=[]
				_journal.club=[]
				_journal.complete=false
				_journal.snapshot={}
				_journal.rug=0
				_start_journey()
			"workshop": _work_start()
			"work-reset": _work_start()
			"work-back":
				_workshop.clear()
				_mode="journey"
				_checkpoint("Burrowmate • Workshop")
			"classic": _start_classic()
			"album": _mode = "album"
			"club-menu": _mode = "club-menu"
			"club-undo": _club.undo()
			"club-reset": _club.start(_club.day,_club.stage)
			"club-mark": _club.marking_empty=not _club.marking_empty
			"club-next":
				if _club.done:
					if _club.stage<4:
						_club.start(_club.day,_club.stage+1)
					else:
						_mode="club-menu"
			"pause":
				_paused = not _paused
				if _paused:
					_checkpoint("Burrowmate • Pause")
			"menu":
				_checkpoint("Burrowmate • Den")
				_mode = "menu"
				_paused = false
			"next": _next()
			"finish":
				if _mode == "journey" and _goals_done() and _doing == "":
					_finish()

func _unhandled_input(event: InputEvent) -> void:
	if not _locks.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and (_mode == "journey" or _mode == "classic") and not _over:
			_choose("pause")
			return
		if _confirm_fresh:
			if event.keycode==KEY_ESCAPE: _confirm_fresh=false
			return
		if _mode == "workshop":
			if event.keycode==KEY_ESCAPE: _choose("work-back")
			elif event.keycode==KEY_R: _work_start()
			elif _workshop.get("kind","")=="path":
				match event.keycode:
					KEY_LEFT: _work_move(Vector2i(-1,0))
					KEY_RIGHT: _work_move(Vector2i(1,0))
					KEY_UP: _work_move(Vector2i(0,-1))
					KEY_DOWN: _work_move(Vector2i(0,1))
					_: _work_pick(event.keycode-KEY_1)
			else: _work_pick(event.keycode-KEY_1)
			return
		if _mode == "menu":
			if event.keycode == KEY_ENTER:
				_choose("journey")
			elif event.keycode == KEY_C:
				_choose("classic")
			return
		if _mode=="club-menu":
			if event.keycode==KEY_ESCAPE:
				_mode="album"
			return
		if _mode=="club":
			if event.keycode==KEY_ESCAPE:
				_mode="club-menu"
			elif event.keycode==KEY_ENTER and _club.done:
				_choose("club-next")
			elif event.keycode==KEY_R and _club.stage in [2,4]:
				_choose("club-reset")
			elif event.keycode==KEY_M and _club.stage==3:
				_choose("club-mark")
			elif _club.stage==2:
				var col: int = _club.cell%6
				var row: int = floori(float(_club.cell)/6)
				match event.keycode:
					KEY_LEFT:
						if col>0: _club_pick(_club.cell-1)
					KEY_RIGHT:
						if col<5: _club_pick(_club.cell+1)
					KEY_UP:
						if row>0: _club_pick(_club.cell-6)
					KEY_DOWN:
						if row<4: _club_pick(_club.cell+6)
			elif _club.stage==1:
				if event.keycode==KEY_BACKSPACE:
					_choose("club-undo")
				else:
					_club_pick(event.keycode-KEY_1)
			return
		if _mode == "album":
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER:
				_choose("menu")
			return
		if _over:
			if event.keycode == KEY_ENTER:
				_choose("next")
			elif event.keycode == KEY_ESCAPE:
				_choose("menu")
			return
		if _paused:
			return
		if event.keycode==KEY_W and _mode=="journey" and not _work_done:
			_choose("workshop")
			return
		if event.keycode==KEY_F and _mode=="journey" and _goals_done():
			_choose("finish")
			return
		if event.keycode==KEY_H and not _activity.is_empty():
			_activity_hint = true
			return
		var index: int = event.keycode - KEY_1
		if not _activity.is_empty():
			_pick(index)
		else:
			var names: Array = (Variations.rule("care") as Dictionary).keys()
			if index >= 0 and index < names.size():
				_care(str(names[index]))
	elif event is InputEventScreenTouch and event.pressed:
		for b in _buttons:
			if (b.rect as Rect2).has_point(event.position):
				_choose(str(b.action))
				get_viewport().set_input_as_handled()
				return

func _process(delta: float) -> void:
	queue_redraw()
	_time += delta
	_toast_left = maxf(0.0, _toast_left-delta)
	if _mode=="club" and _locks.is_empty():
		_club.update(delta)
	if _mode=="workshop" and _locks.is_empty():
		_work_elapsed+=delta
		_activity_cooldown=maxf(0,_activity_cooldown-delta)
		return
	if _mode != "journey" and _mode != "classic":
		return
	if _over or _paused or not _locks.is_empty():
		return
	_left -= delta
	var needs: Dictionary = Variations.rule("needs")
	var below := float(Variations.rule("asks.below", 0.35))
	for need in _levels:
		var falls := float(needs[need].get("falls",0.02))
		# Journey is gentle but interactive. Activity prompts do not freeze needs.
		var pace := 0.78 if _mode == "journey" else 1.0
		_levels[need] = clampf(float(_levels[need])-falls*delta*pace*(0.4 if _doing=="Nap" else 1.0),0.0,1.0)
		if float(_levels[need]) < below and not _asked.has(need):
			_asked[need] = true
			Variations.emit_event("pet.asked", {"need":need})
		elif float(_levels[need]) >= below:
			_asked.erase(need)
	if not _activity.is_empty():
		_activity_left -= delta
		_activity_cooldown=maxf(0,_activity_cooldown-delta)
		if _activity_left <= 0:
			_activity.clear()
			_say("We'll try that activity another time.")
	elif _doing != "":
		var care: Dictionary = (Variations.rule("care") as Dictionary)[_doing]
		var dt := minf(delta, _doing_left)
		var share := dt / _care_total
		var gives: Dictionary = care.get("gives", {})
		for need in gives:
			if _levels.has(need):
				_levels[need] = clampf(float(_levels[need])+float(gives[need])*share,0.0,1.0)
		_doing_left -= dt
		if _doing_left <= 0:
			var done := _doing
			_counts[done] = int(_counts.get(done,0))+1
			if _activity_success:
				for need in gives:
					if _levels.has(need) and float(gives[need]) > 0:
						_levels[need] = minf(1.0, float(_levels[need])+0.08)
			_activity_success = false
			_doing = ""
			Variations.emit_event("pet.care.completed", {"care":done})
			if _toast_left<=0: _say("%s complete." % done)
	_sum += _wellbeing()*delta
	_seen += delta
	if _left <= 0:
		_finish()
	elif _mode == "journey" and _seen - _last_auto >= 30.0 and _doing == "":
		_last_auto = _seen
		_checkpoint("Burrowmate • Day %d" % (_day()+1))

func _work_start() -> void:
	if _doing!="" or _over or _paused or _work_done: return
	_workshop=Journey.workshop(_day())
	_work_index=0
	_work_selected.clear()
	_work_cell=0
	_work_elapsed=0.0
	_work_notice=""
	_activity_cooldown=0.0
	_mode="workshop"

func _work_finish(words: String) -> void:
	_work_done=true
	_work_notice=words
	# Commit through the ordinary journey snapshot; never interrupt care.
	_mode="journey"
	_checkpoint("Burrowmate • Workshop completed")
	_mode="workshop"

func _work_move(direction: Vector2i) -> void:
	var next:=Vector2i(_work_cell%4,_work_cell/4)+direction
	if next.x>=0 and next.x<4 and next.y>=0 and next.y<4:
		_work_pick(next.y*4+next.x)

func _work_pick(index: int) -> void:
	if _workshop.is_empty() or _work_done or _activity_cooldown>0: return
	var kind: String=_workshop.kind
	match kind:
		"choices":
			var step: Dictionary=_workshop.steps[_work_index]
			if index<0 or index>=step.options.size(): return
			if index==int(step.correct):
				_work_notice=step.feedback
				_work_index+=1
				if _work_index>=_workshop.steps.size(): _work_finish(step.feedback)
			else: _work_notice="Read the question again. Try a gentler choice."
		"basket":
			if index<0 or index>=_workshop.options.size(): return
			if _work_selected.has(index):
				_work_selected.erase(index)
				return
			if _work_selected.size()>=3:
				_work_notice="Basket is full; remove one item first."
				return
			var cost: int=_workshop.costs[index]
			for item in _work_selected: cost+=int(_workshop.costs[item])
			if cost>int(_workshop.budget):
				_work_notice="Too heavy! Tap an item again to remove it."
				return
			_work_selected.append(index)
			if _work_selected.size()==3:
				if _work_selected.has(4): _work_finish("Picnic packed within budget, with water for everyone!")
				else: _work_notice="Include water as well as two fruits. Tap a fruit to remove it."
		"path":
			if index<0 or index>=16: return
			if absi(index%4-_work_cell%4)+absi(index/4-_work_cell/4)!=1:
				_work_notice="Choose an adjacent stone."
				return
			if _workshop.map[index]==1:
				_work_notice="A puddle! Find a dry stone."
				return
			_work_cell=index
			if _work_cell==int(_workshop.goal): _work_finish("Safe and dry!")
		"memory":
			if _work_elapsed<4.0 or index<0 or index>=3: return
			if index==int(_workshop.sequence[_work_index]):
				_work_index+=1
				if _work_index>=_workshop.sequence.size(): _work_finish("Lovely little tune!")
			else:
				_work_index=0
				_work_elapsed=0
				_work_notice="Watch again, then echo the whole tune."
		"rug":
			if index<0 or index>=3: return
			_rug=index
			_work_finish("A "+Journey.RUGS[index].to_lower()+" rug, chosen by you!")
		"rhythm":
			if index!=0:return
			var beat:=fposmod(_work_elapsed*0.75,1.0)
			_activity_cooldown=0.9
			if beat>0.35 and beat<0.65:
				_work_index+=1
				if _work_index>=_workshop.sequence.size(): _work_finish("The lanterns glow!")
			else:
				_work_index=maxi(0,_work_index-1)
				_work_notice="A lantern dimmed. Wait for the light band."

# ---- Drawing and input share the same responsive rectangles ---------------
func _u() -> float:
	return maxf(0.6, minf(size.x, size.y) / 720.0)

func _touch() -> float:
	# The runtime stretches a 1280×720 canvas. Convert a minimum 44
	# display pixels to canvas units, including portrait expansion.
	var window_size:=get_window().size
	return 44.0 * maxf(size.x/maxf(1,window_size.x),size.y/maxf(1,window_size.y))

func _header_shift() -> float:
	return maxf(0.0,_touch()+8*_u()-70*_u())

func _round(rect: Rect2, colour: Color, radius: float = 12.0, border: Color = Color.TRANSPARENT) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(roundi(radius*_u()))
	if border.a > 0:
		box.set_border_width_all(maxi(1,roundi(2*_u())))
		box.border_color = border
	draw_style_box(box,rect)

func _text(words: String, rect: Rect2, px: float = 24.0, colour: Color = Color.TRANSPARENT, center: bool = false) -> void:
	var font := ThemeDB.fallback_font
	var n := maxi(13, roundi(px*_u()))
	while n > roundi(14*_u()) and font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x > rect.size.x:
		n -= 1
	var actual := _tint.ink as Color if colour.a == 0 else colour
	var baseline := rect.position.y + (rect.size.y-font.get_height(n))/2.0 + font.get_ascent(n)
	draw_string(font,Vector2(rect.position.x,baseline),words,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,n,actual)

func _paragraph_lines(words: String, width: float, px: float) -> Array[String]:
	var font:=ThemeDB.fallback_font
	var n:=maxi(14,roundi(px*_u()))
	var lines: Array[String]=[]
	var line: String=""
	for word in words.split(" "):
		var next:=word if line=="" else line+" "+word
		if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width and line!="":
			lines.append(line)
			line=word
		else:
			line=next
	if line!="": lines.append(line)
	return lines

func _paragraph_height(words: String, width: float, px: float) -> float:
	var h:=ThemeDB.fallback_font.get_height(maxi(14,roundi(px*_u())))*1.12
	return h*_paragraph_lines(words,width,px).size()

func _paragraph(words: String, rect: Rect2, px: float = 23.0, colour: Color = Color.TRANSPARENT) -> float:
	var h:=ThemeDB.fallback_font.get_height(maxi(14,roundi(px*_u())))*1.12
	var lines:=_paragraph_lines(words,rect.size.x,px)
	for i in lines.size():
		_text(lines[i],Rect2(rect.position.x,rect.position.y+i*h,rect.size.x,h),px,colour)
	return h*lines.size()


## Light or dark words, whichever reads better on `under`.
func _on(under: Color) -> Color:
	return _tint.back if under.get_luminance()>0.42 else _tint.ink

func _button(action: String, label: String, rect: Rect2, enabled: bool=true, accent: bool=false) -> void:
	var bg: Color = _tint.bar if accent else _tint.button
	if not enabled:
		bg = bg.lerp(_tint.back,0.62)
	_round(rect,bg,15,Color(_tint.ink,0.16))
	_text(label,rect.grow(-7*_u()),29,_on(bg),true)
	if enabled:
		_buttons.append({"action":action,"rect":rect})

func _den_area() -> Rect2:
	var u := _u()
	var portrait := size.y > size.x*1.05
	var top := maxf((255 if portrait else 220)*u,(189 if portrait else 126)*u+_touch()+6*u)+_header_shift()
	var bottom := size.y-(_touch()*2.0+52*u if portrait else _touch()+52*u)
	return Rect2(18*u,top,size.x-36*u,maxf(70*u,bottom-top))

func _room(area: Rect2) -> void:
	var u := _u()
	_round(area,Color(WALL,0.72),22,Color(EDGE,0.55))
	var floor := Rect2(area.position.x,area.position.y+area.size.y*0.63,area.size.x,area.size.y*0.37)
	_round(floor,_tint.floor,18)
	draw_line(Vector2(floor.position.x+4*u,floor.position.y),Vector2(floor.end.x-4*u,floor.position.y),EDGE,3*u,true)
	for line in 3:
		var ly := floor.position.y + floor.size.y*(line+1)/4.0
		draw_line(Vector2(floor.position.x+9*u,ly),Vector2(floor.end.x-9*u,ly),Color(_tint.ink,0.10),2*u,true)
	var ww := area.size.x*0.23
	var window := Rect2(area.position+Vector2(area.size.x*0.06,area.size.y*0.11),Vector2(ww,minf(ww*0.76,area.size.y*0.31)))
	var night := _mode == "journey" and _day()>=6
	_round(window.grow(6*u),EDGE,12)
	_round(window,Color("1b2450") if night else Color("2f6bea"),9)
	var sun := window.position+window.size*Vector2(0.65,0.33)
	draw_circle(sun,minf(window.size.x,window.size.y)*0.18,Color("f9d280"),true,-1,true)
	draw_line(Vector2(window.get_center().x,window.position.y),Vector2(window.get_center().x,window.end.y),Color("b9a6f2"),5*u,true)
	draw_line(Vector2(window.position.x,window.get_center().y),Vector2(window.end.x,window.get_center().y),Color("b9a6f2"),5*u,true)
	if _mode=="journey" and _day()==2:
		for drop in 7:
			var start := window.position+Vector2(window.size.x*(0.1+0.12*drop),window.size.y*fposmod(_time*0.3+drop*0.31,0.85))
			draw_line(start,start+Vector2(-3*u,7*u),Color("bfeff0"),2*u,true)
	elif night:
		for star in 4:
			var center := window.position+Vector2(window.size.x*(0.15+0.18*star),window.size.y*(0.22+0.11*(star%2)))
			draw_circle(center,2.5*u,Color("f0ecfa"),true,-1,true)
	var shelf := Rect2(area.position+Vector2(area.size.x*0.70,area.size.y*0.25),Vector2(area.size.x*0.22,8*u))
	_round(shelf,Color("6a55c2"),3)
	for i in 3:
		var pot := shelf.position+Vector2(shelf.size.x*(i+0.5)/3,-10*u)
		var colour: Color = [Color("e3386b"),Color("12a87e"),Color("f6b93b")][i]
		draw_circle(pot,12*u,colour,true,-1,true)
		draw_rect(Rect2(pot-Vector2(9*u,0),Vector2(18*u,9*u)),colour.darkened(0.12))
	# Den props: water bowl, a toy, a cosy bed and a window plant.
	var bowl := area.position+Vector2(area.size.x*0.18,area.size.y*0.78)
	_round(Rect2(bowl,Vector2(45*u,22*u)),Color("2f6bea"),7)
	_round(Rect2(bowl+Vector2(5*u,-4*u),Vector2(35*u,7*u)),Color("2ee6c5"),3)
	var toy := area.position+Vector2(area.size.x*0.82,area.size.y*0.80)
	draw_circle(toy,13*u,Color("f6b93b"),true,-1,true)
	draw_arc(toy,9*u,0,PI,12,Color("17141f"),3*u,true)
	var bed := Rect2(area.position+Vector2(area.size.x*0.74,area.size.y*0.65),Vector2(area.size.x*0.18,25*u))
	_round(bed,Color("7b4fe0"),10)
	_round(bed.grow(-4*u),Color("cbbcf7"),8)
	var plant := area.position+Vector2(area.size.x*0.07,area.size.y*0.57)
	_round(Rect2(plant,Vector2(28*u,24*u)),Color("7b4fe0"),5)
	for leaf in 3:
		var tip := plant+Vector2((leaf-1)*14*u+14*u,-(12+leaf%2*10)*u)
		draw_line(plant+Vector2(14*u,7*u),tip,Color("12a87e"),3*u,true)
		draw_circle(tip,7*u,Color("12a87e"),true,-1,true)
	var rug_center := area.position+Vector2(area.size.x*0.5,area.size.y*0.85)
	var rug_w := area.size.x*0.24
	var rug_y := minf(rug_w*0.30,area.size.y*0.135)
	draw_set_transform(rug_center,0,Vector2(1.0,rug_y/maxf(rug_w,1)))
	draw_circle(Vector2.ZERO,rug_w,Color("cbbcf7"),true,-1,true)
	draw_circle(Vector2.ZERO,rug_w*0.88,Journey.RUG_COLOURS[_rug],true,-1,true)
	draw_set_transform(Vector2.ZERO)
	# Each keepsake appears in the den. They are lightweight drawn props.
	for j in mini(_journal.decor.size(),8):
		var pos := area.position+Vector2(area.size.x*(0.32+0.055*j),area.size.y*0.20)
		var id := int(_journal.decor[j])
		_draw_keepsake(pos,id)

func _draw_keepsake(at: Vector2, id: int) -> void:
	var u := _u()
	match id:
		0: _round(Rect2(at-Vector2(10*u,8*u),Vector2(20*u,16*u)),Color("e3386b"),4)
		1:
			_round(Rect2(at-Vector2(10*u,4*u),Vector2(20*u,12*u)),Color("7b4fe0"),4)
			for j in 3: draw_circle(at+Vector2((j-1)*6*u,-5*u),4*u,Color("e3386b"),true,-1,true)
		2:
			draw_circle(at,9*u,Color("f6b93b"),true,-1,true)
			draw_line(at,at+Vector2(0,17*u),Color("cbbcf7"),2*u,true)
		3: _round(Rect2(at-Vector2(11*u,9*u),Vector2(22*u,18*u)),Color("2f6bea"),4)
		4:
			_round(Rect2(at-Vector2(7*u,0),Vector2(14*u,12*u)),Color("7b4fe0"),3)
			draw_circle(at-Vector2(0,5*u),9*u,Color("12a87e"),true,-1,true)
		5:
			for j in 3: draw_line(at-Vector2(8*u-j*8*u,9*u),at+Vector2(-8*u+j*8*u,10*u),Color("f6b93b"),3*u,true)
		6:
			_round(Rect2(at-Vector2(8*u,11*u),Vector2(16*u,22*u)),Color("f6b93b"),4)
			draw_circle(at,4*u,Color("17141f"),true,-1,true)
		7:
			for j in 3:
				draw_colored_polygon(PackedVector2Array([at+Vector2((j-1)*8*u-4*u,-6*u),at+Vector2((j-1)*8*u+4*u,-6*u),at+Vector2((j-1)*8*u,5*u)]),[Color("e3386b"),Color("f6b93b"),Color("12a87e")][j])

func _pet(at: Vector2, big: float) -> void:
	var fur: Color = _tint.fur
	var outline := fur.darkened(0.25)
	var belly: Color = _tint.belly
	var mood := _wellbeing()
	var asleep := _doing=="Nap"
	var bounce := absf(sin(_time*9))*big*0.20 if _doing=="Play" else sin(_time*2)*big*0.025
	at.y -= bounce
	# Ground shadow, rounded body, floppy shaped ears, front paws and cheeks.
	draw_set_transform(at+Vector2(0,big*0.78+bounce),0,Vector2(1,0.22))
	draw_circle(Vector2.ZERO,big*0.85,Color(0.05,0.03,0.10,0.45),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0,1.0]:
		var ear := at+Vector2(side*big*0.62,-big*0.75)
		draw_circle(ear,big*0.36,outline,true,-1,true)
		draw_circle(ear,big*0.29,fur,true,-1,true)
		draw_circle(ear+Vector2(-side*big*0.04,0),big*0.17,Color("f9a8bd"),true,-1,true)
		draw_circle(at+Vector2(side*big*0.52,big*0.70),big*0.30,outline,true,-1,true)
		draw_circle(at+Vector2(side*big*0.52,big*0.66),big*0.26,fur.lightened(0.12),true,-1,true)
	draw_circle(at,big,outline,true,-1,true)
	draw_circle(at-Vector2(0,big*0.025),big*0.95,fur,true,-1,true)
	draw_circle(at+Vector2(0,big*0.35),big*0.60,belly,true,-1,true)
	draw_circle(at+Vector2(0,-big*0.50),big*0.45,fur.lightened(0.10),true,-1,true)
	var eye_ink := Color("17141f")
	for side: float in [-1.0,1.0]:
		var eye := at+Vector2(side*big*0.35,-big*0.24)
		if asleep:
			draw_arc(eye,big*0.11,0.12*PI,0.88*PI,12,eye_ink,maxf(3,big*0.035),true)
		else:
			draw_circle(eye,big*0.115,eye_ink,true,-1,true)
			draw_circle(eye+Vector2(-big*0.03,-big*0.035),big*0.035,Color.WHITE,true,-1,true)
		draw_circle(at+Vector2(side*big*0.48,big*0.04),big*0.12,Color("f58aa6"),true,-1,true)
	draw_circle(at+Vector2(0,-big*0.02),big*0.065,eye_ink,true,-1,true)
	var mouth := at+Vector2(0,big*0.10)
	draw_arc(mouth if mood>=0.45 else mouth+Vector2(0,big*0.20),big*0.16,0.15*PI if mood>=0.45 else 1.15*PI,0.85*PI if mood>=0.45 else 1.85*PI,14,eye_ink,maxf(3,big*0.035),true)
	if _levels.has("clean"):
		for i in int((1.0-float(_levels.clean))*7.0):
			draw_circle(at+Vector2(cos(i*2.4)*big*0.66,0.28*big+sin(i*2.4)*big*0.48),big*0.045,Color("5b2a4a"),true,-1,true)
	# Little feet sit on the rug instead of hovering over the floor.
	if _doing=="Wash":
		for i in 8:
			var drift := fposmod(_time*0.7+i*0.37,1)
			draw_arc(at+Vector2(cos(i*1.9)*big*0.95,big*0.6-drift*big*1.8),big*0.09,0,TAU,16,Color.WHITE,3*_u(),true)
	elif _doing=="Feed":
		var bowl := Rect2(at+Vector2(big*0.9,big*0.54),Vector2(big*0.68,big*0.27))
		_round(bowl,Color("2f6bea"),7)
		for i in 3:
			draw_circle(bowl.position+Vector2(bowl.size.x*(i+0.5)/3,0),big*0.10,Color("f6b93b"),true,-1,true)
	elif _doing=="Play":
		draw_circle(at+Vector2(sin(_time*4)*big*1.5,-absf(cos(_time*4))*big),big*0.22,Color("2ee6c5"),true,-1,true)
	elif asleep:
		_text("z z",Rect2(at+Vector2(big*0.58,-big*1.28),Vector2(big,big*0.4)),29,_tint.ink)

func _draw_menu() -> void:
	var u:=_u()
	var t:=_touch()
	var portrait:=size.y>size.x
	var w:=minf(size.x-36*u,1000*u)
	var x:=(size.x-w)/2
	var area:=Rect2(x,t+10*u,w,size.y*0.43)
	_room(area)
	var menu_pet:=minf(area.size.y*0.25,area.size.x*0.18)
	_pet(area.position+area.size*Vector2(0.5,0.85)-Vector2(0,menu_pet*0.72),menu_pet)
	_text("Welcome to the burrow",Rect2(x,area.end.y+5*u,w,38*u),34,_tint.ink,true)
	_text("Eight chapters • workshops • 40 book puzzles",Rect2(x,area.end.y+43*u,w,32*u),25,_tint.ink,true)
	var n:=2 if _journal.album.is_empty() else 3
	var bw:=w/n if not portrait else w
	var top:=size.y-n*(t+8*u)-18*u if portrait else size.y-t-20*u
	var journey_label: String="Festival album" if _journal.complete else ("Continue journey" if not _journal.snapshot.is_empty() else "Start journey")
	var actions:=["journey","classic","album"]
	var labels:=[journey_label+" • Enter","Quick day • C","Album & puzzles"]
	for i in n:
		_button(actions[i],labels[i],Rect2(x+(0 if portrait else i*bw),top+(i*(t+8*u) if portrait else 0),bw-6*u,t),true,i==0)
	if _confirm_fresh:_draw_fresh()


func _draw_album() -> void:
	var u := _u()
	var t:=_touch()
	_text("Your burrow album",Rect2(20*u,t+4*u,size.x-40*u,42*u),40,_tint.ink,true)
	var cols:=1 if size.y>size.x else 2
	var rows:=8/cols
	var w:=(size.x-32*u)/cols
	var top:=t+50*u
	var h:=minf(maxf(72*u,t+6*u),(size.y-top-t-16*u)/rows)
	for i in Journey.DAYS.size():
		var score := "not yet"
		if i < _journal.album.size():
			var entry: Dictionary=_journal.album[i]
			score = "%d/100 • %s" % [int(entry.score),["Remembered","Bronze","Silver","Gold"][int(entry.get("rating",0))]]
		var r:=Rect2(16*u+w*(i%cols),top+h*(i/cols),w-6*u,h-3*u)
		_button("replay:%d"%i,"%d. %s • %s" % [i+1,Journey.chapter(i).title,score],r,i<_journal.album.size())
	var actions:=3 if _journal.complete else 2
	var bw:=(size.x-36*u)/actions
	_button("menu","Back to den",Rect2(18*u,size.y-_touch()-8*u,bw-5*u,_touch()))
	_button("club-menu","Activity book",Rect2(18*u+bw,size.y-_touch()-8*u,bw-5*u,_touch()),true,true)
	if _journal.complete:
		_button("fresh","New journey",Rect2(18*u+2*bw,size.y-_touch()-8*u,bw-5*u,_touch()))
	if _confirm_fresh: _draw_fresh()

func _draw_fresh() -> void:
	_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.05,0.04,0.09,0.72))
	var top:=_touch()+8*_u()
	var r:=Rect2(Vector2(16,top),size-Vector2(32,top+30))
	_round(r,PANEL,16,EDGE)
	_text("Start a fresh journey?",Rect2(r.position.x+10,r.position.y+15,r.size.x-20,40),34,_tint.ink,true)
	_paragraph("This clears the current journey, album, activity book and chosen rug. Your pet's name and best quick-day score stay.",Rect2(r.position.x+18,r.position.y+65,r.size.x-36,90),24)
	var w:=(r.size.x-36)/2
	_button("fresh-cancel","Keep my album",Rect2(r.position.x+12,r.end.y-_touch()-8,w,_touch()),true,true)
	_button("fresh-confirm","Start over",Rect2(r.position.x+24+w,r.end.y-_touch()-8,w,_touch()))

func _draw_club_menu() -> void:
	var u := _u()
	var t:=_touch()
	_text("Activity book",Rect2(15*u,t+4*u,size.x-30*u,46*u),38,_tint.ink,true)
	_text("Five quiet puzzles per chapter • no care clock",Rect2(15*u,t+50*u,size.x-30*u,40*u),24,_tint.ink,true)
	var cols:=2 if size.x>size.y else 1
	var top:=t+94*u
	var h:=minf(t+12*u,(size.y-top-t-12*u)/float(8/cols))
	var w:=(size.x-32*u)/cols
	for i in 8:
		var label := "%s   %d/5" % [Club.THEMES[i],_club_progress(i)]
		var enabled: bool = i<_journal.album.size()
		if not enabled: label += " • chapter %d" % (i+1)
		_button("club:%d"%i,label,Rect2(16*u+i%cols*w,top+(i/cols)*h,w-6*u,h-4*u),enabled,enabled and _club_progress(i)<5)
	_button("album","Back to album",Rect2(size.x*0.15,size.y-t-8*u,size.x*0.70,t))

func _draw_club() -> void:
	var u := _u()
	var t:=_touch()
	var items: Array = Club.OBJECTS[_club.day]
	var title: String = ["Find the pairs","Arrange the shelf","Collect and return","Picture logic","Light the lanterns"][_club.stage]
	var landscape:=size.x>size.y
	var side:=Rect2(size.x*0.62,t+8*u,size.x*0.36,size.y-t-16*u) if landscape else Rect2(18*u,t+8*u,size.x-36*u,77*u)
	_text("%s • %d/5" % [Club.THEMES[_club.day],_club.stage+1],Rect2(side.position.x,side.position.y,side.size.x,38*u),31,_tint.ink,true)
	_text(title,Rect2(side.position.x,side.position.y+38*u,side.size.x,35*u),28,_tint.ink,true)
	var area:=Rect2(18*u,t+8*u,size.x*0.59-18*u,size.y-t-16*u) if landscape else Rect2(18*u,side.end.y+5*u,size.x-36*u,size.y-(side.end.y+5*u)-t-55*u)
	_round(area,Color(WALL,0.72),18,Color(EDGE,0.55))
	match _club.stage:
		0:
			var rows := ceili(float(_club.pairs.size())/4)
			var box_w := minf(area.size.x/4-8*u,160*u)
			var box_h := minf(area.size.y/rows-8*u,120*u)
			var start := area.get_center()-Vector2(box_w*4,box_h*rows)/2
			for i in _club.pairs.size():
				var rect := Rect2(start+Vector2(i%4*box_w,floori(float(i)/4)*box_h),Vector2(box_w-5*u,box_h-5*u))
				var shown: bool = _club.matched.has(i) or i==_club.first or i==_club.second
				var words := str(items[_club.pairs[i]]) if shown else "?"
				_button("club-pick:%d"%i,words,rect,not _club.done and not _club.matched.has(i) and _club.reveal<=0,shown)
		1:
			var clue_area:=Rect2(side.position+Vector2(0,80*u),Vector2(side.size.x,side.size.y-80*u-t*2-18*u)) if landscape else Rect2(area.position+Vector2(8*u,6*u),Vector2(area.size.x-16*u,area.size.y*0.45))
			var line_h:=minf(48*u,clue_area.size.y/maxf(1,_club.clues.size()))
			for i in _club.clues.size():
				_text(str(_club.clues[i]),Rect2(clue_area.position+Vector2(0,i*line_h),Vector2(clue_area.size.x,line_h)),25,_tint.ink,true)
			var answer_area:=Rect2(area.position+Vector2(8*u,area.size.y*0.23),Vector2(area.size.x-16*u,area.size.y*0.66)) if landscape else Rect2(area.position+Vector2(8*u,area.size.y*0.47),Vector2(area.size.x-16*u,area.size.y*0.53))
			var n:=_club.tokens.size()
			var tile_w:=answer_area.size.x/n
			for i in n:
				var r:=Rect2(answer_area.position+Vector2(tile_w*i,0),Vector2(tile_w-3*u,t*0.7))
				_round(r,PANEL,8,Color(EDGE,0.8))
				_text(str(items[_club.arranged[i]]) if i<_club.arranged.size() else "–",r,25,_tint.ink,true)
				var token:=int(_club.tokens[i])
				var option_cols:=n if tile_w>=t else 3
				var option_w:=answer_area.size.x/option_cols
				_button("club-pick:%d"%token,str(items[token]),Rect2(answer_area.position+Vector2(i%option_cols*option_w,t*0.78+i/option_cols*(t+5*u)),Vector2(option_w-3*u,t)),not _club.arranged.has(token),true)
			_button("club-undo","Undo last",Rect2(answer_area.position.x,answer_area.end.y-t,answer_area.size.x,t),not _club.arranged.is_empty() and not _club.done)
			if landscape:
				_text(_club.notice,Rect2(answer_area.position.x,answer_area.end.y-t-40*u,answer_area.size.x,35*u),24,_tint.ink,true)
		2:
			var box := minf(area.size.x/6,area.size.y/5)-3*u
			var start := area.get_center()-Vector2(box*6,box*5)/2
			for i in 30:
				var r := Rect2(start+Vector2(i%6*box,floori(float(i)/6)*box),Vector2(box-3*u,box-3*u))
				var wall: bool = Club.BLOCKS[_club.day].has(i)
				var words := "▦" if wall else ("You" if i==_club.cell else ("Den" if i==0 else "✦" if Club.TREATS[_club.day].has(i) and not _club.picked.has(i) else "·"))
				if wall:
					_round(r,Color("17141f"),5)
				else:
					_button("club-pick:%d"%i,words,r,not _club.done,i==_club.cell)
		3:
			var h:=minf(area.size.y/6,area.size.x/6)
			var w:=h
			var start:=area.get_center()-Vector2(w*5,h*5)/2+Vector2(w*0.38,h*0.38)
			for i in 5:
				_text(_club.row_clues[i],Rect2(start.x-w,start.y+i*h,w,h),25,_tint.ink,true)
				_text(_club.col_clues[i],Rect2(start.x+i*w,start.y-h,w,h),25,_tint.ink,true)
			for i in 25:
				var mark: int=_club.marks.get(i,0)
				_button("club-pick:%d"%i,["·","■","×"][mark],Rect2(start+Vector2(i%5*w,i/5*h),Vector2(w-2,h-2)),not _club.done,mark==1)
		4:
			var box:=minf(area.size.x/4,area.size.y/4)-3*u
			var start:=area.get_center()-Vector2(box*4,box*4)/2
			for i in 16:
				var lit: bool=_club.lamps&(1<<i)==0
				_button("club-pick:%d"%i,"Light" if lit else "Dim",Rect2(start+Vector2(i%4*box,i/4*box),Vector2(box-3,box-3)),not _club.done and _club.moves<_club.par,lit)
	var notice: String="Finished! Puzzle stamp earned." if _club.done else (_club.notice if _club.notice!="" else ("Match the hidden cards." if _club.stage==0 else "Use the clues to place every object."))
	var footer:=Rect2(side.position.x,side.end.y-2*t-8*u,side.size.x,t) if landscape else Rect2(18*u,size.y-t-8*u,size.x*0.43-18*u,t)
	var secondary:=Rect2(side.position.x,side.end.y-t,side.size.x,t) if landscape else Rect2(size.x*0.46,size.y-t-8*u,size.x*0.54-18*u,t)
	if landscape:
		if _club.stage!=1 or _club.done:
			_paragraph(notice,Rect2(side.position.x+4*u,side.position.y+83*u,side.size.x-8*u,side.size.y-90*u-2*t),26)
	else:
		_text(notice,Rect2(15*u,size.y-t-42*u,size.x-30*u,35*u),24,_tint.ink,true)
	_button("club-menu","Back to book",footer)
	if _club.stage==3 and not _club.done:
		_button("club-mark","Mark empty" if not _club.marking_empty else "Fill squares",secondary,true,true)
	if _club.stage in [2,4] and not _club.done:
		_button("club-reset","Restart puzzle",secondary)
	if _club.done:
		_button("club-next","Next puzzle • Enter" if _club.stage<4 else "Finish page • Enter",secondary,true,true)

func _draw() -> void:
	_buttons.clear()
	if _tint.is_empty() or size.x<=0 or size.y<=0:
		return
	var u := _u()
	# The shared night sky stays visible behind every Bitflinger demo. This only
	# quiets it a little, so the words above it stay easy to read.
	draw_rect(Rect2(Vector2.ZERO,size),Color(_tint.back,0.38))
	_text("Burrowmate",Rect2(18*u,5*u,size.x*0.43,60*u),35)
	if _mode=="menu":
		_draw_menu()
		return
	if _mode=="album":
		_draw_album()
		return
	if _mode=="club-menu":
		_draw_club_menu()
		return
	if _mode=="workshop":
		_draw_workshop()
		return
	if _mode=="club":
		_draw_club()
		return
	var portrait := size.y > size.x*1.05
	var names: Array = (Variations.rule("care") as Dictionary).keys()
	var cols := 2 if portrait else maxi(1,_levels.size())
	var cell_w := (size.x-32*u)/cols
	var i := 0
	for need in _levels:
		var r := Rect2(16*u+cell_w*(i%cols),70*u+_header_shift()+58*u*floori(float(i)/cols),cell_w-7*u,52*u)
		_round(r,_tint.button,9)
		_text("%s %d%%" % [NEED_LABEL.get(need,str(need).capitalize()),roundi(float(_levels[need])*100)],Rect2(r.position+Vector2(8*u,0),Vector2(r.size.x-16*u,34*u)),24)
		var bar := Rect2(r.position+Vector2(8*u,36*u),Vector2(r.size.x-16*u,10*u))
		_round(bar,Color(_tint.ink,0.12),5)
		_round(Rect2(bar.position,Vector2(bar.size.x*float(_levels[need]),bar.size.y)),_tint.low if float(_levels[need])<float(Variations.rule("asks.below",0.35)) else _tint.bar,5)
		i += 1
	var info_y := (189 if portrait else 126)*u+_header_shift()
	var title := "Quick day"
	if _mode=="journey":
		title = "%s%d/8 • %s" % ["Replay " if _replay_day>=0 else "",_day()+1,Journey.chapter(_day()).title]
	_text(title,Rect2(18*u,info_y,size.x*0.60,35*u),28)
	var seconds := ceili(maxf(_left,0))
	_text("%d:%02d" % [seconds/60,seconds%60],Rect2(size.x*0.62,info_y,size.x*0.14,35*u),25,_tint.ink,true)
	_button("pause","Resume" if _paused else "Pause",Rect2(size.x*0.77,info_y,size.x*0.21-15*u,_touch()),not _over)
	var area := _den_area()
	_room(area)
	var growth := 0.0 if _seen<=0 else clampf((_sum/_seen)*(_seen/(JOURNEY_SECONDS if _mode=="journey" else float(Variations.rule("day.seconds",150.0)))),0,1)
	var pet_scale: float = minf(area.size.y*0.23,area.size.x*0.20)*(0.8+0.2*growth+0.035*_journal.album.size())
	_pet(area.position+area.size*Vector2(0.5,0.83 if portrait else 0.79)-Vector2(0,pet_scale*0.72),pet_scale)
	var bubble := ""
	if _doing!="":
		bubble = "%s • %s" % [_doing,"choose the clue" if not _activity.is_empty() else "%.1fs" % _doing_left]
	elif _lowest()!="" and float(_levels[_lowest()])<float(Variations.rule("asks.below",0.35)):
		var needs: Dictionary = Variations.rule("needs")
		bubble = str(needs[_lowest()].get("asks",_lowest()))
	else:
		bubble = "Happy to see you!" if _pet_name=="" else "Hello from %s!" % _pet_name
	var bubble_rect := Rect2(area.position+Vector2(area.size.x*0.30,area.size.y*0.05),Vector2(area.size.x*0.40,36*u))
	if not (_mode=="journey" and _seen<12 and _doing=="" and not _over):
		_round(bubble_rect,PANEL,11,EDGE)
		_text(bubble,bubble_rect.grow(-4*u),23,_tint.ink,true)
	if _mode=="journey":
		var goalwords := []
		for name in _goal():
			if names.has(name):
				goalwords.append("%s %d/%d" % [name,int(_counts.get(name,0)),int(_goal()[name])])
		_round(Rect2(area.position.x+5*u,area.end.y-59*u,area.size.x-10*u,54*u),Color(PANEL,0.92),8)
		_text("Requests • "+"   ".join(goalwords),Rect2(area.position.x+8*u,area.end.y-55*u,area.size.x-16*u,28*u),24,_tint.ink,true)
		_text("Bond games %d/%d • Workshop %s" % [_skill,_skill_goal(),"done" if _work_done else "ready"],Rect2(area.position.x+8*u,area.end.y-27*u,area.size.x-16*u,24*u),22,_tint.ink,true)
		if _seen<12 and _doing=="" and not _over:
			var storyrect := Rect2(area.position.x+12*u,area.position.y+12*u,area.size.x-24*u,(84 if portrait else 65)*u)
			_round(storyrect,PANEL,12,EDGE)
			_paragraph(str(Journey.chapter(_day()).story),storyrect.grow(-8*u),22)
	var bottom := area.end.y+5*u
	if _toast_left>0:
		_text(_toast,Rect2(18*u,bottom,size.x-36*u,34*u),23,_tint.ink,true)
	elif _doing!="" and _activity.is_empty():
		_text(str(CARE_DETAIL.get(_doing,"Care underway")),Rect2(18*u,bottom,size.x-36*u,34*u),23,_tint.ink,true)
	elif _mode=="journey":
		_text(str(Journey.chapter(_day()).focus),Rect2(18*u,bottom,size.x-36*u,34*u),23,_tint.ink,true)
	else:
		_text("Care in your own rhythm • keys 1–4",Rect2(18*u,bottom,size.x-36*u,34*u),23,_tint.ink,true)
	# Fixed minimum touch space and non-overlapping rows for portrait.
	var care_cols := 2 if portrait else maxi(1,names.size())
	var care_top := size.y-_touch()*2.0-14*u if portrait else size.y-_touch()-7*u
	var care_w := (size.x-32*u)/care_cols
	var care_h := _touch()
	for j in names.size():
		var care_rect := Rect2(16*u+care_w*(j%care_cols),care_top+(care_h+8*u)*floori(float(j)/care_cols),care_w-6*u,care_h)
		var label := "%d. %s" % [j+1,names[j]]
		if _doing == str(names[j]):
			label = "%s • %.1fs" % [names[j],_doing_left]
		_button("care:"+str(names[j]),label,care_rect,not _paused and not _over and _activity.is_empty(),_doing==str(names[j]))
	if _mode=="journey" and _goals_done() and _doing=="" and not _paused and not _over:
		_button("finish","All requests met • bedtime (F)",Rect2(area.position.x+area.size.x*0.22,area.position.y+area.size.y*0.19,area.size.x*0.56,_touch()),true,true)
	if _mode=="journey" and not _work_done and _doing=="" and not _paused and not _over:
		_button("workshop",str(Journey.chapter(_day()).workshop)+" • W",Rect2(area.position.x+area.size.x*(0.20 if portrait else 0.64),area.position.y+area.size.y*(0.24 if portrait else 0.24),area.size.x*(0.60 if portrait else 0.34),_touch()),true,true)
	if not _activity.is_empty() and not _paused and not _over:
		_draw_activity()
	if _over or _paused:
		_buttons.clear()
		var panel_w := minf(size.x-40*u,760*u)
		var panel_h := 85*u+2*_touch()+20*u
		var panel := Rect2((size.x-panel_w)/2,area.get_center().y-panel_h/2,panel_w,panel_h)
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.05,0.04,0.09,0.60))
		_round(panel,PANEL,22,EDGE)
		if _over:
			_text("Bedtime • %d in 100" % _score(),Rect2(panel.position.x+10*u,panel.position.y+6*u,panel.size.x-20*u,34*u),34,_tint.ink,true)
			_text("Care score is your day's average." if _mode=="classic" else ("Requests met • "+str(Journey.chapter(_day()).decoration)+" • "+["","Bronze","Silver","Gold"][_rating()] if _goals_done() else "Every day is a little progress."),Rect2(panel.position.x+10*u,panel.position.y+40*u,panel.size.x-20*u,32*u),25,_tint.ink,true)
			_button("next","Another quick day • Enter" if _mode=="classic" else ("Back to album • Enter" if _replay_day>=0 or _day()==7 else "Next chapter • Enter"),Rect2(panel.position.x+15*u,panel.position.y+78*u,panel.size.x-30*u,_touch()),true,true)
			_button("menu","Return to den",Rect2(panel.position.x+15*u,panel.position.y+86*u+_touch(),panel.size.x-30*u,_touch()))
		else:
			_text("A little rest",Rect2(panel.position.x,panel.position.y+6*u,panel.size.x,34*u),36,_tint.ink,true)
			_text(_save_status,Rect2(panel.position.x+10*u,panel.position.y+40*u,panel.size.x-20*u,32*u),23,_tint.ink,true)
			_button("pause","Resume care",Rect2(panel.position.x+15*u,panel.position.y+78*u,panel.size.x-30*u,_touch()),true,true)
			_button("menu","Return to den",Rect2(panel.position.x+15*u,panel.position.y+86*u+_touch(),panel.size.x-30*u,_touch()))

func _activity_card() -> Rect2:
	return Rect2(12,_touch()+8,size.x-24,size.y-_touch()-20)

func _draw_activity() -> void:
	_buttons.clear()
	var panel:=_activity_card()
	var t:=_touch()
	_round(panel,PANEL,16,EDGE)
	_text(str(_activity.title),Rect2(panel.position.x+8,panel.position.y+5,panel.size.x-t*1.7,t),32)
	_button("pause","Pause",Rect2(panel.end.x-t*1.55,panel.position.y+4,t*1.45,t))
	var kind: String=_activity.kind
	var desc: String
	match kind:
		"food": desc="Food %d%% • Fun %d%% • Clean %d%% — choose a fruit and watch the reaction."%[int(_levels.food*100),int(_levels.fun*100),int(_levels.clean*100)]
		"scrub": desc="Tap every muddy spot. Misses spend a try."
		"catch": desc="Tap the lane when the bouncing ball is inside it."
		_: desc="Hum only when the moving dot is inside the green band."
	_text(desc,Rect2(panel.position.x+8,panel.position.y+t+6,panel.size.x-16,36*_u()),24,_tint.ink,true)
	var progress: String=("Today's favourite discovered: "+Journey.FRUITS[_preference]) if kind=="food" and _preference>=0 else ("%d/%d • %d tries • %ds" % [_activity_index,_activity.sequence.size(),3-_activity_misses,ceili(_activity_left)])
	_text(progress,Rect2(panel.position.x+8,panel.position.y+t+43*_u(),panel.size.x-16,30*_u()),23,_tint.ink,true)
	var body:=Rect2(panel.position+Vector2(12,t+76*_u()),panel.size-Vector2(24,t+116*_u()))
	var ready:=_activity_cooldown<=0
	match kind:
		"food":
			var cols:=3 if size.x>size.y else 1
			var w:=body.size.x/cols
			for i in 3:
				var r:=Rect2(body.position+Vector2(i%cols*w,i/cols*(t+8)),Vector2(w-6,t))
				_button("pick:%d"%i,"%d. %s"%[i+1,Journey.FRUIT_DETAIL[i]],r,ready,true)
				if cols==3:
					_draw_fruit(Vector2(r.get_center().x,r.end.y+minf(92*_u(),body.size.y*0.25)),i,minf(45*_u(),body.size.y*0.17))

		"scrub":
			var box:=minf(body.size.x/3,body.size.y/3)
			var loc:=body.get_center()-Vector2(box*3,box*3)/2
			for i in 9:
				var muddy: bool=_activity.sequence.has(i) and not _activity_hits.has(i)
				var r:=Rect2(loc+Vector2(i%3*box,i/3*box),Vector2(box-3,box-3))
				_button("pick:%d"%i,"%d • %s"%[i+1,"Mud" if muddy else "Clean"],r,ready and not _activity_hits.has(i),muddy)
		"catch":
			var lane_w:=body.size.x/3
			var y:=body.position.y+body.size.y*0.30
			for i in 3:
				var r:=Rect2(body.position.x+i*lane_w,y,lane_w-4,t)
				_button("pick:%d"%i,"%d. %s"%[i+1,_activity.options[i]],r,ready,i==_catch_lane())
			var pos:=body.position+Vector2(body.size.x*(sin((18.0-_activity_left)*(2.0+_day()*0.13))*0.5+0.5),12)
			draw_circle(pos,11,Color("f6b93b"),true,-1,true)
		_:
			_draw_pulse(Rect2(body.position.x+12,body.position.y+12,body.size.x-24,22),fposmod((18.0-_activity_left)*(0.65+0.04*_day()),1))
			_button("pick:0","1. Hum",Rect2(body.position.x,body.position.y+54,body.size.x,t),ready,true)
	_text(_toast if _toast_left>0 else "Care continues after the activity.",Rect2(panel.position.x+8,panel.end.y-33,panel.size.x-16,28),24,_tint.ink,true)

func _draw_pulse(r: Rect2, phase: float) -> void:
	_round(r,Color("17141f"),5,EDGE)
	_round(Rect2(r.position+Vector2(r.size.x*0.35,0),Vector2(r.size.x*0.30,r.size.y)),Color("12a87e"),5)
	draw_circle(r.position+Vector2(r.size.x*phase,r.size.y*0.5),10,Color("f0ecfa"),true,-1,true)

func _draw_workshop() -> void:
	var u:=_u()
	var panel:=_activity_card()
	var t:=_touch()
	_round(panel,Color(PANEL,0.74),16,EDGE)
	_text(str(Journey.chapter(_day()).workshop),Rect2(panel.position.x+8,panel.position.y+4*u,panel.size.x-16,40*u),32,_tint.ink,true)
	_button("work-back","Return to care",Rect2(panel.position.x+8,panel.end.y-t-8,panel.size.x*0.54-10,t),true,true)
	if _work_done:
		_text("Workshop complete!",Rect2(panel.position.x+8,panel.position.y+52*u,panel.size.x-16,45*u),35,_tint.ink,true)
		var notice_top:=panel.position.y+103*u
		var notice_h:=_paragraph(_work_notice,Rect2(panel.position.x+18,notice_top,panel.size.x-36,0),29)
		var room_top:=notice_top+notice_h+12*u
		var r:=Rect2(panel.position.x+28,room_top,panel.size.x-56,maxf(20,panel.end.y-t-12*u-room_top))
		_room(r)
		var big:=minf(r.size.y*0.22,r.size.x*0.16)
		_pet(r.position+r.size*Vector2(0.5,0.78)-Vector2(0,big*0.65),big)
		return
	_button("work-reset","Start this puzzle again",Rect2(panel.position.x+panel.size.x*0.55,panel.end.y-t-8,panel.size.x*0.45-8,t))
	var body:=Rect2(panel.position+Vector2(12,52*_u()),panel.size-Vector2(24,t+64*_u()))
	var kind: String=_workshop.kind
	var options: Array=[]
	var prompt: String=""
	match kind:
		"choices":
			var step: Dictionary=_workshop.steps[_work_index]
			prompt=step.prompt
			options=step.options
		"basket":
			var cost:=0
			for item in _work_selected: cost+=int(_workshop.costs[item])
			prompt="Pack water and two different fruits under 6 weight. %d/6 • %d/3 packed. Tap again to remove."%[cost,_work_selected.size()]
			options=_workshop.options
		"path":
			prompt="Find a dry path to the den. Use arrows or tap an adjacent stone."
		"memory":
			prompt="Watch the toy tune. Wait until it fades, then echo it."
			options=_workshop.options
		"rug":
			prompt="Choose a rug colour for your den."
			options=_workshop.options
		"rhythm":
			prompt="Light five lanterns by tapping in the green band. %d/5"%_work_index
	var side_by_side:=kind=="path" and size.x>size.y
	var prompt_width:=body.size.x*0.45 if side_by_side else body.size.x
	var prompt_h:=_paragraph(prompt,Rect2(body.position.x,body.position.y,prompt_width,0),25)
	# Fit the options below the real wrapped prompt, not a guessed height.
	var notice_h:=_paragraph_height(_work_notice,body.size.x,23)
	var content_end:=body.end.y-notice_h-8*u
	var content_top:=body.position.y+prompt_h+12*u
	var area:=Rect2(body.position.x,content_top,body.size.x,maxf(0,content_end-content_top))
	if kind=="path":
		var grid:=area
		if side_by_side:
			grid=Rect2(body.position+Vector2(body.size.x*0.48,0),Vector2(body.size.x*0.52,maxf(0,content_end-body.position.y)))
		var h:=minf(grid.size.y/4,t+10)
		var w:=minf(grid.size.x/4,t*1.7)
		var start:=Vector2(grid.get_center().x-2*w,grid.position.y)
		for i in 16:
			var r:=Rect2(start+Vector2(i%4*w,i/4*h),Vector2(w-3,h-3))
			_button("work:%d"%i,"Here" if i==_work_cell else ("Den" if i==15 else ("Water" if _workshop.map[i]==1 else "Stone")),r,true,i==_work_cell)
	elif kind=="rhythm":
		_draw_pulse(Rect2(area.position.x+10,area.position.y,area.size.x-20,24),fposmod(_work_elapsed*0.75,1))
		_button("work:0","1. Light lantern",Rect2(area.position.x,area.position.y+36,area.size.x,t),_activity_cooldown<=0,true)
	else:
		if kind=="memory":
			var clue: Array[String]=[]
			for i in _workshop.sequence: clue.append(str(options[i]))
			_text(" → ".join(clue) if _work_elapsed<4 else "Echo: %d/5"%_work_index,Rect2(area.position.x,area.position.y,area.size.x,30),29,_tint.ink,true)
			area.position.y+=32
			area.size.y-=32
		var cols:=mini(options.size(),3) if size.x>size.y else 1
		var w:=area.size.x/cols
		var h:=t
		for i in options.size():
			var r:=Rect2(area.position+Vector2(i%cols*w,i/cols*(h+4)),Vector2(w-4,h))
			_button("work:%d"%i,"%d. %s"%[i+1,options[i]],r,kind!="memory" or _work_elapsed>=4,_work_selected.has(i))
			if kind=="rug":
				var swatch:=Rect2(r.position+Vector2(6*u,4*u),Vector2(22*u,r.size.y-8*u))
				_round(swatch,Journey.RUG_COLOURS[i],5)
		var rows:=ceili(float(options.size())/cols)
		var free_y:=area.position.y+rows*(h+4)+12*_u()
		var free_h:=area.end.y-free_y
		if free_h>=80*_u() and kind in ["choices","rug","basket"]:
			var scene:=Rect2(area.position.x+area.size.x*0.10,free_y,area.size.x*0.80,free_h)
			_room(scene)
			var big:=minf(scene.size.y*0.22,scene.size.x*0.17)
			_pet(scene.position+scene.size*Vector2(0.5,0.80)-Vector2(0,big*0.65),big)
	_paragraph(_work_notice,Rect2(body.position.x,body.end.y-notice_h,body.size.x,notice_h),23)

func _draw_fruit(at: Vector2, kind: int, r: float) -> void:
	match kind:
		0:
			draw_circle(at+Vector2(-r*0.25,0),r*0.61,Color("e3386b"),true,-1,true)
			draw_circle(at+Vector2(r*0.25,0),r*0.61,Color("f0668d"),true,-1,true)
			draw_line(at-Vector2(0,r*0.35),at-Vector2(-r*0.12,r*0.95),Color("cbbcf7"),maxf(2,r*0.10),true)
			draw_circle(at+Vector2(r*0.32,-r*0.73),r*0.21,Color("12a87e"),true,-1,true)
		1:
			for j in 5:
				var a:=TAU*j/5
				draw_circle(at+Vector2(cos(a),sin(a))*r*0.27,r*0.32,Color("9a72f0"),true,-1,true)
			draw_circle(at-Vector2(0,r*0.57),r*0.2,Color("12a87e"),true,-1,true)
		2:
			draw_colored_polygon(PackedVector2Array([at+Vector2(-r*0.5,-r*0.5),at+Vector2(r*0.5,-r*0.5),at+Vector2(0,r*0.9)]),Color("f6b93b"))
			for i in 3: draw_line(at-Vector2(0,r*0.42),at+Vector2((i-1)*r*0.4,-r*0.95),Color("12a87e"),maxf(2,r*0.11),true)
