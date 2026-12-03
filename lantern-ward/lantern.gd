extends RefCounted
## The base every lantern extends. The ward makes one for each lantern you
## build and, each time its beats come round, asks it to `aim` and then to
## `strike`. A lantern in the `lanterns` rule with a `script` is made from
## that script instead, so a game built on this one can add a lantern that
## does something new by changing only the part it needs.

## Its name in the `lanterns` rule.
var kind := ""
## 1 when built, one more each time it is brightened.
var level := 1
## Its line in the `lanterns` rule: cost, reach, harm and so on.
var facts := {}
## The middle of its stone, in squares.
var at := Vector2.ZERO
## Seconds until it can shine again. The ward counts it down.
var wait := 0.0


func reach() -> float:
	return float(facts.get("reach", 2.0)) + 0.3 * (level - 1)


func harm() -> float:
	return float(facts.get("harm", 1)) * level


func colour() -> Color:
	return Color(str(facts.get("colour", "f0ecfa")))


## The gloom to shine at, or null for none. This one picks the gloom in reach
## that is furthest along the road.
func aim(ward: Control) -> Variant:
	var best: Variant = null
	for gloom in ward.glooms():
		if ward.place(gloom).distance_to(at) <= reach() and (best == null or gloom.along > best.along):
			best = gloom
	return best


## Shine at the gloom `aim` chose: harm it, and slow it if this lantern slows.
## With `splash`, every gloom that close to it is hit too.
func strike(ward: Control, target: Dictionary) -> void:
	var splash := float(facts.get("splash", 0.0))
	var spot: Vector2 = ward.place(target)
	ward.flash(at, spot, colour(), splash)
	for gloom in ward.glooms():
		if gloom == target or (splash > 0.0 and ward.place(gloom).distance_to(spot) <= splash):
			if float(facts.get("slow", 0.0)) > 0.0:
				ward.slow(gloom, float(facts.get("slow", 0.0)), 1.5)
			ward.hurt(gloom, harm())
