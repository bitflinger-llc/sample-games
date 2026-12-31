extends Node
## Four Abreast: a board game root. The size of the rack, the length of a
## winning line, the lessons, the puzzles and the league are all rules, and
## the `bot` slot takes a brain from a child.
##
## grid.gd is the rack as numbers, think.gd looks ahead in it, mind.gd is a
## bot choosing, rack.gd draws and listens, hud.gd is the words and buttons,
## content.gd the lessons, puzzles and opponents. This joins them: whose go
## it is, what a result means, and the save.

const Grid := preload("grid.gd")
const Think := preload("think.gd")
const Mind := preload("mind.gd")
const Rack := preload("rack.gd")
const Hud := preload("hud.gd")
const Content := preload("content.gd")

const SAVE_VERSION := 2
const QUICK := {"easy": "Easy", "normal": "Normal", "hard": "Hard"}
const PALE := Color("c9bfff")
const SILVER := Color("b9c2d6")

## What the game is waiting for.
enum { NOTHING, YOU, LANDING, THINKING, DONE, WRONG, LOOKING_BACK }

var grid := Grid.new()
var rack: Rack
var hud: Hud
var _mind := Mind.new()
var _think := Think.new()
var _state := NOTHING
var _pause := 0.0
var _chosen := -1                    # the bot's column, once it knows
var _say := ""
var _loud := false
var _asked := ""                     # a button that needs a second press
var _back_from := -1                 # which of your moves is being looked at
var _speaker: AudioStreamPlayer
var _tock: AudioStreamWAV
var _chime: AudioStreamWAV

# What is kept. `_game` is the game on the rack:
#   mode     "quick", "two", "lesson", "puzzle" or "league", and `id` within it
#   moves    the columns played, after a puzzle's own
#   points   games won by you and by the other side, and `games` finished
#   first    the side that starts, `result` "" until it is over
#   practice a hint or an undo was used, so it isn't counted
var _game := {}
var _kept := {}                      # games left part way, by mode and id
var _record := {}                    # quick level -> [won, lost, drawn]
var _lessons := []
var _puzzles := {}                   # id -> "gold" or "silver"
var _league := {}                    # id -> {beat, clean, lost}
var _sound := true
var _can_save := true


func _ready() -> void:
	Variations.set_rule("rack.size", [7, 6])
	Variations.set_rule("line.length", 4)
	Variations.set_rule("bot.care", 0.9)
	Variations.set_rule("bot.name", "The bot")
	Variations.set_rule("bot.about", "")
	Variations.set_rule("colours", {"back": "17141f", "rack": "4a3c96", "hole": "17141f", "you": "f6b93b", "bot": "e3386b", "ink": "f0ecfa"})
	Variations.set_rule("lessons", Content.lessons())
	Variations.set_rule("puzzles", Content.puzzles())
	Variations.set_rule("league", Content.league())
	Variations.save_part("four-abreast", _keep)
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_begin())


func _begin() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	rack = Rack.new()
	rack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rack)
	rack.picked.connect(_picked)
	rack.refused.connect(func(column: int) -> void: _tell("Column %d is full. Pick another." % (column + 1), true))
	hud = Hud.new()
	hud.tints = {1: rack.tint("you"), 2: rack.tint("bot")}
	add_child(hud)
	hud.chosen.connect(_chose)
	_speaker = AudioStreamPlayer.new()
	_speaker.volume_db = -14.0
	add_child(_speaker)
	_tock = _tone([330.0, 495.0], 0.07)
	_chime = _tone([660.0, 990.0, 1320.0], 0.5)
	get_viewport().size_changed.connect(_fit)
	_bring_back()
	Variations.emit_event("world.ready", {"rack": rack})


## A short struck note, made here so the layer needs no sound file.
func _tone(notes: Array, seconds: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(22050 * seconds)
	data.resize(count * 2)
	for i in count:
		var time := i / 22050.0
		var loud := 0.0
		for note in notes:
			loud += sin(TAU * note * time) / notes.size()
		data.encode_s16(i * 2, int(loud * minf(1.0, i / 60.0) * pow(1.0 - float(i) / count, 3.0) * 22000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	wave.data = data
	return wave


func _play_sound(sound: AudioStreamWAV) -> void:
	if _sound:
		_speaker.stream = sound
		_speaker.play()


func _fit() -> void:
	if hud == null:
		return
	rack.fit(hud.fit(get_viewport().get_visible_rect().size))


# --- What is being played ---------------------------------------------------

func _list(rule: String) -> Array:
	var list: Variant = Variations.rule(rule, [])
	return list.filter(func(entry: Variant) -> bool: return entry is Dictionary) if list is Array else []


## The puzzles in one row: each with its set's words, and an id "set-place".
func _all_puzzles() -> Array:
	var out := []
	for i in _list("puzzles").size():
		var pack: Dictionary = _list("puzzles")[i]
		var each: Array = pack.get("each", pack.get("moves", []).map(func(moves: String) -> Dictionary: return {"moves": moves}))
		for j in each.size():
			var one: Dictionary = each[j].duplicate()
			for key in ["name", "about", "hint", "wins_in", "holds", "size", "line", "stones"]:
				if pack.has(key) and not one.has(key) and not (key in ["wins_in", "holds"] and (one.has("wins_in") or one.has("holds"))):
					one[key] = pack[key]
			one.id = "%d-%d" % [i + 1, j + 1]
			out.append(one)
	return out


## The facts of a game: its lesson, puzzle or opponent. Empty when there is
## no such thing, as when a save names an opponent this version dropped.
func _about(mode: String, id: String) -> Dictionary:
	var from := []
	match mode:
		"quick":
			if not _levels().has(id):
				return {}
			return {"id": id, "name": _levels()[id]}
		"two":
			return {"id": "", "name": "Two players"}
		"lesson":
			from = _list("lessons")
		"puzzle":
			from = _all_puzzles()
		"league":
			from = _list("league")
	for entry in from:
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## The strengths a quick game offers. A child's own bot has only its own.
func _levels() -> Dictionary:
	return QUICK if Variations.slot("bot").is_empty() else {"bot": str(Variations.rule("bot.name", "The bot"))}


func _key(mode: String, id: String) -> String:
	return mode + ":" + id


func _is_puzzle() -> bool:
	return _game.get("mode", "") in ["lesson", "puzzle"]


func _other() -> String:
	match str(_game.mode):
		"two": return "Player 2"
		"league": return str(_about("league", _game.id).get("name", "The bot"))
	return str(Variations.rule("bot.name", "The bot"))


func _you() -> String:
	return "Player 1" if _game.mode == "two" else "You"


## Opens a game: one left part way, or a new one.
func _open(mode: String, id: String, anew := false) -> void:
	_put_away()
	var key := _key(mode, id)
	var old: Variant = _kept.get(key)
	_kept.erase(key)
	if old is Dictionary and not anew and not _is_over_for_good(old):
		_game = old
		if _game.result != "":
			_fresh_game()
	else:
		_game = {"mode": mode, "id": id, "moves": [], "points": [0, 0], "games": 0, "first": 1, "result": "", "practice": false, "tries": 0, "hinted": false}
		_game.first = _starter()
	_set_up()


## Clears the rack for the next game of the same match or run.
func _fresh_game() -> void:
	_game.moves = []
	_game.result = ""
	_game.practice = false
	_game.looked = false
	_game.first = _starter()


func _put_away() -> void:
	if not _game.is_empty() and not _is_puzzle():
		_kept[_key(_game.mode, _game.id)] = _game
	_game = {}


func _is_over_for_good(game: Dictionary) -> bool:
	return game.mode == "league" and _match_won(game) != 0


func _starter() -> int:
	if _about(_game.mode, _game.id).get("first", "") == "bot":
		return 2
	return 1 + int(_game.games) % 2


## Puts the game on the rack, as far as it has got.
func _set_up() -> void:
	if not _is_puzzle() and _game.result != "" and _game.moves.is_empty():
		# The last game was given up, so there is nothing to look at.
		if _is_over_for_good(_game):
			_game.points = [0, 0]
			_game.games = 0
		_fresh_game()
	var facts := _about(_game.mode, _game.id)
	var size: Array = facts.get("size", Variations.rule("rack.size", [7, 6]))
	var line := int(facts.get("line", Variations.rule("line.length", 4)))
	var first := int(_game.first)
	var before := str(facts.get("moves", "")) if _is_puzzle() else ""
	if _is_puzzle():
		first = 1 if before.length() % 2 == 0 else 2
		_game.moves = []
		_game.result = ""
	grid.start(size, line, facts.get("stones", []), first)
	for letter in before:
		grid.drop(int(letter) - 1)
	for column in _game.moves:
		grid.drop(int(column))
	_chosen = -1
	_asked = ""
	_say = ""
	_loud = false
	hud.hide_card()
	rack.show_grid(grid)
	_fit()
	if _is_puzzle():
		_say = str(facts.get("say", facts.get("about", "")))
		_state = YOU
	elif grid.over():
		if _game.result == "":
			_count_result()
		_say = _result_words()
		_state = DONE
	else:
		_next_turn()
		if _game.moves.is_empty():
			_say = _opening_words(facts)
	_show()
	_save()


func _opening_words(facts: Dictionary) -> String:
	var need := "Line up %d to win." % grid.line
	if _game.mode == "two":
		return need + " Pass the screen after each counter."
	var about := str(facts.get("about", Variations.rule("bot.about", "")) if _game.mode == "league" else Variations.rule("bot.about", ""))
	return (about + " " if about != "" else "") + need


# --- Turns ------------------------------------------------------------------

func _next_turn() -> void:
	if grid.turn == 1 or _game.mode == "two":
		_state = YOU
		return
	_state = THINKING
	_pause = 0.35
	_chosen = -1
	var brain := _brain()
	if brain.is_valid():
		var open := grid.open()
		var answer: Variant = brain.call({"open": open, "across": grid.across, "down": grid.down, "cells": grid.cells.duplicate(), "would_win": grid.would_win})
		# A column that is full or off the rack is never played.
		if (answer is int or answer is float) and int(answer) in open:
			_chosen = int(answer)
			return
	_mind.begin(grid, _style())


## A child's brain: an opponent's own, or the one in the `bot` slot.
func _brain() -> Callable:
	if _game.mode == "league":
		var own: Variant = _about("league", _game.id).get("brain")
		return own if own is Callable else Callable()
	var slot := Variations.slot("bot")
	if slot.is_empty():
		return Callable()
	var brain: Variant = slot.build.call()
	return brain if brain is Callable else Callable()


func _style() -> Dictionary:
	if _game.mode == "league":
		return _about("league", _game.id).get("style", {})
	if _game.id == "hard":
		return {"ahead": 4, "wobble": 10}
	var care := float(Variations.rule("bot.care", 0.9)) * (0.5 if _game.id == "easy" else 1.0)
	return {"careful": 1.0} if randf() < care else {"sees_win": 0.0, "sees_block": 0.0}


func _picked(column: int) -> void:
	if _state != YOU or hud.card_open():
		return
	if _is_puzzle():
		_try(column)
	else:
		_play(column)


func _play(column: int) -> void:
	var side: int = grid.turn
	var row: int = grid.drop(column)
	if row < 0:
		return
	_game.moves.append(column)
	rack.fall(column, row)
	_state = LANDING
	_pause = 0.12
	_say = ""
	_loud = false
	Variations.emit_event("counter.dropped", {"by_you": side == 1, "column": column})
	_show()
	_save()


func _process(delta: float) -> void:
	if rack == null:
		return
	rack.live = _state == YOU and not hud.card_open()
	rack.side = grid.turn
	match _state:
		LANDING:
			if rack.settled():
				if _pause == 0.12:
					_play_sound(_tock)
				_pause -= delta
				if _pause <= 0.0:
					_landed()
		THINKING:
			_pause -= delta
			if _chosen < 0 and _mind.step():
				_chosen = _mind.column
			if _pause <= 0.0 and _chosen >= 0 and not hud.card_open():
				_play(_chosen)
		LOOKING_BACK:
			_look_back()


func _landed() -> void:
	if _is_puzzle():
		_judge()
	elif grid.over():
		_count_result()
		_say = _result_words()
		_state = DONE
		if grid.winner == 1:
			_play_sound(_chime)
		_show()
		_save()
	else:
		_next_turn()
		_show()


# --- Results ----------------------------------------------------------------

## Counts a finished game, once: `result` is kept with it.
func _count_result() -> void:
	_game.result = ["draw", "you", "bot"][grid.winner]
	_game.games = int(_game.games) + 1
	if grid.winner > 0:
		_game.points[grid.winner - 1] += 1
	if _game.mode == "quick" and not _game.practice:
		var tally: Array = _record.get(_game.id, [0, 0, 0])
		tally[[2, 0, 1][grid.winner]] += 1
		_record[_game.id] = tally
	Variations.emit_event("game.ended", {"result": _game.result})
	if _game.mode == "league" and _match_won(_game) != 0:
		var kept: Dictionary = _league.get(_game.id, {"beat": false, "clean": false, "lost": 0})
		var won := _match_won(_game) == 1
		if won:
			kept.beat = true
			kept.clean = kept.clean or int(_game.points[1]) == 0
		else:
			kept.lost = int(kept.lost) + 1
		_league[_game.id] = kept
		Variations.emit_event("match.ended", {"id": _game.id, "won": won, "points": _game.points.duplicate()})


## A match is the first to two. After five games, draws and all, whoever is
## ahead has it, and a level score goes to the opponent.
func _match_won(game: Dictionary) -> int:
	if int(game.points[0]) >= 2 or (int(game.games) >= 5 and int(game.points[0]) > int(game.points[1])):
		return 1
	return 2 if int(game.points[1]) >= 2 or int(game.games) >= 5 else 0


func _result_words() -> String:
	var words := "The rack is full. Nobody wins."
	if grid.winner == 1:
		words = "%s up %d." % [_you() + (" line" if _game.mode != "two" else " lines"), grid.won_by.size()]
	elif grid.winner == 2:
		words = "%s lines up %d." % [_other(), grid.won_by.size()]
	if _game.mode == "league":
		var facts := _about("league", _game.id)
		match _match_won(_game):
			1:
				words += " You beat %s, %d to %d." % [_other(), _game.points[0], _game.points[1]]
				if _game.points[1] == 0:
					words += " A clean sweep."
			2:
				words += " %s takes the match. %s" % [_other(), facts.get("tip", "")]
			_:
				if grid.winner == 2:
					words += " " + str(facts.get("tip", ""))
	elif _game.mode == "quick" and _game.practice:
		words += " That was practice, so it isn't in your record."
	return words


# --- Lessons and puzzles ----------------------------------------------------

## How many counters are left to win with.
func _left() -> int:
	return maxi(1, int(_about(_game.mode, _game.id).get("wins_in", 1)) - floori((_game.moves.size() + 1) / 2.0))


## Whether a column keeps to what the puzzle asks.
func _is_right(column: int) -> bool:
	var facts := _about(_game.mode, _game.id)
	if not _think.read(grid):
		return grid.would_win(column, 1) if facts.has("wins_in") else not grid.gives(column, 1)
	if facts.has("wins_in"):
		return _think.still_wins(column, _left())
	return not _think.then_loses(column, int(facts.get("holds", 1)))


func _try(column: int) -> void:
	_game.right = _is_right(column)
	_play(column)


func _judge() -> void:
	var facts := _about(_game.mode, _game.id)
	if grid.winner == 1 or (grid.turn == 2 and grid.winner == 0):
		if grid.winner == 1 or (_game.right and facts.has("holds")):
			_solved()
		elif grid.full():
			_wrong()
		else:
			_state = THINKING
			_pause = 0.3
			_chosen = _answer(_game.right)
	elif grid.over() or not _game.right:
		_wrong()
	else:
		_state = YOU
		var left := _left()
		_say = "Good. %s" % ("Now finish it." if left == 1 else "%d counters left." % left)
		_show()


## The other side's reply in a puzzle: the one that holds out longest, or
## the one that shows why a wrong move was wrong.
func _answer(right: bool) -> int:
	var open := grid.open()
	for side in [2, 1]:
		for column in open:
			if grid.would_win(column, side):
				return column
	if not _think.read(grid):
		return open[0]
	var facts := _about(_game.mode, _game.id)
	if facts.has("holds"):
		for count in range(1, int(facts.holds) + 1):
			for column in open:
				if _think.still_wins(column, count):
					return column
		return open[0]
	var left := _left()
	var best: int = open[0]
	var longest := -1
	for column in open:
		var holds := 0
		while holds < left and not _think.then_loses(column, holds + 1):
			holds += 1
		if holds > longest:
			longest = holds
			best = column
	return best


func _solved() -> void:
	_state = DONE
	_game.result = "you"
	var medal := "silver" if _game.hinted or int(_game.tries) > 0 else "gold"
	_say = "That's it." if _game.mode == "lesson" else ("Solved first time. Gold." if medal == "gold" else "Solved. Silver. Come back another day for gold.")
	if _about(_game.mode, _game.id).has("holds") and _game.mode == "puzzle":
		_say = "Held. " + _say
	if _game.mode == "lesson":
		if not _game.id in _lessons:
			_lessons.append(_game.id)
	elif _puzzles.get(_game.id, "") != "gold":
		_puzzles[_game.id] = medal
	_play_sound(_chime)
	Variations.emit_event("puzzle.solved", {"id": _game.id, "lesson": _game.mode == "lesson", "medal": medal})
	_show()
	_save()


func _wrong() -> void:
	_state = WRONG
	_game.tries = int(_game.tries) + 1
	_loud = true
	if grid.winner == 2:
		_say = "It lines up %d. Try another column." % grid.won_by.size()
	elif _about(_game.mode, _game.id).has("holds"):
		_say = "Now it can't be stopped. Try another column."
	else:
		_say = "It got out of that. Try another way."
	_show()
	_save()


# --- Help -------------------------------------------------------------------

func _hint() -> void:
	if _state != YOU:
		return
	if _is_puzzle():
		var idea := str(_about(_game.mode, _game.id).get("hint", ""))
		if not _game.hinted and idea != "" and _game.moves.is_empty():
			_game.hinted = true
			_tell(idea + " Press Hint again to see the column.")
			_save()
			return
		_game.hinted = true
		for column in grid.open():
			if _is_right(column):
				rack.marks = [column]
				_tell("Column %d." % (column + 1))
				break
		_save()
		return
	_game.practice = true
	var side: int = grid.turn
	var best := -1
	var why := ""
	for who in [side, 3 - side]:
		for column in grid.open():
			if best < 0 and grid.would_win(column, who):
				best = column
				why = "Column %d wins." if who == side else "Column %d. Block it."
	if best < 0 and _think.read(grid):
		var most := -99999
		for column in _middle_first():
			var worth: int = _think.worth(column, 4)
			if worth > most:
				most = worth
				best = column
		why = "Column %d looks best."
		if most > Think.WON:
			why = "Column %d. After that they can't stop you."
		elif most < -Think.WON:
			why = "Column %d lasts longest, but this one may be lost."
	if best < 0:
		best = _middle_first()[0]
		why = "Column %d looks best."
	rack.marks = [best]
	_tell((why % (best + 1)) + (" This game is practice now." if _game.mode == "quick" else ""))
	_save()


func _middle_first() -> Array:
	var open := grid.open()
	var middle := (grid.across - 1) / 2.0
	open.sort_custom(func(a: int, b: int) -> bool: return absf(a - middle) < absf(b - middle))
	return open


func _can_undo() -> bool:
	return _state == YOU and (_game.mode == "two" and not _game.moves.is_empty() or _game.mode == "quick" and _game.moves.size() >= 2)


func _undo() -> void:
	if not _can_undo():
		return
	for i in (1 if _game.mode == "two" else 2):
		grid.lift()
		_game.moves.pop_back()
	_game.practice = true
	rack.show_grid(grid)
	_tell("Taken back." + (" This game is practice now." if _game.mode == "quick" else ""))
	_save()


## After a loss: finds your last counter that turned a game you could hold
## into one you couldn't, looking at one of your moves each frame.
func _look_back() -> void:
	while _back_from >= 0:
		var before: Grid = grid.copy(_back_from)
		_back_from -= 1
		if before.turn != 1:
			continue
		if not _think.read(before):
			break
		var played: int = grid.moves[_back_from + 1]
		var best := -1
		var most := -99999
		for column in before.open():
			var worth: int = _think.worth(column, 5)
			if worth > most:
				most = worth
				best = column
		if most > -Think.WON and _think.worth(played, 5) < -Think.WON:
			rack.show_grid(before)
			rack.marks = [best]
			_state = DONE
			_say = "Here you played column %d, and after that it couldn't be stopped. Column %d would have held." % [played + 1, best + 1]
			_game.looked = true
			_show()
			return
		return
	_state = DONE
	_say = "It was a slow squeeze: no single counter lost it."
	_game.looked = true
	_show()


# --- Words and buttons ------------------------------------------------------

func _tell(words: String, loud := false) -> void:
	_say = words
	_loud = loud
	_show()


func _show() -> void:
	if _game.is_empty():
		return
	var facts := {"title": _title(), "say": _say, "loud": _loud, "done": _state in [DONE, WRONG]}
	match _state:
		DONE:
			facts.side = grid.winner
			facts.turn = "Solved" if _is_puzzle() else ("A draw" if grid.winner == 0 else ("You win" if grid.winner == 1 and _game.mode != "two" else "%s wins" % (_you() if grid.winner == 1 else _other())))
			if _is_puzzle():
				facts.side = 1
		WRONG:
			facts.side = 2
			facts.turn = "Not this time"
		LOOKING_BACK:
			facts.side = 2
			facts.turn = "Looking back"
		_:
			var side: int = grid.turn if _state != LANDING else 3 - grid.turn
			facts.side = side
			facts.turn = ("Player %d's go" % side if _game.mode == "two" else "Your go") if side == 1 or _game.mode == "two" else ("Its answer" if _is_puzzle() else "%s is thinking" % _other())
			if _state == LANDING and side == 1 and _game.mode != "two":
				facts.turn = "You"
			elif _state == LANDING and side == 2 and _game.mode != "two":
				facts.turn = "It" if _is_puzzle() else _other()
	if not _is_puzzle():
		facts.score = "%s %d   %s %d" % [_you(), _game.points[0], _other(), _game.points[1]]
	hud.show_panel(facts, _buttons())


func _title() -> String:
	var facts := _about(_game.mode, _game.id)
	match str(_game.mode):
		"quick": return "Quick game" + (", " + str(facts.name).to_lower() if _game.id != "bot" else "") + (", practice" if _game.practice else "")
		"lesson": return "Lesson %d of %d: %s" % [_place("lessons") + 1, _list("lessons").size(), facts.get("name", "")]
		"puzzle": return "Puzzle %s: %s" % [_game.id, facts.get("about", facts.get("name", ""))]
		"league":
			var played := int(_game.games) + (0 if _state == DONE or _state == LOOKING_BACK else 1)
			return "League: %s, game %d, first to two" % [facts.name, played]
	return "Two players"


func _place(rule: String) -> int:
	var list := _all_puzzles() if rule == "puzzles" else _list(rule)
	for i in list.size():
		if str(list[i].get("id", "")) == _game.id:
			return i
	return -1


func _buttons() -> Array:
	var menu := {"text": "Menu", "what": "menu"}
	match _state:
		WRONG:
			return [{"text": "Try again", "what": "retry", "main": true}, menu]
		LOOKING_BACK:
			return [menu]
		DONE:
			if _is_puzzle():
				var next := _next_puzzle()
				if next == "":
					return [{"text": "Meet the league" if _game.mode == "lesson" else "All puzzles", "what": "league" if _game.mode == "lesson" else "puzzles", "main": true}, menu]
				return [{"text": "Next", "what": "%s:%s" % [_game.mode, next], "main": true}, menu]
			var out := []
			if _game.mode == "league" and _match_won(_game) != 0:
				if _match_won(_game) == 1:
					out.append({"text": "League", "what": "league", "main": true})
				else:
					out.append({"text": "Play %s again" % _other(), "what": "rematch", "main": true})
			else:
				out.append({"text": "Next game" if _game.mode == "league" else "Play again", "what": "again", "main": true})
			out.append(menu)
			if grid.winner == 2 and _game.mode != "two":
				out.append({"text": "Back to the end", "what": "end"} if _game.get("looked", false) else {"text": "What went wrong?", "what": "why"})
			return out
	var play := []
	if _is_puzzle() or _game.mode != "league":
		play.append({"text": "Hint", "what": "hint", "off": _state != YOU})
	if _game.mode in ["quick", "two"]:
		play.append({"text": "Undo", "what": "undo", "off": not _can_undo()})
	elif _is_puzzle():
		play.append({"text": "From the start", "what": "retry", "off": _game.moves.is_empty() or _state != YOU})
	play.append(menu)
	return play


func _next_puzzle() -> String:
	var list := _list("lessons") if _game.mode == "lesson" else _all_puzzles()
	var i := _place("lessons" if _game.mode == "lesson" else "puzzles") + 1
	return str(list[i].id) if i > 0 and i < list.size() else ""


func _chose(what: String) -> void:
	var twice := _asked == what
	_asked = ""
	match what:
		"menu": _home()
		"back":
			hud.hide_card()
			_show()
		"hint": _hint()
		"undo": _undo()
		"why":
			_state = LOOKING_BACK
			_back_from = grid.moves.size() - 1
			_show()
		"end":
			_game.looked = false
			rack.show_grid(grid)
			_say = _result_words()
			_show()
		"retry": _set_up()
		"again":
			_fresh_game()
			_set_up()
		"rematch": _open("league", _game.id, true)
		"restart":
			if twice:
				if _game.mode == "league":
					# Giving up a game loses it.
					grid.winner = 2
					grid.won_by = []
					_count_result()
					_say = "You gave that one up." + (" %s takes the match." % _other() if _match_won(_game) == 2 else "")
					_state = DONE
					_game.moves = []
					hud.hide_card()
					_show()
					_save()
				else:
					_game.games = int(_game.games) + 1
					_chose("again")
			else:
				_asked = what
				_home()
		"quick":
			if _levels().size() == 1:
				_open("quick", _levels().keys()[0])
			else:
				_quick_card()
		"lessons": _lessons_card()
		"puzzles": _puzzles_card()
		"league": _league_card()
		"two": _open("two", "")
		"record": _record_card()
		"sound":
			_sound = not _sound
			_save()
			_home()
		"wipe":
			if twice:
				_record = {}
				_lessons = []
				_puzzles = {}
				_league = {}
				_kept = {}
				_game = {}
				_state = NOTHING
				_save()
				_set_table()
				_home()
			else:
				_asked = what
				_record_card()
		_:
			var parts := what.split(":")
			if parts.size() == 2 and not _about(parts[0], parts[1]).is_empty():
				_open(parts[0], parts[1])


func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	if event.is_action_pressed("ui_cancel"):
		if not hud.card_open():
			_home()
		elif not _game.is_empty():
			_chose("back")
	elif event is InputEventKey and event.pressed and not event.echo and not hud.card_open():
		if event.keycode == KEY_H and _game.get("mode", "") != "league":
			_hint()
		elif event.keycode in [KEY_U, KEY_Z]:
			_undo()


# --- Cards ------------------------------------------------------------------

func _home() -> void:
	var rows := []
	if not _game.is_empty():
		var here := [{"text": "Back to the game", "what": "back", "main": true}]
		if _state in [YOU, THINKING, LANDING] and not _is_puzzle() and not _game.moves.is_empty():
			var words := "Give up this game" if _game.mode == "league" else "Start again"
			here.append({"text": "Press again: " + words.to_lower() if _asked == "restart" else words, "what": "restart"})
		rows.append({"columns": here.size(), "buttons": here})
	var fresh := _game.is_empty() and _record.is_empty() and _lessons.is_empty()
	var solved := _all_puzzles().filter(func(one: Dictionary) -> bool: return _puzzles.has(one.id)).size()
	var beaten := _list("league").filter(func(one: Dictionary) -> bool: return _league.get(one.id, {}).get("beat", false)).size()
	var list := [{"text": "Quick game" if _levels().size() > 1 else "Play %s" % _levels().values()[0], "what": "quick", "main": fresh}]
	if not _list("lessons").is_empty():
		list.append({"text": "Lessons  %d of %d" % [_lessons.size(), _list("lessons").size()], "what": "lessons"})
	if not _all_puzzles().is_empty():
		list.append({"text": "Puzzles  %d of %d" % [solved, _all_puzzles().size()], "what": "puzzles"})
	if not _list("league").is_empty():
		list.append({"text": "League  %d of %d" % [beaten, _list("league").size()], "what": "league"})
	list.append({"text": "Two players", "what": "two"})
	list.append({"text": "Record", "what": "record"})
	list.append({"text": "Sound is %s" % ("on" if _sound else "off"), "what": "sound"})
	rows.append({"columns": 2, "buttons": list})
	var lines := []
	if fresh:
		lines.append(["Take turns to drop a counter. Line up four across, up or aslant before the other side does.", 17, PALE])
	if not _can_save:
		lines.append(["This slot was saved by a newer version, so nothing you do now is kept.", 15, Jewel.CITRINE])
	elif Variations.save_slot() == 0:
		lines.append(["Nothing is saved here, so your progress goes when you leave.", 15, PALE])
	hud.show_card(_layer_name(), lines, rows)


## A game of this kind that has been started and not finished, or nothing.
func _going(mode: String, id: String) -> Dictionary:
	var game: Dictionary = _game if _game.get("mode", "") == mode and _game.id == id else _kept.get(_key(mode, id), {})
	if game.is_empty() or _is_over_for_good(game):
		return {}
	if mode == "league":
		return game if int(game.games) > 0 or not game.moves.is_empty() else {}
	return game if game.result == "" and not game.moves.is_empty() else {}


## The name of the game being played, which may be a child of this one.
func _layer_name() -> String:
	var top: Dictionary = Variations.layers[-1].get("manifest", {}) if not Variations.layers.is_empty() else {}
	return str(top.get("name", "Four Abreast"))


func _back_row() -> Dictionary:
	return {"buttons": [{"text": "Back", "what": "menu"}]}


func _quick_card() -> void:
	var rows := []
	for id in _levels():
		var tally: Array = _record.get(id, [0, 0, 0])
		var on := not _going("quick", id).is_empty()
		rows.append({"buttons": [{"text": "%s%s\nWon %d, lost %d, drawn %d" % [_levels()[id], ", carry on" if on else "", tally[0], tally[1], tally[2]], "what": "quick:" + id, "main": id == "normal"}]})
	rows.append(_back_row())
	hud.show_card("Quick game", [["You take turns to go first. Hints and undo turn a game into practice.", 16, PALE]], rows)


func _lessons_card() -> void:
	var buttons := []
	for one in _list("lessons"):
		buttons.append({"text": str(one.get("name", one.id)), "what": "lesson:" + str(one.id), "edge": Jewel.EMERALD if one.id in _lessons else Color.TRANSPARENT})
	hud.show_card("Lessons", [["Six short positions. A green edge means done.", 16, PALE]] if buttons.size() == 6 else [["A green edge means done.", 16, PALE]], [{"columns": 2, "buttons": buttons}, _back_row()])


func _puzzles_card() -> void:
	var rows := []
	var buttons := []
	var heading := ""
	for one in _all_puzzles():
		var words := "%s. %s" % [one.get("name", ""), one.get("about", "")]
		if words != heading:
			heading = words
			buttons = []
			rows.append({"words": words})
			rows.append({"columns": 6, "buttons": buttons})
		var medal: String = _puzzles.get(one.id, "")
		buttons.append({"text": one.id.get_slice("-", 1), "what": "puzzle:" + one.id, "edge": Jewel.CITRINE if medal == "gold" else (SILVER if medal != "" else Color.TRANSPARENT)})
	rows.append(_back_row())
	hud.show_card("Puzzles", [["Gold edge: solved first time with no hint. Silver: solved.", 16, PALE]], rows)


## An opponent opens when the one before is beaten, or has beaten you twice.
func _is_open(place: int) -> bool:
	if place == 0:
		return true
	var before: Dictionary = _league.get(_list("league")[place - 1].id, {})
	return before.get("beat", false) or int(before.get("lost", 0)) >= 2


func _league_card() -> void:
	var buttons := []
	var list := _list("league")
	for i in list.size():
		var id := str(list[i].id)
		var kept: Dictionary = _league.get(id, {})
		var words := "%d  %s" % [i + 1, list[i].get("name", id)]
		var going := _going("league", id)
		if not going.is_empty():
			words += "\n%d to %d so far" % [going.points[0], going.points[1]]
		elif kept.get("beat", false):
			words += "\nClean sweep" if kept.clean else "\nBeaten"
		elif not _is_open(i):
			words += "\nNot yet"
		elif int(kept.get("lost", 0)) > 0:
			words += "\nLost to %d time%s" % [kept.lost, "" if kept.lost == 1 else "s"]
		buttons.append({"text": words, "what": "league:" + id, "off": not _is_open(i), "main": _is_open(i) and not kept.get("beat", false),
			"edge": Jewel.CITRINE if kept.get("clean", false) else (SILVER if kept.get("beat", false) else Color.TRANSPARENT)})
	hud.show_card("League", [["Each match is first to two. Beat one to open the next. If someone beats you twice, you may move on and come back. There are no hints here.", 16, PALE]], [{"columns": 2, "buttons": buttons, "size": 16}, _back_row()])


func _record_card() -> void:
	var lines := []
	for id in _levels():
		var tally: Array = _record.get(id, [0, 0, 0])
		lines.append(["%s: won %d, lost %d, drawn %d" % [_levels()[id], tally[0], tally[1], tally[2]], 17, Jewel.PEARL])
	lines.append(["Puzzles: %d gold, %d silver, of %d" % [_puzzles.values().count("gold"), _puzzles.values().count("silver"), _all_puzzles().size()], 17, Jewel.PEARL])
	lines.append(["League: %d beaten, %d with a clean sweep, of %d" % [_league.values().filter(func(one: Dictionary) -> bool: return one.beat).size(), _league.values().filter(func(one: Dictionary) -> bool: return one.clean).size(), _list("league").size()], 17, Jewel.PEARL])
	hud.show_card("Record", lines, [{"buttons": [{"text": "Press again to clear everything" if _asked == "wipe" else "Clear everything", "what": "wipe"}]}, _back_row()])


# --- The save ---------------------------------------------------------------

func _keep() -> Variant:
	if not _can_save:
		return Variations.loaded("four-abreast")
	return {"version": SAVE_VERSION, "game": _game.duplicate(true), "kept": _kept.duplicate(true), "record": _record.duplicate(true),
		"lessons": _lessons.duplicate(), "puzzles": _puzzles.duplicate(), "league": _league.duplicate(true), "sound": _sound}


func _save() -> void:
	if not _can_save:
		return
	var words := "Four in a row"
	if not _game.is_empty():
		words = _title()
	Variations.checkpoint(words)


## An empty rack behind the menu.
func _set_table() -> void:
	grid.start(Variations.rule("rack.size", [7, 6]), int(Variations.rule("line.length", 4)))
	rack.show_grid(grid)
	hud.show_panel({"title": _layer_name()}, [])
	_fit()


func _bring_back() -> void:
	var saved: Variant = Variations.loaded("four-abreast")
	_set_table()
	if saved is Dictionary:
		if _number(saved.get("version")) > SAVE_VERSION:
			_can_save = false
		else:
			_read(saved)
	if _game.is_empty():
		_home()
	else:
		_set_up()


func _number(value: Variant, other := 0) -> int:
	return int(value) if value is int or value is float else other


## Takes what can be used from a save, and leaves what can't.
func _read(saved: Dictionary) -> void:
	_sound = saved.get("sound", true) != false
	if saved.get("record") is Dictionary:
		for id in saved.record:
			var tally: Variant = saved.record[id]
			if tally is Array and tally.size() == 3:
				_record[str(id)] = tally.map(func(count: Variant) -> int: return maxi(0, _number(count)))
	if saved.get("lessons") is Array:
		for id in saved.lessons:
			if not _about("lesson", str(id)).is_empty() and not str(id) in _lessons:
				_lessons.append(str(id))
	if saved.get("puzzles") is Dictionary:
		for id in saved.puzzles:
			if str(saved.puzzles[id]) in ["gold", "silver"] and not _about("puzzle", str(id)).is_empty():
				_puzzles[str(id)] = str(saved.puzzles[id])
	if saved.get("league") is Dictionary:
		for id in saved.league:
			var one: Variant = saved.league[id]
			if one is Dictionary and not _about("league", str(id)).is_empty():
				_league[str(id)] = {"beat": one.get("beat") == true, "clean": one.get("clean") == true, "lost": maxi(0, _number(one.get("lost")))}
	if saved.get("kept") is Dictionary:
		for key in saved.kept:
			var game := _read_game(saved.kept[key])
			if not game.is_empty():
				_kept[_key(game.mode, game.id)] = game
	_game = _read_game(saved.get("game"))


func _read_game(from: Variant) -> Dictionary:
	if not from is Dictionary or _about(str(from.get("mode", "")), str(from.get("id", ""))).is_empty():
		return {}
	var points: Array = from.points if from.get("points") is Array and from.points.size() == 2 else [0, 0]
	var moves: Array = from.moves if from.get("moves") is Array else []
	return {"mode": str(from.mode), "id": str(from.id), "moves": moves.map(func(column: Variant) -> int: return _number(column, -1)),
		"points": points.map(func(count: Variant) -> int: return maxi(0, _number(count))), "games": maxi(0, _number(from.get("games"))),
		"first": 2 if _number(from.get("first")) == 2 else 1, "result": str(from.get("result", "")) if str(from.get("result", "")) in ["you", "bot", "draw"] else "",
		"practice": from.get("practice") == true, "tries": maxi(0, _number(from.get("tries"))), "hinted": from.get("hinted") == true}
