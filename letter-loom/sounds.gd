extends Node
## Short sounds made from numbers, as docs/guide/ways-to-extend/
## make-a-sound-from-numbers.md shows. One is made each frame at the start.

const RATE := 22050
## name -> [notes in hertz, seconds between them, seconds each lasts, loudness, buzz]
const MADE := {
	"tile": [[523.0], 0.0, 0.10, 0.16, 0.1],
	"back": [[392.0], 0.0, 0.09, 0.13, 0.1],
	"mix": [[330.0, 415.0, 494.0], 0.035, 0.09, 0.11, 0.1],
	"found": [[587.0, 784.0], 0.07, 0.28, 0.20, 0.15],
	"long": [[587.0, 784.0, 988.0, 1175.0], 0.07, 0.40, 0.20, 0.15],
	"bonus": [[880.0, 1319.0], 0.05, 0.25, 0.13, 0.05],
	"no": [[196.0, 175.0], 0.07, 0.14, 0.18, 0.5],
	"hint": [[659.0, 554.0], 0.09, 0.22, 0.13, 0.05],
	"goal": [[523.0, 659.0, 784.0, 1047.0], 0.10, 0.60, 0.22, 0.2],
	"end": [[494.0, 392.0, 330.0], 0.13, 0.45, 0.18, 0.2],
}

var on := true
var _made := {}
var _waiting := MADE.keys()
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in 4:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func _process(_delta: float) -> void:
	if _waiting.is_empty():
		set_process(false)
		return
	_make(_waiting.pop_front())


func play(what: String, pitch := 1.0) -> void:
	if not on:
		return
	if not _made.has(what):
		_make(what)
	var player := _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = _made[what]
	player.pitch_scale = pitch
	player.play()


func _make(what: String) -> void:
	if _made.has(what):
		return
	var plan: Array = MADE[what]
	var notes: Array = plan[0]
	var count := int((plan[1] * (notes.size() - 1) + plan[2]) * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t := float(i) / RATE
		var sum := 0.0
		for n in notes.size():
			var since: float = t - n * plan[1]
			if since < 0.0 or since > plan[2]:
				continue
			var turn: float = TAU * notes[n] * since
			var tail: float = 1.0 - since / plan[2]
			sum += (sin(turn) + plan[4] * sin(turn * 2.0) + plan[4] * 0.5 * sin(turn * 3.0)) * minf(1.0, since * 250.0) * tail * tail
		bytes.encode_s16(i * 2, int(clampf(sum * plan[3], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	_made[what] = stream
