extends Node
## Slabwise Sparks: every slab lands with a little squash and a puff of sparks,
## and a perfect one bounces and throws out a burst that grows with the row.
## Slabwise sends the slab it just placed with `slab.placed`, and the child
## brings two of Godot's own nodes to it: a Tween for the bounce and
## CPUParticles3D for the sparks. The Lantern Festival, its towers and what is
## different about them, is in festival.gd and lights.gd.

const Festival := preload("festival.gd")

var _row := 0


func _ready() -> void:
	# How high a slab springs back after landing: 1.0 is no spring at all.
	Variations.set_rule("spring.landing", 1.08)
	Variations.set_rule("spring.perfect", 1.25)
	# The sparks from a perfect landing: how many, and their colour. With no
	# colour named, they take the one opposite the slab's own.
	Variations.set_rule("sparks.count", 40)
	Variations.set_rule("sparks.colour", "")
	Festival.open()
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
	_row = _row + 1 if payload.perfect else 0
	var count := int(Variations.rule("sparks.count"))
	_sparks(payload.world, slab, count + mini(_row, 6) * 10 if payload.perfect else count / 5)


func _sparks(world: Node3D, slab: MeshInstance3D, count: int) -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	# A player who asked for less motion gets fewer.
	sparks.amount = maxi(1, count / 3 if Variations.rule("look.calm", false) else count)
	sparks.lifetime = 1.3
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 75.0
	sparks.initial_velocity_min = 5.0
	sparks.initial_velocity_max = 9.0 + mini(_row, 6)
	sparks.gravity = Vector3(0, -12, 0)
	sparks.scale_amount_min = 0.14
	sparks.scale_amount_max = 0.3
	var bit := BoxMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Half way round the colour wheel from the slab: never lost against it.
	var colour: Color = slab.mesh.material.albedo_color
	colour.h = fposmod(colour.h + 0.5, 1.0)
	var named := str(Variations.rule("sparks.colour"))
	glow.albedo_color = Color(named) if named != "" else colour
	bit.material = glow
	sparks.mesh = bit
	sparks.position = slab.position
	world.add_child(sparks)
	sparks.emitting = true
	# Tidy up once the last spark has fallen.
	sparks.finished.connect(sparks.queue_free)
