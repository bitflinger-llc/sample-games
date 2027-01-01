extends Node
## Plays the rest of the year: the beats in campaign.gd and the quests in
## quests.gd, from the grounds and back to them. It keeps which beat is being
## played. What has been done and said is kept with the rest of the story's
## `_told`, as "beat:<id>", "quest:<id>" and so on.

const Campaign := preload("res://layers/kinesis/campaign.gd")
const Quests := preload("res://layers/kinesis/quests.gd")
const Cast := preload("res://layers/kinesis/cast.gd")
const Build := preload("res://layers/kinesis-kit/build.gd")

## Where the pod stands about in the grounds, whoever isn't being played.
const ABOUT := [Vector3(-3.4, 0, 3.6), Vector3(3.2, 0, 3.4), Vector3(-5.6, 0, 0.4), Vector3(5.4, 0, -0.6), Vector3(-2.6, 0, -4.4), Vector3(2.8, 0, -4.8), Vector3(-7.0, 0, -3.0)]
## Where they stand in the boathouse when everyone is in it.
const HOME := [Vector3(-1.6, 0, 1.6), Vector3(-0.2, 0, 2.2), Vector3(1.2, 0, 1.8), Vector3(-1.8, 0, -1.4), Vector3(1.6, 0, -1.4), Vector3(0.0, 0, -2.0), Vector3(2.6, 0, 0.4)]

var story: Node
## The beat or quest being played, or "" in the grounds.
var beat := ""
var _node: Node3D


func _ready() -> void:
	Variations.set_rule("wrenfield.after_place", "")
	Variations.set_rule("wrenfield.talk", true)
	Variations.set_rule("wrenfield.doors", {})
	Variations.set_rule("kinesis.orders", ["greenhouse", "lab", "fog"])
	Variations.event.connect(_heard)


func _now() -> Dictionary:
	return of(beat)


static func of(id: String) -> Dictionary:
	return Quests.ALL[id] if Quests.has(id) else Campaign.BEATS.get(id, {})


func _told() -> Dictionary:
	return story._told


func done(id: String) -> bool:
	return _told().has("beat:" + id)


## Whether everything that comes before `id` is done.
func ready_for(id: String) -> bool:
	return of(id).after.all(done)


## The beats of the year that can be played now, in order.
func open_beats() -> Array:
	return Campaign.ORDER.filter(func(id: String) -> bool: return not done(id) and ready_for(id))


func over() -> bool:
	return Campaign.ORDER.all(done)


func chapter() -> String:
	for id in Campaign.ORDER:
		if not done(id):
			return Campaign.BEATS[id].chapter
	return "after"


## The first day has ended.
func begin() -> void:
	beat = ""
	# They have all been living in one room since September.
	for id in Cast.ORDER:
		story._meet(id)
	refresh()
	Variations.emit_event("go", {"room": "grounds"})


## A save has been opened. The room it opens in comes next.
func pick_up(was: String) -> void:
	beat = was if not of(was).is_empty() else ""
	if story._phase == "year":
		refresh()


## Tells the kit and the campus how things stand: the day, the Planner,
## which doors are open and whose corner has something in it.
func refresh() -> void:
	if story._phase != "year":
		return
	var now := chapter()
	Variations.set_rule("kinesis.day", Campaign.CHAPTERS[now].day)
	Variations.set_rule("wrenfield.season", Campaign.CHAPTERS[now].season)
	var doors := {}
	var marks := {}
	var tasks := [{"id": "first", "text": "The first day of classes", "done": true}]
	for key in Campaign.CHAPTERS:
		var all: Array = Campaign.ORDER.filter(func(id: String) -> bool: return Campaign.BEATS[id].chapter == key)
		if all.all(done):
			tasks.append({"id": "chapter:" + key, "text": Campaign.CHAPTERS[key].name, "done": true})
			continue
		for id in all:
			# A beat that follows on from another isn't given away before it.
			if done(id) or ready_for(id):
				tasks.append({"id": id, "text": Campaign.BEATS[id].task, "done": done(id)})
		break
	for id in Campaign.ORDER:
		if done(id) and over() and not Campaign.BEATS[id].get("talk", false):
			doors[Campaign.BEATS[id].room] = "Look in: " + str(story.PLACES[Campaign.BEATS[id].room])
	for id in open_beats():
		doors[Campaign.BEATS[id].room] = Campaign.BEATS[id].door
		marks[Campaign.BEATS[id].room] = "main"
	var nooks := {}
	for id in Quests.ORDER:
		if done(id):
			tasks.append({"id": "quest:" + id, "text": Quests.ALL[id].task, "done": true, "side": true})
		elif ready_for(id):
			nooks[id] = Quests.ALL[id].corner
			if _told().has("quest:" + id):
				tasks.append({"id": "quest:" + id, "text": Quests.ALL[id].task, "done": false, "side": true, "now": beat == id})
	if over():
		doors["trials"] = "Run the Winter Trials again"
	Variations.set_rule("wrenfield.doors", doors)
	Variations.set_rule("wrenfield.marks", marks)
	Variations.set_rule("wrenfield.nooks", nooks)
	Variations.emit_event("plan", {"tasks": tasks})


## Someone has come into `room`. Returns false for one of the first day's.
func entered(room: String, node: Node3D) -> bool:
	if story._phase != "year":
		return false
	_node = node
	if room == "grounds":
		beat = ""
		refresh()
		_gather_round(ABOUT, Cast.ORDER)
		if story._once("grounds"):
			_say([
				"Behind the main house there's a lawn with a sundial in it, and a door in every wall.",
				["Bo", "Everyone cuts through here. If you want one of us, we'll be about."],
				["Imani", "Yellow marks are what's next. Blue ones are somebody's own business. They'll keep, if you're busy."],
			], "grounds")
		elif over() and story._once("ended"):
			Variations.emit_event("finish", {"label": "Freshman year complete"})
			Variations.emit_event("campaign.done", {})
			_say([
				"That's the year. The grounds are open, and so is every door in the school. Anything blue is still waiting for you, if you'd like it.",
				"Thank you for playing.",
			], "ended")
		return true
	if _now().is_empty() or _now().room != room:
		beat = _playable_in(room)
	if beat == "":
		# Somewhere from earlier in the year, looked in on again.
		if node.has_meta("plan"):
			return true
		return false
	var now := _now()
	if now.get("talk", false):
		_gather_round(HOME, now.who)
	else:
		# A favour is the turn of whoever it's for. Otherwise whoever is
		# being played stays, if they came.
		var lead: String = now.get("whose", story._you)
		if not now.who.has(lead):
			lead = now.who[0]
		if lead != story._you:
			Variations.emit_event("become", {"id": lead})
		_line_up(now.who)
	if now.has("then") or now.get("chapter", "") == "clock" or _chained(beat):
		# There is no strolling back across the lawn in the middle of this.
		node.spots = node.spots.filter(func(spot: Dictionary) -> bool: return spot.id != "back")
	if Quests.has(beat):
		refresh()
	for one in now.get("people", []):
		Build.person(node, one.at, one.yaw, Campaign.PEOPLE[one.as].tall, Campaign.PEOPLE[one.as])
	if story._once("load:" + beat):
		_load(now.get("load", {}))
	for id in now.get("learn", []):
		Variations.emit_event("learn", {"id": id})
	if not _told().has("heard:beat:" + beat):
		_say(now.intro, "beat:" + beat)
	elif now.get("talk", false):
		_finish()
	return true


## Whether `id` is what another beat leads straight on to.
func _chained(id: String) -> bool:
	return Campaign.BEATS.values().any(func(one: Dictionary) -> bool: return one.get("then", "") == id)


func _playable_in(room: String) -> String:
	for id in open_beats() + Quests.ORDER.filter(func(one: String) -> bool: return _told().has("quest:" + one) and not done(one)):
		if of(id).room == room:
			return id
	return ""


func _load(slots: Dictionary) -> void:
	for who in slots:
		for i in 2:
			Variations.emit_event("equip", {"student": who, "slot": i, "id": slots[who][i]})


## Puts the others who are here just behind whoever came in.
func _line_up(who: Array) -> void:
	var at: Vector3 = _node.entrance
	var i := 0
	for id in who:
		if id != story._you:
			Variations.emit_event("join", {"id": id, "at": at + Vector3(0.1 - 0.5 * (i % 2), 0, [1.1, -1.1, 2.0, -2.0][i % 4]), "yaw": _node.entrance_yaw})
			i += 1


func _gather_round(places: Array, who: Array) -> void:
	var i := 0
	for id in who:
		if id != story._you and i < places.size():
			var at: Vector3 = places[i]
			Variations.emit_event("join", {"id": id, "at": at, "yaw": atan2(at.x, at.z)})
			i += 1


## Someone used `spot` in `room`. Returns true if that was the year's.
func used(room: String, spot: String) -> bool:
	if room == "grounds" and spot.begins_with("nook:"):
		var id := spot.trim_prefix("nook:")
		if done(id) or not ready_for(id):
			return true
		var ask: Array = Quests.ALL[id].offer
		if _told().has("quest:" + id):
			var last: Dictionary = ask[-1].duplicate()
			last.text = Quests.ALL[id].later[0][1]
			last.then = [[], []]
			ask = [last]
		_say(ask, "offer:" + id)
		return true
	return room == "grounds" or beat != "" or _node.has_meta("plan")


func _heard(what: String, payload: Dictionary) -> void:
	if story == null or story._phase != "year":
		return
	match what:
		"place.left":
			_left(str(payload.get("room", "")), str(payload.get("by", "")))
		"place.step":
			_stepped(str(payload.get("step", "")))
		"place.sat":
			var spot := str(payload.get("spot", ""))
			var lines: Variant = _now().get("sat", {}).get(spot, [])
			if (lines as Array).is_empty():
				Variations.emit_event("place.talked", {"spot": spot})
			else:
				_say(lines, "sat:" + spot)
		"order.asked":
			var id := str(payload.get("id", ""))
			var order: Dictionary = _now().get("orders", {}).get(id, {})
			if order.is_empty():
				Variations.emit_event("order.set", {"id": id})
			else:
				_say(order.lines, "order:" + id)
		"place.heard":
			_toast("A board creaks. Everyone looks round. You go back, and try to look like somebody reading.", 4.5)
		"place.early":
			_toast(str(_now().get("early", "Too soon. It goes back to where it was. Red is wait, amber is and, green is throw.")), 4.5)
		"place.uneven":
			_toast("One wrist got ahead of the other, and both hands gripped. Keep them level, and go again.", 4.5)
		"place.lost":
			_toast("That way comes back on itself. A Trace shows the right one.", 4.0)
		"place.wet":
			_toast("In up to the neck, and hauled out by the collar. Ice only holds where there's something under it.", 5.0)
		"place.wrong":
			_toast(str(_now().get("wrong", "That isn't it.")), 5.0)
		"panel.missed":
			_toast("Its lamps were dim. Write while they're bright.", 3.0)
		"lever.early":
			_toast("Not that one yet." if beat == "greenhouse" or beat == "machinehall" else "Not yet. Wait for green.", 3.0)
		"lever.stuck":
			_toast("It's rusted solid. Hold Excite on it until it frees.", 3.5)
		"floe.tore":
			_toast("The ice tears as it forms. There's nothing under it there.", 3.0)
		"ram.shut":
			_toast("It shuts, and opens again. A Lean holds it, for a while.", 4.0)
		"thing.anchored":
			if story._once("anchored"):
				_toast("That one goes on by itself now. Walk away from it. Two at once, and no more.", 5.0)
		"student.winded":
			if _now().has("who"):
				_toast("Too much, too fast. Get your breath. What's done here stays done.", 5.0)


func _stepped(step: String) -> void:
	Variations.emit_event("gather", {})
	var now := _now()
	if now.is_empty():
		return
	_load(now.get("reload", {}).get(step, {}))
	var says: Variant = now.get("steps", {}).get(step, null)
	if says is String:
		_toast(says, 6.0)
	elif says is Array:
		_say(says, "step:" + step)


## Out of a room, through the door at the end or back the way they came.
func _left(room: String, by: String) -> void:
	if room == "grounds":
		var to := by.trim_prefix("to:")
		if over() and to == "trials":
			Variations.emit_event("room.forget", {"room": "trials"})
			Variations.emit_event("go", {"room": "trials"})
			return
		beat = _playable_in(to)
		Variations.emit_event("go", {"room": to})
		return
	if by == "back" or beat == "":
		beat = ""
		Variations.emit_event("go", {"room": "grounds"})
		return
	_say(_now().outro, "outro:" + beat)


## The end of a talk that was the year's. Returns false if it wasn't.
func said(tag: String, picks: Array) -> bool:
	if story._phase != "year":
		return false
	var kind := tag.get_slice(":", 0)
	var id := tag.get_slice(":", 1)
	match kind:
		"beat":
			_told()["heard:" + tag] = true
			if _now().get("talk", false):
				_remember("intro", picks)
				_finish()
				return true
			_remember("intro", picks)
		"sat":
			_remember(id, picks)
			Variations.emit_event("place.talked", {"spot": id})
		"order":
			var order: Dictionary = _now().get("orders", {}).get(id, {})
			if not picks.is_empty() and int(picks[-1]) == int(order.get("right", 0)):
				Variations.emit_event("order.set", {"id": id})
			else:
				_toast(str(order.get("wrong", "")), 5.0)
		"outro":
			_remember("outro", picks)
			_finish()
			return true
		"offer":
			_told()["quest:" + id] = true
			refresh()
			if not picks.is_empty() and int(picks[0]) == 0:
				beat = id
				Variations.emit_event("go", {"room": Quests.ALL[id].room})
				return true
			_toast("Noted in the Planner as optional. It'll keep.", 4.0)
		"grounds":
			_toast("The way on has a yellow mark. {swap} walks as anyone here.", 6.0)
		"ended", "step", "":
			pass
		_:
			return false
	Variations.emit_event("checkpoint", {})
	return true


## Keeps what was answered, as "pick:<beat>:<where>:<which>".
func _remember(where: String, picks: Array) -> void:
	for i in picks.size():
		_told()["pick:%s:%s:%d" % [beat, where if i == 0 else "%s%d" % [where, i], int(picks[i])]] = true


## Which answer was given there, or -1.
func picked(id: String, where: String) -> int:
	for i in 4:
		if _told().has("pick:%s:%s:%d" % [id, where, i]):
			return i
	return -1


## The beat or quest being played is over: it is ticked and noted once, and
## the story goes on to the next, or back to the grounds.
func _finish() -> void:
	var id := beat
	var now := _now()
	if not done(id):
		_told()["beat:" + id] = true
		story._note(str(now.get("note", "")))
		if now.has("reward"):
			Variations.emit_event("give", now.reward)
			_toast("%s added to your Satchel" % str(now.reward.name), 4.0)
			Variations.emit_event("quest.done", {"id": id})
		else:
			Variations.emit_event("beat.done", {"id": id})
	beat = str(now.get("then", ""))
	refresh()
	Variations.emit_event("go", {"room": Campaign.BEATS[beat].room if beat != "" else "grounds"})


func _say(lines: Array, tag := "") -> void:
	story._say(Campaign.lines(lines), tag)


func _toast(text: String, seconds: float) -> void:
	Variations.emit_event("toast", {"text": text, "seconds": seconds})
