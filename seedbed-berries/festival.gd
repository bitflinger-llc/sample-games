extends RefCounted
## The Berry Festival: eight gardens where the crops come back. Strawberries
## bear three times and send out runners, raspberries climb fences, and
## blueberries want wet feet. The letters in `map` and `weather` are the
## parent's: see year.gd in Seedbed Lane.


## The parent's crops, with the berries added.
static func crops(from: Dictionary) -> Dictionary:
	var all := from.duplicate(true)
	all["strawberry"] = {"cost": 4, "days": 3, "sells": 7, "colour": "f72585", "look": "berry", "many": "strawberries", "again": 2, "bears": 3, "runs": true, "say": "Bears three times. Once picked, it sends runners into the empty plots beside it"}
	all["raspberry"] = {"cost": 7, "days": 4, "sells": 11, "colour": "d81e5b", "look": "cane", "many": "raspberries", "again": 2, "bears": 3, "fence": true, "say": "Bears three times. It must stand beside a fence"}
	all["blueberry"] = {"cost": 8, "days": 5, "sells": 21, "colour": "4a6fe3", "look": "bush", "many": "blueberries", "pool": true, "say": "Worth more beside a pool"}
	all["gooseberry"] = {"cost": 5, "days": 4, "sells": 14, "colour": "b7d968", "look": "bush", "many": "gooseberries", "hardy": true, "sweet": 5, "say": "Frost can't hurt it, and makes it worth 5 more"}
	return all


static func gardens() -> Array:
	return [
		{
			"id": "row", "season": "spring", "title": "The First Row", "who": "Nell",
			"story": "Nell runs the Berry Festival out of a biscuit tin. She has eight weeks, one row of strawberries and you.",
			"new": "A strawberry bears three times. Pick it, keep it watered, and it is ripe again two nights later.",
			"end": "Nell puts the first coin in the biscuit tin. It sounds lonely in there.",
			"map": ["....", "....", "...."], "days": 9, "energy": 10, "coins": 12, "weather": "...r..r..",
			"seeds": ["radish", "strawberry"],
			"orders": [
				{"who": "Nell", "wants": {"strawberry": 6}, "by": 7, "pays": 12},
				{"who": "The school", "wants": {"radish": 5}, "by": 8, "pays": 10},
			],
			"goals": [75, 120],
		},
		{
			"id": "runners", "season": "spring", "title": "Runners", "who": "Mr. Osei",
			"story": "Mr. Osei planted four strawberries last spring. Now he can't find his path. \"They walk,\" he whispers.",
			"new": "Strawberries that have borne send runners into empty plots. A plant with three others beside it is crowded and sells for half. Lift a runner with the trowel and you can sell it.",
			"end": "Mr. Osei has found his path, and a boot he lost in April.",
			"map": [".....", "..#..", ".....", "....."], "days": 11, "energy": 12, "coins": 18, "weather": "..r...r..r.", "market": true, "runners": true,
			"seeds": ["radish", "squash", "strawberry"],
			"orders": [
				{"who": "Mr. Osei", "wants": {"strawberry": 6}, "by": 8, "pays": 16},
				{"who": "Nell", "wants": {"squash": 3}, "by": 10, "pays": 18},
				{"who": "The school", "wants": {"strawberry": 5, "radish": 3}, "from": 5, "by": 11, "pays": 20},
			],
			"goals": [130, 200],
		},
		{
			"id": "canes", "season": "summer", "title": "The Raspberry Fence", "who": "The Lindqvists",
			"story": "Two brothers, one fence, eleven years of not speaking. Both of them, separately, have asked you for raspberries.",
			"new": "Raspberries must stand beside a fence, and there is only so much fence. Soil gets tired here: beans leave it rich.",
			"end": "The brothers have taken out one board of the fence. For the raspberries, they say.",
			"map": [".......", "..||...", ".......", "....||."], "days": 12, "energy": 13, "coins": 26, "weather": "...r..h.r...", "market": true, "runners": true, "rotation": true,
			"seeds": ["radish", "bean", "strawberry", "raspberry"], "tools": {"sprinkler": 18},
			"orders": [
				{"who": "Per", "wants": {"raspberry": 4}, "by": 9, "pays": 22},
				{"who": "Lars", "wants": {"raspberry": 5}, "by": 12, "pays": 24},
				{"who": "Nell", "wants": {"bean": 3, "strawberry": 3}, "from": 3, "by": 10, "pays": 20},
			],
			"goals": [130, 220],
		},
		{
			"id": "blackbirds", "season": "summer", "title": "Blackbird Morning", "who": "Ada",
			"story": "Ada is six and in charge of the scarecrow. The blackbirds have met Ada. They are not afraid of her.",
			"new": "From day 4, blackbirds take up to two ripe crops a night, the dearest first. Pick before you sleep, or stand a scarecrow beside them.",
			"end": "Ada has painted a face on the scarecrow. It is your face.",
			"map": ["......", ".*....", "...|*.", "...|.."], "days": 12, "energy": 13, "coins": 28, "weather": "..r..h..r.h.", "market": true, "runners": true, "rotation": true, "birds": 4,
			"seeds": ["radish", "strawberry", "raspberry", "gooseberry"], "tools": {"scarecrow": 8, "sprinkler": 18},
			"orders": [
				{"who": "Ada", "wants": {"strawberry": 5}, "by": 8, "pays": 16},
				{"who": "The bakery", "wants": {"gooseberry": 4}, "by": 11, "pays": 26},
				{"who": "Per", "wants": {"raspberry": 4}, "from": 4, "by": 12, "pays": 22},
			],
			"goals": [150, 240],
		},
		{
			"id": "pool", "season": "summer", "title": "Blueberry Pool", "who": "Captain Rook",
			"story": "Captain Rook has a rowing boat, a pool too small to row it on, and firm views about blueberry pie.",
			"new": "Blueberries beside the pool sell for more, and the pool waters them. Compost makes any plot rich.",
			"end": "The Captain has named the boat after the pie.",
			"map": ["......", ".~~...", "..~~..", "......"], "days": 12, "energy": 12, "coins": 30, "weather": "...h..r..hr.", "market": true, "runners": true, "rotation": true,
			"seeds": ["radish", "bean", "strawberry", "blueberry"], "tools": {"compost": 3, "boots": 16},
			"orders": [
				{"who": "Captain Rook", "wants": {"blueberry": 3}, "by": 9, "pays": 24},
				{"who": "Nell", "wants": {"strawberry": 4, "bean": 2}, "by": 12, "pays": 22},
				{"who": "The bakery", "wants": {"blueberry": 4}, "from": 5, "by": 12, "pays": 30},
			],
			"goals": [210, 310],
		},
		{
			"id": "jam", "season": "autumn", "title": "Jam Week", "who": "The Aldermans",
			"story": "The jam pans are out. The Aldermans want baskets, and a basket is no good with only one thing in it.",
			"new": "Every order here is a mixed basket. Touch fenced-off ground to buy more room.",
			"end": "Sixty jars. The labels are all crooked, and nobody minds.",
			"map": ["...+++", ".|...+", "...|.+", "~....+"], "days": 13, "energy": 13, "coins": 34, "weather": "..r...h..r.r.", "market": true, "runners": true, "rotation": true, "land": 5,
			"seeds": ["strawberry", "raspberry", "blueberry", "gooseberry", "plum"], "tools": {"sprinkler": 18, "compost": 3, "boots": 16},
			"orders": [
				{"who": "The Aldermans", "wants": {"strawberry": 4, "gooseberry": 2}, "by": 8, "pays": 26},
				{"who": "Captain Rook", "wants": {"blueberry": 2, "raspberry": 3}, "by": 11, "pays": 30},
				{"who": "The bakery", "wants": {"plum": 1, "strawberry": 4}, "from": 5, "by": 13, "pays": 34},
			],
			"goals": [210, 360],
		},
		{
			"id": "cold", "season": "autumn", "title": "The Cold Snap", "who": "Mr. Osei",
			"story": "It is too early for frost. The frost has not been told. Mr. Osei is out at midnight putting jumpers on his strawberries.",
			"new": "Frost takes every tender plant that isn't under glass. Gooseberries don't mind, and come out sweeter. The frosts are marked above.",
			"end": "One strawberry came through in a bobble hat. It has been entered for a prize.",
			"map": ["......", "..o|..", "...|o.", "......"], "days": 12, "energy": 13, "coins": 28, "weather": "...f.r..f.f.", "market": true, "runners": true, "rotation": true,
			"seeds": ["radish", "strawberry", "raspberry", "gooseberry"], "tools": {"frame": 3, "compost": 3},
			"orders": [
				{"who": "Mr. Osei", "wants": {"strawberry": 4}, "by": 9, "pays": 24},
				{"who": "Nell", "wants": {"gooseberry": 5}, "by": 11, "pays": 26},
				{"who": "Lars", "wants": {"raspberry": 3}, "from": 3, "by": 12, "pays": 26},
			],
			"goals": [160, 260],
		},
		{
			"id": "festival", "season": "autumn", "title": "The Berry Festival", "who": "Nell",
			"story": "Bunting on every gate. The biscuit tin is almost full. Nell hasn't slept, and has asked for one of everything, twice.",
			"new": "You can only see the weather three days ahead. Blackbirds come on day 8.",
			"end": "The biscuit tin won't close. Nell reads out every name on the lane, and then she reads out yours.",
			"map": ["..*|...", ".~....+", "...#..+", "..|*..+"], "days": 14, "energy": 15, "coins": 34, "weather": "..r..h.r..f.r.", "sees": 3, "market": true, "runners": true, "rotation": true, "birds": 8, "land": 5,
			"seeds": ["bean", "strawberry", "raspberry", "blueberry", "gooseberry", "plum"], "tools": {"sprinkler": 18, "scarecrow": 8, "frame": 3, "compost": 3, "boots": 16},
			"orders": [
				{"who": "Ada", "wants": {"strawberry": 5}, "by": 7, "pays": 18},
				{"who": "Per", "wants": {"raspberry": 4, "bean": 2}, "by": 10, "pays": 28},
				{"who": "Captain Rook", "wants": {"blueberry": 3}, "from": 4, "by": 12, "pays": 26},
				{"who": "Nell", "wants": {"gooseberry": 4, "plum": 1}, "from": 5, "by": 14, "pays": 40},
			],
			"goals": [230, 430],
		},
	]


static func words() -> Dictionary:
	return {
		"title": "Seedbed Berries",
		"year": "The Berry Festival",
		"year_say": "Eight gardens where the crops come back",
		"done": "The festival is over until next year, and every garden is open to you.",
	}
