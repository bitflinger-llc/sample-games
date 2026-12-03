extends Node
## Hedgerow Courier: a top-down maze built on Starter World. It replaces the
## meadow zone, the coin item and the player slot, and turns jumping off with
## rules. Nothing of the parent's is edited.

const Kit := preload("res://layers/starter-world/kit.gd")
const Courier := preload("res://layers/hedgerow-courier/courier.gd")

const CELL := 3.0
const HEDGES := [Color("12a87e"), Color("14b488"), Color("0f9670")]

var _player: Node3D


func _ready() -> void:
	Variations.set_rule("player.speed", 8.0)
	Variations.set_rule("player.jump_height", 0.0)
	Variations.set_rule("player.double_jump", false)
	Variations.set_rule("sky.time", 10.5)
	# The maze, one row of text each. `#` is hedge, `.` is path, `s` is where
	# you start (keep it at the second row and column), `p` is a parcel and `g`
	# a gardener who walks the row it stands in.
	Variations.set_rule("courier.maze", [
		"###############",
		"#s..#....p#..p#",
		"#.#.#.###.#.#.#",
		"#.#...#p..g.#.#",
		"#.#####.###.#.#",
		"#..g..#...#...#",
		"###.#.###.#.###",
		"#p..#..g..#..p#",
		"#.#######.###.#",
		"#....p.......g#",
		"###############",
	])
	Variations.register_item("coin", _parcel)
	Variations.register_zone("meadow", _maze)
	Variations.fill_slot("player", func() -> Node3D:
		var courier := Courier.new()
		courier.spawn = _at(1, 1) + Vector3(0, 1, 0)
		return courier)
	Variations.event.connect(_on_event)


func _on_event(event_name: String, payload: Dictionary) -> void:
	match event_name:
		"world.ready":
			_player = payload.player
			Variations.emit_event("hud.message", {"text": "Deliver every parcel"})
		"collected":
			if get_tree().get_nodes_in_group("coin").size() <= 1:
				Variations.emit_event("hud.message", {"text": "Round complete. Every parcel delivered"})


func _at(column: int, row: int) -> Vector3:
	return Vector3((column - _rows()[0].length() / 2.0 + 0.5) * CELL, 0, (row - _rows().size() / 2.0 + 0.5) * CELL)


func _maze() -> Node3D:
	var zone := Node3D.new()
	var width: float = _rows()[0].length() * CELL
	var depth: float = _rows().size() * CELL
	zone.add_child(Kit.box(Vector3(width + 30, 1, depth + 30), Kit.GRASS.darkened(0.35), Vector3.ZERO))
	zone.add_child(Kit.box(Vector3(width, 0.1, depth), Color("43368a"), Vector3(0, 0.05, 0)))
	for row in _rows().size():
		for column in _rows()[row].length():
			var cell: String = _rows()[row][column]
			var at := _at(column, row)
			match cell:
				"#":
					var tall := 2.2 + 0.5 * float((row * 7 + column * 3) % 3)
					zone.add_child(Kit.box(Vector3(CELL, tall, CELL), HEDGES[(row + column) % 3], at + Vector3(0, tall, 0)))
				"p":
					var parcel := Variations.make_item("coin")
					parcel.position = at + Vector3(0, 0.6, 0)
					zone.add_child(parcel)
				"g":
					zone.add_child(_gardener(column, row))
	return zone


func _parcel() -> Node3D:
	var parcel := Node3D.new()
	parcel.add_to_group("coin")
	var crate := BoxMesh.new()
	crate.size = Vector3(0.9, 0.7, 0.9)
	parcel.add_child(Kit.mesh(crate, Color("8f6a3a")))
	var ribbon := BoxMesh.new()
	ribbon.size = Vector3(0.94, 0.74, 0.2)
	parcel.add_child(Kit.mesh(ribbon, Color("d9623b"), Vector3.ZERO, 0.4))
	parcel.add_child(Kit.trigger(1.0, func() -> void:
		if parcel.is_queued_for_deletion():
			return
		Variations.emit_event("collected", {"item": "coin"})
		parcel.queue_free()))
	parcel.tree_entered.connect(func() -> void:
		parcel.create_tween().set_loops().tween_property(parcel, "rotation:y", TAU, 3.0).from(0.0))
	return parcel


## A gardener walks the corridor it starts in, end to end. Touching one sends
## the courier back to the depot.
func _gardener(column: int, row: int) -> Node3D:
	var left := column
	while _rows()[row][left - 1] != "#":
		left -= 1
	var right := column
	while _rows()[row][right + 1] != "#":
		right += 1
	var gardener := Node3D.new()
	gardener.position = _at(left, row)
	var body := CapsuleMesh.new()
	body.radius = 0.45
	body.height = 1.5
	gardener.add_child(Kit.mesh(body, Color("2f5d8a"), Vector3(0, 0.75, 0)))
	var hat := CylinderMesh.new()
	hat.top_radius = 0.75
	hat.bottom_radius = 0.75
	hat.height = 0.08
	gardener.add_child(Kit.mesh(hat, Color("b8922f"), Vector3(0, 1.55, 0)))
	gardener.add_child(Kit.trigger(1.0, func() -> void:
		if _player != null:
			_player.position = _player.spawn
			_player.velocity = Vector3.ZERO
			Variations.emit_event("hud.message", {"text": "Spotted. Back to the depot"})))
	var seconds := maxf(1.0, float(right - left) * 0.9)
	var target := _at(right, row)
	gardener.tree_entered.connect(func() -> void:
		var walk := gardener.create_tween().set_loops()
		walk.tween_property(gardener, "position", target, seconds)
		walk.tween_property(gardener, "position", _at(left, row), seconds))
	return gardener


## The `courier.maze` rule, read each time so a game built on this one can
## change it.
func _rows() -> Array:
	return Variations.rule("courier.maze")
