extends Node3D
## Something a student can warm or chill. `heat` runs from -1 (frozen) to 1
## (scalding) and rests at 0. Excite pushes it up, Draw pulls it down, and
## left alone it drifts back. Things that react extend this and override
## `_crossed`, which is called when heat passes a threshold either way.

const Skills := preload("res://layers/kinesis-kit/skills.gd")

signal state_changed(target: Node3D, state: String)

const FROZEN := -0.8
const HOT := 0.8
## How long a Steady holds a thing where it is, in seconds.
const STEADY := 20.0

## What the notes call it.
var title := "something"
var heat := 0.0
## Seconds of an average student's full attention to swing it all the way.
var mass := 1.5
## Heat lost or regained a second when nobody is casting on it.
var drift := 0.12
## Where the reticle sits, relative to this node.
var anchor := Vector3.ZERO
## False once it has nothing left to react with.
var live := true
var state := "ambient"
## Seconds left of a Steady. While it lasts heat neither drifts nor moves.
var steadied := 0.0
## Seconds left of an Anchor, and which way it is taking the heat: 1 up, -1
## down. It goes on with nobody near.
var anchored := 0.0
var _anchor_way := 1.0
var _touched := 0.0


func _enter_tree() -> void:
	add_to_group("thermal")


func anchor_point() -> Vector3:
	return global_position + anchor


## Moves `amount` of heat in (or out, if negative). Clamped here, so no
## caller can push a target past frozen or scalding.
func apply(amount: float) -> void:
	if not live or is_zero_approx(amount) or steadied > 0.0:
		return
	heat = clampf(heat + amount / maxf(mass, 0.05), -1.0, 1.0)
	_touched = 0.25
	_settle()


func _physics_process(delta: float) -> void:
	_touched = maxf(0.0, _touched - delta)
	steadied = maxf(0.0, steadied - delta)
	if anchored > 0.0:
		anchored = maxf(0.0, anchored - delta)
		apply(_anchor_way * 0.45 * delta)
	if _touched <= 0.0 and steadied <= 0.0 and not is_zero_approx(heat):
		heat = move_toward(heat, 0.0, drift * delta)
		_settle()
	_tick(delta)


func _settle() -> void:
	var now := "ambient"
	if heat <= FROZEN:
		now = "frozen"
	elif heat >= HOT:
		now = "hot"
	# A little slack before it changes back, so it can't flicker at the edge.
	elif state == "frozen" and heat < FROZEN + 0.15:
		now = "frozen"
	elif state == "hot" and heat > HOT - 0.15:
		now = "hot"
	if now != state:
		state = now
		_crossed(now)
		state_changed.emit(self, now)
		Variations.emit_event("target.changed", {"name": title, "state": now})


func _crossed(_now: String) -> void:
	pass


func _tick(_delta: float) -> void:
	pass


## Whether `skill` would do anything to this as it is now. A student
## whose skill their own target can't take lets it land on the nearest
## thing in reach that can. Anything that only warms and chills can be
## held where it is with Steady. A thing that overrides this decides for
## itself.
func takes(skill: String) -> bool:
	return live and (skill == "steady" or (skill == "anchor" and absf(heat) > 0.05))


## A skill landed on this. `by` is the student who cast it and `strength`
## runs from about 0.7 to 1.1 with their Output. Return true if it did
## anything. Things that can be pushed, broken or stunned override this.
func struck(skill: String, by: Node3D, _strength: float) -> bool:
	if skill == "anchor" and live and absf(heat) > 0.05:
		_anchor(by)
		return true
	if skill != "steady" or not live:
		return false
	# A second Steady lets go of it, in case it was caught in the wrong place.
	steadied = 0.0 if steadied > 0.0 else STEADY
	Variations.emit_event("thing.steadied", {"name": title, "node": self, "heat": heat, "held": steadied > 0.0})
	return true


## Leaves whatever was being done to this running, and lets go of the
## oldest one if that makes too many.
func _anchor(_by: Node3D) -> void:
	steadied = 0.0
	_anchor_way = signf(heat)
	anchored = Skills.ANCHOR
	var running := get_tree().get_nodes_in_group("thermal").filter(func(other: Node) -> bool: return other != self and other.anchored > 0.0)
	if running.size() >= Skills.ANCHORS:
		running.sort_custom(func(a: Node, b: Node) -> bool: return a.anchored < b.anchored)
		running[0].anchored = 0.0
	Variations.emit_event("thing.anchored", {"name": title, "node": self, "way": _anchor_way})


## The colour heat gives a thing: aqua when cold, citrine to ruby when hot.
func glow_colour() -> Color:
	if heat < 0.0:
		return Jewel.AQUA
	return Jewel.CITRINE.lerp(Jewel.RUBY, clampf(heat - 0.5, 0.0, 0.5) * 2.0)
