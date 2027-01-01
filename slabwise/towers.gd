extends RefCounted
## Slabwise Town, as data: sixteen towers in five streets. A tower is a list
## of storeys, and each storey says how its slabs move, what they are made of
## and what it asks for. layer.gd puts this in the `town` rule, so a game
## built on this one can bring a town of its own.

static func offers() -> Dictionary:
	return {
		"broad": {"name": "Broad", "sub": "0.7 m wider, and fast", "grow": 0.7, "pace": 1.5},
		"slow": {"name": "Steady", "sub": "Slow, but 0.2 m narrower", "grow": -0.2, "pace": 0.72},
		"glass": {"name": "Glass", "sub": "Perfect or it cracks. Earns a slow hand", "kind": "glass", "gift": "hand"},
		"stone": {"name": "Stone", "sub": "Safe, but quick", "kind": "stone", "pace": 1.35},
		"heavy": {"name": "Heavy", "sub": "Counts double on the scales", "mass": 2.0, "pace": 0.8},
		"light": {"name": "Light", "sub": "Counts half, and is quick", "mass": 0.5, "pace": 1.25},
	}


static func town() -> Dictionary:
	return {
		"id": "slabwise", "game": "Slabwise", "title": "Build a town, one tap at a time", "start": "Lay the first slab", "place": "town",
		"about": "Every tower you finish joins the town just as you built it.",
		"streets": [
			{"name": "Mason's Row", "towers": 3},
			{"name": "Weather Lane", "towers": 3},
			{"name": "Timber Yard", "towers": 3},
			{"name": "Glass Quarter", "towers": 3},
			{"name": "Town Square", "towers": 4},
		],
		"ending": ["The town is built", "Sixteen towers, and every one of them yours: each slab lies where you stopped it. From here on you can build any of them again, for its stars or for a better shape."],
		"towers": towers(),
	}


static func towers() -> Array:
	return [
		{"id": "footing", "name": "First Footing", "base": [4.0, 4.0],
			"order": "Stop each slab over the tower. What hangs over is cut off, and what is left is all the next slab has to land on.",
			"tip": "Land one within a blink of the middle and it is perfect: nothing is cut.",
			"storeys": [
				{"n": 8, "speed": 3.8, "marks": true, "say": "Tap when the slab is over the outline"},
				{"n": 10, "speed": 4.4, "marks": true, "jitter": 0.1, "say": "Three perfects in a row give width back"},
				{"n": 12, "speed": 4.8, "jitter": 0.12, "say": "No outline now. Trust your eye"}],
			"stars": [{"is": "perfects", "n": 18, "text": "18 perfects"}, {"is": "wide", "n": 3.2, "text": "Finish 3.2 m wide"}]},
		{"id": "bells", "name": "The Bell House", "base": [4.0, 4.0],
			"order": "Every perfect in a row rings a higher bell. Each storey wants a row of three before it will let you go on.",
			"tip": "A storey that comes up short costs a try, and gives you six more slabs.",
			"storeys": [
				{"n": 11, "speed": 4.4, "marks": true, "jitter": 0.12, "need": {"rows": 1}, "say": "Ring three in a row"},
				{"n": 12, "speed": 4.8, "jitter": 0.14, "need": {"rows": 1}, "say": "And again, a little quicker"},
				{"n": 13, "speed": 5.2, "jitter": 0.16, "need": {"rows": 1}, "say": "One more row for the top bell"},
				{"n": 12, "speed": 5.4, "jitter": 0.16, "need": {"perfects": 6}, "say": "Now six perfects, in any order"}],
			"stars": [{"is": "row", "n": 6, "text": "Six perfects in a row"}, {"is": "clean", "text": "No slab lost, in one go"}]},
		{"id": "roof", "name": "The Broad Roof", "base": [3.6, 3.6],
			"order": "The roof needs a top at least 2.4 m wide, both ways. Now and then you choose the next slab: a broad one is wider but fast.",
			"tip": "Broad slabs are how you win width back. Steady ones are how you keep it.",
			"storeys": [
				{"n": 11, "speed": 4.6, "jitter": 0.14, "offer": 4, "marks": true, "say": "Choose what comes next"},
				{"n": 12, "speed": 5.0, "jitter": 0.16, "offer": 4, "need": {"wide": 2.0}, "say": "Keep it 2 m wide"},
				{"n": 12, "speed": 5.3, "jitter": 0.16, "offer": 4, "need": {"wide": 2.4}, "say": "The roof wants 2.4 m"},
				{"n": 11, "speed": 5.2, "motion": "swing", "jitter": 0.12, "offer": 3, "need": {"wide": 2.4}, "say": "The roof beams swing"}],
			"stars": [{"is": "wide", "n": 3.1, "text": "Finish 3.1 m wide"}, {"is": "broad", "n": 5, "text": "Land five broad slabs"}]},

		{"id": "chimney", "name": "The Baker's Chimney", "base": [3.8, 3.8],
			"order": "These slabs don't keep an even pace. Some slow down in the middle. Some stop to think, then go.",
			"tip": "Watch the slab, not the beat. Counting won't help you here.",
			"storeys": [
				{"n": 11, "speed": 6.4, "jitter": 0.12, "motion": "linger", "say": "These slow down in the middle"},
				{"n": 12, "speed": 4.8, "motion": "hesitate", "say": "These stop to think, and then go"},
				{"n": 13, "speed": 5.2, "motion": ["linger", "hesitate", "dash"], "motion_any": true, "say": "You never know which it will be"},
				{"n": 11, "speed": 4.6, "jitter": 0.12, "hurry": 0.16, "say": "Don't wait: every pass is quicker"}],
			"stars": [{"is": "perfects", "n": 29, "text": "29 perfects"}, {"is": "clean", "text": "No slab lost, in one go"}]},
		{"id": "quarters", "name": "All Four Corners", "base": [3.8, 3.8],
			"order": "Slabs come from any side, near or far, slow or quick.",
			"tip": "Find it first. If the first pass takes you by surprise, let it go by: it comes back.",
			"storeys": [
				{"n": 11, "speed": 4.6, "from": "any", "say": "From any side now"},
				{"n": 12, "speed": 5.0, "from": "any", "motion": ["steady", "swing"], "motion_any": true, "say": "Some swing, fastest in the middle"},
				{"n": 13, "speed": 5.0, "from": "any", "motion": ["steady", "feint", "swing"], "motion_any": true, "say": "Some pretend to turn back"},
				{"n": 11, "speed": 4.6, "from": "any", "once": true, "say": "Each comes by only once"}],
			"stars": [{"is": "row", "n": 7, "text": "Seven perfects in a row"}, {"is": "wide", "n": 2.6, "text": "Finish 2.6 m wide"}]},
		{"id": "weathercock", "name": "The Weathercock", "base": [3.8, 3.8],
			"order": "The wind leans on the tower. Slabs slide in still air, so in a gust the tower moves and your mark moves with it.",
			"tip": "The streaks come before the gust. Wait it out, or lean with it.",
			"storeys": [
				{"n": 11, "speed": 4.6, "jitter": 0.12, "wind": {"every": 6.0, "gust": 1.8, "lean": 1.0}, "say": "Watch for the streaks"},
				{"n": 12, "speed": 5.0, "jitter": 0.14, "wind": {"every": 5.0, "gust": 1.8, "lean": 1.3}, "say": "It is picking up"},
				{"n": 12, "speed": 5.2, "from": "any", "wind": {"every": 4.4, "gust": 1.9, "lean": 1.5}, "say": "A proper gale"},
				{"n": 11, "speed": 4.8, "jitter": 0.1, "wind": {"every": 3.4, "gust": 3.0, "lean": 0.9}, "say": "Now it hardly stops. Lean with it"}],
			"stars": [{"is": "clean", "text": "No slab lost, in one go"}, {"is": "perfects", "n": 29, "text": "29 perfects"}]},

		{"id": "cabin", "name": "The Log House", "base": [3.9, 3.9],
			"order": "Two planks to a floor, one at each side, and the next floor lies across them. Aim for the outline, not the middle.",
			"tip": "A plank cut to less than half a metre won't hold.",
			"storeys": [
				{"n": 12, "speed": 5.2, "planks": true, "marks": true, "say": "Left or right? Look for the outline"},
				{"n": 14, "speed": 5.8, "planks": true, "plank": 1.25, "marks": true, "need": {"perfects": 6}, "say": "Six of these must be perfect"},
				{"n": 14, "speed": 6.4, "planks": true, "plank": 1.15, "marks": true, "need": {"perfects": 7}, "say": "Thinner planks, and seven perfects"},
				{"n": 12, "speed": 5.8, "planks": true, "marks": true, "motion": ["steady", "hesitate"], "motion_any": true, "say": "Some of these stop to think"}],
			"stars": [{"is": "perfects", "n": 32, "text": "32 perfects"}, {"is": "nohand", "text": "One go, no slow hand"}]},
		{"id": "stair", "name": "The Winding Stair", "base": [3.8, 3.8],
			"order": "Each slab is a step. Land it on the outline, a little way out from the slab below, and the tower climbs like a stair.",
			"tip": "Forget the tower. The outline is all that counts.",
			"storeys": [
				{"n": 10, "speed": 4.4, "marks": true, "jitter": 0.2, "steps": [[0.5, 0.0]], "say": "Up and to the right"},
				{"n": 12, "speed": 4.8, "marks": true, "jitter": 0.2, "steps": [[0.0, 0.5], [0.0, 0.5], [0.0, 0.5], [-0.5, 0.0], [-0.5, 0.0], [-0.5, 0.0]], "say": "It turns as it climbs"},
				{"n": 13, "speed": 5.0, "marks": true, "from": "turns", "jitter": 0.2, "steps": [[-0.7, 0.0], [0.0, -0.6], [0.6, 0.0], [0.0, -0.5]], "say": "Round and round to the top"},
				{"n": 11, "speed": 4.8, "marks": true, "jitter": 0.2, "steps": [[1.0, 0.0], [-1.0, 0.0], [0.0, 1.0], [0.0, -1.0]], "say": "Out and back: balconies"}],
			"stars": [{"is": "wide", "n": 2.6, "text": "Finish 2.6 m wide"}, {"is": "perfects", "n": 29, "text": "29 perfects"}]},
		{"id": "bridge", "name": "The Bridge House", "base": [2.7, 3.4], "piers": [[-3.0, 0.0], [3.0, 0.0]],
			"order": "Two piers with a gap between. Lean them in, slab by slab, left then right. Then lay the long keystone over both and build a house on it.",
			"tip": "The keystone has two golden pegs, one at each end, and it has to cover both.",
			"storeys": [
				{"n": 13, "speed": 4.6, "arch": 6, "marks": true, "say": "Left, right, and lean them in"},
				{"n": 11, "speed": 5.0, "jitter": 0.14, "from": "any", "say": "Now a house on the bridge"},
				{"n": 11, "speed": 5.3, "jitter": 0.16, "kinds": ["stone", "stone", "stone", "lintel"], "say": "Every fourth slab has two pegs to cover"},
				{"n": 10, "speed": 5.0, "jitter": 0.12, "wind": {"every": 5.4, "gust": 1.8, "lean": 1.1}, "say": "There is always wind on a bridge"}],
			"stars": [{"is": "clean", "text": "No slab lost, in one go"}, {"is": "row", "n": 6, "text": "Six perfects in a row"}]},

		{"id": "ice", "name": "The Ice House", "base": [4.0, 4.0],
			"order": "Ice doesn't stop when you stop it. It slides on for three quarters of a metre, so tap early.",
			"tip": "Stop an ice slab over the white outline, and it slides onto the green one.",
			"storeys": [
				{"n": 11, "speed": 4.2, "jitter": 0.12, "kinds": ["stone", "ice"], "marks": true, "say": "Every other slab is ice. Tap early!"},
				{"n": 12, "speed": 4.6, "jitter": 0.14, "kinds": ["ice", "ice", "stone"], "say": "Mostly ice now"},
				{"n": 13, "speed": 4.6, "from": "any", "kinds": ["ice", "stone", "ice", "ice", "stone"], "motion": ["steady", "steady", "swing"], "say": "Ice from every side"},
				{"n": 11, "speed": 5.2, "jitter": 0.12, "kinds": ["ice"], "motion": "linger", "say": "Slow ice, slowest in the middle"}],
			"stars": [{"is": "wide", "n": 2.6, "text": "Finish 2.6 m wide"}, {"is": "perfects", "n": 29, "text": "29 perfects"}]},
		{"id": "glasshouse", "name": "The Glasshouse", "base": [3.8, 3.8], "hands": 2, "lives": 4,
			"order": "Glass must land perfectly or it cracks, and a crack costs a try. You have two slow hands to spend: each slows one slab and doubles its mark.",
			"tip": "Save the slow hand for glass. Choosing glass when you may choose stone earns you another.",
			"storeys": [
				{"n": 10, "speed": 4.6, "jitter": 0.12, "kinds": ["stone", "stone", "stone", "stone", "glass"], "say": "Every fifth slab is glass"},
				{"n": 12, "speed": 4.8, "jitter": 0.14, "offer": 3, "offers": ["glass", "stone"], "need": {"perfects": 5}, "say": "Glass or stone? You choose"},
				{"n": 13, "speed": 5.0, "jitter": 0.14, "kinds": ["stone", "stone", "glass", "stone"], "offer": 6, "offers": ["glass", "stone"], "say": "The glass roof"},
				{"n": 11, "speed": 4.8, "jitter": 0.14, "kinds": ["stone", "ice", "stone", "glass"], "say": "Glass, and ice to clean it"}],
			"stars": [{"is": "clean", "n": 1, "text": "One slab lost at most, in one go"}, {"is": "row", "n": 7, "text": "Seven perfects in a row"}]},
		{"id": "double", "name": "Double Shift", "base": [3.9, 3.9],
			"order": "Two slabs at once, one above the other. Your tap stops the lower one first, then the upper.",
			"tip": "Do the first one well. You can let the second go round again.",
			"storeys": [
				{"n": 12, "speed": 4.2, "pair": 3, "jitter": 0.12, "say": "Lower one first, then the upper"},
				{"n": 12, "speed": 4.6, "pair": 2, "jitter": 0.14, "say": "Two at a time, all the way"},
				{"n": 14, "speed": 4.9, "pair": 2, "from": "any", "say": "And from any side"},
				{"n": 12, "speed": 4.4, "pair": 2, "motion": "swing", "say": "Two that swing"}],
			"stars": [{"is": "perfects", "n": 31, "text": "31 perfects"}, {"is": "clean", "text": "No slab lost, in one go"}]},

		{"id": "scales", "name": "The Counting House", "base": [3.4, 3.4], "balance": true, "limit": 2.4,
			"order": "Nothing is cut here, but the tower tips. Keep the needle out of the red: if it leans left, land the next slab to the right.",
			"tip": "The needle shows where the tower would lean if you stopped the slab now.",
			"storeys": [
				{"n": 11, "speed": 4.4, "axis": 0, "from": "turns", "jitter": 0.12, "marks": true, "say": "The outline is where it balances"},
				{"n": 12, "speed": 4.6, "axis": 0, "from": "turns", "jitter": 0.14, "bells": [0, 0, 1.6, 0, 0, -1.6], "say": "A golden weight pulls to its own side"},
				{"n": 13, "speed": 4.8, "axis": 0, "from": "turns", "jitter": 0.14, "offer": 4, "offers": ["heavy", "light"], "bells": [0, 1.8, 0, 0, -1.8, 0, 0], "say": "Heavy slabs count double"},
				{"n": 11, "speed": 5.2, "axis": 0, "from": "turns", "motion": "linger", "bells": [0, 1.9, 0, -1.9], "say": "Weights on both sides now"}],
			"stars": [{"is": "tilt", "n": 0.4, "text": "Finish almost level"}, {"is": "clean", "text": "No slab lost, in one go"}]},
		{"id": "night", "name": "The Night Watch", "base": [3.8, 3.8],
			"order": "The lamps are out. You will see the edges of the slabs and little else.",
			"tip": "When the lighthouse turns away, keep the slab moving in your mind.",
			"storeys": [
				{"n": 11, "speed": 4.4, "jitter": 0.12, "dark": 1.0, "say": "Only the edges show"},
				{"n": 12, "speed": 4.6, "jitter": 0.14, "dark": 1.0, "kinds": ["stone", "stone", "lintel"], "say": "Cover both pegs with every third"},
				{"n": 12, "speed": 4.6, "dark": 1.0, "blink": 1.3, "from": "any", "say": "The light comes and goes"},
				{"n": 11, "speed": 4.6, "jitter": 0.12, "dark": 1.0, "kinds": ["stone", "ice"], "say": "Black ice. Tap early"}],
			"stars": [{"is": "perfects", "n": 27, "text": "27 perfects"}, {"is": "clean", "n": 1, "text": "One slab lost at most, in one go"}]},
		{"id": "clock", "name": "The Clock Tower", "base": [4.0, 4.0], "lives": 4,
			"order": "Every slab crosses the tower on a beat, and passes only once. Listen for the long beats and the short ones.",
			"tip": "The dots show the beats to come. Far apart is a long one, close together a short one.",
			"storeys": [
				{"n": 12, "beats": [1.6, 1.6, 1.0, 1.0], "say": "Tap on the beat: long, long, short, short"},
				{"n": 14, "beats": [1.4, 1.0, 1.0, 1.4, 1.8], "say": "A new tune"},
				{"n": 14, "beats": [1.0, 1.0, 1.6, 0.9, 0.9, 1.3], "say": "The clock is winding up"},
				{"n": 12, "beats": [0.9, 0.9, 1.3, 1.6], "say": "Nearly noon"}],
			"stars": [{"is": "row", "n": 7, "text": "Seven perfects in a row"}, {"is": "wide", "n": 2.4, "text": "Finish 2.4 m wide"}]},
		{"id": "hall", "name": "The Town Hall", "base": [4.2, 4.2], "hands": 1, "lives": 4,
			"order": "Everything you have learned, one storey at a time. The hall wants a top 2 m wide for its clock.",
			"tip": "Spend your slow hands on the glass and the pegs.",
			"storeys": [
				{"n": 9, "speed": 5.0, "motion": ["linger", "steady", "hesitate"], "motion_any": true, "jitter": 0.14, "say": "Uneven steps"},
				{"n": 9, "speed": 4.8, "kinds": ["stone", "ice", "stone"], "wind": {"every": 6.0, "gust": 1.8, "lean": 1.0}, "say": "Ice, and a breeze"},
				{"n": 9, "speed": 4.8, "jitter": 0.14, "kinds": ["stone", "glass", "stone", "lintel", "stone"], "say": "Glass and pegs"},
				{"n": 9, "beats": [1.5, 1.0, 1.0], "say": "The hall clock: long, short, short"},
				{"n": 9, "speed": 5.2, "from": "any", "pair": 3, "offer": 4, "need": {"wide": 2.0}, "say": "The top, 2 m wide"}],
			"stars": [{"is": "wide", "n": 3.0, "text": "Finish 3 m wide"}, {"is": "onego", "text": "In one go"}]},
	]
