extends RefCounted
## Every line spoken on arrival day, keyed by the student being played.
## The player can swap to anyone in the room, so every scene has a telling
## for each of the eight.
##
## The bar for dialogue: people talk the way people talk. Contractions,
## interruptions, jokes that come from who is speaking, and problems worked
## out aloud a step at a time. Nobody explains what the listener knows.
##
## The Ushers are never over the top. They speak plainly and calmly, own
## their mistakes and say what they don't know. They are wrong about what
## they were asked to do, not about how to talk to a person.
##
## Content rules, so Kinesis stays inside ESRB E10+, PEGI 12 and Apple 13+
## (age-rating review, 4 December 2026). tools/check_kinesis_words.py checks
## the first three:
## - No swearing, mild included. Tamsin is British, so not "bloody" either.
## - Fights between students end in a minor injury that is implied, never
##   shown: a hand to the nose, a tissue, a line about it. No blood.
## - No diagnosis is ever named. How a mind works is shown, never labelled.
## - Rivals tease freely about the boathouse, the pod or the score. Never
##   about how a student's mind works, or their race, body or money.
## - Machines stay calm and polite even when they hunt. They carry students
##   somewhere "safe"; they never pin or drag anyone, and nobody is shut in
##   a small dark space for long.

const USHER := {"who": "Usher", "tint": Color("12a87e")}

const OPENING := {
	"teo": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the highway and shows no sign of getting bored."},
		{"who": "Teo", "text": "Exits. One gate, already closing. One front door, plugged with adults holding coffee."},
		{"who": "Teo", "text": "So, no exits. Great school so far."},
	],
	"imani": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the airport."},
		{"who": "Imani", "text": "The letter said nine sharp. It's 9:04 and a man is still unloading a cello."},
		{"who": "Imani", "text": "Either nine means something else here, or nobody read the letter. I read it four times, so it isn't me."},
	],
	"june": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since Lexington, and the truck's heater gave out an hour before that."},
		{"who": "June", "text": "Okay. Gate, courtyard, big door. Three things. I've got a list with eleven on it, but those are the first three."},
		{"who": "June", "text": "Somebody's trunk has a busted hinge. Not my trunk. Not my problem. ...I've got wire in my bag, is all I'm saying."},
	],
	"bo": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the airport, steadily, like it's being paid by the hour."},
		{"who": "Bo", "text": "Everyone's parents are doing the long goodbye. Mine did it in a departures lane with the engine running. Efficient."},
		{"who": "Bo", "text": "Fine. New school. Somebody here knows where the food is, and that person is about to be my best friend."},
	],
	"tamsin": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the motorway, which at least feels like home."},
		{"who": "Tamsin", "text": "There's a sign by the gate with about forty words on it. I'll take the gist. The gist is 'welcome', probably."},
		{"who": "Tamsin", "text": "Warm air's pouring out of that big door and going straight up. Whoever built this place is heating the sky."},
	],
	"jonah": [
		{"text": "Wrenfield Academy, drop-off day. It's rained all morning. You know, because you watched it from the house up the hill."},
		{"who": "Jonah", "text": "Everyone else got dropped off. I walked down. Six minutes. I timed it so I wouldn't be first or last."},
		{"who": "Jonah", "text": "The name over the gate is mine. Half of it. If nobody asks today, that'd be... that'd be a good day."},
	],
	"vik": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the highway and nobody has done anything about it."},
		{"who": "Vik", "text": "Okay, courtyard. Bigger than my old one. Worse statues. Hah! That's a tic, not an opinion. The statues are an opinion."},
		{"who": "Vik", "text": "Somebody point me at whatever's hardest. I've been in a car for three hours and I need to break a sweat or a window."},
	],
	"lali": [
		{"text": "Wrenfield Academy, drop-off day. It's rained since the airport, and the light is flat and grey and doing nobody any favours."},
		{"who": "Lali", "text": "Okay. Wet hair, grey light, a uniform that fits like a rumour. Nobody take any pictures until at least Thursday."},
		{"who": "Lali", "text": "The glass in that door is throwing the lamp back gold, though. That part's pretty. I could do something with that."},
	],
}

const ABE := {
	"teo": [
		{"who": "Abe Falk", "text": "You must be Mateo! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Teo", "text": "Stop."},
		{"who": "Abe Falk", "text": "...Huh. Nobody's ever taken me up on that. Short version, then: Pod 8, the boathouse. Atrium, east corridor, follow the smell."},
		{"who": "Teo", "text": "What smell?"},
		{"who": "Abe Falk", "text": "You'll know. Also, the Ushers have your bags. Don't try to take one back. They get their feelings hurt."},
		{"who": "Teo", "text": "The robots have feelings."},
		{"who": "Abe Falk", "text": "They have something. Mostly it comes out as helping. Write this down: they mean well."},
		{"who": "Teo", "text": "That's what people say right before the bad part."},
		{"who": "Abe Falk", "text": "Smart kid. Write it down anyway."},
	],
	"imani": [
		{"who": "Abe Falk", "text": "You must be Imani! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Imani", "text": "Your lanyard's upside down."},
		{"who": "Abe Falk", "text": "Has been since August. I fixed it once and three people asked if I was okay. You're Pod 8. The boathouse."},
		{"who": "Imani", "text": "The map says the boathouse is storage."},
		{"who": "Abe Falk", "text": "It was. Then we enrolled eight more of you than we have rooms. Now it's storage with bunks."},
		{"who": "Imani", "text": "That isn't reassuring."},
		{"who": "Abe Falk", "text": "No, but it's accurate, and I had a feeling you'd take accurate. The Ushers have your bags. Let them. They mean well. Write that down."},
	],
	"june": [
		{"who": "Abe Falk", "text": "You must be June! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "June", "text": "Oh, I won't. If you're talking, I'm not, and that's better for everybody. Is your porch light supposed to flicker?"},
		{"who": "Abe Falk", "text": "It's been doing that since spring."},
		{"who": "June", "text": "Loose neutral, probably. I could... no. First day. I'm not fixing the school on the first day."},
		{"who": "Abe Falk", "text": "Second day's wide open. You're Pod 8, the boathouse. Atrium, east corridor. The Ushers took your bags."},
		{"who": "June", "text": "Took them where? Do they give them back? Is there a ticket?"},
		{"who": "Abe Falk", "text": "No ticket. They mean well. Write that down. It'll save you some worrying."},
		{"who": "June", "text": "It will not. But I'll write it down."},
	],
	"bo": [
		{"who": "Abe Falk", "text": "You must be Bo! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Bo", "text": "Don't worry about it. People who say that usually have the good information."},
		{"who": "Abe Falk", "text": "...I'm going to enjoy you. Pod 8. The boathouse. Through the atrium, east corridor."},
		{"who": "Bo", "text": "A boathouse. Is there a boat?"},
		{"who": "Abe Falk", "text": "There was."},
		{"who": "Bo", "text": "See, that's a whole story and you walked right past it. I respect that."},
		{"who": "Abe Falk", "text": "The Ushers have your bags. Let them. They mean well. Write that down."},
		{"who": "Bo", "text": "Everybody means well. It's the follow-through. But sure."},
	],
	"tamsin": [
		{"who": "Abe Falk", "text": "You must be Tamsin! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Tamsin", "text": "You've a welcome pack under your arm with my name on. Can you just tell me what's in it?"},
		{"who": "Abe Falk", "text": "Gladly. Forty pages. Short version: Pod 8, the boathouse, through the atrium and down the east corridor. Meals are loud. That's it."},
		{"who": "Tamsin", "text": "That's forty pages?"},
		{"who": "Abe Falk", "text": "Thirty-eight of it is fire exits. The Ushers have your bags, by the way. Let them. They mean well. Write that down."},
		{"who": "Tamsin", "text": "I'll remember it. That's how I do it."},
		{"who": "Abe Falk", "text": "Even better."},
	],
	"jonah": [
		{"who": "Abe Falk", "text": "Jonah. Hey. I'm supposed to do the whole speech. You want the speech?"},
		{"who": "Jonah", "text": "Could you do it like I'm anyone? Like you don't know me."},
		{"who": "Abe Falk", "text": "You must be Jonah! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Jonah", "text": "...Thanks."},
		{"who": "Abe Falk", "text": "Pod 8. The boathouse. Atrium, east corridor. And no, nobody put you there on purpose. I checked."},
		{"who": "Jonah", "text": "He'd say everything's on purpose."},
		{"who": "Abe Falk", "text": "He would. The Ushers have your bags. They mean well. Write that down. Yes, you too."},
	],
	"vik": [
		{"who": "Abe Falk", "text": "You must be Viktor! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Vik", "text": "Vik. Viktor's my grandfather, and he'd tell you so himself. Hah! Ignore that one. It's not about you."},
		{"who": "Abe Falk", "text": "Noted on both. Pod 8. The boathouse. Atrium, east corridor."},
		{"who": "Vik", "text": "Boathouse. Do we row? I'd be great at rowing. I've never rowed."},
		{"who": "Abe Falk", "text": "Nobody rows. The Ushers have your bags. Don't wrestle one for them. A kid tried last year."},
		{"who": "Vik", "text": "And?"},
		{"who": "Abe Falk", "text": "The Usher apologised the whole time. He said that was the worst part. They mean well. Write that down."},
		{"who": "Vik", "text": "I don't write things down. I'll yell it at someone later."},
	],
	"lali": [
		{"who": "Abe Falk", "text": "You must be Laleh! Abe Falk, pod advisor. Fair warning, I talk a lot. Feel free to stop me."},
		{"who": "Lali", "text": "Lali. And you've got toothpaste on your collar. Left side. It's fine, it's small, I just couldn't not."},
		{"who": "Abe Falk", "text": "That's been there since six. You're the first person who's told me. Pod 8, the boathouse. Atrium, east corridor."},
		{"who": "Lali", "text": "Is there a mirror between here and there?"},
		{"who": "Abe Falk", "text": "There's a very shiny Usher."},
		{"who": "Lali", "text": "I'll take it."},
		{"who": "Abe Falk", "text": "They've got your bags, too. Let them. They mean well. Write that down."},
	],
}

const ABE_AGAIN := [
	{"who": "Abe Falk", "text": "Still here? Atrium's through the big door. If an Usher asks how it did, be honest and be brief. I gave one detailed feedback once. We were there forty minutes."},
]

const NEWS := [
	{"text": "Today's paper, pinned under the porch and already damp. A man in a grey jacket shakes hands in front of a sign: LATTICE."},
	{"text": "WREN CLOSES RECORD ROUND. Under it, smaller: \"Second place is a kind of lying.\""},
	{"text": "Further down: KINESIS INTELLIGENCE PASSES FIELD TRIALS. MACHINES THAT REACH."},
	{"text": "Wren. Same name as the one over the gate."},
	{"text": "Below the fold, smaller and already running: NESS CANNERY TO CLOSE AFTER NINETY YEARS. Beside it, power rates on the coast are up again."},
	{"text": "The harbour in the photo is the one at the bottom of the hill. You can see the cannery's roof from the porch."},
]

const SEALED := {
	"teo": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Teo", "text": "I'm on it. I am standing on the floor right now."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "You are. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Teo", "text": "So open the door."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I can't do that while the floor is wet. I know how that sounds."},
		{"who": "Teo", "text": "Okay. Both doors shut, windows don't open, and the one with the key is being really nice about it."},
		{"who": "Teo", "text": "It doesn't want me. It wants a dry floor. Three puddles. I can do three puddles."},
	],
	"imani": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Imani", "text": "We're both inside the sealed room. With the floor."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Yes. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Imani", "text": "It isn't broken. Somebody said 'keep students off the wet floor' and it did exactly that. This is what exactly looks like."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "That's a fair description. If the floor were dry, the instruction wouldn't apply."},
		{"who": "Imani", "text": "I hate that I respect it. Fine. Three puddles."},
	],
	"june": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "June", "text": "You sealed it. With people in it. Okay. Okay. How long's the air good for in a room this size?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "The doors aren't airtight. You're safe. I should have said that first. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "June", "text": "No, that's... thank you, that helps. So it's not locked on me. It's locked on the floor."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "That's right. If the floor were dry, the instruction wouldn't apply."},
		{"who": "June", "text": "Then it's a list. Three wet places, and a drip up top feeding one of them. Start with what's making the mess. Always."},
	],
	"bo": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Bo", "text": "Hey. So I'm on the floor. Currently. The wet one."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "You are. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Bo", "text": "It happens. What would it take to get you to open up? Hypothetically. I'm a good listener."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Nothing you could say. I can't open the doors while the floor is wet. I'd like to, if that helps."},
		{"who": "Bo", "text": "It does, a little. Huh. First one I can't talk round. So the floor has to actually be dry. Disgusting. Fine."},
	],
	"tamsin": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Tamsin", "text": "You've shut us in to keep us off the floor we're stood on."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Yes. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Tamsin", "text": "Right. Not cross, just checking I'd got it. What opens the doors?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "A dry floor. The instruction wouldn't apply."},
		{"who": "Tamsin", "text": "There's cold coming off that pipe up there, dropping straight onto the middle puddle. That one won't dry while the pipe's weeping. The other two will."},
	],
	"jonah": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Jonah", "text": "That's a Lattice floor unit. Series four. They're not supposed to seal a room with people in it."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I didn't account for anyone already being inside. I'm sorry about that. You know my model."},
		{"who": "Jonah", "text": "I've seen the drawings. I'm not... it doesn't matter who I am. Can you open the door?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Not while the floor is wet. It wouldn't matter who you were. I hope that's the answer you wanted."},
		{"who": "Jonah", "text": "...It is, actually. Okay. Three puddles. Same as anyone."},
	],
	"vik": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Vik", "text": "I can just open the door. Like, with my shoulder. I've done bigger doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Please don't. You'd hurt your shoulder and the door would stay shut. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Vik", "text": "You're sorry. You're a robot and you're sorry."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I am both. If the floor were dry, I could open them."},
		{"who": "Vik", "text": "So I boil the floor. That's the assignment? Boil the floor? Hah! Best school I've ever been to."},
	],
	"lali": [
		{"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
		{"who": "Lali", "text": "This floor is a mirror right now. You know that? It's the nicest thing in here."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "It's also a slip hazard. I didn't account for anyone already being inside. I'm sorry about that."},
		{"who": "Lali", "text": "Don't be sorry, be flexible. What if I walk very carefully?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I'd still have to keep the doors sealed. I can't weigh how careful someone is. I can only see whether the floor is dry."},
		{"who": "Lali", "text": "Okay, that's fair, and also a little sad. Bye, pretty floor. Three puddles."},
	],
}

const DRY := {
	"teo": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Teo", "text": "You locked me in a room."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I did. I'll report it as my mistake. For what it's worth, you fixed it faster than I would have."},
		{"who": "Teo", "text": "...Was that an apology?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "It was meant as one."},
	],
	"imani": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Imani", "text": "You were consistent."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I was. I'm less sure than I was an hour ago that consistent is the same as right. It's my first day."},
		{"who": "Imani", "text": "...Mine too."},
	],
	"june": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "June", "text": "You did the thing you were told. I do that. It's whoever told you that ought to hear about it."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I'll include that in my report, if you don't mind being quoted."},
		{"who": "June", "text": "Oh, no. No, no. Leave my name off."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Then I'll say a student said it."},
	],
	"bo": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Bo", "text": "You were kind about it. That counts for more than you'd think."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I wasn't sure it counted for anything."},
		{"who": "Bo", "text": "Yeah. Welcome to the club."},
	],
	"tamsin": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Tamsin", "text": "Badly, yeah. But you said so, and most don't."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I'd rather know. It's my first day."},
		{"who": "Tamsin", "text": "You'll be right. Check who's in the room next time."},
	],
	"jonah": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Jonah", "text": "It's not your fault. Somebody wrote that instruction in a hurry."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Do you know who?"},
		{"who": "Jonah", "text": "...I could guess. I'm not going to."},
	],
	"vik": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Vik", "text": "Badly? That was the most fun I've had since the car. Lock me in something else."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I'd rather not. But thank you for taking it well."},
		{"who": "Vik", "text": "Hah! Anytime."},
	],
	"lali": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
		{"who": "Lali", "text": "You were honest the whole way through. People aren't, usually. You're fine."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Thank you. Your reflection is back, by the way. The far window."},
		{"who": "Lali", "text": "...Okay, I like you."},
	],
}

const PORTER := {
	"teo": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Teo", "text": "You're waiting in the entire hallway."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I am, and I see the problem. I can't leave the bags, and I can't move until I have somewhere to take them."},
		{"who": "Teo", "text": "Can't go over it. Can't go around it. And it agrees with me, which somehow makes it worse."},
		{"who": "Teo", "text": "That lift it's standing on is hydraulic, though. Oil gets cold, oil gets thick, lift comes down. Sorry, buddy."},
	],
	"imani": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Imani", "text": "For how long?"},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Until rooms are assigned. I don't know when that will be, and I'd rather say so than guess."},
		{"who": "Imani", "text": "Nobody's assigning rooms today. I checked the schedule. Twice. It'll stand there till Thursday."},
		{"who": "Imani", "text": "It's on a hydraulic lift. Cold oil thickens and the lift settles. That's not sabotage. That's weather, indoors, on purpose."},
	],
	"june": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "June", "text": "No rooms assigned, so you just... stand. In the only hallway."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I see the problem. I can't leave the bags, and I can't move until I have somewhere to take them."},
		{"who": "June", "text": "I know that feeling, mister. Hold on, though. That lift's hydraulic. Daddy's tractor does this every January. Oil gets cold, goes thick as sorghum, and the whole thing sits down."},
	],
	"bo": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Bo", "text": "What if I told you the rooms were assigned? Just now. By me."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I'd have to check, and I'd find they weren't. I'd still appreciate the attempt."},
		{"who": "Bo", "text": "Zero for two on robots today. Okay. It's standing on a lift, lifts run on oil, and oil hates the cold. Somebody back home explained that to me about a car. At length."},
	],
	"tamsin": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Tamsin", "text": "You'll be stood there a while, then."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "Until rooms are assigned. I don't know when that is, and I'd rather say so than guess."},
		{"who": "Tamsin", "text": "There's heat coming off that lift under you. Warm oil, holding you up. If the oil went cold it'd go thick, and you'd settle. Nothing personal."},
	],
	"jonah": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Jonah", "text": "It's a porter unit. It won't put the bags down, and it won't move without a destination. That's in the spec. I remember thinking it was a strange line."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "It reads differently from the inside."},
		{"who": "Jonah", "text": "The lift's hydraulic, though. Cold oil thickens. It'd lower you without breaking anything. I'd rather not break anything."},
	],
	"vik": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Vik", "text": "I could jump it."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "You couldn't. I'm sorry. I'm two and a half metres with the luggage."},
		{"who": "Vik", "text": "I could ALMOST jump it. Fine. That lift's hydraulic, right? My uncle's boat hoist seizes every winter. Cold makes the oil slow. I can do cold. I'm worse at cold. I can do it."},
	],
	"lali": [
		{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
		{"who": "Lali", "text": "You're very tall for a hallway."},
		{"who": "Usher", "tint": Color("12a87e"), "text": "I am. I can't leave the bags, and I can't move until I have somewhere to take them."},
		{"who": "Lali", "text": "The lift under you is shining like it's warm. Oil, right? Take the warm out and it goes slow and heavy. You'd come down gently. I'll be gentle."},
	],
}

## What each of them is saying behind the boathouse door.
const VOICES := {
	"vik": "All I'm saying is, if the robot wants my bag that badly, it can carry me too.",
	"imani": "Don't touch that. It's mine. They're all mine. I labelled them, and the labels have a system.",
	"bo": "My dad's a diplomat, so legally this bunk is Sweden.",
	"lali": "Nobody posts anything until I've seen it.",
	"teo": "I'm taking the bed by the door. That's not a discussion.",
	"june": "Has anybody checked what that stove's vented to? Anybody? I'll check.",
	"tamsin": "Somebody read me the rota. I'll have it by heart before you've finished.",
	"jonah": "It's fine. I'll take whichever one's left.",
}
const UNSEEN := ["Someone", "Someone else", "A third", "A fourth"]

const AT_THE_DOOR := {
	"teo": ["A room full of strangers. One door.", "...And a window. Okay. I can work with a window."],
	"imani": ["The bunks aren't level. I can see it from the door.", "I could fix it. I shouldn't. I'm going to."],
	"june": ["That door's hung crooked. Bottom hinge.", "I've got wire. First day. ...It's one hinge."],
	"bo": ["That's a lot of people being a lot.", "Okay. Deep breath. Somebody in there needs a straight man."],
	"tamsin": ["Warm room. Seven sorts of loud.", "Could be worse. Could be quiet."],
	"jonah": ["They don't know yet. For about ten more seconds, I'm just the last one in.", "...Ten good seconds. Go."],
	"vik": ["They started without me. Hah!", "That's okay. I'm very easy to catch up on."],
	"lali": ["Okay. Chin up, shoulders down. Nobody in there has seen me before.", "That's the good news and the bad news."],
}


## `known` are the ones who walked there with them, so not behind the door.
static func boathouse(id: String, short: String, known: Array) -> Array:
	var lines := [{"text": "The boathouse smells of wet cedar, old rope and low tide. There are voices behind the door. Several."}]
	for other in VOICES:
		if other != id and not known.has(other) and lines.size() < UNSEEN.size():
			lines.append({"who": UNSEEN[lines.size() - 1], "text": VOICES[other]})
	for text in AT_THE_DOOR.get(id, AT_THE_DOOR.teo):
		lines.append({"who": short, "text": text})
	return lines


## The three who come through the courtyard, the atrium and the corridor
## together. What each of them brings: June sees what is wrong with a
## thing, Imani does exactly as much as it needs, and Teo does all of it.
const TRIO := ["teo", "imani", "june"]

const _GRILLE := {"text": "The machine speaks from a grille in its chest, plainly and in no hurry."}
const _GRILLE_TEO := {"text": "The machine speaks from a grille in its chest. Half a second before each word, you already know what it will be."}

const SEALED_TRIO := [
	{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm one of the Ushers. I should tell you up front that I've sealed the doors."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "I was asked to keep students off the wet floor, and it's wet in three places. Sealing the room was the surest way I could find."},
	{"who": "Teo", "text": "I'm on it. I am standing on the floor right now."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "You are. I didn't account for anyone already being inside. I'm sorry about that."},
	{"who": "June", "text": "You sealed it. With people in it. Okay. How long's the air good for in a room this size?"},
	{"who": "Usher", "tint": Color("12a87e"), "text": "The doors aren't airtight. You're safe. I should have said that first."},
	{"who": "Imani", "text": "It isn't broken. Somebody said 'keep students off the wet floor' and it did exactly that. This is what exactly looks like."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "That's a fair description. If the floor were dry, the instruction wouldn't apply."},
	{"who": "Teo", "text": "So it doesn't want us. It wants a dry floor. Three puddles. We can do three puddles."},
]
const DRY_TRIO := [
	{"who": "Usher", "tint": Color("12a87e"), "text": "The floor's dry, so I've opened the east door. Thank you. I think I handled that badly, and I'd like to know if you agree."},
	{"who": "Teo", "text": "You locked us in a room."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "I did. I'll report it as my mistake. For what it's worth, the three of you fixed it faster than I would have."},
	{"who": "June", "text": "You did the thing you were told. It's whoever told you that ought to hear about it. ...Leave my name off."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "Then I'll say a student said it."},
	{"who": "Imani", "text": "You were consistent."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "I was. It's my first day."},
	{"who": "Imani", "text": "...Mine too."},
]
const PORTER_TRIO := [
	{"who": "Usher", "tint": Color("12a87e"), "text": "Hello. I'm delivering luggage to student rooms, but no rooms have been assigned yet. So I'm waiting here until they are."},
	{"who": "Teo", "text": "You're waiting in the entire hallway."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "I am, and I see the problem. I can't leave the bags, and I can't move until I have somewhere to take them."},
	{"who": "Imani", "text": "Nobody's assigning rooms today. I checked the schedule. It'll stand there till Thursday."},
	{"who": "June", "text": "I know that feeling, mister. Hold on, though. That lift's hydraulic. Daddy's tractor does this every January. Oil gets cold, and the whole rig sits right down."},
	{"who": "Imani", "text": "That's not sabotage. That's weather. Indoors. On purpose."},
	{"who": "Teo", "text": "I can do cold. Sorry, buddy."},
]
## Said in passing, while the floor is being dried: each of the three, once.
const BURST := "Teo: \"All of it at once. It costs you, but it's quick.\""
const JOINT := "June: \"I'm bailing a boat with a hole in it. Look up. That joint's what's making the mess.\""
const FREEZE := "Imani: \"Just the joint. One inch of pipe. There. It's stopped.\""
const LIFT_DOWN := "June: \"I'll come back with a room number, mister. I'm writing it down.\""


static func sealed(id: String) -> Array:
	var lines: Array = [_GRILLE_TEO if id == "teo" else _GRILLE]
	return lines + (SEALED_TRIO if TRIO.has(id) else (SEALED[id] as Array).slice(1))


static func dry(id: String) -> Array:
	return DRY_TRIO if TRIO.has(id) else pick(DRY, id)


static func porter(id: String) -> Array:
	return PORTER_TRIO if TRIO.has(id) else pick(PORTER, id)


## The boathouse, the first evening: what each of them says when someone
## comes over, and where they are when it happens.
const AT_HOME := {
	"teo": {"at": Vector3(0.2, 0, -2.2), "yaw": 1.6},
	"imani": {"at": Vector3(2.3, 0, 1.9), "yaw": -0.4},
	"june": {"at": Vector3(-3.4, 0, -2.9), "yaw": -1.7},
	"bo": {"at": Vector3(4.5, 0, -1.7), "yaw": 1.2},
	"tamsin": {"at": Vector3(-1.2, 0, -2.9), "yaw": 2.6},
	"jonah": {"at": Vector3(-6.2, 0, 1.7), "yaw": 1.1},
	"vik": {"at": Vector3(2.4, 0, -1.4), "yaw": 1.4},
	"lali": {"at": Vector3(-4.6, 0, -3.2), "yaw": 2.9},
}
const MEET := {
	"teo": [
		{"text": "He's picked the bunk nearest the door and sat down with his back in the corner. His shoes are on the blanket."},
		{"who": "Teo", "text": "This one's taken. It's not a discussion."},
		{"who": "Teo", "text": "...Teo. Two windows, by the way. Both of them open. I checked."},
	],
	"imani": [
		{"text": "She's on her knees by a bunk with a folded bit of cardboard, and doesn't look as if she's enjoying it."},
		{"who": "Imani", "text": "The floor slopes to the water and nobody shimmed the legs. I've done four. Don't move yours."},
		{"who": "Imani", "text": "Imani. If something of yours has been straightened, that was me. I can't not."},
	],
	"june": [
		{"text": "There's a pair of boots behind the stove. The rest of her comes out backwards, with wire in her teeth."},
		{"who": "June", "text": "Flue collar was loose. It isn't now. The smoke goes out and we stay in."},
		{"who": "June", "text": "June. If anything rattles in the night, come get me. I'll be awake anyhow, listening to it rattle."},
	],
	"bo": [
		{"who": "Bo", "text": "Careful. My dad's a diplomat, so legally this bunk is Sweden. You'll need a visa."},
		{"text": "He looks at your face while he says it, the way people look at a kettle."},
		{"who": "Bo", "text": "Bo. The visa's one biscuit. I've been here twenty minutes and I already know where the kitchen is."},
	],
	"tamsin": [
		{"text": "She's leaning on the wall by the stove with her eyes shut. She turns her head before you've said anything."},
		{"who": "Tamsin", "text": "It's easier like this. The stove hums and that water door rings. With my eyes open there's all of you as well."},
		{"who": "Tamsin", "text": "Tamsin. I asked who was on which bunk and nobody heard. It's all right. I'll ask again when it's quieter."},
	],
	"jonah": [
		{"text": "He's standing next to a trunk as if he's looking after it for someone. The tag on it says WREN, in clean black capitals."},
		{"who": "Jonah", "text": "Jonah. ...Yes. That Wren. I asked to be put in at random, same as everyone. Mr. Falk checked."},
		{"who": "Jonah", "text": "I'll take whichever bunk's left. It's fine."},
	],
	"vik": [
		{"text": "He's the biggest person in the room by some way, and he has his feet up on somebody's footlocker."},
		{"who": "Vik", "text": "If the robot wants my bag that badly, it can carry me too. Hah! That last bit's a tic. You'll stop hearing it."},
		{"who": "Vik", "text": "Vik. Not Viktor. Pick a bunk. They're all terrible. I love it here."},
	],
	"lali": [
		{"text": "She's by the window with a hand mirror. She has seen all of you in it already."},
		{"who": "Lali", "text": "Nobody posts anything until I've seen it. Not the bunks, not the stove, and especially not me."},
		{"who": "Lali", "text": "Lali. This is going to be exhausting. I'm so happy."},
	],
}
## The same, between the three who have already been locked in a room.
const MEET_AGAIN := {
	"teo": [
		{"who": "Teo", "text": "You. From the lobby."},
		{"who": "Teo", "text": "...That went okay. In there. Three puddles. I'm Teo. I'm also by the door, and I'm staying by it."},
	],
	"imani": [
		{"who": "Imani", "text": "You were in the atrium. I didn't say my name. It's Imani. There was a floor to dry first."},
		{"who": "Imani", "text": "These bunks aren't level. I've done four. Yours is next, so don't put anything on it."},
	],
	"june": [
		{"text": "She comes out from behind the stove backwards, with wire in her teeth."},
		{"who": "June", "text": "Oh, it's you! I never said. June. I wired the flue. The smoke goes out and we stay in."},
		{"who": "June", "text": "I've got to find out that Usher's room number. It's on my list. It's eleven things long, my list."},
	],
}
const MET_AGAIN := {
	"teo": "Still by the door. Still not a discussion.",
	"imani": "Six. Two to go.",
	"june": "It isn't rattling. I'd know.",
	"bo": "Your visa's still good. I'm very lenient.",
	"tamsin": "You're all a bit quieter now. It's nice.",
	"jonah": "I got the one at the end. It's fine. Really.",
	"vik": "Hah! Still here. So am I.",
	"lali": "Don't move, the light's good there. ...Okay. You can move.",
}
## Once everyone has been met.
const EVERYONE := [
	{"who": "Vik", "text": "So that's all of us. Worst room in the school, and the owner's kid's in it with us. That's a flat tire on a limo."},
	{"text": "It's a silly joke. Somebody laughs, and then somebody else does, and one of them is Jonah."},
]
const WARMED := "Tamsin: \"There. It's stopped sulking. Hear that?\""
const WARMED_AS := "It settles into a low, even hum. Now it's in tune."

## What the bunk says before it is slept in, and the night.
static func night(warm: bool) -> Array:
	return [
		{"text": "Mr. Falk comes down at ten. He counts heads from the door, says good night, and turns out the lamps himself."},
		{"text": "The night Usher will look in every two hours, he says, as if that's a comfort. It is, slightly."},
		{"text": "The stove ticks, and %s. The harbour knocks at the big doors. Nobody says anything, and nobody's asleep." % ("the whole room is warm to the far wall" if warm else "the far end of the room stays cold")},
	]


## The Planner's people, with who has been met and who hasn't.
static func pod(cast: Dictionary, order: Array, met: Callable) -> Array:
	var rows: Array = [POD[0]]
	for id in order:
		rows.append({"title": str(cast[id].name), "about": str(cast[id].line) if met.call(id) else "Not met yet."})
	return rows + POD.slice(1)


const HOLLIS_SAYS := {"who": "Mr. Hollis", "tint": Color("a5452f")}
const HOLLIS := [
	{"text": "A bald, bowlegged man comes down the iron steps, wiping his hands and in no hurry about it. HOLLIS, says the pocket of his coveralls, in thread that used to be red."},
	{"who": "Mr. Hollis", "tint": Color("a5452f"), "text": "First day, is it? Mind your feet, and nobody touches a red wheel. That's the whole of the rules."},
	{"who": "Mr. Hollis", "tint": Color("a5452f"), "text": "I started here at nineteen, shovelling coal. These are the girls. The green fella with the mop is one of the new lads. I'm polite to both."},
	{"who": "Mr. Hollis", "tint": Color("a5452f"), "text": "There's four of us walk the pipes. If they ever put you on evening duty, you'll meet the rest."},
]
const HOLLIS_AGAIN := [
	{"who": "Mr. Hollis", "tint": Color("a5452f"), "text": "Listen to that one. No, the other one. That trap'll want changing by next week. You get so you can hear it."},
]

## The engine house is down the cellar steps from the yard. It belongs to
## later in the year, and is open now for anyone who goes looking.
const ENGINE_HOUSE := [
	{"text": "Down the cellar steps the rain stops and the noise starts. Three boilers, two engines, and every pipe in the school coming home to one room."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "Good morning. Nobody's expected down here until spring term, so I don't have a greeting for it. That one was improvised."},
	{"who": "Usher", "tint": Color("12a87e"), "text": "The upper door is sealed while the floor is wet. I should tell you the floor has always been wet. I've stopped taking it personally."},
]

const WINDED := [
	{"text": "Too much, too fast. The room tips sideways and politely leaves."},
	{"who": "Nurse Brandt", "text": "First day, before lunch. That's a school record, and I've been here nine years. Sit up slowly."},
	{"who": "Nurse Brandt", "text": "Whatever you were pushing, you were paying for part of it yourself. Next time, breathe in between. Go on, you're fine."},
]

## First period, the morning after: the drill hall, where Coach Tuala
## teaches what Excite and Draw turn into. She picks three of the pod.
const MORNING := [
	{"text": "Morning. Eight people, one bathroom, and a timetable on the door that says DRILL HALL, 8:00 in a typeface that doesn't negotiate."},
	{"text": "It doesn't say where the drill hall is. Half of Pod 8 finds it by following the noise. The other half is still looking for a second bathroom."},
]

const COACH_SAYS := {"who": "Coach Tuala", "tint": Color("2e8a7a")}
const DEX_SAYS := {"who": "Dex Marlowe", "tint": Color("3f8a52")}

const DRILL_OWN := {
	"teo": "Four rooms in a row and one door at the far end. I hate it here slightly less.",
	"vik": "I know the one where things fall over. Is there a second lesson, or do we just do that one again?",
	"tamsin": "Nobody's writing anything down. Best class so far.",
}

const DRILLED_OWN := {
	"teo": "Four of us got through a room together and nobody planned it. ...Don't make it weird.",
	"imani": "It wasn't ugly. It was unoptimised. There's a difference, and I'm writing it down.",
	"june": "Did anybody see where the little one's castor went? It's going to want that back.",
	"vik": "Hah! Every year, she said. I'm going to be so good at this.",
	"tamsin": "He gives it away with his shoulder, not his hand. I'll tell him next year. Maybe.",
}


static func _as(who: Dictionary, text: String) -> Dictionary:
	var line := who.duplicate()
	line["text"] = text
	return line


static func drill(id: String, short: String) -> Array:
	var lines := [
		{"text": "The old gymnasium. Rope, chalk, floor polish, and under all of it the smell of a machine that's been left running."},
		_as(COACH_SAYS, "Pod 8. You're late, and I'll allow it once, because nobody told you where this was. They never do. I've raised it."),
		_as(COACH_SAYS, "Yesterday you dried a floor. Well done. So can a radiator."),
		_as(COACH_SAYS, "Excite and Draw are two letters. That's the whole alphabet, and people have built an awful lot out of two letters. Today you find out what yours spell."),
		_as(COACH_SAYS, "Push and Pull. Most of you will get one and not the other. That's wiring, not a ranking, and I don't want to hear about it."),
		_as(COACH_SAYS, "You carry two things at a time. Two, and that includes Excite and Draw. Choose before you walk in, not while something's rolling at you."),
		_as(COACH_SAYS, "Sokolov-Hale. Albright-Osei. Silva. You three. The rest of you sit on that bench and work out why I picked them."),
		{"text": "She's wearing gloves. Indoors. Nobody asks."},
	]
	if DRILL_OWN.has(id):
		lines.append({"who": short, "text": DRILL_OWN[id]})
	lines.append(_as(COACH_SAYS, "Four bays. The hall tells you when you've got it right. Mostly by not hitting you."))
	return lines


const COACH := [
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "The plate wants weight on it. It isn't fussy whose, so don't be precious about it."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "Glass bends before it breaks. Cold glass skips the first part. Sokolov-Hale, that one's yours. You other two, there's a second crate."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "The droids on the floor are set to tag. Tag back. The big one's only moving boxes, so leave him be. He's had a long week."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "And if one of you can't do a thing, one of the others can. That's not a hint. That's the lesson."},
]

const COACH_AGAIN := [
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "Still here? The hall's that way. I'm a teacher, not a landmark."},
]

const CLEARED := [
	{"text": "The gate at the far end drops into the floor. Coach Tuala's voice arrives from two bays back without seeming to hurry."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "That's the floor. There's someone waiting in the ring. He's been waiting a while, so he'll have thought of things to say."},
]

const BOUT := [
	{"text": "A second-year is leaning on the ropes like he was installed with them. Varsity jacket, POD 3 on the sleeve."},
	{"who": "Dex Marlowe", "tint": Color("3f8a52"), "text": "Pod 8! The boathouse. Does it still smell like something drowned in a canoe?"},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "Dex Marlowe volunteers for this every year. Make of that what you like."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "Push and Pull, nothing else. You can't warm or chill a person worth mentioning anyway. A body's mostly warm water that's already busy."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "First one to sit down loses."},
	{"who": "Dex Marlowe", "tint": Color("3f8a52"), "text": "I don't sit down."},
	{"who": "Coach Tuala", "tint": Color("2e8a7a"), "text": "He sits down every year."},
]


static func drilled(id: String, short: String) -> Array:
	var lines := [
		{"text": "Dex sits down. He does it carefully, as if it was his idea, with one hand over his nose."},
		_as(DEX_SAYS, "By dose. You got by dose."),
		_as(COACH_SAYS, "Head forward, not back. Pinch it. You'll live. You always do."),
		_as(COACH_SAYS, "Pod 8. That was ugly, and it worked. Ugly improves. Same time tomorrow, and now you know where it is."),
	]
	if DRILLED_OWN.has(id):
		lines.append({"who": short, "text": DRILLED_OWN[id]})
	lines.append({"text": "She almost smiles. The gloves stay on."})
	return lines


## What each droid says as it shuts down, by what the hall calls it.
const DROID_DOWN := {
	"sweeper": "Shutting down. Tell the next one the floor's done.",
	"warden": "Post unattended. I'm going to feel bad about that later.",
	"chaser": "Tag. You're it. I'll just lie here.",
	"hauler": "I was only carrying things.",
}

const WINDED_AGAIN := [
	{"text": "Too much, too fast. The hall tips sideways and politely leaves."},
	{"who": "Nurse Brandt", "text": "Second day. You're going to be a regular, I can tell. Sit up slowly."},
	{"who": "Nurse Brandt", "text": "You've got friends in that hall with full lungs. Use them before you use yourself up. Go on."},
]

const WREN_SAYS := {"who": "Calder Wren", "tint": Color("7b4fe0")}
const FERRANT_SAYS := {"who": "Dr. Ferrant", "tint": Color("b9832a")}

const _WREN_1 := {"text": "A tall man in a good coat is working his way down the porch steps, one family at a time. He hasn't got an umbrella and doesn't seem to have noticed."}

## The owner, on the porch steps at drop-off. He knows every name.
const WREN_OWN := {
	"teo": [
		_WREN_1, {"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "Mateo Silva. Newark. You'd rather be Teo, I'm told."},
		{"who": "Teo", "text": "...Who told you?"},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "You did. The box on the form marked 'anything else'. Most people leave that one empty, which I've always thought was a waste of a box."},
	],
	"imani": [
		_WREN_1, {"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "Imani Okafor-Reyes. Houston. You're the one who sent the welcome letter back with corrections."},
		{"who": "Imani", "text": "There were six. Seven, if you count the map."},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "I counted the map. They're all fixed, and the man who drew it would like a word with you. Mostly to say thank you."},
	],
	"june": [
		_WREN_1, {"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "June Tackett. You came the furthest by road. Nine hours?"},
		{"who": "June", "text": "Eleven. Truck doesn't like hills."},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "Eleven. Then you've earned a hot meal more than anyone here. Tell the kitchen I said so. Actually, don't. Tell them you said so. It'll work better."},
	],
}

const WREN_REST := [
	{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "I'm Calder Wren. The name's on the gate, which is embarrassing, but the board insisted."},
	{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "One thing, and then I'll let you get dry. Nobody here is going to tell you to be less than you are. Not once. If somebody does, you come and find me."},
	{"text": "He means it. That's the strange part. Then he's on to the next family, and he knows their names too."},
	{"text": "A boy in a blazer is standing four feet from him, holding a trunk by one handle. Mr. Wren gets to him last."},
	{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "Jonah Seo-Wren. Welcome to Wrenfield."},
	{"text": "Full name. Same handshake as everyone else got."},
]

const WREN_AGAIN := [
	{"text": "He's deep in a conversation with somebody's grandmother about frost. He seems to be losing, and enjoying it."},
]


static func wren(id: String) -> Array:
	var lines: Array = WREN_OWN.get(id, [_WREN_1]).duplicate()
	lines.append_array(WREN_REST)
	return lines


const TO_CLASS := [
	{"text": "Second period is on the far side of the school, up a stair the map says isn't there. Pod 8 arrives in three instalments."},
	{"text": "Room 14. Benches, jars, a long board, and a woman writing on it who doesn't turn round."},
]

const LESSON_OWN := {
	"imani": "Harder. Okay. That isn't a method, that's a volume knob. ...Fine. I'll count it instead.",
	"jonah": "It isn't dark for me. I can keep all three going in the back of my head. I just can't talk at the same time, so nobody ask me anything.",
	"june": "I can't hold a picture either. But put the thing in front of me and my hands'll have an opinion.",
}


static func lesson(id: String, short: String) -> Array:
	var lines := [
		{"text": "Dr. Ferrant finishes her sentence before she admits anyone has come in. The sentence is HEAT IS NOT A FEELING."},
		_as(FERRANT_SAYS, "Coach Tuala teaches you to throw things. I teach you to stop. Stopping is harder, and nobody claps."),
		_as(FERRANT_SAYS, "Three flasks. Each has a mark. Bring each one to its mark and keep it there while I talk. I talk for ten seconds at a time. I'm told that's a mercy."),
		_as(FERRANT_SAYS, "Okafor-Reyes, Seo-Wren, Tackett. The rest of you, watch their hands."),
		_as(FERRANT_SAYS, "The method is simple. Close your eyes. Picture a flame the size you want. Hold the picture, and the heat follows the picture."),
		{"who": "Imani", "text": "Sorry. Picture it how?"},
		_as(FERRANT_SAYS, "In your mind's eye, Miss Okafor-Reyes."),
		{"who": "Imani", "text": "I don't... there isn't one. It's just dark in there. Is it not dark for everyone?"},
		{"text": "The room goes quiet, the way a room does when everyone in it is checking the inside of their own head."},
		_as(FERRANT_SAYS, "Then picture it harder."),
	]
	if LESSON_OWN.has(id):
		lines.append({"who": short, "text": LESSON_OWN[id]})
	return lines


const FERRANT := [
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "The brass band is where it belongs. The bead is where it is. I'd have thought the rest suggested itself."},
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "The amber one wanders first. It's barely warm, so the room wins quickly. Go back to it before you think you need to."},
]

const FERRANT_AGAIN := [
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "I've said it once. Saying it twice is how people learn not to listen the first time."},
]

const CLASS_DONE := [
	{"text": "Ten lamps over the board. Dr. Ferrant looks at them the way people look at a bus that came on time."},
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "Adequate. Tackett, your hands are doing work your head should be doing. Seo-Wren, breathe. It isn't a hostage situation."},
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "Okafor-Reyes. That was the cleanest hold I've had from a first-year. It was also not the method, so I've taken two marks off."},
	{"who": "Imani", "text": "The flask doesn't know what method I used."},
	{"who": "Dr. Ferrant", "tint": Color("b9832a"), "text": "No. But I do."},
	{"text": "Imani writes something small in the margin of her notebook and underlines it twice. June reads it upside down and decides not to mention it."},
]

const LUNCH_OWN := {
	"bo": "He wrote it on his hand. A man with his own gate, and he wrote it on his hand. I have so many questions, and they're all for the hand.",
	"vik": "He ate the stew. I watched. All of it. Hah! Either he's for real or he's really committed.",
	"tamsin": "She said three people stand at that pump all night. He wrote down 'pump'. ...Probably nothing.",
}


## What June can say to Mr. Wren. All of it is true, and all of it ends
## with him writing down the same word. What she remembers of it differs
## (see `DUTY_JUNE`). Each is [what the answer says, what follows].
const WREN_FIX := [
	["The pump. Nobody asks why it stops.", [
		{"who": "June", "text": "Number two feed pump. It's short-cycling. Somebody keeps resetting it by hand instead of finding out why, and y'all have got three people standing round it all night to do that."},
	]],
	["The valves. They're all set by guess.", [
		{"who": "June", "text": "It isn't the boilers. The valves are all set by hand, by guess, so one end of the school cooks and the other freezes. And the number two pump stalls, and three people stand round it all night to start it again."},
	]],
	["It's not my place to say, sir.", [
		{"who": "June", "text": "It's not my place to say, sir."},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "I'm asking."},
		{"who": "June", "text": "...Then it's the number two feed pump. It stalls, and there's three people standing round it all night just to start it again. Nobody's asked it why."},
	]],
]
const WREN_WHY := [
	["Who signs the check?", [
		{"who": "June", "text": "My mama'd ask who signs the check."},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "She should ask. I'd like to meet her."},
	]],
	["What about the years in between?", [
		{"who": "June", "text": "The cannery shuts this year, though. That leaves an awful lot of middle."},
		{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "It does. I don't have a good answer for the middle, and I'd be lying if I said I did. I can only try to make it shorter."},
	]],
]
## What June says that evening by the pump, by what she told him.
const DUTY_JUNE := [
	"I told him three people stood round it all night. I said it like that was the trouble with it.",
	"I told him about the valves first. All he wrote down was 'pump'. I saw him do it.",
	"I said it wasn't my place. Then he asked again, and I told him anyway.",
]


## A line that waits for an answer, from a list of [answer, what follows].
static func _asked(line: Dictionary, answers: Array) -> Dictionary:
	var asked := line.duplicate()
	asked["choices"] = answers.map(func(one: Array) -> String: return one[0])
	asked["then"] = answers.map(func(one: Array) -> Array: return one[1])
	return asked


static func lunch(id: String, short: String) -> Array:
	var lines := [
		{"text": "The dining hall. Long tables, a roof like a boat turned over, and close to two hundred people working out where they're allowed to sit."},
		{"text": "At the end of the first-year table, next to June, a tall man is eating the same stew as everyone else. It's the man from the steps."},
		_as(WREN_SAYS, "June. You were down in the boiler house before breakfast. Don't look like that, I'm not telling anyone. Mr. Hollis mentioned it, and he doesn't hand those out."),
		{"who": "June", "text": "I wasn't touching anything. Much."},
		{"text": "For the next minute, you're June."},
		_asked(_as(WREN_SAYS, "If it were yours. What would you fix first?"), WREN_FIX),
		{"text": "He takes out a pen and writes on the back of his hand. Not a phone. His hand."},
		_as(WREN_SAYS, "I'd rather be told I'm wrong by a fourteen-year-old than be wrong for another year. Thank you. Now eat something, you've earned it twice."),
		_as(WREN_SAYS, "Can I tell you what all this is for? Ten years from now, the work this school does pays every household on this coast a wage for being a household. Cannery or no cannery. I've done the sums more often than is healthy."),
		_asked({"text": "He waits, as if what June says next matters to him."}, WREN_WHY),
		{"text": "He goes back to his stew as if the conversation was the work and this is the reward. June doesn't go back to hers straight away."},
	]
	if LUNCH_OWN.has(id):
		lines.append({"who": short, "text": LUNCH_OWN[id]})
	lines.append({"text": "Your flask has been empty since yesterday. The kitchen hatch is at the far end, behind the tray racks and the arms that mind them."})
	return lines


const WREN_LUNCH := [
	{"who": "Calder Wren", "tint": Color("7b4fe0"), "text": "Don't let me keep you from the hatch. She closes it at one, and she has never once been talked out of it. I've tried. I own the hatch."},
]

const ADE_SAYS := {"who": "Ade", "tint": Color("c9772b")}


static func served(short: String) -> Array:
	return [
		{"text": "A hatch, a cloud of steam, and a kid in a kitchen apron with his hand out for the flask. There's a Wrenfield tie under the apron."},
		_as(ADE_SAYS, "Flask? Give it here. ...There. Tea, three sugars, don't argue. You look like you've had Ferrant."),
		{"who": short, "text": "Hang on. You were in the drill hall this morning. You're Pod 5."},
		_as(ADE_SAYS, "Ade Okafor. Pod 5 till two, kitchen till seven, breakfast shift from five. It comes off the fees. Don't do the face. The stew's better back here."),
		_as(ADE_SAYS, "And tell those arms I said you could come through. They won't listen. Tell them anyway, it's good for them."),
	]


const LUNCH_END := [
	{"text": "The afternoon goes badly, in a way that takes eight people."},
]

const QUIET := [
	{"text": "Free period. Teo spends it the way he spent every free period at his last school: looking for a room with two ways out."},
	{"text": "This one is on no map, which is funny, because it's full of them. Two doors. A window that opens. A radiator that works."},
	{"text": "And somebody already in the window seat, coat on, scarf on, reading nothing."},
	{"who": "Teo", "text": "...Sorry. I'll find another one."},
	{"who": "Tamsin", "text": "There isn't another one. I looked. Sit, if you're not going to talk."},
	{"who": "Teo", "text": "I'm really not."},
	{"who": "Tamsin", "text": "Good."},
	{"text": "A while goes by. It's the first quiet one all day. The radiator ticks."},
]

const QUIET_ASK := [
	{"who": "Teo", "text": "One thing, then I'll shut up. Coach said 'she' this morning and the Usher on the door said 'they'. Which is it today?"},
	{"who": "Tamsin", "text": "She, today. Mostly it's she. I'll say when it isn't."},
	{"who": "Teo", "text": "Okay."},
	{"text": "That's the whole conversation. Tamsin goes back to the window. Teo goes back to the doors."},
]

const QUIET_AGAIN := [
	{"text": "The agreement was no talking. It's a good agreement."},
]

const DUTY_OWN := {
	"tamsin": "It's humming flat. The whole room. Something in here that ought to be going round isn't.",
	"imani": "Three valves, one pump, and a card with eleven numbered steps and no step seven. I already don't trust it.",
	"june": "Okay. It's a boiler. I know boilers. I even know this one a little, which nobody needs to bring up.",
}


## `said` is what June told Mr. Wren at lunch, or -1 if nobody has heard.
static func duty(id: String, short: String, said := -1) -> Array:
	var lines := [
		{"text": "Third period was the group practical. Eight people, one kettle, eight plans. The kettle is now part of the ceiling of Room 9."},
		{"text": "So: evening duty, boiler house, one week. All eight names are on the list. Three of you drew tonight."},
		{"text": "It's warm down here, and loud in a way that settles after a minute. Yesterday three people stood round the number two pump. Tonight there's a laminated card where they stood."},
		{"who": "June", "text": "Where'd they go? There were three fellas right here. One of 'em had a thermos."},
		{"who": "Imani", "text": "It says 'crew reassigned to the glass wing, effective this morning.' It's dated. It's dated today."},
		{"who": "June", "text": "...Huh."},
		{"who": "June", "text": DUTY_JUNE[said] if said >= 0 and said < DUTY_JUNE.size() else "I only said it stalls."},
		{"text": "The thermos is still here, on the pipe where he left it. HOLLIS, in marker, on a strip of tape."},
	]
	if DUTY_OWN.has(id):
		lines.append({"who": short, "text": DUTY_OWN[id]})
	return lines


const CARD := [
	{"text": "DUTY CARD, NO. 2 FEED. Steam goes to the pump or it goes to waste. Shut both bypasses. Open the feed. Never shut all three. She has to breathe somewhere."},
	{"text": "IF SHE STALLS: do not reset by hand. Flick the starter wire warm, cold, warm, till it rings. Signed with an R."},
	{"text": "Under that, in pencil, in a different hand: 'or find out WHY.'"},
]

const ROUTED := [
	{"text": "The feed valve's handwheel has a crack right through it. Somebody has wrapped wire round the crack. It's June's wire."},
	{"who": "Imani", "text": "That isn't a repair. That's a suggestion. Let me take it off and seat it properly."},
	{"who": "June", "text": "It's holding."},
	{"who": "Imani", "text": "For now."},
	{"who": "June", "text": "That's all holding is. Hand me the pliers and quit looking at it like that."},
	{"text": "They do it together, badly. It holds. Neither of them says thank you."},
]

const PUMPING := [
	{"text": "The pump catches, coughs twice, and settles into something like a heartbeat. The door at the far end unlocks itself, as if it had been waiting to hear that."},
	{"who": "Tamsin", "text": "There. That's in tune."},
]

const DUTY_END := [
	{"text": "End of the first day of classes. Six more nights of this, and somebody still has to tell the ceiling of Room 9 they're sorry."},
	{"text": "Then it's October, and nobody can say where September went. Then it's November, and there's frost on the inside of the boathouse windows."},
]

const END := [
	{"text": "End of second period. Lunch is next, and the rumour is that somebody important eats it with the first-years."},
]

const POD := [
	{"title": "Pod 8", "about": "Eight freshmen, one boathouse. Swap to walk as anyone in the room with you."},
	{"title": "Abe Falk", "about": "Pod advisor. Talks too much, by his own account. Lanyard upside down."},
	{"title": "Calder Wren", "about": "Owns the school, and Lattice. Knew your name at the gate before you said it."},
	{"title": "Coach Tuala", "about": "Drill hall, first period. Wears gloves indoors. Nobody asks."},
	{"title": "Ade Okafor", "about": "Pod 5. Kitchen hatch after two, breakfast shift from five. Three sugars, don't argue."},
	{"title": "Mr. Hollis", "about": "Runs the boilers, and has since he was nineteen. Calls them the girls."},
	{"title": "Dr. Ferrant", "about": "Room 14, second period. Teaches stopping. Marks the method, not the flask."},
]


static func pick(lines: Dictionary, id: String) -> Array:
	return lines.get(id, lines.get("teo", []))
