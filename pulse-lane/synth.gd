extends RefCounted
## Makes a chart's music, one sample at a time, in code: a game can't ship a
## sound file, and made this way the music can never drift from the chart.
## A kick on every beat, a hat between them, a bass that follows the bars and
## a lead made from the lane's scale. Each block has a bright blip on its step
## and each bar a low thud, so the ear hears what the eye sees. Before the
## chart, the count-in clicks on each beat.
##
## Everything is a function of chart time `t`, so the same moment sounds the
## same whenever it is played, and the beat is exactly where the judge and the
## screen put it.

const RATE := 22050.0
const PROGRESSION := [0, -4, -7, -2]    # a bar each, in semitones from the root

var beat_len := 0.5
var half := 0.25
var steps := 0
var root := 57
var scale: Array = [0, 3, 5, 7, 10]
var lead: Array = []            # a MIDI note a step, 0 for a rest
var cues: Array = []            # "h", "d" or "" a step
var snare := false
var volume := 0.5
var cue_volume := 1.0
var dull := 0.0                  # 0 to 1: a miss dulls the lead for a moment


## Sets the synth up for a chart; `notes` is a tune to use instead of one made
## from the lane (the `song.notes` rule, one MIDI note a beat).
func setup(chart: Dictionary, lane: Dictionary, notes: Array = []) -> void:
	beat_len = 60.0 / float(chart.bpm)
	half = beat_len / 2.0
	var text := str(chart.steps).replace(" ", "")
	steps = text.length()
	root = int(lane.get("root", 57))
	scale = lane.get("scale", [0, 3, 5, 7, 10])
	snare = str(chart.get("lane", "")) != "neon"
	cues = []
	for i in steps:
		cues.append(text[i] if text[i] != "." else "")
	lead = []
	if not notes.is_empty():
		for i in steps:
			lead.append(int(notes[(i / 2) % notes.size()]) if i % 2 == 0 else 0)
		return
	# A two-bar phrase from the lane's scale, answered with a variation: the
	# same for a chart every time (its id is the seed), different chart to chart.
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(str(chart.id))
	var phrase := []
	var degree := 2
	for i in 16:
		if i % 2 == 1 and dice.randf() < 0.55:
			phrase.append(-1)
			continue
		degree = clampi(degree + dice.randi_range(-2, 2), 0, scale.size() * 2 - 1)
		phrase.append(degree)
	for i in steps:
		var d: int = phrase[i % 16]
		if (i / 16) % 2 == 1 and i % 16 >= 12 and d >= 0:
			d = maxi(0, d - 1)          # the answer ends a step lower
		if d < 0:
			lead.append(0)
		else:
			lead.append(root + 12 + int(scale[d % scale.size()]) + 12 * (d / scale.size()))


## One sample at chart time `t` (seconds; below zero is the count-in).
func sample(t: float) -> float:
	if t < 0.0:
		var before := t + 4.0 * beat_len
		if before < 0.0:
			return 0.0
		var b := int(before / beat_len)
		var into := before - b * beat_len
		var pitch := 1760.0 if b == 0 else 1320.0
		return sin(TAU * pitch * into) * exp(-into * 60.0) * 0.5 * volume
	var step := int(t / half)
	if step >= steps + 2:
		return 0.0
	var beat := int(t / beat_len)
	var into_beat := t - beat * beat_len
	var into_step := t - step * half
	var out := 0.0
	# Kick.
	out += sin(TAU * (48.0 * into_beat + 70.0 * (1.0 - exp(-into_beat * 30.0)) / 30.0)) * exp(-into_beat * 14.0) * 0.8
	# Hat between beats; a snare on beats two and four.
	if step % 2 == 1 and into_step < 0.03:
		out += _noise(t) * 0.18 * (1.0 - into_step / 0.03)
	if snare and beat % 2 == 1 and into_beat < 0.12:
		out += _noise(t * 1.37) * 0.3 * exp(-into_beat * 30.0)
	if step >= steps:
		return out * volume
	# Bass: the bar's root, on the beat.
	var bar := step / 8
	var bass_note := root - 12 + int(PROGRESSION[bar % PROGRESSION.size()])
	var bass_hz := _hz(bass_note)
	out += _tri(t * bass_hz) * 0.32 * exp(-into_beat * 3.0)
	# Lead.
	var note: int = lead[step]
	if note > 0:
		var square := 1.0 if fposmod(t * _hz(note), 1.0) < 0.5 else -1.0
		out += square * 0.11 * exp(-into_step * 6.0) * (1.0 - 0.7 * dull)
	# Cues: a bright blip for a block, a low thud for a bar.
	match cues[step]:
		"h":
			out += sin(TAU * 1568.0 * into_step) * exp(-into_step * 40.0) * 0.28 * cue_volume
		"d":
			out += sin(TAU * (90.0 * into_step + 60.0 * (1.0 - exp(-into_step * 25.0)) / 25.0)) * exp(-into_step * 18.0) * 0.5 * cue_volume
	return out * volume


static func _hz(note: int) -> float:
	return 440.0 * pow(2.0, (note - 69) / 12.0)


static func _tri(phase: float) -> float:
	return 2.0 * absf(2.0 * fposmod(phase, 1.0) - 1.0) - 1.0


## Noise that depends only on time, so a moment always sounds the same.
static func _noise(t: float) -> float:
	var n := int(t * RATE)
	n = (n * 1103515245 + 12345) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n % 20000) / 10000.0 - 1.0
