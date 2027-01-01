extends RefCounted
## The story of the borough, as data: the `chapters` rule. Each chapter is a
## board of its own.
##   land      ten rows of text: `~` water, `T` trees, `^` rock, `.` open ground
##   seed      what stands there already, each `[id, x, y]`; left out, `town.seed`
##   steps     done in order: `say` is the task, `tip` how, `want` the goals
##   requests  wishes from townsfolk, in any order, each worth coins
##   gold      one harder goal, for a star
## Goals are described at `reach` in town.gd.

static func all() -> Array:
	return [
		{
			"id": "found", "name": "Found the borough", "hour": 21.0,
			"about": "A few homes, two farms and a shop. Make it somewhere people want to stay.",
			"steps": [
				{"say": "Build homes until there is room for 20", "tip": "Choose Home, then tap open ground. Trees, water and other buildings are in the way.", "want": [["homes", 20]]},
				{"say": "Grow food for 24, with 3 farms side by side", "tip": "People come only when there is a home and food for them. A farm grows 1 more for every farm it touches.", "want": [["food", 24], ["beside", "farm", "farm", 3]]},
				{"say": "Make 12 jobs, with 2 shops touching a home", "tip": "Everyone in work earns coins. A shop earns extra for each home it touches.", "want": [["jobs", 12], ["beside", "shop", "home", 2]]},
				{"say": "Raise the mood to 90% with 20 people", "tip": "Parks lift the mood, and more so for each home they touch. A cheerful town earns more.", "want": [["people", 20], ["mood", 90]]},
				{"say": "Grow to 36 people and keep the mood at 85%", "tip": "Use everything at once: homes, food, jobs, parks.", "want": [["people", 36], ["mood", 85]]},
			],
			"requests": [
				{"from": "Ada, who keeps the shop", "say": "Somewhere green to eat my lunch: a park touching a shop.", "want": [["beside", "park", "shop", 1]], "coins": 25},
				{"from": "Old Tom", "say": "I like company. Make it 5 homes that touch another home.", "want": [["beside", "home", "home", 5]], "coins": 30},
				{"from": "Wren, aged seven", "say": "Can we have 4 homes with a park next door?", "want": [["beside", "home", "park", 4]], "coins": 40},
			],
			"gold": {"say": "72 people at 100% mood", "want": [["people", 72], ["mood", 100]]},
		},
		{
			"id": "harvest", "name": "Harvest market", "hour": 17.5, "coins": 110, "people": 8,
			"about": "Good soil between the rocks. Grow more than you eat, and sell the rest.",
			"land": ["..TT......", "..T...^^..", "......^...", "...~~.....", "...~~.....", ".......T..", ".^......TT", ".^^.......", "......T...", "TT........"],
			"seed": [["home", 1, 3], ["home", 1, 4], ["farm", 5, 5], ["farm", 5, 6], ["shop", 2, 5]],
			"steps": [
				{"say": "Put 2 farms beside a storehouse", "tip": "New: the Storehouse. Each farm touching one grows 2 more.", "want": [["beside", "farm", "storehouse", 2]]},
				{"say": "Build a workshop, away from every home", "tip": "New: the Workshop. It has 10 jobs, but homes beside it are unhappy and farms beside it grow less.", "want": [["built", "workshop", 1], ["apart", "home", "workshop"]]},
				{"say": "Have 10 food to spare, and a market to sell it", "tip": "New: the Market. It sells food nobody needs, and twice as much beside a storehouse.", "want": [["spare", 10], ["built", "market", 1]]},
				{"say": "Earn 10 coins a second", "tip": "Wages, trade and spare food all count, and a good mood earns more. Every building past the first 14 costs a little to look after.", "want": [["income", 10]]},
				{"say": "40 people, 16 food to spare, mood 80%", "tip": "Too many homes eat the harvest. Balance them.", "want": [["people", 40], ["spare", 16], ["mood", 80]]},
			],
			"requests": [
				{"from": "Bea, the miller", "say": "One storehouse touching 3 farms or more would save my back. Have 5 farms touching a storehouse.", "want": [["beside", "farm", "storehouse", 5]], "coins": 45},
				{"from": "The smiths", "say": "Two workshops, and keep them off the farmers' land.", "want": [["built", "workshop", 2], ["apart", "farm", "workshop"]], "coins": 50},
				{"from": "Ada", "say": "A shop beside the market would do well.", "want": [["beside", "shop", "market", 1]], "coins": 35},
			],
			"gold": {"say": "40 food to spare with 60 people", "want": [["spare", 40], ["people", 60]]},
		},
		{
			"id": "green", "name": "Green streets", "hour": 12.0, "coins": 90, "people": 12,
			"about": "Woodland, and not much room. Build up instead of out.",
			"land": ["TTT....TTT", "TT......TT", "T........T", "....^^....", "....^^....", "..........", "T........T", "TT......TT", "TTT....TTT", "TTTT..TTTT"],
			"seed": [["home", 3, 5], ["home", 4, 6], ["home", 5, 5], ["farm", 6, 2], ["farm", 6, 1], ["shop", 3, 2], ["park", 4, 5]],
			"steps": [
				{"say": "Grow 2 homes into row houses", "tip": "New: Grow. Choose it, then tap a home that touches a park. A row house holds 8.", "want": [["built", "rowhouse", 2]]},
				{"say": "Have 6 homes or row houses beside trees", "tip": "Trees cheer the homes they touch. Think before you clear them.", "want": [["leafy", 6]]},
				{"say": "Build a fountain touching 2 row houses", "tip": "New: the Fountain. It is worth two parks, and homes grow beside it too.", "want": [["around", "fountain", "rowhouse", 2]]},
				{"say": "Grow a farm into a glasshouse", "tip": "A farm grows beside a storehouse. A glasshouse feeds 12.", "want": [["built", "glasshouse", 1]]},
				{"say": "72 people at 90% mood", "tip": "Land is short. Grow what you have before you clear more trees.", "want": [["people", 72], ["mood", 90]]},
			],
			"requests": [
				{"from": "The rangers", "say": "Keep 24 of our trees standing until you have 50 people.", "want": [["people", 50], ["trees", 24]], "coins": 60},
				{"from": "Wren", "say": "A park with 3 homes or row houses round it, so we can all play.", "want": [["ringed", "park", 3]], "coins": 45},
				{"from": "Old Tom", "say": "No workshop smoke by any home, please, and 40 people in work.", "want": [["working", 40], ["apart", "home", "workshop"], ["apart", "rowhouse", "workshop"]], "coins": 60},
			],
			"gold": {"say": "112 people at 95% mood", "want": [["people", 112], ["mood", 95]]},
		},
		{
			"id": "festival", "name": "Festival day", "hour": 19.5, "coins": 120, "people": 20,
			"about": "The whole county is coming. Feed them, house them, and give them a tune.",
			"land": ["..........", ".T......T.", "...~......", "..~~~.....", "...~......", "......^...", ".....^^^..", "......^...", ".T......T.", ".........."],
			"seed": [["home", 5, 1], ["home", 6, 1], ["home", 5, 2], ["home", 7, 1], ["park", 6, 2], ["farm", 1, 6], ["farm", 1, 7], ["farm", 2, 6], ["storehouse", 2, 7], ["shop", 7, 2], ["workshop", 8, 5]],
			"steps": [
				{"say": "Build a bandstand touching 2 parks", "tip": "New: the Bandstand. It lifts the mood more for every park it touches.", "want": [["around", "bandstand", "park", 2]]},
				{"say": "Lay in a feast: 30 food to spare", "tip": "Glasshouses and storehouses go further than more fields.", "want": [["spare", 30]]},
				{"say": "Grow a shop into an emporium", "tip": "A shop grows beside a market.", "want": [["built", "emporium", 1]]},
				{"say": "2 bandstands, 3 markets, and 40 in work", "tip": "Three jobs at once. Do them in any order.", "want": [["built", "bandstand", 2], ["built", "market", 3], ["working", 40]]},
				{"say": "Open the festival: 80 people, 95% mood, 20 food to spare", "tip": "Everything has to be true together. Undo and Clear are your friends.", "want": [["people", 80], ["mood", 95], ["spare", 20]]},
			],
			"requests": [
				{"from": "The brass band", "say": "We'd like water beside the bandstand. It carries the sound.", "want": [["beside", "bandstand", "water", 1]], "coins": 60},
				{"from": "The cooks", "say": "Two markets that touch a storehouse.", "want": [["beside", "market", "storehouse", 2]], "coins": 60},
				{"from": "The treasurer", "say": "Show me 300 coins in the box.", "want": [["coins", 300]], "coins": 50},
			],
			"gold": {"say": "124 people at 100% mood", "want": [["people", 124], ["mood", 100]]},
		},
		{
			"id": "harbour", "name": "The harbour", "hour": 8.0, "coins": 130, "people": 12,
			"about": "A river runs through it. Both banks are narrow, and the water feeds you.",
			"land": ["....~~....", "....~~....", "T...~~...^", ".....~~..^", ".....~~...", "....~~....", "...~~.....", "...~~....T", "^..~~~..TT", "^^..~~~~~~"],
			"seed": [["home", 1, 1], ["home", 1, 2], ["home", 2, 2], ["shop", 2, 1], ["fishery", 4, 3], ["park", 1, 3]],
			"steps": [
				{"say": "Build 3 fisheries", "tip": "New: the Fishery. It feeds 8 and has 2 jobs, but it has to touch water.", "want": [["built", "fishery", 3]]},
				{"say": "Settle the far bank: a market touching a fishery", "tip": "A fishery earns extra beside a market.", "want": [["beside", "fishery", "market", 1]]},
				{"say": "Feed 60, with no more than 2 farms", "tip": "Clear farms if you have too many. The river can do it.", "want": [["food", 60], ["most", "farm", 2]]},
				{"say": "Earn 20 coins a second", "tip": "Emporiums, fisheries by markets, and a good mood.", "want": [["income", 20]]},
				{"say": "88 people at 90% mood", "tip": "Save the waterside for fisheries. Homes don't need it.", "want": [["people", 88], ["mood", 90]]},
			],
			"requests": [
				{"from": "The ferryman", "say": "Six fisheries, and I'll never want for work.", "want": [["built", "fishery", 6]], "coins": 80},
				{"from": "Ada's sister", "say": "Three row houses beside the water. Imagine the view.", "want": [["beside", "rowhouse", "water", 3]], "coins": 80},
				{"from": "The harbour master", "say": "Two emporiums for the traders.", "want": [["built", "emporium", 2]], "coins": 90},
			],
			"gold": {"say": "116 people, earning 32 coins a second", "want": [["people", 116], ["income", 32]]},
		},
		{
			"id": "winter", "name": "Winter lights", "hour": 0.0, "coins": 160, "people": 20,
			"about": "Snow. Fields give half and parks are bare. Light the borough until spring.",
			"land": ["T........T", "..........", "..^....~..", "......~~~.", ".......~..", "..........", ".T......T.", ".TT....^..", "..T.......", "T........T"],
			"season": {"farm": 0.5, "park": 0.5}, "snow": true,
			"seed": [["home", 2, 4], ["home", 3, 4], ["home", 2, 5], ["home", 4, 4], ["rowhouse", 3, 6], ["park", 3, 5], ["farm", 6, 5], ["farm", 6, 6], ["farm", 7, 5], ["farm", 7, 6], ["storehouse", 5, 6], ["shop", 4, 5], ["glasshouse", 5, 7]],
			"steps": [
				{"say": "Light 4 homes or row houses with lanterns", "tip": "New: the Lantern. It cheers every home it touches, snow or no snow.", "want": [["lit", 4]]},
				{"say": "Build 3 glasshouses", "tip": "A glasshouse gives its full 12 all winter. A field gives half.", "want": [["built", "glasshouse", 3]]},
				{"say": "60 people, and at least 10 food to spare", "tip": "Fisheries don't mind the cold either.", "want": [["people", 60], ["spare", 10]]},
				{"say": "Light 10 homes or row houses", "tip": "One lantern can light four.", "want": [["lit", 10]]},
				{"say": "The borough entire: 100 people, 95% mood, 50 in work", "tip": "Everything you have learned, on one board.", "want": [["people", 100], ["mood", 95], ["working", 50]]},
			],
			"requests": [
				{"from": "Wren, aged eight", "say": "A bandstand touching a lantern, for carols.", "want": [["beside", "bandstand", "lantern", 1]], "coins": 80},
				{"from": "Old Tom", "say": "It's cold out. Give me 6 row houses.", "want": [["built", "rowhouse", 6]], "coins": 90},
				{"from": "Everyone", "say": "Six lanterns down our streets.", "want": [["built", "lantern", 6]], "coins": 90},
			],
			"gold": {"say": "128 people at 100% mood", "want": [["people", 128], ["mood", 100]]},
		},
	]
