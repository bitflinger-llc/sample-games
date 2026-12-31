extends RefCounted
## Each stage teaches a different target or table skill. A circuit takes several
## short games; when a ball drains the stage is saved, rather than forcing a
## single hour-long round. The classic table remains its own three-ball game.

const STAGES := [
	{"name":"First harvest", "night":"Moonrise practice", "layout":0, "balls":4,
	 "goals":[["skill",3],["returns",1]], "hint":"Release in gold for each lane. Time a single flipper."},
	{"name":"Bumper garden", "night":"Glowcaps", "layout":1, "balls":4,
	 "goals":[["bumpers",3],["combo",2]], "hint":"Visit all three bumpers; two quick hits make a combo."},
	{"name":"Lantern lanes", "night":"Moonlit lanes", "layout":2, "balls":4,
	 "goals":[["jackpots",2],["returns",2]], "hint":"Light all three lanes together to collect a jackpot."},
	{"name":"Orchard gate", "night":"Secret garden gate", "layout":3, "balls":4,
	 "goals":[["targets",4],["bumpers",3]], "hint":"Hit each of the four numbered brass gate targets."},
	{"name":"Rally workshop", "night":"Firefly flight", "layout":4, "balls":5,
	 "goals":[["left_returns",2],["right_returns",2],["combo",2]], "hint":"Time both flippers; the lower guides feed the ball."},
	{"name":"The golden bough", "night":"Silver blossom", "layout":5, "balls":5,
	 "goals":[["targets",4],["jackpots",2],["combo",3]], "hint":"Collect the whole target bank, lanes and quick bumper chains."},
	{"name":"Lantern alphabet", "night":"Constellation trail", "layout":2, "balls":5,
	 "goals":[["sequences",3],["jackpots",2]], "hint":"Follow the highlighted lane. Complete three changing lane sequences."},
	{"name":"Gatekeepers", "night":"The twilight gate", "layout":3, "balls":5,
	 "goals":[["banks",2],["returns",4]], "hint":"Follow the highlighted gate targets in order. A full bank opens a new route."},
	{"name":"Crown chain", "night":"Orbit of stars", "layout":6, "balls":5,
	 "goals":[["chains",3],["streak",4]], "hint":"Hit all three different bumpers in one uninterrupted chain."},
	{"name":"Switchback relay", "night":"Firefly relay", "layout":4, "balls":5,
	 "goals":[["alternates",6],["left_returns",4],["right_returns",4]], "hint":"Switch sides on each flipper return. Repeating the same side does not count."},
	{"name":"Harvest express", "night":"Silver moon rally", "layout":7, "balls":5,
	 "goals":[["ball_best",2500],["jackpots",2],["returns",5]], "hint":"Build a 2,500-point rally on one ball, including skill shots and jackpots."},
	{"name":"Estate key", "night":"The moon gate", "layout":5, "balls":5,
	 "goals":[["banks",1],["sequences",2],["chains",2]], "hint":"Unlock the ordered gate route, changing lanes and three-bumper chains."},
	{"name":"Golden release", "night":"Silver release", "layout":1, "balls":4,
	 "goals":[["skill",3],["rally_lanes",2],["round_best",3500]], "hint":"Time gold-band releases, then send two balls up to the lanes from a flipper."},
	{"name":"Garden rebound", "night":"Night rebound", "layout":3, "balls":4,
	 "goals":[["rally_gates",5],["banks",2]], "hint":"Only returns from a deliberately chosen flipper count toward gate rallies."},
	{"name":"Lantern loop", "night":"Starlight loop", "layout":2, "balls":4,
	 "goals":[["rally_lanes",5],["sequences",2],["ball_best",2000]], "hint":"Rally back to the upper lanes, following the highlighted route."},
	{"name":"Wild boughs", "night":"Firefly thicket", "layout":6, "balls":4,
	 "goals":[["rallies",12],["streak",5],["alternates",5]], "hint":"Choose each flipper, build chains, and switch sides as the ball returns."},
	{"name":"Cross-garden", "night":"Across the moon", "layout":7, "balls":4,
	 "goals":[["rally_gates",5],["rally_lanes",5],["round_best",4500]], "hint":"Rally from the lower field to the gate bank and upper lanes in one visit."},
	{"name":"Bumper harvest", "night":"Glowcap harvest", "layout":1, "balls":4,
	 "goals":[["chains",3],["rallies",10],["ball_best",2500]], "hint":"Build a big single ball by linking the bumpers with flipper returns."},
	{"name":"The gate relay", "night":"Twilight relay", "layout":5, "balls":4,
	 "goals":[["banks",3],["alternates",6],["rally_gates",6]], "hint":"Follow the gate banks while deliberately switching flipper sides."},
	{"name":"Orchard masters", "night":"Night masters", "layout":4, "balls":4,
	 "goals":[["rally_lanes",5],["alternates",9],["round_best",4500]], "hint":"Return to the lanes and switch sides, while building a strong round."},
	{"name":"Cup I — Bloom", "night":"Moon cup I", "layout":6, "balls":5,
	 "goals":[["round_best",4000],["chains",2],["alternates",4],["rallies",8]], "hint":"Score in a single round and make deliberate one-side rallies."},
	{"name":"Cup II — Gate", "night":"Moon cup II", "layout":3, "balls":5,
	 "goals":[["round_best",4500],["banks",2],["jackpots",2],["rallies",8]], "hint":"Open the ordered gate banks and sustain one-side rallies."},
	{"name":"Cup III — Crown", "night":"Moon cup III", "layout":7, "balls":5,
	 "goals":[["round_best",5500],["banks",1],["sequences",2],["chains",2],["rallies",12]], "hint":"Final: combine gates, lanes and single-side rallies with a strong round."},
]

const STAT_NAMES := {
	"skill":"Aim lanes", "returns":"Flipper returns", "bumpers":"Different bumpers",
	"combo":"Bumper combos", "jackpots":"Lane jackpots", "targets":"Gate targets",
	"left_returns":"Left returns", "right_returns":"Right returns", "score":"Points", "round_best":"Best round", "rallies":"Skill rallies", "rally_gates":"Gate rallies", "rally_lanes":"Lane rallies",
	"sequences":"Lane routes", "banks":"Gate banks", "chains":"Bumper chains",
	"streak":"Best combo streak","alternates":"Switch returns", "ball_best":"Best ball",
}

## Profiles are in 420x720 table space; classic always uses the root's rule
## values. Children can opt into the alternate art without altering geometry.
const BUMPERS := [
	[], [[119,191,22],[301,191,22],[210,292,27]],
	[[145,242,22],[275,242,22],[210,335,22]],
	[[137,196,20],[283,196,20],[210,286,22]],
	[[108,207,21],[312,207,21],[210,337,24]],
	[[128,212,21],[292,212,21],[210,320,24]],
	[[112,210,24],[281,163,24],[232,331,22]], [[150,188,25],[301,251,21],[149,353,22]],
]
const LIGHTS := [
	[], [[119,94],[210,112],[301,94]], [[105,129],[210,95],[315,129]],
	[[131,108],[210,110],[289,108]], [[120,96],[210,96],[300,96]],
	[[110,120],[210,91],[310,120]],
	[[105,130],[210,94],[315,113]], [[111,115],[210,103],[309,119]],
]
const TARGETS := [
	[], [], [], [[91,350],[161,413],[259,413],[329,350]], [],
	[[91,390],[166,428],[254,428],[329,390]],
	[], [[97,398],[175,443],[249,409],[325,360]],
]
const GUIDES := [
	[], [], [[75,407,116,432],[345,407,304,432]], [],
	[[82,448,134,487],[338,448,286,487]],
	[[82,472,126,501],[338,472,294,501]],
	[[84,423,130,448]], [[338,442,283,474],[86,469,132,495]],
]

static func empty_progress() -> Dictionary:
	return {"skill":0,"returns":0,"bumpers":0,"combo":0,"jackpots":0,"targets":0,"left_returns":0,"right_returns":0,"score":0,
			"round_best":0,"rallies":0,"rally_gates":0,"rally_lanes":0,"skill_mask":0,"bumper_mask":0,"target_mask":0, "sequences":0,"banks":0,
			"chains":0,"streak":0,"alternates":0,"ball_best":0,"sequence_step":0,"bank_step":0}

static func sanitize_progress(data: Variant) -> Dictionary:
	var result := empty_progress()
	if data is Dictionary:
		for key in result:
			var val: Variant = data.get(key, 0)
			if val is int or val is float:
				result[key] = clampi(int(val), 0, 100000000)
	# Unique target counts are derived, not trusted separately.
	for name in ["skill", "bumper", "target"]:
		var mask := int(result[name + "_mask"]) & (15 if name == "target" else 7)
		result[name + "_mask"] = mask
		var count := 0
		for i in 4:
			count += 1 if mask & (1 << i) else 0
		var stat: String = name + "s" if name != "skill" else name
		result[stat] = count
	result.sequence_step = clampi(int(result.sequence_step),0,2)
	result.bank_step = clampi(int(result.bank_step),0,3)
	return result

static func complete(stage: int, progress: Dictionary) -> bool:
	if stage < 0 or stage >= STAGES.size():
		return false
	for goal in STAGES[stage].goals:
		if int(progress.get(goal[0], 0)) < int(goal[1]):
			return false
	return true
