extends Control
## One round of Letter Loom. Tap the tiles or type to spell, Enter to submit,
## Backspace to take a letter back.

var _letters := ""
var _words: Array = []
var _found: Array[String] = []
var _spelled := ""
var _used: Array[int] = []        # which tile gave each letter of _spelled
var _left := 90.0
var _score := 0
var _round := 0
var _over := false
var _tiles: Array[Button] = []
var _entry: Label
var _status: Label
var _list: Label
var _clock: Label
var _tint := {}


func _ready() -> void:
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	var back := ColorRect.new()
	back.color = Color.TRANSPARENT
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_clock = _text(Vector2(40, 30), 40, _tint.accent)
	_list = _text(Vector2(40, 110), 22, _tint.found)
	_list.size = Vector2(420, 560)
	_list.autowrap_mode = TextServer.AUTOWRAP_WORD
	_entry = _text(Vector2(520, 60), 64, _tint.tile)
	_status = _text(Vector2(520, 160), 26, _tint.accent)
	for i in 7:
		var tile := Button.new()
		tile.size = Vector2(96, 96)
		tile.add_theme_font_size_override("font_size", 48)
		tile.focus_mode = Control.FOCUS_NONE
		_dress(tile)
		tile.pressed.connect(_tap.bind(i))
		add_child(tile)
		_tiles.append(tile)
	_action("Back", Vector2(520, 600), take_back)
	_action("Mix", Vector2(700, 600), _mix)
	_action("Enter", Vector2(880, 600), submit)
	_begin()


func _text(at: Vector2, points: int, colour: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", colour)
	add_child(label)
	return label


## The jewel look for a button: amethyst, lighter while it is held.
func _dress(button: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Jewel.AMETHYST if state == "pressed" else Color("4a3c96")
		if state == "disabled":
			box.bg_color = Color("2c2447")
		box.set_corner_radius_all(10)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", Jewel.PEARL)


func _action(caption: String, at: Vector2, run: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.position = at
	button.size = Vector2(160, 72)
	button.add_theme_font_size_override("font_size", 30)
	button.focus_mode = Control.FOCUS_NONE
	_dress(button)
	button.pressed.connect(run)
	add_child(button)


func _begin() -> void:
	var puzzles: Array = Variations.rule("puzzles")
	var puzzle: Dictionary = puzzles[_round % puzzles.size()]
	_letters = str(puzzle.letters).to_upper()
	_words = puzzle.words
	_found.clear()
	_score = 0
	_left = float(Variations.rule("round.seconds", 90.0))
	_over = false
	_clear()
	_place()
	_status.text = "Spell words of %d letters or more" % int(Variations.rule("word.shortest", 3))
	_show()


## Six tiles in a ring and one in the middle.
func _place() -> void:
	var centre := Vector2(760, 400)
	for i in _tiles.size():
		var tile := _tiles[i]
		tile.visible = i < _letters.length()
		if not tile.visible:
			continue
		tile.text = _letters[i]
		var spot := centre if i == 0 else centre + Vector2.from_angle(TAU * (i - 1) / 6.0 - PI / 2.0) * 130.0
		tile.position = spot - tile.size / 2.0


func _tap(index: int) -> void:
	if _over:
		_round += 1
		_begin()
	elif not index in _used:
		_used.append(index)
		_spelled += _letters[index]
		_show()


func take_back() -> void:
	if not _used.is_empty():
		_used.pop_back()
		_spelled = _spelled.left(-1)
		_show()


func _clear() -> void:
	_used.clear()
	_spelled = ""


func _mix() -> void:
	var order := _letters.split("")
	var rest := Array(order.slice(1))
	rest.shuffle()
	_letters = order[0] + "".join(rest)
	_clear()
	_place()
	_show()


func submit() -> void:
	if _over or _spelled == "":
		return
	var word := _spelled.to_lower()
	_clear()
	if word.length() >= int(Variations.rule("word.shortest", 3)) and word in _words and not word in _found:
		_found.append(word)
		_score += word.length() * word.length()
		_status.text = "%s, %d points" % [word.to_upper(), word.length() * word.length()]
		Variations.emit_event("word.found", {"word": word, "score": _score})
		if _found.size() == _words.size():
			_finish()
	else:
		_status.text = "%s is %s" % [word.to_upper(), "already found" if word in _found else "not on the list"]
		Variations.emit_event("word.refused", {"word": word})
	_show()


func _finish() -> void:
	_over = true
	_status.text = "Time. %d of %d words, %d points. Tap a tile for the next round" % [_found.size(), _words.size(), _score]
	Variations.emit_event("round.over", {"found": _found.size(), "of": _words.size(), "score": _score})


func _show() -> void:
	_entry.text = _spelled if _spelled != "" else "_"
	_list.text = "%d of %d words   %d points\n\n%s" % [_found.size(), _words.size(), _score, "  ".join(_found).to_upper()]
	for i in _tiles.size():
		_tiles[i].disabled = i in _used and not _over


func _process(delta: float) -> void:
	if _over:
		return
	_left -= delta
	_clock.text = "%d:%02d" % [int(_left) / 60, int(_left) % 60]
	if _left <= 0.0:
		_finish()
		_show()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ENTER:
		submit()
	elif event.keycode == KEY_BACKSPACE:
		take_back()
	elif event.keycode >= KEY_A and event.keycode <= KEY_Z:
		var letter := char(event.keycode)
		for i in _letters.length():
			if _letters[i] == letter and not i in _used:
				_tap(i)
				return
