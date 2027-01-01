extends "res://layers/letter-loom/page.gd"
## A rack on the loom: cloth on top, the goal and the words, then the tiles.
## In landscape the tiles go on the right. loom.gd owns the round itself
## (`turn`) and is told about every change.

const Cloth := preload("res://layers/letter-loom/cloth.gd")
const Board := preload("res://layers/letter-loom/board.gd")
const Ring := preload("res://layers/letter-loom/ring.gd")
const Weave := preload("res://layers/letter-loom/weave.gd")

signal finished                   # the Finish key: the goal is met
signal pause_wanted

const GOOD := Color("7df0dc")
const WARN := Color("ffb3c7")

var loom: Control
var turn: Dictionary              # {mode, rack, weave, left, idle, spelled, spots, message, tone}
var weave: Weave
var cloth: Cloth
var board: Board
var ring: Ring
var finish: Button
var _title: Label
var _score: Label
var _message: Label
var _shown_clock := -1
var _shown_hint := ""


func build(area: Vector2, colours: Dictionary, owner_loom: Control, state: Dictionary) -> void:
	tint = colours
	loom = owner_loom
	turn = state
	weave = turn.weave
	measure(area)
	var timed: bool = turn.mode == "quick"
	var pause := button("II", 6, 5, 48, 46, func() -> void: pause_wanted.emit(), false, 18.0)
	pause.tooltip_text = "Pause (Esc)"
	pause.focus_mode = Control.FOCUS_NONE
	finish = button("Finish (1)", wide - 98.0, 5, 92, 46, func() -> void: finished.emit(), true, 17.0)
	finish.focus_mode = Control.FOCUS_NONE
	_title = text("", 58, 5, wide - 160.0, 24 if not timed else 27, 24.0 if timed else 17.0, tint.accent if timed else Jewel.PEARL)
	_score = text("", 58, 31 if timed else 29, wide - 160.0, 22, 15.0, Color("cfc6ee"))
	cloth = Cloth.new()
	board = Board.new()
	ring = Ring.new()
	if upright:
		var roomy := tall >= 712.0
		var ring_high := 330.0 if roomy else 238.0
		if roomy:
			ring_high = minf(tall * 0.44, 352.0)
		var cloth_high := clampf((tall - 560.0) * 0.32 + 34.0, 40.0, 104.0)
		place(cloth, (wide - minf(wide - 12.0, cloth_high * 3.6)) / 2.0, 56, minf(wide - 12.0, cloth_high * 3.6), cloth_high)
		var top := 56.0 + cloth_high + 5.0
		place(board, 8, top, wide - 16.0, tall - top - ring_high - 46.0)
		_message = text("", 8, tall - ring_high - 44.0, wide - 16.0, 42, 17.0, Jewel.PEARL, HORIZONTAL_ALIGNMENT_CENTER, true)
		place(ring, 0, tall - ring_high, wide, ring_high - 4.0)
		ring.hidden_pads = ["hint"] if timed else []
		ring.arrange(unit, roomy)
	else:
		var right := clampf(wide * 0.5, 368.0, 460.0)
		var left := wide - right
		place(cloth, 8, 56, left - 12.0, clampf((left - 12.0) / 3.6, 60.0, tall * 0.26))
		var top := 56.0 + cloth.size.y / unit + 6.0
		place(board, 8, top, left - 12.0, tall - top - 6.0)
		_message = text("", left + 4.0, 53, right - 8.0, 42, 17.0, Jewel.PEARL, HORIZONTAL_ALIGNMENT_CENTER, true)
		place(ring, left, 97, right, tall - 101.0)
		ring.hidden_pads = ["hint"] if timed else []
		ring.arrange(unit, tall >= 470.0)
	board.unit = unit
	board.tint = tint
	board.weave = weave
	board.timed = timed
	ring.tint = tint
	ring.letters = Array(weave.letters.split(""))
	ring.spots = turn.spots
	ring.used = turn.spelled
	ring.settle(true)
	ring.tile_pressed.connect(tap_tile)
	ring.pad_pressed.connect(press_pad)
	refresh(true)
	tell(turn.message, turn.tone)


func tell(words: String, tone: Color) -> void:
	turn.message = words
	turn.tone = tone
	say(_message, words, 17.0, tone)


## Shows everything again after a change.
func refresh(still := false, word := "") -> void:
	var rack: Dictionary = turn.rack
	var timed: bool = turn.mode == "quick"
	if not timed:
		say(_title, loom.rack_title(turn), 17.0, Jewel.PEARL)
	var tally := "%d points" % weave.score
	if timed:
		tally += "  best %d" % loom.store.quick.best
	say(_score, tally, 15.0, Color("cfc6ee"))
	finish.visible = weave.reached and not timed
	board.refresh(word)
	cloth.weave(int(rack.get("look", rack.get("chapter", 0))), int(rack.get("at", 0)), int(rack.get("of", 5)), threads(weave), part(weave, timed), still or loom.store.calm_motion)
	ring.captions = {"clear": _clear_caption()}
	tick()
	ring.queue_redraw()


func _clear_caption() -> String:
	return "Undo" if turn.spelled.is_empty() and weave.linking() else "Clear"


## The threads of a cloth: a digit for each word, in the order found.
static func threads(from: Weave) -> String:
	var out := ""
	for word: String in from.found:
		out += Cloth.thread_of(word, false)
	for word: String in from.extra:
		out += Cloth.thread_of(word, true)
	return out


## How much of the band is woven. Every word moves it, the goal finishes it.
static func part(from: Weave, timed: bool) -> float:
	if from.found.is_empty() and from.extra.is_empty():
		return 0.0
	if from.reached:
		return 1.0
	if timed:
		return minf(1.0, (from.found.size() + from.extra.size()) / 25.0)
	var have := 0.0
	for task: Dictionary in from.goal():
		var now := from.progress(task)
		if task.k == "ladder":
			have += minf(0.9, (from.chain.size() - 1) / 8.0)
		else:
			have += float(now[0]) / now[1]
	have /= from.goal().size()
	var words := 1.0 - exp(-(from.found.size() + from.extra.size()) / 12.0)
	return clampf(have * 0.75 + words * 0.2, 0.03, 0.96)


## Called every frame: only the clock and the hint key's words can change.
func tick() -> void:
	if turn.mode == "quick":
		var left := ceili(maxf(turn.left, 0.0))
		if left != _shown_clock:
			_shown_clock = left
			say(_title, "%d:%02d" % [left / 60, left % 60], 26.0, tint.accent if left > 10 else WARN)
		return
	var caption: String = "Hint" if board.picking >= 0 else ("Hint free" if loom.hint_is_free() else "Hint %d" % loom.store.spool)
	if board.picking >= 0:
		caption = "Reveal"
	if caption != _shown_hint:
		_shown_hint = caption
		ring.captions["hint"] = caption
		ring.queue_redraw()
	else:
		ring.captions["hint"] = caption


# ---------------------------------------------------------------- spelling

func tap_tile(tile: int) -> void:
	if board.picking >= 0:
		_stop_picking()
	var spelled: Array = turn.spelled
	if not tile in spelled:
		spelled.append(tile)
		loom.sounds.play("tile", 1.0 + spelled.size() * 0.06)
	elif spelled[-1] == tile:
		take_back()
		return
	else:
		loom.sounds.play("back")
		tell("Take back the letters after %s first" % ring.letters[tile], Jewel.PEARL)
	_respell()


func _respell() -> void:
	ring.captions["clear"] = _clear_caption()
	ring.queue_redraw()


func take_back() -> void:
	if turn.spelled.is_empty():
		return
	turn.spelled.pop_back()
	loom.sounds.play("back")
	_respell()


func press_pad(pad: String) -> void:
	match pad:
		"enter":
			if board.picking >= 0:
				ask_hint()
			else:
				submit()
		"back":
			take_back()
		"clear":
			clear_word()
		"mix":
			mix()
		"hint":
			ask_hint()


func clear_word() -> void:
	if not turn.spelled.is_empty():
		turn.spelled.clear()
		loom.sounds.play("back")
		_respell()
	elif weave.linking():
		var gone: String = weave.chain[-1] if not weave.chain.is_empty() else ""
		if weave.undo():
			loom.sounds.play("back")
			tell("Took %s off the %s" % [gone.to_upper(), "ladder" if weave.chaining().is_empty() else "chain"], Jewel.PEARL)
			_stop_picking()
			refresh()
			loom.keep_turn()
		else:
			tell("Nothing to undo", Jewel.PEARL)


## Moves every tile, the middle one too. The word being spelled stays.
func mix() -> void:
	var before: Array = turn.spots.duplicate()
	var spots: Array = turn.spots
	for attempt in 40:
		spots.shuffle()
		var moved := 0
		for i in spots.size():
			moved += 1 if spots[i] != before[i] else 0
		if moved == spots.size() or spots.size() < 2:
			break
	ring.spots = spots
	ring.settle(loom.store.calm_motion)
	loom.sounds.play("mix")


func submit() -> void:
	if turn.spelled.is_empty():
		tell("Spell a word first, then press Enter", Jewel.PEARL)
		return
	var word := ""
	for tile: int in turn.spelled:
		word += ring.letters[tile]
	turn.spelled.clear()
	loom.word_tried(word)


# ------------------------------------------------------------------- hints

func ask_hint() -> void:
	if turn.mode == "quick":
		return
	if board.picking >= 0:
		_give(board.options[board.picking])
		return
	var choices: Array = weave.choices().filter(func(choice: Dictionary) -> bool: return not weave.bare(choice.word))
	if choices.is_empty():
		if weave.linking() and not (weave.reached and weave.chaining().is_empty()):
			if weave.next_link() != "":
				tell("The next word is already spelled out for you", Jewel.PEARL)
			else:
				tell("No way on from %s. Press Undo and try another word" % str(weave.chain[-1]).to_upper(), Jewel.PEARL)
		else:
			tell("Nothing left to hint at here", Jewel.PEARL)
		return
	if not loom.hint_is_free() and loom.store.spool <= 0:
		tell("Out of hints. A free one comes in %d seconds without a find" % loom.hint_wait_left(), Jewel.PEARL)
		return
	var at_stake: bool = weave.hints == 0 and not weave.reached and weave.star_tasks().any(func(task: Dictionary) -> bool: return task.k == "nohint")
	if choices.size() == 1:
		if at_stake and not turn.get("warned", false):
			turn["warned"] = true
			tell("A hint costs the no-hints star. Press Hint again to take it", tint.accent)
			return
		_give(choices[0])
		return
	board.options = choices
	board.picking = 0
	for i in choices.size():
		# Start on a word that already shows a letter.
		if weave.shown.has(choices[i].word):
			board.picking = i
			break
	board.refresh()
	tell("Pick one, then Reveal.%s" % (" It costs the no-hints star" if at_stake else ""), tint.accent)
	tick()


func _give(choice: Dictionary) -> void:
	_stop_picking()
	loom.use_hint()
	weave.give_hint(choice.word)
	loom.sounds.play("hint")
	refresh(false, choice.word)
	var words := weave.masked(choice.word)
	tell("Hint: %s, %d letters" % [" ".join(words.split("")), words.length()], tint.accent)
	loom.keep_turn()


func move_pick(by: int) -> void:
	board.picking = posmod(board.picking + by, board.options.size())
	board.refresh()


func _stop_picking() -> void:
	board.picking = -1
	board.options = []
	board.refresh()
	tick()


# ------------------------------------------------------------------- input

## Keys while the rack is on screen. Gives back true for one it used.
func key(event: InputEventKey) -> bool:
	if event.ctrl_pressed or event.meta_pressed:
		return false
	var picking := board.picking >= 0
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER: press_pad("enter")
		KEY_BACKSPACE: take_back()
		KEY_DELETE: clear_word()
		KEY_SPACE: mix()
		KEY_TAB:
			if picking:
				move_pick(-1 if event.shift_pressed else 1)
			else:
				ask_hint()
		KEY_RIGHT, KEY_DOWN when picking: move_pick(1)
		KEY_LEFT, KEY_UP when picking: move_pick(-1)
		KEY_DOWN, KEY_PAGEDOWN: board.scroll_by(60.0 * unit)
		KEY_UP, KEY_PAGEUP: board.scroll_by(-60.0 * unit)
		KEY_1, KEY_KP_1:
			if finish.visible:
				finished.emit()
		KEY_ESCAPE:
			if picking:
				_stop_picking()
				tell("No hint used", Jewel.PEARL)
			else:
				pause_wanted.emit()
		_: return _letter(event)
	return true


## A letter takes the first free tile that has it, so doubled letters work.
func _letter(event: InputEventKey) -> bool:
	var typed := char(event.unicode).to_upper() if event.unicode > 32 else ""
	if typed == "" and event.keycode > 32 and event.keycode < KEY_SPECIAL:
		typed = char(event.keycode).to_upper()
	if typed == "":
		return false
	for i in ring.letters.size():
		if ring.letters[i] == typed and not i in turn.spelled:
			tap_tile(i)
			return true
	if typed.to_lower() != typed:
		tell("There's no %s%s on the tiles" % ["other " if typed in ring.letters else "", typed], Jewel.PEARL)
		loom.sounds.play("back")
		return true
	return false


func touch(event: InputEvent) -> void:
	var at: Vector2 = event.position
	var ring_box := Rect2(ring.position, ring.size)
	var board_box := Rect2(board.position, board.size)
	if event is InputEventScreenTouch and event.pressed:
		if ring_box.has_point(at):
			ring.finger_down(event.index, at - ring.position)
		elif board_box.has_point(at):
			board.finger_down(event.index, at - board.position)
	elif event is InputEventScreenTouch:
		ring.finger_up(event.index)
		var pick := board.finger_up(event.index, at - board.position)
		if pick >= 0 and board.picking >= 0:
			if pick == board.picking:
				ask_hint()
			else:
				board.picking = pick
				board.refresh()
	elif event is InputEventScreenDrag:
		ring.finger_moved(event.index, at - ring.position)
		board.finger_moved(event.index, at - board.position, event.relative)
