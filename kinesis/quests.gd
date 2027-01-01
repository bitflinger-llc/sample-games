extends RefCounted
## One each: something that belongs to a particular member of the pod, found
## in their own corner of the grounds and never needed to finish the year.
## Written the way campaign.gd's beats are, with a little more:
##
##   whose    the student it belongs to, and is played as
##   corner   what their corner says when there is something in it
##   offer    what is said there. The last line asks, and its first answer
##            is yes. Anything else leaves it for later.
##   later    said on coming back to one that was put off or left half done
##   reward   what the pod keeps of it: {id, name, about, shed}

const ORDER := ["bo", "vik", "jonah", "june", "imani", "teo", "tamsin", "lali"]

const ALL := {
	"bo": {
		"room": "frostnight", "whose": "bo", "after": ["greenhouse"], "task": "Bo: Thursdays with the gardener", "corner": "Bo's corner: look at the pots",
		"who": ["bo"], "load": {"bo": ["excite", "draw"]},
		"offer": ["Three orange trees in pots, put out for the winter sun. One has a label tied to it in very neat capitals: BO. THURSDAY. HARD FROST.",
			{"who": "Bo", "text": "I go and see the gardener on Thursdays. Don't tell the others, they'll think I'm up to something. I'm not. I just thought somebody should.", "choices": ["Go and sit with it now.", "Another night."], "then": [[["Bo", "It's going to be cold. Bring a biscuit. It can't eat them, but it likes being offered."]], [["Bo", "Yeah. It'll be there. That's the good thing about it."]]]}],
		"later": [["Bo", "It'll be under the oldest tree. It always is."]],
		"intro": ["Nine at night. The frost is coming through the glass in ferns.",
			["Gardener", "Good evening, Bo. I have six beds, and I can keep four of them warm. I've been deciding which two. I don't like deciding which two."],
			["Bo", "Then don't. I'll do the rounds with you. Keep one going, get to the next, come back before it drops."]],
		"steps": {"beds": [["Gardener", "Six. All six. I had already written down the other thing. I'll cross it out."]]},
		"sat": {"sit": [
			"They sit on an upturned crate and a wheelbase. The heaters tick. It's a while before either of them says anything, which for Bo is a record.",
			["Gardener", "You make people laugh. I've noticed you do it just before they'd have asked you something."],
			{"who": "Bo", "text": "...Huh.", "choices": ["Tell it the joke about Sweden.", "Tell it the true one."], "then": [
				[["Bo", "My dad's a diplomat, so legally-"], ["Gardener", "Yes. That one's very good. I'll be here next Thursday as well, if you'd like to try the other one."], ["Bo", "...Next Thursday, then."]],
				[["Bo", "There isn't a dad. There've been six houses. Some of them were nice. You get good at working out what people want before the bags are unpacked."], ["Gardener", "What did you want?"], ["Bo", "Nobody's ever- a dog. I wanted a dog. ...And to stay put."], ["Gardener", "I can't do anything about the dog."], "Bo laughs so hard the glass rings."]]},
		]},
		"outro": [["Bo", "Same time next week. ...I'm going to tell them. The pod. I'm going to pick a day, and tell them the true one."]],
		"reward": {"id": "orange", "name": "Orange", "shed": 55.0, "about": "Off the oldest tree. It was given, not taken. Sheds 55 Strain. One use."},
		"note": "Bo's Thursdays: six beds kept, nobody chosen. The gardener asked what he wanted.",
	},
	"vik": {
		"room": "cleanrun", "whose": "vik", "after": ["trials"], "task": "Vik: a clean run, with nobody watching", "corner": "Vik's corner: look at the crates",
		"who": ["vik", "bo"], "load": {"vik": ["push", "shatter"], "bo": ["push", "excite"]}, "reload": {"marks": {"vik": ["draw", "shatter"]}},
		"offer": ["Two crates by the drill hall wall, and a line of chalk marks on the ground between them. The marks are very close together. Somebody's rubbed most of them out.",
			{"who": "Vik", "text": "I'm not practising. I'm just standing here. ...Coach says there's a baseline. The smallest push you can do on purpose. I can't find it.", "choices": ["Get Bo, and try it in the empty hall.", "Not today."], "then": [[["Vik", "Bo's got the thing. The voice. I just need to stand next to it for a bit."]], [["Vik", "Good. Great. I wasn't going to anyway."]]]}],
		"later": [["Vik", "The hall's empty after six. Nobody'd have to know."]],
		"intro": ["The drill hall after everyone's gone. It's bigger with nobody in it.",
			["Vik", "Three crates, three marks. If I go off the count, it all goes back to the start. That's the rule. I made it up. I hate it."],
			["Bo", "Red's 'wait'. Amber's 'and'. Then green. I'll say it with you."]],
		"steps": {"marks": [["Vik", "I did it. Did you see? I didn't even break anything!"], ["Bo", "One left. The pane. And I'm not going to count this one."], ["Vik", "What? No. Why?"], ["Bo", "Because I want to see if you still hear it."]]},
		"early": "Too soon. The crates slide back to where they started. Bo doesn't say anything, very kindly.",
		"outro": ["Vik stands in front of the pane for nearly a minute. It's the longest anyone's ever seen Vik stand anywhere.",
			{"who": "Bo", "text": "What was it like?", "choices": ["Vik: \"Quiet.\"", "Vik: \"Like you, but further away.\""], "then": [
				[["Bo", "Good quiet or bad quiet?"], ["Vik", "I don't know. I haven't had one before."]],
				[["Bo", "That's how it starts. After a while it's just yours."]]]}],
		"reward": {"id": "chalk", "name": "Stub of chalk", "shed": 35.0, "about": "From the baseline marks. Holding it makes people stop for a second. Sheds 35 Strain. One use."},
		"note": "Vik's clean run: three crates, one pane, nobody watching. He waited, and nobody said it for him.",
	},
	"jonah": {
		"room": "serverroom", "whose": "jonah", "after": ["trials"], "task": "Jonah: lunch in the server room", "corner": "Jonah's corner: look at the bench",
		"who": ["jonah"], "load": {"jonah": ["draw", "anchor"]}, "learn": ["anchor"],
		"offer": ["A bench with nobody on it. There's a lunch box, shut, with a name in very good handwriting. He's eaten here every day this week, until it rained.",
			{"who": "Jonah", "text": "I'm not hiding. The server room's warm, and it wants looking after, and it doesn't mind if I don't talk.", "choices": ["Go and look after it.", "Leave him to it for now."], "then": [[["Jonah", "You could come. If you wanted. There's a second chair. I've never known why there's a second chair."]], [["Jonah", "Of course. That's fine. It's quite all right."]]]}],
		"later": [["Jonah", "I'll be in the server room. It's the third door. I mean, if anyone's asking."]],
		"intro": ["Four racks, all too warm, and one fan between them.",
			["Jonah", "Cool one, set it going, and let it run on in the back of my head. Then the next. I can keep two like that. The other two I have to do by hand, like a normal person."]],
		"steps": {"racks": "Four green lights. The hum comes down half a tone. And somebody's knocking on the door with their foot."},
		"sat": {"lunch": [
			"It's Vik, holding a cake. It's got a dent in it the shape of a thumb. Bo's behind him, not saying anything, in the way that means he's said it all already.",
			["Vik", "I said a thing at the trials and it was a rubbish thing. This is a cake. I didn't make it, Ade did. I carried it."],
			{"who": "Vik", "text": "Can we eat it in here? It's warm. It's kind of great in here.", "choices": ["Jonah: \"There's a second chair.\"", "Jonah: \"You really hurt my feelings.\""], "then": [
				[["Vik", "There's THREE of us."], ["Jonah", "Then one of us will have to sit on the floor. I'd like it to be me. I like the floor."]],
				["It's quiet, except for the fans.", ["Vik", "Yeah. I know. I saw your face. I'm sorry. No joke on the end."], ["Jonah", "Thank you. That was very clear. Sit down."]]]},
			["Jonah", "I can keep two racks cold and talk at the same time. I've never had anyone to try it on."],
		]},
		"outro": [["Jonah", "They stayed for an hour and ten minutes. I wasn't timing it. I happened to know."]],
		"reward": {"id": "cake", "name": "Slice of cake", "shed": 50.0, "about": "Ade's, slightly dented. Jonah kept you a corner piece. Sheds 50 Strain. One use."},
		"note": "Lunch in the server room: three of us now. Somebody brought a third chair and won't say who.",
	},
	"june": {
		"room": "garage", "whose": "june", "after": ["trials"], "task": "June: what's owed in Ness", "corner": "June's corner: look in the toolbox",
		"who": ["june"], "load": {"june": ["excite", "jury"]},
		"offer": ["June's toolbox, a length of pipe and a letter from home, folded small. The light bill's gone up again. It says so in the second line, and then it says not to worry, for most of a page.",
			{"who": "June", "text": "Mr. Hollis drives the bus now. You know why? I told Mr. Wren how to fix those valves, at lunch, just talking. So he fixed them. So he didn't need four men to turn them. I did that.", "choices": ["Take the bus into Ness and tell him.", "Not yet."], "then": [[["June", "I'll bring my wire. If I've got something to mend, I can say most things."]], [["June", "No. I can't look at him yet. ...It'll keep. It's not getting any smaller, but it'll keep."]]]}],
		"later": [["June", "Bus goes at four. I keep standing here till ten past."]],
		"people": [{"as": "hollis", "at": Vector3(7.0, 0, 1.2), "yaw": 0.4}],
		"intro": ["The bus garage in Ness. The hardware shop next door has CLOSING in the window. She's bought four fuses and some copper wire, for a dollar ninety, and he gave her the string.",
			["Mr. Hollis", "It's the heater. It's got half its leads gone. I've been driving in two coats. You'll have old Mrs. Dot in a state, she sits right over it."],
			["June", "Let me look. You just sit down."]],
		"steps": {"leads": [["Mr. Hollis", "That's never going to hold."], ["June", "It'll hold."], ["Mr. Hollis", "...It's holding."]], "engine": "It coughs, and catches. The whole bus shakes itself like a dog.",
			"valves": [["Mr. Hollis", "Collars, on the valves. Same as up at the school. Clever, that. Whoever thought of that."], "June puts down the wire."]},
		"sat": {"tell": [
			{"who": "June", "text": "He's wiping his hands. He isn't in a hurry about it.", "choices": ["\"It was me. The collars. I told Mr. Wren.\"", "\"Mr. Hollis, did you like it? Doing the boilers?\""], "then": [
				[["Mr. Hollis", "I know it was."], ["June", "You KNOW?"], ["Mr. Hollis", "He told me. He was very pleased with you."]],
				[["Mr. Hollis", "Thirty-eight years. I could tell you which one was sulking from the car park. ...Yes. I did."], ["June", "It was me. The collars. I told Mr. Wren how."], ["Mr. Hollis", "I know, love. He said. He was very pleased with you."]]]},
			["Mr. Hollis", "You had a good idea, and you said it out loud. Don't you ever stop doing that. What he did with it's not yours. You carry your own end."],
			["June", "I'm still sorry."],
			["Mr. Hollis", "Well. I'll have that, then. Thank you. Now what do I owe you for the heater?"],
			["June", "Not a thing."],
			["Mr. Hollis", "No. That's how it starts, that is. A day's work's a day's pay. Four dollars, and I'm writing you a slip."],
		]},
		"outro": [["June", "Four dollars. I'm sending two home. I'm framing the slip."]],
		"reward": {"id": "thermos", "name": "Hollis's thermos", "shed": 60.0, "about": "Tea you could stand a spoon in. He says bring it back. Sheds 60 Strain. One use."},
		"note": "I told Mr. Hollis about the valves. He knew. He paid me for the heater anyhow, with a slip.",
	},
	"imani": {
		"room": "labnight", "whose": "imani", "after": ["lab"], "task": "Imani: near enough", "corner": "Imani's corner: look at the papers",
		"who": ["imani"], "load": {"imani": ["excite", "steady"]}, "reload": {"four": {"imani": ["draw", "steady"]}},
		"offer": ["Three sheets of paper, lined up with the edge of the table. It's the same nine steps, written out three times. The third one's perfect. She's crossed it out.",
			{"who": "Imani", "text": "Ferrant took two marks off, for method. So I've been doing it her way. I can't. There's nothing there when I shut my eyes. I'm going to do it mine, until there's nothing left to take a mark off.", "choices": ["Go to the lab tonight.", "Go to bed, Imani."], "then": [[["Imani", "I only need an hour. I've said that before, I know. This time I've written down when to stop."]], [["Imani", "...That's probably correct. I'll be annoyed about it."]]]}],
		"later": [["Imani", "I've still got the key to Lab 3. I wrote down when I'd give it back."]],
		"intro": ["Lab 3, ten at night. Five flasks. The bands on the gauges get narrower as they go.",
			["Imani", "Count it, set it, leave it. One to four are only fussy. It's five I came for."]],
		"steps": {"four": [["Imani", "Four. Now you. You've got a draught, or a bad joint, or you just don't like me."]], "fifth": "Twelve seconds. When she lets go, the needle drifts, a hair at a time, out of the brass."},
		"sat": {"leave": [
			"She could do it again. She could do it until it's light. It would drift every time, because there's a crack in the pipe behind it, and it isn't anything she did.",
			{"who": "Imani", "text": "It isn't right.", "choices": ["Write down what it does, and leave it.", "One more time, then leave it."], "then": [
				["She writes: Fifth flask holds for twelve seconds. Cracked feed, not method. Near enough. She looks at 'near enough' for a long time, and doesn't cross it out."],
				["It's the best one yet. It drifts. She laughs, which surprises her.", ["Imani", "All right. All right! You win. You're a cracked pipe, and I'm going to bed."]]]},
			"On the bench by the door there's a second sheet, in red ink, that wasn't there when she came in. Dr. Ferrant must have looked in, and gone away again. It says: Show me how you count.",
		]},
		"outro": [["Imani", "I gave the key back at eleven. It was written down for eleven. ...I'm going to show her on Monday."]],
		"reward": {"id": "card", "name": "Index card", "shed": 40.0, "about": "'Near enough', in very neat handwriting. She made you a copy. Sheds 40 Strain. One use."},
		"note": "The fifth flask drifts. It's the pipe. I've left it. Ferrant wants to see how I count.",
	},
	"teo": {
		"room": "thirteenth", "whose": "teo", "after": ["library"], "task": "Teo: the thirteenth way", "corner": "Teo's corner: look behind the crate",
		"who": ["teo"], "load": {"teo": ["hush", "brace"]}, "learn": ["brace"],
		"offer": ["A crate against the wall, and scratches on the ground where somebody's moved it. There's a draught behind it. In pencil, very small, on the brick: 13.",
			{"who": "Teo", "text": "Twelve ways in and out, that's what the old plan's got. This isn't on it. This isn't on anything. I found it Tuesday. I haven't told anyone, so don't look at me like that.", "choices": ["Go and see where it comes out.", "Leave it for now."], "then": [[["Teo", "I go in first and you don't talk. ...That's not mean. It's just how I do it."]], [["Teo", "Fine. It's not going anywhere. That's what's good about a wall."]]]}],
		"later": [["Teo", "Still there. I checked. I check it most days."]],
		"intro": ["It's narrow, and it smells of soot and mice. Under the boards, someone's snoring.",
			["Teo", "That's the porters' lodge. Old boards. Go when it's quiet, and make it quiet."]],
		"steps": {"boards": "Not a creak. Ahead there are two jets, breathing in turn.", "jets": "There's one machine walking the dark by itself, up and down. It's got no lamp on. It doesn't need one.", "walker": [["Teo", "Split pipe. Shut it, and that's a door only I can open."]], "shut": "It's quiet now. It's quieter than anywhere he's been since September."},
		"sat": {"box": [
			"It comes out behind the map room, in a space about as big as a wardrobe. There's a window the size of a book. And there's a box, a wooden one, that he put here himself on Tuesday. It's got forty-one dollars in it, and a bus timetable.",
			"That's what goes in the corner of the map. It's how he'd leave.",
			{"who": "Teo", "text": "Nobody else has ever known where it is. Not in any place I've been.", "choices": ["Tell Tamsin.", "Keep it. But write 13 on the map."], "then": [
				["She's in the map room, on the other side of the wall. He knocks twice.", ["Tamsin", "I wondered when you'd come out of there. I've been hearing you since Tuesday."], ["Teo", "...You didn't say."], ["Tamsin", "It was yours to say. Budge up. Is that a window?"]],
				["He gets the map out, and fills in the box. Just a number. Anyone who looked would know there was something there now, and that he'd decided to let them know.", ["Teo", "That's as much as you're getting. It's quite a lot."]]]},
		]},
		"outro": [["Teo", "It's not for leaving by. I mean, it is. But it's also just a good room."]],
		"reward": {"id": "timetable", "name": "Bus timetable", "shed": 45.0, "about": "Out of date. He says keep it, he won't need it this term. Sheds 45 Strain. One use."},
		"note": "There's a thirteenth way. It isn't for anything yet. I put it on the map.",
	},
	"tamsin": {
		"room": "pond", "whose": "tamsin", "after": ["chapel"], "task": "Tamsin: what frost sounds like", "corner": "Tamsin's corner: listen to the bell",
		"who": ["tamsin"], "load": {"tamsin": ["trace", "rime"]}, "learn": ["rime"],
		"offer": ["A bench, and an old brass bell on a pole. If you put your hand on it you can feel it going, very slightly, all the time. It's the cold.",
			{"who": "Tamsin", "text": "I told the others warm hums and cold rings, and they were lovely about it. They were a bit too lovely. I don't think they believe me. I'd like to show someone. Just one.", "choices": ["Take Vik down to the pond.", "Keep it to yourself a while."], "then": [[["Tamsin", "He'll be loud about it. That's all right. He's never been careful about whether he's being nice."]], [["Tamsin", "Aye. It's not as if frost's going anywhere, this month."]]]}],
		"later": [["Tamsin", "It's singing its head off down there today. The pond."]],
		"intro": ["The pond behind the glasshouse, a skin of ice on it and black water under the skin.",
			["Tamsin", "Some of that'd hold a horse, and some of it wouldn't hold a duck. It all looks the same. It doesn't sound the same."]],
		"sat": {"listen": [
			["Tamsin", "Stand still. Shut your eyes. No, really shut them, Vik."],
			"There's a long, high note, right at the edge of hearing, and then a lower one, further out, like a finger on a glass.",
			["Vik", "...That's the ICE?"],
			["Tamsin", "That's where there's something under it. There's stones, in a line, and a sunk wall. The rest's just water with a hat on."],
			["Vik", "You hear that all the time? In, like, corridors?"],
			["Tamsin", "In everything. It's never not been on."],
		]},
		"steps": {"over": "Sixteen stones, one after another, with the frost creeping out ahead of each step. On the far bank Vik is yelling like somebody at a match."},
		"outro": [
			{"who": "Vik", "text": "That's the best thing I've ever seen anybody do. Why don't you tell people?", "choices": ["Tamsin: \"I did tell people.\"", "Tamsin: \"I thought everyone could hear it, till I was nine.\""], "then": [
				[["Vik", "Then they weren't listening. I'm going to make them listen. I'm really annoying."]],
				[["Vik", "That's kind of lonely."], ["Tamsin", "It was, a bit. It's less so today."]]]},
		],
		"reward": {"id": "bell", "name": "Small brass bell", "shed": 45.0, "about": "Vik found it in a junk shop. It rings when it's cold, and only you two know why. Sheds 45 Strain. One use."},
		"note": "I took Vik to hear the pond. He believed it straight off.",
	},
	"lali": {
		"room": "mirrors", "whose": "lali", "after": ["chapel"], "task": "Lali: very even", "corner": "Lali's corner: look in the mirror",
		"who": ["lali"], "load": {"lali": ["excite", "draw"]}, "reload": {"face": {"lali": ["glaze", "excite"]}},
		"offer": ["A tall mirror, left out by the drama club, with a scarf over one corner. The glass is an old heat glass. You don't see your face in it. You see where you're warm.",
			{"who": "Lali", "text": "The Ushers say I'm 'very even'. Everybody else is all patches. Look at Vik, he looks like a weather map. I'm just one colour. I did that. I don't remember doing it.", "choices": ["Go backstage and take it apart.", "Put the scarf back."], "then": [[["Lali", "Right. Brow, cheek, mouth, hands. One at a time. Like taking off make-up. It's exactly like taking off make-up."]], [["Lali", "Good idea. I look better in the dark anyway. Joke. That was a joke."]]]}],
		"later": [["Lali", "The mirror's still backstage. I walked past it twice. I waved."]],
		"intro": ["Four mirrors, with a ring of bulbs round each, and nobody there but her.",
			["Lali", "If I can put it on, I can put on anyone's. And if I can put on anyone's, I can work out which bit's mine."]],
		"steps": {"face": [["Lali", "Hello. Who are you, then? You look like somebody's aunt. ...Let's see if you can get past the stage door."]], "past": "\"Good evening, madam,\" says the Usher at the stage door. \"Mind the step.\""},
		"sat": {"mirror": [
			"There's one more mirror, in the passage where nobody bothers to put a light. She stands in front of it, and lets go of all of it at once.",
			"It isn't even. There's a warm place over one eye, where she frowns. Her hands are cold. Her nose is a complete disaster.",
			{"who": "Lali", "text": "Oh, there you are.", "choices": ["Take a photograph. Don't fix it.", "Just look for a while."], "then": [
				["She takes it. She looks at it. She's got a hundred ways to make it better, and she knows every one of them by heart. She puts the phone away."],
				["Ten minutes. Nobody comes. For once, nobody coming is the good part."]]},
		]},
		"outro": [["Lali", "I'm going to go to breakfast like that. Once. On a Tuesday. If anybody says anything I'll tell them it's a look."]],
		"reward": {"id": "compact", "name": "Compact mirror", "shed": 45.0, "about": "Small, plain, a bit scratched. It only shows you what's there. Sheds 45 Strain. One use."},
		"note": "It said good evening, madam. Then I took it all off and had a look at who was under it.",
	},
}


static func has(id: String) -> bool:
	return ALL.has(id)
