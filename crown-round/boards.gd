extends RefCounted
## The boards of a festival, as data, and what turns one into spaces and paths.
##
## A plan is a ring of spaces plus side paths that leave it at one space and
## join it again at another:
##   {"name", "story", "look", "shape", "ring": [kinds],
##    "paths": [{"from", "to", "pull", "spaces": [kinds], "name", "hint", "stay", "stay_hint"}]}
## `pull` says how far the path bends toward the middle: 1 goes through it, and
## less than 0 bends outward.

const KINDS := {
	"plain": ["Quiet", "Nothing happens"],
	"gain": ["Stars", "You win stars"],
	"lose": ["Thief", "Takes stars from you, or your jewel"],
	"swap": ["Swap", "Trade places with another player, or stay"],
	"charm": ["Charm", "A free charm, if your hands are empty"],
	"duel": ["Duel", "Challenge a player to a minigame for stars"],
	"wheel": ["Big wheel", "Pay 2 stars for a spin that can win 8"],
	"lantern": ["Lantern", "Light it for 2 stars. When all are lit, each one pays its lighter 2 more"],
	"stall": ["Stall", "Buy a charm or a jewel as you pass"],
	"throne": ["Throne", "Every time you reach it, 5 stars"],
}
const CHARMS := {
	"sure": ["Sure Step", "Choose your number instead of spinning"],
	"spring": ["Spring", "Spin twice and move both"],
	"shield": ["Shield", "Stops the next thief by itself"],
	"double": ["Double", "Doubles the next prize you win in a minigame"],
}
const CHARM_ORDER := ["sure", "spring", "shield", "double"]

const FESTIVAL := [
	{
		"name": "Lantern Garden", "look": "garden", "shape": "round",
		"story": "Six dark lanterns stand around the pond. Light them all together, and everyone who lit one is paid again.",
		"ring": ["plain", "gain", "lantern", "plain", "gain", "swap", "lantern", "lose", "gain", "charm", "plain", "lantern", "gain", "duel", "plain", "lantern", "lose", "gain"],
		"paths": [
			{"from": 3, "to": 10, "pull": 0.7, "spaces": ["lose", "lantern", "gain"], "name": "Stepping stones", "hint": "Short, with a thief and a lantern", "stay": "Garden path", "stay_hint": "Longer and safer, with a charm"},
			{"from": 12, "to": 17, "pull": 0.75, "spaces": ["gain", "lose", "lantern"], "name": "Hedge maze", "hint": "Stars, a thief and a lantern", "stay": "Rose walk", "stay_hint": "A duel and a lantern"},
		],
	},
	{
		"name": "Jewel Market", "look": "market", "shape": "square",
		"story": "Stalls sell charms and jewels. A jewel costs 5 stars and is worth 9 when the market closes, unless a thief finds it first.",
		"ring": ["plain", "gain", "stall", "lose", "gain", "plain", "duel", "gain", "lose", "plain", "stall", "gain", "swap", "plain", "gain", "lose", "charm", "gain"],
		"paths": [
			{"from": 5, "to": 13, "pull": 0.8, "spaces": ["lose", "stall", "lose", "gain"], "name": "Back alley", "hint": "A stall between two thieves", "stay": "Main street", "stay_hint": "A duel, a stall and a swap"},
			{"from": 14, "to": 17, "pull": 0.6, "spaces": ["gain", "plain"], "name": "Tea court", "hint": "Calm, with stars", "stay": "Gate road", "stay_hint": "A thief, then a charm"},
		],
	},
	{
		"name": "Moon Carnival", "look": "carnival", "shape": "peanut",
		"story": "Pick a fight or ride the big wheel. Duels take stars straight from another player.",
		"ring": ["plain", "duel", "gain", "wheel", "lose", "gain", "swap", "plain", "duel", "gain", "lose", "wheel", "gain", "charm", "duel", "plain", "lose", "gain"],
		"paths": [
			{"from": 4, "to": 14, "pull": 1.0, "spaces": ["wheel", "lose", "gain"], "name": "Ghost train", "hint": "Short, with a wheel and a thief", "stay": "Midway", "stay_hint": "Longer, with a duel and a charm"},
			{"from": 7, "to": 11, "pull": 0.55, "spaces": ["gain", "charm"], "name": "Behind the tents", "hint": "Stars and a charm, no duels", "stay": "Bright lights", "stay_hint": "A duel, stars and a thief"},
		],
	},
	{
		"name": "Crown Hall", "look": "hall", "shape": "clover",
		"story": "Reach the throne as often as you can. The stairs are quick, but thieves wait on them. In the last round every prize counts double.",
		"ring": ["plain", "gain", "charm", "lose", "plain", "gain", "duel", "plain", "gain", "throne", "lose", "gain", "swap", "plain", "stall", "gain", "lose", "duel"],
		"paths": [
			{"from": 1, "to": 8, "pull": 0.75, "spaces": ["lose", "gain", "lose"], "name": "The stairs", "hint": "Quick, past two thieves", "stay": "Long gallery", "stay_hint": "A charm, a thief and a duel"},
			{"from": 11, "to": 17, "pull": 0.75, "spaces": ["gain", "lose", "gain"], "name": "Servants' door", "hint": "A short way round, with stars", "stay": "Great doors", "stay_hint": "A swap and a stall"},
		],
	},
]


## The ring a quick party plays on, from the `board.spaces` rule.
static func classic(spaces: Array) -> Dictionary:
	return {"name": "Crown Round", "look": "ring", "shape": "round", "story": "", "ring": spaces, "paths": []}


## {spaces, next, at, forks}: what each space is, where each leads, where each
## is drawn (0 to 1 both ways), and the words for each fork.
static func build(plan: Dictionary) -> Dictionary:
	var spaces: Array = plan.get("ring", ["plain"]).duplicate()
	var count := spaces.size()
	var next: Array = []
	var at: Array[Vector2] = []
	var forks := {}
	for i in count:
		next.append([(i + 1) % count])
		var angle := TAU * i / count - PI / 2.0
		at.append(Vector2(0.5, 0.5) + _edge(plan.get("shape", "round"), angle) * 0.44)
	for path in plan.get("paths", []):
		var from := clampi(int(path.from), 0, count - 1)
		var to := clampi(int(path.to), 0, count - 1)
		var kinds: Array = path.spaces
		if kinds.is_empty() or forks.has(from):
			continue
		var first := spaces.size()
		var bend: Vector2 = ((at[from] + at[to]) / 2.0).lerp(Vector2(0.5, 0.5), float(path.get("pull", 0.7)))
		# The curve's own middle sits halfway to its handle.
		var handle := bend * 2.0 - (at[from] + at[to]) / 2.0
		for i in kinds.size():
			var t := float(i + 1) / (kinds.size() + 1)
			spaces.append(kinds[i])
			at.append(at[from].lerp(handle, t).lerp(handle.lerp(at[to], t), t).clamp(Vector2(0.05, 0.05), Vector2(0.95, 0.95)))
			next.append([first + i + 1] if i < kinds.size() - 1 else [to])
		next[from].append(first)
		forks[from] = path
	return {"spaces": spaces, "next": next, "at": at, "forks": forks}


static func _edge(shape: String, angle: float) -> Vector2:
	var way := Vector2.from_angle(angle)
	match shape:
		"square": return way / maxf(pow(pow(absf(way.x), 5.0) + pow(absf(way.y), 5.0), 0.2), 0.01)
		"peanut": return way * (1.0 - 0.3 * pow(absf(way.y), 3.0))
		"clover": return way * (0.9 + 0.1 * cos(angle * 4.0))
	return way


## Every space `steps` further on, whichever way a player turns.
static func reach(built: Dictionary, from: int, steps: int) -> Array:
	var here := [from]
	for i in steps:
		var further := []
		for space in here:
			for next in built.next[space]:
				if not next in further:
					further.append(next)
		here = further
	return here
