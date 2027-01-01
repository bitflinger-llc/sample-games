extends RefCounted
## The climbs of Teeter Tor, in order. Each is a Dictionary:
##   id, name, chapter, about   what the climb's card says
##   par      seconds for the quick medal
##   hour     the sky's hour
##   start    [x, y] where the climber stands
##   beacon   [x, y] the pad to stand on at the end
##   parts    the rock, crates, planks and the rest: see world.gd

const ABOUT := "A floppy climber, a crate to shove, planks that tip, logs that roll. Climb the tor one short climb at a time to the beacon at the top. Each climb has two medals: quick and clean."
const FINALE := "The summit beacon is lit. That's the whole tor: every climb stays open to play again for medals."


## The first climb from Teeter Tor 1, laid out the same: a crate to shove up
## to a ledge, loose planks over a gap and boxes by the beacon.
static func classic(planks: int) -> Dictionary:
	var parts: Array = [
		["rock", -3, -1, 12, 1],
		["rock", 9, -1, 8, 2.7],
		["rock", 21, -1, 10, 2.7],
		["crate", 4.5, 0],
		["flag", 11, 1.7],
		["stack", 24.8, 1.7, 2, 3],
	]
	for i in clampi(planks, 1, 4):
		parts.append(["plank", 19, 1.7 + i * 0.2, 5.4])
	return {"id": "classic", "name": "The first climb, as it was", "about": "Get to the beacon. The ledge is too high to hop: shove the crate.", "par": 25.0, "hour": 14.0, "start": [0, 0], "beacon": [29.5, 1.7], "parts": parts}


static func all() -> Array:
	return [
		# --- The lower slopes: crates, steps and planks ---------------------
		{"id": "first-steps", "chapter": "The lower slopes", "name": "First steps", "par": 20.0, "hour": 16.5,
			"about": "Walk, hop up the steps and over the gaps to the beacon. A fall puts you back at the last flag.",
			"start": [0, 0], "beacon": [33, 2.4],
			"parts": [
				["ground", -4, 6, 0], ["ground", 6, 9, 0.7], ["ground", 9, 13, 1.4],
				["flag", 11, 1.4], ["ground", 15, 21, 1.4], ["ground", 21, 24, 2.4],
				["ground", 26.2, 36, 2.4],
				["note", 1, "Hop up the steps."], ["note", 11.5, "Hop the gap. A run-up helps."],
			]},
		{"id": "crate", "chapter": "The lower slopes", "name": "The crate", "par": 25.0, "hour": 16.8,
			"about": "The ledge is too high to hop. Shove the crate against it and climb up.",
			"start": [0, 0], "beacon": [27, 3.6],
			"parts": [
				["ground", -4, 10, 0], ["crate", 4, 0], ["ground", 10, 17, 1.8],
				["flag", 11.6, 1.8], ["crate", 14.5, 1.8], ["ground", 17, 30, 3.6],
				["note", 2, "Walk into the crate to shove it."],
			]},
		{"id": "planks", "chapter": "The lower slopes", "name": "Loose planks", "par": 30.0, "hour": 17.0,
			"about": "Planks rest where they're put, and tip when you walk out past what holds them. Weigh the back end down first.",
			"start": [0, 0], "beacon": [28, 0],
			"parts": [
				["ground", -4, 6, 0], ["plank", 8, 0, 5], ["ground", 10, 13, 0],
				["flag", 10.8, 0], ["heavy", 12.2, 0], ["ground", 13, 17, -0.2],
				["seesaw", 17, -0.22, 7, 0, 30, -0.5], ["ground", 22.6, 31, 0],
				["note", 11, "That plank sticks out over the drop. Shove the red block onto its back end, then cross."],
			]},
		{"id": "step-by-step", "chapter": "The lower slopes", "name": "Step by step", "par": 35.0, "hour": 17.2,
			"about": "Crates fall as well as slide. Shove one off the shelf, then use it below.",
			"start": [0, 2], "beacon": [33, 3.6],
			"parts": [
				["ground", -4, 8, 2], ["crate", 5, 2], ["ground", 8, 16, 0],
				["ground", 16, 26, 1.8], ["flag", 17.6, 1.8], ["crate", 22, 1.8],
				["ground", 26, 36, 3.6],
				["note", 3, "Shove the crate off the edge first."],
			]},
		# --- Seesaw ridge: boards that turn, and weights to hold them ------
		{"id": "seesaw", "chapter": "Seesaw ridge", "name": "Seesaw", "par": 25.0, "hour": 18.0,
			"about": "A board on a pin tips towards whoever's heavier. Drop the red block on the low end, and the high end stays up for you.",
			"start": [0, 1.3], "beacon": [23, 3.2],
			"parts": [
				["ground", -4, 7, 1.3], ["heavy", 5.8, 1.3], ["ground", 7, 14, 0],
				["seesaw", 10.5, 1.2, 7, 20, 21, 0.0, true], ["ground", 14.6, 26, 3.2],
				["note", 2, "Shove the red block off the shelf onto the board."],
			]},
		{"id": "teeter-bridge", "chapter": "Seesaw ridge", "name": "Teeter bridge", "par": 30.0, "hour": 18.2,
			"about": "Boards over a drop. Each dips under you as you cross its pin. The last one needs a weight on its near end.",
			"start": [0, 2], "beacon": [34, 3.1],
			"parts": [
				["ground", -4, 4, 2], ["seesaw", 7.5, 2, 6, 0, 14], ["seesaw", 14, 2, 6, 0, 14],
				["ground", 17.5, 21.5, 2], ["flag", 18.4, 2], ["heavy", 20.6, 2],
				["seesaw", 25.5, 1.78, 8, 0, 12], ["ground", 29.8, 37, 3.1],
				["note", 19, "Shove the red block onto the last board before you cross it."],
			]},
		{"id": "logs", "chapter": "Seesaw ridge", "name": "Logs", "par": 35.0, "hour": 18.4,
			"about": "Logs roll. Roll one into the slot to stand on, then hop the drop. A deep slot takes two.",
			"start": [0, 0], "beacon": [31, 0],
			"parts": [
				["ground", -4, 8, 0], ["log", 4, 0, 0.5], ["ground", 8, 9.1, -1.0],
				["ground", 9.1, 9.3, 0], ["ground", 12.4, 20, 0], ["flag", 13.4, 0],
				["log", 16, 0, 0.5], ["log", 18, 0, 0.5], ["ground", 20, 21.1, -2.0],
				["ground", 21.1, 21.3, 0], ["ground", 24.5, 34, 0],
				["note", 2, "Roll the log into the slot."],
				["note", 14, "This slot is deeper. If you drop in, go back to the flag: R, or the flag button."],
			]},
		{"id": "bring-the-weight", "chapter": "Seesaw ridge", "name": "Bring the weight", "par": 40.0, "hour": 18.6,
			"about": "The weight you'll need is back at the start. Shove it all the way, over the bridge, onto the board.",
			"start": [0, 0], "beacon": [38, 1.0],
			"parts": [
				["ground", -4, 9.5, 0], ["heavy", 3, 0], ["ground", 9.5, 10, -0.18],
				["plank", 12, -0.18, 5, 2.0], ["ground", 14, 14.5, -0.18], ["ground", 14.5, 24, 0],
				["flag", 16, 0], ["ground", 24, 32.3, -1.3], ["seesaw", 28, -0.22, 8, 0, 12], ["ground", 32.3, 41, 1.0],
				["note", 1, "Bring the red block along."],
			]},
		# --- The windy shelf: gusts, swinging weights, ice and lifts -------
		{"id": "gusts", "chapter": "The windy shelf", "name": "Gusts", "par": 35.0, "hour": 19.3,
			"about": "The wind comes in gusts. Cross the gap in a lull. Further on, a wind blows straight up: hop into it.",
			"start": [0, 0], "beacon": [45, 4.0],
			"parts": [
				["ground", -4, 11, 0], ["ground", 13.4, 30, 0],
				["wind", 6, 0, 14, 4, -20, 0, 1.5, 3.0],
				["flag", 21, 0], ["ground", 30, 38, 0],
				["wind", 33.5, 0, 3, 7, 0, 17], ["ground", 37, 48, 4.0],
				["note", 4, "Wait for the gust to drop, then hop the gap."],
				["note", 31, "Hop into the updraft and steer onto the ledge."],
			]},
		{"id": "swings", "chapter": "The windy shelf", "name": "Swinging weights", "par": 30.0, "hour": 19.5,
			"about": "Heavy weights swing across the path. Watch them, then go.",
			"start": [0, 0], "beacon": [37, 3.0],
			"parts": [
				["ground", -4, 10, 0], ["ground", 11.5, 16, 0], ["ground", 17.5, 22, 0],
				["pendulum", 10.75, 5.5, 4.6, 55, 2.6, 0.0], ["pendulum", 16.75, 5.5, 4.6, 55, 2.6, 1.6],
				["flag", 20, 0], ["ground", 22, 26, 1.0], ["ground", 26, 30, 2.0], ["ground", 30, 40, 3.0],
				["pendulum", 26, 7.5, 4.6, 55, 2.2, 0.5], ["pendulum", 30.5, 8.5, 4.6, 55, 2.2, 2.2],
				["note", 2, "A swinging weight knocks you flying. Wait for it to pass."],
			]},
		{"id": "ice", "chapter": "The windy shelf", "name": "Ice shelf", "par": 30.0, "hour": 19.7,
			"about": "Ice hardly holds your feet, or anything else. A crate shoved on ice slides until something stops it.",
			"start": [0, 0], "beacon": [36, 1.8],
			"parts": [
				["ground", -4, 3, 0], ["ice", 3, -40, 11, 40], ["crate", 6, 0], ["ground", 14, 20, 1.8],
				["flag", 15.5, 1.8], ["ice", 20, -38.2, 4, 40], ["ice", 26.5, -38.2, 3.5, 40],
				["ground", 32.5, 40, 1.8],
				["note", 4, "One shove and the crate slides on its own."],
				["note", 16, "Start slowing down early. Ice runs out at the edge."],
			]},
		{"id": "lifts", "chapter": "The windy shelf", "name": "Lifts", "par": 30.0, "hour": 19.9,
			"about": "Platforms rise and sink on their own. Step on at the bottom, off at the top, and hop from one to the next.",
			"start": [0, 0], "beacon": [31, 3.0],
			"parts": [
				["ground", -4, 6, 0], ["lift", 6, 0, 2, 3.0, 5.0, 0.0], ["ground", 8, 16, 3.0],
				["flag", 9.5, 3.0], ["lift", 17.5, 1.5, 2, 2.5, 4.0, 0.0], ["lift", 21.5, 1.5, 2, 2.5, 4.0, 3.14],
				["ground", 25, 34, 3.0],
				["note", 1, "Wait for the lift to come down, then step on."],
			]},
		# --- Tumbling stacks: boxes that fall, towers that lean ------------
		{"id": "box-steps", "chapter": "Tumbling stacks", "name": "Box steps", "par": 30.0, "hour": 20.5,
			"about": "Light boxes make steps if you're gentle, and tumble if you're not. A stack in the way can go over the edge.",
			"start": [0, 0], "beacon": [33, 2.1],
			"parts": [
				["ground", -4, 10, 0], ["box", 8.6, 0], ["box", 9.35, 0], ["box", 9.35, 0.7],
				["ground", 10, 24, 2.1], ["flag", 11.5, 2.1], ["stack", 18, 2.1, 1, 4],
				["ground", 24, 25.5, 2.1], ["ground", 27.5, 36, 2.1],
				["note", 2, "Hop up the boxes gently."], ["note", 13, "Shove the stack off the far edge, or hop the gap past it."],
			]},
		{"id": "wobble-tower", "chapter": "Tumbling stacks", "name": "Wobble tower", "par": 30.0, "hour": 20.7,
			"about": "Crates stacked like stairs lean as you climb. Be quick, before they go.",
			"start": [0, 0], "beacon": [24, 2.7],
			"parts": [
				["ground", -4, 14, 0], ["crate", 10.6, 0], ["crate", 12.2, 0], ["crate", 12.4, 0.9],
				["ground", 14, 28, 2.7],
				["note", 2, "Up the crates, quickly."],
			]},
		{"id": "seesaw-stairs", "chapter": "Tumbling stacks", "name": "Seesaw stairs", "par": 30.0, "hour": 20.9,
			"about": "Boards tip down once you pass their pins. Ride each one down, then hop up to the next.",
			"start": [0, 0], "beacon": [23, 2.0],
			"parts": [
				["ground", -4, 4, 0], ["seesaw", 7, 0.9, 6, 15, 16], ["seesaw", 13, 1.6, 6, 15, 16],
				["ground", 16.2, 26, 2.0],
				["note", 1, "Walk up the board. It tips as you pass the pin: ride it down, then hop to the next."],
			]},
		{"id": "long-shove", "chapter": "Tumbling stacks", "name": "The long shove", "par": 45.0, "hour": 21.1,
			"about": "One crate, a long way to take it: over the bridge and into the slot, so you can cross the drop.",
			"start": [0, 0], "beacon": [45, 1.8],
			"parts": [
				["ground", -4, 8, 0], ["crate", 3, 0], ["ground", 8, 8.5, -0.18], ["plank", 10.5, -0.18, 5, 2.0],
				["ground", 12.5, 13, -0.18], ["ground", 13, 26, 0], ["flag", 15.5, 0],
				["ground", 26, 27.4, -0.9], ["ground", 27.4, 27.6, 0], ["ground", 30.5, 40, 0],
				["crate", 34, 0], ["ground", 40, 48, 1.8],
				["note", 1, "Take the crate all the way to the slot past the flag."],
			]},
		# --- The summit: everything at once, at night -----------------------
		{"id": "chimney", "chapter": "The summit", "name": "Updraft chimney", "par": 35.0, "hour": 22.6,
			"about": "Updrafts carry you up between the rocks. Stand in one and let it lift you, then steer off at the top. Side gusts come and go.",
			"start": [0, 0], "beacon": [24, 9.0],
			"parts": [
				["ground", -4, 6, 0], ["wind", 6, 0, 3, 5.6, 0, 17], ["wind", 6, 1.5, 3, 2.5, -16, 0, 1.4, 1.6],
				["ground", 9, 14, 4.5], ["flag", 10, 4.5], ["wind", 14, 4.5, 3, 6, 0, 17],
				["ground", 17, 28, 9.0],
				["note", 1, "Step into the updraft when the side gust drops, and wait for it to lift you."],
				["note", 11, "Let the next one carry you right up before you steer."],
			]},
		{"id": "pendulum-bridge", "chapter": "The summit", "name": "Pendulum bridge", "par": 35.0, "hour": 22.8,
			"about": "Tipping boards over the drop, with weights swinging across them.",
			"start": [0, 2], "beacon": [33, 2.0],
			"parts": [
				["ground", -4, 4, 2], ["seesaw", 7.5, 2, 6, 0, 12], ["pendulum", 8.5, 7.6, 4.6, 50, 2.4, 0.0],
				["ground", 11, 14.45, 2], ["flag", 12.4, 2], ["seesaw", 17.5, 2, 6, 0, 12],
				["pendulum", 17.5, 7.6, 4.6, 50, 2.0, 1.5], ["seesaw", 24, 2, 6, 0, 12],
				["ground", 27.5, 36, 2],
				["note", 1, "Cross when the weight has swung past."],
			]},
		{"id": "crate-lift", "chapter": "The summit", "name": "Crate on a lift", "par": 40.0, "hour": 23.0,
			"about": "The wall at the top needs a crate, and the crate is down here. Ride the lift up together.",
			"start": [0, 0], "beacon": [33, 5.0],
			"parts": [
				["ground", -4, 8, 0], ["crate", 4, 0], ["lift", 8, 0, 3, 3.2, 7.0, 0.0],
				["ground", 11, 20, 3.2], ["flag", 12.4, 3.2], ["ground", 20, 36, 5.0],
				["note", 1, "Shove the crate onto the lift when it's down, and get on with it."],
			]},
		{"id": "summit", "chapter": "The summit", "name": "The summit", "par": 90.0, "hour": 23.3,
			"about": "The last climb: a bit of everything, four flags, and the summit beacon.",
			"start": [0, 0], "beacon": [88, 7.6],
			"parts": [
				["ground", -4, 10, 0], ["crate", 5, 0], ["ground", 10, 18, 1.8], ["flag", 11.6, 1.8],
				["heavy", 16.6, 1.8], ["seesaw", 21.5, 1.58, 7, 0, 12], ["ground", 25.3, 33, 2.8],
				["flag", 26.6, 2.8], ["ground", 33, 44, 2.8], ["wind", 35, 2.8, 8, 4, -24, 0, 1.5, 1.8],
				["ground", 46.4, 52, 2.8], ["flag", 48, 2.8],
				["pendulum", 53.5, 8.3, 4.6, 55, 2.4, 0.0], ["ground", 52, 59, 2.8],
				["lift", 59, 2.8, 2, 2.6, 5.0, 0.0], ["ground", 61, 68, 5.4], ["flag", 62.4, 5.4],
				["wind", 68, 5.4, 3, 5, 0, 17], ["ground", 71, 92, 7.6],
				["note", 1, "The crate first."], ["note", 27, "Cross in a lull."], ["note", 63, "Up the updraft to the beacon."],
			]},
	]
