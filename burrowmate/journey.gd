extends RefCounted
## A chapter is a short care session plus a distinct, untimed workshop.
const DAYS := [
	{"title":"A new home","story":"Set up a cosy nest for your new friend, then learn the four care activities.","goal":{"Feed":2,"Wash":2,"Play":2,"Nap":2},"favourite":0,"weather":"Sunny morning","decoration":"A soft rug","focus":"Try the fruit, spot the dirt, catch the toy and tap a lullaby.","workshop":"Nest builder"},
	{"title":"Berry picnic","story":"Pack a picnic within your basket budget. Try fruit and watch your friend's real reaction.","goal":{"Feed":3,"Wash":2,"Play":2,"Nap":2},"favourite":1,"weather":"Picnic in bloom","decoration":"A berry basket","focus":"Fruit choices affect needs differently; discover today's favourite.","workshop":"Picnic basket"},
	{"title":"Puddle day","story":"A muddy garden awaits. Find a dry way back to the den, then scrub the muddy spots.","goal":{"Feed":2,"Wash":3,"Play":2,"Nap":2},"favourite":2,"weather":"Gentle rain","decoration":"A yellow umbrella","focus":"Tap the dirt itself, not the clean squares.","workshop":"Garden stepping stones"},
	{"title":"The toy chest","story":"A neighbour has brought toys. Echo their little tune after hearing it, then play catch.","goal":{"Feed":2,"Wash":2,"Play":3,"Nap":2},"favourite":1,"weather":"Toy parade","decoration":"A toy chest","focus":"Watch where the bouncing ball is going.","workshop":"Toy tune"},
	{"title":"Den designer","story":"Choose your own rug and see it appear in the room. A lovely place to rest.","goal":{"Feed":2,"Wash":2,"Play":2,"Nap":3},"favourite":0,"weather":"Warm afternoon","decoration":"A window plant","focus":"Pick a rug you like. There isn't a wrong design.","workshop":"Rug studio"},
	{"title":"A windy visitor","story":"A shy visitor knocks. Read its reactions and choose how to help it feel safe.","goal":{"Feed":2,"Wash":2,"Play":2,"Nap":3},"favourite":2,"weather":"Windy garden","decoration":"A little wind chime","focus":"Care gently and listen before choosing.","workshop":"Visitor's welcome"},
	{"title":"Starlight rehearsal","story":"Practise a three-beat lantern song. Your care games earn a bronze, silver or gold day rating.","goal":{"Feed":2,"Wash":2,"Play":3,"Nap":3},"favourite":1,"weather":"Blue twilight","decoration":"A star lantern","focus":"Quality games improve the album's rating.","workshop":"Lantern rhythm"},
	{"title":"Burrow festival","story":"Plan the festival stalls for your three friends. Celebrate your own collection.","goal":{"Feed":3,"Wash":3,"Play":3,"Nap":3},"favourite":0,"weather":"Lantern festival","decoration":"Festival bunting","focus":"Make each guest feel welcome and finish your album.","workshop":"Festival seating"},
]
const FRUITS := ["Apple","Berry","Carrot"]
const FRUIT_DETAIL := ["Apple • filling", "Berry • playful, messy", "Carrot • crisp, clean"]
const RUGS := ["Rose", "Moss", "Sky"]
const RUG_COLOURS := [Color("e4b1a3"),Color("a8c0a0"),Color("a2bfd6")]
static func chapter(index: int) -> Dictionary:
	return DAYS[clampi(index,0,DAYS.size()-1)]

static func activity(care: String, day: int, count: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed=8173+day*157+count*31+care.hash()
	var sequence: Array[int]=[]
	match care:
		"Feed":
			return {"kind":"food","title":"Fruit tasting","options":FRUIT_DETAIL.duplicate(),"sequence":[chapter(day).favourite]}
		"Wash":
			while sequence.size()<3+mini(floori(float(day)/2),2):
				var spot:=rng.randi_range(0,8)
				if not sequence.has(spot): sequence.append(spot)
			return {"kind":"scrub","title":"Scrub the dirt","options":range(9),"sequence":sequence}
		"Play":
			return {"kind":"catch","title":"Catch the bouncing ball","options":["Left","Middle","Right"],"sequence":[0,1,2]}
		"Nap":
			return {"kind":"rhythm","title":"Lullaby","options":["Hum"],"sequence":[0,0,0] if day<4 else [0,0,0,0]}
	return {}

# Workshop steps are authored and choice-based. The answer never appears
# as an instruction; incorrect choices get actionable feedback and a retry.
static func workshop(day: int) -> Dictionary:
	match day:
		0: return {"kind":"choices","steps":[
			{"prompt":"The den is cold and the little one is sleepy. What belongs in its nest?","options":["Water bowl","Soft blanket","Toy train"],"correct":1,"feedback":"A soft blanket keeps it warm."},
			{"prompt":"Where should the nest go? It needs quiet, shade and a clear path.","options":["Beside noisy door","In direct sun","Quiet corner"],"correct":2,"feedback":"The corner feels safe."},
			{"prompt":"It wakes up thirsty. What should be reachable without climbing?","options":["Water bowl","Shelf toy","Tall vase"],"correct":0,"feedback":"Welcome home, little friend!"}]}
		1: return {"kind":"basket","title":"Pack three different snacks","options":["Apple (3)","Berry (2)","Carrot (2)","Pear (4)","Water (1)"],"costs":[3,2,2,4,1],"budget":6}
		2: return {"kind":"path","map":[0,1,0,0,0,1,0,1,0,0,1,0,0,0,0,0],"goal":15}
		3: return {"kind":"memory","sequence":[2,0,1,2,1],"options":["Bell","Drum","Chime"]}
		4: return {"kind":"rug","options":RUGS.duplicate()}
		5: return {"kind":"choices","steps":[
			{"prompt":"Pip flinches at the wind chime and hides. How do you greet them?","options":["Ring it louder","Sit quietly","Run toward Pip"],"correct":1,"feedback":"Pip peeks out."},
			{"prompt":"Pip's ears perk up at the smell of tea and they shiver. What helps now?","options":["Open the window","Offer warm tea","Start a chase"],"correct":1,"feedback":"Pip cups the warm mug."},
			{"prompt":"Pip reaches for a toy but looks tired. How shall you spend a little time?","options":["Gentle shared play","A noisy race","Ask them to leave"],"correct":0,"feedback":"Pip smiles and settles beside you."}]}
		6: return {"kind":"rhythm","sequence":[0,0,0,0,0],"options":["Light lantern"]}
		7: return {"kind":"choices","steps":[
			{"prompt":"Pip likes quiet corners. Nori loves music. Which stall is right for Pip?","options":["Drum stage","Quiet tea table","Bell contest"],"correct":1,"feedback":"Pip settles into a cosy seat."},
			{"prompt":"Nori wants a musical part but no loud drums. Which is the best fit?","options":["Chime stall","Drum stage","Snack table"],"correct":0,"feedback":"Nori plays a light melody."},
			{"prompt":"Momo is hungry but dislikes berries. What goes in Momo's basket?","options":["Berry cake","Berry jam","Apple slices"],"correct":2,"feedback":"Everyone has a place. Happy festival!"}]}
	return {}
