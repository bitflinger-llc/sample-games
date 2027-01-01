extends Node
## Hushwick Heartbeat: the alarm bar becomes a heart that beats faster the
## nearer a warden is, and pales while you hide in shadow. The child fills
## Hushwick's `hud` slot. The rooms, the wardens and the rules are untouched.

const Heart := preload("heart.gd")


func _ready() -> void:
	Variations.fill_slot("hud", func() -> Control: return Heart.new())
	# Beats a second when the wardens are far away, and when they have you.
	Variations.set_rule("heart.calm", 1.0)
	Variations.set_rule("heart.caught", 4.0)
	# The heart's colour. It pales while you hide in shadow.
	Variations.set_rule("heart.colour", "e3386b")
