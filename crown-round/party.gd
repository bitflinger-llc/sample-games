extends Control
## The rules of the party: whose turn it is, what a space does, the contests
## and who wins them, and what is kept in the save. `board.gd` builds on this
## and draws it.
##
## `_state` says what the players are looking at. The states in SAFE are the
## ones a party can be picked up from: each has nothing half done.

const Boards := preload("res://layers/crown-round/boards.gd")
const PartyGame := preload("res://layers/crown-round/party_game.gd")
const Chime := preload("res://layers/crown-round/chime.gd")
const Kept := preload("res://layers/crown-round/kept.gd")

const SAVE_VERSION := 1
const SAFE := ["arrive", "spin", "landed", "intro", "ready", "result", "leave", "tie", "over"]
const FORMATS := ["quick", "half", "festival"]
const WHEEL := [0, 3, 1, 4, 0, 8]
const WHEEL_COST := 2
const CHARM_COST := 3
const JEWEL_COST := 5
const JEWEL_WORTH := 9
const THRONE := 5
const LANTERN := 2
const MEDAL := 3
const HOP := 0.3

# What a party is.
var spaces: Array = []
var places: Array[int] = []
var stars: Array[int] = []
var faces: Array[int] = []
var format := "quick"
var relaxed := false
var teams := false
var crowns: Array[int] = []      # won since this group sat down
var charms: Array[String] = []
var jewels: Array[bool] = []
var medals: Array[int] = []
var history: Array = []

var _state := "setup"
var _built := {}
var _plan := {}
var _board := 0
var _round := 1
var _player := 0
var _played := 0                 # contests so far, which turns who goes first
var _lit := {}                   # lantern space -> the player who lit it
var _all_lit := false
var _before: Array[int] = []     # stars when this board began
var _deck: Array = []
var _dice := RandomNumberGenerator.new()
var _note := ""
var _news := ""                  # what happened on the way, added to the note
var _winners: Array = []

# A turn in motion.
var _spin := 0
var _springing := false
var _left := 0
var _hop := 0.0
var _from := 0
var _turning := 0.0
var _segments: Array = []
var _landing_on := 0             # the segment the spinner stops at
var _wheel_ride := false
var _marks := {}                 # space -> the number it is reached with

# A contest: {game, stake, order, scores, seed, level, again}
var _contest := {}
var _sample: Control
var _game: Control
var _practice := false
var _practised := ""
var _count := 0.0
var _hold := 0.0

var snapshot := {}
## What the minigames tell the time by, in seconds. The device's own clock
## unless a test sets one.
var clock := Callable()
var _menu := ""
var _guard := 0.0                # taps do nothing until this runs out
var _chime := Chime.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chime)
	for i in clampi(int(Variations.rule("players.count", 3)), 2, _most()):
		faces.append(i)
	crowns.resize(faces.size())
	var kept: Variant = Variations.loaded("party", {})
	if kept is Dictionary and not kept.is_empty():
		var version: Variant = kept.get("version")
		if version is int and version > SAVE_VERSION:
			_state = "newer"
		elif version is int and version > 0 and _restore(kept):
			_menu = "back"


func _most() -> int:
	return clampi(int(Variations.rule("players.most", 4)), 2, 4)


func _rule(key: String, fallback: int) -> int:
	return int(Variations.rule(key, fallback))


func _name(player: int) -> String:
	return PartyGame.Pen.FACES[faces[player] % PartyGame.Pen.FACES.size()]


func _go(state: String, guard := 0.25) -> void:
	_state = state
	_guard = maxf(_guard, guard)
	if state in SAFE:
		_keep()


func _pick(count: int) -> int:
	return _dice.randi() % maxi(1, count)


# --- Starting ---------------------------------------------------------------

func _plans(length := format) -> Array:
	var all: Array = Variations.rule("festival.boards", [])
	if length == "quick" or all.is_empty():
		return [Boards.classic(Variations.rule("board.spaces"))]
	# Half a festival is its first board and its last.
	return [all[0], all[-1]] if length == "half" and all.size() > 2 else all


func _rounds(length := format, players := faces.size()) -> int:
	if length == "quick" or Variations.rule("festival.boards", []).is_empty():
		return maxi(1, _rule("rounds.count", 4))
	var by_size: Array = Variations.rule("festival.rounds", [6, 5, 4])
	return maxi(1, int(by_size[clampi(players - 2, 0, by_size.size() - 1)]))


func _start_party() -> void:
	_dice.randomize()
	var count := faces.size()
	stars.clear()
	charms.clear()
	jewels.clear()
	medals.clear()
	for i in count:
		stars.append(0)
		charms.append("")
		jewels.append(false)
		medals.append(0)
	if crowns.size() != count:
		crowns.clear()
		crowns.resize(count)
	teams = teams and count == 4
	history.clear()
	_winners.clear()
	_deck.clear()
	_played = 0
	_board = 0
	_open_board()


func _lay_board() -> void:
	_plan = _plans()[_board]
	_built = Boards.build(_plan)
	spaces = _built.spaces


func _open_board() -> void:
	_lay_board()
	_round = 1
	_player = 0
	_lit = {}
	_all_lit = false
	_before = stars.duplicate()
	places.clear()
	for i in faces.size():
		places.append(0)
	_note = ""
	if _board > 0:
		var least: int = stars.min()
		if stars.max() > least:
			var helped: Array = []
			for i in stars.size():
				if stars[i] == least and charms[i] == "":
					charms[i] = Boards.CHARM_ORDER[_pick(4)]
					helped.append("%s gets a %s charm" % [_name(i), Boards.CHARMS[charms[i]][0]])
			if helped:
				_note = "A helping hand: " + ", ".join(helped) + "."
	if format == "quick":
		_begin_turn()
	else:
		_go("arrive")


func _begin_turn() -> void:
	_note = ""
	_news = ""
	_marks = {}
	_spin = 0
	_springing = false
	_go("spin")


func _last_round() -> bool:
	return format != "quick" and _board == _plans().size() - 1 and _round == _rounds()


# --- A turn -----------------------------------------------------------------

func _spin_now() -> void:
	var most := maxi(1, _rule("spin.most", 4))
	_segments = range(1, most + 1)
	if most < 5:
		_segments = _segments + _segments
	_landing_on = _pick(_segments.size())
	_wheel_ride = false
	_turning = 1.3
	_go("spinning")


func _spun() -> void:
	_chime.play("good")
	if _wheel_ride:
		var prize: int = _segments[_landing_on]
		stars[_player] += prize
		_land_note("The big wheel pays %d stars" % prize if prize > 0 else "The big wheel pays nothing")
		return
	var got: int = _segments[_landing_on]
	if _springing:
		_springing = false
		_spin = got
		_note = "%d so far. Spinning again" % got
		_spin_now()
		return
	_spin += got
	_ask_nudge()


func _ask_nudge() -> void:
	var cost := _rule("spin.nudge", 1)
	_marks = {}
	for space in Boards.reach(_built, places[_player], _spin):
		_marks[space] = str(_spin)
	if cost <= 0 or stars[_player] < cost:
		_note = "%s spins %d" % [_name(_player), _spin]
		_move(_spin)
		return
	for space in Boards.reach(_built, places[_player], _spin + 1):
		if not _marks.has(space):
			_marks[space] = str(_spin + 1)
	_note = "%s spins %d. Pay to go one further?" % [_name(_player), _spin]
	_go("nudge")


func _move(steps: int) -> void:
	_left = steps
	_from = places[_player]
	_go("moving")
	_step()


func _step() -> void:
	if _left <= 0:
		_marks = {}
		_land()
		return
	var ways: Array = _built.next[places[_player]]
	if ways.size() > 1:
		_go("fork")
		return
	_hop_to(ways[0])


func _hop_to(space: int) -> void:
	_from = places[_player]
	places[_player] = space
	_left -= 1
	_hop = HOP
	_state = "moving"


func _hopped() -> void:
	_chime.play("hop")
	match spaces[places[_player]]:
		"throne":
			stars[_player] += THRONE
			_news = "%s sits on the throne for %d stars. " % [_name(_player), THRONE]
			_chime.play("win")
		"stall":
			if stars[_player] >= CHARM_COST and (charms[_player] == "" or (not jewels[_player] and stars[_player] >= JEWEL_COST)):
				_note = "A stall. Stop for something?"
				if not jewels[_player] and stars[_player] >= JEWEL_COST:
					_note = "A stall. A jewel is worth %d stars when this board ends, if no thief takes it" % JEWEL_WORTH
				_go("stall")
				return
	_step()


func _land() -> void:
	var kind: String = spaces[places[_player]]
	var me := _name(_player)
	Variations.emit_event("turn.taken", {"player": _player, "spin": _spin, "space": kind})
	match kind:
		"gain":
			_gain()
		"lose":
			_thief()
		"swap":
			_note = "%s may trade places with someone" % me
			_go("swap")
		"duel":
			_note = "%s may challenge a player to a duel for %d stars" % [me, _rule("stars.duel", 3)]
			_go("duel")
		"wheel":
			if stars[_player] < WHEEL_COST:
				_land_note("%s finds the big wheel, which costs %d stars" % [me, WHEEL_COST])
			else:
				_note = "The big wheel costs %d stars. It can pay 0, 1, 3, 4 or 8" % WHEEL_COST
				_go("wheel")
		"charm":
			if charms[_player] == "":
				_give_charm(Boards.CHARM_ORDER[_pick(4)])
			else:
				stars[_player] += 1
				_land_note("%s already holds a charm, so finds 1 star" % me)
		"lantern":
			_light()
		"throne":
			_land_note("%s rests on the throne" % me)
		"stall":
			_land_note("%s stops at the stall" % me)
		_:
			_land_note("%s finds a quiet space" % me)


func _gain() -> void:
	var won := _rule("stars.gain", 3)
	stars[_player] += won
	_chime.play("good")
	_land_note("%s finds %d stars" % [_name(_player), won])


func _thief() -> void:
	var me := _name(_player)
	if charms[_player] == "shield":
		charms[_player] = ""
		_land_note("%s's shield stops the thief" % me)
		return
	_chime.play("bad")
	if jewels[_player]:
		jewels[_player] = false
		_land_note("A thief takes %s's jewel" % me)
		return
	var lost := mini(stars[_player], _rule("stars.lose", 2))
	stars[_player] -= lost
	_land_note("A thief takes %d from %s" % [lost, me] if lost > 0 else "A thief finds nothing to take from %s" % me)


func _give_charm(charm: String) -> void:
	charms[_player] = charm
	_chime.play("good")
	_land_note("%s gets a %s charm. %s" % [_name(_player), Boards.CHARMS[charm][0], Boards.CHARMS[charm][1]])


func _light() -> void:
	var here := places[_player]
	if _all_lit or _lit.has(here):
		stars[_player] += 1
		_land_note("This lantern is already lit. %s finds 1 star under it" % _name(_player))
		return
	_lit[here] = _player
	stars[_player] += LANTERN
	_chime.play("good")
	var total := spaces.count("lantern")
	if _lit.size() < total:
		_land_note("%s lights a lantern for %d stars. %d of %d are lit" % [_name(_player), LANTERN, _lit.size(), total])
		return
	_all_lit = true
	for space in _lit:
		stars[_lit[space]] += LANTERN
	_chime.play("win")
	_land_note("Every lantern is lit! Each one pays its lighter %d more stars" % LANTERN)


func _land_note(note: String) -> void:
	_note = _news + note
	_news = ""
	_go("landed", 0.35)


func _swap_with(other: int) -> void:
	if other >= 0:
		var mine := places[_player]
		places[_player] = places[other]
		places[other] = mine
		_land_note("%s trades places with %s" % [_name(_player), _name(other)])
	else:
		_land_note("%s stays put" % _name(_player))


func _next_player() -> void:
	_player += 1
	if _player < places.size():
		_begin_turn()
		return
	_player = 0
	var order: Array = []
	for i in places.size():
		order.append((i + _played) % places.size())
	_played += 1
	if not _set_contest("round", order):
		_after_round()


# --- Contests ---------------------------------------------------------------

## The next minigame from the deck. A new deck starts with the minigames that
## later layers added, one in every two, so a game built on this one shows its
## own first.
func _draw_card() -> String:
	if _deck.is_empty():
		var ours: Array = []
		var added: Array = []
		var root: String = Variations.layers[0].slug if not Variations.layers.is_empty() else ""
		for item in Variations.items():
			var sample: Variant = Variations.items()[item].build.call()
			if not sample is Control:
				continue
			var too_quick: bool = relaxed and sample is PartyGame and sample.quick
			sample.free()
			if not too_quick:
				(ours if Variations.items()[item].by == root else added).append(item)
		_shuffle(ours)
		_shuffle(added)
		while ours or added:
			if added:
				_deck.append(added.pop_back())
			if ours:
				_deck.append(ours.pop_back())
	while _deck:
		var card: String = _deck.pop_front()
		if Variations.items().has(card):
			return card
	return ""


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _pick(i + 1)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held


func _set_contest(stake: String, order: Array) -> bool:
	var card := _draw_card()
	if card == "":
		return false
	_contest = {
		"game": card, "stake": stake, "order": order, "scores": {}, "again": 0,
		"seed": _dice.randi(), "level": mini(4, _board + 1 if format != "quick" else 1 + (_round - 1) / 4),
	}
	_practised = ""
	_note = ""
	_show_sample()
	_go("intro", 0.35)
	return true


func _show_sample() -> void:
	if _sample != null:
		_sample.free()
	_sample = Variations.items()[_contest.game].build.call()


func _seat() -> int:
	return _contest.order[mini(_contest.scores.size(), _contest.order.size() - 1)]


func _start_go(practice := false) -> void:
	_practice = practice
	_game = Variations.items()[_contest.game].build.call()
	_game.tint = _tint(_contest.order[0] if practice else _seat())
	if _game is PartyGame:
		_game.level = int(_contest.level)
		_game.relaxed = relaxed
		_game.clock = clock
		_game.fair.seed = int(_contest.seed) + (7919 if practice else 0)
		_game.luck.seed = hash([_contest.seed, _seat(), _contest.again, practice])
	_game.finished.connect(_scored, CONNECT_DEFERRED)
	_game.visible = false
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_game)
	_place_game()
	if _game is PartyGame:
		_game.begin()
	_count = 1.8
	_state = "count"


## `board.gd` says where a minigame goes on the screen.
func _place_game() -> void:
	pass


func _go_live() -> void:
	_chime.play("go")
	_game.visible = true
	_game.process_mode = Node.PROCESS_MODE_INHERIT
	_state = "playing"


func _scored(score: float) -> void:
	if _game == null:
		return
	# The last picture stays for a moment. Taps still coming in are not heard.
	_hold = 1.1
	_state = "scored"
	_chime.play("good")
	if _practice:
		_practised = _shown(score)
		return
	_contest.scores[_seat()] = score


func _put_game_away() -> void:
	if _game != null:
		_game.queue_free()
		_game = null


func _after_go() -> void:
	_put_game_away()
	if _practice:
		_go("intro", 0.8)
	elif _contest.scores.size() < _contest.order.size():
		_go("ready", 0.8)
	else:
		_settle()


## The go is off: a call came in, or someone opened the menu. The same player
## starts again, with something new to remember.
func _void_go() -> void:
	if not _state in ["count", "playing"]:
		return
	_put_game_away()
	_contest.again += 1
	_note = "That go was stopped, so it starts again"
	_go("intro" if _practice else "ready", 0.4)


func _sit_out() -> void:
	_put_game_away()
	_contest.scores[_seat()] = null
	_after_go()


func _shown(score: Variant) -> String:
	if score == null:
		return "sat out"
	if _sample is PartyGame:
		return _sample.shown(score)
	return String.num(score, 1)


## The players of a contest, best first, in groups that tied.
func _ranking() -> Array:
	var step: float = _sample.step if _sample is PartyGame else 0.0
	var worth := {}
	for player in _contest.order:
		var score: Variant = _contest.scores.get(player)
		if score != null:
			worth[player] = snappedf(score, step) if step > 0.0 else float(score)
	var values: Array = []
	for value in worth.values():
		if not value in values:
			values.append(value)
	values.sort()
	values.reverse()
	var groups: Array = []
	for value in values:
		var group: Array = []
		for player in _contest.order:
			if worth.has(player) and worth[player] == value:
				group.append(player)
		groups.append(group)
	return groups


func _settle() -> void:
	var groups := _ranking()
	var best: Array = groups[0] if groups else []
	# Nobody wins a minigame that nobody scored in.
	if best and _sample is PartyGame and _contest.scores[best[0]] <= 0.0:
		best = []
	var prizes := {}
	var says := "Nobody scored, so nobody wins stars"
	match _contest.stake:
		"round":
			var twice := 2 if _last_round() else 1
			if best:
				for player in best:
					prizes[player] = _rule("stars.minigame", 5) * twice
				if best.size() == 1 and groups.size() > 1 and _worth_something(groups[1][0]):
					for player in groups[1]:
						prizes[player] = _rule("stars.runner_up", 2) * twice
				says = "%s wins" % _name(best[0]) if best.size() == 1 else "A tie! %s share the win and each get the full prize" % _names(best)
			for player in prizes:
				if charms[player] == "double":
					charms[player] = ""
					prizes[player] *= 2
					says += ". %s's charm doubles the prize" % _name(player)
				stars[player] += prizes[player]
			if best:
				Variations.emit_event("minigame.won", {"minigame": _contest.game, "player": best[0], "players": best})
		"duel":
			says = "A draw. Nobody pays"
			if best.size() == 1:
				var loser: int = _contest.order[0] if _contest.order[1] == best[0] else _contest.order[1]
				var paid := mini(stars[loser], _rule("stars.duel", 3))
				stars[loser] -= paid
				stars[best[0]] += paid
				prizes = {best[0]: paid, loser: -paid}
				says = "%s wins the duel and takes %d from %s" % [_name(best[0]), paid, _name(loser)]
				Variations.emit_event("duel.won", {"minigame": _contest.game, "player": best[0], "loser": loser, "stars": paid})
		"crown":
			_winners = best if best else _contest.order.duplicate()
			says = "%s wins the tiebreak" % _name(_winners[0]) if _winners.size() == 1 else "Still level!"
	_contest["prizes"] = prizes
	_contest["says"] = says
	if history.size() < 200:
		history.append({"board": _board, "round": _round, "game": _contest.game, "stake": _contest.stake, "winners": best})
	_chime.play("win")
	_go("result", 0.8)


func _worth_something(player: int) -> bool:
	return not _sample is PartyGame or _contest.scores[player] > 0.0


func _names(players: Array) -> String:
	var out: Array = players.map(func(player: int) -> String: return _name(player))
	if out.size() < 2:
		return "" if out.is_empty() else out[0]
	return ", ".join(out.slice(0, -1)) + " and " + out[-1]


func _after_contest() -> void:
	match _contest.stake:
		"duel": _next_player()
		"crown":
			if _winners.size() > 1:
				_go("tie")
			else:
				_crown()
		_: _after_round()


func _after_round() -> void:
	_player = 0
	_round += 1
	if _round <= _rounds():
		_begin_turn()
		return
	_round = _rounds()
	if format == "quick":
		_finish()
	else:
		_close_board()


func _close_board() -> void:
	var says: Array = []
	for i in jewels.size():
		if jewels[i]:
			jewels[i] = false
			stars[i] += JEWEL_WORTH
			says.append("%s sells a jewel for %d." % [_name(i), JEWEL_WORTH])
	var gained: Array = []
	for i in stars.size():
		gained.append(stars[i] - _before[i])
	var best: int = gained.max()
	var top: Array = []
	for i in gained.size():
		if gained[i] == best:
			top.append(i)
	for i in top:
		medals[i] += 1
		stars[i] += MEDAL
	says.append("%s did best here and %s a medal worth %d stars." % [_names(top), "wins" if top.size() == 1 else "each win", MEDAL])
	_note = " ".join(says)
	_chime.play("win")
	_go("leave", 0.4)


func _after_board() -> void:
	_board += 1
	if _board < _plans().size():
		_open_board()
		return
	_board -= 1
	_finish()


# --- The crown --------------------------------------------------------------

func _finish() -> void:
	_winners.clear()
	if teams:
		var sums := [stars[0] + stars[2], stars[1] + stars[3]]
		if sums[0] >= sums[1]:
			_winners.append_array([0, 2])
		if sums[1] >= sums[0]:
			_winners.append_array([1, 3])
		_crown()
		return
	var most: int = stars.max()
	for i in stars.size():
		if stars[i] == most:
			_winners.append(i)
	if _winners.size() > 1:
		_go("tie", 0.4)
	else:
		_crown()


func _crown() -> void:
	for player in _winners:
		crowns[player] += 1
	_chime.play("win")
	_go("over", 0.8)
	Variations.emit_event("game.over", {"winner": _winners[0], "stars": stars[_winners[0]], "winners": _winners})


# --- Saving -----------------------------------------------------------------

func _keep() -> void:
	var contest := _contest.duplicate(true) if _state in ["intro", "ready", "result"] else {}
	snapshot = {
		"version": SAVE_VERSION, "state": _state, "format": format, "relaxed": relaxed, "teams": teams,
		"faces": faces.duplicate(), "stars": stars.duplicate(), "places": places.duplicate(), "crowns": crowns.duplicate(),
		"charms": charms.duplicate(), "jewels": jewels.duplicate(), "medals": medals.duplicate(), "history": history.duplicate(true),
		"board": _board, "round": _round, "player": _player, "played": _played, "lit": _lit.duplicate(), "all_lit": _all_lit,
		"before": _before.duplicate(), "deck": _deck.duplicate(), "seed": _dice.seed, "dice": _dice.state,
		"note": _note, "winners": _winners.duplicate(), "contest": contest, "quiet": not _chime.on,
	}
	var label := "%s wears the crown" % _names(_winners) if _state == "over" else "%s, round %d of %d" % [_plan.get("name", "Party"), _round, _rounds()]
	if Variations.save_slot() > 0:
		Variations.checkpoint(label)


## Puts a kept party back. False, with nothing changed, when it doesn't add up.
func _restore(kept: Dictionary) -> bool:
	var party := Kept.read(kept, {
		"safe": SAFE, "formats": FORMATS, "faces": PartyGame.Pen.FACES.size(), "most": _most(),
		"plans": _plans, "rounds": _rounds, "items": Variations.items(),
	})
	if party.is_empty():
		return false
	format = party.format
	relaxed = party.relaxed
	teams = party.teams
	faces.assign(party.faces)
	stars.assign(party.stars)
	places.assign(party.places)
	crowns.assign(party.crowns)
	charms.assign(party.charms)
	jewels.assign(party.jewels)
	medals.assign(party.medals)
	_before.assign(party.before)
	history = party.history
	_board = party.board
	_lay_board()
	_round = party.round
	_player = party.player
	_played = party.played
	_lit = party.lit
	_all_lit = party.all_lit
	_deck = party.deck
	_dice.seed = party.seed
	_dice.state = party.dice
	_note = party.note
	_winners = party.winners
	_chime.on = not party.quiet
	_state = party.state
	_contest = party.contest
	if _contest:
		_show_sample()
	snapshot = kept
	return true


# --- The clock --------------------------------------------------------------

func _tint(player: int) -> Color:
	var colours: Array = Variations.rule("players.colours", [])
	return Color(str(colours[player % colours.size()])) if colours else Color.WHITE


func _process(delta: float) -> void:
	queue_redraw()
	if _menu != "":
		_guard = maxf(0.0, _guard - delta)
		return
	_guard = maxf(0.0, _guard - delta)
	match _state:
		"spinning":
			_turning -= delta
			if _turning <= 0.0:
				_spun()
		"moving":
			_hop -= delta
			if _hop <= 0.0:
				_hopped()
		"count":
			var before := ceili(_count / 0.6)
			_count -= delta
			if _count <= 0.0:
				_go_live()
			elif ceili(_count / 0.6) != before:
				_chime.play("count")
		"scored":
			_hold -= delta
			if _hold <= 0.0:
				_after_go()
