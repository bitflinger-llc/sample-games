extends Node
## Mirrorbloom Glitter: a glitter brush. Mirrorbloom draws each brush's
## strokes on a sheet of its own, with the brush's `material` on that sheet.
## The child adds a brush whose material is a shader that makes specks of
## each stroke twinkle.

const Glitter := preload("glitter.gdshader")

var _material := ShaderMaterial.new()


func _ready() -> void:
	var material := _material
	material.shader = Glitter
	var brushes: Array = (Variations.rule("brushes") as Array).duplicate()
	brushes.append({"name": "Glitter", "material": material})
	Variations.set_rule("brushes", brushes)
	# Glitter shows best on a wider stroke.
	Variations.set_rule("brush.width", 10.0)
	# The shader's two settings are rules too. Whenever any layer changes one,
	# the child passes it on to the shader.
	Variations.rule_changed.connect(_on_rule_changed)
	# How much of the stroke sparkles, from 0 to 1.
	Variations.set_rule("glitter.sparkle", 0.15)
	# How big a speck is, in pixels.
	Variations.set_rule("glitter.speck", 3.0)


func _on_rule_changed(key: String, value: Variant) -> void:
	if key == "glitter.sparkle":
		_material.set_shader_parameter("sparkle", float(value))
	elif key == "glitter.speck":
		_material.set_shader_parameter("speck", float(value))
