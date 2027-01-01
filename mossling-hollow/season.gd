extends RefCounted
## A season at the hollow, as data. `Variations.rule("season")` holds it, so a
## game built on this one can bring its own.
##
## A day has an `id`, a `title`, what it `say`s in the morning, and `steps`
## done in order. Each step has a `say` and `goals`, and is over when all its
## goals are. A day may also have:
##   `light`    how many seconds until dusk
##   `star`     one more goal, for those who want it
##   `night`    true for a day played in the dark
##   `storm`    {step, wait, wind}: rain from that step on, until it is done
##   `strays`   how many mosslings are lost, `magpie` true for a glint thief
##   `buried`, `cold`   winter: berries under snow, mosslings that get cold
##   `visitors` the kinds the visitors to the fair ask for
##
## A goal is {do, n, say}. What `do` can be:
##   counted today: pick, feed, favourite, glint, bank, split, ring, home,
##     shoo, gift, plant, tame, dig, thaw, light, buy, build
##   as things are: herd, gather (near the well), fed (everyone, once),
##     kinds, rare, visitors, `have:<kind>`, `open:<land>`
##   seconds with `of` mosslings there: shelter (roof), warm (lit lantern)


static func berries() -> Dictionary:
	return {
		"red": {"name": "Redberry", "colour": "e3386b", "shape": "round"},
		"gold": {"name": "Sunberry", "colour": "f6b93b", "shape": "star"},
		"blue": {"name": "Dewberry", "colour": "3f8cff", "shape": "drop"},
		"moon": {"name": "Mooncap", "colour": "b48cff", "shape": "moon"},
	}


## What a young mossling is depends on its parent's last three berries: two or
## three alike make the first four kinds, three different ones the rare four.
static func kinds() -> Dictionary:
	return {
		"fern": {"name": "Fern", "colour": "3ddc97", "from": ["red", "red"], "loves": "gold", "way": "Happy with anything."},
		"marigold": {"name": "Marigold", "colour": "ffb52e", "from": ["gold", "gold"], "loves": "blue", "gift": "ears", "way": "Hears the bell from twice as far."},
		"puddle": {"name": "Puddle", "colour": "4aa3ff", "from": ["blue", "blue"], "loves": "moon", "gift": "rain", "way": "Eats in any weather."},
		"dusk": {"name": "Dusk", "colour": "9a7bff", "from": ["moon", "moon"], "loves": "red", "gift": "rest", "way": "Never gets cold."},
		"clover": {"name": "Clover", "colour": "a8e05f", "from": ["red", "gold", "blue"], "loves": "moon", "gift": "quick", "way": "Makes its glint in half the time."},
		"coral": {"name": "Coral", "colour": "ff7a6b", "from": ["red", "gold", "moon"], "loves": "blue", "gift": "heat", "way": "Keeps its neighbours warm."},
		"thistle": {"name": "Thistle", "colour": "e06bd0", "from": ["red", "blue", "moon"], "loves": "gold", "gift": "guard", "way": "Magpies keep away from it."},
		"prism": {"name": "Prism", "colour": "f4f1ff", "from": ["gold", "blue", "moon"], "loves": "red", "gift": "rich", "way": "Its glints count for two more."},
	}


## The four lands. The meadow is as wide as the rule `hollow.size`; the others
## lie `at` a side of it.
static func lands() -> Dictionary:
	return {
		"meadow": {"name": "the meadow", "side": [0, 0], "size": 0, "berry": "red", "bushes": 7, "ground": "62b356", "leaf": "2f8a4a", "look": "meadow"},
		"orchard": {"name": "the orchard", "side": [1, 0], "size": 12, "berry": "gold", "bushes": 5, "cost": 10, "ground": "9dbb4c", "leaf": "7b9a2e", "look": "orchard"},
		"pond": {"name": "the pond", "side": [-1, 0], "size": 12, "berry": "blue", "bushes": 5, "cost": 18, "ground": "4fae86", "leaf": "2b7f78", "water": "3f9fc4", "look": "pond"},
		"grove": {"name": "the dark grove", "side": [0, -1], "size": 12, "berry": "moon", "bushes": 5, "cost": 24, "ground": "4a7a6a", "leaf": "3b4f86", "look": "grove"},
	}


## Where things stand. A thing in a land that is still shut is out of reach.
static func places() -> Dictionary:
	return {
		"roofs": [[-8.5, 8.5], [9, -9.5], [24, 6.5], [-24, 6.5]],
		"beds": [[6.5, 9.5], [-10, -6], [11, 5.5], [24, -6.5], [-24, -7], [6, -24]],
		"lanterns": [[7, 2.8], [-7, 3.2], [0, -8.5], [21, -3], [-21, 3], [-3.5, -23]],
		"strays": [[29.5, 6], [-30, 4.5], [-6, -13], [-12.8, 4.5], [12.5, 8]],
		"nest": [30, -4.5],
		"ring": [0, 10],
	}


static func shop() -> Array:
	return [
		{"id": "basket", "name": "Bigger basket", "say": "Carry two more berries", "costs": [8, 14, 22]},
		{"id": "boots", "name": "Soft boots", "say": "Walk faster", "costs": [12, 20]},
		{"id": "bell", "name": "Clear bell", "say": "Heard from further, and followed for longer", "costs": [12]},
		{"id": "soil", "name": "Rich soil", "say": "Berries grow back sooner", "costs": [16]},
		{"id": "flowers", "name": "Flower bed", "say": "Only for looks", "costs": [8], "at": [5.5, -6.5]},
		{"id": "bunting", "name": "Bunting", "say": "Only for looks", "costs": [10], "at": [0, 14.2]},
		{"id": "bench", "name": "Bench", "say": "Only for looks", "costs": [6], "at": [-4.5, -4.5]},
		{"id": "statue", "name": "Golden mossling", "say": "Only for looks", "costs": [45], "at": [4.6, 4.4]},
	]


static func days() -> Array:
	return [
		{"id": "first", "title": "First morning", "light": 300,
			"say": "Your aunt has left you her ranch, three hungry mosslings and a basket. See what they like.",
			"steps": [
				{"say": "Walk up to a bush to pick its berry.", "goals": [{"do": "pick", "n": 1, "say": "Pick a berry"}]},
				{"say": "The three dots over a mossling are its meals. Take the berry to one with empty dots.", "goals": [{"do": "feed", "n": 1, "say": "Feed a mossling"}]},
				{"say": "It is making a glint. Wait beside it, then walk over the glint.", "goals": [{"do": "glint", "n": 1, "say": "Pick up a glint"}]},
				{"say": "Glints only count once they are in the well.", "goals": [{"do": "bank", "n": 1, "say": "Drop it in the well"}]},
				{"say": "Three meals, and one mossling becomes two.", "goals": [{"do": "split", "n": 2, "say": "Raise 2 young ones"}, {"do": "bank", "n": 12, "say": "Bank 12 glints today"}]},
			],
			"star": {"do": "herd", "n": 7, "say": "Have a herd of 7"}},
		{"id": "bell", "title": "Bell for breakfast", "light": 250,
			"say": "There was a bell in the shed. Mosslings that hear it follow you for a while.",
			"steps": [
				{"say": "Go near some mosslings and ring the bell.", "goals": [{"do": "ring", "n": 1, "say": "Ring the bell"}]},
				{"say": "Walk while they follow. Ring again if they lose interest.", "goals": [{"do": "gather", "n": 5, "say": "Have 5 at the well at once"}]},
				{"say": "Nobody should go to bed hungry. A mossling that hasn't eaten today has a grey bubble.", "goals": [{"do": "fed", "n": 1, "say": "Feed everyone once"}, {"do": "bank", "n": 18, "say": "Bank 18 glints today"}]},
				{"say": "Stand at the well and spend some glints. It sells things for the ranch.", "goals": [{"do": "buy", "n": 1, "say": "Buy something at the well"}]},
			],
			"star": {"do": "bank", "n": 26, "say": "Bank 26 glints today"}},
		{"id": "orchard", "title": "The orchard gate", "light": 260,
			"say": "Behind the east gate is the old orchard. A mossling is what its parent ate, your aunt wrote, and sunberries grow there.",
			"steps": [
				{"say": "Stand at the east gate and pay to have it mended.", "goals": [{"do": "open:orchard", "n": 1, "say": "Open the orchard"}]},
				{"say": "Two sunberries out of three meals, and the young one is a Marigold.", "goals": [{"do": "have:marigold", "n": 3, "say": "Have 3 Marigolds"}]},
				{"say": "Ferns love sunberries. A berry it loves makes a mossling's glint worth two.", "goals": [{"do": "favourite", "n": 6, "say": "Give 6 mosslings the berry they love"}]},
			],
			"star": {"do": "bank", "n": 32, "say": "Bank 32 glints today"}},
		{"id": "strays", "title": "Footprints", "light": 260, "strays": 3,
			"say": "Three mosslings got lost in the night. They left tracks, and they will come to a bell.",
			"steps": [
				{"say": "Follow a line of footprints to its end, ring the bell and walk home to the well.", "goals": [{"do": "home", "n": 3, "say": "Bring 3 strays to the well"}]},
				{"say": "They have had a fright, and so has everyone else. Breakfast all round.", "goals": [{"do": "fed", "n": 1, "say": "Feed everyone once"}, {"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "bank", "n": 36, "say": "Bank 36 glints today"}},
		{"id": "rain", "title": "Rain on the way", "light": 280, "storm": {"step": 1, "wait": 35},
			"say": "The swallows are low. Mosslings hate to be wet: they won't eat a thing in the rain without a roof.",
			"steps": [
				{"say": "There are three places for a roof. Near the berries, or near the well? You choose.", "goals": [{"do": "build", "n": 1, "say": "Put up a roof"}]},
				{"say": "Ring the bell and lead them under. They stay once they are dry.", "goals": [{"do": "shelter", "n": 30, "of": 7, "say": "Keep 7 dry for 30 seconds"}]},
				{"say": "The rain is over, and everything has grown.", "goals": [{"do": "bank", "n": 26, "say": "Bank 26 glints today"}]},
			],
			"star": {"do": "dry", "n": 13, "say": "Have 13 under a roof at once"}},
		{"id": "pond", "title": "The pond", "light": 280,
			"say": "West of the meadow is the pond, with dewberries round it. Now there are three berries, and they can be mixed.",
			"steps": [
				{"say": "The west gate needs mending too.", "goals": [{"do": "open:pond", "n": 1, "say": "Open the pond"}]},
				{"say": "Tap a berry in your basket to choose what you feed. Two dewberries make a Puddle.", "goals": [{"do": "have:puddle", "n": 3, "say": "Have 3 Puddles"}]},
				{"say": "One red, one sun and one dewberry, all to the same mossling. What will it be?", "goals": [{"do": "rare", "n": 1, "say": "Raise a rare kind"}]},
			],
			"star": {"do": "favourite", "n": 12, "say": "Give 12 mosslings the berry they love"}},
		{"id": "magpie", "title": "The magpie", "light": 270, "magpie": true,
			"say": "Something has been at the glints. Something black and white, with a long tail.",
			"steps": [
				{"say": "The magpie lands by a glint and looks round first. Run at it.", "goals": [{"do": "shoo", "n": 5, "say": "Chase the magpie off 5 times"}]},
				{"say": "It has a nest in the orchard, and it isn't lined with much. Perhaps it only wants to be asked.", "goals": [{"do": "gift", "n": 5, "say": "Leave 5 glints at its nest"}]},
				{"say": "It watches you work, and keeps its beak to itself.", "goals": [{"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "bank", "n": 36, "say": "Bank 36 glints today"}},
		{"id": "planting", "title": "Planting day", "light": 280,
			"say": "The magpie dug up some seed packets. There are six beds round the valley. What grows in each is up to you.",
			"steps": [
				{"say": "Stand at a bed with the berry you want chosen in your basket.", "goals": [{"do": "plant", "n": 4, "say": "Plant 4 beds"}]},
				{"say": "The book in the menu says what each kind loves. A berry it loves makes a glint worth two.", "goals": [{"do": "favourite", "n": 9, "say": "Give 9 mosslings the berry they love"}, {"do": "bank", "n": 34, "say": "Bank 34 glints today"}]},
			],
			"star": {"do": "plant", "n": 5, "say": "Plant 5 beds"}},
		{"id": "grove", "title": "The dark grove", "light": 290,
			"say": "The north gate has moss on its hinges. Eyes behind it, too: someone lives there already.",
			"steps": [
				{"say": "Mend the north gate.", "goals": [{"do": "open:grove", "n": 1, "say": "Open the grove"}]},
				{"say": "Dusks run from anyone who walks at them. Hold a berry, stand quite still, and let them come to you.", "goals": [{"do": "tame", "n": 4, "say": "Make friends with 4 shy ones"}]},
				{"say": "Four berries now. Any three different ones make a rare kind.", "goals": [{"do": "rare", "n": 2, "say": "Have 2 different rare kinds"}, {"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "rare", "n": 3, "say": "Have 3 different rare kinds"}},
		{"id": "cold", "title": "The cold night", "light": 280, "night": true,
			"say": "A frost in summer. Your aunt left lanterns on posts for this. They take two glints each, and burn for a minute and a half.",
			"steps": [
				{"say": "Light lanterns near where they sleep.", "goals": [{"do": "light", "n": 3, "say": "Light 3 lanterns"}]},
				{"say": "Bring them into the light. The well keeps nobody warm tonight.", "goals": [{"do": "warm", "n": 60, "of": 10, "say": "Keep 10 in the light for 60 seconds"}]},
				{"say": "Nearly morning.", "goals": [{"do": "bank", "n": 26, "say": "Bank 26 glints tonight"}]},
			],
			"star": {"do": "lit", "n": 15, "say": "Have 15 in the light at once"}},
		{"id": "fair", "title": "The fair", "light": 300, "visitors": ["marigold", "puddle", "dusk", "clover", "thistle", "coral", "prism"],
			"say": "Seven visitors, and each has come to see one kind. You needn't please them all.",
			"steps": [
				{"say": "Lead the kinds they ask for into the ring, south of the well.", "goals": [{"do": "visitors", "n": 5, "say": "Please 5 visitors"}]},
				{"say": "They have dropped coins in the well. Finish the day as you like.", "goals": [{"do": "bank", "n": 28, "say": "Bank 28 glints today"}]},
			],
			"star": {"do": "visitors", "n": 7, "say": "Please all 7 visitors"}},
		{"id": "midsummer", "title": "Midsummer", "light": 320,
			"say": "The longest day. Your aunt's last page says: fill the well, call them all, and wait.",
			"steps": [
				{"say": "All day for it. Loved berries, planted beds, whatever works on your ranch.", "goals": [{"do": "bank", "n": 50, "say": "Bank 50 glints today"}, {"do": "rare", "n": 3, "say": "Have 3 different rare kinds"}]},
				{"say": "Now call them all.", "goals": [{"do": "gather", "n": 14, "say": "Have 14 at the well at once"}]},
			],
			"star": {"do": "kinds", "n": 8, "say": "Have all 8 kinds"},
			"end": "The well brims over. Glints drift up out of it like seeds, and every mossling in the valley watches them go. The ranch is yours now."},
	]


## After the season: a day like any other, with three wishes that change.
static func quiet_day(number: int) -> Dictionary:
	var wishes := [
		{"do": "bank", "n": 30, "say": "Bank 30 glints today"},
		{"do": "favourite", "n": 12, "say": "Give 12 mosslings the berry they love"},
		{"do": "gather", "n": 10, "say": "Have 10 at the well at once"},
		{"do": "split", "n": 5, "say": "Raise 5 young ones"},
		{"do": "kinds", "n": 7, "say": "Have 7 kinds at once"},
		{"do": "fed", "n": 1, "say": "Feed everyone once"},
		{"do": "rare", "n": 3, "say": "Have 3 different rare kinds"},
	]
	var goals := []
	for skip in [0, 2, 5]:
		goals.append(wishes[(number * 3 + skip) % wishes.size()])
	return {"id": "quiet", "title": "A quiet day", "light": 240, "say": "Nothing has to be done. Here are three things you could do.",
		"steps": [{"say": "Take your time.", "goals": goals}], "star": {"do": "kinds", "n": 8, "say": "Have all 8 kinds"}}
