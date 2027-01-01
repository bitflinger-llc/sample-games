extends RefCounted
## Spells: what Excite and Draw become once a student has been taught to
## put them together. There are two slots and two buttons. Excite and Draw
## are the rawest spells and start in the slots: hold a slot to warm or
## chill. Any other spell is put in a slot from the pause menu in place of
## one of them, and a press of that slot casts it at whatever is aimed at.
##
## A spell is {name, about, strain}. Nobody starts with any: a game teaches
## one by sending `learn {id}`. A student's `skills` list says which they
## take to. They can use a spell once it has been taught and it is on their
## list, and never see the others. What a spell does is up to the thing it
## lands on: every thermal target has `struck(skill, by, strength)`. A
## spell with `self` set needs no target: it acts on whoever cast it, and
## with `lasts` it goes on for that many seconds (see the student's `under`).
##
## A big spell must cost enough Strain that spamming it is never the best
## way through a room or a fight. Overclocking has a price in the story
## (Vik's hands), and play should agree: Surge, when it comes, costs the
## most of any spell.

const BASIC := {
	"push": {"name": "Push", "strain": 9.0,
		"about": "Warm the air on the near side of a thing all at once, and it shoves away."},
	"pull": {"name": "Pull", "strain": 9.0,
		"about": "Chill the air between you and a thing, and the room pushes it toward you."},
	"shatter": {"name": "Shatter", "strain": 14.0,
		"about": "Cold, then heat, faster than a thing can stretch. Whatever is frozen cracks."},
	"spark": {"name": "Spark", "strain": 12.0,
		"about": "Flick a wire warm and cold until it rings. Machines lose a moment."},
	"ward": {"name": "Ward", "strain": 12.0, "self": true,
		"about": "A shell of cold, heavy air around you. It takes the next knock instead of you."},
	"hush": {"name": "Hush", "strain": 10.0, "self": true,
		"about": "Still the air around you so nothing carries. Machines lose track of you for a while."},
	"mend": {"name": "Mend", "strain": 16.0, "self": true,
		"about": "Take the heat out of a friend's head. Everyone with you sheds Strain. You don't."},
	"steady": {"name": "Steady", "strain": 8.0,
		"about": "Count a thing's heat and keep counting. It stays exactly as warm or as cold as it is, for a while."},
	"write": {"name": "Write", "strain": 6.0,
		"about": "A machine reads warm and cold as ones and noughts. Aim at its panel and give it the code its lamps show."},
	# One each: what a particular mind does that no other does.
	"brace": {"name": "Brace", "strain": 14.0,
		"about": "Take the heat out of every damp gap in a thing at once. A door sets in its frame. A split pipe makes a wall."},
	"rime": {"name": "Rime", "strain": 9.0,
		"about": "Lay a skin of ice along the line the water already wants to go. It holds only where there is something under it."},
	"trace": {"name": "Trace", "strain": 6.0, "self": true,
		"about": "Shut your eyes and listen. Warm hums, cold rings, and for a while everyone can see what you heard."},
	"jury": {"name": "Jury-rig", "strain": 10.0,
		"about": "Bridge what is broken with what is in your bag. Ugly, and it holds."},
	"reword": {"name": "Reword", "strain": 5.0,
		"about": "Ask a machine what its order means. If you can say what it is for, and where it stops, it will listen."},
	"anchor": {"name": "Anchor", "strain": 11.0,
		"about": "Set a thing warming or cooling, let go of it, and leave it running in the back of your head. Two at once."},
	"lean": {"name": "Lean", "strain": 15.0,
		"about": "A Push that doesn't stop. It holds a heavy thing where it is, and no harder than it has to."},
	"glaze": {"name": "Glaze", "strain": 9.0, "self": true, "lasts": 12.0,
		"about": "Warm your own face a little here and a little there. A machine that knows people by their heat sees somebody else."},
}

## How long a Ward waits for a knock, and how long a Hush lasts, in seconds.
const WARD := 8.0
const HUSH := 6.0
## Strain a Mend takes off each of the others.
const MEND := 30.0
## How long an Anchor keeps at it, in seconds, and how many run at once.
const ANCHOR := 60.0
const ANCHORS := 2
## Seconds before the same slot can be used again.
const COOLDOWN := 0.35


## Every spell there is: the ones above, and any a game adds or changes
## with the `kinesis.skills` rule.
static func all() -> Dictionary:
	var out := BASIC.duplicate(true)
	var more: Variant = Variations.rule("kinesis.skills", {})
	if more is Dictionary:
		out.merge(more, true)
	return out


## The ids of the spells `student` takes to, in the order they are listed.
static func suited(student: Dictionary) -> Array:
	var every := all()
	var out := []
	for id in student.get("skills", BASIC.keys()):
		if every.has(id):
			out.append(id)
	return out


## The ids of the spells `student` can use now: those they take to, out of
## the ones in `learned`.
static func known(student: Dictionary, learned: Array) -> Array:
	return suited(student).filter(func(id: String) -> bool: return learned.has(id))
