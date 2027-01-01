extends RefCounted
## The winter season: ten days with rules of their own. Berries lie under
## snow, mosslings away from any warmth roll up into snowballs, the pond is
## ice, and the storm pushes. The parent's season.gd says what goes in a day.


static func colours(from: Dictionary) -> Dictionary:
	var out := from.duplicate()
	out.merge({"sky": "b9cbe8", "grass": "e4ecf7", "berry": "d7263d", "keeper": "2f5fb8", "hat": "e3386b", "well": "b5394f", "stone": "9aa3bd",
		"wild": "c6d4ea", "path": "b9a58c", "snow": 1.0, "pine": "2a7a5f", "tuft": "a9bcd6", "petals": ["ffffff00", "ffffff", "d7263d"],
		"spot": "2b4f8f", "print": "8fa6cc", "drop": "ffffff", "cloth": "3f78c9"}, true)
	return out


static func berries(from: Dictionary) -> Dictionary:
	var out := from.duplicate(true)
	out.red.merge({"name": "Hollyberry", "colour": "d7263d"}, true)
	out.gold.merge({"name": "Rosehip", "colour": "f08a24"}, true)
	out.blue.merge({"name": "Iceberry", "colour": "2f7fe0"}, true)
	return out


static func kinds(from: Dictionary) -> Dictionary:
	var out := from.duplicate(true)
	out.fern.merge({"name": "Holly", "colour": "2fb57c", "loves": "blue"}, true)
	out.marigold.merge({"name": "Ember", "colour": "f2a65a", "loves": "moon"}, true)
	out.puddle.merge({"name": "Icicle", "colour": "5ab6ff", "loves": "red"}, true)
	out.dusk.merge({"name": "Midnight", "colour": "7f6bff", "loves": "gold"}, true)
	out.clover.merge({"name": "Mistletoe", "colour": "a5d65a"}, true)
	out.coral.merge({"name": "Robin", "colour": "f0604f"}, true)
	out.thistle.merge({"name": "Sugarplum", "colour": "ff8fd0"}, true)
	out.prism.merge({"name": "Aurora", "colour": "e9e4ff"}, true)
	return out


## In winter the pond comes first, and it is frozen.
static func lands(from: Dictionary) -> Dictionary:
	var out := from.duplicate(true)
	out.pond.merge({"name": "the frozen pond", "cost": 10, "ice": true, "ground": "d3e2f5", "water": "9fd0ee", "leaf": "3f8f8a"}, true)
	out.orchard.merge({"name": "the winter orchard", "cost": 18, "ground": "ece6e6", "leaf": "7a8f4a"}, true)
	out.grove.merge({"name": "the north wood", "ground": "bccbe6", "leaf": "3f5a8f"}, true)
	return out


static func days() -> Array:
	return [
		{"id": "snow", "title": "First snow", "light": 290, "buried": true,
			"say": "It fell all night. Three mosslings in scarves look at you, and then at the white heaps where the pines were.",
			"steps": [
				{"say": "Stand by a white heap and brush the snow off.", "goals": [{"do": "dig", "n": 1, "say": "Dig out a pine"}]},
				{"say": "Its berry goes to a mossling, and the mossling makes a shard of ice.", "goals": [{"do": "feed", "n": 3, "say": "Feed 3 mosslings"}]},
				{"say": "Snow settles on each pine again as its berry grows back.", "goals": [{"do": "split", "n": 2, "say": "Raise 2 young ones"}, {"do": "bank", "n": 12, "say": "Bank 12 glints today"}]},
			],
			"star": {"do": "dig", "n": 24, "say": "Dig out 24 berries"}},
		{"id": "warm", "title": "The warm well", "light": 260, "buried": true, "cold": true,
			"say": "The well steams. Mosslings near it stay warm, and the more glints you bank, the further the warmth goes. Away from it they roll up into snowballs.",
			"steps": [
				{"say": "Ring the bell. The ones that walk with you stay warm too.", "goals": [{"do": "gather", "n": 5, "say": "Have 5 at the well at once"}]},
				{"say": "A snowball isn't hurt, only shut. Stand by it for a moment.", "goals": [{"do": "thaw", "n": 3, "say": "Thaw 3 snowballs"}, {"do": "bank", "n": 20, "say": "Bank 20 glints today"}]},
				{"say": "Stand at the well and spend some glints on the ranch.", "goals": [{"do": "buy", "n": 1, "say": "Buy something at the well"}]},
			],
			"star": {"do": "gather", "n": 9, "say": "Have 9 at the well at once"}},
		{"id": "ice", "title": "Skating", "light": 270, "buried": true, "cold": true,
			"say": "The pond behind the west gate has frozen right through. Iceberries grow round it. You won't stop where you meant to.",
			"steps": [
				{"say": "Mend the west gate.", "goals": [{"do": "open:pond", "n": 1, "say": "Open the pond"}]},
				{"say": "Let go early: the ice carries you. Two iceberries out of three meals make an Icicle.", "goals": [{"do": "have:puddle", "n": 3, "say": "Have 3 Icicles"}]},
				{"say": "Hollies love iceberries. A berry it loves makes a mossling's glint worth two.", "goals": [{"do": "favourite", "n": 6, "say": "Give 6 mosslings the berry they love"}]},
			],
			"star": {"do": "bank", "n": 30, "say": "Bank 30 glints today"}},
		{"id": "tracks", "title": "Tracks in the snow", "light": 270, "buried": true, "strays": 3,
			"say": "Three lines of prints lead away from the well, and none lead back.",
			"steps": [
				{"say": "Follow a line of prints to its end, ring the bell and walk home.", "goals": [{"do": "home", "n": 3, "say": "Bring 3 strays to the well"}]},
				{"say": "Cold paws, empty bellies.", "goals": [{"do": "fed", "n": 1, "say": "Feed everyone once"}, {"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "bank", "n": 34, "say": "Bank 34 glints today"}},
		{"id": "lanterns", "title": "Lamplighter", "light": 280, "night": true, "buried": true, "cold": true,
			"say": "By four o'clock it is dark. The lanterns take two glints each, and a mossling in their light stays warm.",
			"steps": [
				{"say": "Where will the herd spend the evening? Light it there.", "goals": [{"do": "light", "n": 3, "say": "Light 3 lanterns"}]},
				{"say": "Bring them into the light, and keep it burning.", "goals": [{"do": "warm", "n": 60, "of": 8, "say": "Keep 8 in the light for 60 seconds"}]},
				{"say": "Supper by lamplight.", "goals": [{"do": "bank", "n": 20, "say": "Bank 20 glints tonight"}]},
			],
			"star": {"do": "lit", "n": 13, "say": "Have 13 in the light at once"}},
		{"id": "storm", "title": "The snowstorm", "light": 290, "cold": true, "buried": true, "storm": {"step": 1, "wait": 40, "wind": true},
			"say": "The wind has gone round to the north. It will push you, and it will push them further.",
			"steps": [
				{"say": "Put up a roof before it comes. Think which way they will be blown.", "goals": [{"do": "build", "n": 1, "say": "Put up a roof"}]},
				{"say": "Ring, and walk them in under the cloth.", "goals": [{"do": "shelter", "n": 30, "of": 7, "say": "Keep 7 sheltered for 30 seconds"}]},
				{"say": "Quiet again. Some may need thawing.", "goals": [{"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "dry", "n": 13, "say": "Have 13 under a roof at once"}},
		{"id": "orchard", "title": "Rosehips", "light": 290, "cold": true, "buried": true,
			"say": "Someone has to try what the old orchard grows in winter. Now there are three berries, and they can be mixed.",
			"steps": [
				{"say": "The east gate is frozen shut. Mend it.", "goals": [{"do": "open:orchard", "n": 1, "say": "Open the orchard"}]},
				{"say": "Two rosehips make an Ember. One of each berry makes something rarer.", "goals": [{"do": "have:marigold", "n": 3, "say": "Have 3 Embers"}, {"do": "rare", "n": 1, "say": "Raise a rare kind"}]},
				{"say": "Winter fruit is worth a proper day's work.", "goals": [{"do": "bank", "n": 26, "say": "Bank 26 glints today"}]},
			],
			"star": {"do": "plant", "n": 2, "say": "Plant 2 beds"}},
		{"id": "gifts", "title": "Gifts for a magpie", "light": 280, "magpie": true, "buried": true,
			"say": "A magpie has been taking the ice. It is a hungry month for thieves as well.",
			"steps": [
				{"say": "It lands by a shard and looks round first. Run at it.", "goals": [{"do": "shoo", "n": 5, "say": "Chase the magpie off 5 times"}]},
				{"say": "Its nest is in the orchard, open to the snow. You could be kind.", "goals": [{"do": "gift", "n": 5, "say": "Leave 5 glints at its nest"}]},
				{"say": "Fill the beds while it watches.", "goals": [{"do": "plant", "n": 4, "say": "Plant 4 beds"}, {"do": "bank", "n": 24, "say": "Bank 24 glints today"}]},
			],
			"star": {"do": "bank", "n": 36, "say": "Bank 36 glints today"}},
		{"id": "wood", "title": "The north wood", "light": 300, "cold": true, "buried": true,
			"say": "Past the north gate the snow is blue, and small lights go out when you look at them. Those are eyes.",
			"steps": [
				{"say": "Mend the north gate.", "goals": [{"do": "open:grove", "n": 1, "say": "Open the wood"}]},
				{"say": "Midnights run from anyone who walks at them. Hold a berry, stand quite still, and let them come.", "goals": [{"do": "tame", "n": 4, "say": "Make friends with 4 shy ones"}]},
				{"say": "Any three different berries make a rare kind.", "goals": [{"do": "rare", "n": 3, "say": "Have 3 different rare kinds"}, {"do": "favourite", "n": 8, "say": "Give 8 mosslings the berry they love"}]},
			],
			"star": {"do": "kinds", "n": 7, "say": "Have 7 kinds at once"}},
		{"id": "midwinter", "title": "Midwinter night", "light": 340, "night": true, "cold": true, "visitors": ["puddle", "marigold", "dusk", "coral", "clover", "thistle", "prism"],
			"say": "The longest night, and seven visitors have walked through the snow to see your ranch by lamplight.",
			"steps": [
				{"say": "First, light. The ring is south of the well.", "goals": [{"do": "light", "n": 4, "say": "Light 4 lanterns"}]},
				{"say": "Lead the kinds they came for into the ring.", "goals": [{"do": "visitors", "n": 5, "say": "Please 5 visitors"}]},
				{"say": "Now call everyone in to the warm.", "goals": [{"do": "gather", "n": 14, "say": "Have 14 at the well at once"}, {"do": "bank", "n": 32, "say": "Bank 32 glints tonight"}]},
			],
			"star": {"do": "visitors", "n": 7, "say": "Please all 7 visitors"},
			"end": "Nobody wants to be the first to go home. The herd sleeps in a heap against the warm stones, scarves and all, and over the north wood the sky turns green. From tomorrow the days get longer."},
	]
