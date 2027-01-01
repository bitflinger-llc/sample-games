extends Node
## Small sounds made here from numbers, so there is no sound file: a bell for
## a lantern lit, a breath for gloom that fades, a low knock at the gate.

const RATE := 22050

var quiet := false
var _bell: AudioStreamWAV
var _breath: AudioStreamWAV
var _knock: AudioStreamWAV
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last_fade := 0
var _step := 0


func _ready() -> void:
	_bell = _make(1.0, func(t: float) -> float:
		return (sin(TAU * 440.0 * t) + 0.4 * sin(TAU * 1213.0 * t) * exp(-6.0 * t) + 0.25 * sin(TAU * 880.0 * t) * exp(-3.0 * t)) * exp(-4.5 * t) * minf(1.0, t * 300.0))
	_breath = _make(0.22, func(t: float) -> float: return sin(TAU * (620.0 + 900.0 * t) * t) * exp(-16.0 * t) * minf(1.0, t * 120.0) * 0.6)
	_knock = _make(0.4, func(t: float) -> float: return sin(TAU * (92.0 - 60.0 * t) * t) * exp(-10.0 * t) * minf(1.0, t * 300.0) * 1.5)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -14.0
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


func _say(sound: AudioStreamWAV, steps: float) -> void:
	if quiet:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = sound
	voice.pitch_scale = pow(2.0, steps / 12.0)
	voice.play()


func hear(what: String) -> void:
	match what:
		"build": _say(_bell, 0)
		"brighten": _tune([0, 7])
		"back": _say(_bell, -5)
		"send": _tune([-12, -5])
		"clear": _tune([0, 4, 7])
		"held": _tune([0, 4, 7, 12, 16])
		"fell": _tune([0, -3, -8])
		"gate": _say(_knock, 0)
		"fade":
			# A crowd fading at once is one sound, not forty.
			if Time.get_ticks_msec() - _last_fade > 70:
				_last_fade = Time.get_ticks_msec()
				_step = (_step + 3) % 10
				_say(_breath, _step)


func _tune(steps: Array) -> void:
	for i in steps.size():
		get_tree().create_timer(i * 0.1).timeout.connect(_say.bind(_bell, steps[i]))
