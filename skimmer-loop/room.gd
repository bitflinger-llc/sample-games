extends Node
## Everything Skimmer Loop says to other players, and hears back, goes
## through here and through Bitflinger.net. The rest of the game never calls
## it directly, so this file is the whole of the game's networking.
##
## Each player speaks for their own skimmer (`craft`, about 12 times a second)
## and for their own finish (`finish`). The host, the lowest seat in the room,
## runs the race (`race`: countdown, racers, finish order) and says so twice a
## second, so a late joiner picks it up and a new host can carry on if the
## host leaves.

signal started                                                  # in the room; people() has everyone
signal person_in(seat: int, who: String, avatar: int)
signal person_out(seat: int)
signal craft_heard(seat: int, at: Vector3, heading: float, speed: float, lap: int)
signal race_heard(seat: int, race: Dictionary)
signal finish_heard(seat: int, round_number: int, seconds: float)
signal emote_heard(seat: int, id: int)
signal closed(why: String)

const EMOTE_COUNT := 8
const REASONS := ["unkind", "cheating", "name", "other"]
const PHASES := ["wait", "count", "go", "done"]

var inside := false


func _ready() -> void:
	Bitflinger.net.connected.connect(_on_connected)
	Bitflinger.net.joined.connect(func(player: Dictionary) -> void:
		person_in.emit(player.seat, player.name, player.avatar))
	Bitflinger.net.left.connect(func(seat: int) -> void: person_out.emit(seat))
	Bitflinger.net.received.connect(_on_received)
	Bitflinger.net.emoted.connect(func(seat: int, id: int) -> void: emote_heard.emit(seat, id))
	Bitflinger.net.ended.connect(func(why: String) -> void:
		inside = false
		closed.emit(why))


## Joins the room matchmaking found, or a practice room on this device.
func open() -> bool:
	return Bitflinger.net.join()


func online() -> bool:
	return Bitflinger.net.is_online()


func practice() -> bool:
	return Bitflinger.net.is_practice()


func seat() -> int:
	return Bitflinger.net.my_seat()


## Everyone in the room: [{seat, name, avatar, me}]. In practice the pretend
## partner is left out: it only copies you, so it doesn't race.
func people() -> Array:
	var out := []
	for player in Bitflinger.net.players():
		if practice() and player.seat != seat():
			continue
		out.append({"seat": player.seat, "name": player.name, "avatar": player.avatar, "me": player.me})
	return out


## The practice partner's seat, or -1 online.
func echo_seat() -> int:
	if not practice() or not inside:
		return -1
	for player in Bitflinger.net.players():
		if not player.me:
			return player.seat
	return -1


## The lowest seat in the room runs the race.
func host() -> int:
	var lowest := seat()
	for player in people():
		lowest = mini(lowest, player.seat)
	return lowest


func send_craft(at: Vector3, heading: float, speed: float, lap: int) -> bool:
	if not inside:
		return false
	return Bitflinger.net.send("craft", {
		"at": Vector2(clampf(at.x, -400, 400), clampf(at.z, -400, 400)),
		"heading": wrapf(heading, -PI, PI),
		"speed": clampf(speed, -20, 80),
		"lap": clampi(lap, 0, 9),
	})


## `race`: {round, phase, clock, laps, racers, order, times}. Only seats go
## out: bots live on the host's device alone.
func send_race(race: Dictionary) -> bool:
	if not inside:
		return false
	var racers := []
	for id in race.racers:
		if id < 8:
			racers.append(id)
	var order := []
	var times := []
	for i in race.order.size():
		if race.order[i] < 8:
			order.append(race.order[i])
			times.append(clampi(int(race.times[i] * 10.0), 0, 9999))
	return Bitflinger.net.send("race", {
		"round": clampi(race.round, 0, 9999),
		"phase": race.phase,
		"clock": clampf(race.clock, 0, 999),
		"laps": clampi(race.laps, 1, 9),
		"racers": racers,
		"order": order,
		"times": times,
	})


func send_finish(round_number: int, seconds: float) -> bool:
	if not inside:
		return false
	return Bitflinger.net.send("finish", {"round": clampi(round_number, 0, 9999), "seconds": clampf(seconds, 0, 999)})


func emote(id: int) -> bool:
	return inside and Bitflinger.net.emote(id)


func report(who: int, reason: String) -> bool:
	return inside and Bitflinger.net.report(who, reason)


func block(who: int) -> bool:
	return inside and Bitflinger.net.block(who)


func close() -> void:
	inside = false
	Bitflinger.net.leave()


func _on_connected() -> void:
	inside = true
	started.emit()


func _on_received(from: int, kind: String, data: Dictionary) -> void:
	match kind:
		"craft":
			craft_heard.emit(from, Vector3(data.at.x, 0, data.at.y), data.heading, data.speed, data.lap)
		"race":
			var times := []
			for tenths in data.times:
				times.append(tenths / 10.0)
			race_heard.emit(from, {"round": data.round, "phase": data.phase, "clock": data.clock, "laps": data.laps,
				"racers": data.racers, "order": data.order, "times": times})
		"finish":
			finish_heard.emit(from, data.round, data.seconds)
