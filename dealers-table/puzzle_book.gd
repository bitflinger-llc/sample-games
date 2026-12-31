extends RefCounted
## Offline, deterministic card-logic book. No wagers, hidden odds or timers.
## The same authored exercises use the inherited target/deck for the variant.
const CHAPTERS := ["Card studio", "Ace laboratory", "Exact-sum garden", "Memory gallery", "Pattern workshop", "Mixed workshop", "Two-hand puzzles", "Deck detectives"]
const COUNT := 10
const TOTAL := 80
const TOTALS := [[2,3],[4,5],[1,4,3],[6,2,3],[9,2,5],[3,4,5,2],[2,7,1,3],[6,6,5],[1,1,5,3],[3,2,4,1,5]]
# These deliberate comparisons include zero, one, or multiple usable soft aces.
const ACES := [[1,5],[1,7],[1,8],[1,9],[1,1],[1,1,6],[1,1,9],[1,2,3,5],[1,1,1,4],[1,1,1,2,3]]
const SUMS := [
	[[2,3,4,6,7],2,[0,4]], [[1,2,4,5,7,8],2,[2,5]], [[3,4,5,6,7,8],3,[0,2,4]],
	[[2,3,5,6,7,9],3,[1,2,3]], [[2,4,5,6,8,9,1],3,[0,2,4]], [[1,3,4,5,7,8,9],3,[1,3,4]],
	[[2,3,4,5,6,7,8],4,[0,1,2,4]], [[1,2,3,4,5,6,7,8],4,[0,1,4,5]],
	[[2,3,4,5,6,7,8,9],4,[0,1,2,5]], [[1,2,3,4,5,6,7,8,9],4,[1,2,3,4]]
]
# Fixed patterns are visually revealed; player supplies the missing rank.
const PATTERNS := [
	[[1,2,3,0,5],4,"A steady step of one."],
	[[2,4,0,8,10],6,"A steady step of two."],
	[[9,8,0,6,5],7,"Steps can go down."],
	[[1,3,1,3,0,3],1,"The two-card motif repeats."],
	[[2,3,5,0,8,9],6,"Alternate steps of one and two."],
	[[1,2,4,0,7,8],5,"Alternate steps of one and two."],
	[[3,6,3,0,3,6],6,"A repeating pair."],
	[[2,4,6,8,0],10,"A steady step of two."],
	[[1,1,2,3,0,8],5,"Each rank is the sum of the previous two."],
	[[2,1,4,3,6,0,8,7],5,"Adjacent ranks trade places."]
]

static func total(values: Array, target: int) -> int:
	var sum := 0
	var aces := 0
	for raw in values:
		var n := int(raw)
		sum += n
		aces += 1 if n==1 else 0
	while aces>0 and sum+10<=target:
		sum+=10
		aces-=1
	return sum

static func card(rank: int, suit: int = 0) -> int:
	return (rank-1) + (suit%4)*13

static func coded(values: Array, phase: int) -> Array:
	var result: Array = []
	for i in values.size():
		result.append(card(int(values[i]),(i+phase)%4))
	return result

static func rank(card_code: int) -> int:
	return mini(card_code%13+1,10)

static func ranks(codes: Array) -> Array:
	var result: Array = []
	for c in codes:
		result.append(rank(c))
	return result

static func options(answer: int, maximum: int, seed: int, alternatives: Array = []) -> Array:
	var choices: Array = [answer]
	for alt in alternatives:
		if alt!=answer and not choices.has(alt) and choices.size()<4: choices.append(alt)
	for delta in [1,-1,2,-2,10,-10,3,-3]:
		var v := answer+int(delta)
		if choices.size()<4 and v>=0 and v<=maximum and not choices.has(v):
			choices.append(v)
		if choices.size()==4:break
	var rng := RandomNumberGenerator.new()
	rng.seed=seed
	for i in range(choices.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var t = choices[i]
		choices[i]=choices[j]
		choices[j]=t
	return choices

static func puzzle(index: int, target: int, deck_rank: int = 13) -> Dictionary:
	var max_rank:=mini(10,deck_rank)
	var chapter := clampi(index/COUNT,0,CHAPTERS.size()-1)
	var n := posmod(index,COUNT)
	# Final chapter revisits distinct hard tasks, with different ordering and
	# visible clue values rather than replaying an identical random sitting.
	var kind := chapter
	var variant := n
	if chapter==5:
		kind=[2,6,1,7,3,2,6,3,7,2][n]
		variant=(n+4)%COUNT
	var phase := index+target
	var p := {"kind":"total","cards":[],"answer":0,"choices":[],"hint":"","prompt":"","pick":0,"goal":0,"required_suits":0,"other_goal":0,"budget":0}
	if kind==0 or kind==1:
		var vals: Array=(TOTALS if kind==0 else ACES)[variant].duplicate()
		if chapter==5:vals.append(2 if n%2==0 else 3)
		for k in vals.size():vals[k]=mini(vals[k],max_rank)
		p.cards=coded(vals,phase)
		var hard: int=vals.reduce(func(a,b):return a+b,0)
		var readings: Array=[]
		for i in range(1,vals.count(1)+1): readings.append(hard+10*i)
		readings.append(hard)
		p.answer=hard if kind==0 else total(vals,target)
		var alternate: Array=[]
		if kind==1 and not readings.is_empty():
			# Nearest distinct ace interpretation first, including over-target totals.
			readings.sort_custom(func(a,b):return abs(a-p.answer)<abs(b-p.answer))
			for v in readings:
				if v!=p.answer: alternate.append(v)
		p.choices=options(p.answer,65,phase,alternate)
		p.prompt="Add the ranks (A = 1). What is their sum?" if kind==0 else "Best total %d or less, with each ace as 1 or 11?"%target
		p.hint="Add the ranks; A counts as one here." if kind==0 else "Add using A = 1, then add ten for each ace only if it stays at or below the target."
	elif kind==2:
		var spec: Array=SUMS[variant]
		var vals: Array=spec[0].duplicate()
		if chapter==5: vals.reverse()
		for k in vals.size():vals[k]=mini(vals[k],max_rank)
		var selected: Array=[]
		for i in spec[2]: selected.append(vals[i])
		p.kind="sum"
		p.cards=coded(vals,phase)
		p.pick=spec[1]
		# This is arithmetic: in exact-sum exercises an ace means one.
		p.answer=selected.reduce(func(a,b):return a+b,0)
		p.goal=p.answer
		p.prompt="Pick exactly %d cards that add to %d."%[p.pick,p.goal]
		p.hint="All cards are visible. In this exercise A is 1; any combination with the exact sum works."
		# Advanced exact-sum puzzles introduce a second independent constraint:
		# the chosen cards must include particular visible suits. Derive the
		# required suits from a known solution, so every puzzle is feasible.
		if variant>=5 or chapter==5:
			p.required_suits=0
			for i in spec[2].slice(0,2):
				p.required_suits |= 1 << int(p.cards[i]/13)
			var names: Array[String]=[]
			for suit in 4:
				if p.required_suits & (1<<suit):names.append(["hearts","diamonds","spades","clubs"][suit])
			p.prompt+=" Include "+ " and ".join(names)+"."
			p.hint="A is 1. Check the sum AND the requested suits; any matching set works."
	elif kind==3:
		var pairs := mini(3+variant/2+(1 if chapter==5 else 0),8)
		p.kind="memory"
		var d: Array=[]
		for i in pairs:
			var v:=1+posmod(i+phase,maxi(1,max_rank))
			d.append(card(v,i%4))
			d.append(card(v,(i+2)%4))
		var rng:=RandomNumberGenerator.new()
		rng.seed=701+phase*17
		for i in range(d.size()-1,0,-1):
			var j:=rng.randi_range(0,i)
			var t=d[i]
			d[i]=d[j]
			d[j]=t
		p.cards=d
		p.budget=pairs*2
		p.prompt="Turn over matching ranks. Find all %d pairs."%pairs
		p.hint="Match the rank, not the suit. No timer; take your time."
	elif kind==4:
		var spec: Array=PATTERNS[variant]
		p.kind="pattern"
		p.cards=[]
		for v in spec[0]:
			p.cards.append(-1 if int(v)==0 else card(int(v),phase))
		p.answer=spec[1]
		p.choices=options(p.answer,10,phase)
		p.prompt="Which rank belongs in the blank?"
		p.hint=spec[2]
	elif kind==6:
		# Divide a visible rack into two hands. Both hands must satisfy their
		# own arithmetic and suit condition; later racks have eight cards.
		var racks: Array=[
			[1,2,4,5,6,7], [2,3,4,6,7,8], [1,3,4,5,8,9],
			[2,3,5,7,8,9], [1,2,3,4,5,6,7,8], [2,4,5,6,7,8,9,10],
			[1,2,4,5,6,7,9,10], [1,3,4,5,6,8,9,10],
			[2,3,4,5,7,8,9,10], [1,2,3,5,6,8,9,10]]
		var vals: Array=racks[n].duplicate()
		if chapter==5:vals=([2,2,4,6,7,9] if n==1 else [1,3,3,4,6,8,9,10]).duplicate()
		for i in vals.size(): vals[i]=mini(vals[i],max_rank)
		p.cards=coded(vals,phase)
		p.kind="sum"
		p.pick=vals.size()/2
		var first: Array=[]
		var second: Array=[]
		for i in vals.size():
			if i%2==0: first.append(vals[i])
			else: second.append(vals[i])
		p.goal=first.reduce(func(a,b):return a+b,0)
		p.other_goal=second.reduce(func(a,b):return a+b,0)
		p.required_suits=1<<int(p.cards[2 if n%2 else 0]/13)
		p.other_suits=1<<int(p.cards[3 if n%2 else 1]/13)
		p.prompt="Split the rack: pick %d totaling %d; rest total %d. Pick %s; leave %s."%[p.pick,p.goal,p.other_goal,["hearts","diamonds","spades","clubs"][int(p.cards[2 if n%2 else 0]/13)],["hearts","diamonds","spades","clubs"][int(p.cards[3 if n%2 else 1]/13)]]
		p.hint="A is 1. Both hands need the named suit; selected cards are the first hand."
	elif kind==7:
		# Detectives compare actual deck ranks. No odds or betting.
		p.kind="total"
		var a:=1+posmod(n*3+phase,maxi(1,max_rank))
		var b:=1+posmod(n*5+2,maxi(1,max_rank))
		var c:=1+posmod(n*7+1,maxi(1,max_rank))
		p.cards=coded([a,b,c],phase)
		deck_rank=maxi(1,deck_rank)
		match n:
			0:
				p.cards=coded([1,deck_rank],phase)
				p.answer=4*maxi(0,13-deck_rank)
				p.prompt="This deck has %d ranks, four suits. How many cards are missing compared with 52?"%deck_rank
				p.hint="Compare 52 with four times the deck rank count."
			1:
				p.answer=deck_rank*4-3
				p.prompt="Four suits, ranks 1–%d. These 3 cards are removed. How many remain?"%deck_rank
				p.hint="Multiply ranks by four, then subtract three."
			2:
				p.cards=coded([7,2,4],phase)
				p.answer=4
				p.prompt="The middle rank in increasing order is the clue. Which rank is neither largest nor smallest?"
				p.hint="Sort the three numbers from low to high."
			3:
				p.cards=coded([2,4,7],phase)
				p.cards.reverse()
				p.answer=3
				p.prompt="Subtract the middle rank from the highest rank. Which number is the difference?"
				p.hint="Highest is 7 and middle is 4."
			4:
				p.cards=coded([8,2,5],phase)
				p.answer=5
				p.prompt="One rank is halfway between the other two. Which is it?"
				p.hint="Its distance to the lowest and highest is equal."
			5:
				p.cards=[card(deck_rank,0),card(deck_rank,1)]
				p.answer=deck_rank*2
				p.prompt="This deck has %d ranks in every suit. How many red cards (hearts and diamonds) are in it?"%deck_rank
				p.hint="Two red suits, each with the same number of ranks."
			6:
				p.cards=coded([7,9,1,4],phase)
				p.answer=7
				p.prompt="One rank is odd, greater than 4, and less than 9. Which matches all three clues?"
				p.hint="Discard any rank that fails even one clue."
			7:
				p.cards=coded([2,6,9],phase)
				p.answer=8
				p.prompt="The missing rank plus the middle rank is 14. What rank is missing?"
				p.hint="Subtract the middle rank from 14."
			8:
				p.cards=coded([2,4,6,8],phase)
				p.answer=2
				p.prompt="How many distinct two-card sets add to 10? Count each pair only once."
				p.hint="2 + 8 and 4 + 6; reversing their order does not make a new pair."
			9:
				p.cards=[card(deck_rank,0),card(deck_rank,1),card(deck_rank,2),card(deck_rank,3)]
				p.answer=maxi(0,deck_rank-10)*4
				p.prompt="Ranks 11–13 are picture cards. With ranks 1–%d and four suits, how many picture cards are present?"%deck_rank
				p.hint="Count only ranks above 10, then multiply by four."
		if chapter==5:
			if n==3:
				p.cards=coded([6,2,9,4],phase)
				p.answer=6
				p.prompt="One rank is even, greater than 4 and less than 9. Which matches all clues?"
				p.hint="Discard any rank that fails even one condition."
			else:
				p.cards=coded([7,1,3,8],phase)
				p.answer=10
				p.prompt="Add the lowest rank and highest rank, then add 1. What code do you get?"
				p.hint="Use the extremes, not the middle two."
		p.choices=options(p.answer,65,phase)
	return p

static func selected_suits(cards: Array, selected: Array) -> int:
	var mask:=0
	for i in selected:mask|=1<<int(cards[i]/13)
	return mask

static func suits_fit(p: Dictionary, selected: Array) -> bool:
	if selected_suits(p.cards,selected) & int(p.required_suits)!=int(p.required_suits):return false
	if p.get("other_goal",0)>0:
		var other: Array=[]
		var total:=0
		for i in p.cards.size():
			if not selected.has(i):
				other.append(i)
				total+=rank(p.cards[i])
		return total==int(p.other_goal) and selected_suits(p.cards,other)&int(p.other_suits)==int(p.other_suits)
	return true
