extends Control
## The lane, the runner, the judging and the synthesiser. Tap or press any key
## to hop. A hop lasts most of a beat.

const RATE := 22050.0
const SPACING := 190.0       # pixels between beats
const RUNNER_X := 320.0
const HOP := 0.9             # of a beat

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _sample := 0             # next sample to make
var _time := -1.0            # song time in seconds; below zero is waiting
var _beat_len := 0.5
var _track: Array = []
var _notes: Array = []
var _volume := 0.5
var _hop_at := -9.0
var _judged := -1
var _last_beat := -1
var _clean := 0
var _streak := 0
var _best := 0
var _flash := 0.0
var _good := true
var _done := false
var _tint := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Dictionary = Variations.rule("colours")
	for key in colours:
		_tint[key] = Color(str(colours[key]))
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 0.12
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	add_child(_player)


func _begin() -> void:
	_beat_len = 60.0 / float(Variations.rule("song.bpm", 112.0))
	_track = Variations.rule("song.track")
	_notes = Variations.rule("song.notes")
	_volume = float(Variations.rule("song.volume", 0.5))
	_time = 0.0
	_sample = 0
	_judged = -1
	_last_beat = -1
	_clean = 0
	_streak = 0
	_best = 0
	_done = false
	_player.play()
	_playback = _player.get_stream_playback()


func _unhandled_input(event: InputEvent) -> void:
	var tapped: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
	if not tapped:
		return
	if _time < 0.0 or _done:
		_begin()
	elif _height() <= 0.0:
		_hop_at = _time


## How far off the ground the runner is, in pixels.
func _height() -> float:
	var through := (_time - _hop_at) / (_beat_len * HOP)
	return sin(through * PI) * 120.0 if through > 0.0 and through < 1.0 else 0.0


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	if _time >= 0.0 and not _done:
		_time += delta
		_fill()
		var beat := int(_time / _beat_len)
		if beat != _last_beat:
			_last_beat = beat
			Variations.emit_event("beat", {"index": beat})
		# An obstacle is judged as it passes the runner.
		if beat > _judged and beat < _track.size():
			_judged = beat
			_judge(beat)
		if _time > (_track.size() + 2) * _beat_len:
			_done = true
			_player.stop()
			Variations.emit_event("song.done", {"clean": _clean, "of": _count(), "best_streak": _best})
	queue_redraw()


func _count() -> int:
	var total := 0
	for kind in _track:
		if int(kind) != 0:
			total += 1
	return total


func _judge(beat: int) -> void:
	var kind := int(_track[beat])
	if kind == 0:
		return
	var up := _height() > 34.0
	_good = up if kind == 1 else not up
	_flash = 0.25
	if _good:
		_clean += 1
		_streak += 1
		_best = maxi(_best, _streak)
	else:
		_streak = 0
	Variations.emit_event("obstacle.passed", {"index": beat, "clean": _good, "streak": _streak})


## Makes the song a sample at a time: a kick on every beat, a tick between
## beats, and the tune. A miss dulls the tune for a moment.
func _fill() -> void:
	if _playback == null:
		return
	# Keep the sound in step with the clock the track is drawn from.
	var want := int(_time * RATE)
	if absi(_sample - want) > int(RATE * 0.25):
		_sample = want
	for i in _playback.get_frames_available():
		var t := _sample / RATE
		var beat := int(t / _beat_len)
		var into := t - beat * _beat_len
		var out := sin(TAU * (48.0 * into + 70.0 * (1.0 - exp(-into * 30.0)) / 30.0)) * exp(-into * 14.0) * 0.9
		var half := into - _beat_len / 2.0
		if half > 0.0 and half < 0.03:
			out += (randf() * 2.0 - 1.0) * 0.25 * (1.0 - half / 0.03)
		var note := int(_notes[beat % _notes.size()]) if not _notes.is_empty() else 0
		if note > 0:
			var hertz := 440.0 * pow(2.0, (note - 69) / 12.0)
			var wave := 2.0 * absf(2.0 * fposmod(t * hertz, 1.0) - 1.0) - 1.0
			out += wave * exp(-into * 5.0) * (0.45 if _good or _flash <= 0.0 else 0.12)
		_playback.push_frame(Vector2.ONE * out * _volume)
		_sample += 1


func _draw() -> void:
	var floor_y := size.y * 0.72
	var pulse := 0.0
	if _time >= 0.0:
		pulse = exp(-fposmod(_time, _beat_len) * 8.0)
	draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), _tint.lane.lightened(pulse * 0.15))
	draw_line(Vector2(0, floor_y), Vector2(size.x, floor_y), _tint.block.lerp(_tint.bar, 0.5), 3.0 + pulse * 4.0)
	var font := ThemeDB.fallback_font
	if _time < 0.0:
		draw_string(font, Vector2(0, size.y * 0.4), "Tap to start. Hop the blocks, stay under the bars", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color.WHITE)
	else:
		for beat in _track.size():
			var x := RUNNER_X + (beat * _beat_len - _time) / _beat_len * SPACING
			if x < -80.0 or x > size.x + 80.0:
				continue
			draw_line(Vector2(x, floor_y), Vector2(x, floor_y + 14), Color(1, 1, 1, 0.25), 2.0)
			match int(_track[beat]):
				1: draw_rect(Rect2(x - 22, floor_y - 34, 44, 34), _tint.block)
				2: draw_rect(Rect2(x - 26, floor_y - 150, 52, 86), _tint.bar)
	var feet := Vector2(RUNNER_X, floor_y - _height())
	var body: Color = _tint.runner if _flash <= 0.0 or _good else Color.WHITE
	draw_rect(Rect2(feet + Vector2(-20, -46), Vector2(40, 46)), body)
	draw_circle(feet + Vector2(9, -32), 5.0, _tint.back)
	draw_string(font, Vector2(40, 60), "Streak %d" % _streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, _tint.runner)
	if _done:
		draw_string(font, Vector2(0, size.y * 0.4), "%d of %d clean, best streak %d. Tap to play again" % [_clean, _count(), _best], HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color.WHITE)
