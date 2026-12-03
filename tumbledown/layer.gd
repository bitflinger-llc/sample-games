extends Node
## Tumbledown: a physics puzzle root on the 2D physics engine. A level is a
## short list of numbers in a rule: where the marble and the cup are, and a
## row for each block. Only the pale blocks can be tapped away.

const BOARD := Vector2(1280, 720)

var board: Node2D
var _marble: RigidBody2D
var _removable: Array[Dictionary] = []   # {body, half}
var _cup := Vector2.ZERO
var _level := 0
var _taps := 0
var _settled := 0.0
var _solved := false
var _solved_at := 0
var _label: Label
var _note: Label
var _tint := {}


func _ready() -> void:
	Variations.set_rule("levels", [
		{"ball": [640, 180], "cup": [640, 640], "blocks": [[640, 222, 140, 24, 0, "prop"], [420, 420, 200, 24, 0.5, "fixed"], [860, 420, 200, 24, -0.5, "fixed"]]},
		{"ball": [260, 150], "cup": [1010, 640], "blocks": [[260, 192, 120, 24, 0, "prop"], [520, 400, 720, 24, 0.22, "fixed"], [640, 366, 24, 90, 0.22, "prop"], [1130, 470, 24, 300, 0, "fixed"]]},
		{"ball": [640, 200], "cup": [330, 640], "blocks": [[640, 242, 420, 20, 0, "loose"], [500, 300, 30, 90, 0, "prop"], [780, 300, 30, 90, 0, "prop"], [500, 357, 120, 20, 0, "fixed"], [780, 357, 120, 20, 0, "fixed"], [150, 480, 24, 320, 0, "fixed"]]},
	])
	Variations.set_rule("marble.bounce", 0.2)
	Variations.set_rule("marble.size", 22.0)
	Variations.set_rule("colours", {"back": "17141f", "fixed": "2f6bea", "prop": "e3386b", "loose": "7b4fe0", "marble": "f6b93b", "cup": "2ee6c5", "ink": "f0ecfa"})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "start":
			_build())


func _slab(body: PhysicsBody2D, at: Vector2, size: Vector2, turn: float, colour: Color) -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	var look := Polygon2D.new()
	look.polygon = PackedVector2Array([-size / 2.0, Vector2(size.x, -size.y) / 2.0, size / 2.0, Vector2(-size.x, size.y) / 2.0])
	look.color = colour
	body.add_child(look)
	body.position = at
	body.rotation = turn
	board.add_child(body)


func _build() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := ColorRect.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.color = Color.TRANSPARENT
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(back)
	_label = Label.new()
	_label.position = Vector2(28, 18)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", _tint.ink)
	layer.add_child(_label)
	_note = Label.new()
	_note.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_note.offset_left = -220
	_note.offset_top = 18
	_note.add_theme_font_size_override("font_size", 28)
	_note.add_theme_color_override("font_color", _tint.prop)
	_note.text = "Again"
	layer.add_child(_note)
	var view := get_viewport().get_visible_rect().size
	var fit := minf(view.x / BOARD.x, view.y / BOARD.y)
	board = Node2D.new()
	board.scale = Vector2(fit, fit)
	board.position = (view - BOARD * fit) / 2.0
	layer.add_child(board)
	_set_level()
	Variations.emit_event("world.ready", {"board": board})


func _set_level() -> void:
	for child in board.get_children():
		child.queue_free()
	_removable.clear()
	var levels: Array = Variations.rule("levels")
	var level: Dictionary = levels[_level % levels.size()]
	for row in level.get("blocks", []):
		var kind := str(row[5])
		var body: PhysicsBody2D = StaticBody2D.new()
		if kind == "loose":
			var loose := RigidBody2D.new()
			loose.can_sleep = false
			body = loose
		var size := Vector2(float(row[2]), float(row[3]))
		_slab(body, Vector2(float(row[0]), float(row[1])), size, float(row[4]), _tint.get(kind, _tint.fixed))
		if kind == "prop":
			_removable.append({"body": body, "half": size / 2.0})
	# The cup: a floor and two sides.
	_cup = Vector2(float(level.cup[0]), float(level.cup[1]))
	_slab(StaticBody2D.new(), _cup + Vector2(0, 40), Vector2(170, 16), 0.0, _tint.cup)
	_slab(StaticBody2D.new(), _cup + Vector2(-85, 0), Vector2(16, 96), 0.0, _tint.cup)
	_slab(StaticBody2D.new(), _cup + Vector2(85, 0), Vector2(16, 96), 0.0, _tint.cup)
	var radius := float(Variations.rule("marble.size", 22.0))
	_marble = RigidBody2D.new()
	var spring := PhysicsMaterial.new()
	spring.bounce = float(Variations.rule("marble.bounce", 0.2))
	spring.friction = 0.6
	_marble.physics_material_override = spring
	_marble.continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	# A body at rest sleeps, and taking away what it rests on does not wake it.
	_marble.can_sleep = false
	var round := CircleShape2D.new()
	round.radius = radius
	var collider := CollisionShape2D.new()
	collider.shape = round
	_marble.add_child(collider)
	var look := Polygon2D.new()
	var rim := PackedVector2Array()
	for i in 28:
		rim.append(Vector2.from_angle(TAU * i / 28.0) * radius)
	look.polygon = rim
	look.color = _tint.marble
	_marble.add_child(look)
	_marble.position = Vector2(float(level.ball[0]), float(level.ball[1]))
	board.add_child(_marble)
	_taps = 0
	_settled = 0.0
	_solved = false
	_show()


func _show() -> void:
	var levels: Array = Variations.rule("levels")
	_label.text = "Level %d of %d     Taps %d" % [_level % levels.size() + 1, levels.size(), _taps]


func _unhandled_input(event: InputEvent) -> void:
	if board == null:
		return
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _solved:
		if pressed and Time.get_ticks_msec() - _solved_at > 1000:
			_level += 1
			_set_level()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_set_level()
	elif event is InputEventScreenTouch and event.pressed:
		var view := get_viewport().get_visible_rect().size
		if event.position.x > view.x - 240 and event.position.y < 80:
			_set_level()
			return
		var point: Vector2 = (event.position - board.position) / board.scale
		for block in _removable.duplicate():
			var body: Node2D = block.body
			var local: Vector2 = (point - body.position).rotated(-body.rotation)
			# A little slack around thin blocks, for fingers.
			if absf(local.x) <= block.half.x + 14.0 and absf(local.y) <= block.half.y + 14.0:
				_removable.erase(block)
				body.queue_free()
				_taps += 1
				_show()
				Variations.emit_event("block.removed", {"taps": _taps})
				return


func _physics_process(delta: float) -> void:
	if board == null or _solved or _marble == null:
		return
	var at := _marble.position
	if at.y > BOARD.y + 80 or at.x < -80 or at.x > BOARD.x + 80:
		Variations.emit_event("marble.lost", {})
		_set_level()
		return
	var inside := absf(at.x - _cup.x) < 70.0 and at.y > _cup.y - 40.0 and at.y < _cup.y + 40.0
	_settled = _settled + delta if inside and _marble.linear_velocity.length() < 40.0 else 0.0
	if _settled > 0.5:
		_solved = true
		_solved_at = Time.get_ticks_msec()
		var levels: Array = Variations.rule("levels")
		_label.text = "In the cup with %d %s. Touch for %s" % [_taps, "tap" if _taps == 1 else "taps", "the next level" if _level % levels.size() + 1 < levels.size() else "the first level again"]
		Variations.emit_event("level.solved", {"level": _level, "taps": _taps})
