extends Node3D
## A round target on a post. It stands in for the parent's coin: it is in the
## "coin" group and reports "collected" when splatted, so the parent counts it.

const Kit := preload("res://layers/starter-world/kit.gd")

var _face: Node3D
var _done := false


func _ready() -> void:
	var post := CylinderMesh.new()
	post.top_radius = 0.06
	post.bottom_radius = 0.06
	post.height = 1.2
	add_child(Kit.mesh(post, Color("5e4a3a"), Vector3(0, -0.6, 0)))
	_face = Node3D.new()
	add_child(_face)
	var radii := [0.75, 0.5, 0.25]
	var colours := [Color("f4f1e6"), Color("c0392b"), Color("f4f1e6")]
	for i in 3:
		var disc := CylinderMesh.new()
		disc.top_radius = radii[i]
		disc.bottom_radius = radii[i]
		disc.height = 0.08 + 0.02 * i
		var ring := Kit.mesh(disc, colours[i])
		ring.rotation.x = PI / 2.0
		_face.add_child(ring)
	var body := StaticBody3D.new()
	body.set_meta("target", self)
	var shape := CylinderShape3D.new()
	shape.radius = 0.8
	shape.height = 0.3
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.rotation.x = PI / 2.0
	body.add_child(collider)
	_face.add_child(body)
	# Face the middle of the world, wherever an ancestor put this.
	var middle := Vector3(0, global_position.y, 0)
	if global_position.distance_to(middle) > 1.0:
		look_at(middle, Vector3.UP)


func splatted(colour: Color) -> void:
	if _done:
		return
	_done = true
	remove_from_group("coin")
	for ring in _face.get_children():
		if ring is MeshInstance3D:
			ring.material_override = Kit.material(colour, 0.6, 0.4)
	var fall := create_tween()
	fall.tween_property(_face, "scale", Vector3.ONE * 1.3, 0.08)
	fall.tween_property(_face, "scale", Vector3.ONE, 0.12)
	fall.tween_property(_face, "rotation:x", -PI / 2.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Variations.emit_event("collected", {"item": "coin"})
