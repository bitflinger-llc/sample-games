extends RefCounted
## What makes one outing unlike another: the current, the weed, a heron. An
## outing names its twists; each is one of these, made fresh. A game built on
## Reedmere adds its own to the `twists` rule and extends this file:
##   extends "res://layers/reedmere/twist.gd"
## `sim` is the outing (outing.gd) and `c` the screen it is drawn on (water.gd).

func begin(_sim: Object) -> void:
	pass


## Every sixtieth of a second while the outing runs.
func step(_sim: Object, _dt: float) -> void:
	pass


## The same, during a fight that isn't a giant's own.
func fighting(_sim: Object, _fight: Dictionary, _dt: float) -> void:
	pass


## How much more or less this fish wants the bait: 1 is no change.
func wish(_sim: Object, _fish: Dictionary) -> float:
	return 1.0


## Whether the player can't make this fish out.
func hides(_sim: Object, _fish: Dictionary) -> bool:
	return false


## A goal beside the order: {text, have, count, done}, or {} for none.
func goal(_sim: Object) -> Dictionary:
	return {}


## A fish came aboard. True when the twist has said what became of it.
func settled(_sim: Object, _fish: Dictionary, _record: Dictionary) -> bool:
	return false


## A diving fish reached the bed. True when that ended the fight.
func at_the_bed(_sim: Object, _fight: Dictionary) -> bool:
	return false


## The time is up. True when the twist has settled how the outing ends.
func light_gone(_sim: Object) -> bool:
	return false


## Whether the outing's extra, one the outing can't judge itself, was managed.
func extra(_sim: Object, _extra: Dictionary) -> bool:
	return false


## Under the fish, and over them.
func draw_under(_c: Object, _sim: Object) -> void:
	pass


func draw_over(_c: Object, _sim: Object) -> void:
	pass


## Above everything, the dark too: signs that must be seen.
func draw_signs(_c: Object, _sim: Object) -> void:
	pass


## Lights in the dark, as [across, down, reach] in units, when the plan is dark.
func lights(_sim: Object) -> Array:
	return []
