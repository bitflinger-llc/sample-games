extends RefCounted
## The journey: eight chapters as data. `layer.gd` puts them in the rule
## `chapters`, so a game built on this one can change, add or drop any.
##
## map: 24 by 14 (or any size). ~ deep water, comma flats the tide covers,
##   . sand, g grass, p path, m marsh, # cliff, T thick forest, w stream.
##   S is where you start. Any other letter or digit is a place, or a gate
##   that a place opens.
## close: how many of each thing grow within a few steps of the start.
## rest_from: how far into the day you may rest until morning (0.5 if left out).
## goals: done in order. Each `want` is one of
##   ["have", thing, n]  ["made", recipe]  ["ate"]  ["nights", n]
##   ["nights", n, "chapter"]: counted from the chapter's start, not the goal's
##   ["fire"]: one has been lit in this chapter; it may have burned out since
##   ["roof"]: a shelter of your own, or any place with `roof` finished
##   ["done", place]  ["any", [places], n]  ["lit", [places]]
##   ["watch", [places]]: all of them alight when the sun comes up


static func all() -> Array:
	return [ashore(), tide(), wood(), rain(), village(), storm(), choice(), crossing()]


static func ashore() -> Dictionary:
	return {
		"id": "ashore", "name": "Washed ashore", "day": 115.0, "night": 60.0, "fed": 0.62,
		"open": ["The ship is gone. The sea has left you on an empty shore, cold and hungry, with a red scarf and the rest of the day.", "Drag anywhere to walk. Stand beside a tree, a rock or a bush to gather from it."],
		"end": "From the headland you saw it: masts, far out on the flats. The wreck didn't sink. Someone may have seen your smoke, too.",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~~~~###TTTTTT##~~~~~~~~",
			"~~~~##gggTTgggg##~~~~~~~",
			"~~~#gggggggggggg##L#~~~~",
			"~~##ggTTggggggggg#gg#~~~",
			"~~#gggTTgggggTTggNgg#~~~",
			"~~ggggggggggggTTggg##~~~",
			"~~.gggggggggggggggg.~~~~",
			"~~..ggggggSggggggg..~~~~",
			"~~~...gggggggggg...~~~~~",
			"~~~~........U.....~~~~~~",
			"~~~~~~..........~~~~~~~~",
			"~~~~~~~~~....~~~~~~~~~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~~"],
		"things": {"wood": 14, "stone": 10, "berries": 8},
		"close": {"wood": 3, "stone": 3, "berries": 3},
		"rest_from": 0.3,
		"recipes": ["pick"],
		"places": {
			"U": {"kind": "site", "look": "boat", "name": "Upturned boat", "roof": true, "on": ".", "needs": {"wood": 2}, "say": "Propped up, the boat makes a dry roof. Rest under it when you like."},
			"N": {"kind": "site", "look": "leanto", "name": "Old lean-to", "roof": true, "needs": {"wood": 4, "stone": 3}, "burns": 90.0, "say": "The lean-to is patched, and its hearth is lit. Someone built this, long ago."},
			"L": {"kind": "site", "look": "signal", "name": "Signal", "needs": {"wood": 4, "stone": 2}, "say": "Smoke climbs over the headland. Out on the flats, you can see the masts of the ship."},
		},
		"goals": [
			{"say": "Gather wood and stone", "tip": "Stand beside a pine or a rock until the ring fills. This is for an axe. Camp and a signal will take about 9 wood and 5 stone more.", "want": [["have", "wood", 2], ["have", "stone", 1]]},
			{"say": "Make an axe", "tip": "Tap Axe at the bottom. With it, trees fall faster and give twice as much.", "want": [["made", "axe"]]},
			{"say": "Find something to eat", "tip": "Two handfuls of berries make a snack. Fed going down is hunger; it never stops.", "want": [["ate"]]},
			{"say": "Choose a camp before dark", "tip": "The boat is close and cheap, but needs a fire of its own. The lean-to has a hearth, and is near the headland. Roof and fire can be apart, in either order.", "want": [["roof"], ["fire"]]},
			{"say": "Light a signal, and see the morning", "tip": "In either order: climb to the headland before dark, or rest under your roof first. The arrow shows the way up.", "want": [["done", "L"], ["nights", 1, "chapter"]]},
		],
	}


static func tide() -> Dictionary:
	return {
		"id": "tide", "name": "Low tide", "day": 130.0, "night": 60.0, "tide": 52.0,
		"open": ["Twice a day the sea walks out and leaves the flats bare. Your ship's crates are scattered over the far bars.", "Watch the tide at the top of the screen. The flats are dry for about half a minute, then under water for about as long. Wading steals your warmth fast, and a crate makes you slow."],
		"end": "Rope, canvas, a dented kettle, and a page from the ship's log: \"Lamp seen inland, NE of the anchorage.\" You are not the only one here.",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~###gg..~~~~~~~~..~~~~~",
			"~##gggg..,,,,~~~..Q.~~~~",
			"~#gggTgg..,,,,,,,..~~~~~",
			"~#ggTTggg.,,,~~,,~~~~~~~",
			"~ggggTgggg.,,,~~,,,~~~~~",
			"~gggSggCgg..,,,,,,,,.P~~",
			"~gggggggg..,,,,~~,,,.W~~",
			"~#ggTTggg.,,,~~~~,,,,~~~",
			"~#gTTTgg..,,~~~~~~,,,,~~",
			"~##ggggg.,,,,~~~~,,..R~~",
			"~~##gg...,,~~~~~~~,,..~~",
			"~~~~~...~~~~~V,,,,,,~~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~~"],
		"things": {"wood": 12, "stone": 8, "berries": 6, "mussels": 9},
		"recipes": ["pick", "roast", "torch"],
		"places": {
			"C": {"kind": "camp", "look": "camp", "name": "Camp"},
			"W": {"kind": "sight", "look": "wreck", "name": "The wreck", "on": "."},
			"P": {"kind": "crate", "look": "crate", "name": "Crate", "to": "C", "on": ".", "say": "Rope and canvas."},
			"Q": {"kind": "crate", "look": "crate", "name": "Crate", "to": "C", "on": ".", "say": "A kettle, and half a sack of oats gone to paste."},
			"R": {"kind": "crate", "look": "crate", "name": "Crate", "to": "C", "on": ".", "say": "Blankets, wrapped in oilcloth and nearly dry."},
			"V": {"kind": "crate", "look": "crate", "name": "Crate", "to": "C", "on": ".", "say": "The ship's log. One page is still readable."},
		},
		"goals": [
			{"say": "Set up by the flag", "tip": "You'll come back from the water cold. Have a fire burning here first.", "want": [["fire"]]},
			{"say": "Bring in the first two crates", "tip": "The arrows show the crates and how far they are. Go as the tide goes out. If it turns on your way back, wait on any sand bar: you can put a crate down there and it will keep.", "want": [["any", ["P", "Q", "R", "V"], 2]]},
			{"say": "Roast some mussels", "tip": "They grow on the flats. Roast them beside a fire: one meal keeps you going far longer than berries.", "want": [["made", "roast"]]},
			{"say": "See out the night", "tip": "With a torch you can work the night's low tide. Or rest in a shelter.", "want": [["nights", 1]]},
			{"say": "Bring in all four crates", "tip": "The one beyond the southern bar is the longest walk. Go the moment the sand shows, or carry it from bar to bar.", "want": [["any", ["P", "Q", "R", "V"], 4]]},
		],
	}


static func wood() -> Dictionary:
	return {
		"id": "wood", "name": "The wood in the fog", "day": 135.0, "night": 60.0, "fog": 0.9,
		"open": ["Inland the fog never lifts. You can see a few steps, no more.", "Somewhere past the stream there was a lamp."],
		"end": "\"I'm Mara,\" she says. \"I kept the lamp lit, but I can't walk far. You came through the stones? Nobody has, in years.\"",
		"map": [
			"########################",
			"#TTTTgggTT#w##ggggTTTT##",
			"#TTggggggTTwTgg1ggggTT##",
			"#TgggTTggggwggggTTgg2T##",
			"#ggggTTggggwgggTTTgggT##",
			"#gggggggggBbgggTTggggT##",
			".ggSggggTggwggggggggg###",
			".gggggggTTgwggggEggg3T##",
			"..ggTTggggww4gggTTggg###",
			"~..gTTTgggwTgggggggTT###",
			"~~.ggggggww###DD########",
			"~~..gggggw##ggggggmm####",
			"~~~..gggww#gggHgggmmm###",
			"~~~~~~~~w###############"],
		"things": {"wood": 14, "stone": 10, "berries": 8, "reeds": 6, "silverleaf": 5},
		"recipes": ["pick", "torch", "rope", "tea"],
		"gates": {"b": "w", "D": "#"},
		"order": ["1", "4", "3", "2"],
		"places": {
			"B": {"kind": "site", "look": "bridge", "name": "Bridge", "needs": {"wood": 14, "stone": 6}, "opens": "b", "say": "The planks hold. You can cross the stream."},
			"E": {"kind": "sight", "look": "tablet", "mark": "text", "name": "Old writing", "say": "\"The gull is up before the light. The moon goes home. The sun comes after it. The fish sleeps through them all, and wakes last.\""},
			"1": {"kind": "stone", "look": "stone", "mark": "gull", "name": "Gull stone"},
			"2": {"kind": "stone", "look": "stone", "mark": "fish", "name": "Fish stone"},
			"3": {"kind": "stone", "look": "stone", "mark": "sun", "name": "Sun stone"},
			"4": {"kind": "stone", "look": "stone", "mark": "moon", "name": "Moon stone"},
			"H": {"kind": "person", "look": "hut", "name": "Mara", "coat": "5a8fc4", "needs": {"tea": 1}, "ask": "A woman lies by a cold hearth, burning with fever. \"Silverleaf,\" she says. \"It grows in the marsh, just east. Four leaves, brewed by a fire.\"", "say": "She drinks it slowly, and the colour comes back to her face."},
		},
		"goals": [
			{"say": "Bridge the stream", "tip": "Walk east to the narrow part of the stream. What the bridge still needs is shown there.", "want": [["done", "B"]]},
			{"say": "Find the four standing stones", "tip": "Each has a picture cut into it. Somewhere among them, old writing says who wakes first.", "want": [["done", "D"]], "words": "Wake the stones in order"},
			{"say": "Follow the open way to the lamp", "tip": "The rock has moved aside in the south. Someone is in there.", "want": [["met", "H"]]},
			{"say": "Brew silverleaf tea for Mara", "tip": "Gather four silverleaf in the marsh and brew them beside a fire.", "want": [["done", "H"]]},
			{"say": "Stay with her until morning", "tip": "Rest in a shelter, or keep the fire fed.", "want": [["nights", 1]]},
		],
	}


static func rain() -> Dictionary:
	return {
		"id": "rain", "name": "The long rain", "day": 120.0, "night": 75.0, "rain": true,
		"open": ["The rain came in the night and it means to stay. Mara's roof is mostly holes.", "Rain chills you even by day, and it eats fires. Dry off by a fire or under a roof."],
		"end": "At dawn a horn sounds from the west. \"Harbour people,\" says Mara. \"They saw three fires, and knew it was me.\"",
		"map": [
			"########################",
			"##TTTgggggTTTTggggTTT###",
			"#TTggggggggTTgggggggT###",
			"#gggmmmggggggggg2gggg###",
			"#ggmmmmmggggggggggggg###",
			"#ggmmmmmgggHgggggTTgg###",
			"#gggmmmggggggggggTTgg###",
			"#ggggggg1gggggggggggg###",
			"wwgggTTgggggSggggggg####",
			"wwwggTTTgggggggg3gg#####",
			"~wwggggggggggmmggg######",
			"~~wwggTTgggmmmmmg#######",
			"~~~wwwggggggmmm#########",
			"~~~~~wwwww##############"],
		"things": {"wood": 14, "stone": 10, "berries": 8, "reeds": 12, "silverleaf": 4},
		"recipes": ["pick", "torch", "rope", "tea"],
		"places": {
			"H": {"kind": "site", "look": "hut", "name": "Mara's roof", "roof": true, "needs": {"wood": 8, "reeds": 8, "rope": 1}, "say": "The roof is tight. Mara laughs at the sound of rain that stays outside."},
			"1": {"kind": "site", "look": "brazier", "name": "West fire", "needs": {"stone": 4, "wood": 2}, "burns": 60.0, "say": "The west fire is lit."},
			"2": {"kind": "site", "look": "brazier", "name": "North fire", "needs": {"stone": 4, "wood": 2}, "burns": 60.0, "say": "The north fire is lit."},
			"3": {"kind": "site", "look": "brazier", "name": "East fire", "needs": {"stone": 4, "wood": 2}, "burns": 60.0, "say": "The east fire is lit."},
		},
		"goals": [
			{"say": "Mend Mara's roof", "tip": "Reeds grow in the marsh. Three of them twist into a rope.", "want": [["done", "H"]]},
			{"say": "Sleep under it", "tip": "Go in when it gets dark. A mended roof is as good as a shelter.", "want": [["nights", 1]]},
			{"say": "Build the three signal fires", "tip": "\"Three fires in a ring,\" says Mara. \"The harbour knows that sign.\"", "want": [["done", "1"], ["done", "2"], ["done", "3"]]},
			{"say": "Keep all three alight until dawn", "tip": "Stock up on wood by day. At night go round and feed them: the heavy cloud drowns whichever it stands over.", "want": [["watch", ["1", "2", "3"]]]},
		],
	}


static func village() -> Dictionary:
	return {
		"id": "village", "name": "The harbour", "day": 150.0, "night": 60.0,
		"open": ["Five roofs, a well and a broken jetty. The harbour people take you in, and nobody here sits idle.", "Three of them need a hand. Help any two: each gives something of their own, and you won't have time for all of it."],
		"end": "There's stew and singing until the wind gets up. The old captain stops, and listens to it. \"That's no evening breeze,\" she says.",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~~###ggTTgggggg###~~~~~",
			"~~##ggggggggMgggggg#~~~~",
			"~##gg1ggggggggggg2gg~~~~",
			"~#ggggggppppppppgggg.~~~",
			"~#gTTgggpgggggppgggg..~~",
			"~ggTTgggpggSggpgggg...~~",
			"~gggggggppppppppgggg..F~",
			"~.gg3gggggggggggggg..~~~",
			"~..ggggTTggggggggg..~~~~",
			"~~...ggTTTgggggg...~~~~~",
			"~~~.....gggggg....,,~~~~",
			"~~~~~~......J...,,,,,~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~~"],
		"things": {"wood": 14, "stone": 11, "berries": 8, "reeds": 6, "mussels": 7, "silverleaf": 4},
		"recipes": ["pick", "torch", "grill", "roast", "rope", "tea", "stew"],
		"places": {
			"1": {"kind": "person", "look": "house", "name": "Oren the smith", "coat": "c8553d", "needs": {"stone": 10, "wood": 6}, "boon": "boots", "ask": "\"The forge wall came down. Ten stones and six logs, and I'll put iron in your boots.\"", "say": "\"There. You'll walk faster in those than you ever have.\""},
			"2": {"kind": "person", "look": "house", "name": "Ilse the weaver", "coat": "12a87e", "needs": {"reeds": 9, "berries": 6}, "boon": "coat", "ask": "\"Nine reeds for the loom and six berries for the dye. I'll make you a coat the wind can't find.\"", "say": "\"Wool, waxed twice. The cold will have to work for you now.\""},
			"3": {"kind": "person", "look": "house", "name": "Bo, who is nine", "coat": "f6b93b", "needs": {"mussels": 6, "fish": 2}, "boon": "lantern", "ask": "\"I said I'd bring supper and I haven't got ANY. Six mussels and two fish? I'll give you my lantern.\"", "say": "\"It never goes out! Well. It hasn't yet.\""},
			"F": {"kind": "shoal", "look": "shoal", "name": "Fishing spot", "on": "."},
			"J": {"kind": "site", "look": "jetty", "name": "Jetty", "needs": {"wood": 14, "rope": 2}, "on": ".", "say": "The jetty stands. The boats can come in again."},
			"M": {"kind": "site", "look": "house", "name": "The long table", "needs": {"stew": 3}, "say": "Three pots, and every bowl in the harbour."},
		},
		"goals": [
			{"say": "Learn to fish", "tip": "Go to the fishing spot in the east. Cast, wait for the bite, and pull at once.", "want": [["have", "fish", 2]]},
			{"say": "Help two of the three", "tip": "Boots to walk faster, a coat against the cold, or a lantern for the dark. Which would you want in a storm?", "want": [["any", ["1", "2", "3"], 2]], "words": "Neighbours helped"},
			{"say": "Mend the jetty", "tip": "Fourteen logs and two ropes. Reeds make rope.", "want": [["done", "J"]]},
			{"say": "Cook for the long table", "tip": "Two fish and a silverleaf make a pot of stew, beside a fire. Silverleaf likes shade here.", "want": [["done", "M"]]},
		],
	}


static func storm() -> Dictionary:
	return {
		"id": "storm", "name": "The night of the storm", "day": 1.0, "night": 9999.0, "dark": true, "wind": true, "rain": true,
		"open": ["A fishing boat has gone onto the rocks. Three of the crew are on the southern shore and one has wandered off to the north, in the dark.", "Light the three beacons so they can see the land. Then bring them in, one at a time.", "When a gust is coming, get beside a cliff or trees, or it will take you with it."],
		"end": "Dawn comes grey and very quiet. Four bunks are full that would have been empty. \"You could stay,\" says the captain. \"Or there's a way home. It wants thinking about.\"",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~~###~~~###1##~~~~~~~~~",
			"~~##gU##~#ggggg#~~~~~~~~",
			"~##gggg###gg##gg#~~~###~",
			"~#ggTggggggg###gg###2g#~",
			"~#gTTTggggggg##gggggggg#",
			"~gggTggggggggggggg##ggg#",
			"~ggHgKggggggTTgggg###gg#",
			"~gggggggTgggTTTgggg##g##",
			"~#ggSggTTTggggggggggg#~~",
			"~##ggggggTgggg##ggggg.~~",
			"~~##ggg.gggg~~~.gg..Y.~~",
			"~~~#3#...X.~~~~..Z..~~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~~"],
		"things": {"wood": 18, "stone": 8, "berries": 9, "silverleaf": 7},
		"recipes": ["pick", "torch", "tea"],
		"places": {
			"H": {"kind": "hall", "look": "house", "name": "The hall", "roof": true},
			"K": {"kind": "site", "look": "brazier", "name": "Hall yard", "stages": [{"wood": 10, "stone": 4}, {"tea": 2, "berries": 8}], "said": ["The door is braced and a fire is going in the yard."], "burns": 180.0, "say": "Hot tea and berries. The shivering stops."},
			"1": {"kind": "site", "look": "beacon", "name": "North beacon", "needs": {"wood": 7}, "burns": 130.0, "say": "The north beacon catches."},
			"2": {"kind": "site", "look": "beacon", "name": "East beacon", "needs": {"wood": 7}, "burns": 130.0, "say": "The east beacon catches."},
			"3": {"kind": "site", "look": "beacon", "name": "South beacon", "needs": {"wood": 7}, "burns": 130.0, "say": "The south beacon catches."},
			"X": {"kind": "lost", "name": "Tam", "coat": "2f6bea", "to": "H", "on": ".", "say": "Tam is inside, and asking for soup."},
			"Y": {"kind": "lost", "name": "Old Wen", "coat": "e9c46a", "to": "H", "on": ".", "say": "Old Wen is inside, and complaining. A good sign."},
			"Z": {"kind": "lost", "name": "Kit", "coat": "12a87e", "to": "H", "on": ".", "say": "Kit is inside, soaked to the bone."},
			"U": {"kind": "lost", "name": "The mate", "coat": "a05fc0", "to": "H", "say": "The mate is inside. He'd climbed the wrong hill."},
		},
		"goals": [
			{"say": "Get the hall ready", "tip": "Brace the door, and lay a fire in the yard beside it. They'll need both.", "want": [["stage", "K", 1]]},
			{"say": "Light the three beacons", "tip": "Seven logs each. The hall and any fire will warm you between trips.", "want": [["lit", ["1", "2", "3"]]]},
			{"say": "Bring the crew to the hall", "tip": "They can only follow one at a time, and they stop if you get too far ahead. Shelter together from the gusts.", "want": [["done", "X"], ["done", "Y"], ["done", "Z"], ["done", "U"]]},
			{"say": "Warm the crew", "tip": "Two pots of tea and eight berries, brought to the yard. Silverleaf likes the shade of the trees.", "want": [["done", "K"]]},
			{"say": "Light the way for the rescue boats", "tip": "The other boats are still out looking. Get all three beacons burning again to call them home.", "want": [["lit", ["1", "2", "3"]]]},
		],
	}


static func choice() -> Dictionary:
	return {
		"id": "choice", "name": "Two ways home", "day": 140.0, "night": 60.0, "tide": 60.0,
		"open": ["Mara is waiting on the green with two drawings. One is a raft. The other is the dead lighthouse on the hill, with its lamp lit.", "Talk to her when you're ready to choose. You can come back later and choose the other."],
		"end": "",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~~~####T~~~~~~##L#~~~~~",
			"~~###gggTT~~~###ggg##~~~",
			"~##gggggggT###ggggggg#~~",
			"~#gggTTggggggggggTTgg#~~",
			"~#ggTTTgggMgggggggTTgg~~",
			"~gggTTggggggggggggggg.~~",
			"~ggggggggSgggmmmggggg.~~",
			"~.ggggggggggmmmmmggg.F~~",
			"~..gggTTgggggmmggggg..~~",
			"~~..ggTTTgggggggg...~~~~",
			"~~~...ggggggg......~~~~~",
			"~~~~~....R......,,,,P~~~",
			"~~~~~~~~~~~~~,,,,,,~~~~~"],
		"things": {"wood": 16, "stone": 12, "berries": 9, "reeds": 10, "mussels": 5, "silverleaf": 4},
		"recipes": ["pick", "torch", "grill", "roast", "rope", "tea", "stew"],
		"places": {
			"M": {"kind": "chooser", "name": "Mara", "coat": "5a8fc4", "ask": "\"The raft would take you home. The light would bring everyone else home, for years. I'd never tell you which.\"", "choices": [["raft", "Build the raft"], ["light", "Mend the light"]], "say": "\"Then that's what we'll do.\""},
			"F": {"kind": "shoal", "look": "shoal", "name": "Fishing spot", "on": "."},
			"R": {"kind": "site", "look": "raft", "name": "Raft", "if": "raft", "on": ".", "stages": [{"wood": 16, "rope": 2}, {"wood": 6, "rope": 2, "reeds": 6}, {"fish": 3, "berries": 8, "stew": 1}], "said": ["The hull floats. Now a mast, and a sail woven from reeds.", "She has a sail. Now food for the crossing."], "say": "She's loaded, and the wind is right."},
			"L": {"kind": "site", "look": "light", "name": "Lighthouse", "if": "light", "stages": [{"stone": 16}, {"wood": 12, "rope": 2}, {"lens": 1}, {"fish": 6}], "said": ["The stairs are sound again. Now the lamp room.", "The lamp room is dry. The lens is out on the sand bar in the south, where the sea took it.", "The lens turns. Now oil: six fish will press enough."], "burns": 90.0, "say": "The light turns out over the water for the first time in twenty years."},
			"P": {"kind": "crate", "look": "lens", "name": "The lens", "to": "L", "if": "light", "as": "lens", "on": ".", "say": "Heavy, cold, and not a crack in it."},
		},
		"goals": [
			{"say": "Talk to Mara", "tip": "She's on the green, just north of you.", "want": [["done", "M"]]},
			{"say": "Build the hull", "tip": "The raft goes on the south beach.", "want": [["stage", "R", 1]], "if": "raft"},
			{"say": "Raise the mast and sail", "tip": "The marsh in the middle has all the reeds you need.", "want": [["stage", "R", 2]], "if": "raft"},
			{"say": "Stock her for the crossing", "tip": "Fish in the east, berries in the grass, and one pot of stew.", "want": [["done", "R"]], "if": "raft"},
			{"say": "One more night ashore", "tip": "Rest. Tomorrow is all water.", "want": [["nights", 1]], "if": "raft"},
			{"say": "Mend the lighthouse stairs", "tip": "The lighthouse is up the hill to the north east.", "want": [["stage", "L", 1]], "if": "light"},
			{"say": "Rebuild the lamp room", "tip": "Twelve logs and two ropes.", "want": [["stage", "L", 2]], "if": "light"},
			{"say": "Fetch the lens from the sand bar", "tip": "It's in the south east. Go when the tide is out; it's slow to carry.", "want": [["stage", "L", 3]], "if": "light"},
			{"say": "Fill the lamp", "tip": "Six fish, pressed for oil.", "want": [["done", "L"]], "if": "light"},
			{"say": "Keep the light burning until dawn", "tip": "Bring plenty of wood up the hill before dark. There are ships out there tonight.", "want": [["watch", ["L"]]], "if": "light"},
		],
		"ends": {
			"raft": "The harbour comes down to the beach to see you off. Mara ties your scarf to the mast.",
			"light": "At dawn there are two ships in the bay that would have been on the rocks. One of them is going your way. You find you don't mind which day you leave.\n\nThe end, or one of them. The raft is still there to build.",
		},
		"stop": "light",
	}


static func crossing() -> Dictionary:
	return {
		"id": "crossing", "name": "The crossing", "day": 9999.0, "night": 1.0, "sail": true, "wind_turns": 24.0,
		"open": ["Open water. Steer by the red buoys and keep off the rocks.", "The arrow shows the wind. Going with it is fast, straight into it is slow, and across it is somewhere between."],
		"end": "A bell, a wall, a row of lit windows. Somebody on the quay shouts your name.\n\nThe end, or one of them. The lighthouse is still there to mend.",
		"map": [
			"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
			"~~~~~~~~~#~~~~~~~~~~~~##~~~~~~~~~~~#~~~~~~~~~~~~",
			"~~~~~~~~##~~~~~#~~~~~~#~~~~~~#~~~~~##~~~~~~~##~~",
			"~~~~~~~~~#~~~~~##~~2~~~~~~~~~##~~~~~~~~~~~~~#~~~",
			"~~~~#~~~~~~~~~~~#~~~~~~~#~~~~~~~~~~~~#~~~~~~~~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~##~~~~~~~~~4~~#~~~~~~~~~~",
			"~~S~~~~~~#~~~1~~~#~~~~~~#~~~~~#~~~~~~~~~#~~~~~~~",
			"~~~~~~~~##~~~~~~##~~~~~~~~~~~##~~~~~~~~~##~~~~~~",
			"~~~~~#~~~#~~~~~~~~~~#~~~~~~~~~#~~~~#~~~~~~~~~~~~",
			"~~~~~~~~~~~~#~~~~~~~##~~~~~~~~~~~~~##~~~~5~~~~~~",
			"~~~~~~~~~~~##~~~~~~~~#~~~3~~~#~~~~~~~~~~~~~~~#~~",
			"~~~#~~~~~~~~#~~~~~#~~~~~~~~~##~~~~~#~~~~~~~~~#~~",
			"~~~~~~~~~~~~~~~~~~##~~~~~~~~~~~~~~~##~~~~~~~~~~~",
			"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~"],
		"things": {},
		"recipes": [],
		"places": {
			"1": {"kind": "buoy", "look": "buoy", "name": "First buoy"},
			"2": {"kind": "buoy", "look": "buoy", "name": "Second buoy"},
			"3": {"kind": "buoy", "look": "buoy", "name": "Third buoy"},
			"4": {"kind": "buoy", "look": "buoy", "name": "Fourth buoy"},
			"5": {"kind": "buoy", "look": "light", "name": "Home"},
		},
		"goals": [
			{"say": "Reach the first buoy", "tip": "The boat keeps moving after you let go. Turn early.", "want": [["done", "1"]]},
			{"say": "Reach the second buoy", "tip": "North east. Watch the wind turn.", "want": [["done", "2"]]},
			{"say": "Reach the third buoy", "tip": "South east, between the rocks.", "want": [["done", "3"]]},
			{"say": "Reach the fourth buoy", "tip": "North east again. Clear water mends the hull a little.", "want": [["done", "4"]]},
			{"say": "Bring her home", "tip": "The light is in the south east.", "want": [["done", "5"]]},
		],
	}
