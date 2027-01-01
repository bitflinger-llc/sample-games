extends Node
## Quickwit's sounds, each worked out from numbers when the game starts.

const RATE := 22050
## name -> notes, each [frequency, start, length, loudness]
const TUNES := {
	"tap": [[660.0, 0.0, 0.05, 0.25]],
	"move": [[520.0, 0.0, 0.03, 0.12]],
	"right": [[660.0, 0.0, 0.12, 0.3], [880.0, 0.09, 0.22, 0.32]],
	"wrong": [[294.0, 0.0, 0.16, 0.3], [233.0, 0.13, 0.26, 0.3]],
	"time": [[392.0, 0.0, 0.1, 0.28], [392.0, 0.16, 0.1, 0.28], [262.0, 0.32, 0.25, 0.28]],
	"clue": [[784.0, 0.0, 0.08, 0.2], [988.0, 0.07, 0.12, 0.2]],
	"tick": [[1200.0, 0.0, 0.025, 0.14]],
	"passed": [[523.0, 0.0, 0.16, 0.28], [659.0, 0.12, 0.16, 0.28], [784.0, 0.24, 0.16, 0.28], [1047.0, 0.36, 0.45, 0.32]],
	"failed": [[392.0, 0.0, 0.2, 0.26], [349.0, 0.17, 0.2, 0.26], [330.0, 0.34, 0.4, 0.26]],
	"star": [[1319.0, 0.0, 0.1, 0.2], [1760.0, 0.08, 0.25, 0.22]],
}

var on := true
var _made := {}
var _players: Array[AudioStreamPlayer] = []
var _turn := 0


func _ready() -> void:
	for tune: String in TUNES:
		_made[tune] = _make(TUNES[tune])
	for i in 3:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(tune: String) -> void:
	if not on or not _made.has(tune):
		return
	_turn = (_turn + 1) % _players.size()
	_players[_turn].stream = _made[tune]
	_players[_turn].play()


## A soft bell for each note: a sine, a quieter octave, and a quick fade.
func _make(notes: Array) -> AudioStreamWAV:
	var long := 0.0
	for note: Array in notes:
		long = maxf(long, note[1] + note[2] * 1.6)
	var samples := PackedFloat32Array()
	samples.resize(int(long * RATE))
	for note: Array in notes:
		var from := int(note[1] * RATE)
		var count := mini(int(note[2] * 1.6 * RATE), samples.size() - from)
		for i in count:
			var t := float(i) / RATE
			var loud: float = note[3] * minf(1.0, t * 250.0) * exp(-t * 4.0 / note[2]) * (1.0 - float(i) / count)
			samples[from + i] += loud * (sin(TAU * note[0] * t) + 0.35 * sin(TAU * note[0] * 2.0 * t))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE
	out.data = data
	return out
