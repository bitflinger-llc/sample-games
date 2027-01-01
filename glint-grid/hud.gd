extends CanvasLayer
## The words and buttons over the grid: the tiles each player holds, the
## clock, the emotes, and the players menu with Report and Block.

signal emote_asked(id: int)

const EMOTE_WORDS := ["Good game!", "Well played!", "Wow!", "Thumbs up!", "Thanks!", "Oops!", "Hello!", "Ha ha!"]
const REASONS := [["They were unkind", "unkind"], ["They cheated", "cheating"], ["Their name isn't OK", "name"], ["Something else", "other"]]
const REASON_WORDS := {"match_over": "The match is over.", "removed": "The host took you out of the room.", "room_full": "That room is full.", "silent": "The connection stopped answering.", "lost": "The connection was lost."}

var game: Node

var _root := Control.new()
var _scores := Container.new()
var _clock := Label.new()
var _middle := Label.new()
var _buttons := BoxContainer.new()
var _tray := GridContainer.new()
var _bubbles := Control.new()
var _card: Control
var _u := 1.0
var _shown := ""


func _ready() -> void:
	layer = 2
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for c in [_clock, _middle, _bubbles]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(c)
	_bubbles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for l in [_clock, _middle]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_color", Jewel.PEARL)
		l.add_theme_color_override("font_outline_color", Jewel.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_buttons)
	_buttons.add_child(_button("Emote", _toggle_tray))
	_buttons.add_child(_button("Players", open_menu))
	_tray.visible = false
	_root.add_child(_tray)
	for i in EMOTE_WORDS.size():
		_tray.add_child(_button("%d  %s" % [i + 1, EMOTE_WORDS[i]], func() -> void:
			_tray.visible = false
			emote_asked.emit(i)))
	fit()


## Lays everything out for the screen's shape.
func fit() -> void:
	if game == null or game.arena == null:
		return
	var lay: Dictionary = game.arena.layout()
	_u = lay.u
	var full: Vector2 = game.arena.size
	var board: Rect2 = game.arena.board
	var tall: bool = lay.tall
	if _scores != null:
		_scores.queue_free()
	_scores = GridContainer.new()
	_scores.columns = 2 if tall else 1
	_scores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_scores)
	_root.move_child(_scores, 0)
	_shown = ""
	_clock.add_theme_font_size_override("font_size", int(44 * _u))
	_clock.add_theme_constant_override("outline_size", int(8 * _u))
	_middle.add_theme_font_size_override("font_size", int(64 * _u))
	_middle.add_theme_constant_override("outline_size", int(14 * _u))
	_middle.position = board.position
	_middle.size = board.size
	_buttons.vertical = not tall
	_buttons.add_theme_constant_override("separation", int(14 * _u))
	for b in _buttons.get_children():
		_dress(b, 28)
		b.custom_minimum_size = Vector2(150, 76) * _u
	for b in _tray.get_children():
		_dress(b, 24)
		b.custom_minimum_size = Vector2(220, 64) * _u
	_tray.columns = 2
	if tall:
		_scores.position = Vector2(14, 12) * _u
		_scores.size = Vector2(full.x - 28 * _u, 100 * _u)
		_clock.position = Vector2(0, board.position.y - 64 * _u)
		_clock.size = Vector2(full.x, 50 * _u)
		_buttons.position = Vector2(full.x / 2.0 - 160 * _u, full.y - 110 * _u)
	else:
		_scores.position = Vector2(16, 90) * _u
		_scores.size = Vector2(270 * _u, full.y - 100 * _u)
		_clock.position = Vector2(board.position.x, 14 * _u)
		_clock.size = Vector2(board.size.x, 56 * _u)
		_buttons.position = Vector2(full.x - 166 * _u, full.y / 2.0 - 90 * _u)
	_scores.add_theme_constant_override("h_separation", int(10 * _u))
	_scores.add_theme_constant_override("v_separation", int(8 * _u))
	_tray.size = Vector2.ZERO
	_tray.position = Vector2(full.x / 2.0 - 225 * _u, board.position.y + board.size.y / 2.0 - 150 * _u)
	if _card != null:
		_card.size = full


## Every frame: the scores, the clock and what the middle says.
func tick() -> void:
	var seats: Array = game.playing()
	var words := []
	for seat in seats:
		words.append("%d:%s:%d" % [seat, game.name_of(seat), game.count(seat)])
	var now := "|".join(words)
	if now != _shown:
		_shown = now
		for c in _scores.get_children():
			c.queue_free()
		for seat in seats:
			_scores.add_child(_chip(seat))
	_clock.text = "%d:%02d" % [int(ceilf(game.left)) / 60, int(ceilf(game.left)) % 60] if game.phase == "play" else ""
	_middle.text = _middle_words()
	for b in _bubbles.get_children():
		var seat: int = b.get_meta("seat")
		b.set_meta("age", float(b.get_meta("age")) + get_process_delta_time())
		if game.at[seat] >= 0:
			b.position = game.arena.centre(game.at[seat]) - Vector2(b.size.x / 2.0, game.arena.cell * 0.6 + b.size.y)
		b.modulate.a = clampf(2.5 - float(b.get_meta("age")), 0.0, 1.0)
		if float(b.get_meta("age")) > 2.5:
			b.queue_free()


func _middle_words() -> String:
	var room = game.room
	if room.closed_because != "" and not room.solo:
		return ""
	if not room.connected():
		return "Finding the room..."
	match game.phase:
		"wait":
			return "Waiting for players..."
		"count":
			return str(maxi(1, ceili(game.left)))
		"play":
			return "Go!" if game.left > game.round_seconds - 1.0 else ""
		"over":
			var best: int = game.leader()
			if best < 0:
				return "A tie!"
			return "You win!" if best == room.me() else "%s wins!" % game.name_of(best)
	return ""


func _chip(seat: int) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(8 * _u))
	var swatch := ColorRect.new()
	swatch.color = game.COLOURS[seat]
	swatch.custom_minimum_size = Vector2(26, 26) * _u
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var tall: bool = game.arena.layout().tall
	var tint: Color = Jewel.PEARL if seat != game.room.me() else Jewel.CITRINE
	var who := Label.new()
	who.text = game.name_of(seat)
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.custom_minimum_size.x = (game.arena.size.x / 2.0 - 110 * _u) if tall else 180 * _u
	row.add_child(who)
	var tiles := Label.new()
	tiles.text = str(game.count(seat))
	tiles.custom_minimum_size.x = 50 * _u
	row.add_child(tiles)
	for label in [who, tiles]:
		label.add_theme_font_size_override("font_size", int(26 * _u))
		label.add_theme_color_override("font_color", tint)
	return row


## Someone sent an emote: a bubble over their player.
func bubble(seat: int, id: int) -> void:
	if seat < 0 or id < 0 or id >= EMOTE_WORDS.size():
		return
	for b in _bubbles.get_children():
		if b.get_meta("seat") == seat:
			b.queue_free()
	var label := Label.new()
	label.text = EMOTE_WORDS[id]
	label.set_meta("seat", seat)
	label.set_meta("age", 0.0)
	label.add_theme_font_size_override("font_size", int(26 * _u))
	label.add_theme_color_override("font_color", Jewel.INK)
	var box := StyleBoxFlat.new()
	box.bg_color = Jewel.PEARL
	box.border_color = game.COLOURS[seat]
	box.set_border_width_all(int(4 * _u))
	box.set_corner_radius_all(int(14 * _u))
	box.set_content_margin_all(8 * _u)
	label.add_theme_stylebox_override("normal", box)
	_bubbles.add_child(label)
	label.size = label.get_combined_minimum_size()


func _toggle_tray() -> void:
	_tray.visible = not _tray.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]:
		if _card != null:
			close()
		else:
			open_menu()
		get_viewport().set_input_as_handled()


# --- Cards: the players menu, Report, and a room that closed ---------------------

func open() -> bool:
	return _card != null


func close() -> void:
	if _card != null:
		_card.queue_free()
		_card = null


func open_menu() -> void:
	var room = game.room
	var box := _new_card("Players")
	var others: Array = room.others()
	if others.is_empty():
		box.add_child(_label("Nobody else is in the room. The bots are only pretend." if room.solo else "Nobody else is here yet.", 26))
	for p in others:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", int(12 * _u))
		var swatch := ColorRect.new()
		swatch.color = game.COLOURS[p.seat]
		swatch.custom_minimum_size = Vector2(30, 30) * _u
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		var name_label := _label(str(p.name), 26)
		name_label.custom_minimum_size.x = 230 * _u
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(name_label)
		var seat: int = p.seat
		row.add_child(_button("Report", func() -> void: _report_card(seat, str(p.name))))
		if room.blocked.has(seat):
			row.add_child(_label("Blocked", 24))
		else:
			row.add_child(_button("Block", func() -> void:
				room.block(seat)
				open_menu()))
		box.add_child(row)
	if room.is_practice():
		box.add_child(_label("This is practice: reports and blocks go nowhere.", 22))
	box.add_child(_label("The game keeps going while this is open.", 22))
	box.add_child(_button("Back to the grid", close))


func _report_card(seat: int, who: String) -> void:
	var box := _new_card("Report %s" % who)
	box.add_child(_label("A person at Bitflinger reads every report.", 24))
	for reason in REASONS:
		var why: String = reason[1]
		box.add_child(_button(reason[0], func() -> void:
			var sent: bool = game.room.report(seat, why)
			var done := _new_card("Thank you" if sent else "Not sent")
			done.add_child(_label("We'll look into it." if sent else "The report couldn't be sent.", 26))
			done.add_child(_button("Back", open_menu))))
	box.add_child(_button("Cancel", open_menu))


func room_closed(reason: String) -> void:
	var box := _new_card("The room has closed")
	box.add_child(_label(REASON_WORDS.get(reason, "The room has closed."), 26))
	box.add_child(_button("Play with bots", func() -> void:
		close()
		game.room.go_solo()))


func _new_card(title: String) -> VBoxContainer:
	close()
	_tray.visible = false
	_card = Control.new()
	_card.size = game.arena.size
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_card)
	var veil := ColorRect.new()
	veil.color = Color(0.04, 0.03, 0.08, 0.72)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(veil)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.08, 0.16, 0.96), Color(Jewel.AMETHYST, 0.8), 24))
	centre.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", int(14 * _u))
	panel.add_child(box)
	box.add_child(_label(title, 40))
	return box


func _label(words: String, letters: int) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = minf(game.arena.size.x - 120 * _u, 640 * _u) if letters > 30 or words.length() > 30 else 0.0
	label.add_theme_font_size_override("font_size", int(letters * _u))
	label.add_theme_color_override("font_color", Jewel.PEARL)
	return label


func _button(words: String, then: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.focus_mode = Control.FOCUS_NONE
	_dress(button, 26)
	button.custom_minimum_size = Vector2(120, 64) * _u
	button.pressed.connect(then)
	return button


func _dress(button: Button, letters: int) -> void:
	button.add_theme_font_size_override("font_size", int(letters * _u))
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Jewel.PEARL)
	button.add_theme_stylebox_override("normal", _box(Color(Jewel.AMETHYST, 0.45), Color(Jewel.AMETHYST, 0.9), 10))
	button.add_theme_stylebox_override("hover", _box(Color(Jewel.AMETHYST, 0.7), Jewel.PEARL, 10))
	button.add_theme_stylebox_override("pressed", _box(Color(Jewel.AMETHYST, 0.9), Jewel.PEARL, 10))


func _box(fill: Color, edge: Color, pad: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, int(2.5 * _u)))
	box.set_corner_radius_all(int(12 * _u))
	box.set_content_margin_all(pad * _u)
	return box
