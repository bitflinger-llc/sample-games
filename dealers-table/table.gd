extends Control
## A card is a number from 0 to 51: its rank is the number modulo 13 (0 is
## the ace) and its suit the number divided by 13. Keys: H, S and D.

const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

var chips := 0
var _pack: Array[int] = []
var _yours: Array[int] = []
var _dealers: Array[int] = []
var _stake := 0
var _hand := 0
var _settled := false
var _settled_at := 0
var _over := false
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
	chips = int(Variations.rule("chips.start", 100))
	_hand = 0
	_over = false
	_pack.clear()
	_deal()


func _take() -> int:
	if _pack.is_empty():
		# The deck is a slot. Whatever fills it hands back the cards to shuffle,
		# as numbers from 0 to 51; a card may come more than once.
		for card in Variations.slot("deck").build.call():
			if int(card) >= 0 and int(card) < 52:
				_pack.append(int(card))
		if _pack.is_empty():
			for card in 52:
				_pack.append(card)
		for i in range(_pack.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var keep := _pack[i]
			_pack[i] = _pack[j]
			_pack[j] = keep
	return _pack.pop_back()


func _deal() -> void:
	_hand += 1
	_stake = int(Variations.rule("stake", 10))
	_yours = [_take(), _take()]
	_dealers = [_take(), _take()]
	_settled = false
	_note = ""
	if _total(_yours) == int(Variations.rule("target", 21)):
		_settle()


## The best total of a hand: an ace counts eleven while that does not pass
## the target, and one otherwise.
func _total(cards: Array[int]) -> int:
	var total := 0
	var aces := 0
	for card in cards:
		var rank := card % 13
		total += 1 if rank == 0 else mini(rank + 1, 10)
		aces += 1 if rank == 0 else 0
	while aces > 0 and total + 10 <= int(Variations.rule("target", 21)):
		total += 10
		aces -= 1
	return total


func _settle() -> void:
	var target := int(Variations.rule("target", 21))
	var mine := _total(_yours)
	var natural := mine == target and _yours.size() == 2
	if mine <= target and not natural:
		while _total(_dealers) < int(Variations.rule("dealer.stands", 17)):
			_dealers.append(_take())
	var theirs := _total(_dealers)
	var result := "tie"
	if mine > target:
		result = "lost"
		_note = "Over %d. You lose %d" % [target, _stake]
	elif natural and theirs != target:
		result = "won"
		_stake = _stake * 3 / 2
		_note = "%d in two cards. You win %d" % [target, _stake]
	elif theirs > target or mine > theirs:
		result = "won"
		_note = "You win %d" % _stake
	elif mine < theirs:
		result = "lost"
		_note = "The dealer has %d. You lose %d" % [theirs, _stake]
	else:
		_note = "A tie. Your stake comes back"
	chips += _stake if result == "won" else (-_stake if result == "lost" else 0)
	_settled = true
	_settled_at = Time.get_ticks_msec()
	Variations.emit_event("hand.settled", {"result": result, "chips": chips})
	if _hand >= int(Variations.rule("hands", 8)):
		_over = true
		_note += ". The sitting ends on %d chips. Touch to sit again" % chips
		Variations.emit_event("sitting.ended", {"chips": chips})
	else:
		_note += ". Touch for the next hand"


func _play(move: String) -> void:
	if _settled:
		return
	if move == "double" and _yours.size() == 2:
		_stake *= 2
		_yours.append(_take())
		_settle()
	elif move == "hit":
		_yours.append(_take())
		if _total(_yours) >= int(Variations.rule("target", 21)):
			_settle()
	elif move == "stand":
		_settle()


func _button(index: int) -> Rect2:
	return Rect2(size.x * (0.2 + 0.21 * index), size.y * 0.84, size.x * 0.19, size.y * 0.12)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventKey) and event.pressed
	if _settled:
		if pressed and Time.get_ticks_msec() - _settled_at > 700:
			if _over:
				_begin()
			else:
				_deal()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H: _play("hit")
			KEY_S: _play("stand")
			KEY_D: _play("double")
	elif event is InputEventScreenTouch and event.pressed:
		for i in 3:
			if _button(i).has_point(event.position):
				_play(["hit", "stand", "double"][i])


func _process(_delta: float) -> void:
	queue_redraw()


func _cards(cards: Array[int], top: float, hide_from := 99) -> void:
	var font := ThemeDB.fallback_font
	var wide := size.y * 0.15
	var left := size.x / 2.0 - (cards.size() * (wide + 12.0)) / 2.0
	for i in cards.size():
		var rect := Rect2(left + i * (wide + 12.0), top, wide, wide * 1.4)
		if i >= hide_from:
			draw_rect(rect, _tint.button)
			draw_rect(rect, _tint.ink, false, 3.0)
			continue
		draw_rect(rect, _tint.card)
		var suit := cards[i] / 13
		var colour: Color = _tint.red if suit < 2 else _tint.black
		draw_string(font, rect.position + Vector2(0, rect.size.y * 0.45), RANKS[cards[i] % 13], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 40, colour)
		var middle := rect.position + Vector2(rect.size.x / 2.0, rect.size.y * 0.72)
		var reach := rect.size.x * 0.14
		match suit:
			0: draw_circle(middle, reach, colour)
			1: draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -reach * 1.3), middle + Vector2(reach, 0), middle + Vector2(0, reach * 1.3), middle + Vector2(-reach, 0)]), colour)
			2: draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -reach * 1.2), middle + Vector2(reach * 1.1, reach), middle + Vector2(-reach * 1.1, reach)]), colour)
			3: draw_rect(Rect2(middle - Vector2(reach, reach), Vector2(reach, reach) * 2.0), colour)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	draw_string(font, Vector2(size.x * 0.04, size.y * 0.08), "Hand %d of %d     Chips %d     Stake %d" % [_hand, int(Variations.rule("hands", 8)), chips, _stake], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
	draw_string(font, Vector2(0, size.y * 0.16), "Dealer%s" % ((": %d" % _total(_dealers)) if _settled else ""), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, ink)
	_cards(_dealers, size.y * 0.18, 99 if _settled else 1)
	draw_string(font, Vector2(0, size.y * 0.5), _note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, ink)
	draw_string(font, Vector2(0, size.y * 0.56), "You: %d" % _total(_yours), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, ink)
	_cards(_yours, size.y * 0.58)
	if not _settled:
		for i in 3:
			var rect := _button(i)
			var live := i < 2 or _yours.size() == 2
			draw_rect(rect, _tint.button)
			draw_rect(rect, ink if live else Color(ink, 0.3), false, 3.0)
			draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.62), ["Hit", "Stand", "Double"][i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, ink if live else Color(ink, 0.3))
