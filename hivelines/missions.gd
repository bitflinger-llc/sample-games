extends RefCounted
## A tour of twelve authored pollination puzzles, with progressively introduced
## map topology and different win conditions.  All coordinates stay in the
## public map.nodes 1280 x 720 board space; the board may rotate to fit portrait.
const TOUR := [
	{
		"name":"First flight", "theme":"Meadow", "hint":"Learn half-sends and reinforce a friendly hive. Planning freezes everyone.",
		"nodes":[[170,360,1,32,1.4],[420,190,0,4,0.8],[420,530,0,5,0.8],[660,360,0,8,1.2],[920,180,0,6,0.9],[920,540,0,6,0.9],[1130,360,0,9,1.1]],
		"types":["home","flower","flower","crown","nectar","nectar","flower"],
		"goals":[{"kind":"own","targets":[1,2],"text":"Claim the two near flower hives"},{"kind":"own","targets":[3],"text":"Claim the meadow crown"},{"kind":"deliver","target":0,"amount":18,"text":"Return 18 bees to your home"}],
		"pace":2.4,"growth":1.15,"speed":200,"par":14
	},
	{
		"name":"Apple branches", "theme":"Orchard", "hint":"Small hives are cheap; large ones produce more. Expand both branches.",
		"nodes":[[145,360,1,30,1.4],[1135,360,2,24,1.3],[310,140,0,5,0.8],[310,580,0,5,0.8],[530,250,0,8,1.1],[530,475,0,7,1.0],[755,140,0,8,0.9],[755,580,0,8,0.9],[900,350,0,11,1.2]],
		"types":["home","home","flower","flower","nectar","nectar","flower","flower","crown"],
		"goals":[{"kind":"territory","count":5,"text":"Grow a network of five hives"},{"kind":"own","targets":[4,5,8],"text":"Connect both branches to the orchard crown"}],
		"pace":3.3,"growth":1.0,"speed":190,"par":24
	},
	{
		"name":"Twin streams", "theme":"River", "hint":"Only bright bridges join these hives. Route through the middle or the two banks.",
		"nodes":[[130,360,1,38,1.3],[1150,360,2,26,1.3],[320,160,0,6,0.9],[320,560,0,6,0.9],[530,360,0,9,1.0],[750,160,0,8,0.9],[750,560,0,8,0.9],[955,360,0,12,1.3]],
		"links":[[0,2],[0,3],[2,4],[3,4],[2,5],[3,6],[4,7],[5,7],[6,7],[5,1],[6,1],[7,1]],
		"types":["home","home","flower","flower","crown","nectar","nectar","crown"],
		"goals":[{"kind":"own","targets":[4],"text":"Open the middle crossing"},{"kind":"own","targets":[5,6],"text":"Claim the two outer banks"},{"kind":"own","targets":[7],"text":"Link the crossing to the far crown"}],
		"pace":3.1,"growth":1.05,"speed":205,"par":28
	},
	{
		"name":"Nectar market", "theme":"Orchard", "hint":"Gold blossom circles grow faster. Use the market, then send bees home.",
		"nodes":[[150,360,1,29,1.4],[1130,360,2,26,1.3],[360,110,0,6,0.9],[340,360,0,9,1.1],[360,610,0,7,0.9],[650,180,0,13,1.5],[650,535,0,11,1.4],[900,170,0,8,1.0],[900,530,0,8,1.0]],
		"types":["home","home","flower","flower","flower","nectar","nectar","flower","flower"],
		"goals":[{"kind":"own","targets":[5,6],"text":"Claim both gold nectar hives"},{"kind":"deliver","target":0,"amount":32,"text":"Deliver 32 bees home while the market is open"}],
		"pace":3.1,"growth":1.05,"speed":200,"par":28
	},
	{
		"name":"Golden crossroads", "theme":"Sunset", "hint":"Plan sends from several colonies. Hold the crown and its petals together.",
		"nodes":[[125,360,1,32,1.3],[1155,360,2,30,1.3],[350,125,0,7,0.9],[350,595,0,7,0.9],[640,105,0,8,1.0],[640,360,0,14,1.5],[640,615,0,8,1.0],[940,125,0,8,1.0],[940,595,0,8,1.0],[440,360,0,9,0.9],[840,360,0,9,0.9]],
		"types":["home","home","flower","flower","nectar","crown","nectar","flower","flower","flower","flower"],
		"goals":[{"kind":"own","targets":[4,5,6],"text":"Unite the three gold crossroads"},{"kind":"hold","targets":[4,5,6],"seconds":16,"text":"Keep the linked gardens for 16 seconds"}],
		"pace":3.0,"growth":1.05,"speed":190,"par":32
	},
	{
		"name":"Careful colony", "theme":"Meadow", "hint":"Count your bees. Use 25%, 50% or 75%, and earn a star by spending fewer sends.",
		"nodes":[[145,160,1,30,1.1],[145,560,1,24,1.1],[1135,360,2,31,1.4],[420,130,0,8,0.8],[420,360,0,11,1.1],[420,590,0,8,0.8],[700,190,0,12,1.2],[700,530,0,12,1.2],[955,170,0,8,1.0],[955,550,0,8,1.0]],
		"types":["home","home","home","flower","nectar","flower","nectar","nectar","flower","flower"],
		"goals":[{"kind":"own","targets":[4,6,7],"text":"Claim the three rich blossoms"},{"kind":"territory","count":8,"text":"Build a network of eight hives"}],
		"pace":2.9,"growth":1.0,"speed":205,"par":21
	},
	{
		"name":"Bloom islands", "theme":"River", "hint":"Two bridges lead into a ring of islands. Use the shorter flights to reinforce.",
		"nodes":[[125,360,1,36,1.4],[1155,360,2,32,1.4],[320,140,0,5,0.8],[320,580,0,5,0.8],[520,220,0,10,1.1],[520,500,0,10,1.1],[750,110,0,8,0.9],[750,610,0,8,0.9],[900,235,0,12,1.2],[900,485,0,12,1.2],[650,360,0,16,1.3]],
		"links":[[0,2],[0,3],[2,4],[3,5],[4,10],[5,10],[4,6],[5,7],[6,8],[7,9],[8,1],[9,1],[8,10],[9,10],[6,10],[7,10]],
		"types":["home","home","flower","flower","nectar","nectar","flower","flower","nectar","nectar","crown"],
		"goals":[{"kind":"own","targets":[10],"text":"Join the island ring at its crown"},{"kind":"own","targets":[8,9],"text":"Link both far islands"},{"kind":"deliver","target":10,"amount":26,"text":"Reinforce the island crown with 26 bees"}],
		"pace":2.9,"growth":1.0,"speed":190,"par":36
	},
	{
		"name":"Shelter the blossoms", "theme":"Night garden", "hint":"The rival begins with more hives. Keep the blue gardens connected, not just the home.",
		"nodes":[[200,360,1,28,1.4],[460,145,1,17,1.0],[460,575,1,17,1.0],[1120,360,2,28,1.4],[890,130,2,14,1.0],[890,590,2,14,1.0],[660,360,0,12,1.3],[670,100,0,5,0.7],[670,620,0,5,0.7],[330,360,0,7,0.8]],
		"types":["home","nectar","nectar","home","flower","flower","crown","flower","flower","flower"],
		"goals":[{"kind":"own","targets":[6,9],"text":"Build the shelter link"},{"kind":"hold","targets":[1,2,6],"seconds":20,"text":"Keep the two sheltered blossoms and crown for 20 seconds"}],
		"pace":2.8,"growth":1.08,"speed":210,"par":27
	},
	{
		"name":"Moon bridges", "theme":"Night garden", "hint":"A narrow shortcut competes with a wide loop. The rival can combine nearby colonies.",
		"nodes":[[130,360,1,34,1.3],[1150,360,2,31,1.3],[300,190,0,7,0.9],[300,530,0,7,0.9],[520,100,0,9,1.0],[520,620,0,9,1.0],[640,360,0,14,1.5],[765,100,0,9,1.0],[765,620,0,9,1.0],[985,190,0,10,1.1],[985,530,0,10,1.1]],
		"links":[[0,2],[0,3],[2,4],[3,5],[4,7],[5,8],[7,9],[8,10],[9,1],[10,1],[2,6],[3,6],[6,9],[6,10]],
		"types":["home","home","flower","flower","nectar","nectar","crown","nectar","nectar","flower","flower"],
		"goals":[{"kind":"own","targets":[4,5],"text":"Open the nearest moon bridges"},{"kind":"own","targets":[6,7,8],"text":"Complete the ring around the moon crown"},{"kind":"territory","count":9,"text":"Connect nine colonies"}],
		"pace":2.7,"growth":1.05,"speed":185,"par":35
	},
	{
		"name":"Harvest lanterns", "theme":"Sunset", "hint":"Feed the two lantern gardens from your colony. Claim both before delivering to each.",
		"nodes":[[130,360,1,32,1.4],[1150,360,2,33,1.4],[330,125,0,6,0.8],[330,595,0,6,0.8],[520,230,0,9,1.1],[520,490,0,9,1.1],[725,125,0,14,1.5],[725,595,0,14,1.5],[830,360,0,10,1.1],[1000,170,0,8,0.9],[1000,550,0,8,0.9]],
		"types":["home","home","flower","flower","flower","flower","nectar","nectar","crown","flower","flower"],
		"goals":[{"kind":"own","targets":[6,7],"text":"Claim the upper and lower harvest lanterns"},{"kind":"deliver","target":6,"amount":24,"text":"Deliver 24 bees to the upper lantern"},{"kind":"deliver","target":7,"amount":24,"text":"Deliver 24 bees to the lower lantern"},{"kind":"own","targets":[6,7,8],"text":"Finish the lantern network"}],
		"pace":2.7,"growth":1.0,"speed":210,"par":40
	},
	{
		"name":"Dawn migration", "theme":"Sunset", "hint":"Start on the high bank and move across an asymmetric garden. No fixed opening works everywhere.",
		"nodes":[[125,125,1,35,1.4],[1155,600,2,34,1.4],[320,90,0,5,0.8],[190,430,0,8,0.9],[420,320,0,12,1.2],[430,600,0,6,0.9],[650,105,0,11,1.2],[640,360,0,15,1.4],[820,595,0,12,1.1],[930,170,0,9,1.0],[1080,325,0,10,1.0]],
		"types":["home","home","flower","flower","nectar","flower","nectar","crown","nectar","flower","flower"],
		"goals":[{"kind":"own","targets":[4,6,7],"text":"Find three stepping gardens"},{"kind":"own","targets":[8,9,10],"text":"Reach the far bank"},{"kind":"outlast","text":"Complete the migration by outlasting the rival"}],
		"pace":2.65,"growth":1.03,"speed":195,"par":42
	},
	{
		"name":"The crown garden", "theme":"Crown", "hint":"The final garden combines both bridges, production, planned reinforcement and a crown hold.",
		"nodes":[[120,360,1,36,1.4],[1160,360,2,35,1.4],[305,110,0,7,0.9],[305,610,0,7,0.9],[420,300,0,10,1.0],[420,430,0,10,1.0],[640,115,0,13,1.3],[640,360,0,17,1.6],[640,605,0,13,1.3],[855,300,0,10,1.0],[855,430,0,10,1.0],[975,110,0,8,0.9],[975,610,0,8,0.9]],
		"links":[[0,2],[0,3],[0,4],[0,5],[2,4],[3,5],[2,6],[3,8],[4,5],[4,7],[5,7],[6,7],[8,7],[6,11],[8,12],[7,9],[7,10],[9,10],[9,11],[10,12],[9,1],[10,1],[11,1],[12,1]],
		"types":["home","home","flower","flower","flower","flower","nectar","crown","nectar","flower","flower","flower","flower"],
		"goals":[{"kind":"own","targets":[6,8],"text":"Open both crown petals"},{"kind":"own","targets":[7],"text":"Claim the final crown"},{"kind":"deliver","target":7,"amount":38,"text":"Bring 38 reinforcements to the crown"},{"kind":"hold","targets":[6,7,8],"seconds":18,"text":"Hold the three golden gardens for 18 seconds"}],
		"pace":2.6,"growth":1.06,"speed":205,"par":42
	}
]

## Companion trials add new constraints and different starting ownership to each
## themed garden: resource investment, one flight per colony, source-specific
## nectar contracts, asymmetric bridges. They are distinct puzzle scenarios,
## not a mandatory replay of the same board. The garden map stays recognisable.
static func _trial(base:Dictionary, name:String, hint:String, starts:Array, goals:Array, options:Dictionary={}) -> Dictionary:
	var result:=base.duplicate(true)
	result.name=name
	result.hint=hint
	result.goals=goals
	for entry in starts:
		result.nodes[int(entry[0])][2]=int(entry[1])
		result.nodes[int(entry[0])][3]=float(entry[2])
	for key in options:
		result[key]=options[key]
	return result

static func all() -> Array:
	var trials:Array=[]
	trials.append([_trial(TOUR[0],"Plant and fly","Plant a Bloom at hive 2 and a Beacon at hive 3. Projects cost 12 bees; the orange flight arc shows a busy colony.",
		[[0,1,30],[1,1,20],[2,1,18]],
		[{"kind":"project","targets":[1],"project":"bloom","text":"Plant a Bloom on hive 2"},{"kind":"project","targets":[2],"project":"beacon","text":"Build a Beacon on hive 3"},{"kind":"deliver","target":0,"sources":[1,2],"min_from":14,"amount":44,"text":"Return 44 bees home from hives 2 and 3 (14+ each)"}],
		{"projects":true,"slots":true,"par":16}),
		_trial(TOUR[0],"First rival","The far hive is occupied now. Expand carefully, then combine flights from different colonies.",
		[[0,1,30],[6,2,22],[4,0,9],[5,0,9]],
		[{"kind":"own","targets":[1,2,3],"text":"Build the first network"},{"kind":"own","targets":[4,5],"text":"Claim both nectar gardens"},{"kind":"outlast","text":"Outlast the rival in the meadow"}],
		{"projects":true,"slots":true,"pace":3.7,"par":26})])
	trials.append([_trial(TOUR[1],"Orchard workshops","Invest in one growth colony and one fast-flight colony, then deliver their bees to the crown.",
		[[0,1,28],[1,2,25],[2,1,13],[7,2,10]],
		[{"kind":"own","targets":[4,5],"text":"Open both orchard branches"},{"kind":"project","targets":[4],"project":"bloom","text":"Bloom workshop at hive 5"},{"kind":"project","targets":[5],"project":"beacon","text":"Beacon workshop at hive 6"},{"kind":"own","targets":[8],"text":"Link the orchard crown"},{"kind":"deliver","target":8,"sources":[4,5],"min_from":22,"amount":62,"text":"From hives 5 and 6, deliver 62 to crown 9 (22+ each)"}],
		{"projects":true,"slots":true,"par":37,"pace":3.3}),
		_trial(TOUR[1],"Harvest lanes","Branches are now bridges. The low path and high path reach the crown by different routes.",
		[[0,1,32],[1,2,30],[2,0,8],[3,0,8],[4,2,10],[5,0,9]],
		[{"kind":"own","targets":[2,3,4,5],"text":"Connect the two near branches"},{"kind":"own","targets":[6,7,8],"text":"Complete the far harvest lanes"},{"kind":"outlast","text":"Outlast the rival in the orchard"}],
		{"links":[[0,2],[0,3],[2,4],[3,5],[4,5],[4,6],[5,7],[6,8],[7,8],[8,1]],"slots":true,"projects":true,"par":45,"pace":3.1})])
	trials.append([_trial(TOUR[2],"Bridge relay","One flight per hive. Beacon the middle crossing, then gather bees from three connected stream hives.",
		[[0,1,32],[1,2,26],[2,1,14],[6,2,11]],
		[{"kind":"own","targets":[4,5,6,7],"text":"Establish all four crossings"},{"kind":"project","targets":[4],"project":"beacon","text":"Build Beacon on crossing hive 5"},{"kind":"deliver","target":7,"sources":[4,5,6],"min_from":12,"amount":58,"text":"Deliver 58 to far crown 8 from crossings 5,6,7 (12+ each)"}],
		{"projects":true,"slots":true,"pace":3.3,"par":45}),
		_trial(TOUR[2],"River branches","The rival holds the middle. Work from the bank, or send across the long outer bridge.",
		[[0,1,32],[1,2,26],[3,1,18],[4,2,13],[5,2,10]],
		[{"kind":"own","targets":[2,3,4],"text":"Retake the close crossings"},{"kind":"project","targets":[2,3],"text":"Build a project at both bank hives"},{"kind":"own","targets":[5,6,7],"text":"Join the far bank"},{"kind":"outlast","text":"Complete the river crossing"}],
		{"projects":true,"slots":true,"pace":3.15,"par":46})])
	trials.append([_trial(TOUR[3],"Bloom allotment","Golden hives make bees faster. Plant Blooms to feed long trips, but do not empty both at once.",
		[[0,1,36],[1,2,24],[2,1,16],[3,1,24],[4,1,16],[7,2,8]],
		[{"kind":"own","targets":[5,6],"text":"Take both gold hives"},{"kind":"project","targets":[5,6],"project":"bloom","text":"Build two productive Bloom projects"},{"kind":"deliver","target":0,"sources":[5,6],"min_from":30,"amount":84,"text":"Return 84 bees home from the two blooms (30+ each)"}],
		{"projects":true,"slots":true,"pace":4.0,"par":40}),
		_trial(TOUR[3],"Market contract","The market is occupied. Reconnect it, then retain the three parcels as you deliver.",
		[[0,1,34],[1,2,27],[2,1,16],[4,1,16],[5,2,13],[6,2,11]],
		[{"kind":"own","targets":[3,5,6],"text":"Reopen both market blooms and the relay"},{"kind":"project","targets":[3],"project":"beacon","text":"Build a relay Beacon at hive 4"},{"kind":"deliver","target":3,"sources":[5,6],"min_from":20,"amount":58,"text":"Collect 58 at relay 4 from blooms 6,7 (20+ each)"},{"kind":"hold","targets":[3,5,6],"seconds":20,"text":"Keep all three market hives connected for 20s"}],
		{"projects":true,"slots":true,"pace":3.3,"par":44})])
	trials.append([_trial(TOUR[4],"Petal paths","Six bridges lead to the gold crossroads. Build the near Beacons to shorten flight times.",
		[[0,1,35],[1,2,30],[9,1,17],[10,2,13]],
		[{"kind":"own","targets":[5,9,10],"text":"Join the two central paths"},{"kind":"project","targets":[9,10],"project":"beacon","text":"Beacon both crossroads paths"},{"kind":"own","targets":[4,6],"text":"Claim both gold petals"},{"kind":"deliver","target":5,"sources":[4,6,9,10],"min_from":12,"amount":76,"text":"Deliver to crown 6 from four adjacent petals/paths (12+ each)"}],
		{"links":[[0,2],[0,3],[0,9],[2,4],[3,6],[9,4],[9,5],[9,6],[4,5],[6,5],[5,10],[4,7],[6,8],[10,7],[10,8],[10,1],[7,1],[8,1]],"projects":true,"slots":true,"pace":3.1,"par":45}),
		_trial(TOUR[4],"Narrow crossroads","The center starts with the rival. Reclaim it, plant a Bloom, then keep its two petals.",
		[[0,1,33],[1,2,30],[2,1,16],[3,1,16],[5,2,17],[7,2,12]],
		[{"kind":"own","targets":[4,5,6],"text":"Unite all three crossroads"},{"kind":"project","targets":[5],"project":"bloom","text":"Plant the crossroads Bloom"},{"kind":"hold","targets":[4,5,6],"seconds":24,"text":"Retain all three crossroads for 24 seconds"},{"kind":"outlast","text":"Outlast the rival garden"}],
		{"projects":true,"slots":true,"pace":3.0,"par":49})])
	trials.append([_trial(TOUR[5],"Budgeted bloom","Make deliberate investments with a limited first reserve. Feed the home from two differently built hives.",
		[[0,1,23],[1,1,23],[2,2,31],[4,0,8],[6,0,10]],
		[{"kind":"own","targets":[4,6],"text":"Reach the two rich flowers"},{"kind":"project","targets":[4],"project":"bloom","text":"Build a growing Bloom on hive 5"},{"kind":"project","targets":[6],"project":"beacon","text":"Build the flight Beacon on hive 7"},{"kind":"deliver","target":0,"sources":[4,6],"min_from":24,"amount":72,"text":"Bring 72 bees to upper home from hives 5,7 (24+ each)"}],
		{"projects":true,"slots":true,"par":28,"pace":3.2}),
		_trial(TOUR[5],"Two homes","Keep two different homes supplied from both garden branches. One flight per colony makes the choices matter.",
		[[0,1,34],[1,1,34],[2,2,28],[3,0,8],[4,1,20],[5,1,18],[8,0,10],[9,0,10]],
		[{"kind":"own","targets":[4,5,6,7],"text":"Connect the four feeding hives"},{"kind":"deliver","target":0,"sources":[4,6],"min_from":20,"amount":60,"text":"Upper home: 60 bees from 5,7 (20+ each)"},{"kind":"deliver","target":1,"sources":[5,7],"min_from":20,"amount":60,"text":"Lower home: 60 bees from 6,8 (20+ each)"},{"kind":"territory","count":8,"text":"Retain eight colonies"}],
		{"projects":true,"slots":true,"pace":3.8,"par":46})])
	trials.append([_trial(TOUR[6],"Ring couriers","Beacons on each inner island lead to the ring crown. Send from both paths, then keep the ring together.",
		[[0,1,33],[1,2,32],[2,1,13],[9,2,11]],
		[{"kind":"own","targets":[4,5,10],"text":"Link the two inner islands and crown"},{"kind":"project","targets":[4,5],"project":"beacon","text":"Beacon both inner islands"},{"kind":"deliver","target":10,"sources":[4,5],"min_from":20,"amount":62,"text":"Crown 11: deliver 62 from islands 5,6 (20+ each)"},{"kind":"hold","targets":[4,5,10],"seconds":18,"text":"Keep the inner island network for 18s"}],
		{"projects":true,"slots":true,"pace":3.25,"par":45}),
		_trial(TOUR[6],"Far islands","You have the inner islands, but the ring crown is occupied. Use the outside bridges or approach the crown.",
		[[0,1,31],[1,2,32],[4,1,18],[5,1,18],[10,2,18],[6,2,10],[7,2,10]],
		[{"kind":"own","targets":[6,7,10],"text":"Claim both outer islands and the crown"},{"kind":"project","targets":[10],"project":"bloom","text":"Build a crown Bloom"},{"kind":"own","targets":[8,9],"text":"Complete the far ring"},{"kind":"outlast","text":"Outlast the rival on the island ring"}],
		{"projects":true,"slots":true,"pace":3.3,"par":50})])
	trials.append([_trial(TOUR[7],"Shelter contracts","Your two existing gardens can grow. Build Blooms and feed their crown while keeping both gardens.",
		[[0,1,28],[1,1,20],[2,1,20],[3,2,28],[4,2,13],[5,2,13]],
		[{"kind":"project","targets":[1,2],"project":"bloom","text":"Plant a Bloom at each sheltered flower"},{"kind":"own","targets":[6],"text":"Join the shelter crown"},{"kind":"deliver","target":6,"sources":[1,2],"min_from":24,"amount":72,"text":"Crown 7: 72 bees from shelters 2,3 (24+ each)"},{"kind":"hold","targets":[1,2,6],"seconds":22,"text":"Keep the shelter network for 22s"}],
		{"projects":true,"slots":true,"pace":3.15,"par":34}),
		_trial(TOUR[7],"Night relay","The shelter is linked by bridges. Use both outer lamps to send a convoy into the crown.",
		[[0,1,26],[1,1,18],[2,1,18],[3,2,30],[4,2,12],[5,2,12],[6,0,13]],
		[{"kind":"own","targets":[6,7,8,9],"text":"Connect the relay and both lamps"},{"kind":"project","targets":[7,8],"project":"beacon","text":"Beacon the two relay lamps"},{"kind":"deliver","target":6,"sources":[7,8],"min_from":16,"amount":54,"text":"From lamps 8,9, deliver 54 to crown 7 (16+ each)"},{"kind":"hold","targets":[1,2,6],"seconds":22,"text":"Keep both shelters plus crown for 22s"}],
		{"links":[[0,9],[9,1],[9,2],[1,7],[2,8],[7,6],[8,6],[6,3],[3,4],[3,5],[4,7],[5,8]],"projects":true,"slots":true,"pace":3.25,"par":45})])
	trials.append([_trial(TOUR[8],"Loop couriers","Run two far-side contracts along separate loops. Beacon each near loop first.",
		[[0,1,36],[1,2,32],[2,1,16],[3,1,16],[9,2,12],[10,2,12]],
		[{"kind":"own","targets":[4,5,7,8],"text":"Complete both moon loops"},{"kind":"project","targets":[4,5],"project":"beacon","text":"Beacon both near moon hives"},{"kind":"deliver","target":7,"sources":[4],"min_from":40,"amount":40,"text":"Send 40 from moon hive 5 to far hive 8"},{"kind":"deliver","target":8,"sources":[5],"min_from":40,"amount":40,"text":"Send 40 from moon hive 6 to far hive 9"}],
		{"projects":true,"slots":true,"pace":3.25,"par":46}),
		_trial(TOUR[8],"Middle gate","The far gates are occupied. The middle crown is the best shortcut if you can link both nearby hives.",
		[[0,1,34],[1,2,32],[2,1,16],[3,1,16],[9,2,13],[10,2,13]],
		[{"kind":"own","targets":[6],"text":"Take the moon shortcut"},{"kind":"project","targets":[6],"project":"bloom","text":"Plant a moon crown Bloom"},{"kind":"deliver","target":6,"sources":[2,3],"min_from":20,"amount":66,"text":"Deliver 66 to middle crown from hives 3,4 (20+ each)"},{"kind":"own","targets":[9,10],"text":"Open both far gates"},{"kind":"outlast","text":"Outlast the rival in the moon garden"}],
		{"projects":true,"slots":true,"pace":3.2,"par":48})])
	trials.append([_trial(TOUR[9],"Lantern contracts","Build Blooms at the two large lantern hives, then feed each from two specific source hives.",
		[[0,1,36],[1,2,33],[2,1,15],[3,1,15],[8,2,13]],
		[{"kind":"own","targets":[4,5,6,7],"text":"Connect the four lantern feeders"},{"kind":"project","targets":[6,7],"project":"bloom","text":"Plant two lantern Blooms"},{"kind":"deliver","target":6,"sources":[2,4],"min_from":24,"amount":64,"text":"Upper lantern 7: 64 bees from 3,5 (24+ each)"},{"kind":"deliver","target":7,"sources":[3,5],"min_from":24,"amount":64,"text":"Lower lantern 8: 64 bees from 4,6 (24+ each)"}],
		{"projects":true,"slots":true,"pace":3.0,"par":55}),
		_trial(TOUR[9],"Golden bridge","The lanterns are linked through the middle crown. Build their Beacons, deliver, and settle the whole garden.",
		[[0,1,34],[1,2,34],[2,1,14],[3,1,14],[8,2,14]],
		[{"kind":"own","targets":[4,5,6,7,8],"text":"Open the lantern bridges"},{"kind":"project","targets":[6,7],"project":"beacon","text":"Beacon both lanterns"},{"kind":"deliver","target":8,"sources":[6,7],"min_from":26,"amount":76,"text":"Deliver 76 to crown 9 from both lanterns (26+ each)"},{"kind":"hold","targets":[6,7,8],"seconds":24,"text":"Keep the lantern network for 24s"},{"kind":"outlast","text":"Outlast the final rival lanterns"}],
		{"links":[[0,2],[0,3],[2,4],[3,5],[4,5],[4,6],[5,7],[6,8],[7,8],[8,9],[8,10],[9,1],[10,1]],"projects":true,"slots":true,"pace":3.3,"par":58})])
	trials.append([_trial(TOUR[10],"Bank relocation","Your home is now the low bank. Relink the high bank, then return two high-garden deliveries to the middle crown.",
		[[0,0,8],[1,2,31],[3,1,28],[5,1,26],[6,2,12]],
		[{"kind":"own","targets":[4,6,7],"text":"Claim the two stepping gardens and crown"},{"kind":"project","targets":[7],"project":"beacon","text":"Beacon the relocation crown"},{"kind":"deliver","target":7,"sources":[4,6],"min_from":27,"amount":78,"text":"Crown 8: 78 bees from banks 5,7 (27+ each)"},{"kind":"own","targets":[8,9,10],"text":"Relink the far bank"}],
		{"projects":true,"slots":true,"pace":3.3,"par":49}),
		_trial(TOUR[10],"Migration bridges","The river has new bridges and a rival middle. Use two blooms to bring a convoy toward sunrise.",
		[[0,1,32],[1,2,35],[3,1,17],[5,1,17],[7,2,16]],
		[{"kind":"own","targets":[4,6,7,8],"text":"Connect the stepping gardens"},{"kind":"project","targets":[6,8],"project":"bloom","text":"Plant two migration Blooms"},{"kind":"deliver","target":7,"sources":[6,8],"min_from":30,"amount":86,"text":"Crown 8: 86 bees from both Blooms (30+ each)"},{"kind":"outlast","text":"Complete the migration"}],
		{"links":[[0,2],[0,3],[2,4],[3,4],[3,5],[4,6],[4,7],[5,8],[5,7],[6,7],[7,8],[6,9],[7,10],[8,1],[9,10],[10,1]],"projects":true,"slots":true,"pace":3.2,"par":55})])
	trials.append([_trial(TOUR[11],"Petal workshops","Build two different projects at four petals, then gather their bees at the crown.",
		[[0,1,38],[1,2,35],[2,1,15],[3,1,15],[9,2,13],[10,2,13]],
		[{"kind":"own","targets":[4,5,6,7,8],"text":"Unite the home side of the crown"},{"kind":"project","targets":[6,8],"project":"bloom","text":"Plant both crown petal Blooms"},{"kind":"project","targets":[4,5],"project":"beacon","text":"Beacon the two inner paths"},{"kind":"deliver","target":7,"sources":[4,5,6,8],"min_from":20,"amount":112,"text":"Crown 8: 112 bees from all four workshops (20+ each)"}],
		{"projects":true,"slots":true,"pace":3.2,"par":62}),
		_trial(TOUR[11],"Crown festival","The rival begins at the crown. Use the gardens, the one-flight limit, two paths and four different source colonies.",
		[[0,1,38],[1,2,36],[4,1,18],[5,1,18],[7,2,19],[9,2,12],[10,2,12]],
		[{"kind":"own","targets":[6,7,8],"text":"Unite all three crown gardens"},{"kind":"project","targets":[7],"project":"bloom","text":"Plant the final crown Bloom"},{"kind":"deliver","target":7,"sources":[4,5,6,8],"min_from":25,"amount":132,"text":"Crown 8: 132 bees from all four connected paths (25+ each)"},{"kind":"hold","targets":[6,7,8],"seconds":25,"text":"Keep the crown petals for the festival (25s)"},{"kind":"outlast","text":"Finish the garden tour by outlasting the rival"}],
		{"projects":true,"slots":true,"pace":3.4,"par":62})])
	var result:Array=[]
	for i in TOUR.size():
		result.append(TOUR[i])
		result.append_array(trials[i])
	return result
