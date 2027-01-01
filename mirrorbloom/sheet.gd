extends Control
## The square of paper. Each stroke is a node of its own, in the order they
## were painted, so whatever is painted last lies on top, whichever brush it
## was. A brush with a `material` has it on each of its strokes.
##
## One finger paints at a time. It keeps its stroke until it lifts, or until
## the stroke is given up; nothing else can reach into it.

signal painted(stroke: Dictionary)
signal full

const Ribbon := preload("ribbon.gd")
const Picture := preload("picture.gd")

var kit: RefCounted
var brushes: Array = []
var guide_colour := Color("6e58cf")
var guide := true
var wedges := 8
var flip := true
var ghost: Array = []            # a line to follow, in page units
var ghost_wedges := 8
var room := 6000                 # points left to paint with
var may_paint := true
## What the next stroke is made with: {brush, colour, wide}.
var next := {}

var _world := Node2D.new()
var _under := Node2D.new()
var _over := Node2D.new()
var _shown: Array = []           # [stroke, node] in order
var _paper := "17141f"
var _pen := -1
var _wet := {}                   # the stroke being painted
var _wet_node: Node2D
var _wet_ribbon: RefCounted
var _raw := PackedVector2Array()
var _dirty := false
var _replay := -1.0


func _ready() -> void:
	clip_contents = true
	add_child(_world)
	_world.add_child(_under)
	_world.add_child(_over)
	_under.draw.connect(_draw_guide)
	_over.draw.connect(_draw_ghost)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_world.position = size / 2
	_world.scale = Vector2.ONE * maxf(1.0, minf(size.x, size.y)) / (Picture.HALF * 2)
	redraw()


func redraw() -> void:
	queue_redraw()
	_under.queue_redraw()
	_over.queue_redraw()


func brush_named(called: String) -> Dictionary:
	for brush: Dictionary in brushes:
		if str(brush.get("name", "")) == called:
			return brush
	return brushes[0]


func colour_of(stroke: Dictionary) -> Color:
	return Color(_paper if stroke.colour == "paper" else str(stroke.colour))


func _node_for(stroke: Dictionary) -> Array:
	var brush := brush_named(stroke.brush)
	var ribbon := Ribbon.new(brush, stroke.wide, colour_of(stroke), stroke.wedges, stroke.flip)
	var node := Node2D.new()
	if brush.get("material") is Material:
		node.material = brush.material
	node.draw.connect(func() -> void: node.draw_multimesh(ribbon.copies, null))
	return [node, ribbon]


## Show this picture. Strokes already on the paper stay as they are.
func show_picture(picture: Dictionary) -> void:
	drop_pen()
	stop_replay()
	var fresh_paper: bool = picture.paper != _paper
	_paper = picture.paper
	var left := _shown
	_shown = []
	for stroke: Dictionary in picture.strokes:
		var kept: Array = []
		for i in left.size():
			if is_same(left[i][0], stroke) and not (fresh_paper and stroke.colour == "paper"):
				kept = left[i]
				left.remove_at(i)
				break
		if kept.is_empty():
			var made := _node_for(stroke)
			made[1].shape(stroke.points, true)
			_world.add_child(made[0])
			kept = [stroke, made[0]]
		_shown.append(kept)
	for old: Array in left:
		old[1].queue_free()
	for i in _shown.size():
		_world.move_child(_shown[i][1], i + 1)
	_world.move_child(_over, -1)
	redraw()


# --- Painting ------------------------------------------------------------------

func _to_page(at: Vector2) -> Vector2:
	return ((at - _world.position) / _world.scale.x).clamp(Vector2.ONE * -Picture.HALF, Vector2.ONE * Picture.HALF)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _pen == -1 and may_paint and Rect2(Vector2.ZERO, size).has_point(event.position):
			if room < 12:
				full.emit()
				return
			stop_replay()
			_pen = event.index
			_wet = {"brush": next.brush, "colour": next.colour, "wide": next.wide, "wedges": wedges, "flip": flip}
			var made := _node_for(_wet)
			_wet_node = made[0]
			_wet_ribbon = made[1]
			_world.add_child(_wet_node)
			_world.move_child(_over, -1)
			_raw = PackedVector2Array([_to_page(event.position)])
			_dirty = true
		elif not event.pressed and event.index == _pen:
			finish()
	elif event is InputEventScreenDrag and event.index == _pen:
		var at := _to_page(event.position)
		if _raw[-1].distance_to(at) >= 9.0:
			_raw.append(at)
			_dirty = true
			# Even one very long stroke has to end. A finished stroke has far
			# fewer points than the finger gave.
			if _raw.size() > 4000:
				finish()


func painting() -> bool:
	return _pen != -1


## The finger lifted, or something else needs the stroke to be over.
func finish() -> void:
	if _pen == -1:
		return
	_pen = -1
	var points := Picture.fewer(_raw)
	if points.size() > room - 8:
		points.resize(maxi(1, room - 8))
	_wet.points = points
	# With its end known and fewer points, it is made afresh.
	var made := _node_for(_wet)
	made[1].shape(points, true)
	_world.add_child(made[0])
	_world.move_child(_over, -1)
	_wet_node.queue_free()
	_shown.append([_wet, made[0]])
	_wet_ribbon = null
	var stroke := _wet
	_wet = {}
	painted.emit(stroke)


## Give the stroke up, as if it had never been.
func drop_pen() -> void:
	if _pen == -1:
		return
	_pen = -1
	_wet = {}
	_wet_ribbon = null
	_wet_node.queue_free()


func _process(delta: float) -> void:
	if _dirty and _pen != -1:
		_dirty = false
		_wet_ribbon.shape(_raw, false)
		_wet_node.queue_redraw()
	if _replay >= 0.0:
		_replay += delta * 2.5 * maxf(1.0, _shown.size() / 30.0)
		for i in _shown.size():
			_shown[i][1].visible = i < int(_replay)
			_shown[i][1].modulate.a = clampf(_replay - i - 1, 0.0, 1.0) if i == int(_replay) - 1 else 1.0
		if _replay > _shown.size() + 1:
			stop_replay()
			replayed.emit()


signal replayed


func replay() -> void:
	finish()
	_replay = 0.0
	redraw()


func replaying() -> bool:
	return _replay >= 0.0


func stop_replay() -> void:
	if _replay < 0.0:
		return
	_replay = -1.0
	for one: Array in _shown:
		one[1].visible = true
		one[1].modulate.a = 1.0
	redraw()


# --- Guides --------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(_paper))


func _unit() -> float:
	return kit.unit if kit != null else 1.0


func _draw_guide() -> void:
	if not guide or _replay >= 0.0:
		return
	var thin := 0.7 * _unit() / _world.scale.x
	for i in wedges:
		_under.draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / wedges) * Picture.HALF * 1.5, Color(guide_colour, 0.6), thin)


func _draw_ghost() -> void:
	if ghost.is_empty() or _replay >= 0.0:
		return
	var points := PackedVector2Array(ghost)
	var light := Color(_paper).get_luminance() < 0.5
	for i in ghost_wedges:
		for side in [1, -1]:
			_over.draw_set_transform(Vector2.ZERO, TAU * i / ghost_wedges, Vector2(1, side))
			var first: bool = i == ghost_wedges - 1 and side == -1 or i == 0 and side == 1
			var shade := Color(Color.WHITE if light else Color.BLACK, 0.85 if first else 0.25)
			for k in range(0, points.size() - 1, 2):
				_over.draw_line(points[k], points[k + 1], shade, (3.0 if first else 2.0) * _unit() / _world.scale.x)
	_over.draw_set_transform(Vector2.ZERO)
