extends RefCounted
## The charts Pulse Lane offers, lane by lane. A chart is a rule-sized
## Dictionary: id, name, lane, bpm, about (what it teaches), and steps: one
## letter a half beat, in bars of eight. "h" is a block to hop, "d" a bar to
## duck, "." nothing. The music is made from the chart: see synth.gd.

const LANES := [
	{"id": "neon", "name": "Neon Steps", "colour": "7b4fe0", "root": 57, "scale": [0, 3, 5, 7, 10]},
	{"id": "tide", "name": "Tide Line", "colour": "2ee6c5", "root": 55, "scale": [0, 2, 4, 7, 9]},
	{"id": "ruby", "name": "Ruby Rush", "colour": "e3386b", "root": 52, "scale": [0, 3, 5, 6, 7, 10]},
]

const ALL := [
	{"id": "first-hops", "name": "First Hops", "lane": "neon", "bpm": 96, "about": "Tap Hop as each block reaches the line.",
		"steps": "h....... h....... h...h... h...h... h.h.h... h...h... h.h.h.h. h...h... h.h.h... h.h.h... h.h.h.h. h......."},
	{"id": "duck-under", "name": "Duck Under", "lane": "neon", "bpm": 100, "about": "New: bars. Tap Duck as a bar reaches the line.",
		"steps": "d....... d....... d...d... h...d... h...d... d...h... h.h.d... d...d... h...d... h.d.h.d. h.h.d.d. h......."},
	{"id": "step-mix", "name": "Step Mix", "lane": "neon", "bpm": 104, "about": "Hops and ducks one after the other.",
		"steps": "h.d.h.d. h...d... h.h.d... d.d.h... h.d.h.d. h.h.h.d. d.h.d.h. h...h... h.d.d.h. h.h.d.d. d.h.h.d. h......."},
	{"id": "neon-eighths", "name": "Neon Eighths", "lane": "neon", "bpm": 108, "about": "New: two in one beat. The second comes half a beat after the first.",
		"steps": "h.h.hh.. h.h.hh.. d.d.dd.. h.d.hh.. hh..dd.. h.hhd... hh.hd... d.dd.h.. hhh.d... h.d.hhd. hh.dd.h. h......."},
	{"id": "offbeat-tide", "name": "Offbeat Tide", "lane": "tide", "bpm": 112, "about": "New: off the beat. Some come between the kicks.",
		"steps": ".h...h.. .h...h.. h..h..h. .d...d.. h..d..h. .h.h.d.. h..h.hd. .d.h.h.. h..dh... .h.h.h.h d..h..d. h......."},
	{"id": "swells", "name": "Swells", "lane": "tide", "bpm": 116, "about": "Pairs, then a rest to breathe.",
		"steps": "hh..hh.. dd..hh.. h.h...dd hh.h.d.. hd..hd.. dh..dh.. hh.d.hh. d.dd..h. hhdd.... h.hd.dh. hd.hd.h. h......."},
	{"id": "undertow", "name": "Undertow", "lane": "tide", "bpm": 120, "about": "Three and three and two: the pull of a syncopated beat.",
		"steps": "h..h..h. d..d..h. h..h.h.h d..h..dd h.h..h.d .h.d.h.d h..hd..h d..dh..h h.h..hdh .dh..dh. h..h..hd h......."},
	{"id": "high-water", "name": "High Water", "lane": "tide", "bpm": 124, "about": "Runs of four in a row.",
		"steps": "hhhh.... dddd.... hhdd.... hdhd.... hh.hh.hh dd.dd.hh hdh.dhd. h.hh.hhd hhhhdddd h.d.h.d. hdhdhd.. h......."},
	{"id": "spark", "name": "Spark", "lane": "ruby", "bpm": 128, "about": "Faster now. Keep your eyes on the line, not the runner.",
		"steps": "h.h.h.h. d.h.d.h. hh.hh.d. h.dh.dh. hdh.hdh. d.dhh.h. h.h.dhdh hh..dd.. h.hdh.hd dh.dh.hh h.hhd.dd h......."},
	{"id": "cinders", "name": "Cinders", "lane": "ruby", "bpm": 134, "about": "Pairs at speed.",
		"steps": "hh.h.hh. dd.d.hh. h.hd.dh. hdhd.h.h hh.dd.hh d.hh.dd. hdh.dhd. hh.hh.dd h.dhd.hd hhdh.dhh d.hd.hd. h......."},
	{"id": "ember-run", "name": "Ember Run", "lane": "ruby", "bpm": 140, "about": "Hop, duck, hop, duck, as fast as they come.",
		"steps": "hdhd.hdh h.hh.dd. hhdd.hhd d.hdh.hd hdh.hdh. dd.hh.dd h.hdhd.h hhd.hhd. dhd.dhd. hh.dh.dd hdhdhd.h h......."},
	{"id": "ruby-rush", "name": "Ruby Rush", "lane": "ruby", "bpm": 144, "about": "The last run. Everything you have learned.",
		"steps": "hhhh.ddd hdhd.hdh h.dh.dhh ddhh.hhd hdhhd.hd h.hdhdhh dhdh.hdh hhdd.hhd hdhd.dhd hh.hh.dd hdhdhdhd h......."},
]


## The Classic chart, from the old one-a-beat track: 0 nothing, 1 a block,
## 2 a bar. A child that changes `song.track` changes this chart.
static func classic(track: Array, bpm: float) -> Dictionary:
	var steps := ""
	for kind in track:
		steps += ["h", "d"][int(kind) - 1] + "." if int(kind) in [1, 2] else ".."
	return {"id": "classic", "name": "Classic", "lane": "extra", "bpm": bpm, "steps": steps,
		"about": "The first Pulse Lane track, one beat at a time."}


## The notes of a chart: {t (seconds from the first step), step, kind}.
static func notes(chart: Dictionary) -> Array:
	var out := []
	var half := 30.0 / float(chart.bpm)
	var steps := str(chart.steps).replace(" ", "")
	for i in steps.length():
		var c := steps[i]
		if c == "h" or c == "d":
			out.append({"t": i * half, "step": i, "kind": c})
	return out


## How many beats long a chart is.
static func beats(chart: Dictionary) -> int:
	return int(ceil(str(chart.steps).replace(" ", "").length() / 2.0))
