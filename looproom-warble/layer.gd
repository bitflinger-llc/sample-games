extends Node
## Looproom Warble: two new sounds. A warble is a sine wave whose pitch wobbles
## up and down, and a clap is three quick bursts of noise. Looproom's voices
## are functions in its `voices` rule, so the child adds two more and gives
## them rows.

const Projects := preload("projects.gd")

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
	# of thousands of times for one second of sound, so the child keeps its own
	# copy of these two and updates it whenever they change.
	Variations.rule_changed.connect(_on_rule_changed)
	Variations.set_rule("warble.speed", 6.0)
	Variations.set_rule("warble.depth", 0.025)
	# Looproom gives every rule named in `dials` a page where the player can
	# turn it, and makes those voices again when they do.
	Variations.set_rule("dials", [
		{"key": "warble.speed", "name": "Wobble speed", "about": "How many times a second the pitch wobbles.",
			"low": 0.5, "high": 30.0, "stops": [1, 2, 3, 4, 6, 8, 11, 15, 20], "voices": ["warble"]},
		{"key": "warble.depth", "name": "Wobble depth", "about": "How far the pitch bends. 0.06 is about a semitone either way.",
			"low": 0.0, "high": 0.5, "stops": [0, 0.01, 0.025, 0.04, 0.06, 0.1, 0.16, 0.25], "voices": ["warble"]},
	])
	Variations.set_rule("projects", Projects.LIST)
	Variations.set_rule("title", "Looproom Warble")
	Variations.set_rule("title.line", "A voice that wobbles, a clap, and dials to bend them.")
	Variations.set_rule("colours", {"back": "0e1a1f", "cell": "15272d", "beat": "1d3840", "ink": "eafaf6", "button": "1f6673"})


func _on_rule_changed(key: String, value: Variant) -> void:
	if key == "warble.speed":
		_speed = float(value)
	elif key == "warble.depth":
		_depth = float(value)


## t is the seconds since the note began, hertz its pitch.
func _warble(t: float, hertz: float) -> float:
	# Wobble the pitch `warble.speed` times a second, by `warble.depth` either
	# way. Adding to the phase, not the hertz, keeps the wave smooth. How fast
	# the phase moves is the pitch, and a sine's steepest slope is TAU times
	# its speed, so dividing by TAU makes the depth come out true.
	var wobble := _depth * hertz / (TAU * _speed) * sin(TAU * _speed * t)
	var wave := sin(TAU * (hertz * t + wobble))
	# Grow in quickly, then fade slowly.
	var loudness := minf(1.0, t * 40.0) * exp(-t * 5.0)
	return wave * loudness * 0.3


func _clap(t: float, _hertz: float) -> float:
	# Three bursts of noise, one every hundredth of a second, then a tail.
	var burst := fposmod(t, 0.01) if t < 0.03 else t - 0.02
	return (randf() * 2.0 - 1.0) * exp(-burst * 120.0) * 0.4
