extends Control
## The grid and the sound. Every voice is made a sample at a time, so there
## are no sound files. A note lasts one step and fades out inside it.

const RATE := 22050.0

var _rows: Array = []
var _steps := 16
var _on: Array = []            # one Array of bools for each row
var _bpm := 104.0
var _volume := 0.5
var _step := 0
var _into := 0                 # samples into this step
var _live: Array = []          # the rows sounding on this step
var _turns := 0
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	_rows = Variations.rule("rows")
	_steps = int(Variations.rule("steps", 16))
	_bpm = float(Variations.rule("bpm", 104.0))
	_volume = float(Variations.rule("volume", 0.5))
	var pattern: Array = Variations.rule("pattern")
	for row in _rows.size():
		var line := str(pattern[row]) if row < pattern.size() else ""
		var cells: Array = []
		for step in _steps:
			cells.append(step < line.length() and line[step] == "x")
		_on.append(cells)
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback()
	_enter(0)


func _step_samples() -> int:
	return maxi(1, int(RATE * 60.0 / _bpm / 4.0))


func _enter(step: int) -> void:
	_step = step
	_into = 0
	_live.clear()
	for row in _rows.size():
		if _on[row][step]:
			_live.append(_rows[row])
	if step == 0:
		var notes := 0
		for cells: Array in _on:
			notes += cells.count(true)
		Variations.emit_event("loop.turned", {"turns": _turns, "notes": notes})
		_turns += 1


func _cell(row: int, step: int) -> Rect2:
	var left := size.x * 0.1
	var wide := size.x * 0.86 / _steps
	var tall := size.y * 0.76 / maxi(1, _rows.size())
	return Rect2(left + wide * step, size.y * 0.05 + tall * row, wide, tall).grow(-3.0)


func _button(index: int) -> Rect2:
	return Rect2(size.x * (0.1 + 0.2 * index), size.y * 0.86, size.x * 0.18, size.y * 0.1)


func _press(index: int) -> void:
	if index == 0:
		_bpm = maxf(40.0, _bpm - 8.0)
	elif index == 1:
		_bpm = minf(220.0, _bpm + 8.0)
	else:
		for cells: Array in _on:
			cells.fill(false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		for i in 3:
			if _button(i).has_point(event.position):
				_press(i)
				return
		for row in _rows.size():
			for step in _steps:
				if _cell(row, step).grow(3.0).has_point(event.position):
					_on[row][step] = not _on[row][step]
					Variations.emit_event("cell.toggled", {"row": row, "step": step, "on": _on[row][step]})
					return
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_press(0)
		elif event.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			_press(1)
		elif event.keycode == KEY_C:
			_press(2)


## The sound of one row's note, t seconds in.
func _voice(row: Dictionary, t: float, voices: Dictionary) -> float:
	var make: Variant = voices.get(str(row.get("voice", "bell")), voices.get("bell"))
	if not make is Callable:
		return 0.0
	var hertz := 440.0 * pow(2.0, (float(row.get("note", 60)) - 69.0) / 12.0)
	return clampf(float(make.call(t, hertz)), -1.0, 1.0)


func _process(_delta: float) -> void:
	queue_redraw()
	if _playback == null:
		return
	var length := _step_samples()
	var voices: Dictionary = Variations.rule("voices")
	for i in _playback.get_frames_available():
		var t := _into / RATE
		var out := 0.0
		for row: Dictionary in _live:
			out += _voice(row, t, voices)
		# Fade to nothing by the end of the step, so no note clicks off.
		out *= minf(1.0, (length - _into) / 300.0)
		_playback.push_frame(Vector2.ONE * out * _volume)
		_into += 1
		if _into >= length:
			_enter((_step + 1) % _steps)
			length = _step_samples()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var ink: Color = _tint.ink
	for row in _rows.size():
		var first := _cell(row, 0)
		draw_string(font, Vector2(0, first.position.y + first.size.y * 0.65), str(_rows[row].get("name", "")), HORIZONTAL_ALIGNMENT_RIGHT, size.x * 0.09, 22, ink)
		var colour := Color(str(_rows[row].get("colour", "f0ecfa")))
		for step in _steps:
			var rect := _cell(row, step)
			var shade: Color = _tint.beat if (step / 4) % 2 == 0 else _tint.cell
			if _on[row][step]:
				shade = colour if step != _step else colour.lightened(0.5)
			elif step == _step:
				shade = shade.lightened(0.18)
			draw_rect(rect, shade)
	var labels := ["Slower", "Faster", "Clear"]
	for i in 3:
		var rect := _button(i)
		draw_rect(rect, _tint.button)
		draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.62), labels[i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, ink)
	draw_string(font, Vector2(size.x * 0.72, size.y * 0.925), "%d beats a minute" % int(_bpm), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
