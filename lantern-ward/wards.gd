extends RefCounted
## What the game is made of: the kinds of gloom, the lanterns, and the wards
## of the journey. All of it is handed over as rules, so a game built on this
## one can change a line or bring its own.


## Each kind of gloom. `shell` is taken off every hit, `warm` is how much of a
## slowing it shrugs off, `gap` the seconds between two in a row, `takes` the
## lights it puts out at the gate.
static func glooms() -> Dictionary:
	return {
		"mist": {"name": "Mist", "health": 20, "speed": 1.2, "bounty": 2, "gap": 0.7, "about": "Plain gloom. Any lantern will do."},
		"wisp": {"name": "Wisp", "health": 13, "speed": 2.3, "bounty": 2, "gap": 0.5, "size": 0.8, "about": "Very quick. Chill it, or light it early."},
		"husk": {"name": "Husk", "health": 34, "speed": 0.95, "bounty": 4, "gap": 1.0, "shell": 5.0, "about": "Its shell takes 5 off every hit. Small hits hardly count."},
		"motes": {"name": "Motes", "health": 8, "speed": 1.5, "bounty": 1, "gap": 0.24, "size": 0.55, "about": "Tiny, and many at once. Light that spreads does best."},
		"rime": {"name": "Rime", "health": 30, "speed": 1.25, "bounty": 3, "gap": 0.7, "warm": 0.8, "about": "Cold already, so frost hardly slows it."},
		"blot": {"name": "Blot", "health": 38, "speed": 1.0, "bounty": 2, "gap": 1.0, "size": 1.15, "splits": "motes", "splits_into": 4, "about": "Bursts into four motes when it fades."},
		"mender": {"name": "Mender", "health": 45, "speed": 1.0, "bounty": 6, "gap": 1.6, "mends": 6.0, "about": "Heals the gloom around it. Put it out first."},
		"hulk": {"name": "Hulk", "health": 210, "speed": 0.7, "bounty": 14, "gap": 2.6, "size": 1.5, "takes": 3, "about": "Slow and huge. Puts out 3 lights at the gate."},
		"hush": {"name": "The Hush", "health": 1100, "speed": 0.5, "bounty": 40, "gap": 6.0, "size": 2.0, "takes": 10, "warm": 0.4, "sheds": "wisp", "every": 3.5, "about": "The night itself. Wisps come loose from it as it walks."},
	}


static func lanterns(beacon: Script) -> Dictionary:
	return {
		"spark": {"name": "Spark", "cost": 10, "reach": 2.2, "harm": 3.2, "beats": 0.5, "slow": 0.0, "splash": 0.0, "colour": "f6b93b", "look": "spark",
			"about": "Quick little hits on one gloom.",
			"branches": [{"name": "Needle", "pierce": true, "about": "Goes through shells."}, {"name": "Flurry", "beats": 0.32, "about": "Hits 50% more often."}]},
		"frost": {"name": "Frost", "cost": 14, "reach": 2.0, "harm": 1.5, "beats": 0.8, "slow": 0.45, "splash": 0.8, "colour": "2ee6c5", "look": "frost",
			"about": "Slows the gloom it hits. Needs others to finish it.",
			"branches": [{"name": "Brittle", "brittle": 0.45, "about": "Chilled gloom takes 45% more harm."}, {"name": "Deep cold", "slow": 0.6, "splash": 1.3, "about": "Slows more, and more of them."}]},
		"flare": {"name": "Flare", "cost": 24, "reach": 2.6, "harm": 11, "beats": 1.6, "slow": 0.0, "splash": 1.0, "colour": "e3386b", "look": "flare",
			"about": "Slow, heavy bursts that spread. Good on shells.",
			"branches": [{"name": "Wildfire", "splash": 1.7, "about": "Bursts spread much wider."}, {"name": "Lance", "harm": 19, "splash": 0.4, "reach": 3.4, "about": "One hard hit from far off."}]},
		"beacon": {"name": "Beacon", "cost": 18, "reach": 1.8, "harm": 0, "beats": 1.0, "boost": 0.35, "colour": "ffe9b0", "look": "beacon", "script": beacon, "quick": false,
			"about": "Never hits. Lanterns in its reach do 35% more harm.",
			"branches": [{"name": "Hearth", "boost": 0.6, "about": "Helps its neighbours much more."}, {"name": "Tall", "lifts": 0.6, "reach": 2.3, "about": "Neighbours also reach further."}]},
	}


## The first journey: ten wards, each with one new thing to think about.
static func wards() -> Array:
	return [
		{"id": "lane", "name": "Lamp Lane", "about": "A short road and a quiet night. Learn to light it.",
			"lanterns": ["spark"], "purse": 30, "lives": 10, "goal": {"most": 5}, "tough": 1.0, "grows": 0.12,
			"tips": ["Choose Spark, touch a pale stone, then touch it again to build.", "Touch a lantern to brighten it.", "Two roads near one stone are better than one."],
			"map": ["#t#####t####", "S...##o#t###", "#to.#....#t#", "###.#.oo.###", "#t#...##.o#t", "####o##o...G", "##t####t####"],
			"waves": ["5 mist", "8 mist", "6 wisp", "10 mist", "8 mist & 6 wisp"]},
		{"id": "hollow", "name": "Husk Hollow", "about": "Husks wear shells that shrug off small hits. The flare hits hard.",
			"lanterns": ["spark", "flare"], "purse": 36, "lives": 10, "goal": {"coins": 40}, "tough": 0.9, "grows": 0.13,
			"tips": ["A flare's burst goes through a shell. A spark's hardly does."],
			"map": ["S..o##t###G#", "##.#....o#.#", "#o.#.oo.##.t", "t#.#.##.#o.#", "##...o#.##.#", "#t##o##....#", "###t####o#t#"],
			"waves": ["7 mist", "3 husk", "8 mist, 3 husk", "8 wisp", "7 husk", "8 husk & 10 mist"]},
		{"id": "ford", "name": "Cold Ford", "about": "Wisps run and hulks trudge. Frost makes time for the rest.",
			"lanterns": ["spark", "frost", "flare"], "purse": 36, "lives": 10, "goal": {"without": "flare"}, "tough": 1.2, "grows": 0.12,
			"tips": ["Frost slows everything close together. Put it where others can reach too.", "Rounded high stones let a lantern see further."],
			"map": ["S.........##", "~~o~~o~~o.t#", "#t........##", "##.o~~O#t###", "##.......o##", "#o##o#t#...#", "##t#######G#"],
			"waves": ["9 wisp", "8 mist, 6 wisp", "1 hulk", "14 wisp", "9 husk & 6 wisp", "2 hulk & 6 husk", "3 hulk, 12 husk & 10 wisp"]},
		{"id": "fork", "name": "The Fork", "about": "Two roads in, one road on. Hold the meeting place, or each arm?",
			"lanterns": ["spark", "frost", "flare"], "purse": 58, "lives": 10, "goal": {"most": 6}, "tough": 0.85, "grows": 0.18,
			"tips": ["The arrows show where the next wave comes in."],
			"map": ["S....###t###", "##o#.#o###t#", "t###.....o##", "#oo#.##O...#", "####.#t###.#", "S....#o##o.#", "##o##t####G#"],
			"waves": ["6 mist", "7 mist@2, 5 wisp", "5 husk & 8 mist@2", "24 motes", "10 wisp & 10 wisp@2", "2 hulk & 6 husk@2", "20 motes & 20 motes@2, 2 hulk"]},
		{"id": "beacon", "name": "The Old Beacon", "about": "Few stones, so make each count. A beacon lifts the lanterns beside it.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 56, "lives": 10, "goal": {"most": 6}, "tough": 1.55, "grows": 0.15,
			"tips": ["A beacon between two good lanterns is worth more than a third lantern far away."],
			"map": ["S...........", "#t####t###o.", "##..........", "t#.#O#oo#o#t", "##.........#", "###o#o#t#o.#", "#t########G#"],
			"waves": ["10 mist", "5 husk", "12 wisp", "2 hulk", "9 husk, 10 mist", "6 blot", "3 hulk & 10 wisp, 6 blot"]},
		{"id": "harbour", "name": "Harbour Hairpin", "about": "Over the water, motes come in clouds and blots burst into more.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 54, "lives": 10, "goal": {"without": "spark"}, "tough": 1.4, "grows": 0.17,
			"tips": ["Blots burst where they fade. A flare nearby catches what comes out."],
			"map": ["~~S~~~~~~~~~", "~o.......o~~", "~~~~~o~~.~~~", "~~.......o~~", "~O.~~oo~~~~~", "~~.........G", "~~~o~~o~~o~~"],
			"waves": ["20 motes", "5 blot", "30 motes, 6 wisp", "8 blot", "24 motes & 6 husk", "10 blot & 10 wisp", "2 hulk & 40 motes, 8 blot"]},
		{"id": "money", "name": "Candle Money", "about": "The gloom pays nothing tonight. All you have is in your purse now.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 220, "lives": 10, "goal": {"coins": 25}, "tough": 1.45, "grows": 0.1, "unpaid": true,
			"tips": ["Look at the waves to come before you spend. You can take back a build until you send."],
			"map": ["S..##o###t##", "##.t#...#o##", "#o.#o.#.####", "##.##.#..o#t", "#t....O#.###", "###o###o...#", "t####t####G#"],
			"waves": ["10 mist", "6 husk", "14 wisp", "28 motes & 4 rime", "2 hulk", "12 husk & 6 rime", "3 hulk & 30 motes, 12 husk"]},
		{"id": "causeway", "name": "Broken Causeway", "about": "Two roads that never meet, and one gate house to feed them both.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 88, "lives": 10, "goal": {"most": 8}, "tough": 0.95, "grows": 0.14,
			"tips": ["Stones in the middle can see both roads."],
			"map": ["~~o~~~~~o~~~", "S....~~....G", "~~o~....~o~~", "~~~~oOo~o~~~", "~~o~....~o~~", "S....~~....G", "~~~o~~~~o~~~"],
			"waves": ["8 mist & 6 mist@2", "8 rime", "6 husk@2, 8 wisp", "20 motes & 5 blot@2", "2 hulk & 8 rime@2", "12 wisp & 12 wisp@2", "8 husk & 2 hulk@2", "3 hulk & 3 hulk@2, 20 motes"]},
		{"id": "race", "name": "The Mill Race", "about": "One long road winding in. Menders walk with the rest tonight.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 60, "lives": 8, "goal": {"most": 7}, "tough": 1.3, "grows": 0.15,
			"tips": ["A mender heals what walks beside it. Quick, hard light beats slow, thin light."],
			"map": ["S..........#", "#to##o##o#.t", "#........#.#", "#.#oo~O~.o.#", "#.o#G....~.#", "#.~~o~~o~~.#", "#..........#"],
			"waves": ["10 mist & 1 mender", "10 rime", "10 husk & 1 mender", "14 wisp, 30 motes", "2 hulk & 2 mender", "10 blot & 2 mender", "16 husk & 2 mender", "4 hulk & 3 mender, 14 husk & 30 motes"]},
		{"id": "night", "name": "The Long Night", "about": "Everything you have met, from both sides, and then the Hush.",
			"lanterns": ["spark", "frost", "flare", "beacon"], "purse": 60, "lives": 10, "goal": {"most": 10}, "tough": 1.35, "grows": 0.13,
			"tips": ["The Hush is chilled only a little. Brittle frost and beacons make the most of every hit."],
			"map": ["S...##o#...S", "#o#.#t##.#o#", "t#O......O##", "##oo#.#oo#t#", "#o....o#####", "#t.o##o#o#t#", "##.........G"],
			"waves": ["8 mist & 8 mist@2", "12 wisp, 5 husk@2", "30 motes & 6 rime@2", "2 hulk & 1 mender", "8 blot & 10 wisp@2", "9 husk & 9 husk@2", "3 hulk@2 & 12 rime", "10 blot & 2 mender@2, 30 motes", "3 hulk & 3 hulk@2 & 2 mender", "1 hush, 10 rime@2"]},
	]


## Waves without end, for when the journey is done.
static func vigil() -> Dictionary:
	return {"id": "vigil", "name": "The Vigil", "about": "Waves without end. How long can you keep the light?", "endless": true,
		"purse": 70, "lives": 10, "tough": 1.0, "grows": 0.13,
		"map": ["S....#o#...S", "#oo#.#o#.#ot", "##O#.....###", "#o##o#.#oo##", "#......#t###", "#.~oo#o#o#t#", "#..........G"]}
