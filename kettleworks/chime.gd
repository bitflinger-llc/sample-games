extends Node
## Small sounds, made from numbers so the game ships no files: brass, water
## and a whistle.

## Each sound: its notes in hertz, how long each lasts, and how much of it is
## the hiss of steam.
const SOUNDS := {
	"tap": [[392.0], 0.05, 0.15], "fill": [[196.0, 233.0], 0.09, 0.5], "leaf": [[523.0, 784.0], 0.07, 0.05],
	"meh": [[330.0], 0.12, 0.1], "ready": [[1047.0, 1319.0], 0.08, 0.05], "pour": [[262.0, 220.0], 0.1, 0.7],
	"coin": [[880.0, 1175.0], 0.06, 0.0], "bad": [[233.0, 185.0], 0.14, 0.15], "boil": [[1568.0, 1661.0], 0.12, 0.35],
	"buy": [[392.0, 523.0, 659.0], 0.08, 0.0], "win": [[523.0, 659.0, 784.0, 1047.0], 0.14, 0.0], "train": [[466.0, 587.0], 0.22, 0.2],
}
const RATE := 22050

var on := true
var _made := {}
var _players: Array[AudioStreamPlayer] = []
var _turn := 0


func _ready() -> void:
	for i in 4:
		var player := AudioStreamPlayer.new()
		player.volume_db = -15.0
		add_child(player)
		_players.append(player)


func play(sound: String) -> void:
	if not on or not SOUNDS.has(sound):
		return
	if not _made.has(sound):
		_made[sound] = _make(SOUNDS[sound][0], SOUNDS[sound][1], SOUNDS[sound][2])
	_turn = (_turn + 1) % _players.size()
	_players[_turn].stream = _made[sound]
	_players[_turn].play()


func _make(notes: Array, each: float, hiss: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var count := int(each * RATE)
	data.resize(notes.size() * count * 2)
	var noise := 0.0
	for n in notes.size():
		for i in count:
			var t := float(i) / RATE
			var fade := minf(1.0, i / 80.0) * pow(1.0 - float(i) / count, 1.5)
			noise = lerpf(noise, randf_range(-1.0, 1.0), 0.35)
			var wave := sin(TAU * notes[n] * t) * 0.6 + sin(TAU * notes[n] * 2.76 * t) * 0.14
			data.encode_s16((n * count + i) * 2, int((wave * (1.0 - hiss) + noise * hiss) * fade * 26000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
