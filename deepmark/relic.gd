extends Node2D
## A relic that grants a power. `power` is the end of the rule it switches on:
## `dash` or `climb`.

const Kit := preload("res://layers/paper-run/kit.gd")

var power := "dash"
var _time := 0.0
var _taken := false


func _ready() -> void:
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
	var at := Vector2(0, -56.0 + sin(_time * 3.0) * 6.0)
	draw_circle(at, 34.0 + sin(_time * 5.0) * 4.0, Color("2ee6c5", 0.18))
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -24), at + Vector2(18, 0), at + Vector2(0, 24), at + Vector2(-18, 0)]), Color("2ee6c5"))
