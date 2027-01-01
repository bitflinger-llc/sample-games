extends Node
## Every sound in Reedmere, worked out from numbers: see the guide page on
## making a sound from numbers. Each is made once, one a frame, so nothing
## waits for them.

const RATE := 22050
const PLAN := {
	"plop": [0.22, -8.0], "nibble": [0.07, -10.0], "bite": [0.32, -5.0], "splash": [0.5, -9.0], "snap": [0.25, -6.0], "slip": [0.35, -9.0],
	"land": [0.6, -9.0], "good": [0.28, -12.0], "bad": [0.3, -11.0], "tell": [0.24, -9.0], "click": [0.03, -17.0], "win": [1.2, -8.0], "lose": [0.9, -10.0], "tap": [0.05, -16.0],
}
var on := true
var _players := {}
var _queue: Array = PLAN.keys()
var _reel := 0.0


func _process(_delta: float) -> void:
	if _queue.is_empty():
		set_process(false)
		return
	var name: String = _queue.pop_front()
	var player := AudioStreamPlayer.new()
	player.stream = _make(name, float(PLAN[name][0]))
	player.volume_db = float(PLAN[name][1])
	add_child(player)
	_players[name] = player


func play(name: String, pitch := 1.0) -> void:
	if on and _players.has(name):
		_players[name].pitch_scale = pitch
		_players[name].play()


## The reel ticks while it turns, faster when it turns faster.
func reel(delta: float, rate: float) -> void:
	_reel += delta * rate
	if _reel >= 1.0:
		_reel = fmod(_reel, 1.0)
		play("click", 0.9 + 0.2 * randf())


func _make(name: String, seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / RATE
		var part := t / seconds
		var hiss := randf() * 2.0 - 1.0
		low = lerpf(low, hiss, 0.16)
		data.encode_s16(i * 2, int(clampf(_wave(name, t, part, hiss, low), -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _note(t: float, hertz: float, from: float, fade: float) -> float:
	return 0.0 if t < from else sin(TAU * hertz * (t - from)) * exp(-(t - from) * fade)


func _wave(name: String, t: float, part: float, hiss: float, low: float) -> float:
	match name:
		"plop":
			return sin(TAU * (260.0 * t + 900.0 * t * t)) * exp(-t * 18.0) * 0.8
		"nibble":
			return sin(TAU * 620.0 * t) * exp(-t * 60.0) * 0.8
		"bite":
			return (sin(TAU * (180.0 * t + 500.0 * t * t)) * 0.6 + low * 1.1) * exp(-t * 9.0)
		"splash":
			return low * 2.2 * sin(PI * minf(part * 1.8, 1.0)) * exp(-t * 6.0)
		"snap":
			return hiss * exp(-t * 70.0) + sin(TAU * (900.0 * t - 1500.0 * t * t)) * exp(-t * 16.0) * 0.5
		"slip":
			return sin(TAU * (520.0 * t - 480.0 * t * t)) * exp(-t * 7.0) * 0.6
		"land":
			return _note(t, 523.0, 0.0, 7.0) * 0.4 + _note(t, 659.0, 0.09, 7.0) * 0.4 + _note(t, 784.0, 0.18, 6.0) * 0.4
		"good":
			return _note(t, 660.0, 0.0, 12.0) * 0.5 + _note(t, 880.0, 0.07, 12.0) * 0.5
		"bad":
			return _note(t, 247.0, 0.0, 9.0) * 0.5 + _note(t, 208.0, 0.08, 9.0) * 0.5
		"tell":
			return (_note(t, 440.0, 0.0, 14.0) + _note(t, 440.0, 0.12, 14.0)) * 0.55
		"click", "tap":
			return (hiss * 0.5 + sin(TAU * 1400.0 * t) * 0.5) * exp(-t * 160.0)
		"win":
			return (_note(t, 392.0, 0.0, 4.0) + _note(t, 523.0, 0.13, 4.0) + _note(t, 659.0, 0.26, 4.0) + _note(t, 784.0, 0.39, 3.5)) * 0.32
		"lose":
			return (_note(t, 330.0, 0.0, 5.0) + _note(t, 294.0, 0.2, 5.0) + _note(t, 220.0, 0.4, 4.0)) * 0.36
	return 0.0
