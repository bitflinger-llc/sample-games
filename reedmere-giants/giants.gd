extends RefCounted
## The Four Giants: a campaign of its own for Reedmere's lake. Like the fish in
## layer.gd, everything here reads one of the parent's rules, adds to a copy
## and hands it back: the giants join `fish`, their fights join `fights`, and
## only the `campaign` is replaced.

const Fights := preload("giant_fights.gd")
const Signs := preload("giant_signs.gd")


func join() -> void:
	_add("fish", [
		{"name": "Bargeman", "colour": "e8b04a", "depth": [0.72, 0.86], "speed": 45.0, "length": 230.0, "points": 500, "count": 0, "cm": 0.7, "shape": "bream", "taste": {"bread": 1.0}, "fight": "bargeman", "nibbles": 3, "legend": true, "article": "",
			"about": "Pulls boats about for exercise. Has a favourite post, and wants you to meet it."},
		{"name": "Slumber Tom", "colour": "8fe0b8", "depth": [0.42, 0.55], "speed": 40.0, "length": 200.0, "points": 500, "count": 0, "cm": 0.7, "shape": "trout", "taste": {"fly": 1.0}, "fight": "tom", "nibbles": 1, "legend": true, "article": "",
			"about": "The finest actor in the creek. Has died of tiredness more than forty times."},
		{"name": "Widow Sedge", "colour": "57c896", "depth": [0.72, 0.88], "speed": 40.0, "length": 210.0, "points": 500, "count": 0, "cm": 0.7, "shape": "tench", "taste": {"worm": 1.0}, "fight": "widow", "nibbles": 2, "legend": true, "article": "",
			"about": "Planted half the reedbeds herself, and knows the way home from any of them."},
		{"name": "Nightmouth", "colour": "8f86d8", "depth": [0.8, 0.9], "speed": 60.0, "length": 270.0, "points": 800, "count": 0, "cm": 0.75, "shape": "catfish", "taste": {}, "fight": "nightmouth", "nibbles": 1, "legend": true, "article": "",
			"about": "Eats what others catch. The pool is as dark as it is because it likes it so."},
	])
	_add("moves", {
		"charge": {"arrow": "up", "warn": "It is coming at the boat: hold, reel fast!", "now": "Hold! Take up the line!", "good": "You kept the line tight", "bad": "It ran at you, and the line hung loose", "tell": 0.9, "lasts": [1.3, 2.0], "answer": "hold", "reel": 0.6, "give": 0.0, "held": -0.09, "away": -0.13, "slack": 2.4},
	})
	_add("fights", {
		"bargeman": {"driver": Fights.Bargeman, "power": 1.1, "tires": 12, "words": "Tows the boat from bank to bank."},
		"tom": {"driver": Fights.Tom, "power": 1.0, "tires": 24, "gap": [1.4, 2.4], "moves": {"run": 2.0, "jump": 1.0}, "words": "Runs, jumps, and pretends to be tired."},
		"widow": {"driver": Fights.Widow, "power": 1.1, "tires": 24, "words": "Makes for the weed on either side."},
		"nightmouth": {"driver": Fights.Nightmouth, "power": 1.1, "tires": 28, "gap": [1.4, 2.4], "moves": {"run": 2.0, "charge": 2.0, "dive": 1.0}, "words": "Charges, runs, and puts out your lamp."},
		"little": {"driver": Fights.Little, "power": 0.4, "tires": 0},
		"haul": {"driver": Fights.Haul, "power": 0.4, "tires": 0},
	})
	_add("twists", Signs.all())
	Variations.set_rule("campaign", _campaign())


## Adds to a copy of one of the parent's rules, and sets it back.
func _add(rule: String, more: Variant) -> void:
	var whole: Variant = Variations.rule(rule).duplicate()
	if whole is Array:
		whole.append_array(more)
	else:
		whole.merge(more, true)
	Variations.set_rule(rule, whole)


func _campaign() -> Dictionary:
	return {
		"id": "reedmere-giants",
		"game": "Reedmere Giants",
		"title": "The Four Giants",
		"start": "Go looking for giants",
		"tackle_after": [2, 4, 6],
		"chapters": [{"name": "The Shallows: Bargeman", "outings": 2}, {"name": "The Creek: Slumber Tom", "outings": 2}, {"name": "The Reedbeds: Widow Sedge", "outings": 2}, {"name": "The Deep Pool: Nightmouth", "outings": 2}, {"name": "For the love of it", "outings": 2}],
		"ending": ["Four giants, one boat", "You let each of them go, of course. Nobody at the jetty believes a word of it, except the old boatkeeper, who only asked whether Slumber Tom is still doing the bit with the bubbles."],
		"outings": [
			{"id": "giant-wake", "name": "The long wake", "water": "shallows", "hours": [6.6, 8.0], "seconds": 200.0, "plain": true, "doing": "Watch for his wake, and where it sinks",
				"stock": {"minnow": 5, "roach": 4, "bream": 3}, "twists": ["wake"],
				"order": "Something ploughs across the shallows each morning and sinks. Row to where it went down and touch the bed there, before the mud settles. Five signs will show you his lair.",
				"tip": "His wake is a long arrow. The small round rings are only fish rising.",
				"after": "Five scales as big as saucers, all from one place. He likes bread: there are crusts in the mud.",
				"extra": {"type": "sharp", "text": "Never touch down in the wrong place"}},
			{"id": "giant-bargeman", "name": "Bargeman", "water": "shallows", "hours": [7.0, 10.0], "seconds": 420.0, "suggest": "bread",
				"stock": {"Bargeman": 1, "roach": 3, "minnow": 4}, "twists": ["lairs", "posts"], "lairs": "Bargeman",
				"wants": [{"text": "Bargeman", "fish": ["Bargeman"], "count": 1}],
				"order": "He will tow the boat. Hold and he tires, but the boat goes with him; let go and it slows, but your line runs out. Keep off the mooring posts at either end.",
				"tip": "Hold in open water. Let go near the posts, and take up the slack when he turns.",
				"clue": "You know: crusts of bread in the mud of his lair, where the bubbles rise.",
				"after": "Bargeman leaned on the boat to get his breath back, then left without a word.",
				"extra": {"type": "clean", "text": "Never lose him"}},
			{"id": "giant-larder", "name": "Who robs the larder?", "water": "creek", "hours": [9.0, 12.0], "seconds": 260.0, "flow": 190.0, "suggest": "fly",
				"stock": {"trout": 3, "grayling": 3, "rudd": 3}, "twists": ["current", "robber"],
				"wants": [{"text": "Trout", "fish": ["trout"], "count": 2}, {"text": "Grayling", "fish": ["grayling"], "count": 2}, {"text": "Rudd", "fish": ["rudd"], "count": 2}],
				"order": "Two trout, two grayling and two rudd, to learn what Slumber Tom has been eating. He lies under a drifting shadow, and he takes any fish you play too close to it.",
				"tip": "Watch the shadow. Fish well away from it, or be quick.",
				"after": "Every one of them had been chasing the same thing: small wings on the surface. So that is what Tom steals.",
				"extra": {"type": "unrobbed", "text": "Lose nothing to Tom"}},
			{"id": "giant-tom", "name": "Slumber Tom", "water": "creek", "hours": [12.0, 15.0], "seconds": 420.0, "flow": 120.0, "suggest": "fly",
				"stock": {"Slumber Tom": 1, "grayling": 2, "minnow": 3}, "twists": ["current", "lairs"], "lairs": "Slumber Tom",
				"wants": [{"text": "Slumber Tom", "fish": ["Slumber Tom"], "count": 1}],
				"order": "He rolls over and goes slack. Sometimes he is really resting: then reel hard. Mostly he is acting: then give only short pulls, or he bursts away.",
				"tip": "Look for bubbles. A fish that is breathing hard is not asleep.",
				"clue": "You know: what he steals has small wings, and floats.",
				"after": "Tom took a small bow, as far as a fish can, and slid under the bank.",
				"extra": {"type": "clean", "text": "Never lose him"}},
			{"id": "giant-lane", "name": "Clearing the lane", "water": "reeds", "hours": [15.5, 17.0], "seconds": 240.0, "plain": true, "doing": "Lower the hook onto a piece of junk",
				"stock": {"perch": 3, "roach": 3}, "twists": ["junk"],
				"order": "The Widow's lane is full of junk that would cut a line. Hook each of the five pieces and swing it up: pull when the mark crosses the light part of the bar.",
				"tip": "A pull at the wrong moment lets it slip back. Each piece swings at its own speed.",
				"after": "A gate, a wheel, a kettle, a chair and somebody's sign. The lane is open.",
				"extra": {"type": "steady", "count": 4, "text": "No more than four bad pulls"}},
			{"id": "giant-widow", "name": "Widow Sedge", "water": "reeds", "hours": [17.0, 18.3], "seconds": 420.0, "suggest": "worm",
				"stock": {"Widow Sedge": 1, "perch": 2, "roach": 3}, "twists": ["lairs"], "lairs": "Widow Sedge",
				"wants": [{"text": "Widow Sedge", "fish": ["Widow Sedge"], "count": 1}],
				"order": "She makes for the weed, left or right. Hold on the other side of her to lean the rod and turn her. Three times into the weed and she is gone.",
				"tip": "Touch the left or right of the water to lean that way (keys: A and D). Ease off when the line is tight.",
				"clue": "You know: every worm you left on that bed was gone by morning.",
				"after": "She went home by the front door, slowly, so that everyone could see.",
				"extra": {"type": "clean", "text": "Never lose her"}},
			{"id": "giant-ledges", "name": "Lamps on the ledges", "water": "pool", "hours": [20.5, 22.0], "seconds": 250.0, "dark": 0.94, "plain": true, "doing": "Hold the lamp still on a ledge",
				"stock": {"eel": 2, "bream": 2, "roach": 3}, "twists": ["ledges"],
				"order": "To fish for Nightmouth you must see him. Hang a lamp on each of the six ledges: hold your hook still beside one until it catches.",
				"tip": "Two pale eyes mean he has seen your light. Lift the hook to the top until he passes.",
				"after": "Six small lights in all that dark. Something went round them once, slowly, counting.",
				"extra": {"type": "unbitten", "text": "Never lose a lamp"}},
			{"id": "giant-nightmouth", "name": "Nightmouth", "water": "pool", "hours": [21.5, 25.0], "seconds": 480.0, "dark": 0.9, "suggest": "bread",
				"stock": {"roach": 5}, "twists": ["lamp", "ledge-lights", "hunt"], "fights": {"roach": "little"},
				"wants": [{"text": "Nightmouth", "fish": ["Nightmouth"], "count": 1}],
				"order": "He takes no bait. Hook a roach, keep it down in the dark, and wait. When he opens his mouth over it, strike.",
				"tip": "In the fight he will put out your lamp. Then go by the pull on the line alone.",
				"clue": "You know: roach like bread, and he likes roach.",
				"after": "He looked at the lamp, then at you, and blew it out himself.",
				"extra": {"type": "clean", "text": "Never lose him, nor a roach"}},
			{"id": "giant-ladder", "name": "The ladder", "water": "shallows", "hours": [13.0, 16.0], "seconds": 260.0, "suggest": "bread", "side": true, "opens": 2, "choice": true,
				"stock": {"bream": 6, "perch": 2}, "twists": ["ladder"],
				"wants": [{"text": "Bream, each longer than the last", "fish": ["bream"], "count": 4, "cm": 30}],
				"order": "Four bream, each longer than the one before. Start too big and the last will be hard to find. The mark on the board moves up each time.",
				"tip": "Let a long one go early, and it is still in the lake later.",
				"extra": {"type": "sure", "text": "Never keep one that is too short"}},
			{"id": "giant-thieves", "name": "Two thieves", "water": "reeds", "hours": [16.0, 17.6], "seconds": 260.0, "suggest": "worm", "side": true, "opens": 6,
				"stock": {"perch": {"n": 6, "home": [0.34, 0.66], "depth": [0.38, 0.6]}, "roach": 3}, "twists": ["guard", "heron"],
				"wants": [{"text": "Perch", "fish": ["perch"], "count": 4}],
				"order": "Four perch, with a pike below who minds you going deep and a heron above who minds you staying shallow.",
				"tip": "Between her patch and the heron's line there is a narrow band. Tire them there.",
				"extra": {"type": "clean", "text": "Lose nothing to either"}},
		],
	}
