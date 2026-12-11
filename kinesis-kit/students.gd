extends RefCounted
## What a student's scores mean in play. A student is a Dictionary:
##   {id, name, short, age, from, style, role, line, playable,
##    scores: {focus, output, stamina, mass, read, rapport},
##    skin, hair, coat, trim, legs}
## Scores come from the standard array (15, 14, 13, 12, 10, 8). The game
## built on this kit says who the students are, in the `kinesis.cast` rule.

const STYLE_WORDS := {
	"bottom-up": "Bottom-up: a beat to set, then cheap to hold.",
	"top-down": "Top-down: instant, and it leaks.",
	"pattern": "Pattern: traced, not written.",
}

## Who you play when no game on top has named a cast.
const NEWCOMER := {
	"id": "newcomer", "name": "A new student", "short": "You", "age": 14, "from": "somewhere else",
	"style": "top-down", "role": "Newcomer", "playable": true,
	"line": "First day. Every score the same. See what heat does.",
	"scores": {"focus": 12, "output": 12, "stamina": 12, "mass": 12, "read": 12, "rapport": 12},
	"skin": "9a6b4c", "hair": "241e1e", "coat": "3a4658", "trim": "c9772b", "legs": "23232b",
}


static func cast() -> Array:
	var named: Variant = Variations.rule("kinesis.cast", [])
	return named if named is Array and not (named as Array).is_empty() else [NEWCOMER]


## The students who can be chosen on the title screen.
static func playable() -> Array:
	return cast().filter(func(student: Dictionary) -> bool: return student.get("playable", false))


static func get_student(id: String) -> Dictionary:
	for student in cast():
		if student.get("id", "") == id:
			return student
	return cast()[0]


## How far a student can reach, in metres: about ten at Read 15.
static func reach(student: Dictionary) -> float:
	var read := int(student.scores.read)
	return (8.1 + (read - 10) * 0.38) * float(Variations.rule("kinesis.reach", 1.0))


## Heat moved a second at arm's length. A target's `mass` is how much it takes.
static func power(student: Dictionary) -> float:
	var leak := clampf(0.7 + int(student.scores.focus) * 0.02, 0.7, 1.0) if student.style == "top-down" else 1.0
	return (0.35 + int(student.scores.output) * 0.045) * leak


## Seconds before a routine takes hold on a new target.
static func set_time(student: Dictionary) -> float:
	match student.style:
		"bottom-up":
			return clampf(0.55 - (int(student.scores.focus) - 10) * 0.02, 0.3, 0.7)
		"pattern":
			return 0.25
	return 0.0


## Strain a second while casting at arm's length.
static func strain_rate(student: Dictionary) -> float:
	var style := 1.0
	match student.style:
		"bottom-up":
			style = 0.6
		"pattern":
			style = 0.8
	var body := 1.0 - (int(student.scores.mass) - 10) * 0.03
	return 20.0 * style * body * float(Variations.rule("kinesis.strain", 1.0))


## Strain shed a second while resting.
static func recovery(student: Dictionary) -> float:
	return (9.0 + (int(student.scores.stamina) - 10) * 0.9) * float(Variations.rule("kinesis.recovery", 1.0))
