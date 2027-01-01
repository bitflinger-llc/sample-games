extends Node
## Every sound in Slabwise, worked out from numbers: see the guide page on
## making a sound from numbers. Each is made once, one a frame, so nothing
## waits for them.

const RATE := 22050
const PLAN := {
	"land": [0.16, -8.0], "perfect": [0.5, -9.0], "cut": [0.18, -13.0], "miss": [0.5, -9.0], "crack": [0.45, -8.0], "gift": [0.7, -10.0],
	"hand": [0.4, -10.0], "gust": [1.3, -11.0], "tick": [0.05, -9.0], "tock": [0.09, -8.0], "win": [1.4, -8.0], "lose": [0.9, -10.0], "tap": [0.05, -16.0],
	"launch": [0.5, -11.0], "boom": [0.7, -8.0], "flame": [0.4, -12.0], "out": [0.35, -11.0],
}
## Notes of a row of perfects, in half steps over the first: no wrong ones.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
var on := true
var _players := {}
var _queue: Array = PLAN.keys()


func _process(_delta: float) -> void:
	if _queue.is_empty():
		set_process(false)
		return
	var name: String = _queue.pop_front()
	var player := AudioStreamPlayer.new()
	player.stream = _make(name, float(PLAN[name][0]))
	player.volume_db = float(PLAN[name][1])
	player.max_polyphony = 3
	add_child(player)
	_players[name] = player


func play(name: String, pitch := 1.0) -> void:
	if on and _players.has(name):
		_players[name].pitch_scale = pitch
		_players[name].play()


## The note for the `row`th perfect in a row.
func note(row: int) -> void:
	play("perfect", pow(2.0, float(SCALE[clampi(row - 1, 0, SCALE.size() - 1)]) / 12.0))


func _make(name: String, seconds: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / RATE
		var part := t / seconds
		var hiss := randf() * 2.0 - 1.0
		low = lerpf(low, hiss, 0.14)
		var end := minf(1.0, (1.0 - part) * 12.0)
		data.encode_s16(i * 2, int(clampf(_wave(name, t, part, hiss, low) * end, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _note(t: float, hertz: float, from: float, fade: float) -> float:
	return 0.0 if t < from else sin(TAU * hertz * (t - from)) * exp(-(t - from) * fade)


func _wave(name: String, t: float, part: float, hiss: float, low: float) -> float:
	match name:
		"land":
			return sin(TAU * (150.0 * t - 180.0 * t * t)) * exp(-t * 22.0) * 0.9 + low * exp(-t * 40.0)
		"perfect":
			return _note(t, 392.0, 0.0, 7.0) * 0.5 + _note(t, 784.0, 0.0, 10.0) * 0.3 + _note(t, 1176.0, 0.0, 14.0) * 0.12
		"cut":
			return hiss * exp(-t * 34.0) * 0.5 + low * exp(-t * 12.0) * 0.5
		"miss":
			return sin(TAU * (330.0 * t - 270.0 * t * t)) * exp(-t * 5.0) * 0.5
		"crack":
			return (hiss * exp(-t * 26.0) + _note(t, 2093.0, 0.03, 18.0) * 0.4 + _note(t, 2637.0, 0.09, 20.0) * 0.4 + _note(t, 1760.0, 0.15, 16.0) * 0.3)
		"gift":
			return (_note(t, 523.0, 0.0, 7.0) + _note(t, 659.0, 0.08, 7.0) + _note(t, 784.0, 0.16, 6.0) + _note(t, 1047.0, 0.24, 5.0)) * 0.34
		"hand":
			return sin(TAU * (520.0 * t - 380.0 * t * t)) * exp(-t * 6.0) * 0.5
		"gust":
			return low * 2.4 * sin(PI * part) * sin(PI * part)
		"tick":
			return sin(TAU * 1500.0 * t) * exp(-t * 90.0) * 0.8
		"tock":
			return sin(TAU * 880.0 * t) * exp(-t * 45.0) * 0.8
		"tap":
			return (hiss * 0.5 + sin(TAU * 1400.0 * t) * 0.5) * exp(-t * 160.0)
		"win":
			return (_note(t, 392.0, 0.0, 4.0) + _note(t, 523.0, 0.14, 4.0) + _note(t, 659.0, 0.28, 4.0) + _note(t, 784.0, 0.42, 3.0) + _note(t, 1047.0, 0.56, 3.0)) * 0.3
		"lose":
			return (_note(t, 330.0, 0.0, 5.0) + _note(t, 294.0, 0.2, 5.0) + _note(t, 220.0, 0.4, 4.0)) * 0.36
		"launch":
			return (sin(TAU * (300.0 * t + 900.0 * t * t)) * 0.3 + low * 0.7) * sin(PI * part)
		"boom":
			return low * 2.2 * exp(-t * 7.0) + sin(TAU * (90.0 * t - 40.0 * t * t)) * exp(-t * 8.0) * 0.6
		"flame":
			return low * 1.6 * sin(PI * part) + _note(t, 587.0, 0.05, 9.0) * 0.3
		"out":
			return low * 1.6 * exp(-t * 9.0) + sin(TAU * (260.0 * t - 200.0 * t * t)) * exp(-t * 8.0) * 0.4
	return 0.0
