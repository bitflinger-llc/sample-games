extends RefCounted
## Picks a good swap for a pool's goals by trying each swap on a copy of the
## pool and seeing how far it gets. The hint button uses it, and so do the
## tests that play every pool.

const Board := preload("board.gd")


## How far a pool is from its goals: 0 when they're all met. Lower is better.
static func distance(board: RefCounted, goals: Dictionary) -> float:
	var d := 0.0
	if goals.has("points"):
		d += maxf(0.0, float(goals.points) - board.points) / 60.0
	if goals.has("collect"):
		for k in goals.collect:
			d += maxf(0.0, float(goals.collect[k]) - float(board.gathered.get(int(k), 0)))
	if goals.get("sand", false):
		d += board.sand_left * 2.0
	if goals.get("barnacles", false):
		d += board.barnacles_left * 2.0
	if goals.get("rocks", false):
		d += board.rocks_left * 2.0
	if goals.has("chain"):
		d += maxf(0.0, float(goals.chain) - board.best_chain) * 6.0
	if goals.has("waves"):
		d += maxf(0.0, float(goals.waves) - board.waves_made) * 8.0
	if goals.has("whirls"):
		d += maxf(0.0, float(goals.whirls) - board.whirls_made) * 12.0
	if goals.has("pearls"):
		d += maxf(0.0, float(goals.pearls) - board.pearls_got) * 8.0
		# A pearl nearer the bottom is nearer gathering.
		for i in board.kind.size():
			if board.kind[i] == Board.PEARL_ITEM:
				d += float(board.down - 1 - i / board.across) * 0.6
	return d


static func met(board: RefCounted, goals: Dictionary) -> bool:
	return distance_without_pearl_depth(board, goals) <= 0.0


static func distance_without_pearl_depth(board: RefCounted, goals: Dictionary) -> float:
	var g := goals.duplicate()
	var d := 0.0
	if g.has("pearls"):
		d += maxf(0.0, float(g.pearls) - board.pearls_got)
		g.erase("pearls")
	return d + distance(board, g)


## The best swap found, as [from, to], or [] when there's none. `tries`
## copies are played out for each swap, since new shells come in at random.
static func best(board: RefCounted, goals: Dictionary, tries := 1) -> Array:
	var swaps: Array = board.all_swaps()
	var pick := []
	var pick_score := INF
	for s in swaps:
		var total := 0.0
		for t in tries:
			var b: RefCounted = board.copy()
			b.on_match = Callable()
			b.rng.seed = board.rng.seed + t * 7919
			b.swap(s[0], s[1])
			b.settle()
			total += distance(b, goals) - b.points / 2000.0
		if total < pick_score:
			pick_score = total
			pick = s
	return pick
