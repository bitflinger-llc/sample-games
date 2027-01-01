extends Node
## Small sounds, made from numbers so the game ships no files.

const NOTES := {
	"tap": [[660.0], 0.05], "hop": [[520.0], 0.05], "good": [[660.0, 880.0], 0.1], "bad": [[300.0, 220.0], 0.13],
	"count": [[440.0], 0.08], "go": [[880.0], 0.16], "win": [[523.0, 659.0, 784.0, 1047.0], 0.13], "tick": [[1200.0], 0.02],
}
const RATE := 22050

var on := true
var _made := {}
var _players: Array[AudioStreamPlayer] = []
var _turn := 0


func _ready() -> void:
	for i in 3:
		var player := AudioStreamPlayer.new()
		player.volume_db = -14.0
		add_child(player)
		_players.append(player)


func play(sound: String) -> void:
	if not on or not NOTES.has(sound):
		return
	if not _made.has(sound):
		_made[sound] = _make(NOTES[sound][0], NOTES[sound][1])
	_turn = (_turn + 1) % _players.size()
	_players[_turn].stream = _made[sound]
	_players[_turn].play()


func _make(notes: Array, each: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(each * RATE)
	data.resize(notes.size() * count * 2)
	for n in notes.size():
		for i in count:
			var t := float(i) / RATE
			var fade := minf(1.0, i / 60.0) * pow(1.0 - float(i) / count, 1.4)
			var wave := sin(TAU * notes[n] * t) * 0.7 + sin(TAU * notes[n] * 2.0 * t) * 0.2
			data.encode_s16((n * count + i) * 2, int(wave * fade * 26000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
