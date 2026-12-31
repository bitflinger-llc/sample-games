extends RefCounted
## A separate, untimed activity book. Each chapter unlocks three different
## puzzles: matching cards, a logic arrangement and a little route to plan.
## Only completed puzzles are journalled; returning to the den never advances
## its clock or spends needs. Each day's distinct theme carries through.
const OBJECTS := [
	["Rug","Bowl","Pillow","Toy","Lamp","Leaf","Cup","Star"],
	["Apple","Berry","Carrot","Pear","Basket","Cup","Nut","Flower"],
	["Star","Heart","Moon","Drop","Cloud","Boot","Soap","Leaf"],
	["Ball","Bell","Kite","Train","Drum","Block","Boat","Button"],
	["Plant","Lamp","Mat","Clock","Vase","Book","Cushion","Frame"],
	["Scarf","Cup","Chime","Leaf","Feather","Nest","Hat","Mug"],
	["Moon","Comet","Star","Lantern","Cloud","Spark","Drum","Bell"],
	["Bunting","Cookie","Gift","Crown","Ribbon","Flower","Flag","Cake"],
]
const THEMES := ["Welcome gifts","Picnic basket","Rainy day","Toy shelf","Den design","Windy visitor","Night sky","Festival fair"]
const BLOCKS := [
	[8,9,14,19,20,22],[7,10,13,16,22,24],[6,10,14,15,20,25],[8,12,14,16,19,21],
	[7,9,13,16,19,23],[6,8,14,16,21,25],[7,11,13,17,19,23],[9,12,14,17,20,25],
]
const TREATS := [
	[5,18,29],[4,21,29],[5,18,27],[4,17,28],[5,18,29],[4,19,29],[5,18,28],[5,18,29],
]
const SHELF := [[[3,2,1,0],[["between",1,0,3],["apart",1,3],["left",1,0]]],[[1,0,3,2],[["between",3,0,2],["between",0,1,3],["left",1,0]]],[[0,3,1,2,4],[["between",2,0,4],["between",1,0,2],["between",3,0,1],["left",0,2]]],[[4,2,3,0,1],[["between",2,0,4],["between",0,1,4],["apart",0,2],["left",4,1]]],[[0,4,1,3,2],[["between",3,2,4],["between",4,0,3],["apart",3,4],["left",4,1]]],[[1,2,0,4,3,5],[["between",2,1,3],["between",3,1,5],["between",0,2,3],["apart",0,3],["left",2,0]]],[[4,3,5,0,2,1],[["between",5,2,4],["between",3,4,5],["between",2,1,5],["between",0,2,5],["left",3,0]]],[[1,2,5,4,0,3],[["between",4,0,5],["between",0,3,4],["between",5,1,3],["between",2,1,5],["left",1,2]]]]
const PICTURES := [
	"0010001110111111010110101",
	"0010001010111111111101110",
	"0111011111001000010100011",
	"1000011000111101100010000",
	"0010010101011100010001110",
	"1110001100111111111101110",
	"0010001110111110111000100",
	"0101011111011100010011111",
]
const LAMPS := [12813, 42604, 42911, 17139, 50324, 48009, 56638, 37741]
const LAMP_PAR := [4,4,5,5,6,6,7,7]
var picture := ""
var marks: Dictionary={}
var marking_empty:=false
var row_clues: Array[String]=[]
var col_clues: Array[String]=[]
var lamps:=0
var par := 0
var day := 0
var stage := 0
var pairs: Array = []
var matched: Dictionary = {}
var first := -1
var second := -1
var reveal := 0.0
var tokens: Array = []
var answer: Array = []
var arranged: Array = []
var clues: Array = []
var cell := 0
var picked: Dictionary = {}
var moves := 0
var done := false
var notice := ""

func start(which: int, puzzle: int) -> void:
	day=clampi(which,0,7)
	stage=clampi(puzzle,0,4)
	pairs.clear()
	matched.clear()
	first=-1
	second=-1
	reveal=0.0
	tokens.clear()
	answer.clear()
	arranged.clear()
	clues.clear()
	cell=0
	picked.clear()
	moves=0
	done=false
	notice=""
	picture=""
	marks.clear()
	row_clues.clear()
	col_clues.clear()
	marking_empty=false
	lamps=0
	var rng := RandomNumberGenerator.new()
	rng.seed=4217+day*137+stage*71
	var items: Array = OBJECTS[day]
	if stage==0:
		for i in (6 if day<4 else 8):
			pairs.append(i)
			pairs.append(i)
		_shuffle(pairs,rng)
	elif stage==1:
		for i in (4 if day<2 else (5 if day<5 else 6)):
			tokens.append(i)
		answer=SHELF[day][0].duplicate()
		for clue in SHELF[day][1]:
			var a: String=items[clue[1]]
			var b: String=items[clue[2]]
			match clue[0]:
				"left": clues.append("%s is somewhere left of %s."%[a,b])
				"apart": clues.append("%s is not next to %s."%[a,b])
				"next": clues.append("%s is next to %s."%[a,b])
				"middle": clues.append("%s is not at either end."%a)
				"end": clues.append("%s is at one end."%a)
				"between": clues.append("%s is somewhere between %s and %s."%[a,b,items[clue[3]]])
	elif stage==2:
		par=route_par()
		notice="Collect three stars and return in %d moves."%par
	elif stage==3:
		picture=PICTURES[day]
		for i in 5:
			var row: String=picture.substr(i*5,5)
			var col: String=""
			for j in 5: col+=picture[j*5+i]
			row_clues.append(_line_clue(row))
			col_clues.append(_line_clue(col))
		notice="Number groups describe filled runs; leave a gap between groups."
	elif stage==4:
		lamps=LAMPS[day]
		par=LAMP_PAR[day]+(2 if day<4 else 1)
		notice="Light every lantern. A tap toggles its cross of neighbours."

static func _line_clue(line: String) -> String:
	var nums: Array[String]=[]
	var n:=0
	for ch in line:
		if ch=="1":n+=1
		elif n>0:
			nums.append(str(n))
			n=0
	if n>0:nums.append(str(n))
	return "0" if nums.is_empty() else " ".join(nums)

static func lamp_toggle(i: int) -> int:
	var mask:=1<<i
	for j in [i-1,i+1,i-4,i+4]:
		if j>=0 and j<16 and absi(i%4-j%4)+absi(i/4-j/4)==1:
			mask|=1<<j
	return mask


func route_par() -> int:
	# Shortest route in (cell, collected-bitset) space, with two extra
	# moves on early pages as a teaching allowance.
	var queue: Array[Vector3i]=[Vector3i(0,0,0)]
	var seen: Dictionary={Vector2i(0,0):true}
	while not queue.is_empty():
		var node: Vector3i=queue.pop_front()
		if node.x==0 and node.y==7: return node.z+(2 if day<3 else 0)
		for n in [node.x-1,node.x+1,node.x-6,node.x+6]:
			if n<0 or n>=30 or BLOCKS[day].has(n): continue
			if absi(n%6-node.x%6)+absi(n/6-node.x/6)!=1: continue
			var mask:=node.y
			var star: int=TREATS[day].find(n)
			if star>=0: mask|=1<<star
			var key:=Vector2i(n,mask)
			if seen.has(key): continue
			seen[key]=true
			queue.append(Vector3i(n,mask,node.z+1))
	return 60


func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var temp: Variant = values[i]
		values[i]=values[j]
		values[j]=temp

func update(delta: float) -> void:
	if reveal>0:
		reveal-=delta
		if reveal<=0:
			first=-1
			second=-1
			notice=""

func pick(i: int) -> void:
	if done:
		return
	var items: Array = OBJECTS[day]
	match stage:
		0:
			if i<0 or i>=pairs.size() or matched.has(i) or reveal>0 or i==first:
				return
			if first<0:
				first=i
				notice="Find another "+str(items[pairs[i]])+"."
				return
			second=i
			moves+=1
			if pairs[first]==pairs[second]:
				matched[first]=true
				matched[second]=true
				first=-1
				second=-1
				notice="A pair!"
				done=matched.size()==pairs.size()
			else:
				reveal=1.0
				notice="Not a pair — remember their places."
		1:
			if not tokens.has(i) or arranged.has(i):
				return
			arranged.append(i)
			moves+=1
			if arranged.size()==answer.size():
				done=arranged==answer
				notice="Lovely arrangement!" if done else "Check the clues and undo a piece."
		2:
			if moves>=par:
				notice="Out of moves. Restart and plan a shorter path."
				return
			if i<0 or i>=30 or BLOCKS[day].has(i):
				return
			var row := floori(float(i)/6)
			var col := i%6
			if absi(row-floori(float(cell)/6))+absi(col-cell%6)!=1:
				notice="Choose a neighbouring square."
				return
			cell=i
			moves+=1
			if TREATS[day].has(i):
				picked[i]=true
			done=cell==0 and picked.size()==TREATS[day].size()
			notice=("%d/%d stars • %d/%d steps"%[picked.size(),TREATS[day].size(),moves,par]) if moves<par or done else "Out of moves. Restart and plan a shorter path."

		3:
			if i<0 or i>=25:return
			var mark:=2 if marking_empty else 1
			if int(marks.get(i,0))==mark: marks.erase(i)
			else:marks[i]=mark
			var correct:=true
			for j in 25:
				if (int(marks.get(j,0))==1)!=(picture[j]=="1"):correct=false
			done=correct
			notice="A lovely picture emerged!" if done else "Fill the groups. Tap a filled square again to erase."
		4:
			if i<0 or i>=16 or moves>=par:return
			lamps^=lamp_toggle(i)
			moves+=1
			done=lamps==0
			notice="All lanterns alight!" if done else ("Out of moves — restart and plan again." if moves>=par else "%d/%d taps used. A tap toggles its cross."%[moves,par])

func undo() -> void:
	if stage==1 and not done and not arranged.is_empty():
		arranged.pop_back()
		notice=""
