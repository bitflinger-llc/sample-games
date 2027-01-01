extends RefCounted
## The authored expedition is still data. Children may replace its routes and
## add cards through the same exposed rules as the short original game.

static func cards() -> Dictionary:
	return {
		"ember blade": {"cost": 1, "harm": 9, "colour": "e96e48", "reward": false},
		"ward stone": {"cost": 1, "guard": 8, "colour": "377fbc", "reward": false},
		"needle": {"cost": 1, "pierce": 4, "colour": "ed7e65"},
		"shatter": {"cost": 1, "break_guard": 9, "harm": 4, "colour": "f19a55"},
		"slow burn": {"cost": 1, "ember": 5, "colour": "d9694c"},
		"firefly": {"cost": 0, "ember": 2, "colour": "c38c39"},
		"stoke": {"cost": 1, "focus": 3, "colour": "e6b746"},
		"lantern": {"cost": 1, "draw": 2, "focus": 1, "colour": "cfac4a"},
		"campfire": {"cost": 1, "mend": 4, "guard": 4, "colour": "429b85"},
		"fortify": {"cost": 2, "guard": 10, "carry": 6, "colour": "4878bb"},
		"veil": {"cost": 1, "weaken": 6, "guard": 3, "colour": "9270cc"},
		"steadfast": {"cost": 1, "guard": 5, "carry": 4, "colour": "497ab1"},
		"flare": {"cost": 2, "harm": 8, "ember": 5, "colour": "e66d49"},
		"luminous": {"cost": 1, "draw": 1, "mend": 5, "colour": "459e81"},
		"sun lance": {"cost": 2, "pierce": 10, "colour": "dc865d"},
		"turning tide": {"cost": 2, "harm": 7, "guard": 7, "mend": 3, "colour": "9169c2"},
		"smolder": {"cost": 1, "ember": 4, "weaken": 3, "colour": "d76b55"},
		"quickstep": {"cost": 0, "guard": 3, "colour": "367daf"},
		"glimmer": {"cost": 1, "draw": 2, "guard": 5, "colour": "57a698"},
		"hearth": {"cost": 2, "mend": 10, "carry": 4, "colour": "48a076"},
		"resonance": {"cost": 1, "harm": 3, "focus": 2, "colour": "baa046"},
	}


static func foe(name: String, hp: int, art: String, colour: String, plan: Array, clue: String, phase: Array = []) -> Dictionary:
	return {"name": name, "health": hp, "art": art, "colour": colour, "plan": plan, "clue": clue, "phase": phase}


static func routes() -> Array:
	return [
		{"act": 1, "place": "The Hearth Path", "story": "A cold trail leads beyond the last lantern.", "choices": [
			foe("Lantern Hound", 36, "hound", "e9a449", [["strike", 6], ["strike", 9], ["guard", 5]], "A gentle first test of blocking and striking."),
			foe("Copper Tortoise", 41, "shell", "65b6a0", [["guard", 8], ["strike", 10], ["strike", 6]], "A padded shell builds guard; use shatter or pierce.")]},
		{"act": 1, "place": "The Windmill", "story": "Two paths turn round the old mill.", "choices": [
			foe("Clockwork Finch", 45, "bird", "789ee4", [["strike", 7], ["charge", 5], ["strike", 10]], "Charges up before a bigger strike."),
			foe("Bramble Sprite", 45, "sprite", "83ba8b", [["guard", 6], ["heal", 5], ["strike", 11]], "Repairs itself; a steady ember is useful.")]},
		{"act": 1, "place": "The Old Bridge", "story": "A curious keeper bars the crossing.", "choices": [
			foe("Bridge Keeper", 53, "monk", "b08ae3", [["guard", 10], ["strike", 13], ["strike", 7]], "Stock up before the heavy hit."),
			foe("Moth Lantern", 49, "bird", "e3c777", [["drain", 1], ["strike", 13], ["charge", 3], ["strike", 6]], "A dimming turn leaves fewer sparks.")]},
		{"act": 1, "place": "The Hearth Warden", "story": "The first keeper challenges the traveler.", "choices": [
			foe("Hearth Warden", 70, "furnace", "e5a04c", [["guard", 10], ["strike", 16], ["heal", 5]], "At half health, its forge opens and the plan changes.", [["charge", 4], ["strike", 14], ["guard", 7], ["strike", 12]])]},
		{"act": 2, "place": "The Cinder Sanctum", "story": "Warm stones mark the entrances to the sanctuary.", "choices": [
			foe("Glass Wisp", 59, "sprite", "b19bea", [["pierce", 5], ["strike", 12], ["guard", 8]], "Piercing harm bypasses guard. Plan healing."),
			foe("Moss Golem", 67, "shell", "60b5a3", [["guard", 13], ["heal", 6], ["strike", 16]], "Break its stone guard before healing it out.")]},
		{"act": 2, "place": "The Mirror Hall", "story": "A whispering hall offers two ways through.", "choices": [
			foe("Moon Archivist", 70, "monk", "a98bd8", [["drain", 2], ["guard", 9], ["strike", 15]], "Spark drain matters; prepare focus in advance."),
			foe("Rattlefin", 63, "bird", "78b0d8", [["charge", 6], ["strike", 15], ["strike", 10]], "Big announced hit; veil or carry guard.")]},
		{"act": 2, "place": "The Ember Garden", "story": "The garden glows with warm and cool embers.", "choices": [
			foe("Amber Bloom", 74, "sprite", "e0b45b", [["heal", 9], ["guard", 10], ["strike", 17]], "Sustained ember prevents long stalls."),
			foe("Slate Guardian", 75, "shell", "87a9c8", [["guard", 14], ["strike", 18], ["pierce", 5]], "Break or bypass guard, protect against heavy hits.")]},
		{"act": 2, "place": "The Cinder Oracle", "story": "The Oracle tests the expedition's chosen strategy.", "choices": [
			foe("Cinder Oracle", 96, "monk", "b88cde", [["drain", 1], ["strike", 17], ["heal", 6], ["guard", 10]], "At half health, expect more guard and a charging cycle.", [["guard", 14], ["charge", 5], ["strike", 19], ["pierce", 6]])]},
		{"act": 3, "place": "The High Road", "story": "A narrow ridge ascends toward the Citadel.", "choices": [
			foe("Sky Moth", 83, "bird", "8abcda", [["pierce", 6], ["strike", 18], ["charge", 4], ["strike", 12]], "Balance healing and advance guard."),
			foe("Gilded Beetle", 92, "shell", "ceb05e", [["guard", 16], ["heal", 8], ["strike", 20]], "A thick shell rewards piercing and shatter.")]},
		{"act": 3, "place": "The Ember Vault", "story": "The trail winds between the vault's warm pipes.", "choices": [
			foe("Steam Scout", 93, "furnace", "e5a05b", [["drain", 2], ["charge", 5], ["strike", 18], ["guard", 12]], "Charge and spark drain alternate."),
			foe("Dust Archivist", 88, "monk", "9c91d9", [["heal", 7], ["pierce", 6], ["strike", 20], ["guard", 10]], "Soften the healing cycle with ember.")]},
		{"act": 3, "place": "The Last Lantern", "story": "A lantern flickers at the threshold.", "choices": [
			foe("Crown Sentinel", 100, "furnace", "d9a365", [["guard", 15], ["strike", 22], ["heal", 8], ["strike", 10]], "Prepare for strong guarding and heavy strikes."),
			foe("Star Garden", 96, "sprite", "98c5af", [["heal", 11], ["drain", 1], ["strike", 22], ["pierce", 6]], "A sustained-damage deck keeps pressure up.")]},
		{"act": 3, "place": "The Furnace Citadel", "story": "The final light waits within the Citadel.", "choices": [
			foe("The Living Furnace", 138, "furnace", "eead59", [["strike", 16], ["guard", 15], ["charge", 4], ["strike", 20]], "Two distinct phases. Carry guard and keep enough healing.", [["drain", 1], ["pierce", 8], ["guard", 15], ["strike", 24], ["heal", 8]])]},
	]


# Three stories with different starting decks and route rewards. A profile is
# a deliberate commitment, not a random difficulty roll. All are playable first.
static func profiles() -> Dictionary:
	return {
		"balanced": {"name": "Wayfarer", "subtitle": "Flexible cards · learn the road", "colour": "6aa8c9", "story": "Recover the three lanterns of the old road.", "rare": ["turning tide", "luminous", "resonance"]},
		"ember": {"name": "Emberweaver", "subtitle": "Ember, focus · starts foes burning", "colour": "e68159", "story": "Restore the kiln gardens and their dying fire.", "rare": ["flare", "sun lance", "smolder"]},
		"ward": {"name": "Wardkeeper", "subtitle": "Carry, riposte · starts with guard", "colour": "78b9b0", "story": "Escort the lanterns through the wind and stone.", "rare": ["fortify", "hearth", "ward stone"]},
	}

static func event(name: String, art: String, colour: String, clue: String, kind: String) -> Dictionary:
	return {"name": name, "art": art, "colour": colour, "clue": clue, "kind": kind, "health": 0}

static func enrich(base: Array, profile: String) -> Array:
	var r: Array = base.duplicate(true)
	# A child-provided route remains authoritative, not silently overwritten.
	if base != routes():
		return r
	# Clear, asymmetric path rewards. The elite route offers an extra draft
	# and a profile-specific rare. The waystation/workshop skips a fight AND
	# its random card reward; it is not merely an easier reskinned foe.
	for i in [0, 4, 9]:
		if i < r.size() and r[i].get("choices", []).size() > 1:
			var f: Dictionary = r[i].choices[1]
			f["loot"] = "elite"
			f["clue"] = str(f.get("clue", "")) + " Elite: rare draft; no respite."
			f["plan"].insert(1, ["charge", 3])
	if r.size() < 12:
		return r
	r[1].choices[1] = event("Herbal waystation", "sprite", "70b69c", "Rest +12 HP; forego this foe's card draft.", "rest")
	r[5].choices[1] = event("Old workshop", "monk", "d7ae73", "Upgrade one starter card; no fight or random reward.", "forge")
	r[8].choices[1] = event("Lantern shrine", "sprite", "87c6c2", "Take a profile card or pass; no fight or recovery.", "shrine")
	if profile == "ember":
		r[0].place = "The Ash Orchard"
		r[0].story = "The orchards are cooling. Choose a flame against the frost."
		r[0].choices[0] = foe("Frostfin", 40, "bird", "86c7e8", [["guard", 9], ["strike", 10], ["heal", 4]], "A frost shell blocks strikes; ember bypasses guard.")
		r[2].place = "The Glass Kiln"
		r[2].choices[0] = foe("Glass Spinner", 54, "sprite", "caa8ef", [["drain", 1], ["guard", 9], ["strike", 14]], "Focus before the kiln drains sparks.")
		r[3].place = "The Ash Mirror"
		r[3].choices[0] = foe("Ash Mirror", 73, "furnace", "f39c74", [["heal", 6], ["guard", 11], ["strike", 15]], "Keep ember on the mirror; second phase presses harder.", [["drain", 1], ["strike", 16], ["heal", 5]])
		r[4].place = "The Coal Gardens"
		r[5].choices[1] = event("Coal carver", "monk", "d7ae73", "Replace a starter attack with Ember Blade; no fight.", "forge")
		r[7].place = "The Cracked Kiln"
		r[7].choices[0] = foe("Cracked Kiln", 95, "furnace", "ed8058", [["guard", 13], ["drain", 2], ["strike", 16], ["heal", 5]], "Keep a light reserve of sparks.", [["charge", 5], ["strike", 17], ["guard", 12]])
		r[11].place = "The Sunseed"
		r[11].choices[0] = foe("The Sunseed", 132, "sprite", "f6bb5e", [["guard", 15], ["heal", 9], ["strike", 20], ["drain", 1]], "Sustain embers through recovery cycles.", [["pierce", 7], ["strike", 22], ["heal", 8], ["charge", 3]])
	elif profile == "ward":
		r[0].place = "The Wind Gate"
		r[0].story = "The wind threatens the lanterns; build shelter or face a trial."
		r[0].choices[0] = foe("Gale Finch", 37, "bird", "7dc3e8", [["charge", 3], ["strike", 11], ["strike", 7]], "Use guard after its announced charge.")
		r[2].place = "The Swaying Walk"
		r[2].choices[0] = foe("Bell Keeper", 54, "monk", "9bc5c4", [["strike", 13], ["charge", 4], ["strike", 12]], "Carried guard makes the long beat safer.")
		r[3].place = "The Gale Warden"
		r[3].choices[0] = foe("Gale Warden", 70, "bird", "a5d2e7", [["strike", 14], ["charge", 4], ["strike", 13]], "Guard the wind; piercing gusts follow the second phase.", [["pierce", 5], ["strike", 17], ["charge", 4], ["strike", 12]])
		r[4].place = "The Stone Canopy"
		r[5].choices[1] = event("Shield smith", "monk", "a4d1ce", "Replace a starter defense with Ward Stone; no fight.", "forge")
		r[7].place = "The Bell Tower"
		r[7].choices[0] = foe("Tower Bell", 94, "shell", "81b8bc", [["strike", 18], ["guard", 12], ["charge", 4], ["strike", 13]], "Use strong guard and a decisive strike.", [["pierce", 7], ["charge", 4], ["strike", 18], ["guard", 12]])
		r[11].place = "The Last Beacon"
		r[11].choices[0] = foe("The Last Beacon", 130, "furnace", "82c9cf", [["charge", 5], ["strike", 19], ["guard", 13], ["pierce", 6]], "Defend the huge gusts but contend with piercing harm.", [["strike", 22], ["pierce", 8], ["guard", 15], ["strike", 19]])
	return r
