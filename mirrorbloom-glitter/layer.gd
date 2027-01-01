extends Node
## Mirrorbloom Glitter: a glitter brush. Mirrorbloom puts a brush's `material`
## on each stroke that brush paints. The child adds a brush whose material is
## a shader that makes specks of each stroke twinkle.

const Glitter := preload("glitter.gdshader")
const Projects := preload("projects.gd")

var _material := ShaderMaterial.new()


func _ready() -> void:
	var material := _material
	material.shader = Glitter
	var brushes: Array = (Variations.rule("brushes") as Array).duplicate()
	brushes.append({"name": "Glitter", "material": material, "about": "Twinkles. Dials, under More, changes how."})
	Variations.set_rule("brushes", brushes)
	# Start with the new brush in hand.
	Variations.set_rule("brush.first", "Glitter")
	# Glitter shows best on a wider stroke.
	Variations.set_rule("brush.width", 10.0)
	# The shader's settings are rules too. Whenever any layer changes one, the
	# child passes it on to the shader. `motion.calm` is Mirrorbloom's: true
	# when the player has asked for less movement.
	Variations.rule_changed.connect(_on_rule_changed)
	# How much of the stroke sparkles, from 0 to 1.
	Variations.set_rule("glitter.sparkle", 0.15)
	# How big a speck is, in pixels.
	Variations.set_rule("glitter.speck", 3.0)
	# Mirrorbloom gives every rule named in `dials` a page to turn it on.
	Variations.set_rule("dials", [
		{"key": "glitter.sparkle", "name": "Sparkle", "about": "How much of the glitter shines.",
			"low": 0.0, "high": 1.0, "stops": [0.05, 0.1, 0.15, 0.25, 0.4, 0.6]},
		{"key": "glitter.speck", "name": "Speck size", "about": "From dust to sequins.",
			"low": 1.0, "high": 20.0, "stops": [1, 2, 3, 4, 5, 7, 10]},
	])
	Variations.set_rule("projects", Projects.LIST)
	Variations.set_rule("title", "Mirrorbloom Glitter")
	Variations.set_rule("title.line", "Paint one stroke of glitter, and the mirrors catch the light.")
	Variations.set_rule("colours", {"back": "120a24", "guide": "8a6fd8", "ink": "fff6e6", "button": "6b2f7a"})


func _on_rule_changed(key: String, value: Variant) -> void:
	if key == "glitter.sparkle":
		_material.set_shader_parameter("sparkle", float(value))
	elif key == "glitter.speck":
		_material.set_shader_parameter("speck", float(value))
	elif key == "motion.calm":
		_material.set_shader_parameter("twinkling", 0.0 if value else 1.0)
