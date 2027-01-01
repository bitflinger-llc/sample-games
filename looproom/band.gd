extends Node
## The sound. Each voice is worked out once, a little in every frame, and kept.
## A step is then a sum of kept notes, and is kept too, so a loop that goes
## round unchanged costs almost nothing.
##
## Sound is made ahead, because the screen and the sound share one thread: when
## a frame is late, what is already waiting plays on. How much waits follows
## how late frames have been, so a quick device hears an edit soon and a slow
## one still plays without holes.

signal step_heard(place: Dictionary)   # {pattern, step, link, first, last}
signal finished

const RATE := 22050
const FADE := 110            # samples over which a note gives way to the next
const LEVELS := [0.0, 0.5, 1.0, 1.4]
const VOLUMES := [0.0, 0.3, 0.6, 1.0, 1.35]
const KNEE := 0.75           # quieter than this is left alone; louder is eased in
const STEPS_KEPT := 192
const LEAST := 0.37          # seconds of sound always kept waiting
const MOST := 1.2            # and the most, however late the frames are
const CALM := 30.0           # seconds for a late frame to be half forgotten
const TOP := 0.96            # no sound is louder than this

var voices: Dictionary = {}
var seconds := 0.9           # the longest a note may ring
var loud := 0.5              # the `volume` rule
var tune: Dictionary = {}
var pattern := 0
var as_song := false
var once := false            # stop at the end, not round again
var solo := -1
var playing := false
var underruns := 0           # times the sound ran out since Play

var _notes := {}             # "voice|note": PackedFloat32Array
var _wanted: Array = []      # the ones still to work out, first needed first
var _making := {}
var _kept := {}              # finished steps
var _ringing: Array = []     # for each row, {} or {key, gain, age}
var _step := 0
var _link := 0               # where in the chain
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _room := 0               # how many frames the empty buffer holds
var _pushed := 0
var _rest := PackedVector2Array()
var _marks: Array = []       # [frame it starts at, place]
var _ended := false
var _tail := 0
var _ahead: Array = []       # steps made before the player starts
var _late := 0.0             # seconds the latest frames have been late by
var _was := 0                # when the last frame was
var _volume := 1.0
var _waves := {}             # "voice|note": {wave, peak}, to sound one note alone
var _tasters: Array[AudioStreamPlayer] = []
var _tastes: Array = []      # the peak each of those plays at
var _taster := 0
var _asked := {}             # a note to sound once it is worked out: {key, gain}
var _over: Array = []        # notes sounding over the loop: {data, gain, age}


func _ready() -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = MOST
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	add_child(_player)
	for i in 4:
		var taster := AudioStreamPlayer.new()
		add_child(taster)
		_tasters.append(taster)
		_tastes.append(0.0)


func set_volume(to: float) -> void:
	_volume = maxf(to, 0.0001)
	_player.volume_db = linear_to_db(_volume)


# --- Voices --------------------------------------------------------------------

static func key_of(row: Dictionary) -> String:
	return "%s|%d" % [row.voice, int(row.note)]


func want(rows: Array) -> void:
	for row: Dictionary in rows:
		var key := key_of(row)
		if not _notes.has(key) and not key in _wanted and _making.get("key", "") != key:
			_wanted.append(key)


## A voice sounds different now. The old sound plays until the new is ready.
func changed(names: Array) -> void:
	if not _making.is_empty() and _making.key.get_slice("|", 0) in names:
		_wanted.push_front(_making.key)
		_making = {}
	for key: String in _notes.keys():
		if key.get_slice("|", 0) in names and not key in _wanted:
			_wanted.append(key)


func ready_for(rows: Array) -> bool:
	return rows.all(func(row: Dictionary) -> bool: return _notes.has(key_of(row)))


func idle() -> bool:
	return _wanted.is_empty() and _making.is_empty()


## Work on the waiting voices for about this many microseconds.
func work(budget: int) -> void:
	var until := Time.get_ticks_usec() + budget
	while Time.get_ticks_usec() < until:
		if _making.is_empty():
			if _wanted.is_empty():
				return
			var key: String = _wanted.pop_front()
			_making = {"key": key, "data": PackedFloat32Array(), "bytes": PackedByteArray(), "peak": 0.0, "still": 0,
				"make": voices.get(key.get_slice("|", 0), voices.get("bell")),
				"hertz": 440.0 * pow(2.0, (float(key.get_slice("|", 1)) - 69.0) / 12.0)}
		_some_more()


func _some_more() -> void:
	var data: PackedFloat32Array = _making.data
	var bytes: PackedByteArray = _making.bytes
	var most := int(seconds * RATE)
	var from := data.size()
	var to := mini(from + 256, most)
	data.resize(to)
	bytes.resize(to * 2)
	var peak := 0.0
	if _making.make is Callable and _making.make.is_valid():
		var make: Callable = _making.make
		var hertz: float = _making.hertz
		for i in range(from, to):
			var value := float(make.call(i / float(RATE), hertz))
			value = clampf(value, -1.0, 1.0) if is_finite(value) else 0.0
			data[i] = value
			bytes.encode_s16(i * 2, int(value * 32767.0))
			peak = maxf(peak, absf(value))
	_making.still = _making.still + 1 if peak < 0.002 else 0
	_making.peak = maxf(_making.peak, peak)
	_making.data = data
	_making.bytes = bytes
	if to < most and _making.still < 4:
		return
	# Let it go to nothing at the end, so no note clicks off.
	var fade := mini(300, data.size())
	for i in fade:
		var at := data.size() - 1 - i
		data[at] *= i / float(fade)
		bytes.encode_s16(at * 2, int(data[at] * 32767.0))
	_notes[_making.key] = data
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	_waves[_making.key] = {"wave": wave, "peak": _making.peak}
	_kept.clear()
	_making = {}


## Sound one note by itself, as soon as it is worked out. Over a loop it goes
## into the loop's own sound, so the two together are eased like the rest.
func taste(row: Dictionary, level := 2) -> void:
	var key := key_of(row)
	_asked = {"key": key, "gain": LEVELS[level] * VOLUMES[int(row.volume)] * loud}
	if key in _wanted:
		_wanted.erase(key)
		_wanted.push_front(key)
	elif not _notes.has(key):
		want([row])
	_answer()


func _answer() -> void:
	# After a turn of a dial the old note is still there; wait for the new one.
	if _asked.is_empty() or _asked.key in _wanted or _making.get("key", "") == _asked.key or not _notes.has(_asked.key):
		return
	var key: String = _asked.key
	var gain: float = _asked.gain
	_asked = {}
	if playing:
		_over.append({"data": _notes[key], "gain": gain, "age": 0})
		return
	var peak: float = _waves[key].peak
	if peak * gain > TOP:
		gain = TOP / peak
	# Notes still ringing give way when all together would be too loud.
	for i in _tasters.size():
		var old := _tasters[(_taster + i) % _tasters.size()]
		var sum := peak * gain
		for j in _tasters.size():
			if _tasters[j].playing:
				sum += _tastes[j]
		if sum > TOP:
			old.stop()
	var player := _tasters[_taster]
	_tastes[_taster] = peak * gain
	_taster = (_taster + 1) % _tasters.size()
	player.stream = _waves[key].wave
	player.volume_db = linear_to_db(maxf(gain * _volume, 0.0001))
	player.play()


static func eased(value: float) -> float:
	var size := absf(value)
	if size <= KNEE:
		return value
	return signf(value) * (KNEE + (TOP - KNEE) * tanh((size - KNEE) / (TOP - KNEE)))


# --- Playing -------------------------------------------------------------------

func play(from_step := 0, from_link := 0) -> void:
	halt()
	_step = from_step
	_link = from_link
	_ended = false
	_tail = 0
	_ringing.clear()
	# The first sounds are made before the player starts, so it never starts
	# on nothing.
	var made := 0
	while made < int(LEAST * RATE) and not _ended:
		_ahead.append(next_step())
		made += _ahead[-1].frames.size()
	for taster in _tasters:
		taster.stop()
	_player.play()
	_playback = _player.get_stream_playback()
	_room = _playback.get_frames_available()
	playing = true
	_fill()


func halt() -> void:
	playing = false
	_player.stop()
	_playback = null
	_pushed = 0
	_rest = PackedVector2Array()
	_marks.clear()
	_ahead.clear()
	_over.clear()
	underruns = 0


func step_frames(step: int) -> int:
	var plain := RATE * 60.0 / float(tune.bpm) / 4.0
	var late: float = [0.0, 0.18, 0.33][int(tune.swing)]
	return maxi(1, roundi(plain * (1.0 + late if step % 2 == 0 else 1.0 - late)))


func pattern_now() -> int:
	return int(tune.chain[_link % tune.chain.size()]) if as_song else pattern


## The next step's sound, and on to the one after it. {frames, place}
func next_step() -> Dictionary:
	var now := pattern_now()
	var lines: Array = tune.patterns[now]
	var steps: int = (lines[0] as String).length()
	_step %= steps
	var last: bool = _step == steps - 1 and (not as_song or _link % tune.chain.size() == tune.chain.size() - 1)
	var place := {"pattern": now, "step": _step, "link": _link % tune.chain.size() if as_song else 0,
		"first": _step == 0 and (not as_song or _link % tune.chain.size() == 0), "last": last}
	var length := step_frames(_step)
	var frames := _mix(lines, _step, length)
	_step += 1
	if _step >= steps:
		_step = 0
		_link += 1
		if last and once:
			_ended = true
	return {"frames": frames, "place": place}


func _mix(lines: Array, step: int, length: int) -> PackedVector2Array:
	while _ringing.size() < lines.size():
		_ringing.append({})
	var parts: Array = []        # [key, gain, age, how many samples]
	var name := str(length)
	var whole := true
	for i in lines.size():
		var row: Dictionary = tune.rows[i]
		var quiet: bool = row.mute if solo < 0 else solo != i
		var level := 0 if step < 0 else int((lines[i] as String)[step])
		if level > 0 and not quiet:
			if not _ringing[i].is_empty():
				parts.append([_ringing[i].key, _ringing[i].gain, _ringing[i].age, FADE])
			var key := key_of(row)
			if _notes.has(key):
				_ringing[i] = {"key": key, "gain": LEVELS[level] * VOLUMES[int(row.volume)] * loud, "age": 0}
			else:
				_ringing[i] = {}
				whole = false
		elif quiet and not _ringing[i].is_empty():
			parts.append([_ringing[i].key, _ringing[i].gain, _ringing[i].age, FADE])
			_ringing[i] = {}
		if not _ringing[i].is_empty():
			parts.append([_ringing[i].key, _ringing[i].gain, _ringing[i].age, 0])
			_ringing[i].age += length
			if _ringing[i].age >= _notes[_ringing[i].key].size():
				_ringing[i] = {}
	for part: Array in parts:
		name += "/%s,%.3f,%d,%d" % part
	if whole and _kept.has(name):
		return _kept[name]
	var sum := PackedFloat32Array()
	sum.resize(length)
	for part: Array in parts:
		var data: PackedFloat32Array = _notes.get(part[0], PackedFloat32Array())
		var gain: float = part[1]
		var age: int = part[2]
		var count := mini(length, data.size() - age)
		if part[3] > 0:
			count = mini(count, FADE)
			for i in count:
				sum[i] += data[age + i] * gain * (1.0 - i / float(FADE))
		else:
			for i in count:
				sum[i] += data[age + i] * gain
	var out := PackedVector2Array()
	out.resize(length)
	for i in length:
		var value := sum[i]
		if value > KNEE or value < -KNEE:
			value = eased(value)
		out[i] = Vector2(value, value)
	if whole:
		if _kept.size() >= STEPS_KEPT:
			_kept.clear()
		_kept[name] = out
	return out


## How many seconds of sound to keep waiting now.
func reserve() -> float:
	return clampf(_late * 1.5 + 0.1, LEAST, MOST)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var gap := (now - _was) / 1000000.0 if _was > 0 else 0.0
	_was = now
	# A longer stop than this is the game put away, not a slow frame.
	if gap < 2.0:
		_late = maxf(gap, _late * pow(0.5, gap / CALM))
	if playing and _playback != null:
		_fill()
	work(3000 if playing else 8000)
	_answer()
	if not playing or _playback == null:
		return
	underruns = _playback.get_skips()
	var heard := _pushed - (_room - _playback.get_frames_available())
	while playing and not _marks.is_empty() and _marks[0][0] <= heard:
		step_heard.emit(_marks.pop_front()[1])
	if playing and _ended and _marks.is_empty() and heard >= _pushed - 64:
		halt()
		finished.emit()


## Make sound until enough is waiting. The least is made whatever it takes; the
## rest a little in each frame, so catching up doesn't make frames late too.
func _fill() -> void:
	var until := Time.get_ticks_usec() + 4000
	var least := int(LEAST * RATE)
	var most := mini(_room, int(reserve() * RATE))
	while true:
		var free := _playback.get_frames_available()
		var waiting := _room - free
		if waiting >= most or (waiting >= least and Time.get_ticks_usec() > until):
			return
		if _rest.is_empty():
			if not _ahead.is_empty():
				_take(_ahead.pop_front())
			elif not _ended:
				_take(next_step())
			elif _tail < int(seconds * RATE):
				# Let the last notes ring before stopping.
				_rest = _mix(tune.patterns[0], -1, 2048)
				_tail += 2048
			else:
				return
		var count := mini(mini(free, most - waiting), _rest.size())
		var part := _rest if count == _rest.size() else _rest.slice(0, count)
		_rest = PackedVector2Array() if count == _rest.size() else _rest.slice(count)
		_playback.push_buffer(part if _over.is_empty() else _with_over(part))
		_pushed += count


func _take(made: Dictionary) -> void:
	_rest = made.frames
	_marks.append([_pushed, made.place])


## The loop's sound with the notes being tried on top.
func _with_over(part: PackedVector2Array) -> PackedVector2Array:
	var out := part.duplicate()
	for one: Dictionary in _over:
		var data: PackedFloat32Array = one.data
		var gain: float = one.gain
		var age: int = one.age
		for i in mini(out.size(), data.size() - age):
			var value := eased(out[i].x + data[age + i] * gain)
			out[i] = Vector2(value, value)
		one.age += out.size()
	_over = _over.filter(func(one: Dictionary) -> bool: return one.age < one.data.size())
	return out
