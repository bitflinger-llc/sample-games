extends Node
## The rink's sounds, made here rather than loaded: a knock, a board, a goal,
## a whistle. Each is a short clip worked out once.

const RATE := 22050

var on := true
var _clips := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}


func _ready() -> void:
	_clips = {
		"hit": _make(0.09, func(t: float) -> float: return sin(TAU * (520.0 - 1900.0 * t) * t) * exp(-t * 55.0) + randf_range(-0.3, 0.3) * exp(-t * 160.0)),
		"board": _make(0.12, func(t: float) -> float: return sin(TAU * 170.0 * t) * exp(-t * 42.0) + randf_range(-0.2, 0.2) * exp(-t * 120.0)),
		"goal": _make(0.9, func(t: float) -> float: return (sin(TAU * 392.0 * t) + sin(TAU * 494.0 * t) + sin(TAU * 587.0 * t)) / 3.0 * minf(1.0, t * 40.0) * exp(-t * 3.0)),
		"against": _make(0.6, func(t: float) -> float: return (sin(TAU * 233.0 * t) + sin(TAU * 277.0 * t)) / 2.0 * minf(1.0, t * 40.0) * exp(-t * 5.0)),
		"whistle": _make(0.28, func(t: float) -> float: return sin(TAU * (2100.0 * t + 1.2 * sin(TAU * 32.0 * t))) * 0.5 * minf(1.0, t * 60.0) * minf(1.0, (0.28 - t) * 30.0)),
		"slap": _make(0.2, func(t: float) -> float: return sin(TAU * (240.0 - 500.0 * t) * t) * exp(-t * 20.0) + randf_range(-0.6, 0.6) * exp(-t * 60.0)),
		"press": _make(0.05, func(t: float) -> float: return sin(TAU * 700.0 * t) * exp(-t * 80.0) * 0.6),
	}
	for i in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func _make(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(clampf(wave.call(i / float(RATE)), -1.0, 1.0) * 20000.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip


## `hard` from 0 to 1. The same sound twice within a moment plays once.
func play(sound: String, hard := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if not on or not _clips.has(sound) or now - int(_last.get(sound, -100)) < 40:
		return
	_last[sound] = now
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _clips[sound]
	player.volume_db = linear_to_db(clampf(hard, 0.05, 1.0)) - 6.0
	player.pitch_scale = randf_range(0.96, 1.04) if sound in ["hit", "board", "slap"] else 1.0
	player.play()
