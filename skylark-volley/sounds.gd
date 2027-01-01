extends Node
## Every sound in Skylark Volley, worked out from numbers: see the guide page
## on making a sound from numbers. Each is made once, one a frame, so nothing
## waits for them.

const RATE := 22050
const PLAN := {
	"pop": [0.12, -17.0], "burst": [0.4, -11.0], "hurt": [0.4, -6.0], "charm": [0.3, -11.0], "seed": [0.16, -14.0], "gate": [0.35, -12.0], "lamp": [0.45, -10.0],
	"warn": [0.22, -15.0], "gust": [1.3, -13.0], "thunder": [0.8, -8.0], "shot": [0.1, -18.0], "boss": [0.9, -8.0], "phase": [0.7, -9.0], "bossdown": [1.3, -7.0],
	"bell": [0.9, -9.0], "shield": [0.4, -11.0], "win": [1.2, -8.0], "lose": [0.9, -10.0], "tap": [0.05, -16.0],
}
var on := true
var _players := {}
var _since := {}
var _queue: Array = PLAN.keys()


func _process(delta: float) -> void:
	for name: String in _since:
		_since[name] += delta
	if not _queue.is_empty():
		var name: String = _queue.pop_front()
		var player := AudioStreamPlayer.new()
		player.stream = _make(name, float(PLAN[name][0]))
		player.volume_db = float(PLAN[name][1])
		add_child(player)
		_players[name] = player


func play(name: String) -> void:
	# The same sound twice within a moment is only louder, so it is left out.
	if on and _players.has(name) and _since.get(name, 1.0) > 0.05:
		_since[name] = 0.0
		_players[name].pitch_scale = randf_range(0.94, 1.06) if name in ["pop", "seed", "burst"] else 1.0
		_players[name].play()


func _make(name: String, seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / RATE
		var hiss := randf() * 2.0 - 1.0
		low = lerpf(low, hiss, 0.12)
		var out := minf(1.0, (seconds - t) * 60.0)
		data.encode_s16(i * 2, int(clampf(_wave(name, t, t / seconds, hiss, low) * out, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _note(t: float, hertz: float, from: float, fade: float) -> float:
	return 0.0 if t < from else sin(TAU * hertz * (t - from)) * exp(-(t - from) * fade)


func _wave(name: String, t: float, part: float, hiss: float, low: float) -> float:
	match name:
		"pop":
			return (sin(TAU * (700.0 * t - 1800.0 * t * t)) * 0.7 + hiss * 0.3) * exp(-t * 40.0)
		"burst":
			return (low * 2.2 + sin(TAU * (240.0 * t - 220.0 * t * t)) * 0.5) * exp(-t * 9.0)
		"hurt":
			return (sin(TAU * (330.0 * t - 330.0 * t * t)) * 0.7 + low) * exp(-t * 8.0)
		"charm":
			return _note(t, 659.0, 0.0, 11.0) * 0.5 + _note(t, 988.0, 0.07, 10.0) * 0.5
		"seed":
			return _note(t, 1175.0, 0.0, 22.0) * 0.5 + _note(t, 1568.0, 0.03, 22.0) * 0.4
		"gate":
			return _note(t, 523.0, 0.0, 9.0) * 0.4 + _note(t, 784.0, 0.06, 9.0) * 0.4
		"lamp":
			return _note(t, 392.0, 0.0, 9.0) * 0.5 + _note(t, 294.0, 0.12, 8.0) * 0.5
		"warn":
			return (_note(t, 520.0, 0.0, 18.0) + _note(t, 520.0, 0.1, 18.0)) * 0.5
		"gust":
			return low * 2.4 * sin(PI * part) * (0.7 + 0.3 * sin(t * 9.0))
		"thunder":
			return (hiss * exp(-t * 30.0) + low * 3.0 * exp(-t * 4.0)) * 0.9
		"shot":
			return sin(TAU * (420.0 * t - 900.0 * t * t)) * exp(-t * 30.0) * 0.8
		"boss":
			return (_note(t, 147.0, 0.0, 3.5) + _note(t, 220.0, 0.16, 3.5) + _note(t, 175.0, 0.32, 3.0)) * 0.36
		"phase":
			return (_note(t, 220.0, 0.0, 5.0) + _note(t, 277.0, 0.1, 5.0) + _note(t, 370.0, 0.2, 5.0)) * 0.34
		"bossdown":
			return low * 2.0 * exp(-t * 3.0) + (_note(t, 262.0, 0.1, 3.0) + _note(t, 392.0, 0.25, 3.0) + _note(t, 523.0, 0.4, 3.0)) * 0.28
		"bell":
			return (_note(t, 880.0, 0.0, 4.0) + _note(t, 1320.0, 0.0, 6.0) * 0.5 + _note(t, 2217.0, 0.0, 9.0) * 0.25) * 0.5
		"shield":
			return (_note(t, 494.0, 0.0, 8.0) + _note(t, 740.0, 0.05, 8.0)) * 0.42
		"tap":
			return (hiss * 0.5 + sin(TAU * 1400.0 * t) * 0.5) * exp(-t * 160.0)
		"win":
			return (_note(t, 392.0, 0.0, 4.0) + _note(t, 523.0, 0.13, 4.0) + _note(t, 659.0, 0.26, 4.0) + _note(t, 784.0, 0.39, 3.5)) * 0.32
		"lose":
			return (_note(t, 330.0, 0.0, 5.0) + _note(t, 294.0, 0.2, 5.0) + _note(t, 220.0, 0.4, 4.0)) * 0.36
	return 0.0
