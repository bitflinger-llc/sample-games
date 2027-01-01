extends RefCounted
## Six wards made for the arc lantern. The parent keeps wards in its
## `journeys` rule, a list, so this one is put in front and the parent's own
## road stays open behind it.


static func road() -> Dictionary:
	return {"name": "The Storm Road", "wards": [
		{"id": "thunder", "name": "First Thunder", "about": "Motes come packed together. The arc's light leaps from one to the next.",
			"lanterns": ["spark", "arc"], "purse": 36, "lives": 10, "goal": {"without": "spark"}, "tough": 1.2, "grows": 0.12,
			"tips": ["An arc is weak against one gloom alone and strong against a crowd.", "Put an arc where the road bends: the crowd stays in reach for longer."],
			"map": ["##t####t##t#", "S....#o#...G", "##o#.###.o##", "#o##.oo#.#t#", "#t##.....###", "###o##o#o###", "#t###t####t#"],
			"waves": ["12 motes", "8 mist", "24 motes", "10 mist & 12 motes", "36 motes", "8 wisp & 30 motes"]},
		{"id": "rivers", "name": "Two Rivers", "about": "Two roads run side by side, close enough for light to leap across.",
			"lanterns": ["spark", "frost", "arc"], "purse": 58, "lives": 10, "goal": {"most": 7}, "tough": 0.85, "grows": 0.15,
			"tips": ["A stone between the roads lets one arc light both."],
			"map": ["##o##o###o##", "S..........#", "~o~~o~~o~~.~", "S........~.~", "##o#o##O.#.#", "#t#o##o#...#", "###t##t###G#"],
			"waves": ["8 mist & 6 mist@2", "16 motes & 12 motes@2", "6 wisp & 9 mist@2", "8 rime & 8 rime@2", "1 hulk & 24 motes@2", "12 wisp & 12 wisp@2", "36 motes & 36 motes@2", "2 hulk & 40 motes@2, 24 motes"]},
		{"id": "lone", "name": "Lone Walkers", "about": "Hulks and husks, far apart. There is nothing here for the light to leap to.",
			"lanterns": ["spark", "frost", "flare", "arc"], "purse": 56, "lives": 10, "goal": {"without": "arc"}, "tough": 1.0, "grows": 0.14,
			"tips": ["When they walk alone, one hard hit beats a leaping one."],
			"map": ["S.o####t####", "#.##....o#t#", "#.o#.o#.####", "#.##.O#..o##", "#....#to.###", "##o#o###....", "#t####t##o#G"],
			"waves": ["4 husk", "1 hulk", "7 husk", "20 motes", "2 hulk & 4 husk", "10 husk", "4 hulk & 24 motes"]},
		{"id": "five", "name": "Five Stones", "about": "Only five stones on the whole road. Brighten what you have, and choose its branch well.",
			"lanterns": ["spark", "frost", "flare", "arc"], "purse": 50, "lives": 10, "goal": {"coins": 60}, "tough": 1.3, "grows": 0.14,
			"tips": ["The last brightening offers two branches. You can take it back until you send."],
			"map": ["####t####t##", "S..#....####", "#t.#.oo.#t##", "#o.#.##...##", "##...#O##.##", "#t##t##t#.o#", "#########..G"],
			"waves": ["10 mist", "20 motes", "8 wisp", "5 husk & 10 motes", "2 hulk", "30 motes & 6 rime", "8 husk & 10 wisp"]},
		{"id": "switch", "name": "Switchbacks", "about": "The road folds back on itself. Light leaps from fold to fold.",
			"lanterns": ["spark", "frost", "flare", "beacon", "arc"], "purse": 50, "lives": 10, "goal": {"most": 7}, "tough": 1.45, "grows": 0.17,
			"tips": ["Between two folds an arc can hit the front of a wave and its tail at once."],
			"map": ["S.........o#", "#o#o##o##.##", "#.........##", "#.#o#o#oO###", "#.........##", "##o#o##o#.o#", "#t##t##t#G##"],
			"waves": ["14 mist", "30 motes", "7 blot", "12 rime & 2 mender", "50 motes", "3 hulk & 10 blot", "14 husk & 14 wisp", "4 hulk & 60 motes, 2 mender"]},
		{"id": "front", "name": "The Storm Front", "about": "Three roads, and the Hush behind the thunder.",
			"lanterns": ["spark", "frost", "flare", "beacon", "arc"], "purse": 78, "lives": 10, "goal": {"most": 10}, "tough": 1.15, "grows": 0.14,
			"tips": ["All three roads meet in the middle. So can your light."],
			"map": ["S...#o#o...S", "#o#.#t##.#o#", "##O......O##", "#oo##.#oo#t#", "S........o##", "##o#oo#o.#t#", "#t####t#...G"],
			"waves": ["8 mist & 8 mist@2 & 6 mist@3", "24 motes & 24 motes@3", "10 wisp@2 & 6 husk@3", "2 hulk & 20 motes@2", "8 blot@3 & 10 rime@2", "14 wisp & 14 wisp@2 & 14 wisp@3", "3 hulk@3 & 10 husk & 2 mender@2", "50 motes & 50 motes@2", "4 hulk & 10 blot@3 & 10 rime@2", "1 hush@3, 30 motes & 30 motes@2"]},
	]}
