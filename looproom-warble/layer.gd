extends Node
## Looproom Warble: two new sounds. A warble is a sine wave whose pitch wobbles
## up and down, and a clap is three quick bursts of noise. Looproom's voices
## are functions in its `voices` rule, so the child adds two more and gives
## them rows.


var _speed := 6.0       # the `warble.speed` rule
var _depth := 0.025     # the `warble.depth` rule


func _ready() -> void:
	var voices: Dictionary = (Variations.rule("voices") as Dictionary).duplicate()
	voices["warble"] = _warble
	voices["clap"] = _clap
	Variations.set_rule("voices", voices)
	var rows: Array = (Variations.rule("rows") as Array).duplicate(true)
	# The top three rows warble, and the tick row claps.
	for row in 3:
		rows[row].voice = "warble"
		rows[row].colour = "2ee6c5"
	rows[6] = {"name": "Clap", "voice": "clap", "colour": "ff8fab"}
	Variations.set_rule("rows", rows)
	# How many times a second the warble's pitch wobbles, and by how much:
	# 0.025 is about a fortieth either way. A voice runs for every sample, tens
	# of thousands of times a second, so the child keeps its own copy of these
	# two and updates it whenever any layer changes them.
	Variations.rule_changed.connect(_on_rule_changed)
	Variations.set_rule("warble.speed", 6.0)
	Variations.set_rule("warble.depth", 0.025)


func _on_rule_changed(key: String, value: Variant) -> void:
	if key == "warble.speed":
		_speed = float(value)
	elif key == "warble.depth":
		_depth = float(value)


## t is the seconds since the note began, hertz its pitch.
func _warble(t: float, hertz: float) -> float:
	# Wobble the pitch `warble.speed` times a second, by `warble.depth` either
	# way. Adding to the phase, not the hertz, keeps the wave smooth.
	var wobble := _depth * hertz / _speed * sin(TAU * _speed * t)
	var wave := sin(TAU * (hertz * t + wobble))
	# Grow in quickly, then fade slowly.
	var loudness := minf(1.0, t * 40.0) * exp(-t * 5.0)
	return wave * loudness * 0.3


func _clap(t: float, _hertz: float) -> float:
	# Three bursts of noise, one every hundredth of a second, then a tail.
	var burst := fposmod(t, 0.01) if t < 0.03 else t - 0.02
	return (randf() * 2.0 - 1.0) * exp(-burst * 120.0) * 0.4
