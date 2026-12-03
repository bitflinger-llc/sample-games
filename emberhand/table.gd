extends Control
## The table: the foe at the top, your hand along the bottom. Keys: 1 to 9
## play or take a card, space ends the turn.

var health := 0
var guard := 0
var sparks := 0
var _deck: Array = []         # every card you own
var _pile: Array = []
var _hand: Array = []
var _spent: Array = []
var _fight := 0
var _foe := {}
var _foe_health := 0
var _foe_guard := 0
var _foe_step := 0
var _foe_weak := 0            # taken off the foe's next strike
var _offer: Array = []        # reward cards on show, between fights
var _over := false
var _over_at := 0
var _note := ""
var _tint := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rng.randomize()
	_begin()


func _begin() -> void:
	_deck = (Variations.rule("deck.start") as Array).duplicate()
	health = int(Variations.rule("hero.health", 50))
	_fight = 0
	_over = false
	_start_fight()


func _card(card: String) -> Dictionary:
	return (Variations.rule("cards") as Dictionary).get(card, {})


func _start_fight() -> void:
	var foes: Array = Variations.rule("foes")
	_foe = foes[_fight]
	_foe_health = int(_foe.get("health", 10))
	_foe_guard = 0
	_foe_step = 0
	_foe_weak = 0
	_offer.clear()
	_pile = _deck.duplicate()
	_shuffle(_pile)
	_hand.clear()
	_spent.clear()
	_note = "%s stands in the way" % str(_foe.get("name", "A foe"))
	_start_turn()


func _shuffle(pile: Array) -> void:
	for i in range(pile.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var keep: Variant = pile[i]
		pile[i] = pile[j]
		pile[j] = keep


func _draw_cards(count: int) -> void:
	for i in count:
		if _pile.is_empty():
			_pile = _spent.duplicate()
			_spent.clear()
			_shuffle(_pile)
		if _pile.is_empty() or _hand.size() >= 9:
			return
		_hand.append(_pile.pop_back())


func _start_turn() -> void:
	guard = 0
	sparks = int(Variations.rule("turn.sparks", 3))
	_draw_cards(int(Variations.rule("turn.draw", 5)))
	queue_redraw()


func _intent() -> Array:
	var plan: Array = _foe.get("plan", [["strike", 5]])
	return plan[_foe_step % plan.size()]


func _play(index: int) -> void:
	if index < 0 or index >= _hand.size():
		return
	var card: String = _hand[index]
	var facts := _card(card)
	if int(facts.get("cost", 0)) > sparks:
		_note = "%s needs %d sparks" % [card.capitalize(), int(facts.get("cost", 0))]
		queue_redraw()
		return
	sparks += int(facts.get("sparks", 0)) - int(facts.get("cost", 0))
	_hand.remove_at(index)
	_spent.append(card)
	_harm(int(facts.get("harm", 0)))
	guard += int(facts.get("guard", 0))
	_foe_weak += int(facts.get("weaken", 0))
	_mend(int(facts.get("mend", 0)))
	_draw_cards(int(facts.get("draw", 0)))
	_note = "You play %s" % card.capitalize()
	# A card can name an `effect` this table doesn't know. A game built on
	# this one hears `card.effect` and does the work with the functions it is
	# handed, so a new kind of card needs no change here.
	if facts.has("effect"):
		Variations.emit_event("card.effect", {
			"card": card,
			"effect": str(facts.effect),
			"amount": int(facts.get("amount", 0)),
			"harm": _harm,
			"guard": func(amount: int) -> void: guard += maxi(0, amount),
			"mend": _mend,
			"draw": _draw_cards,
			"say": func(words: String) -> void: _note = words,
		})
	Variations.emit_event("card.played", {"card": card})
	if _foe_health <= 0:
		_win_fight()
	queue_redraw()


## Harm the foe. Its guard soaks what it can, and the rest comes off its
## health. Answers with how much got through.
func _harm(amount: int) -> int:
	if amount <= 0:
		return 0
	var soaked := mini(_foe_guard, amount)
	_foe_guard -= soaked
	_foe_health -= amount - soaked
	return amount - soaked


func _mend(amount: int) -> void:
	health = mini(int(Variations.rule("hero.health", 50)), health + maxi(0, amount))


func _win_fight() -> void:
	Variations.emit_event("foe.beaten", {"foe": str(_foe.get("name", ""))})
	_fight += 1
	if _fight >= (Variations.rule("foes") as Array).size():
		_end(true)
		return
	var known: Dictionary = Variations.rule("cards")
	var pool: Array = known.keys().filter(func(card: String) -> bool: return known[card].get("reward", true))
	_shuffle(pool)
	_offer = pool.slice(0, int(Variations.rule("rewards.offered", 3)))
	if _offer.is_empty():
		_start_fight()
	else:
		_hand.clear()
		_note = "%s falls. Take one card for your deck" % str(_foe.get("name", "The foe"))


func _take(index: int) -> void:
	if index < 0 or index >= _offer.size():
		return
	_deck.append(_offer[index])
	Variations.emit_event("card.taken", {"card": _offer[index]})
	_start_fight()


func _end_turn() -> void:
	var intent := _intent()
	if str(intent[0]) == "strike":
		var blow := maxi(0, int(intent[1]) - _foe_weak)
		var soaked := mini(guard, blow)
		health -= blow - soaked
		_note = "%s strikes for %d. Your guard takes %d" % [str(_foe.get("name", "The foe")), blow, soaked]
	else:
		_foe_guard += int(intent[1])
		_note = "%s raises its guard" % str(_foe.get("name", "The foe"))
	_foe_weak = 0
	_foe_step += 1
	_spent.append_array(_hand)
	_hand.clear()
	Variations.emit_event("turn.ended", {"health": health})
	if health <= 0:
		_end(false)
		return
	_start_turn()


func _end(won: bool) -> void:
	_over = true
	_over_at = Time.get_ticks_msec()
	_hand.clear()
	_note = "All three fall. Touch for a new run" if won else "You fall to %s. Touch to start over" % str(_foe.get("name", "the foe"))
	Variations.emit_event("run.ended", {"won": won, "fights": _fight})
	queue_redraw()


func _card_rect(index: int, count: int) -> Rect2:
	var wide := minf(size.x * 0.125, size.x * 0.78 / maxi(count, 1))
	var left := size.x * 0.41 - wide * count / 2.0
	return Rect2(left + index * wide, size.y * 0.58, wide, size.y * 0.36).grow_individual(-5, 0, -5, 0)


func _end_rect() -> Rect2:
	return Rect2(size.x * 0.83, size.y * 0.7, size.x * 0.14, size.y * 0.14)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _over:
		if pressed and Time.get_ticks_msec() - _over_at > 1200:
			_begin()
		return
	var choosing := not _offer.is_empty()
	var shown: Array = _offer if choosing else _hand
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and not choosing:
			_end_turn()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			if choosing:
				_take(event.keycode - KEY_1)
			else:
				_play(event.keycode - KEY_1)
	elif event is InputEventScreenTouch and event.pressed:
		if not choosing and _end_rect().has_point(event.position):
			_end_turn()
			return
		for i in shown.size():
			if _card_rect(i, shown.size()).has_point(event.position):
				if choosing:
					_take(i)
				else:
					_play(i)
				return


func _words(facts: Dictionary) -> Array:
	var lines := []
	for part in [["harm", "%d harm"], ["guard", "%d guard"], ["draw", "draw %d"], ["mend", "mend %d"], ["sparks", "+%d spark"], ["weaken", "weaken %d"]]:
		if int(facts.get(part[0], 0)) > 0:
			lines.append(part[1] % int(facts.get(part[0], 0)))
	# A card with an effect of its own says what it does in `words`.
	if facts.has("words"):
		lines.append(str(facts.words))
	return lines


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	var foes: Array = Variations.rule("foes")
	draw_string(font, Vector2(size.x * 0.03, size.y * 0.07), "Fight %d of %d" % [mini(_fight + 1, foes.size()), foes.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ink)
	draw_string(font, Vector2(0, size.y * 0.52), _note, HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.82, 22, ink)
	# The foe, its health and what it means to do next.
	if _offer.is_empty() and not _over:
		var middle := Vector2(size.x * 0.41, size.y * 0.24)
		var colour := Color(str(_foe.get("colour", "f0ecfa")))
		draw_circle(middle, size.y * 0.11, colour)
		draw_string(font, Vector2(middle.x - 200, middle.y - size.y * 0.14), str(_foe.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, 400, 26, ink)
		var bar := Rect2(middle.x - 150, middle.y + size.y * 0.13, 300, 16)
		draw_rect(bar, ink.darkened(0.6))
		draw_rect(Rect2(bar.position, Vector2(300.0 * clampf(float(_foe_health) / float(_foe.get("health", 1)), 0.0, 1.0), 16)), colour)
		draw_string(font, Vector2(bar.position.x, bar.position.y + 40), "%d health%s" % [maxi(_foe_health, 0), ("   %d guard" % _foe_guard) if _foe_guard > 0 else ""], HORIZONTAL_ALIGNMENT_CENTER, 300, 20, ink)
		var intent := _intent()
		var plan := ("Next: strikes for %d" % maxi(0, int(intent[1]) - _foe_weak)) if str(intent[0]) == "strike" else "Next: guards for %d" % int(intent[1])
		draw_string(font, Vector2(middle.x + size.y * 0.14, middle.y), plan, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	# You.
	var left := size.x * 0.03
	draw_string(font, Vector2(left, size.y * 0.2), "Health %d" % maxi(health, 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(left, size.y * 0.27), "Guard %d" % guard, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, _tint.guard)
	draw_string(font, Vector2(left, size.y * 0.34), "Sparks %d" % sparks, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("f6b93b"))
	draw_string(font, Vector2(left, size.y * 0.41), "Deck %d   Spent %d" % [_pile.size(), _spent.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, ink.darkened(0.25))
	var shown: Array = _offer if not _offer.is_empty() else _hand
	for i in shown.size():
		var rect := _card_rect(i, shown.size())
		var facts := _card(shown[i])
		var playable: bool = not _offer.is_empty() or int(facts.get("cost", 0)) <= sparks
		var face: Color = _tint.card
		draw_rect(rect, face if playable else face.darkened(0.35))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.22)), Color(str(facts.get("colour", "9d94b8"))))
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.15), str(shown[i]).capitalize(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, Color.WHITE)
		draw_circle(rect.position + Vector2(18, 18), 15, Color("17141f"))
		draw_string(font, rect.position + Vector2(3, 25), str(int(facts.get("cost", 0))), HORIZONTAL_ALIGNMENT_CENTER, 30, 18, Color("f6b93b"))
		var lines := _words(facts)
		for line in lines.size():
			draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * (0.45 + 0.14 * line)), lines[line], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, Color("f0ecfa"))
	if _offer.is_empty() and not _over:
		var button := _end_rect()
		draw_rect(button, _tint.button)
		draw_string(font, Vector2(button.position.x, button.position.y + button.size.y * 0.6), "End turn", HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 24, Color("f0ecfa"))
