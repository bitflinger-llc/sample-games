extends RefCounted
## What an Usher keeps count of: the wet places on a floor.


## Watches `puddles` for the room called `zone`. As they change it sends
## `<zone>.dried`, `<zone>.iced` and `<zone>.refilled`, each with how many
## are `left`, and once none is left it calls `opened` and sends
## `<zone>.opened`. Ice counts as left. Returns {"seen", "tick"}: call
## `tick` every step, and `seen.open` says whether the floor is dry. It also
## has `keep` and `restore`, for a Room: an open floor stays open, and a
## puddle with nothing feeding it stays dry once it has been dried.
##
## With `leaks`, a dry floor isn't enough: every leak that feeds a puddle has
## to be stopped as well, and `seen.dripping` says whether one is running.
static func watch(zone: String, puddles: Array, opened: Callable, leaks := false) -> Dictionary:
	var seen := {"wet": puddles.size(), "ice": 0, "open": false, "dripping": false}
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
		seen.dripping = leaks and puddles.any(func(puddle: Node3D) -> bool: return puddle.source != null and puddle.source.dripping)
		if left == 0 and not seen.dripping:
			seen.open = true
			opened.call()
			Variations.emit_event(zone + ".opened", {})
	var keep := func() -> Dictionary:
		var dry := []
		for i in puddles.size():
			if puddles[i].source == null and not puddles[i].is_wet() and not puddles[i].is_ice():
				dry.append(i)
		return {"open": seen.open, "dry": dry}
	var restore := func(was: Dictionary) -> void:
		seen.open = bool(was.get("open", false))
		var dry: Array = was.get("dry", []) if was.get("dry", []) is Array else []
		for i in puddles.size():
			var puddle: Node3D = puddles[i]
			if seen.open or (puddle.source == null and dry.has(i)):
				puddle.dry_up()
				if seen.open and puddle.source != null:
					puddle.source.seal()
				seen.wet -= 1
	return {"seen": seen, "tick": tick, "keep": keep, "restore": restore}
