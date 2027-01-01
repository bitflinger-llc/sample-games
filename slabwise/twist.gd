extends RefCounted
## Something that makes one tower unlike another. A game built on Slabwise can
## write its own: extend this script, put it in the `twists` rule under a
## name, and name it in a tower's `twists`. Every call is optional.

var site: RefCounted           # site.gd: the tower being built


## The tower is about to start.
func begin() -> void:
	pass


## A storey is about to start; `plan` is its line in the tower's `storeys`.
func storey(_plan: Dictionary) -> void:
	pass


## Changes the next slab before it appears: `speed`, `motion`, `kind`, `tint`,
## `tints` (a colour for each pass), `hurry`, `step`, `axis`, `side`.
func slab(_spec: Dictionary, _index: int) -> void:
	pass


## What to choose from, when the storey offers a choice.
func offers(made: Array) -> Array:
	return made


## A slab landed. `info` has `perfect`, `row`, `at`, `size`, `cut`, `tint`.
func landed(_info: Dictionary) -> void:
	pass


## A slab fell.
func missed() -> void:
	pass


## Game time went by.
func step(_delta: float) -> void:
	pass


## Why the storey can't end yet, in words, or "".
func unmet() -> String:
	return ""


## One line to read while building, or "".
func line() -> String:
	return ""


## A button of the twist's own: {"text", "on"}, or {} for none.
func button() -> Dictionary:
	return {}


func press() -> void:
	pass


## How much light there is, from 0 to 1.
func light() -> float:
	return 1.0


## Whether one of the tower's stars, with words of the twist's own, is earned.
func star(_one: Dictionary) -> bool:
	return false


## What to remember at a ledge, and how to go back to it.
func keep() -> Dictionary:
	return {}


func back(_kept: Dictionary) -> void:
	pass
