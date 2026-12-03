extends Control
## The board, the turn order and the minigame rounds. Everything moves on by a
## tap: spin, read what happened, pass the phone.

enum { SPIN, LANDED, INTRO, PLAYING, RESULT, OVER }

var spaces: Array = []
var places: Array[int] = []
var stars: Array[int] = []
var _tints: Array[Color] = []
var _state := SPIN
var _player := 0
var _round := 1
var _note := ""
var _spin := 0
var _games: Array = []
var _game_name := ""
var _game: Control
var _scores: Array[float] = []
var _time := 0.0


func _ready() -> void:
	# Taps are read as plain input, so the control must not swallow them.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	spaces = Variations.rule("board.spaces")
	var count := clampi(int(Variations.rule("players.count", 3)), 2, int(Variations.rule("players.most", 4)))
	for i in count:
		places.append(0)
		stars.append(0)
		_tints.append(Color(str(Variations.rule("players.colours")[i])))
	_games = Variations.items().keys()
	_games.sort()
	_note = "Player 1, tap to spin"


func _name(player: int) -> String:
	return "Player %d" % (player + 1)


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
	if not tapped or _state == PLAYING:
		return
	match _state:
		SPIN: _take_turn()
		LANDED: _pass_on()
		INTRO: _play()
		RESULT: _after_minigame()
		OVER: pass
	queue_redraw()


func _take_turn() -> void:
	_spin = randi_range(1, int(Variations.rule("spin.most", 4)))
	places[_player] = (places[_player] + _spin) % spaces.size()
	var kind: String = spaces[places[_player]]
	var what := "a quiet space"
	match kind:
		"gain":
			stars[_player] += int(Variations.rule("stars.gain", 3))
			what = "%d stars" % int(Variations.rule("stars.gain", 3))
		"lose":
			var lost := mini(stars[_player], int(Variations.rule("stars.lose", 2)))
			stars[_player] -= lost
			what = "a thief, who takes %d" % lost
		"swap":
			var other := (_player + 1) % places.size()
			var mine := places[_player]
			places[_player] = places[other]
			places[other] = mine
			what = "a swap with %s" % _name(other)
	_note = "%s spins %d and finds %s. Tap to go on" % [_name(_player), _spin, what]
	_state = LANDED
	Variations.emit_event("turn.taken", {"player": _player, "spin": _spin, "space": kind})


func _pass_on() -> void:
	_player += 1
	if _player < places.size():
		_state = SPIN
		_note = "%s, tap to spin" % _name(_player)
		return
	_player = 0
	_scores.clear()
	if _games.is_empty():
		_after_minigame()
		return
	_game_name = _games[(_round - 1) % _games.size()]
	_intro()


func _intro() -> void:
	var sample: Control = Variations.items()[_game_name].build.call()
	_note = "%s. %s.\n%s, tap when you have the phone" % [sample.title, sample.how, _name(_player)]
	sample.free()
	_state = INTRO


func _play() -> void:
	_game = Variations.items()[_game_name].build.call()
	_game.tint = _tints[_player]
	_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game.finished.connect(_scored, CONNECT_DEFERRED)
	add_child(_game)
	_state = PLAYING


func _scored(score: float) -> void:
	_scores.append(score)
	_game.queue_free()
	_game = null
	_player += 1
	if _player < places.size():
		_intro()
	else:
		var best := 0
		for i in _scores.size():
			if _scores[i] > _scores[best]:
				best = i
		stars[best] += int(Variations.rule("stars.minigame", 5))
		_note = "%s wins the minigame and %d stars. Tap to go on" % [_name(best), int(Variations.rule("stars.minigame", 5))]
		_state = RESULT
		Variations.emit_event("minigame.won", {"minigame": _game_name, "player": best})
	queue_redraw()


func _after_minigame() -> void:
	_player = 0
	_round += 1
	if _round > int(Variations.rule("rounds.count", 4)):
		var winner := 0
		for i in stars.size():
			if stars[i] > stars[winner]:
				winner = i
		_note = "%s takes the crown with %d stars" % [_name(winner), stars[winner]]
		_state = OVER
		Variations.emit_event("game.over", {"winner": winner, "stars": stars[winner]})
	else:
		_state = SPIN
		_note = "Round %d. %s, tap to spin" % [_round, _name(0)]


func _process(delta: float) -> void:
	_time += delta
	if _state != PLAYING:
		queue_redraw()


func _spot(index: int) -> Vector2:
	var angle := TAU * index / spaces.size() - PI / 2.0
	return size / 2.0 + Vector2(cos(angle) * 420.0, sin(angle) * 230.0) + Vector2(0, 30)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if _state == PLAYING:
		draw_string(font, Vector2(0, 70), _name(_player), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, _tints[_player])
		return
	var shade := {"plain": Color("4e3489"), "gain": Color("f6b93b"), "lose": Color("e3386b"), "swap": Color("2ee6c5")}
	for i in spaces.size():
		draw_circle(_spot(i), 34.0, shade.get(spaces[i], shade.plain))
	for i in places.size():
		var bob := sin(_time * 5.0) * 5.0 if i == _player and _state == SPIN else 0.0
		draw_circle(_spot(places[i]) + Vector2(-18 + i * 12, -16 + bob), 15.0, _tints[i])
		draw_arc(_spot(places[i]) + Vector2(-18 + i * 12, -16 + bob), 15.0, 0, TAU, 24, Color.WHITE, 2.0)
		draw_string(font, Vector2(40 + i * 300, 50), "%s  %d stars" % [_name(i), stars[i]], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, _tints[i])
	var lines := _note.split("\n")
	for i in lines.size():
		draw_string(font, Vector2(0, size.y / 2.0 + 20 + i * 40), lines[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color.WHITE)
	draw_string(font, Vector2(0, size.y - 30), "Round %d of %d" % [mini(_round, int(Variations.rule("rounds.count", 4))), int(Variations.rule("rounds.count", 4))], HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(1, 1, 1, 0.6))
