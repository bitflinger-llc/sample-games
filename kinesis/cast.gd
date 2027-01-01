extends RefCounted
## The eight students of Pod 8. Scores come from the standard array
## (15, 14, 13, 12, 10, 8). Three stand at the gate and can be chosen at the
## start (`playable`). The story brings the others in a room at a time, and
## the player can swap to whoever shares the room.
##
## `tall`, `cut`, `wear` and `extra` are how each one is told apart at a
## glance, from behind: height, hair, what they wear and one thing they
## carry. `build` is the body itself and `manner` how they move in it
## (see the kit's figure.gd).
##
## `skills` is the spells each one takes to, because of how their mind
## works, and `mind` is that in their own words. Nobody knows any spell
## until it has been taught, and then only the ones on their list. One
## can't picture anything and counts instead, one has no voice in his head
## saying wait, one hears heat. The game never puts a name to any of it.

const ORDER := ["teo", "imani", "june", "bo", "tamsin", "jonah", "vik", "lali"]

const ALL := {
	"teo": {"id": "teo", "playable": true, "tall": 1.68, "manner": "guarded",
		"build": {"nose": 1.15, "chin": 1.1, "cheek": 1.03, "brow": 1.5, "legs": 0.96, "shoulders": 0.2, "hips": 0.158, "waist": 0.15, "chest": 0.116, "limb": 1.1, "neck": 0.8, "jaw": 1.1},
		"cut": "crop", "wear": "hoodie", "extra": "headphones", "eyes": "3a2616", 
		"name": "Mateo Silva", "short": "Teo", "age": 14, "from": "Newark",
		"style": "top-down", "role": "Sentinel", "skills": ["pull", "ward", "hush", "brace"], "mind": "I notice what changed. Then I notice the door.",
		"line": "Sees the hazard first. Sits by the door.",
		"scores": {"focus": 10, "output": 14, "stamina": 12, "mass": 13, "read": 15, "rapport": 8},
		"skin": "8a5a3c", "hair": "1d1a1c", "coat": "174a57", "trim": "d39a30", "legs": "211d2c",
	},
	"imani": {"id": "imani", "playable": true, "tall": 1.6, "manner": "precise",
		"build": {"nose": 0.9, "chin": 0.8, "cheek": 1.04, "brow": 0.6, "legs": 1.04, "shoulders": 0.166, "hips": 0.15, "waist": 0.12, "chest": 0.094, "limb": 0.85, "neck": 1.15, "jaw": 0.9},
		"cut": "puffs", "wear": "cardigan", "extra": "glasses", "eyes": "2a1a12", 
		"name": "Imani Okafor-Reyes", "short": "Imani", "age": 14, "from": "Houston",
		"style": "bottom-up", "role": "Tuner", "skills": ["shatter", "steady", "spark", "write"], "mind": "I can't picture things. I don't see the flame. I count it.",
		"line": "Slow to set, nearly free to run. Never misses.",
		"scores": {"focus": 15, "output": 12, "stamina": 13, "mass": 10, "read": 14, "rapport": 8},
		"skin": "5b3a29", "hair": "141216", "coat": "432d82", "trim": "d8d2e6", "legs": "262136",
	},
	"june": {"id": "june", "playable": true, "tall": 1.7, "manner": "eager",
		"build": {"nose": 0.75, "chin": 0.9, "cheek": 1.06, "brow": 0.7, "legs": 0.95, "shoulders": 0.18, "hips": 0.162, "waist": 0.13, "chest": 0.1, "limb": 1.0, "neck": 0.9, "head": 1.03},
		"cut": "braid", "wear": "overalls", "extra": "satchel", "eyes": "4a6a4a", "name": "June Tackett", "short": "June", "age": 14, "from": "eastern Kentucky",
		"style": "bottom-up", "role": "Fixer", "skills": ["spark", "write", "mend", "jury"], "mind": "Can't plan it. Put it in my hands and they know.", "line": "Weak alone. Unbeatable with scrap.",
		"scores": {"focus": 14, "output": 8, "stamina": 15, "mass": 12, "read": 10, "rapport": 13},
		"skin": "d9a98a", "hair": "8a4b2a", "coat": "125c48", "trim": "d9a23a", "legs": "2a2636"},
	"bo": {"id": "bo", "playable": false, "tall": 1.52, "manner": "slouch",
		"build": {"nose": 0.8, "chin": 0.7, "cheek": 1.1, "brow": 0.8, "legs": 0.9, "shoulders": 0.162, "hips": 0.168, "waist": 0.166, "belly": 0.03, "chest": 0.11, "limb": 0.95, "neck": 0.8, "head": 1.06, "jaw": 1.1},
		"cut": "flop", "wear": "sweater", "pattern": "stripes", "extra": "pack", "eyes": "3a2a1e", "name": "Bo Lindqvist-Tran", "short": "Bo", "age": 13, "from": "Minneapolis",
		"style": "top-down", "role": "Talker", "skills": ["push", "write", "mend", "reword"], "mind": "My head never shuts up. Might as well put it to work.", "line": "Can talk a door into opening.",
		"scores": {"focus": 12, "output": 13, "stamina": 8, "mass": 10, "read": 14, "rapport": 15},
		"skin": "d2a47c", "hair": "2a2420", "coat": "7d2746", "trim": "d39a30", "legs": "25212f"},
	"tamsin": {"id": "tamsin", "playable": false, "tall": 1.76, "manner": "steady",
		"build": {"nose": 1.2, "chin": 1.0, "cheek": 1.08, "brow": 1.0, "legs": 1.0, "shoulders": 0.226, "hips": 0.19, "waist": 0.186, "belly": 0.025, "chest": 0.13, "limb": 1.25, "neck": 0.9, "head": 0.98, "jaw": 1.1},
		"cut": "tail", "wear": "coat", "extra": "scarf", "eyes": "2e1c12", "name": "Tamsin Albright-Osei", "short": "Tamsin", "age": 14, "from": "Leeds",
		"style": "pattern", "role": "Mapper", "skills": ["pull", "ward", "trace", "rime"], "mind": "Warm hums. Cold rings. I thought everyone heard that.", "line": "Sees where the heat wants to go.",
		"scores": {"focus": 13, "output": 8, "stamina": 12, "mass": 15, "read": 14, "rapport": 10},
		"skin": "6b4430", "hair": "1a1618", "coat": "1f4390", "trim": "2bbfa6", "legs": "201c2a"},
	"jonah": {"id": "jonah", "playable": false, "tall": 1.71, "manner": "stiff",
		"build": {"nose": 1.25, "chin": 1.2, "cheek": 0.95, "brow": 1.2, "legs": 1.08, "shoulders": 0.17, "hips": 0.136, "waist": 0.116, "chest": 0.09, "limb": 0.8, "neck": 1.35, "head": 0.97, "jaw": 0.85},
		"cut": "part", "wear": "blazer", "extra": "", "eyes": "2a2018", "name": "Jonah Seo-Wren", "short": "Jonah", "age": 14, "from": "here",
		"style": "bottom-up", "role": "Architect", "skills": ["pull", "ward", "anchor"], "mind": "I can keep a thing running in the back of my head and still talk to you. Badly.", "line": "Leaves a routine running and walks away.",
		"scores": {"focus": 15, "output": 13, "stamina": 14, "mass": 10, "read": 12, "rapport": 8},
		"skin": "e0b896", "hair": "18161a", "coat": "242038", "trim": "7b4fe0", "legs": "1c1926"},
	"vik": {"id": "vik", "playable": false, "tall": 1.8, "manner": "swagger",
		"build": {"nose": 1.3, "chin": 1.5, "cheek": 1.0, "brow": 1.8, "legs": 1.03, "shoulders": 0.236, "hips": 0.15, "waist": 0.136, "chest": 0.118, "limb": 1.15, "jaw": 1.15, "head": 1.02},
		"cut": "tall", "wear": "varsity", "bottom": "shorts", "extra": "wraps", "eyes": "4a6a8a", "name": "Viktor Sokolov-Hale", "short": "Vik", "age": 15, "from": "Connecticut",
		"style": "top-down", "role": "Breaker", "skills": ["push", "shatter", "lean"], "mind": "There's no voice in my head saying wait. I've checked.", "line": "Biggest burst in the pod. Aim optional.",
		"scores": {"focus": 8, "output": 15, "stamina": 12, "mass": 14, "read": 10, "rapport": 13},
		"skin": "e6c2a8", "hair": "c9b27a", "coat": "8c2448", "trim": "17141f", "legs": "262231"},
	"lali": {"id": "lali", "playable": false, "tall": 1.55, "manner": "light",
		"build": {"nose": 0.95, "chin": 0.85, "cheek": 1.05, "brow": 0.5, "legs": 1.02, "shoulders": 0.15, "hips": 0.15, "waist": 0.106, "chest": 0.086, "limb": 0.78, "neck": 1.1, "head": 1.04, "jaw": 0.85},
		"cut": "long", "wear": "cropped", "bottom": "skirt", "pattern": "check", "extra": "bangles", "eyes": "5a3a1e", "name": "Laleh Rahimi", "short": "Lali", "age": 14, "from": "Los Angeles",
		"style": "top-down", "role": "Finesse", "skills": ["hush", "mend", "glaze"], "mind": "I can see a thing so clearly it's rude when it isn't there.", "line": "Bends light off a surface. Bends a room the same way.",
		"scores": {"focus": 14, "output": 13, "stamina": 10, "mass": 8, "read": 12, "rapport": 15},
		"skin": "c99a72", "hair": "2a1c18", "coat": "b9832a", "trim": "d8d2e6", "legs": "231f2d"},
}


static func everyone() -> Array:
	var out := []
	for id in ORDER:
		out.append(ALL[id])
	return out
