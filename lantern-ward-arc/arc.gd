extends "res://layers/lantern-ward/lantern.gd"
## The arc lantern. Everything it doesn't say here, such as how far it
## reaches or which gloom it aims at, comes from Lantern Ward's lantern.


func strike(ward: Control, target: Dictionary) -> void:
	# First shine just like any lantern.
	super(ward, target)
	var hit := [target]
	var from: Vector2 = ward.place(target)
	var power := harm()
	# Three numbers from the arc's line in the `lanterns` rule: how many more
	# gloom the light jumps to, how far each jump can go in squares, and how
	# much of its harm is left after each jump.
	var jumps := int(facts.get("jumps", 2))
	var jump_reach := float(facts.get("jump_reach", 1.6))
	var keeps := float(facts.get("jump_keeps", 0.6))
	for jump in jumps:
		power *= keeps
		# The nearest gloom not hit yet, if one is close enough.
		var next: Variant = null
		for gloom in ward.glooms():
			var gap: float = ward.place(gloom).distance_to(from)
			if gloom not in hit and gap <= jump_reach and (next == null or gap < ward.place(next).distance_to(from)):
				next = gloom
		if next == null:
			return
		var to: Vector2 = ward.place(next)
		ward.flash(from, to, colour())
		ward.hurt(next, power)
		hit.append(next)
		from = to
