extends Node
## Four Abreast Blocker: a different bot. It blocks you before it thinks of
## winning, and otherwise plays anywhere at all. Four Abreast asks its `bot`
## slot for a brain, and the child hands it this one.

const Rounds := preload("rounds.gd")


func _ready() -> void:
	Variations.fill_slot("bot", func() -> Callable: return _brain)
	# False: block you before taking a win. True: take a win first, then block.
	Variations.set_rule("blocker.wins_first", false)
	# How often, from 0 to 1, it forgets to block. 0 never forgets.
	Variations.set_rule("blocker.slips", 0.0)
	# What the game calls this bot, and a word about it.
	Variations.set_rule("bot.name", "Blocker")
	Variations.set_rule("bot.about", "Blocker always blocks you, even when it could win.")
	# Blocker plays every match of the league, a little differently each time.
	Variations.set_rule("league", Rounds.all(_play))
	Variations.set_rule("colours", {"back": "0f1c1f", "rack": "1f6b78", "hole": "0c1719", "you": "f6b93b", "bot": "f0ecfa", "ink": "f0ecfa"})


## Handed the board, answers with a column.
func _brain(board: Dictionary) -> int:
	return _play(board, Variations.rule("blocker.wins_first", false), float(Variations.rule("blocker.slips", 0.0)))


## The same, told how to play: the league's rounds each say it their own way.
func _play(board: Dictionary, wins_first: bool, slips: float) -> int:
	# 1. Look for a column where you (player 1) would win next go, and block
	# it. 2. Look for one where the bot (player 2) wins now, and take it.
	# `wins_first` swaps the order.
	var order := [1, 2]
	if wins_first:
		order = [2, 1]
	for player in order:
		var column := _find(board, player, slips)
		if column >= 0:
			return column
	# 3. Otherwise anywhere.
	return board.open.pick_random()


## A column where `player` would win with their next counter, or -1. Player 1
## is you and 2 is the bot. Now and then, as often as `slips` says,
## it misses that you were about to win.
func _find(board: Dictionary, player: int, slips: float) -> int:
	if player == 1 and randf() < slips:
		return -1
	for column in board.open:
		if board.would_win.call(column, player):
			return column
	return -1
