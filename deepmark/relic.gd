extends Node2D
## A relic that grants a power. `power` is `dash`, `climb` or `lift`; Deepmark
## turns it into a rule when the relic is found.

const Kit := preload("res://layers/paper-run/kit.gd")
const COLOURS := {"dash": Color("2ee6c5"), "climb": Color("f6b93b"), "lift": Color("e3386b")}

var power := "dash"
var _time := 0.0
var _taken := false


func setup(arg: String) -> void:
	power = arg


func _ready() -> void:
	add_to_group("relic")
	var touch := Kit.trigger(Vector2(60, 90), func(_hero: Node) -> void:
		if not _taken:
			_taken = true
			Variations.emit_event("relic.found", {"power": power})
			queue_free())
	touch.position = Vector2(0, -50)
	add_child(touch)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var colour: Color = COLOURS.get(power, Color("2ee6c5"))
	var at := Vector2(0, -56.0 + sin(_time * 3.0) * 6.0)
	draw_circle(at, 34.0 + sin(_time * 5.0) * 4.0, Color(colour, 0.18))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -24), at + Vector2(18, 0), at + Vector2(0, 24), at + Vector2(-18, 0)]), colour)
