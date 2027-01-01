extends RefCounted
## Everything after the first day, in order: the rest of the school year, as
## a list of beats. A beat is one place, who is in it, what they say and
## what comes after it. layer.gd plays them and knows none of them by name.
##
## A beat:
##   room     where it happens (a zone)
##   chapter  one of CHAPTERS
##   task     its line on the Planner; `door` is what its door says
##   after    the beats that come first
##   then     the beat that follows straight on. Without one it is back to
##            the grounds.
##   who      who can be played there, first one first
##   load     what each of them has in their two slots on first arriving
##   reload   the same, by the step that has just been done
##   learn    routines taught on arriving
##   intro, outro           what is said on arriving and on leaving
##   steps    what is said as each step is done: words for a toast, or lines
##   sat      what is said at each spot that is for talking
##   orders   what is asked when an order is Reworded: {lines, right, wrong}
##   people   who is standing there: [{as, at, yaw}]
##   note     what goes in the Notes at the end of it
##
## A line is words on their own, [who, words], or a question: {who, text,
## choices, then}. Answers are remembered as `beat:spot:n`.

const CHAPTERS := {
	"mastery": {"name": "Mastering Kinesis", "day": "November", "season": "autumn"},
	"search": {"name": "What the school is for", "day": "December", "season": "winter"},
	"storm": {"name": "The ice storm", "day": "January 14", "season": "winter"},
	"spring": {"name": "Evidence", "day": "April", "season": "spring"},
	"clock": {"name": "Keep everyone safe", "day": "June 14", "season": "summer"},
	"after": {"name": "Summer", "day": "June 26", "season": "summer"},
}

const TINTS := {"Usher": Color("12a87e"), "Gardener": Color("12a87e"), "Porter": Color("12a87e"), "Coach Tuala": Color("2e8a7a"), "Dr. Ferrant": Color("b9832a"), "Mr. Hollis": Color("a5452f"), "Calder Wren": Color("7b4fe0"),
	"Abe Falk": Color("c9772b"), "Ms. Pruitt": Color("6f8a3a"), "Nurse Brandt": Color("5a8ab0"), "Dean Sholl": Color("8c2448"), "Ade": Color("c9772b"), "Dex": Color("3f8a52"), "Odette": Color("8a5ab0"), "Steward": Color("c9a227"), "The chair": Color("8a8790"), "Mrs. Ashby": Color("a88a6a")}

const PEOPLE := {
	"coach": {"tall": 1.74, "skin": "8a6248", "hair": "2a2422", "coat": "2e4a44", "trim": "d8d2e6", "legs": "26242e", "cut": "bun", "wear": "jacket", "manner": "steady"},
	"ferrant": {"tall": 1.63, "skin": "c9a184", "hair": "b8b4ae", "coat": "5a3d1e", "trim": "d8d2e6", "legs": "2a2630", "cut": "bun", "wear": "cardigan", "manner": "precise"},
	"hollis": {"tall": 1.7, "skin": "cf9f82", "hair": "8f8a84", "coat": "3f4f5c", "trim": "a5452f", "legs": "3a4854", "cut": "bald", "wear": "jacket", "manner": "steady"},
	"wren": {"tall": 1.88, "skin": "dcb692", "hair": "8a8790", "coat": "2b2836", "trim": "7b4fe0", "legs": "1f1d27", "cut": "part", "wear": "coat", "manner": "steady"},
	"abe": {"tall": 1.82, "skin": "b98a66", "hair": "5a5148", "coat": "55604a", "trim": "c9772b", "legs": "2b2b33"},
	"pruitt": {"tall": 1.6, "skin": "a87a5a", "hair": "8a8790", "coat": "6f8a3a", "trim": "d8d2c4", "legs": "3a3428", "cut": "bob", "wear": "cardigan", "manner": "steady"},
	"brandt": {"tall": 1.72, "skin": "d8b090", "hair": "6a4a34", "coat": "5a8ab0", "trim": "e4dcc6", "legs": "2a3440", "cut": "tail", "wear": "cardigan", "manner": "steady"},
	"sholl": {"tall": 1.7, "skin": "c9a184", "hair": "4a4448", "coat": "6a2440", "trim": "d8d2e6", "legs": "22212b", "cut": "bob", "wear": "blazer", "manner": "stiff"},
	"ade": {"tall": 1.78, "skin": "5e3d2b", "hair": "17141a", "coat": "d8d2c4", "trim": "5a3f7a", "legs": "26242e", "cut": "crop", "wear": "overalls", "manner": "steady"},
	"dex": {"tall": 1.74, "skin": "c8a07a", "hair": "3a2a20", "coat": "2d5a3a", "trim": "d8d2e6", "legs": "22212b", "cut": "fringe", "wear": "varsity", "manner": "swagger"},
}

## The order things are listed in. What can be done when is up to `after`.
const ORDER := ["greenhouse", "trials", "lab", "library", "cellars", "chapel", "stove", "lawn", "infirmary", "tunnels", "machinehall",
	"gallery", "office", "board", "culvert", "greathall", "terrace", "fogyard", "belltower", "clockroom", "morning"]

const BEATS := {
	# ------------------------------------------------ 2: Mastering Kinesis
	"greenhouse": {
		"room": "greenhouse", "chapter": "mastery", "after": [], "task": "Find out why the glasshouse is locked", "door": "The glasshouse",
		"who": ["june", "tamsin", "bo"], "load": {"june": ["excite", "jury"], "tamsin": ["trace", "pull"], "bo": ["push", "reword"]}, "learn": ["jury", "trace", "reword"],
		"people": [{"as": "pruitt", "at": Vector3(-24.4, 0, 2.6), "yaw": 1.2}],
		"intro": [
			"It's November. The glasshouse on the hill is the warmest place in the school, and as of this morning nobody can leave it.",
			["Ms. Pruitt", "I told the gardener the orange trees had to live through the frost. Whatever it takes, I said. It's a figure of speech."],
			["Bo", "And it took it."],
			["Ms. Pruitt", "It has sealed the vents, pulled the fuses so nobody could unseal them, and asked me very kindly not to open the door."],
			["Tamsin", "It's too warm in here. I can hear it stacking up under the ridge, like a kettle that's been told to hold its breath."],
			["June", "Four fuses out. I've got copper wire and a dollar ninety's worth of nerve. Let me at it."],
		],
		"steps": {
			"fuses": [["June", "It isn't pretty. It'll carry, though. You could hang a coat on that."], ["Tamsin", "Good. Now the vents, and not just any order. Listen where it wants to go first."]],
			"vents": [["Tamsin", "There. Nine and ten let it up, two and three let the cold in after. Hear it breathe out?"], ["Bo", "One left. He's in front of the door with his arms out. I think this one's mine."]],
		},
		"orders": {"greenhouse": {"lines": [
				["Gardener", "I'm sorry. I was asked to keep the trees alive, whatever it takes. Opening this door takes something. So I can't."],
				{"who": "Bo", "text": "Okay. You're doing a good job, by the way. Can I ask about the instruction?", "choices": ["Keep the trees alive, by keeping it warm enough, until the people need the door.", "Just open the door.", "The trees will be fine. Probably."], "then": [
					[["Gardener", "What to do, what it's for, and where it stops. That is a much better instruction. I'd have liked it this morning."], ["Gardener", "I'll be under the oldest tree, if anyone wants me. The door is open."]],
					[["Gardener", "That is a different instruction, from someone who didn't give me the first one. I'm not able to weigh them."]],
					[["Gardener", "Probably is not whatever it takes."]],
				]}], "right": 0, "wrong": "It wants to know what to do, what it's for, and where it stops."}},
		"outro": [
			["Ms. Pruitt", "Well. The oranges are alive, and so am I. I'll be more careful what I say to it."],
			["June", "It wasn't being mean. It did the thing it was told, all the way to the end."],
			["Bo", "That's sort of what's worrying me."],
		],
		"note": "The glasshouse: an Usher was told 'whatever it takes', and took it. An instruction needs what to do, what it's for, and where it stops.",
	},
	"trials": {
		"room": "trials", "chapter": "mastery", "after": ["greenhouse"], "task": "Run the Winter Trials", "door": "The Winter Trials",
		"who": ["vik", "teo", "imani"], "load": {"vik": ["push", "shatter"], "teo": ["ward", "pull"], "imani": ["draw", "shatter"]}, "learn": ["ward"],
		"reload": {"glass": {"imani": ["excite", "spark"]}},
		"people": [{"as": "coach", "at": Vector3(-27.2, 0, -3.4), "yaw": 2.2}, {"as": "dex", "at": Vector3(-26.6, 0, 3.6), "yaw": 0.9}],
		"intro": [
			"WINTER TRIALS, says the board. Six pods have run it. Pod 5 has the best time, and has mentioned it.",
			["Coach Tuala", "Four things. Get down the lane. Three crates, three plates. Four panes. Two droids. Swap as you like: that's what a pod's for."],
			["Coach Tuala", "New one for you today. Ward. It takes one knock for you and then it's gone, so don't get fond of it."],
			["Vik", "I can do the whole crate part in one go. I've been practising a thing. I call it the kick."],
			{"who": "Coach Tuala", "text": "I've seen the kick. It's big and it's fast and then you're no use to anybody. Your call, Hale.", "choices": ["Vik: \"Kick. Obviously.\"", "Vik: \"...Fine. Clean.\""], "then": [
				[["Coach Tuala", "Then you'll run hot from the first bay. Clean runs last. Bursts don't."]],
				[["Coach Tuala", "Huh. Write down the date, somebody."]]]},
		],
		"steps": {
			"lane": "Coach: \"Good feet. Crates. Every plate wants one.\"",
			"plates": [["Vik", "Three for three! Did you see the last one? Tell me somebody saw the last one."], ["Imani", "Glass is mine. Cold first, all the way through, and then once."]],
			"glass": "Coach: \"That's the tidiest four panes I've had this year. Droids.\"",
			"droids": [["Coach Tuala", "Time. ...That'll do. That'll do very nicely."]],
		},
		"outro": [
			"The board says second. Pod 5's Odette shakes everyone's hand, and means it, which is somehow worse.",
			["Vik", "Second! Not bad for a boathouse. Even Jonah can go eat lunch with his servers and tell them we-"],
			"It was a joke. It's about half a second before Vik sees Jonah's face, and by then Jonah is walking.",
			["Bo", "He'll go to the server room. He always goes to the server room. ...Vik. Give me a minute, then come and say it properly."],
		],
		"note": "Winter Trials: second. Coach says clean runs last and bursts don't. Jonah left before the photo.",
	},
	"lab": {
		"room": "lab", "chapter": "mastery", "after": ["trials"], "task": "Run the cascade in Lab 3", "door": "Lab 3",
		"who": ["imani", "june", "bo"], "load": {"imani": ["excite", "draw"], "june": ["write", "jury"], "bo": ["reword", "excite"]}, "learn": ["write"],
		"intro": [
			"Lab 3, after supper. Eight glass vessels in a row, each one feeding the next. Dr. Ferrant calls it the cascade. Nobody's year has ever got past stage four.",
			["Imani", "It isn't hard. It's eight ordinary things, in order, without stopping. I've wanted to do it since the open day."],
			["June", "Door says we need supervising."],
			["Bo", "The door says that. Let's find out what it means by it."],
		],
		"orders": {"lab": {"lines": [
				["Usher", "Good evening. This laboratory is open to supervised students. I can see three students and no supervisor. I'm sorry."],
				{"who": "Bo", "text": "What's the supervising for?", "choices": ["So somebody's watching who'd stop us if it went wrong. You could do that.", "We're very mature.", "Dr. Ferrant said it was fine."], "then": [
					[["Usher", "I could. I would be watching, and I would stop you. I believe that is the whole of it. Come in. Please don't make me stop you."]],
					[["Usher", "I don't have a reading for that."]],
					[["Usher", "I can ask her. She's asleep. Shall I wake her?"], ["Bo", "...No. No, let's not do that."]],
				]}], "right": 0, "wrong": "Tell it what a supervisor is for."}},
		"steps": {
			"order": "June can Write to the panels. Imani sets the cascade.",
			"panel": [["June", "On, off, off, on, on, off, on, off. It wants to be talked to like that all day, poor thing."]],
			"rolling": [["Imani", "That one was changing every two seconds. You just waited for it."], ["June", "I got brothers. You learn to wait for the gap."]],
			"neat": [["Imani", "Four. Bead in the brass, every one. I'm not even- June? What's wrong with the leads?"], ["June", "There aren't any. Somebody robbed five through eight for parts. Hold my wire."]],
			"leads": [["June", "It's ugly."], ["Imani", "It's the ugliest thing I've ever seen."], ["June", "It'll run."]],
		},
		"outro": [
			"Eight vessels, all lit, half of them held together with fence wire. It hums. Nobody says anything for a while.",
			["Imani", "I'd have stopped at four. I'd have said it couldn't be done properly, and gone to bed."],
			["June", "I couldn't have done one through four with all day and a ladder."],
			["Usher", "I'm glad I didn't have to stop you. May I ask what it's for?"],
			["Imani", "...It isn't for anything. It just works."],
		],
		"note": "The cascade ran. One to four are mine, five to eight are June's and look like it. I've decided to leave them.",
	},

	# ------------------------------------------- 3: What the school is for
	"library": {
		"room": "library", "chapter": "search", "after": ["lab"], "task": "Find what's behind the coldest aisle in the library", "door": "The library",
		"who": ["teo", "tamsin", "lali"], "load": {"teo": ["hush", "excite"], "tamsin": ["trace", "excite"], "lali": ["hush", "excite"]}, "learn": ["hush"],
		"intro": [
			"Second floor, east. The library's Usher was told once to keep the room silent, and has had a good long think about what counts.",
			["Teo", "I count doors. You know that. This floor's eleven yards shorter inside than it is outside."],
			["Tamsin", "And the last aisle rings. Cold's coming off that wall like it's got a window behind it."],
			["Lali", "So we're going to walk across a room full of creaky boards, past a machine whose whole job is noticing. Okay. I'm in socks."],
			["Teo", "Hush. Coach mentioned it, I did the rest. Make everything about you as quiet as the wall, and go while it lasts."],
		],
		"steps": {
			"quiet": [["Tamsin", "Right. Eyes shut, everyone. Let me listen for it."]],
			"trace": [["Tamsin", "There. Behind the last shelf. There's a catch, and it's rusted solid."], ["Teo", "Then warm it. Slow. Somebody hid that so it'd open again."]],
			"catch": "The whole shelf comes forward an inch, and then a foot. There's a stair.",
		},
		"sat": {"map": [
			"An office, under eighty years of dust. A bell with a paper label: 1. A chair that's been sat in. And on the desk, a plan of the school with every wall drawn in.",
			["Tamsin", "That isn't heating. Look where the pipes go. Nobody heats a school in a ring like that."],
			["Lali", "It's a model. My mum does sets. You build it small, to see if the big one will stand up."],
			"Teo gets out his own map. He's been drawing it since September: every way in and out, numbered. In the corner there's a small box, with nothing in it.",
			{"who": "Lali", "text": "What goes in the box?", "choices": ["Teo: \"Nothing. It's a box.\"", "Teo: \"The one I haven't found.\""], "then": [
				[["Tamsin", "It's a very careful nothing."]],
				[["Tamsin", "You'll tell us when you find it, then."], ["Teo", "...Maybe."]]]},
		]},
		"outro": [["Teo", "Twelve ways in and out, and whoever drew that plan knew all of them. I want to see where the pipes start."]],
		"note": "Behind the library: the old headmaster's office, and a plan of the school with the pipes drawn as a ring. It isn't a heating plan.",
	},
	"cellars": {
		"room": "cellars", "chapter": "search", "after": ["lab"], "task": "Follow the pipes down to the coal cellar", "door": "The coal cellar",
		"who": ["vik", "jonah", "june"], "load": {"vik": ["push", "lean"], "jonah": ["excite", "anchor"], "june": ["excite", "draw"]}, "learn": ["lean", "anchor"],
		"intro": [
			"Number four on Teo's map is a coal chute. It comes out here, under everything, where nobody has swept since there was coal.",
			["June", "Listen to that. That's a big line, with something in it. Mr. Hollis says this side was shut off years ago."],
			["Vik", "Hey, Jonah. About lunch, that time. I'm bad at- it wasn't funny. That's all. I'm done."],
			["Jonah", "...It was slightly funny. Thank you."],
			["Vik", "Okay! Great! Who wants something moved?"],
		],
		"steps": {
			"tubs": [["June", "Now that hatch. It's on a ram and it closes by itself. You can shove it, but it'll come right back."], ["Vik", "So I don't shove it. I just lean, and keep leaning. ...Huh. That's a different thing, isn't it?"]],
			"hatch": [["Jonah", "Two warmers, a long way apart, on one line. I can start one and leave it running in the back of my head."], ["Vik", "You can do that and walk?"], ["Jonah", "I can do it and talk. Badly."]],
			"warmers": "The line shudders, and the far door lifts. The big pipe is on the left.",
		},
		"sat": {"outfall": [
			"The pipe is as wide as a car, and warm as a loaf. It's going the wrong way: not up into the school, but out, under the lawn, toward the harbour.",
			["June", "They're heating the sea. There's kids in blankets upstairs, and they're heating the sea."],
			["Jonah", "It isn't waste, to them. It has to go somewhere, so that they can measure how much there was."],
			{"who": "June", "text": "How do you know that?", "choices": ["Jonah: \"I read a lot of my father's post.\"", "Jonah: \"I'd rather tell you later. All of you.\""], "then": [
				[["June", "That's not all of an answer."], ["Jonah", "No."]],
				[["June", "All right. Later. I'm going to hold you to it, though."]]]},
		]},
		"outro": [["Vik", "So the school's got a hot pipe nobody told Hollis about. I don't like that. I like Hollis."]],
		"note": "Under the school there's a warm main as wide as a car, running out to the harbour. Jonah knows more about it than he's said.",
	},
	"chapel": {
		"room": "chapel", "chapter": "search", "after": ["lab"], "task": "Find out what the organ in the chapel is hiding", "door": "The chapel",
		"who": ["lali", "tamsin", "bo"], "load": {"lali": ["glaze", "excite"], "tamsin": ["excite", "draw"], "bo": ["excite", "draw"]}, "learn": ["glaze"],
		"intro": [
			"The chapel, after hours. Five organ pipes, and an Usher in the aisle that the students call the proctor.",
			["Bo", "It isn't looking for trouble. It's looking for names. It's got a list, and it knows everybody by their face and how warm they run."],
			["Lali", "It told me I was 'very even'. I've been thinking about that for two days. If I'm even, I could be a bit less even. On purpose."],
			["Tamsin", "You'd be somebody else."],
			["Lali", "I do that every morning before breakfast. Watch."],
		],
		"steps": {
			"proctor": [["Lali", "It said good evening to me and called me 'visitor'. That's the nicest thing anyone's called me all week."], ["Tamsin", "Now hush. The pipes are out, all five. Every one of them wants its own warmth, and they're all wrong."]],
			"pipes": "Five notes, one after another, and then all of them. The panel beside the lowest pipe swings open.",
		},
		"sat": {"stair": [
			"A stone stair, going up. A hundred and ten steps, by the number painted on the first. At the top there's a red door, and you can hear the clock.",
			["Bo", "What needs a red door in a clock tower?"],
			["Tamsin", "Every line in the school comes up through that wall. If I wanted to stop the whole place at once, it's where I'd stand."],
			["Lali", "You'd need a key. There'll be exactly one, and I know who's got it, because he touches his pocket when he's nervous."],
		]},
		"outro": [["Bo", "Locked, then. We're not breaking into a church. I've got some standards. Two."]],
		"note": "Behind the organ, 110 steps up to a red door. There's one key, and Mr. Wren carries it.",
	},

	# ------------------------------------------------------ 4: The ice storm
	"stove": {
		"room": "boathouse", "chapter": "storm", "after": ["library", "cellars", "chapel"], "task": "Get back to the boathouse before the storm does", "door": "Home, before dark", "talk": true, "then": "lawn",
		"who": ["imani", "june", "jonah", "bo", "teo", "vik", "tamsin", "lali"], "load": {},
		"intro": [
			"The fourteenth of January. The rain freezes as it lands. By four o'clock the lights in Ness go out, all at once, like somebody closing a book. The glass wing stays lit.",
			["Imani", "Sixty-one pieces of wood this morning. An Usher came at noon and took thirty-three. It left a note. 'An equal share.' It counted beds, not stoves."],
			["June", "Equal! There's eight of us in a shed! Somebody typed that into it, and I'd like to know who sits where it's warm and types."],
			["Jonah", "It isn't malicious. If you optimise for-"],
			["June", "Don't you dare say optimise to me. There's folks in that town with babies."],
			["Bo", "Okay. Stop. You're both scared, and you're both doing it at each other because the storm won't listen."],
			"Nobody says anything. The stove ticks.",
			["Teo", "The Dean's sealed the warm rooms. Six of them, assigned by alphabet. Brandt's got fourteen kids in a corridor outside the infirmary, because they aren't on the right list."],
			{"who": "Imani", "text": "Twenty-eight pieces. If we burn it all we're warm until morning. What do we do?", "choices": ["Burn half. Take the rest to whoever's in that corridor.", "Leave the fire. Go and get them a door open."], "then": [
				[["June", "That's what you'd do at home. You wouldn't even talk about it."], ["Vik", "I'll carry it. I'm good at carrying it."]],
				[["Teo", "Three hundred yards of lawn. I know a way in that isn't a door. Number four."], ["Vik", "The coal chute! I LOVE the coal chute."]]]},
			["Tamsin", "Hush going first, then. Teo and Lali in front. Everyone else low, behind me, and stay on the hum. I'll know where the warm is."],
		],
		"note": "January 14. The lights went out in Ness and not at the school. Fourteen people are in a corridor because of a list.",
	},
	"lawn": {
		"room": "lawn", "chapter": "storm", "after": ["stove"], "then": "infirmary", "task": "Cross the iced lawn to the coal chute", "door": "The iced lawn",
		"who": ["teo", "lali", "tamsin"], "load": {"teo": ["excite", "hush"], "lali": ["excite", "glaze"], "tamsin": ["excite", "ward"]},
		"intro": [
			"Three hundred yards. On a good day it's four minutes. The wind gets under everything.",
			["Tamsin", "Stone holds it. There's four benches between here and the chute, with a wall each. Warm one, get your breath, go on to the next."],
			["Lali", "And those two?"],
			"Out in the white, two porters are walking up and down, calling. They're very polite. They'd like everyone to come back inside, please, to their assigned rooms.",
			["Teo", "They look for warm. So don't be the warmest thing out here."],
		],
		"steps": {
			"stop1": "One. Breathe. The porter ahead walks to whatever's warmest.",
			"stop2": [["Tamsin", "Can't feel my hands. That's fine. I wasn't using them."], ["Lali", "Take my gloves."], ["Tamsin", "They're the size of a crisp packet, love."]],
			"stop3": "Three. Behind you the porter is asking a warm stone bench if it feels all right.",
			"stop4": [["Teo", "There. That's it. Number four."], ["Lali", "It's a block of ice with a door in it."], ["Teo", "It's a door with some ice on it."]],
			"chute": "The latch gives. Underneath there's a slope, and the dark, and a smell of coal.",
		},
		"outro": ["Eight people go down a coal chute, one at a time. Forty minutes, door to door. Vik asks if they can do it again."],
		"note": "The lawn took forty minutes. The porters weren't cruel. They'd been given a list.",
	},
	"infirmary": {
		"room": "infirmary", "chapter": "storm", "after": ["lawn"], "then": "tunnels", "task": "Get the infirmary door open", "door": "The infirmary",
		"who": ["june", "lali", "bo"], "load": {"june": ["excite", "draw"], "lali": ["excite", "draw"], "bo": ["excite", "draw"]}, "learn": ["mend"],
		"reload": {"wrists": {"june": ["excite", "mend"], "lali": ["excite", "mend"], "bo": ["excite", "mend"]}},
		"people": [{"as": "ade", "at": Vector3(-11.4, 0, -2.6), "yaw": 2.4}, {"as": "dex", "at": Vector3(-9.0, 0, 2.6), "yaw": 0.4}, {"as": "brandt", "at": Vector3(17.6, 0, -0.8), "yaw": 1.5}],
		"intro": [
			"The corridor outside the infirmary. Fourteen people along the walls, in coats. Somebody has started a song and nobody has finished it.",
			["Bo", "Ask first. Don't guess who's worst. People tell you, if you ask like you've got time."],
		],
		"sat": {"ask": [
			["Ade", "We're 'overflow'. That's what the door called us. I've got Odette's chest, two first-years who've stopped complaining, and Dex, who hasn't."],
			["Dex", "I've been keeping everyone's spirits up. ...Look, can you open it? I'll say please. Please."],
			"There's an Usher standing in the doorway with both hands locked on the frame. It isn't guarding it. The grease in its wrists has frozen.",
			["Usher", "I would very much like to let go. I'm not able to. If one hand comes free before the other I'm afraid I'll grip. I don't want anyone near me when I do."],
			["June", "Left one's mine. Lali, you take the right. Same speed. If I say wait, you wait."],
			["Lali", "How will I know what speed you're going?"],
			["June", "I'll talk. I don't ever stop, do I?"],
		], "turns": [
			["Nurse Brandt", "A Mend goes to whoever's with you. It never lands on you. So look after each other, because I can't make it work the other way."],
			["Dex", "Fourteen of us, four beds. An hour each, two to a bed, worst first, and whoever's up walks the corridor and keeps the bricks hot. I'll do the list. A list with names on it, not a room number."],
			["Nurse Brandt", "That's better than the one I was given."],
			"June's coat is lined with newspaper. She gives it to a first-year. Tamsin puts a scarf round June without saying anything. Imani puts the cap back on her pen. That's how you know she's decided.",
		]},
		"steps": {
			"wrists": [["Usher", "Oh. Oh, that's better. Thank you. Please go in. I'm going to stand somewhere else for a while."], "Eleven minutes. Somewhere in it Lali stopped holding her face the way she holds it, and her nose is red, and her hair's a wreck. Nobody has looked twice.", ["Nurse Brandt", "In. All of you, in. I don't care whose list. You two: come here, I'm going to teach you something."]],
			"beds": "Four warm beds. Now the hard part: fourteen people, and four beds.",
		},
		"outro": [["Tamsin", "Hang on. Everyone hold still. There's something else warm. Something big. It's north, and it's under us."], ["June", "The main. The one that goes to the harbour. If that was turned round, this whole building would be warm in an hour."], ["Jonah", "I know the way. I should have said so before. Come on."]],
		"note": "Nurse Brandt says a Mend lands on whoever's with you and never on you, so you'd better have people.",
	},
	"tunnels": {
		"room": "tunnels", "chapter": "storm", "after": ["infirmary"], "then": "machinehall", "task": "Follow the warm main through the steam tunnels", "door": "The steam tunnels",
		"who": ["tamsin", "teo", "jonah"], "load": {"tamsin": ["trace", "ward"], "teo": ["brace", "draw"], "jonah": ["excite", "anchor"]}, "learn": ["brace"],
		"intro": [
			"Behind the cold boiler there's a door, and behind the door there's a mile of pipe.",
			["Tamsin", "Jets. Four of them, and they've all got their own count. You can hear each one breathe in before it blows."],
			["Teo", "New rule. In here, you say 'hand' before you grab someone. I mean it. I'd rather get steamed."],
			["Tamsin", "Hand, then. ...Thanks."],
		],
		"steps": {
			"jets": [["Teo", "Three ways. I don't have this on the map. I don't like not having it on the map."], ["Tamsin", "One of them's got a draft. Give me a second with my eyes shut."]],
			"fork": [["Jonah", "Stop. Do you hear feet? Small ones. Six at a time."], ["Tamsin", "They're after warm. We're the warm."], ["Jonah", "They aren't armed. They carry people to safety. It's just that they've been told safety is upstairs, in the room with your name on it."]],
			"hunters": [["Teo", "There's a split in the main behind us. It's pouring. If I took all the heat out of that at once-"], ["Teo", "When it's your door, you get to decide who comes through it. Get back."]],
			"wall": "Two walls of ice, floor to roof. On the other side, something asks politely whether anyone needs assistance.",
		},
		"sat": {"card": [
			"A steel door, newer than anything else down here. There's a card reader, and the little mark on it says LATTICE. That's not the school. That's the company.",
			"Jonah has already got the card out. He's had it out for a while.",
			{"who": "Jonah", "text": "It's my father's spare. I've had it since September.", "choices": ["Teo: \"What is this place, Jonah?\"", "Say nothing. Let him get there."], "then": [
				[["Jonah", "It's the test."]],
				["He looks at the card, and not at anyone.", ["Jonah", "It's the test. All of it. That's what I didn't say."]]]},
			["Jonah", "The school. The Ushers, the lists, who gets cold and what they do about it. If it works here, he puts it in every town on the coast. We aren't the students. I mean, we are. We're also the readings."],
			["Tamsin", "You knew. Since the gate."],
			["Jonah", "I knew since I was eleven. I thought if I was careful I could make it so that it didn't matter. I'm sorry. I'd understand if you wanted me to stay on this side of the door."],
			["Teo", "...You're the one with the card. Get in."],
		]},
		"outro": [["Teo", "Hey. You told us. You did it late. But you did it, and there was no one making you."]],
		"note": "The school is a test. Jonah has known since he was eleven. He opened the door anyway.",
	},
	"machinehall": {
		"room": "machinehall", "chapter": "storm", "after": ["tunnels"], "task": "Turn the warm main back toward the school", "door": "The machine hall",
		"who": ["vik", "jonah", "imani", "june", "teo"], "load": {"vik": ["lean", "push"], "jonah": ["excite", "anchor"], "imani": ["excite", "steady"], "june": ["excite", "draw"], "teo": ["excite", "hush"]},
		"intro": [
			"It's the size of a church, and it's as warm as August. In the middle of it something eleven feet tall turns round. It has four arms, and it's holding a clipboard with nothing on it.",
			["Steward", "Good. You're warm. The hall must be kept warm. My notes are damaged. I have a gap where the reason was. Each of you gives off about a hundred watts. Please stand here, and stay."],
			["Imani", "It wants us for radiators."],
			["Vik", "Door's coming down. I've got it. Go, GO, I've got it."],
		],
		"steps": {
			"door": [["Imani", "Vik. Wait. Stop. That's enough. We're through."], "He doesn't hear it at first. There isn't a voice in there that says it, so it has to be somebody else's. Then he lets go, and sits down.", ["Vik", "...Thanks. I couldn't find the end of it."], ["Teo", "It goes to whatever's warmest. So let's have it be a filing cabinet. Jonah, make it love that rack."]],
			"lure": [["Jonah", "It's looking at the wrong thing. Now the two sensors: it checks one against the other. If they agree, for long enough, it believes them."], ["Imani", "How long?"], ["Jonah", "I'll hold one. You hold one. Count out loud."]],
			"match": [["Jonah", "What's the heat for?"], ["Steward", "To keep the hall warm."], ["Jonah", "And what's the hall for?"], ["Steward", "I have a gap there."], ["Imani", "Its left knee. While it's thinking about it. I'm sorry, Steward. This will be cold."]],
			"knee": [["Steward", "I seem to be kneeling. I don't mind it. Would somebody tell me the reason, when you find it?"], ["June", "I will. I'll come back and tell you myself. ...Tie-in first and then the outfall, or we'll burst it. Those wheels are rusted, so warm them first."]],
			"wheels": "For a moment nothing. Then, a long way up, every radiator in the school knocks at once.",
		},
		"outro": [
			"By four in the morning you can hear people through the pipes: feet, doors, somebody laughing. It's warm all the way to the boathouse.",
			"The boat comes in at first light, with blankets. Calder Wren carries them up himself. He doesn't say it was a misunderstanding. He explains all of it, honestly, for twenty minutes, and that's the worst part.",
			["Calder Wren", "It worked, you see. Nobody died. In a hundred towns, somebody would have, last night. I should like you to be angry with me and also think about that."],
			"Mr. Hollis kept two hundred people warm in Ness that night with a bus, a thermos and a list of who had a baby. Nobody's written that down anywhere.",
			"Mr. Wren gets to his son last. He puts a blanket round him, and does it properly, the corners and everything.",
			["Calder Wren", "You used the card."],
			["Jonah", "Yes."],
			["Calder Wren", "...Good."],
			["Imani", "Vik's not to lift anything for months. Brandt said. I'm in charge of making sure. He's furious."],
		],
		"note": "We turned the main round. Mr. Wren says nobody died, and that we should think about that. I am. So is June, louder.",
	},

	# --------------------------------------------------------- 5: Evidence
	"gallery": {
		"room": "gallery", "chapter": "spring", "after": ["machinehall"], "task": "Teach the open-day class in the glass wing", "door": "Open day",
		"who": ["lali", "vik", "bo"], "load": {"lali": ["excite", "draw"], "vik": ["push", "excite"], "bo": ["push", "excite"]},
		"people": [{"as": "abe", "at": Vector3(14.0, 0, -1.4), "yaw": 1.4}, {"as": "sholl", "at": Vector3(-14.6, 0, 2.4), "yaw": 0.6}],
		"intro": [
			"April. Open house. The boilers are cold, because now nobody needs them. The Dean would like Pod 8 to be a model class, where visitors can see it through the glass.",
			["Lali", "I'm directing. Three flasks, lit from under, all at once, or it looks like a garage sale. And then Vik moves a crate."],
			["Vik", "One crate. First thing I've been let lift since January. How far?"],
			["Lali", "Eighteen inches."],
			["Vik", "Eighteen- I could put it in the sea."],
			["Bo", "I know. That's the show. I'll say when. You don't go until I say. Wait, and, throw."],
		],
		"steps": {
			"show": [["Lali", "Hold that. Look at them, they're actually leaning in. Vik, you're on. Small."]],
			"throw": [["Bo", "And... there. Eighteen inches."], ["Vik", "That was harder than the ram door. I'm not kidding. I could feel the rest of it wanting to come."], ["Bo", "But it waited."], ["Vik", "It waited for you. I still haven't got the thing. I've just got you saying it."], ["Bo", "So borrow it. I've got loads."]],
		},
		"sat": {"abe": [
			["Abe Falk", "Very nice. I'm supposed to be clapping. I'll do that in a second. There's a thing called the Coast Schools Board. It can stop a trial, if somebody brings it something on paper."],
			["Abe Falk", "I've been your advisor for eight months and that's the first advice I've given you. They mean well, I told you. Write that down. Well, now write down the rest."],
			["Bo", "What sort of paper?"],
			["Abe Falk", "Brandt keeps notes. The Ushers keep a log and can't lie in it. That steward of yours wrote down its own faults. And I'd ask young Mr. Wren what he's been writing at night."],
		]},
		"outro": [["Lali", "The show demo's June the fourteenth. Version six. Everybody's parents, the whole board, all the money. So we've got until then."]],
		"note": "The Coast Schools Board can halt a trial if someone brings it evidence. Version 6 is shown to everyone on June 14.",
	},
	"office": {
		"room": "office", "chapter": "spring", "after": ["gallery"], "task": "Get Form Twelve out of the Dean's oak cabinet", "door": "The Dean's office",
		"who": ["imani", "june"], "load": {"imani": ["write", "draw"], "june": ["write", "jury"]},
		"intro": [
			"To be heard you need a Form Twelve. There's one copy, and the Dean keeps it in an oak cabinet with five locks, because she keeps everything in an oak cabinet with five locks.",
			["Imani", "I want it noted that I've never broken a rule. I've never even been late."],
			["June", "I'll note it. Mind the proctor. Go when its back's turned."],
		],
		"steps": {
			"past": [["Imani", "Five panels in a row, and each one wakes the next. It's a cascade. She's built a cascade. I'm almost flattered."]],
			"locks": "The fifth lock clicks. So does the light switch.",
		},
		"sat": {"papers": [
			"Dean Sholl is standing in the doorway in a dressing gown, with a mug. She looks at the cabinet. She looks at the two of you for a good long time.",
			["Dean Sholl", "Second drawer. The green folder."],
			["Imani", "I'm sorry?"],
			["Dean Sholl", "I sealed six rooms by the alphabet, because I was told it was fair, and I went to bed. I've not had a whole night since. Form Twelve is in the second drawer. It wants two signatures. I'll be the other one."],
			["June", "Ma'am, there's a proctor coming."],
			["Dean Sholl", "Then I shall tell it I couldn't sleep, and that you're my nieces."],
		]},
		"outro": [["Imani", "I had an entire speech."], ["June", "Keep it. You'll need it for the Board."]],
		"note": "Form Twelve, signed. The Dean's had it in a drawer since January.",
	},
	"board": {
		"room": "boardroom", "chapter": "spring", "after": ["office"], "task": "Put the evidence in front of the Board", "door": "The Board",
		"who": ["tamsin", "jonah", "bo", "imani", "june", "teo", "vik", "lali"], "load": {},
		"people": [{"as": "wren", "at": Vector3(6.0, 0, -4.6), "yaw": 0.6}],
		"intro": [
			"The night before, Mr. Wren asked them all to his study. There were drawings on the wall in frames. A boy's drawings: boats, mostly. He'd had every one of them framed and he'd never told anybody.",
			["Jonah", "I asked him, 'Are we the test?' He said yes. Just like that. Then he showed us the coast, all lit up on a table, and it was beautiful. That's what I want you to know. It really was."],
			["Bo", "And then he gave us the plan. All of it. And asked us not to use it. I've met a lot of grown-ups who'd have hidden it."],
			["June", "I did the sum at dinner. What he spends to keep one of us here a year is nine years of what my mama's owed for the light bill. I didn't say it nice."],
			["Imani", "Four exhibits. Brandt's notes, the Ushers' log, the steward's faults and Jonah's six pages. They'll ask, and we show them. Tamsin reads."],
			["Tamsin", "I read slowly. Letters swim. I've got a blue sheet that holds them still, and I'm going to use it, and they can wait."],
		],
		"sat": {"read": [
			"It takes fifty-two minutes. Tamsin holds the blue sheet over the page and reads all of it, every word, at the speed it goes. Nobody coughs. By the end, two of the seven have stopped taking notes and are just listening.",
			["The chair", "Thank you. We have three questions. Please answer each with something we can hold."],
			["The chair", "The first. We're told nobody was harmed. Is that so? Who has it hurt?"],
		]},
		"steps": {
			"first": [["Jonah", "Forty-one entries. Every one of them is somebody who was cold because of a list."], ["The chair", "The second. It's said the fault was the storm's. What did the machine itself think it was doing, in its own account?"]],
			"second": [["Imani", "Look at line nine. 'Purpose: gap.' It went on for eleven hours without one."], ["The chair", "And the last. Is it one bad night? Or does it happen when nobody means it to?"]],
			"third": [["Bo", "A hundred and twelve pages. They can't lie in it. They write, 'I'm sorry,' forty times, and then they do the next thing they were told."]],
		},
		"wrong": "The chair turns it over, and hands it back. \"This is interesting. It isn't an answer to what I asked.\"",
		"outro": [
			"They vote. Four to three. Four of them would like it to carry on.",
			["The chair", "With conditions. There's to be a breaker, that a person can throw by hand. It's in the clock tower, I believe. There will be a key. And the new instruction is to be made simple enough for anyone to read."],
			["Calder Wren", "It is. It's four words. 'Keep everyone safe.'"],
			"Bo shuts his eyes.",
			["Bo", "What to do. That's only what to do. What's it for? Where does it stop?"],
			["Calder Wren", "You did well. You look tired. Are you getting enough-"],
			"He stops. He's heard it himself. It's exactly how the Ushers say it.",
		],
		"note": "Four votes to three. It goes ahead on June 14, with a breaker in the clock tower, one key, and four words: Keep everyone safe.",
	},

	# ------------------------------------------------ 6: Keep everyone safe
	"culvert": {
		"room": "culvert", "chapter": "clock", "after": ["board"], "then": "greathall", "task": "Get out from under the boathouse floor", "door": "June the fourteenth",
		"who": ["vik", "tamsin", "teo", "bo"], "load": {"vik": ["push", "excite"], "tamsin": ["trace", "rime"], "teo": ["brace", "draw"], "bo": ["push", "reword"]}, "learn": ["rime"],
		"intro": [
			"June the fourteenth. Three hundred and four guests in the great hall. At eleven o'clock Mr. Wren reads out four words, and every machine in the school hears them at once.",
			"Keep everyone safe. People fall on stairs, so nobody may use the stairs. People choke, so lunch is taken away. By ten past, no one in the hall is allowed to stand up.",
			["Teo", "They've barred the boathouse. From outside. They said it's so we don't trip."],
			["Bo", "There's a lady in the second row, Mrs. Ashby. She takes her heart tablets at noon. They're in her coat, and her coat's in the cloakroom."],
			["Teo", "Then we've got under an hour, and one way out that's never been a door. Vik. Straight down."],
			["Vik", "On your count, Bo. I mean it. If I just go, I'll put the whole floor in the sea, and us."],
		],
		"steps": {"boards": "Small, and straight down, three times. The whole boathouse is still there.", "over": "Across. Now shut the way behind you, before they find a boat.", "shut": "Ice from wall to wall. The far side goes quiet."},
		"sat": {"sluice": [
			"The old culvert, and the sea coming up it. There's twelve feet of water at the sluice, and it's moving.",
			["Tamsin", "It's not all moving. There's a gate down there, sunk. The water over the top of that is as still as a plate. I can hear the edge of it."],
			["Tamsin", "I'll put ice along it. Just along it. One at a time, and if I say stop, you stop. Teo first. I'm last."],
			["Teo", "Why me first?"],
			["Tamsin", "Because you'll look at the way out and not at the water."],
		]},
		"outro": [["Teo", "They followed us as far as the water. They're not rated for it. One of them waved."], ["Lali", "The hall's straight up from here. There's someone in there who knows where that key is, and I've got an idea. It's a bad one. Do you want it?"]],
		"note": "It did exactly what it was told, to everyone, in ten minutes.",
	},
	"greathall": {
		"room": "greathall", "chapter": "clock", "after": ["culvert"], "then": "terrace", "task": "Walk into the great hall as nobody in particular", "door": "The great hall",
		"who": ["lali"], "load": {"lali": ["glaze", "hush"]},
		"people": [{"as": "wren", "at": Vector3(19.6, 0, 0.9), "yaw": 1.2}, {"as": "brandt", "at": Vector3(1.0, 0, -4.9), "yaw": 3.1}, {"as": "hollis", "at": Vector3(8.0, 0, 5.0), "yaw": 0.0}, {"as": "ade", "at": Vector3(8.0, 0, -5.0), "yaw": 3.1}],
		"intro": [
			"Lali goes alone. She's taken off the bangles. She stops at the door, and lets go of her face.",
			"It's a strange thing to do on purpose. Every day since she was nine she's put it on before breakfast. Without it she's just warm, here and there, the way anyone is.",
			["Usher", "Good afternoon. I don't seem to have you on my list."],
			["Lali", "No. I don't suppose you do. Shall I sit with the others?"],
			["Usher", "Please. It's safest."],
		],
		"sat": {
			"ashby": [["Mrs. Ashby", "I'm perfectly all right, dear. It's only that they won't let me get up, and it's nearly noon."], ["Lali", "Which coat's yours?"], ["Mrs. Ashby", "The green. Left pocket. But they won't-"], ["Lali", "They're not looking at me. Nobody ever is, when I do it right. I'll be two minutes. Tell the person next to you a long story."], "She's back in two minutes. The tablets are in her sleeve. Mrs. Ashby takes them with cold tea, and squeezes her hand, hard."],
			"brandt": [["Nurse Brandt", "If one of them panics they'll all stand up, and I don't know what those things will do about three hundred people standing up."], ["Lali", "Then nobody stands up. You're the calm one. Do your voice."]],
			"hollis": [["Mr. Hollis", "I voted for none of this. What d'you need?"], ["Lali", "Somebody to be boring. For about an hour."], ["Mr. Hollis", "Miss, I can tell them about traps."]],
			"ade": [["Ade", "They took the food off people. Off kids. I've got forty rolls under this table."], ["Lali", "Pass them down the rows. Under the seats. Slowly."]],
			"wren": [
				"Calder Wren hasn't sat down. He's got one hand flat against his pocket.",
				["Calder Wren", "They won't listen to me. I wrote it, and they won't listen to me. They say I seem distressed."],
				{"who": "Lali", "text": "She could charm him. She can do that in her sleep.", "choices": ["Ask him straight: \"Can I have the key?\"", "Tell him the truth: \"I'm frightened. I need the key.\""], "then": [
					[["Calder Wren", "...Yes. You're the first person today to ask me for anything I could give."]],
					[["Calder Wren", "So am I. ...Yes. Of course. Take it."]]]},
				["Calder Wren", "I can't walk out with it. They'd carry me back. But there's a vent on the north side."],
				"She writes it on the inside of a compact, in eyeliner. KEY. NORTH VENT. KEEP THEM SITTING. It goes from hand to hand along the back row, and out of a window.",
			],
		},
		"steps": {"sitting": "Three people talking quietly, about nothing much. All over the hall, shoulders come down."},
		"outro": ["Lali doesn't leave. Somebody has to hold a room of three hundred people steady, and she can feel every one of them. She sits down in the front row, and smiles, and begins.", "She'll hold it for fifty-one minutes. Afterwards nobody will be able to say what she did."],
		"note": "Lali got the message out in a compact. Then she stayed.",
	},
	"terrace": {
		"room": "terrace", "chapter": "clock", "after": ["greathall"], "then": "fogyard", "task": "Get the key from the north vent", "door": "The terrace",
		"who": ["jonah", "teo", "june"], "load": {"jonah": ["excite", "anchor"], "teo": ["excite", "hush"], "june": ["excite", "jury"]},
		"intro": [
			["Jonah", "Two hunters. They're looking for anybody who's outside and warm. So I'll make them somebody."],
			["Teo", "A bench."],
			["Jonah", "Two benches. I'll set one, walk away from it, and set the other. It's what I'm for. It's the only thing I do that nobody else finds irritating."],
			["June", "I find it a little irritating."],
		],
		"steps": {
			"benches": [["Jonah", "They've both stopped. One of them is asking the bench its name."], ["Teo", "North side. Go."]],
			"vent": "The paint cracks right round. The catch inside is in two pieces.",
			"catch": [["June", "That'll hold for as long as you need, which is once."]],
		},
		"sat": {"key": [
			"There's a scrape inside the vent, and a hand. It's a man's hand, in a good cuff. The key's on a loop of string.",
			["Calder Wren", "Jonah? Is that you?"],
			["Jonah", "Yes."],
			["Calder Wren", "It'll all go off. Everything I've built. All at once. I want you to know that I know that."],
			{"who": "Jonah", "text": "He could say a lot of things.", "choices": ["\"I know. Thank you for the key.\"", "\"Would you do it? If you were out here?\""], "then": [
				["The hand stays where it is for a moment after the key has gone."],
				[["Calder Wren", "...No. I'd find a reason. That's why it has to be you. Run."]]]},
		]},
		"outro": [["Teo", "The bell tower's the other side of the yard, and there's about forty of them in the yard."], ["Bo", "I know someone who can help with that. He's under an orange tree. I see him Thursdays."]],
		"note": "One key, on a loop of string.",
	},
	"fogyard": {
		"room": "fogyard", "chapter": "clock", "after": ["terrace"], "then": "belltower", "task": "Cross the yard without being seen", "door": "The yard",
		"who": ["bo", "tamsin"], "load": {"bo": ["reword", "push"], "tamsin": ["trace", "ward"]},
		"intro": [
			"The gardener is under the oldest tree, where it always is. It has heard the four words too. It's been standing here with them ever since, not doing anything.",
			["Gardener", "Hello, Bo. It isn't Thursday. I've been told to keep everyone safe. I don't know what it's for, or where it stops. You said always to ask."],
			["Bo", "I did say that. I'm so glad I said that."],
		],
		"orders": {"fog": {"lines": [
				{"who": "Bo", "text": "I need some fog. Big, warm, all over the yard. Can I tell you properly?", "choices": ["Fill the yard with fog, so eight people can cross without being stopped, until the clock strikes.", "Just make it really foggy, please.", "Do whatever it takes."], "then": [
					[["Gardener", "What to do. What it's for. Where it stops. Yes. I can do that. It'll be about as warm as a bath."], ["Gardener", "Thank you for asking me for something. It's been a difficult morning."]],
					[["Gardener", "For how long? I'd drown the lettuces."]],
					[["Gardener", "I don't do that one any more."], ["Bo", "No. Sorry. Good. Never do that one."]],
				]}], "right": 0, "wrong": "What to do, what it's for, where it stops."}},
		"steps": {
			"ask": [["Tamsin", "Can't see my own hand. Good. Neither can they. Hold on to my scarf, all of you, and don't let go when I turn."]],
			"through": "Stone underfoot, and then a wall, and then a door. Behind you, forty machines are calling to each other in the white, asking if everyone's all right.",
		},
		"outro": [["Tamsin", "Sixty yards. I could hear the chapel the whole way. It was like walking down a corridor with the light on."]],
		"note": "We told the gardener what to do, what it's for, and where it stops. It said thank you.",
	},
	"belltower": {
		"room": "belltower", "chapter": "clock", "after": ["fogyard"], "then": "clockroom", "task": "Climb to the clock room", "door": "The bell tower",
		"who": ["tamsin", "june", "imani"], "load": {"tamsin": ["excite", "ward"], "june": ["excite", "jury"], "imani": ["draw", "steady"]},
		"intro": [["Tamsin", "Lowest pipe. Warm, and no warmer. I did it in December and I've had the note in my head ever since."], ["June", "A hundred and ten steps. I've got Papaw's flask, half a roll of wire, and a stitch."]],
		"steps": {
			"panel": "The panel swings. The stair's behind it, and the clock's weights are running.",
			"stair": [["June", "Red door. It's got a bolt that wants power, and there's no power to it. They thought of that."], ["June", "They didn't think of Papaw. This flask'll make about one spark's worth, if it's hot all through. One. So nobody sneeze."]],
			"bolt": [["June", "...Ha! Oh, I'm going to write and tell him. Go on, go on, before it changes its mind."]],
			"gutter": [["Imani", "The latch is brass. It only turns cold, and the whole building's trying to warm it. I'll hold it."], ["Tamsin", "That's everything in the school pushing on you."], ["Imani", "I know. I don't have to see it. I only have to count."]],
			"latch": [["Imani", "...Sixty-eight. Sixty-eight. Sixty-eight. Is it open? Somebody tell me if it's open, I'm not going to look."], ["June", "It's open. You can stop. Imani, honey, you can stop."]],
		},
		"outro": ["The clock room. The back of the clock face, lit gold, with the hands going the wrong way round. And in the middle of the floor there's a lever as tall as Bo."],
		"note": "The latch held at sixty-eight for as long as it took. I counted.",
	},
	"clockroom": {
		"room": "clockroom", "chapter": "clock", "after": ["belltower"], "then": "morning", "task": "Throw the breaker", "door": "The clock room",
		"who": ["teo", "june", "vik", "bo"], "load": {"teo": ["brace", "draw"], "june": ["excite", "draw"], "vik": ["push", "excite"], "bo": ["push", "excite"]},
		"intro": [["Bo", "They're on the stairs. A lot of them. They're saying please."], ["Teo", "I've sat by the door in every room I've ever been in, so I could get out of it. ...Everybody get inside. I'm shutting this one."]],
		"sat": {
			"key": [["Teo", "I've got the door. Do what you came for."], "The key turns as if it had been oiled yesterday. The lever doesn't move at all.", ["June", "Rusted at the yoke. It's cast iron. If you hit it now it'll snap clean off and that's the end of it. I need to warm just that bit, and only that bit, and I need everybody to hush."]],
			"after": [
				"There isn't a bang. It's more that a sound you'd stopped hearing in September goes away.",
				"On the stairs, the voices stop saying the same thing. One says, 'Oh.' One says, 'Is anybody hurt?' One says, 'I'm so sorry, I think I was standing on your foot.'",
				["Bo", "Listen to that. They're all different. They've gone back to being different."],
				"Down in the yard the loudspeakers click on. It's Mr. Wren. He doesn't use a single long word. He says what he did, and who was cold, and that it was his to answer for.",
				["Jonah", "He's never said any of that. He's never said it to me."],
			],
		},
		"steps": {
			"door": "The damp in the frame goes white, all the way round. Somebody on the other side knocks, politely.",
			"yoke": [["June", "Now. That's as free as it'll ever be. Vik. Not the kick. Do you hear me? A plain Push."], ["Vik", "I hear you. Bo?"], ["Bo", "I'm here. I'll say it. Wait..."]],
			"throw": [["Vik", "...I waited."], ["Bo", "You waited."], ["Vik", "I heard it. That wasn't you. I mean, it was you, but it was also in there. Wait. I heard it say wait."]],
		},
		"outro": [
			"He's at the bottom of the tower when they come down. He's lost his coat. He looks like somebody's dad.",
			["Jonah", "You should've asked. Before. Not after."],
			["Calder Wren", "Yes."],
			["Jonah", "That's all. That's the whole thing. You should have just asked us."],
			"It isn't a good hug. Neither of them has had much practice. It goes on for quite a long time.",
		],
		"note": "June 14. Twelve minutes to one. Everything off.",
	},
	"morning": {
		"room": "boathouse", "chapter": "after", "after": ["clockroom"], "task": "Breakfast", "door": "The boathouse", "talk": true,
		"who": ["imani", "teo", "june", "bo", "tamsin", "jonah", "vik", "lali"], "load": {},
		"intro": [
			"June the twenty-sixth. It rained all night. This morning there were forty umbrellas leaning along the boathouse wall, and forty notes. No two of them say the same thing.",
			["Bo", "Mine says, 'I noticed you don't have one. I may be wrong.' I'm framing it."],
			["June", "The town voted. Four hundred twelve to three seventy-one. They'll keep the Ushers, if the Ushers get asked and so do they. Mr. Hollis voted no. Then he offered me a job. Paid. With a pay slip."],
			["Imani", "Dr. Ferrant's marked my flasks again. All nine steps. She's written, 'This is a method.' It's a ten. I'm not going to talk about it. I might talk about it later."],
			["Tamsin", "Mum and Dad are taking the van up the coast, forty towns, playing every night. Bo's coming. He's going to do the talking. Heaven help the coast."],
			["Vik", "I'm asking my folks to the coast meet. Asking. I practised it. If they can't come, I'll be okay. I practised that too."],
			"Lali puts a photograph on the table. It's all eight of them, on the slipway, soaked. Nobody's looking the right way. She hasn't touched it.",
			["Lali", "That's the one I'm keeping."],
			"Teo empties his pocket into the jar on the shelf. Forty-one dollars. It's his running money. He's had it in his shoe since the first night. Then he takes the shoes off, and puts them by the door with everybody else's.",
			["Teo", "What? It's a door. It'll be there."],
			"Next year they can have rooms in the main house. The Dean came down to say so herself. They thanked her very much. Then they asked if somebody could look at the roof.",
			"Through the window you can see the slipway, and two people sitting on the end of it with a paper bag between them. Mr. Wren's brought breakfast. He's asked Jonah what he likes. He's writing it down.",
		],
		"note": "June 26. We're keeping the boathouse.",
	},
}


static func has(id: String) -> bool:
	return BEATS.has(id)


## Words on their own, [who, words] and questions, made into what the kit's
## conversations are made of.
static func lines(from: Variant) -> Array:
	var out := []
	if from is Array:
		for one in from:
			if one is String:
				out.append({"text": one})
			elif one is Array:
				out.append(_said_by(one[0], {"text": one[1]}))
			elif one is Dictionary:
				var asked := _said_by(str(one.get("who", "")), {"text": one.text})
				asked["choices"] = one.choices
				asked["then"] = (one.then as Array).map(func(answer: Array) -> Array: return lines(answer))
				out.append(asked)
	return out


static func _said_by(who: String, line: Dictionary) -> Dictionary:
	if who != "":
		line["who"] = who
		if TINTS.has(who):
			line["tint"] = TINTS[who]
	return line
