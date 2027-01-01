extends RefCounted
## What the season is made of: the leaves, the machines the workshop can buy,
## the helpers, and the six contracts. All of it reaches the game as rules, so
## a layer built on this one can change any of it.

## `heat` is the water a leaf likes: 0 gentle, 1 hot, 2 boiling. `steep` is
## in seconds, `price` in coins a cup. `says` is how a festival guest asks.
const TEAS := {
	"black": {"name": "Black", "colour": "b5613c", "heat": 2, "steep": 5.0, "price": 4, "taste": "bold", "says": ["bold", "a firm handshake", "strong as a dockside rope"]},
	"green": {"name": "Green", "colour": "8fbf5a", "heat": 0, "steep": 4.0, "price": 4, "taste": "grassy", "says": ["grassy", "a mown lawn", "a walk by the river"]},
	"mint": {"name": "Mint", "colour": "4fc9a4", "heat": 1, "steep": 4.5, "price": 4, "taste": "cool", "says": ["cool", "a frosty window", "a breath of winter"]},
	"berry": {"name": "Berry", "colour": "d6456f", "heat": 1, "steep": 6.0, "price": 5, "taste": "sweet", "says": ["sweet", "jam on toast", "stained fingers in August"]},
	"ginger": {"name": "Ginger", "colour": "e3a24a", "heat": 2, "steep": 6.5, "price": 5, "taste": "fiery", "says": ["fiery", "a hearth in the snow", "something that bites back"]},
	"flower": {"name": "Flower", "colour": "b58be0", "heat": 0, "steep": 5.0, "price": 5, "taste": "flowery", "says": ["flowery", "a garden after rain", "my aunt's best hat"]},
}

## The three heats of water: from, to, and what to call them.
const HEATS := [[52.0, 67.0, "Gentle"], [70.0, 85.0, "Hot"], [88.0, 101.0, "Boiling"]]

## Machines for the season. `cost` lists the price of each one of a kind.
const UPGRADES := {
	"kettle": {"name": "Another kettle", "cost": [180, 480], "about": "One more kettle on the stove."},
	"big": {"name": "Bigger kettles", "cost": [220, 520], "about": "Every kettle holds one more cup."},
	"samovar": {"name": "Samovar", "cost": [140], "about": "Water goes in already warm."},
	"press": {"name": "Steam press", "cost": [180, 420], "about": "Leaves steep a quarter faster."},
	"spoon": {"name": "Measuring spoon", "cost": [90], "about": "The bright band on every gauge is wider."},
	"cosy": {"name": "Tea cosies", "cost": [140], "about": "Tea stays fresh twice as long."},
	"shelf": {"name": "Longer shelf", "cost": [140], "about": "Room for more cups on the shelf or the rack."},
	"trolley": {"name": "Tea trolley", "cost": [500], "about": "Pours a kettle by itself when somebody is waiting for it."},
}

## Who can lend a hand for one shift.
const HELPERS := {
	"pip": {"name": "Pip", "about": "Blows on the fire: water heats a third faster."},
	"ada": {"name": "Ada", "about": "Chats to the queue: guests wait half as long again."},
	"bram": {"name": "Bram", "about": "Has the right change: tips are doubled."},
	"ivy": {"name": "Ivy", "about": "Tastes everything: a poor cup is never worse than fair."},
}

## Six contracts. Every stage is a `serve` shift (as `orders`, `market` or
## `rail`), a `floor` to lay out, or a `taste` to work out.
const CONTRACTS := [
	{"id": "lane", "name": "Cobble Lane", "place": "lane", "about": "Orders at the door",
		"intro": "Nan Pettigrew hands you the key. \"The works has been cold since spring. Start small: the neighbours on Cobble Lane take their tea seriously.\"",
		"outro": "By dusk the whole lane smells of mint. Somebody has polished your doorbell.",
		"stages": [
			{"kind": "serve", "mode": "orders", "name": "First light", "teas": ["black", "mint"], "count": 14, "every": 7.2, "cups": [1, 2], "patience": 42.0, "teach": true,
				"say": "Each tea likes its own water. Drop the leaves in when the needle reaches the bright band."},
			{"kind": "serve", "mode": "orders", "name": "Elevenses", "teas": ["black", "mint", "green"], "count": 20, "every": 5.6, "cups": [1, 2], "patience": 34.0,
				"say": "Green tea joins the menu. It wants gentle water, so catch it early."},
			{"kind": "serve", "mode": "orders", "name": "The whole lane", "teas": ["black", "mint", "green"], "count": 25, "every": 4.9, "cups": [1, 3], "patience": 32.0,
				"say": "Big families today. One kettle can fill several small orders for the same tea."},
		]},
	{"id": "market", "name": "Market Cart", "place": "market", "about": "Brew before they ask",
		"intro": "\"Market folk don't wait,\" says Nan. \"Have the cups on the shelf before they reach you. Read the sky, and guess what they'll want.\"",
		"outro": "The cart rolls home lighter, and the tin box rolls home heavier.",
		"stages": [
			{"kind": "serve", "mode": "market", "name": "A cold morning", "teas": ["black", "ginger", "berry"], "weights": [[3, 5, 1], [3, 2, 4]], "count": 40, "every": 3.0, "patience": 11.0,
				"say": "Frost at dawn: ginger weather. When the sun comes out they'll turn to berry."},
			{"kind": "serve", "mode": "market", "name": "Hot noon", "teas": ["mint", "berry", "green"], "weights": [[5, 2, 2], [1, 3, 5]], "count": 46, "every": 2.6, "patience": 10.0,
				"say": "Heat first, so mint. The office crowd comes later, and they like green."},
			{"kind": "serve", "mode": "market", "name": "Storm at the fair", "teas": ["black", "mint", "berry", "ginger"], "weights": [[1, 5, 3, 1], [4, 0, 2, 5]], "count": 54, "every": 2.25, "patience": 9.5,
				"say": "Sunshine now, thunder by three. Don't be left holding a shelf of mint."},
		]},
	{"id": "rail", "name": "Railway Rush", "place": "rail", "about": "Load every train",
		"intro": "The stationmaster shows you a timetable. \"The trains won't wait for a kettle. Fill the flasks before they pull in.\"",
		"outro": "The last guard blows two whistles as he leaves: one for the train, one for you.",
		"stages": [
			{"kind": "serve", "mode": "rail", "name": "The milk train", "teas": ["black", "green", "berry"], "count": 9, "every": 17.0, "cups": [2, 4], "lines": [1, 2], "patience": 13.0,
				"say": "The board shows what each train takes. Flasks keep tea fresh, but the rack is short."},
			{"kind": "serve", "mode": "rail", "name": "Boat express", "teas": ["black", "mint", "ginger"], "count": 11, "every": 15.5, "cups": [2, 4], "lines": [2, 2], "patience": 12.0,
				"say": "Two teas for every train. If you're ready early, wave the next one in."},
			{"kind": "serve", "mode": "rail", "name": "Holiday specials", "teas": ["green", "berry", "ginger", "mint"], "count": 12, "every": 15.0, "cups": [2, 3], "lines": [2, 3], "patience": 12.0,
				"say": "Holiday trains want a bit of everything. Look two trains ahead."},
		]},
	{"id": "festival", "name": "Lantern Festival", "place": "festival", "about": "Blend by taste",
		"intro": "\"Festival guests never name a tea,\" says Nan. \"They tell you how they'd like to feel. Two leaves to a pot, and listen.\"",
		"outro": "The lanterns go up one by one, and every one of them is reflected in a teacup.",
		"stages": [
			{"kind": "serve", "mode": "orders", "name": "Lamplighting", "teas": ["black", "mint", "berry", "flower"], "blend": true, "clues": 0, "count": 15, "every": 7.0, "cups": [1, 2], "patience": 36.0,
				"say": "Pick two leaves for each kettle. The more delicate leaf decides the water."},
			{"kind": "taste", "name": "The judges' secret", "tries": 7,
				"say": "The judges' favourite is three leaves, layered. Work out which, and in what order."},
			{"kind": "serve", "mode": "orders", "name": "The parade", "teas": ["black", "mint", "berry", "flower", "ginger"], "blend": true, "clues": 1, "count": 20, "every": 5.8, "cups": [1, 2], "patience": 33.0,
				"say": "Guests are feeling poetic tonight. The leaf jars show what each taste is called."},
			{"kind": "serve", "mode": "orders", "name": "Midnight lanterns", "teas": ["black", "green", "mint", "berry", "flower", "ginger"], "blend": true, "clues": 2, "count": 22, "every": 5.4, "cups": [1, 2], "patience": 32.0,
				"say": "All six jars are open, and nobody is speaking plainly any more."},
		]},
	{"id": "harbour", "name": "Harbour Works", "place": "harbour", "about": "Lay out the machines",
		"intro": "A harbourmaster with ink on her cuffs unrolls a plan of an empty shed. \"Ships don't want cups. They want crates. Lay me out a line.\"",
		"outro": "The tide takes four ships out, and the whole bay smells of breakfast.",
		"stages": [
			{"kind": "floor", "name": "The coaster", "wide": 5, "tall": 4, "pillars": [[3, 1]], "boiler": [0, 1], "tray": {"kettle": 4, "pipe": 2, "press": 1}, "want": {"black": 9},
				"answer": [[1, 2, "pipe", ""], [1, 1, "pipe", ""], [0, 0, "kettle", "black"], [2, 2, "kettle", "black"], [0, 2, "kettle", "black"], [1, 3, "kettle", "black"], [1, 0, "press", ""]],
				"say": "Kettles need steam, and a press helps every kettle it touches. Side by side, kettles get in each other's way."},
			{"kind": "serve", "mode": "orders", "name": "Dockers' breakfast", "teas": ["black", "ginger", "berry", "mint"], "count": 22, "every": 5.8, "cups": [2, 4], "patience": 32.0,
				"say": "While the paint dries on your line, forty dockers want breakfast. They drink deep."},
			{"kind": "floor", "name": "The tea clipper", "wide": 6, "tall": 4, "pillars": [[2, 0], [4, 2]], "boiler": [0, 2], "tray": {"kettle": 5, "pipe": 3, "press": 2, "cooler": 1}, "want": {"black": 8, "green": 5},
				"answer": [[2, 2, "pipe", ""], [1, 2, "pipe", ""], [2, 1, "kettle", "green"], [3, 2, "kettle", "green"], [0, 1, "kettle", "black"], [2, 3, "kettle", "black"], [0, 3, "kettle", "black"], [0, 0, "press", ""], [1, 1, "press", ""], [3, 1, "cooler", ""]],
				"say": "Green tea needs a cooler beside its kettle. Press a kettle again to change its tea."},
			{"kind": "floor", "name": "The ocean liner", "wide": 6, "tall": 5, "pillars": [[1, 1], [4, 3]], "boiler": [2, 2], "tray": {"kettle": 6, "pipe": 3, "press": 2, "cooler": 2}, "want": {"black": 8, "green": 6},
				"answer": [[1, 2, "pipe", ""], [0, 2, "pipe", ""], [1, 3, "pipe", ""], [2, 1, "kettle", "green"], [3, 2, "kettle", "green"], [1, 4, "kettle", "black"], [0, 3, "kettle", "black"], [0, 1, "kettle", "black"], [2, 3, "kettle", "black"], [4, 2, "press", ""], [2, 0, "press", ""], [3, 1, "cooler", ""]],
				"say": "The biggest order the bay has seen. Everything has to touch something useful."},
		]},
	{"id": "palace", "name": "The Jubilee", "place": "palace", "about": "Everything you know",
		"intro": "The envelope has a wax seal on it. Nan reads it twice and sits down. \"The palace,\" she says. \"All of it. The crowd, the train, the kitchens and the high table.\"",
		"outro": "The Queen asks for a second cup. Nobody in the hall can remember her ever doing that before.",
		"stages": [
			{"kind": "serve", "mode": "market", "name": "Crowds at the gate", "teas": ["black", "mint", "berry", "flower"], "weights": [[4, 1, 3, 2], [1, 4, 2, 4]], "count": 58, "every": 2.0, "patience": 9.0,
				"say": "The gates open at noon. Black and berry for the early crowd, mint and flower once the dancing starts."},
			{"kind": "floor", "name": "The palace kitchens", "wide": 6, "tall": 5, "pillars": [[2, 1], [3, 3]], "boiler": [5, 2], "tray": {"kettle": 6, "pipe": 4, "press": 2, "cooler": 2}, "want": {"black": 8, "green": 7},
				"answer": [[4, 1, "pipe", ""], [2, 2, "pipe", ""], [3, 2, "pipe", ""], [4, 2, "pipe", ""], [2, 3, "kettle", "green"], [4, 0, "kettle", "green"], [1, 2, "kettle", "green"], [5, 1, "kettle", "black"], [5, 3, "kettle", "black"], [3, 1, "kettle", "black"], [4, 3, "press", ""], [5, 0, "press", ""], [1, 3, "cooler", ""], [3, 0, "cooler", ""]],
				"say": "Kitchens built for soup, not tea. The pillars are holding up the ballroom, so they stay."},
			{"kind": "serve", "mode": "rail", "name": "The royal train", "teas": ["black", "green", "berry", "flower"], "count": 12, "every": 14.0, "cups": [2, 4], "lines": [2, 3], "patience": 12.0,
				"say": "Dukes by the carriage. The timetable is printed on silk, and just as strict."},
			{"kind": "serve", "mode": "orders", "name": "The high table", "teas": ["black", "green", "mint", "berry", "flower", "ginger"], "blend": true, "clues": 1, "count": 25, "every": 4.9, "cups": [1, 2], "patience": 30.0,
				"say": "The high table, at last. Two leaves to a pot, and listen as you did at the festival."},
		]},
]
