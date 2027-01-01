extends RefCounted
## The journey: six chapters, 32 racks. Each rack is
##   letters  a key of words.gd
##   goal     tasks that must all be met to open the next rack
##   stars    two tasks that are optional
## weave.gd says what each kind of task (`k`) means and words it for the player.

const NO_HINT := {"k": "nohint"}

const CHAPTERS := [
	{"name": "First Threads", "cloth": "The scarf", "kind": "hunt",
		"about": "A word hunt. Every blank is an everyday word; find enough to fill the goal.",
		"racks": [
			{"letters": "KITCHEN", "goal": [{"k": "any", "n": 8}], "stars": [{"k": "seven", "n": 1}, NO_HINT]},
			{"letters": "RAINBOW", "goal": [{"k": "any", "n": 12}], "stars": [{"k": "every", "l": 5}, NO_HINT]},
			{"letters": "PICTURE", "goal": [{"k": "len", "l": 3, "n": 6}, {"k": "len", "l": 4, "n": 6}],
				"stars": [{"k": "seven", "n": 1}, {"k": "every", "l": 5}]},
			{"letters": "BLANKET", "goal": [{"k": "any", "n": 16}], "stars": [{"k": "seven", "n": 1}, NO_HINT]},
			{"letters": "WEATHER", "goal": [{"k": "len", "l": 3, "n": 5}, {"k": "len", "l": 4, "n": 6}, {"k": "len", "l": 5, "n": 4}],
				"stars": [{"k": "every", "l": 6}, NO_HINT]},
		]},
	{"name": "Patterns", "cloth": "The quilt", "kind": "pattern",
		"about": "Any word scores, but only words that fit a patch fill the goal. One word may fit two.",
		"racks": [
			{"letters": "MONSTER", "goal": [{"k": "start", "s": "m", "n": 4}, {"k": "start", "s": "t", "n": 4}, {"k": "end", "s": "s", "n": 5}],
				"stars": [{"k": "len", "l": 6, "n": 2}, NO_HINT]},
			{"letters": "CHAPTER", "goal": [{"k": "has", "s": "ch", "n": 5}, {"k": "start", "s": "p", "n": 5}, {"k": "end", "s": "t", "n": 5}],
				"stars": [{"k": "seven", "n": 1}, {"k": "len", "l": 5, "n": 8}]},
			{"letters": "SHALLOW", "goal": [{"k": "double", "n": 5}, {"k": "has", "s": "ow", "n": 5}],
				"stars": [{"k": "seven", "n": 1}, NO_HINT]},
			{"letters": "READING", "goal": [{"k": "end", "s": "ed", "n": 4}, {"k": "end", "s": "in", "n": 4}, {"k": "has", "s": "ng", "n": 4}],
				"stars": [{"k": "len", "l": 6, "n": 4}, NO_HINT]},
			{"letters": "SPEAKER", "goal": [{"k": "min", "l": 5, "n": 7}, {"k": "double", "n": 4}],
				"stars": [{"k": "seven", "n": 1}, {"k": "end", "s": "ks", "n": 5}]},
			{"letters": "TWISTED", "goal": [{"k": "start", "s": "w", "n": 5}, {"k": "end", "s": "st", "n": 3}, {"k": "same", "n": 1}],
				"stars": [{"k": "every", "l": 5}, NO_HINT]},
		]},
	{"name": "Clues", "cloth": "The sail", "kind": "clue",
		"about": "Each clue points to one word. Other words still score.",
		"racks": [
			{"letters": "MACHINE", "goal": [
				{"k": "clue", "w": ["ham"], "c": "Pink slices in a sandwich"},
				{"k": "clue", "w": ["mice"], "c": "Small squeakers, more than one"},
				{"k": "clue", "w": ["chin"], "c": "It sits just below your smile"},
				{"k": "clue", "w": ["inch"], "c": "Twelve of these make a foot"},
				{"k": "clue", "w": ["ache"], "c": "A dull pain that lingers"},
				{"k": "clue", "w": ["chain"], "c": "Metal links in a row"},
				{"k": "clue", "w": ["chime"], "c": "What a doorbell does"},
				{"k": "clue", "w": ["cinema"], "c": "Popcorn and a giant screen"},
			], "stars": [{"k": "seven", "n": 1}, NO_HINT]},
			{"letters": "WHISTLE", "goal": [
				{"k": "clue", "w": ["wit"], "c": "Quick, clever humour"},
				{"k": "clue", "w": ["west"], "c": "Where the sun goes down"},
				{"k": "clue", "w": ["stew"], "c": "Slow-cooked dinner in one pot"},
				{"k": "clue", "w": ["wish"], "c": "Blow out the candles and make one"},
				{"k": "clue", "w": ["isle"], "c": "A little land with sea all round"},
				{"k": "clue", "w": ["tile"], "c": "One square of a bathroom wall"},
				{"k": "clue", "w": ["wilt"], "c": "Droop like a thirsty flower"},
				{"k": "clue", "w": ["white"], "c": "The colour of fresh snow"},
			], "stars": [{"k": "seven", "n": 1}, {"k": "any", "n": 16}]},
			{"letters": "CRYSTAL", "goal": [
				{"k": "clue", "w": ["arc"], "c": "The curved path of a thrown ball"},
				{"k": "clue", "w": ["tray"], "c": "You carry drinks on it"},
				{"k": "clue", "w": ["clay"], "c": "Potters shape it, then bake it"},
				{"k": "clue", "w": ["scar"], "c": "The mark an old cut leaves"},
				{"k": "clue", "w": ["cast"], "c": "Everybody acting in a play"},
				{"k": "clue", "w": ["stray"], "c": "A cat with no home"},
				{"k": "clue", "w": ["salty"], "c": "How the sea tastes"},
				{"k": "clue", "w": ["scary"], "c": "Like a ghost story at midnight"},
			], "stars": [{"k": "seven", "n": 1}, NO_HINT]},
			{"letters": "DOLPHIN", "goal": [
				{"k": "clue", "w": ["lid"], "c": "It keeps the jar shut"},
				{"k": "clue", "w": ["hip"], "c": "The joint at the top of your leg"},
				{"k": "clue", "w": ["pod"], "c": "Peas grow in one"},
				{"k": "clue", "w": ["nod"], "c": "Say yes without a word"},
				{"k": "clue", "w": ["pond"], "c": "Home for ducks and lily pads"},
				{"k": "clue", "w": ["lion"], "c": "A big cat with a mane"},
				{"k": "clue", "w": ["idol"], "c": "A star with adoring fans"},
				{"k": "clue", "w": ["plod"], "c": "Walk slowly and heavily"},
			], "stars": [{"k": "seven", "n": 1}, {"k": "any", "n": 14}]},
			{"letters": "COURAGE", "goal": [
				{"k": "clue", "w": ["rug"], "c": "A small carpet"},
				{"k": "clue", "w": ["cage"], "c": "Bars all round a hamster"},
				{"k": "clue", "w": ["ogre"], "c": "A fairy-tale brute"},
				{"k": "clue", "w": ["euro"], "c": "Money in Spain and France"},
				{"k": "clue", "w": ["cure"], "c": "It makes an illness go away"},
				{"k": "clue", "w": ["cargo"], "c": "What a ship is loaded with"},
				{"k": "clue", "w": ["argue"], "c": "Disagree out loud"},
				{"k": "clue", "w": ["rogue"], "c": "A charming troublemaker"},
				{"k": "clue", "w": ["cougar"], "c": "A big wild cat, or puma"},
			], "stars": [{"k": "seven", "n": 1}, NO_HINT]},
		]},
	{"name": "Chains", "cloth": "The river", "kind": "chain",
		"about": "Each word must start where the last one ended. Undo links as often as you like.",
		"racks": [
			{"letters": "PRESENT", "goal": [{"k": "chain", "n": 6, "over": 1}],
				"stars": [{"k": "links", "n": 10}, NO_HINT]},
			{"letters": "THEATRE", "goal": [{"k": "chain", "n": 6, "over": 1, "min": 4}],
				"stars": [{"k": "linked", "l": 6, "n": 1}, NO_HINT]},
			{"letters": "HARVEST", "goal": [{"k": "chain", "n": 7, "over": 1, "climb": true}],
				"stars": [{"k": "linked", "l": 6, "n": 1}, {"k": "links", "n": 9}]},
			{"letters": "STRANGE", "goal": [{"k": "chain", "n": 6, "over": 1, "min": 4, "loop": true}],
				"stars": [{"k": "linked", "l": 5, "n": 4}, NO_HINT]},
			{"letters": "ELEGANT", "goal": [{"k": "chain", "n": 4, "over": 2, "min": 4}],
				"stars": [{"k": "links", "n": 5}, NO_HINT]},
		]},
	{"name": "Warp and Weft", "cloth": "The kite", "kind": "pair",
		"about": "Words that belong together: the same letters in a new order, or one letter changed.",
		"racks": [
			{"letters": "ELASTIC", "goal": [{"k": "sets", "size": 2, "n": 6}],
				"stars": [{"k": "sets", "size": 3, "n": 2}, {"k": "seven", "n": 1}]},
			{"letters": "LEOPARD", "goal": [{"k": "ladder", "from": "load", "to": "dear"}],
				"stars": [{"k": "steps", "n": 5}, NO_HINT]},
			{"letters": "GARMENT", "goal": [
				{"k": "clue", "w": ["tar", "rat"], "c": "ART in a new order", "of": "art"},
				{"k": "clue", "w": ["earn"], "c": "NEAR in a new order", "of": "near"},
				{"k": "clue", "w": ["gear"], "c": "RAGE in a new order", "of": "rage"},
				{"k": "clue", "w": ["mane", "mean"], "c": "NAME in a new order", "of": "name"},
				{"k": "clue", "w": ["mate", "meat", "tame"], "c": "TEAM in a new order", "of": "team"},
				{"k": "clue", "w": ["tear"], "c": "RATE in a new order", "of": "rate"},
				{"k": "clue", "w": ["range"], "c": "ANGER in a new order", "of": "anger"},
				{"k": "clue", "w": ["grate"], "c": "GREAT in a new order", "of": "great"},
			], "stars": [{"k": "seven", "n": 1}, {"k": "sets", "size": 3, "n": 3}]},
			{"letters": "SOLDIER", "goal": [{"k": "ladder", "from": "lord", "to": "side"}],
				"stars": [{"k": "steps", "n": 6}, {"k": "seven", "n": 1}]},
			{"letters": "PLASTER", "goal": [{"k": "sets", "size": 3, "n": 4}],
				"stars": [{"k": "sets", "size": 4, "n": 1}, NO_HINT]},
			{"letters": "DESTINY", "goal": [{"k": "ladder", "from": "dent", "to": "side"}],
				"stars": [{"k": "seven", "n": 2}, NO_HINT]},
		]},
	{"name": "Masterpieces", "cloth": "The tapestry", "kind": "master",
		"about": "Everything you've learned, and the long word at the heart of each rack.",
		"racks": [
			{"letters": "SPARKLE", "goal": [{"k": "sets", "size": 2, "n": 4}, {"k": "has", "s": "k", "n": 6},
				{"k": "clue", "w": ["sparkle"], "c": "Glitter like a diamond"}],
				"stars": [{"k": "len", "l": 5, "n": 8}, NO_HINT]},
			{"letters": "SUNRISE", "goal": [{"k": "start", "s": "r", "n": 6}, {"k": "len", "l": 5, "n": 4},
				{"k": "clue", "w": ["sunrise"], "c": "First light of the day"}],
				"stars": [{"k": "len", "l": 6, "n": 3}, {"k": "same", "n": 3}]},
			{"letters": "LEATHER", "goal": [{"k": "double", "n": 4}, {"k": "has", "s": "ea", "n": 7},
				{"k": "clue", "w": ["leather"], "c": "Boots and belts are made of it"}],
				"stars": [{"k": "len", "l": 6, "n": 3}, NO_HINT]},
			{"letters": "MARBLED", "goal": [{"k": "start", "s": "b", "n": 6}, {"k": "end", "s": "ed", "n": 4},
				{"k": "clue", "w": ["marbled"], "c": "Swirled like fancy paper"},
				{"k": "clue", "w": ["rambled"], "c": "Talked on and on, or went hiking"}],
				"stars": [{"k": "every", "l": 6}, {"k": "sets", "size": 3, "n": 2}]},
			{"letters": "THREADS", "goal": [{"k": "acrostic"}, {"k": "sets", "size": 2, "n": 5},
				{"k": "clue", "w": ["threads"], "c": "You've been weaving with these"}],
				"stars": [{"k": "seven", "n": 3}, {"k": "len", "l": 6, "n": 4}]},
		]},
]


## Every rack in order, with the chapter, the place in it, and an id for saves.
static func journey() -> Array:
	var out := []
	for c in CHAPTERS.size():
		var racks: Array = CHAPTERS[c].racks
		for r in racks.size():
			out.append({
				"id": str(racks[r].letters).to_lower(), "letters": racks[r].letters,
				"chapter": c, "at": r, "of": racks.size(), "kind": CHAPTERS[c].kind,
				"goal": racks[r].goal, "stars": racks[r].stars,
			})
	return out
