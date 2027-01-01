extends RefCounted
## The Bears' Picnic, and the shorter season around it. A contract is only
## data, so this layer writes one of its own and drops the hardest stages
## from the ones it was given.

const COLOURS := {"back": "fff7e6", "kettle": "2f8fb0", "steam": "b4540f", "card": "f7cf8a", "ink": "2f2338", "dim": "8a7d86",
	"brass": "e0913a", "wall": "f4dcb4", "floor": "c79a6b", "good": "1f7a4d", "bad": "b8321f", "panel": "fffaf0"}

const PICNIC := {"id": "easy-picnic", "name": "The Bears' Picnic", "place": "meadow", "about": "Tea for small, furry guests", "furry": true,
	"intro": "A very small bear knocks at the works. \"We've got the blanket,\" she says, \"and we've got the buns. We haven't got any tea.\"",
	"outro": "They leave you half a bun and a daisy, which is what bears pay when they are very pleased.",
	"stages": [
		{"kind": "serve", "mode": "orders", "name": "The blanket goes down", "teas": ["berry", "mint"], "count": 9, "every": 7.5, "cups": [1, 2], "patience": 45.0, "teach": true,
			"say": "Press a bear to see to their order. The needle waits for you in the bright band."},
		{"kind": "serve", "mode": "market", "name": "Second helpings", "teas": ["berry", "mint", "flower"], "weights": [[4, 2, 2], [1, 3, 4]], "count": 20, "every": 4.5, "patience": 16.0,
			"say": "They come back whenever they're thirsty, so keep a few cups of everything on the shelf."},
		{"kind": "taste", "name": "Grandmother Bear's cup", "tries": 8,
			"say": "Grandmother Bear remembers a tea from long ago: three leaves, in three layers. Can you find it?"},
	]}


## The picnic, then every contract without its last stage, if it has more
## than two and the last isn't the point of it.
static func season(contracts: Array) -> Array:
	var out := [PICNIC]
	for contract in contracts:
		var shorter: Dictionary = contract.duplicate(true)
		if shorter.stages.size() > 2 and shorter.id != "palace":
			shorter.stages.pop_back()
		out.append(shorter)
	return out
