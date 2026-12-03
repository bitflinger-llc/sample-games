extends Node
## Slabwise Sparks: every slab lands with a little squash, and a perfect one
## bounces and throws out a burst of sparks. Slabwise sends the slab it just
## placed with `slab.placed`, and the child brings two of Godot's own nodes
## to it: a Tween for the bounce and CPUParticles3D for the sparks.


func _ready() -> void:
	# How high a slab springs back after landing: 1.0 is no spring at all.
	Variations.set_rule("spring.landing", 1.08)
	Variations.set_rule("spring.perfect", 1.25)
	# The sparks from a perfect landing: how many, and their colour.
	Variations.set_rule("sparks.count", 40)
	Variations.set_rule("sparks.colour", Jewel.CITRINE.to_html(false))
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	if event_name != "slab.placed":
		return
	var slab: MeshInstance3D = payload.slab
	# A Tween changes a value over time. Squash the slab, then let it spring
	# back. A perfect landing springs higher.
	var tween := slab.create_tween()
	var spring := float(Variations.rule("spring.perfect" if payload.perfect else "spring.landing"))
	tween.tween_property(slab, "scale", Vector3(1.04, 0.7, 1.04), 0.06)
	tween.tween_property(slab, "scale", Vector3(1.0, spring, 1.0), 0.1)
	tween.tween_property(slab, "scale", Vector3.ONE, 0.12)
	if payload.perfect:
		_sparks(payload.world, slab.position)


func _sparks(world: Node3D, at: Vector3) -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = maxi(1, int(Variations.rule("sparks.count")))
	sparks.lifetime = 0.7
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 80.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 8.0
	sparks.gravity = Vector3(0, -14, 0)
	sparks.scale_amount_min = 0.08
	sparks.scale_amount_max = 0.16
	var bit := BoxMesh.new()
	var glow := StandardMaterial3D.new()
	var colour := Color(str(Variations.rule("sparks.colour")))
	glow.albedo_color = colour
	glow.emission_enabled = true
	glow.emission = colour
	glow.emission_energy_multiplier = 2.0
	bit.material = glow
	sparks.mesh = bit
	sparks.position = at
	world.add_child(sparks)
	sparks.emitting = true
	# Tidy up once the last spark has fallen.
	sparks.finished.connect(sparks.queue_free)
