extends RefCounted
## What an Usher keeps count of: the wet places on a floor.


## Watches `puddles` for the room called `zone`. As they change it sends
## `<zone>.dried`, `<zone>.iced` and `<zone>.refilled`, each with how many
## are `left`, and once none is left it calls `opened` and sends
## `<zone>.opened`. Ice counts as left. Returns {"seen", "tick"}: call
## `tick` every step, and `seen.open` says whether the floor is dry.
static func watch(zone: String, puddles: Array, opened: Callable) -> Dictionary:
	var seen := {"wet": puddles.size(), "ice": 0, "open": false}
	var tick := func(_delta: float) -> void:
		if seen.open:
			return
		var wet := 0
		var ice := 0
		for puddle in puddles:
			wet += int(puddle.is_wet())
			ice += int(puddle.is_ice())
		var left := wet + ice
		if ice > seen.ice:
			Variations.emit_event(zone + ".iced", {"left": left})
		elif wet > seen.wet:
			Variations.emit_event(zone + ".refilled", {"left": left})
		elif wet < seen.wet and left > 0:
			Variations.emit_event(zone + ".dried", {"left": left})
		seen.wet = wet
		seen.ice = ice
		if left == 0:
			seen.open = true
			opened.call()
			Variations.emit_event(zone + ".opened", {})
	return {"seen": seen, "tick": tick}
