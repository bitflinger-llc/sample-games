extends Node
## A plucked string for each move, higher as fewer crossings are left, a soft
## thud when a knot goes back, and a chord when a tangle comes free. Made here
## from numbers, so there is no sound file.

const RATE := 22050
## A gentle five-note scale, as steps above the lowest string.
const SCALE := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]

var quiet := false
var _string: AudioStreamWAV
var _knock: AudioStreamWAV
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_string = _make(1.1, func(t: float) -> float:
		return (sin(TAU * 220.0 * t) + 0.45 * sin(TAU * 440.0 * t) * exp(-3.0 * t) + 0.2 * sin(TAU * 660.0 * t) * exp(-6.0 * t)) * exp(-4.2 * t) * minf(1.0, t * 300.0))
	_knock = _make(0.18, func(t: float) -> float: return sin(TAU * (110.0 - 200.0 * t) * t) * exp(-26.0 * t) * minf(1.0, t * 400.0))
	for i in 5:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -13.0
		add_child(voice)
		_voices.append(voice)


func _make(long: float, wave: Callable) -> AudioStreamWAV:
	var count := int(RATE * long)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE) * 0.55, -1.0, 1.0) * 32000.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound


func _say(sound: AudioStreamWAV, pitch: float) -> void:
	if quiet:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = sound
	voice.pitch_scale = pitch
	voice.play()


func pluck(left: int) -> void:
	_say(_string, pow(2.0, SCALE[clampi(SCALE.size() - 1 - left, 0, SCALE.size() - 1)] / 12.0))


func thud() -> void:
	_say(_knock, 1.0)


func chord() -> void:
	for i in 4:
		get_tree().create_timer(i * 0.09).timeout.connect(_say.bind(_string, pow(2.0, [0, 7, 16, 24][i] / 12.0)))
