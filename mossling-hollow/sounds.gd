extends Node
## A few short sounds, made from numbers when the game starts.

const RATE := 22050

var on := true
var _made := {}
var _players: Array[AudioStreamPlayer] = []
var _turn := 0


func _ready() -> void:
	for i in 4:
		var player := AudioStreamPlayer.new()
		player.volume_db = -10.0
		add_child(player)
		_players.append(player)
	_made.pick = _tone([660.0], 0.07, 0.3)
	_made.feed = _tone([330.0, 415.0], 0.16, 0.45)
	_made.glint = _tone([880.0, 1175.0], 0.22, 0.3)
	_made.bank = _tone([523.0, 659.0, 784.0], 0.4, 0.45)
	_made.split = _tone([392.0, 523.0, 659.0], 0.45, 0.5)
	_made.bell = _tone([988.0, 1482.0, 1976.0], 0.9, 0.35)
	_made.done = _tone([392.0, 494.0, 587.0, 784.0], 0.9, 0.5)
	_made.no = _tone([196.0], 0.12, 0.4)

func play(what: String, pitch := 1.0) -> void:
	if not on or not _made.has(what):
		return
	var player := _players[_turn]
	_turn = (_turn + 1) % _players.size()
	player.stream = _made[what]
	player.pitch_scale = pitch
	player.play()


func _tone(notes: Array, seconds: float, loud: float) -> AudioStreamWAV:
	var count := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var value := 0.0
		for n in notes.size():
			var from := seconds * 0.12 * n
			if t >= from:
				value += sin(TAU * float(notes[n]) * t) * exp(-6.0 * (t - from) / seconds)
		value *= minf(1.0, t * 300.0) * loud / notes.size() * minf(1.0, (seconds - t) * 100.0)
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32000.0))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = data
	return wave
