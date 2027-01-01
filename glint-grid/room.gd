extends Node
## The room: everything Glint Grid says to Bitflinger.net, and hears from it.
##
## The lowest seat in the room runs it. That device moves everyone and sends
## a `step` several times a second, with the whole grid as a `board` every two
## seconds, as a round starts and ends, and when someone joins. Everyone else
## sends a `dir` when they change the way they want to go. When the player
## running the room leaves, the next lowest seat carries on from the last step
## it heard.
##
## Three ways to play: online (the app found a room), practice (no room: the
## library's practice partner is in seat 1, and a bot steers it), and solo,
## when there is no room at all, or the room has closed.

signal changed()

const BOARD_EVERY := 2.0

var game: Node
var solo := false
var closed_because := ""
var blocked := {}

var _board_in := BOARD_EVERY


func open() -> void:
	var net = Bitflinger.net
	net.connected.connect(func() -> void: changed.emit())
	net.joined.connect(_on_joined)
	net.left.connect(_on_left)
	net.received.connect(_on_received)
	net.emoted.connect(func(seat: int, id: int) -> void: game.hud.bubble(seat, id))
	net.ended.connect(_on_ended)
	if not net.join():
		solo = true
	changed.emit()


## Play on alone against bots: the room closed, or there never was one.
func go_solo() -> void:
	Bitflinger.net.leave()
	solo = true
	closed_because = ""
	changed.emit()


func _process(delta: float) -> void:
	if runs_it() and not solo:
		_board_in -= delta
		if _board_in <= 0.0:
			send_board()


# --- Who is here -----------------------------------------------------------------

func me() -> int:
	return 0 if solo else Bitflinger.net.my_seat()


func connected() -> bool:
	return solo or Bitflinger.net.my_seat() >= 0


## True on the device that runs the room: the lowest seat in it.
func runs_it() -> bool:
	if solo:
		return true
	var seats := Bitflinger.net.players()
	return not seats.is_empty() and seats[0].me


func runner() -> int:
	if solo:
		return 0
	var seats := Bitflinger.net.players()
	return -1 if seats.is_empty() else int(seats[0].seat)


func has_seat(seat: int) -> bool:
	if solo:
		return seat == 0
	for p in Bitflinger.net.players():
		if p.seat == seat:
			return true
	return false


## People in the room, the practice partner counted.
func humans() -> int:
	return 1 if solo else Bitflinger.net.players().size()


## Not online: practice or solo. Bots fill the grid.
func offline() -> bool:
	return solo or Bitflinger.net.is_practice()


func is_practice() -> bool:
	return not solo and Bitflinger.net.is_practice()


## The practice partner only repeats what you send, so a bot steers it.
func bot_drives(seat: int) -> bool:
	return is_practice() and seat == 1 and runs_it()


func name_of(seat: int) -> String:
	if solo:
		return "You"
	for p in Bitflinger.net.players():
		if p.seat == seat:
			return "You" if p.me else str(p.name)
	return ""


## The other people in the room: {seat, name}. Bots aren't in it.
func others() -> Array:
	var out := []
	if solo:
		return out
	for p in Bitflinger.net.players():
		if not p.me:
			out.append({"seat": p.seat, "name": p.name})
	return out


# --- Sending ---------------------------------------------------------------------

func send_dir(dir: int) -> bool:
	if solo:
		return true
	return Bitflinger.net.send("dir", {"d": dir})


func send_step() -> void:
	if solo or Bitflinger.net.players().size() < 2:
		return
	Bitflinger.net.send("step", {
		"n": game.steps % 1000000000,
		"at": game.at,
		"bots": game.bots,
		"gem": game.gem,
		"burst": game.burst,
		"phase": game.phase,
		"left": clampi(ceili(game.left), 0, 600),
	})


func send_board() -> void:
	_board_in = BOARD_EVERY
	if solo or Bitflinger.net.players().size() < 2:
		return
	Bitflinger.net.send("board", {"cells": game.packed()})


func emote(id: int) -> bool:
	if solo:
		return true
	return Bitflinger.net.emote(id)


func report(seat: int, reason: String) -> bool:
	return not solo and Bitflinger.net.report(seat, reason)


func block(seat: int) -> bool:
	if not solo and Bitflinger.net.block(seat):
		blocked[seat] = true
		return true
	return false


# --- Hearing ---------------------------------------------------------------------

func _on_received(seat: int, kind: String, data: Dictionary) -> void:
	match kind:
		"dir":
			if runs_it():
				game.wants[seat] = data.d
		"step":
			# Only the one running the room says where everyone is. In practice
			# the partner repeats our own steps back: those are ignored here.
			if seat != runner() or runs_it():
				return
			game.steps = data.n
			var tiles: Array = data.at
			while tiles.size() < game.MOST:
				tiles.append(-1)
			var bots: Array = data.bots
			for i in game.MOST:
				game.bots[i] = bots[i] if i < bots.size() else 0
			game.left = data.left
			game.apply_step(tiles, data.gem, data.burst, data.phase)
		"board":
			if seat == runner() and not runs_it():
				game.unpack(data.cells)


func _on_joined(player: Dictionary) -> void:
	if runs_it():
		send_board()
	changed.emit()


func _on_left(seat: int) -> void:
	game.at[seat] = -1
	game.wants[seat] = 0
	changed.emit()


func _on_ended(reason: String) -> void:
	closed_because = reason
	solo = false
	changed.emit()
	game.hud.room_closed(reason)
