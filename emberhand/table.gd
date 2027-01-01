extends Control
## State and choices stay in the parent. Children still extend rules and card
## effects via the existing event surface; the drawing code sees only state.
const Art := preload("art.gd")
const Expedition := preload("expedition.gd")
const SAVE_PART := "emberhand.run"
const SCHEMA := 1
const HAND_LIMIT := 9
const MAX_DECK := 40
const CAMP_AFTER := [2, 4, 6, 8, 10]

var health := 0
var guard := 0
var sparks := 0
var _deck: Array = []
var _pile: Array = []
var _hand: Array = []
var _hand_slots: Array = [] # stable 0–8 positions; holes do not shift surviving cards
var _spent: Array = []
var _cooldown: Array = [] # free draw-and-spark cards become available next turn
var _fight := 0
var _foe := {}
var _foe_health := 0
var _foe_guard := 0
var _foe_step := 0
var _foe_weak := 0
var _foe_ember := 0
var _foe_charge := 0
var _focus := 0
var _carry := 0
var _drain := 0
var _turn := 0
var _second_phase := false
var _offer: Array = []
var _mode := "quick"
var _profile := "balanced"
var _mastery := {}
var _pending_gentle := false
var _route_book: Array = []
var _nav_index := -1
var _gentle := false
var _phase := "menu"
var _over := false
var _won := false
var _note := ""
var _history: Array = []
var _tint := {}
var _rng := RandomNumberGenerator.new()
var _selected := -1
var _confirm_end := false
var _overlay := ""
var _locked_until := 0
var _save_enabled := true
var _save_status := ""
var _feedback := 0.0
var _hit_style := "guard"
var _quiet := false
var _deck_page := 0
var _deck_view := "deck"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	health = _max_health()
	Variations.saved.connect(func(_label: String): _save_status = "Checkpoint saved"; queue_redraw())
	var loaded: Variant = Variations.loaded(SAVE_PART)
	if loaded != null:
		if loaded is Dictionary and typeof(loaded.get("schema")) in [TYPE_INT, TYPE_FLOAT] and int(loaded.get("schema", 0)) == SCHEMA and _restore(loaded):
			_save_status = "Checkpoint restored"
		else:
			_save_enabled = false
			_save_status = "Saved run incompatible - this session will not overwrite it."
	if _save_enabled:
		Variations.save_part(SAVE_PART, _snapshot)
	if Variations.save_slot() == 0 and _save_enabled:
		_save_status = "No save slot - play this session"
	queue_redraw()

func _process(delta: float) -> void:
	if _feedback > 0:
		_feedback = maxf(0.0, _feedback - delta)
		queue_redraw()

func _total() -> int:
	return (Variations.rule("foes") as Array).size() if _mode == "quick" else _routes().size()

func _max_health() -> int:
	return int(Variations.rule("hero.health", 50)) + (12 if _mode == "expedition" else 0) + (12 if _gentle else 0)

func _profiles() -> Dictionary:
	return Variations.rule("expedition.profiles", Expedition.profiles())

func _profile_name() -> String:
	return str(_profiles().get(_profile, {}).get("name", "Wayfarer"))

func _routes() -> Array:
	if _route_book.is_empty():
		_route_book = Expedition.enrich(Variations.rule("expedition.routes", []), _profile)
	return _route_book

func _route() -> Dictionary:
	var routes: Array = _routes()
	return routes[_fight] if _fight >= 0 and _fight < routes.size() else {}

func _begin(mode: String = "quick", gentle: bool = false, profile: String = "balanced") -> void:
	_mode = mode
	_profile = profile if profile in _profiles() else "balanced"
	_route_book.clear()
	_gentle = gentle
	_deck = (Variations.rule("deck.start") as Array).duplicate()
	if mode == "expedition":
		# A traveler starts with a modest flexible tool; the path and subsequent
		# rewards, rather than random starter strength, distinguish builds.
		if not _card("slow burn").is_empty():
			_deck.append("slow burn")
		if not _card("steadfast").is_empty():
			_deck.append("steadfast")
		if _profile == "ember":
			_replace_starter("jab", "firefly")
			_replace_starter("brace", "stoke")
			_replace_starter("jab", "smolder")
		elif _profile == "ward":
			_replace_starter("jab", "riposte")
			_replace_starter("brace", "ward stone")
			_replace_starter("jab", "quickstep")
	health = _max_health()
	_fight = 0
	_over = false
	_won = false
	_overlay = ""
	_history.clear()
	_foe.clear()
	_offer.clear()
	_pile.clear()
	_hand.clear()
	_spent.clear()
	_cooldown.clear()
	guard = 0
	sparks = 0
	_turn = 0
	_selected = -1
	if _total() <= 0:
		_phase = "menu"
		_note = "No encounters have been configured."
		return
	if _mode == "quick":
		_start_fight(0)
	else:
		_phase = "route"
		_note = "Choose your first encounter."
		_checkpoint()
	_fence()

func _replace_starter(from: String, to: String) -> bool:
	var at := _deck.find(from)
	if at < 0 or _card(to).is_empty():
		return false
	_deck[at] = to
	return true

func _card(card: String) -> Dictionary:
	return (Variations.rule("cards") as Dictionary).get(card, {})

func _start_fight(choice: int = 0) -> void:
	var choices: Array = (Variations.rule("foes") as Array) if _mode == "quick" else _route().get("choices", [])
	var index := _fight if _mode == "quick" else choice
	if index < 0 or index >= choices.size():
		return
	if _mode == "expedition" and choices[index].has("kind"):
		_waystation(choices[index])
		return
	_foe = choices[index].duplicate(true)
	_foe_health = maxi(1, int(_foe.get("health", 10)))
	_foe_guard = 0
	_foe_step = 0
	_foe_weak = 0
	_foe_ember = 3 if _mode == "expedition" and _profile == "ember" else 0
	_foe_charge = 0
	_focus = 0
	_carry = 5 if _mode == "expedition" and _profile == "ward" else 0
	_drain = 0
	_turn = 0
	_second_phase = false
	_offer.clear()
	_pile = _deck.duplicate()
	_shuffle(_pile)
	_hand.clear()
	_spent.clear()
	_cooldown.clear()
	_phase = "fight"
	_say("%s stands in the way" % str(_foe.get("name", "A foe")))
	_start_turn()
	_checkpoint()
	_fence()

func _waystation(choice: Dictionary) -> void:
	if _phase != "route":
		return
	_foe.clear()
	_offer.clear()
	_fight += 1
	if _fight >= _total():
		_end(true)
		return
	var kind := str(choice.get("kind", ""))
	if kind == "rest":
		var restored := _mend(12)
		_advance_reward()
		_say("Waystation: +%d HP; no draft." % restored)
	elif kind == "forge":
		var upgraded := _replace_starter("brace", "ward stone") if _profile == "ward" else _replace_starter("jab", "ember blade")
		if not upgraded:
			upgraded = _replace_starter("brace", "ward stone") or _replace_starter("jab", "ember blade")
		_advance_reward()
		_say("Workshop improved your starter." if upgraded else "Workshop: no starter left to upgrade.")
	elif kind == "shrine":
		for card in _profiles().get(_profile, {}).get("rare", []):
			if not _card(card).is_empty():
				_offer.append(card)
		if _offer.is_empty() or _deck.size() >= MAX_DECK:
			_advance_reward()
		else:
			_phase = "reward"
			_say("Lantern shrine: take one special card or skip.")
			_checkpoint()
			_fence()
	else:
		_advance_reward()
	_checkpoint()

func _ensure_slots() -> void:
	if _hand_slots.size() != _hand.size():
		_hand_slots.clear()
		for i in _hand.size():
			_hand_slots.append(i)

func _shuffle(pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep: Variant = pile[i]
		pile[i] = pile[j]
		pile[j] = keep

func _draw_cards(count: int) -> void:
	_ensure_slots()
	for i in clampi(count, 0, HAND_LIMIT):
		if _hand.size() >= HAND_LIMIT:
			return
		if _pile.is_empty():
			_pile = _spent.duplicate()
			_spent.clear()
			_shuffle(_pile)
		if _pile.is_empty():
			return
		_hand.append(_pile.pop_back())
		for slot in HAND_LIMIT:
			if slot not in _hand_slots:
				_hand_slots.append(slot)
				break

func _start_turn() -> void:
	guard = _carry
	_carry = 0
	sparks = clampi(int(Variations.rule("turn.sparks", 3)) + _focus - _drain, 1, 12)
	_focus = 0
	_drain = 0
	_turn += 1
	_selected = -1
	_confirm_end = false
	_draw_cards(int(Variations.rule("turn.draw", 5)))
	queue_redraw()

func _intent() -> Array:
	var plan: Array = _foe.get("phase", []) if _second_phase else _foe.get("plan", [["strike", 5]])
	if plan.is_empty():
		plan = [["strike", 5]]
	return plan[_foe_step % plan.size()]

func _eff_damage(intent: Array) -> int:
	var raw := maxi(0, int(intent[1]) + _foe_charge - _foe_weak)
	return roundi(raw * 0.8) if _gentle else raw

func _play(index: int) -> void:
	if _phase != "fight" or index < 0 or index >= _hand.size():
		return
	_ensure_slots()
	var card: String = _hand[index]
	var facts := _card(card)
	var cost := maxi(0, int(facts.get("cost", 0)))
	if cost > sparks:
		_say("%s needs %d sparks" % [card.capitalize(), cost])
		return
	sparks = clampi(sparks + int(facts.get("sparks", 0)) - cost, 0, 12)
	_hand.remove_at(index)
	_hand_slots.remove_at(index)
	# The active card is NOT eligible for its own draw/reshuffle.
	# It goes to the discard only after all its effects finish.
	var before_guard := guard
	var before_foe_guard := _foe_guard
	_foe_guard = maxi(0, _foe_guard - int(facts.get("break_guard", 0)))
	var harm := _harm(int(facts.get("harm", 0)))
	harm += _pierce(int(facts.get("pierce", 0)))
	guard += maxi(0, int(facts.get("guard", 0)))
	_foe_weak += maxi(0, int(facts.get("weaken", 0)))
	_foe_ember = mini(20, _foe_ember + maxi(0, int(facts.get("ember", 0))))
	_focus = mini(6, _focus + maxi(0, int(facts.get("focus", 0))))
	_carry = mini(18, _carry + maxi(0, int(facts.get("carry", 0))))
	var healed := _mend(int(facts.get("mend", 0)))
	_draw_cards(int(facts.get("draw", 0)))
	var effects: Array = []
	if harm > 0:
		effects.append("-%d foe HP" % harm)
	if before_foe_guard > _foe_guard:
		effects.append("-%d foe guard" % (before_foe_guard - _foe_guard))
	if guard > before_guard:
		effects.append("+%d guard" % (guard - before_guard))
	if int(facts.get("mend", 0)) > 0:
		effects.append("+%d HP" % healed)
	_say(card.capitalize() + (": " + ", ".join(effects) if not effects.is_empty() else " played"))
	if facts.has("effect"):
		Variations.emit_event("card.effect", {
			"card": card, "effect": str(facts.effect), "amount": int(facts.get("amount", 0)),
			"harm": _harm, "guard": func(amount: int) -> void: guard += maxi(0, amount),
			"mend": _mend, "draw": _draw_cards, "say": _say,
		})
	if cost == 0 and int(facts.get("draw", 0)) > 0 and int(facts.get("sparks", 0)) > 0:
		_cooldown.append(card)
	else:
		_spent.append(card)
	Variations.emit_event("card.played", {"card": card})
	_feedback = 0.45
	_hit_style = "harm" if harm > 0 or facts.has("effect") else "guard"
	_selected = -1
	_confirm_end = false
	if _foe_health <= 0:
		_win_fight()
	else:
		_check_phase()
		_checkpoint()
	_fence()
	queue_redraw()

# harm() returns actual HP removed beyond guard, not overkill.
func _harm(amount: int) -> int:
	if amount <= 0:
		return 0
	var soaked := mini(_foe_guard, amount)
	_foe_guard -= soaked
	return _pierce(amount - soaked)

func _pierce(amount: int) -> int:
	var removed := mini(maxi(0, _foe_health), maxi(0, amount))
	_foe_health -= removed
	return removed

# Returns actual HP restored. Old children may ignore the return value.
func _mend(amount: int) -> int:
	var gained := mini(maxi(0, _max_health() - health), maxi(0, amount))
	health += gained
	return gained

func _check_phase() -> void:
	if not _second_phase and not (_foe.get("phase", []) as Array).is_empty() and _foe_health * 2 <= int(_foe.get("health", 1)):
		_second_phase = true
		_foe_step = 0
		_foe_charge = 0
		_say("%s changes phase! Read its new intent." % str(_foe.get("name", "The foe")))

func _win_fight() -> void:
	Variations.emit_event("foe.beaten", {"foe": str(_foe.get("name", ""))})
	_fight += 1
	if _fight >= _total():
		_end(true)
		return
	var known: Dictionary = Variations.rule("cards")
	var pool: Array = known.keys().filter(func(card): return known[card].get("reward", true) and (_mode == "expedition" or not known[card].get("expedition", false)))
	_shuffle(pool)
	var offered := clampi(int(Variations.rule("rewards.offered", 3)), 0, 4)
	if _mode == "expedition" and _foe.get("loot", "") == "elite" and offered > 0:
		var rare: Array = _profiles().get(_profile, {}).get("rare", []).duplicate()
		_shuffle(rare)
		for card in rare:
			if not _card(card).is_empty():
				pool.erase(card)
				pool.push_front(card)
				break
		offered = mini(4, offered + 1)
	_offer = pool.slice(0, offered)
	# In a long run, a small respite is part of the route. The major rest vs
	# upgrade choices happen at camps rather than healing through idle turns.
	if _mode == "expedition" and _foe.get("loot", "") != "elite":
		_mend(5 if _gentle else 3)
	_hand.clear()
	_selected = -1
	_confirm_end = false
	if _offer.is_empty() or _deck.size() >= MAX_DECK:
		_advance_reward()
	else:
		_phase = "reward"
		_say("%s falls. Choose a card or skip." % str(_foe.get("name", "The foe")))
	_checkpoint()

func _take(index: int) -> void:
	if _phase != "reward" or index < 0 or index >= _offer.size() or _deck.size() >= MAX_DECK:
		return
	var card: String = _offer[index]
	_deck.append(card)
	Variations.emit_event("card.taken", {"card": card})
	_advance_reward()

func _advance_reward() -> void:
	_offer.clear()
	_selected = -1
	if _mode == "quick":
		_start_fight(0)
	elif _fight in CAMP_AFTER:
		_phase = "camp"
		_say("A quiet camp. Choose one way to prepare.")
		_checkpoint()
	else:
		_phase = "route"
		_say("Choose a route to the next encounter.")
		_checkpoint()
	_fence()

func _camp(choice: int) -> void:
	if _phase != "camp":
		return
	match choice:
		0:
			_say("Rested: +%d HP" % _mend(22 if _gentle else 18))
		1:
			var at := _deck.find("jab")
			if at >= 0 and not _card("ember blade").is_empty():
				_deck[at] = "ember blade"
				_say("One Jab became Ember Blade.")
			else:
				return
		2:
			var at := _deck.find("brace")
			if at >= 0 and not _card("ward stone").is_empty():
				_deck[at] = "ward stone"
				_say("One Brace became Ward Stone.")
			else:
				return
		3:
			var at := _deck.find("jab")
			if at < 0:
				at = _deck.find("brace")
			if at < 0 or _deck.size() <= 7:
				return
			var card: String = _deck[at]
			_deck.remove_at(at)
			_mend(5)
			_say("Removed %s and rested 5 HP." % card.capitalize())
		_:
			return
	_phase = "route"
	_checkpoint()
	_fence()

func _end_turn() -> void:
	if _phase != "fight":
		return
	var intent := _intent()
	var amount := maxi(0, int(intent[1]))
	var foe_name := str(_foe.get("name", "Foe"))
	if _foe_ember > 0:
		var burned := _pierce(_foe_ember)
		_foe_ember = maxi(0, _foe_ember - 2)
		if _foe_health <= 0:
			_say("Ember dealt %d. %s falls." % [burned, foe_name])
			_win_fight()
			return
		_say("Ember dealt %d HP; %d remains." % [burned, _foe_ember])
	match str(intent[0]):
		"strike", "pierce":
			var blow := _eff_damage(intent)
			var soaked := mini(guard, blow) if str(intent[0]) == "strike" else 0
			var lost := mini(health, blow - soaked)
			health -= lost
			_say("%s: %d HP lost, %d blocked" % [foe_name, lost, soaked])
			_foe_charge = 0
			_foe_weak = 0
			_feedback = 0.4
			_hit_style = "foe"
		"guard":
			_foe_guard = mini(60, _foe_guard + amount)
			_say("%s raises guard (%d)." % [foe_name, _foe_guard])
		"heal":
			var restored := mini(amount, int(_foe.health) - _foe_health)
			_foe_health += restored
			_say("%s restores %d HP." % [foe_name, restored])
		"charge":
			_foe_charge = mini(12, _foe_charge + amount)
			_say("%s charges its next attack by %d." % [foe_name, amount])
		"drain":
			_drain = mini(2, _drain + amount)
			_say("%s dims %d sparks next turn." % [foe_name, amount])
		_:
			_say("%s waits." % foe_name)
	_foe_step += 1
	_spent.append_array(_hand)
	_spent.append_array(_cooldown)
	_cooldown.clear()
	_hand.clear()
	Variations.emit_event("turn.ended", {"health": health})
	if health <= 0:
		_end(false)
		return
	_check_phase()
	_start_turn()
	_checkpoint()
	_fence()

func _end(won: bool) -> void:
	_phase = "ended"
	_over = true
	_won = won
	if won and _mode == "expedition":
		_mastery[_profile] = true
	_offer.clear()
	_hand.clear()
	_selected = -1
	_say("All %d encounters completed." % _total() if won else "You fell to %s." % str(_foe.get("name", "the foe")))
	Variations.emit_event("run.ended", {"won": won, "fights": _fight})
	_checkpoint()
	_fence()

func _say(words: String) -> void:
	_note = words
	_history.append(words.left(160))
	if _history.size() > 20:
		_history.pop_front()
	queue_redraw()

func _fence() -> void:
	_nav_index = -1
	_locked_until = Time.get_ticks_msec() + 170
	queue_redraw()

func _checkpoint() -> void:
	if not _save_enabled or Variations.save_slot() == 0:
		return
	_save_status = "Saving..."
	var name := "Quick run" if _mode == "quick" else "Expedition"
	if _phase == "ended":
		name += " complete" if _won else " ended"
	else:
		name += " • Encounter %d" % mini(_fight + 1, maxi(1, _total()))
	if not Variations.checkpoint(name):
		_save_status = "Checkpoint not saved"

func _snapshot() -> Dictionary:
	_ensure_slots()
	return {
		"schema": SCHEMA, "phase": _phase, "mode": _mode, "gentle": _gentle, "quiet": _quiet, "profile": _profile, "mastery": _mastery.duplicate(), "slots": _hand_slots.duplicate(),
		"health": health, "guard": guard, "sparks": sparks, "deck": _deck.duplicate(),
		"pile": _pile.duplicate(), "hand": _hand.duplicate(), "spent": _spent.duplicate(), "cooldown": _cooldown.duplicate(),
		"fight": _fight, "foe": _foe.get("name", ""), "foe_health": _foe_health, "foe_guard": _foe_guard,
		"foe_step": _foe_step, "foe_weak": _foe_weak, "foe_ember": _foe_ember, "foe_charge": _foe_charge,
		"focus": _focus, "carry": _carry, "drain": _drain, "turn": _turn, "second": _second_phase,
		"offer": _offer.duplicate(), "won": _won, "note": _note.left(160), "history": _history.duplicate(),
		"rng_seed": str(_rng.seed), "rng_state": str(_rng.state)
	}

func _valid_cards(value: Variant, maximum: int) -> bool:
	if not value is Array or value.size() > maximum:
		return false
	for card in value:
		if not card is String or _card(card).is_empty():
			return false
	return true

func _restore(s: Dictionary) -> bool:
	for key in ["health", "guard", "sparks", "fight", "foe_health", "foe_guard", "foe_step", "foe_weak", "foe_ember", "foe_charge", "focus", "carry", "drain", "turn"]:
		if s.has(key) and typeof(s[key]) not in [TYPE_INT, TYPE_FLOAT]:
			return false
	var phase := str(s.get("phase", ""))
	var mode := str(s.get("mode", ""))
	if not phase in ["menu", "fight", "reward", "camp", "route", "ended"] or not mode in ["quick", "expedition"]:
		return false
	for key in ["deck", "pile", "hand", "spent", "cooldown", "offer"]:
		if not _valid_cards(s.get(key), HAND_LIMIT if key == "hand" else (4 if key == "offer" else MAX_DECK)):
			return false
	var deck: Array = s.deck
	if phase != "menu" and deck.is_empty():
		return false
	var profile := str(s.get("profile", "balanced"))
	if profile not in _profiles():
		return false
	var routes := Expedition.enrich(Variations.rule("expedition.routes", []), profile)
	var slots: Variant = s.get("slots", [])
	if s.has("slots"):
		if not slots is Array or slots.size() != s.hand.size():
			return false
		var unique := {}
		for slot in slots:
			if typeof(slot) not in [TYPE_INT, TYPE_FLOAT] or int(slot) != float(slot) or int(slot) < 0 or int(slot) >= HAND_LIMIT or unique.has(int(slot)):
				return false
			unique[int(slot)] = true
	var fight := int(s.get("fight", -1))
	var total := (Variations.rule("foes") as Array).size() if mode == "quick" else routes.size()
	if fight < 0 or fight > total or (phase == "fight" and fight >= total):
		return false
	if mode == "quick" and phase in ["camp", "route"]:
		return false
	if phase in ["reward", "camp", "route"] and fight >= total:
		return false
	if phase == "reward" and s.offer.is_empty():
		return false
	var saved_foe := {}
	var foe_name := str(s.get("foe", ""))
	if not foe_name.is_empty():
		var stage := fight if phase == "fight" or (phase == "ended" and not bool(s.get("won", false))) else fight - 1
		if stage >= 0 and stage < total:
			var choices: Array = [Variations.rule("foes")[stage]] if mode == "quick" else routes[stage].get("choices", [])
			for foe in choices:
				if str(foe.get("name", "")) == foe_name:
					saved_foe = foe.duplicate(true)
					break
	if phase == "fight" and saved_foe.is_empty() and profile == "balanced" and mode == "expedition":
		# A 1.2 checkpoint could be on a foe replaced by a new waystation.
		# Let that live fight finish; following routes use the Chronicle.
		var legacy: Array = Variations.rule("expedition.routes", [])
		if fight >= 0 and fight < legacy.size():
			for foe in legacy[fight].get("choices", []):
				if str(foe.get("name", "")) == foe_name:
					saved_foe = foe.duplicate(true)
					break
	if phase == "fight" and saved_foe.is_empty():
		return false
	if phase == "fight":
		# Every live card must occur exactly once across the three piles.
		var owned := {}
		var present := {}
		for card in s.deck:
			owned[card] = int(owned.get(card, 0)) + 1
		for card in s.pile + s.hand + s.spent + s.cooldown:
			present[card] = int(present.get(card, 0)) + 1
		if owned != present:
			return false
		if int(s.get("foe_health", 0)) <= 0 or int(s.foe_health) > int(saved_foe.get("health", 0)):
			return false
	var hpmax := int(Variations.rule("hero.health", 50)) + (12 if mode == "expedition" else 0) + (12 if bool(s.get("gentle", false)) else 0)
	if int(s.get("health", -1)) < 0 or int(s.health) > hpmax or (phase == "fight" and int(s.health) == 0):
		return false
	if not str(s.get("rng_seed", "")).is_valid_int() or not str(s.get("rng_state", "")).is_valid_int():
		return false
	_mode = mode
	_profile = profile
	_route_book = routes
	_mastery.clear()
	var mastery: Variant = s.get("mastery", {})
	if mastery is Dictionary:
		for key in _profiles():
			if mastery.get(key, false) == true:
				_mastery[key] = true
	_gentle = bool(s.get("gentle", false))
	_quiet = bool(s.get("quiet", false))
	_phase = phase
	_health_restore(s)
	_deck = s.deck.duplicate()
	_pile = s.pile.duplicate()
	_hand = s.hand.duplicate()
	_hand_slots.clear()
	for slot in slots:
		_hand_slots.append(int(slot))
	_ensure_slots()
	_spent = s.spent.duplicate()
	_cooldown = s.cooldown.duplicate()
	_offer = s.offer.duplicate()
	_fight = fight
	_foe = saved_foe
	_foe_health = clampi(int(s.get("foe_health", 0)), 0, maxi(0, int(saved_foe.get("health", 0))))
	_foe_guard = clampi(int(s.get("foe_guard", 0)), 0, 60)
	_foe_step = clampi(int(s.get("foe_step", 0)), 0, 1000000)
	_foe_weak = clampi(int(s.get("foe_weak", 0)), 0, 100)
	_foe_ember = clampi(int(s.get("foe_ember", 0)), 0, 20)
	_foe_charge = clampi(int(s.get("foe_charge", 0)), 0, 12)
	_focus = clampi(int(s.get("focus", 0)), 0, 6)
	_carry = clampi(int(s.get("carry", 0)), 0, 18)
	_drain = clampi(int(s.get("drain", 0)), 0, 2)
	_turn = clampi(int(s.get("turn", 0)), 0, 1000000)
	_second_phase = bool(s.get("second", false))
	_over = phase == "ended"
	_won = bool(s.get("won", false))
	_note = str(s.get("note", "")).left(160)
	_history.clear()
	var h: Variant = s.get("history", [])
	if h is Array:
		for line in h.slice(-20):
			_history.append(str(line).left(160))
	_rng.seed = str(s.rng_seed).to_int()
	_rng.state = str(s.rng_state).to_int()
	_selected = -1
	_confirm_end = false
	return true

func _health_restore(s: Dictionary) -> void:
	health = int(s.get("health", _max_health()))
	guard = clampi(int(s.get("guard", 0)), 0, 200)
	sparks = clampi(int(s.get("sparks", 0)), 0, 12)

# Responsive drawing uses the same rectangles as input. A click is accepted
# only against the most recently rendered revision; held/echo events cannot
# cross a phase boundary. Card actions require selection then a fresh play.
var _actions: Array = []
var _drawn_phase := ""
var _drawn_sig := ""
var _ink := Color("f3e7d6")
var _muted := Color("bfc4d8")
var _panel := Color("262739")
var _gold := Color("e8bb73")

func _portrait() -> bool:
	return size.y > size.x * 1.06

func _fs() -> int:
	return 46 if _portrait() else 30

func _small() -> int:
	return 38 if _portrait() else 25

func _text(words: String, rect: Rect2, font_size: int, colour: Color = Color("f3e7d6"), centered: bool = false) -> void:
	var font := ThemeDB.fallback_font
	var fs := font_size
	while fs > maxi(21 if not _portrait() else 24, font_size - 5) and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect.size.x:
		fs -= 1
	draw_string(font, rect.position + Vector2(0, rect.size.y/2.0+fs*0.30), words, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, fs, colour)

func _box(rect: Rect2, color: Color, border: Color = Color("737896")) -> void:
	draw_rect(rect, color)
	draw_rect(rect, border, false, 2.0)

func _hint(action: String, index: int) -> String:
	if _overlay == "choose":
		return str(index + 1) if action == "profile" else "Esc"
	if not _overlay.is_empty():
		if action == "back":
			return "Esc"
		if _overlay == "pause":
			return {"resume":"1", "deck":"2", "history":"3", "help":"4", "abandon":"5"}.get(action, "")
		if _overlay == "confirm":
			return "2" if action == "menu" else ("1" if action == "resume" else "")
		if _overlay == "deck":
			return {"deck":"1", "discard":"2", "prev":"3", "next":"4"}.get(action, "")
		return ""
	if _phase == "menu":
		return {"quick":"1", "expedition":"2", "gentle":"3", "help":"4", "quiet":"5"}.get(action, "")
	if _phase == "ended":
		return {"quick":"1", "expedition":"1", "gentle":"1", "menu":"2", "deck":"3"}.get(action, "")
	if action in ["route", "camp"]:
		return str(index+1)
	return {"pause":"Esc", "deck":"D", "discard":"X", "play":"Enter", "end":"Space", "skip":"S"}.get(action, "")

func _button(label: String, rect: Rect2, action: String, index: int = 0, enabled: bool = true, hot: bool = false) -> void:
	var focused := enabled and _nav_index == _actions.size()
	_box(rect, Color("594346") if hot else (Color("3d435c") if enabled else Color("2e3044")), _gold if enabled and hot else Color("5d657e"))
	if focused:
		draw_rect(rect.grow(-2), Color("78e5dc"), false, 5.0)
	var hint := _hint(action,index)
	var shown := "[%s] %s" % [hint,label] if not hint.is_empty() else label
	_text(shown, rect.grow(-6), _small(), _ink if enabled else _muted.darkened(0.32), true)
	if enabled:
		_actions.append({"rect": rect, "action": action, "index": index, "key": hint})


func _fraction(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(Vector2(size.x*x, size.y*y), Vector2(size.x*w, size.y*h))

func _wrap(words: String, rect: Rect2, fs: int, colour: Color = Color("f3e7d6"), max_lines: int = 3) -> void:
	var font := ThemeDB.fallback_font
	var lines: Array[String] = []
	var line := ""
	for word in words.split(" "):
		var combined := line + (" " if not line.is_empty() else "") + word
		if font.get_string_size(combined, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect.size.x and not line.is_empty():
			lines.append(line)
			line = word
		else:
			line = combined
	if not line.is_empty():
		lines.append(line)
	for i in mini(lines.size(), max_lines):
		draw_string(font, rect.position + Vector2(0, fs*(i+1)*1.22), lines[i], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x, fs, colour)

func _words(facts: Dictionary) -> Array:
	var lines := []
	for part in [["harm", "%d harm"], ["pierce", "%d pierce"], ["guard", "%d guard"], ["break_guard", "break %d guard"],
		["draw", "draw %d"], ["mend", "mend %d"], ["sparks", "+%d spark"], ["weaken", "weaken %d"], ["ember", "ember %d"],
		["focus", "+%d next spark"], ["carry", "carry %d guard"]]:
		if int(facts.get(part[0], 0)) > 0:
			lines.append(part[1] % int(facts.get(part[0], 0)))
	if facts.has("words"):
		lines.append_array(str(facts.words).split("\n"))
	return lines

func _description(card: String) -> String:
	var f := _card(card)
	return "%s • %d spark. %s" % [card.capitalize(), int(f.get("cost",0)), ", ".join(_words(f))]

func _intent_words() -> String:
	var p := _intent()
	match str(p[0]):
		"strike": return "STRIKE %d" % _eff_damage(p)
		"pierce": return "PIERCE %d (ignores guard)" % _eff_damage(p)
		"guard": return "GUARD +%d" % int(p[1])
		"heal": return "HEAL +%d" % int(p[1])
		"charge": return "CHARGE +%d attack" % int(p[1])
		"drain": return "DRAIN %d next spark" % int(p[1])
	return str(p[0]).capitalize()

func _has_playable() -> bool:
	for card in _hand:
		if int(_card(card).get("cost", 0)) <= sparks:
			return true
	return false

func _select(index: int) -> void:
	var shown := _offer if _phase == "reward" else _hand
	if index < 0 or index >= shown.size():
		return
	if _selected == index:
		_confirm_selection()
	else:
		_selected = index
		_nav_index = -1
		_confirm_end = false
		queue_redraw()

func _confirm_selection() -> void:
	if _phase == "fight":
		_play(_selected)
	elif _phase == "reward":
		_take(_selected)

func _request_end() -> void:
	if _phase != "fight":
		return
	if _has_playable() and not _confirm_end:
		_confirm_end = true
		_selected = -1
		queue_redraw()
		return
	_end_turn()

func _signature() -> String:
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [_phase, _overlay, _fight, _turn, str(_hand), str(_offer), str(_hand_slots), str(_deck_page), str(size)]

func _unhandled_input(event: InputEvent) -> void:
	if Time.get_ticks_msec() < _locked_until:
		return
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			if not _overlay.is_empty():
				_overlay = ""
			elif _phase not in ["menu", "ended"]:
				_overlay = "pause"
			_nav_index = -1
			queue_redraw()
			return
		if key in [KEY_TAB, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			if _actions.is_empty() or _drawn_sig != _signature():
				return
			var direction := -1 if key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and event.shift_pressed) else 1
			_nav_index = posmod(_nav_index + direction if _nav_index >= 0 else (0 if direction == 1 else -1), _actions.size())
			queue_redraw()
			return
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			if _nav_index >= 0 and _nav_index < _actions.size() and _drawn_sig == _signature():
				var action: Dictionary = _actions[_nav_index]
				_nav_index = -1
				_dispatch(str(action.action), int(action.index))
			elif _overlay.is_empty() and _phase in ["fight", "reward"]:
				_confirm_selection()
			elif _drawn_sig == _signature() and not _actions.is_empty():
				# Enter without navigation selects the first primary button,
				# not the header's Menu or overlay Back.
				for a in _actions:
					if str(a.get("key", "")) == "1":
						_dispatch(str(a.action), int(a.index))
						break
			return
		if key == KEY_SPACE and _overlay.is_empty() and _phase == "fight":
			_request_end()
			return
		if _overlay.is_empty() and _phase in ["fight", "reward"] and key >= KEY_1 and key <= KEY_9:
			if _phase == "fight":
				_ensure_slots()
				_select(_hand_slots.find(key - KEY_1))
			else:
				_select(key - KEY_1)
			return
		var hint := str(key - KEY_0) if key >= KEY_1 and key <= KEY_9 else ("D" if key == KEY_D else ("X" if key == KEY_X else ("S" if key == KEY_S else "")))
		if not hint.is_empty() and _drawn_sig == _signature():
			for a in _actions:
				if str(a.get("key", "")) == hint:
					_nav_index = -1
					_dispatch(str(a.action), int(a.index))
					return
		return
	if event is InputEventScreenTouch and event.pressed:
		if _drawn_phase != _phase or _drawn_sig != _signature():
			return
		for action in _actions:
			if action.rect.has_point(event.position):
				_nav_index = -1
				_dispatch(str(action.action), int(action.index))
				return

func _dispatch(action: String, index: int) -> void:
	match action:
		"quick": _begin("quick")
		"expedition", "gentle":
			_pending_gentle = action == "gentle"
			_overlay = "choose"
		"profile":
			var keys := ["balanced", "ember", "ward"]
			if index >= 0 and index < keys.size():
				_begin("expedition", _pending_gentle, keys[index])
		"card": _select(index)
		"play": _confirm_selection()
		"end": _request_end()
		"skip": _advance_reward()
		"route": _start_fight(index)
		"camp": _camp(index)
		"deck":
			_overlay = "deck"
			_deck_page = 0
			_deck_view = "deck"
		"discard":
			_overlay = "deck"
			_deck_page = 0
			_deck_view = "discard"
		"history":
			_overlay = "history"
		"prev": _deck_page = maxi(0, _deck_page-1)
		"next": _deck_page += 1
		"pause": _overlay = "pause"
		"resume", "back": _overlay = ""
		"quiet":
			_quiet = not _quiet
			_checkpoint()
		"help": _overlay = "help"
		"abandon": _overlay = "confirm"
		"menu":
			_phase = "menu"
			_over = false
			_deck.clear()
			_hand.clear()
			_pile.clear()
			_spent.clear()
			_cooldown.clear()
			_offer.clear()
			_foe.clear()
			_fight = 0
			_overlay = ""
			_selected = -1
			_checkpoint()
			_fence()
	queue_redraw()

func _draw() -> void:
	_actions.clear()
	_drawn_phase = _phase
	_drawn_sig = _signature()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06,0.07,0.13,0.78))
	if _phase == "menu":
		_draw_menu()
	elif _phase == "ended":
		_draw_ended()
	elif _phase == "fight":
		_draw_fight()
	elif _phase == "reward":
		_draw_reward()
	elif _phase == "route":
		_draw_route()
	elif _phase == "camp":
		_draw_camp()
	if not _overlay.is_empty():
		_draw_overlay()

func _draw_menu() -> void:
	var fs := _fs()
	_text(str(Variations.rule("display.title", "Emberhand")).to_upper(), _fraction(0.08,0.06,0.84,0.09), fs+22,_gold,true)
	_text("Lantern Chronicle · three distinct journeys", _fraction(0.08,0.15,0.84,0.045),fs,_ink,true)
	Art.creature(self,Vector2(size.x*0.5,size.y*0.28),minf(size.x,size.y)*0.085,"hound",Color("e4a854"))
	_button("Quick warm-up • 3 encounters", _fraction(0.20,0.40,0.60,0.10),"quick",0,true,true)
	_button("Chronicle • %d / 3 badges" % _mastery.size(), _fraction(0.20,0.53,0.60,0.10),"expedition",0,true,true)
	_button("Gentle Chronicle", _fraction(0.20,0.66,0.60,0.085),"gentle")
	_button("How to play", _fraction(0.20,0.78,0.29,0.075),"help")
	_button("Motion: " + ("soft" if _quiet else "normal"), _fraction(0.51,0.78,0.29,0.075),"quiet")
	_text("1–5 choose · Tab / arrows + Enter · Esc back",_fraction(.04,.865,.92,.035),_small(),_muted,true)
	_text(_save_status,_fraction(0.04,0.91,0.92,0.04),_small(),_muted,true)

func _header(title: String, extra: String = "") -> void:
	_text(title,_fraction(0.03,0.007,0.68,0.035),_fs(),_gold)
	_text(extra,_fraction(0.03,0.045,0.70,0.035),_small(),_muted)
	_button("Menu",_fraction(0.78,0.013,0.19,0.055),"pause")
	_text(_save_status,_fraction(0.03,0.080,0.94,0.025),_small()-3,_muted)

func _draw_fight() -> void:
	var title := "Encounter %d / %d" % [_fight+1,_total()]
	if _mode == "expedition":
		title = "%s · Act %d · %s" % [_profile_name(),int(_route().get("act",1)),title]
	_header(title,"Turn %d • %s" % [_turn,str(_foe.get("name","Foe"))])
	var hero := _fraction(0.03,0.12,0.34 if _portrait() else 0.25,0.25)
	_box(hero,_panel)
	var avatar_kind := "monk"
	Art.creature(self,hero.position+Vector2(hero.size.x*0.5,hero.size.y*0.25),minf(hero.size.x*0.25,hero.size.y*0.23),avatar_kind,Color("6aa8c9"),_feedback if _hit_style=="foe" and not _quiet else 0.0)
	_text("YOU",Rect2(hero.position+Vector2(0,hero.size.y*0.47),Vector2(hero.size.x,hero.size.y*0.10)),_small(),_gold,true)
	_text("HP %d / %d" % [health,_max_health()],Rect2(hero.position+Vector2(0,hero.size.y*0.56),Vector2(hero.size.x,hero.size.y*0.12)),_small(),_ink,true)
	var hpbar:=Rect2(hero.position+Vector2(hero.size.x*0.07,hero.size.y*0.70),Vector2(hero.size.x*0.86,hero.size.y*0.04))
	draw_rect(hpbar,Color("101222"))
	draw_rect(Rect2(hpbar.position,Vector2(hpbar.size.x*clampf(float(health)/maxi(1,_max_health()),0,1),hpbar.size.y)),Color("62bc9b"))
	_text("Guard %d" % guard,Rect2(hero.position+Vector2(0,hero.size.y*0.76),Vector2(hero.size.x,hero.size.y*0.10)),_small(),Color("8ecaf5"),true)
	_text("Sparks %d" % sparks,Rect2(hero.position+Vector2(0,hero.size.y*0.87),Vector2(hero.size.x,hero.size.y*0.10)),_small(),_gold,true)
	var foe := _fraction(0.39 if _portrait() else 0.30,0.12,0.58 if _portrait() else 0.67,0.25)
	_box(foe,_panel)
	var kind := str(_foe.get("art","hound" if _fight==0 else ("monk" if _fight==1 else "furnace")))
	var center := foe.position+Vector2(foe.size.x*(0.5 if _portrait() else 0.22),foe.size.y*0.32)
	Art.creature(self,center,minf(foe.size.x*(0.24 if _portrait() else 0.16),foe.size.y*0.29),kind,Color(str(_foe.get("colour","e4a854"))),_feedback if _hit_style=="harm" and not _quiet else 0.0)
	var info_x := 0.02 if _portrait() else 0.45
	var info_w := 0.96 if _portrait() else 0.53
	var top := 0.61 if _portrait() else 0.12
	_text("HP %d / %d • Guard %d" % [_foe_health,int(_foe.get("health",1)),_foe_guard],Rect2(foe.position+Vector2(foe.size.x*info_x,foe.size.y*top),Vector2(foe.size.x*info_w,foe.size.y*0.13)),_small(),_ink)
	_text(_intent_words(),Rect2(foe.position+Vector2(foe.size.x*info_x,foe.size.y*(top+0.14)),Vector2(foe.size.x*info_w,foe.size.y*0.13)),_small(),_gold)
	var status := "Ember %d · Weak %d" % [_foe_ember,_foe_weak]
	if _second_phase:
		status += " • Phase 2"
	_text(status,Rect2(foe.position+Vector2(foe.size.x*info_x,foe.size.y*(top+0.25)),Vector2(foe.size.x*info_w,foe.size.y*0.10)),_small()-3,_muted)
	_text(_note,_fraction(0.03,0.378,0.94,0.036),_small(),_ink,true)
	_text("Next turn: +%d sparks • %d carried guard" % [_focus,_carry],_fraction(0.03,0.414,0.94,0.025),_small()-3,_muted,true)
	_render_cards(_hand,false)
	var selected := _selected >= 0 and _selected < _hand.size()
	var desc := _description(_hand[_selected]) if selected else "Select a numbered slot, then Enter or Play."
	_text(desc,_fraction(0.03,0.825,0.94,0.037),_small(),_muted,true)
	var can_play := selected and int(_card(_hand[_selected]).get("cost",0))<=sparks
	_button("Play",_fraction(0.03,0.87,0.22,0.067),"play",0,can_play,true)
	_button("Confirm end?" if _confirm_end else "End turn",_fraction(0.27,0.87,0.26,0.067),"end",0,true,true)
	_button("Deck %d" % _deck.size(),_fraction(0.55,0.87,0.19,0.067),"deck")
	_button("Spent %d" % (_spent.size()+_cooldown.size()),_fraction(0.76,0.87,0.21,0.067),"discard")
	_text("Draw %d · 1–9 select · Enter play · Space end · Tab focus" % _pile.size(),_fraction(0.03,0.945,0.94,0.035),_small()-4,_muted,true)

func _card_rect(index: int, count: int) -> Rect2:
	var cols := mini(3,count) if _portrait() else mini(5,count)
	cols = maxi(1,cols)
	var rows := maxi(1,ceili(float(count)/cols))
	var row := floori(float(index) / cols)
	var col := index % cols
	var in_row := mini(cols,count-row*cols)
	var width := size.x*0.94/cols
	var height := size.y*0.366/rows
	var left := (size.x-width*in_row)/2.0
	return Rect2(left+col*width,size.y*0.449+row*height,width,height).grow(-5.0)

func _render_cards(shown: Array, rewards: bool) -> void:
	if not rewards:
		_ensure_slots()
		# Deliberately fixed grid throughout a turn: no shifting surviving cards
		# or enlarging the last one. Drawn cards occupy the vacant slots.
		for slot in HAND_LIMIT:
			if slot not in _hand_slots:
				var empty := _card_rect(slot,HAND_LIMIT)
				draw_rect(empty,Color("202434"),false,2.0)
				_text(str(slot+1),Rect2(empty.position+Vector2(6,0),Vector2(empty.size.x-12,empty.size.y*.23)),_small()-3,Color("62677b"))
	for i in shown.size():
		var slot: int = i if rewards else _hand_slots[i]
		var rect := _card_rect(slot,shown.size() if rewards else HAND_LIMIT)
		var f := _card(shown[i])
		var colour := Color(str(f.get("colour","a08bbf")))
		var playable := rewards or int(f.get("cost",0))<=sparks
		_box(rect,Color("363b56") if playable else Color("282c42"),colour.darkened(0.1))
		var head := Rect2(rect.position,Vector2(rect.size.x,rect.size.y*.25))
		draw_rect(head,colour.darkened(0.3 if playable else 0.65))
		var fs := maxi(22 if not _portrait() else 24,mini(_small(),int(rect.size.y*0.19)))
		_text("%d · %s" % [slot+1,str(shown[i]).capitalize()],Rect2(head.position+Vector2(5,0),Vector2(head.size.x-10,head.size.y)),fs,_ink,true)
		var badge := Rect2(rect.position+Vector2(5,head.size.y+1),Vector2(rect.size.x*.72,rect.size.y*.16))
		_text("%d spark" % int(f.get("cost",0)),badge,fs,_gold)
		if i == _selected:
			draw_rect(rect.grow(-2),Color("74f4e1"),false,7.0)
			_text("✓",Rect2(rect.position+Vector2(rect.size.x*.78,head.size.y+1),Vector2(rect.size.x*.20,rect.size.y*.16)),fs+3,Color("74f4e1"),true)
		if _nav_index == _actions.size():
			draw_rect(rect.grow(-9),Color("f7f5f1"),false,3.0)
		var words := _words(f)
		var show_art := rect.size.y >= 220
		if show_art:
			Art.icon(self,rect.position+Vector2(rect.size.x*.85,rect.size.y*.43),minf(rect.size.x,rect.size.y)*.075,f,colour)
		var ef_size := maxi(22 if not _portrait() else 24,mini(_small(),int(rect.size.y*.18)))
		for k in mini(words.size(),3):
			_text(str(words[k]),Rect2(rect.position+Vector2(5,rect.size.y*(0.47+0.16*k)),Vector2(rect.size.x-10,rect.size.y*.153)),ef_size,_ink if playable else _muted,true)
		_actions.append({"rect":rect,"action":"card","index":i,"key":str(slot+1)})

func _draw_reward() -> void:
	_header("Encounter %d complete" % _fight,"Deck reward · S skips · D deck")
	Art.creature(self,Vector2(size.x*.5,size.y*.23),minf(size.x,size.y)*.08,"sprite",Color("d6ad67"))
	_text("%s • HP %d / %d" % [str(_foe.get("name","Lantern shrine")),health,_max_health()],_fraction(.03,.34,.94,.055),_fs(),_gold,true)
	_text("Rare draft from an elite trial." if _foe.get("loot","")=="elite" else "Choose one card, or keep your deck lean.",_fraction(.03,.40,.94,.04),_small(),_muted,true)
	_render_cards(_offer,true)
	var selected := _selected >= 0 and _selected < _offer.size()
	_text(_description(_offer[_selected]) if selected else "1–4 select · Enter takes · S skips",_fraction(.03,.825,.94,.037),_small(),_muted,true)
	_button("Take card",_fraction(.05,.872,.38,.072),"play",0,selected,true)
	_button("Skip reward",_fraction(.45,.872,.28,.072),"skip")
	_button("View deck",_fraction(.75,.872,.20,.072),"deck")

func _draw_route() -> void:
	var route := _route()
	_header("%s · Act %d · %s" % [_profile_name(),int(route.get("act",1)),str(route.get("place","The trail"))],"Encounter %d / %d • HP %d / %d" % [_fight+1,_total(),health,_max_health()])
	_wrap(str(route.get("story","Choose an encounter.")),_fraction(.06,.14,.88,.09),_fs(),_ink,2)
	_text("Choose your route · 1–2 or Tab + Enter",_fraction(.06,.22,.88,.055),_fs(),_gold,true)
	var choices: Array = route.get("choices",[])
	for i in choices.size():
		var f: Dictionary = choices[i]
		var rect := _fraction(.06,.29+i*.27,.88,.25) if _portrait() else _fraction(.05+i*.46,.29,.44,.50)
		if choices.size()==1 and not _portrait():
			rect = _fraction(.22,.29,.56,.50)
		_box(rect,_panel)
		var center := rect.position+Vector2(rect.size.x*(0.18 if _portrait() else 0.5),rect.size.y*(.30 if _portrait() else .235))
		Art.creature(self,center,minf(rect.size.x*0.15,rect.size.y*(.24 if _portrait() else .19)),str(f.get("art","hound")),Color(str(f.get("colour","e4a854"))))
		var tx := .36 if _portrait() else .04
		var tw := .61 if _portrait() else .92
		var ty := .06 if _portrait() else .44
		_text("%s · %s" % [str(f.get("name","Foe")),"WAYSTATION" if f.has("kind") else ("%d HP · ELITE" % int(f.get("health",1)) if f.get("loot","")=="elite" else "%d HP" % int(f.get("health",1)))],Rect2(rect.position+Vector2(rect.size.x*tx,rect.size.y*ty),Vector2(rect.size.x*tw,rect.size.y*.12)),_small(),_gold)
		_wrap(str(f.get("clue","Read the enemy intent.")),Rect2(rect.position+Vector2(rect.size.x*tx,rect.size.y*(ty+.14)),Vector2(rect.size.x*tw,rect.size.y*.20)),_small()-3,_ink,3)
		_button(("Visit " if f.has("kind") else "Face ") + str(f.get("name","foe")),Rect2(rect.position+Vector2(rect.size.x*.06,rect.size.y*(.76 if _portrait() else .84)),Vector2(rect.size.x*.88,rect.size.y*(.21 if _portrait() else .13))),"route",i,true,true)
	_button("Inspect deck",_fraction(.28,.88,.44,.075),"deck")

func _draw_camp() -> void:
	_header("Quiet camp","HP %d / %d • Next encounter %d" % [health,_max_health(),_fight+1])
	Art.creature(self,Vector2(size.x*.5,size.y*.23),minf(size.x,size.y)*.065,"sprite",Color("d8b465"))
	_text("Rest, upgrade, or trim your deck. Choose one.",_fraction(.03,.32,.94,.049),_small(),_gold,true)
	_button("Rest +%d HP" % (22 if _gentle else 18),_fraction(.10,.40,.80,.095),"camp",0,true,true)
	_button("Upgrade Jab → Ember Blade",_fraction(.10,.51,.80,.095),"camp",1,"jab" in _deck)
	_button("Upgrade Brace → Ward Stone",_fraction(.10,.62,.80,.095),"camp",2,"brace" in _deck)
	_button("Remove one starter card • +5 HP",_fraction(.10,.73,.80,.095),"camp",3,_deck.size()>7 and ("jab" in _deck or "brace" in _deck))
	_button("Inspect deck",_fraction(.28,.86,.44,.075),"deck")

func _draw_ended() -> void:
	Art.creature(self,Vector2(size.x*.5,size.y*.21),minf(size.x,size.y)*.1,"sprite",Color("e4b95e") if _won else Color("9290bc"))
	_text("%s badge earned" % _profile_name() if _won and _mode=="expedition" else ("Victory" if _won else "Run ended"),_fraction(.06,.34,.88,.09),_fs()+12,_gold,true)
	_text(_note,_fraction(.06,.43,.88,.06),_fs(),_ink,true)
	_text("Stops %d / %d · HP %d · Chronicle %d/3" % [_fight,_total(),health,_mastery.size()],_fraction(.06,.50,.88,.05),_small(),_muted,true)
	_button(("Choose another journey" if _mode=="expedition" else "Play again"),_fraction(.18,.60,.64,.095),"quick" if _mode=="quick" else ("gentle" if _gentle else "expedition"),0,true,true)
	_button("Main menu",_fraction(.18,.72,.64,.085),"menu")
	_button("View final deck",_fraction(.20,.83,.60,.075),"deck")
	_text(_save_status,_fraction(.03,.94,.94,.033),_small()-3,_muted,true)

func _draw_overlay() -> void:
	_actions.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.04,0.05,0.10,.94))
	_box(_fraction(.05,.05,.90,.90),_panel)
	_button("Back",_fraction(.72,.075,.20,.065),"back")
	if _overlay == "pause":
		_text("Paused",_fraction(.10,.09,.60,.065),_fs()+8,_gold)
		_text("Your run waits here.",_fraction(.10,.20,.80,.05),_fs(),_ink,true)
		_button("Resume",_fraction(.15,.31,.70,.10),"resume",0,true,true)
		_button("Deck and discard",_fraction(.15,.43,.70,.09),"deck")
		_button("Battle log",_fraction(.15,.54,.70,.09),"history")
		_button("How to play",_fraction(.15,.65,.70,.09),"help")
		_button("Abandon this run",_fraction(.19,.78,.62,.085),"abandon")
	elif _overlay == "choose":
		_text("Choose a journey", _fraction(.10,.10,.60,.065),_fs()+4,_gold)
		_text("Earn all 3 badges · choose any order · %s" % ("Gentle" if _pending_gentle else "Normal"),_fraction(.10,.19,.80,.055),_small(),_ink,true)
		var keys := ["balanced", "ember", "ward"]
		for i in keys.size():
			var key: String = keys[i]
			var f: Dictionary = _profiles()[key]
			var y := .29+i*.20
			_button(str(f.name) + (" · ✓" if _mastery.has(key) else ""), _fraction(.12,y,.76,.075),"profile",i,true,true)
			_text(str(f.subtitle),_fraction(.12,y+.077,.76,.047),_small(),_ink,true)
			_text(str(f.story),_fraction(.12,y+.126,.76,.045),_small()-2,_muted,true)
	elif _overlay == "confirm":
		_text("Abandon this run?",_fraction(.10,.18,.80,.10),_fs()+4,_gold,true)
		_wrap("This resets the current deck and checkpoint. Your run cannot be recovered from this slot.",_fraction(.12,.35,.76,.15),_fs(),_ink,4)
		_button("Keep playing",_fraction(.12,.57,.76,.10),"resume",0,true,true)
		_button("Abandon and return",_fraction(.12,.72,.76,.10),"menu")
	elif _overlay == "help":
		_text("How to play",_fraction(.10,.09,.60,.065),_fs()+6,_gold)
		var paragraphs := [
			"Select a card to read it, then tap again or Play. Cards spend sparks; Kindle and focus restore sparks. Kindle returns to the discard next turn.",
			"Read the foe's next intent. Your guard resets each turn; carry preserves extra guard. The foe keeps guard until it is broken.",
			"Ember harms the foe before its action, then fades. Pierce bypasses guard. Weak reduces the next attack.",
			"Chronicle has three distinct journeys. Fight for a draft, take a risky elite for a rare, or visit a rest stop or workshop instead. Earn all three badges.",
			"Keyboard: numbered buttons or Tab/arrow focus + Enter everywhere. In battle, 1–9 select a slot, Enter plays, Space ends; D deck, X spent, S skips reward, Esc menu/back."
		]
		for i in paragraphs.size():
			_wrap(paragraphs[i],_fraction(.10,.19+i*.135,.80,.11),_small(),_ink,4)
	elif _overlay == "history":
		_text("Battle log",_fraction(.10,.09,.60,.065),_fs()+6,_gold)
		var recent := _history.slice(-10)
		for i in recent.size():
			_text(str(recent[i]),_fraction(.10,.20+i*.061,.80,.055),_small(),_ink)
	else:
		var cards := _spent + _cooldown if _deck_view=="discard" else _deck
		var counts := {}
		for card in cards:
			counts[card] = int(counts.get(card,0))+1
		var names := counts.keys()
		names.sort()
		var per := 7 if _portrait() else 8
		_deck_page = mini(_deck_page,maxi(0,ceili(float(names.size())/per)-1))
		_text("Deck ledger",_fraction(.10,.09,.60,.065),_fs()+6,_gold)
		_button("Owned %d" % _deck.size(),_fraction(.10,.17,.38,.065),"deck",0,true,_deck_view=="deck")
		_button("Spent %d" % (_spent.size()+_cooldown.size()),_fraction(.51,.17,.38,.065),"discard",0,true,_deck_view=="discard")
		for i in mini(per,maxi(0,names.size()-_deck_page*per)):
			var name: String = names[_deck_page*per+i]
			_text("%d × %s" % [counts[name],_description(name)],_fraction(.10,.27+i*.068,.80,.064),_small(),_ink)
		_button("Previous",_fraction(.10,.84,.36,.075),"prev",0,_deck_page>0)
		_button("Next",_fraction(.54,.84,.36,.075),"next",0,(_deck_page+1)*per<names.size())
