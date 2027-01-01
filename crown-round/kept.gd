extends RefCounted
## Reads a kept party. Every value in it is checked before any of it is used,
## so a damaged save is refused whole and never half opened.
##
## Two things may honestly differ from when the party was kept, because the
## games built on this one can change: a board's spaces, and which minigames
## and charms there are. Those are put right rather than refused.

const Boards := preload("res://layers/crown-round/boards.gd")

const MOST_STARS := 1000000
const PER_SEAT := {
	"faces": TYPE_INT, "stars": TYPE_INT, "places": TYPE_INT, "crowns": TYPE_INT, "medals": TYPE_INT,
	"before": TYPE_INT, "charms": TYPE_STRING, "jewels": TYPE_BOOL,
}
const SINGLE := {
	"state": TYPE_STRING, "format": TYPE_STRING, "note": TYPE_STRING,
	"relaxed": TYPE_BOOL, "teams": TYPE_BOOL, "all_lit": TYPE_BOOL, "quiet": TYPE_BOOL,
	"board": TYPE_INT, "round": TYPE_INT, "player": TYPE_INT, "played": TYPE_INT, "seed": TYPE_INT, "dice": TYPE_INT,
	"lit": TYPE_DICTIONARY, "contest": TYPE_DICTIONARY,
	"history": TYPE_ARRAY, "deck": TYPE_ARRAY, "winners": TYPE_ARRAY,
}
const IN_CONTEST := ["intro", "ready", "result"]


## The party, ready to use, or {} when anything in it doesn't add up. `kept`
## is left as it was. `game` says what can be played now: {safe, formats,
## faces, most, plans, rounds, items}, where `plans` takes a format and
## `rounds` a format and a number of players.
static func read(kept: Dictionary, game: Dictionary) -> Dictionary:
	if not _typed(kept, SINGLE) or not kept.state in game.safe or not kept.format in game.formats:
		return {}
	if not kept.get("faces") is Array:
		return {}
	var count: int = kept.faces.size()
	if count < 2 or count > game.most or (kept.teams and count != 4):
		return {}
	for list in PER_SEAT:
		if not _list(kept.get(list), PER_SEAT[list], count):
			return {}
	var plans: Array = game.plans.call(kept.format)
	if kept.board < 0 or kept.board >= plans.size() or kept.round < 1 or kept.played < 0 or not _seat(kept.player, count):
		return {}
	for i in count:
		if kept.faces[i] < 0 or kept.faces[i] >= game.faces or kept.faces.count(kept.faces[i]) > 1:
			return {}
		# A game built on this one may take more stars than a player has.
		if absi(kept.stars[i]) > MOST_STARS or absi(kept.before[i]) > MOST_STARS:
			return {}
		if kept.places[i] < 0 or kept.crowns[i] < 0 or kept.medals[i] < 0 or kept.medals[i] > kept.board + 1:
			return {}
	if not _list(kept.deck, TYPE_STRING) or not _seats(kept.winners, count) or not _history(kept.history, count):
		return {}
	for space in kept.lit:
		if not space is int or space < 0 or not _seat(kept.lit[space], count):
			return {}
	if kept.winners.size() < {"over": 1, "tie": 2}.get(kept.state, 0):
		return {}
	if kept.state in IN_CONTEST and not _contest(kept, count):
		return {}

	var party := kept.duplicate(true)
	party.round = mini(kept.round, game.rounds.call(kept.format, count))
	var spaces: Array = Boards.build(plans[kept.board]).spaces
	for i in count:
		party.places[i] = mini(kept.places[i], spaces.size() - 1)
		if not Boards.CHARMS.has(kept.charms[i]):
			party.charms[i] = ""
	for space in kept.lit:
		if space >= spaces.size() or spaces[space] != "lantern":
			party.lit.erase(space)
	if not kept.state in IN_CONTEST:
		party.contest = {}
	elif not game.items.has(kept.contest.game):
		# Its minigame is gone. A tiebreak is offered again, and any other
		# contest goes back to the turn it came from.
		party.state = "tie" if kept.contest.stake == "crown" else "spin"
		if party.state == "tie":
			party.winners = party.contest.order
		party.contest = {}
		party.note = ""
	return party


static func _typed(from: Dictionary, kinds: Dictionary) -> bool:
	for key in kinds:
		if typeof(from.get(key)) != kinds[key]:
			return false
	return true


static func _list(list: Variant, kind: int, count := -1) -> bool:
	if not list is Array or (count >= 0 and list.size() != count):
		return false
	for value in list:
		if typeof(value) != kind:
			return false
	return true


static func _seat(value: Variant, count: int) -> bool:
	return value is int and value >= 0 and value < count


## Players, none of them twice.
static func _seats(list: Variant, count: int) -> bool:
	if not _list(list, TYPE_INT):
		return false
	for value in list:
		if not _seat(value, count) or list.count(value) > 1:
			return false
	return true


static func _history(list: Array, count: int) -> bool:
	if list.size() > 200:
		return false
	for entry in list:
		if not entry is Dictionary or not _typed(entry, {"board": TYPE_INT, "round": TYPE_INT, "game": TYPE_STRING, "stake": TYPE_STRING}):
			return false
		if not _seats(entry.get("winners"), count):
			return false
	return true


static func _contest(kept: Dictionary, count: int) -> bool:
	var contest: Dictionary = kept.contest
	if not _typed(contest, {"game": TYPE_STRING, "stake": TYPE_STRING, "order": TYPE_ARRAY, "scores": TYPE_DICTIONARY, "again": TYPE_INT, "seed": TYPE_INT, "level": TYPE_INT}):
		return false
	if contest.again < 0 or contest.level < 1 or contest.level > 4 or not _seats(contest.order, count):
		return false
	var players: int = contest.order.size()
	match contest.stake:
		"round":
			if players != count:
				return false
		"duel":
			if players != 2:
				return false
		"crown":
			if players < 2 or (kept.state == "result" and kept.winners.is_empty()):
				return false
		_:
			return false
	# Players go in order, so the scores belong to the first of them.
	var scores: Dictionary = contest.scores
	var gone := scores.size()
	if (kept.state == "intro" and gone != 0) or (kept.state == "ready" and gone >= players) or (kept.state == "result" and gone != players):
		return false
	for i in gone:
		var player: int = contest.order[i]
		if not scores.has(player):
			return false
		var score: Variant = scores[player]
		if score != null and not ((score is float or score is int) and is_finite(score)):
			return false
	if kept.state == "result":
		if not _typed(contest, {"says": TYPE_STRING, "prizes": TYPE_DICTIONARY}):
			return false
		for player in contest.prizes:
			if not _seat(player, count) or not contest.prizes[player] is int:
				return false
	return true
