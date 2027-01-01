extends ColorRect
## One rack's band of a chapter's cloth. Each word is a thread: its colour and
## its thickness come from its length. The picture shows where the threads
## pass over the warp, so it appears as the band fills.

const SHADER := preload("res://layers/letter-loom/cloth.gdshader")
const WIDE := 48
const TALL := 16
const ROWS := 128

## By length: bonus words (1), then 3 letters or fewer to 7.
const COLOURS := {1: Color("d9cdf5"), 2: Color("6f9bff"), 3: Color("6f9bff"), 4: Color("2ee6c5"), 5: Color("7ddc6a"), 6: Color("f6b93b"), 7: Color("ff6f96")}
const THICK := {1: 0.8, 2: 1.0, 3: 1.0, 4: 1.5, 5: 2.1, 6: 2.8, 7: 4.0}

static var _pictures := {}

var _fill := 0.0
var _tween: Tween


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = SHADER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `threads` is a string of word lengths, first word first; `part` is how much
## of the band is woven, 0 to 1.
func weave(chapter: int, band: int, bands: int, threads: String, part: float, still := true) -> void:
	material.set_shader_parameter("picture", picture(chapter, band, bands))
	material.set_shader_parameter("threads", _table(threads, part))
	if _tween != null:
		_tween.kill()
	if still or not is_inside_tree():
		_set_fill(part)
	else:
		_tween = create_tween()
		_tween.tween_method(_set_fill, _fill, part, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_fill(value: float) -> void:
	_fill = value
	material.set_shader_parameter("fill", value)


static func thread_of(word: String, bonus: bool) -> String:
	return "1" if bonus else str(clampi(word.length(), 2, 7))


## The threads as a strip the shader looks up by height.
static func _table(threads: String, part: float) -> ImageTexture:
	var image := Image.create(2, ROWS, false, Image.FORMAT_RGB8)
	var total := 0.0
	for digit in threads:
		total += THICK[int(digit)]
	var at := 0
	var start := 0.0
	for row in ROWS:
		# Row 0 of the strip is the bottom of the band.
		var here := (row + 0.5) / ROWS / maxf(part, 0.001) * total
		while at < threads.length() - 1 and here > start + THICK[int(threads[at])]:
			start += THICK[int(threads[at])]
			at += 1
		if threads == "":
			break
		image.set_pixel(0, row, COLOURS[int(threads[at])])
		image.set_pixel(1, row, Color(clampf((here - start) / THICK[int(threads[at])], 0.0, 1.0), float(at % 2), 0.0))
	return ImageTexture.create_from_image(image)


## The band's piece of the chapter's picture. Band 0 is at the bottom.
static func picture(chapter: int, band: int, bands: int) -> ImageTexture:
	var key := "%d-%d-%d" % [chapter, band, bands]
	if not _pictures.has(key):
		var image := Image.create(WIDE, TALL, false, Image.FORMAT_R8)
		for y in TALL:
			for x in WIDE:
				var up := band * TALL + (TALL - 1 - y)
				image.set_pixel(x, y, Color(tone(posmod(chapter, 6), x, up, bands * TALL) * 0.5, 0, 0))
		_pictures[key] = ImageTexture.create_from_image(image)
	return _pictures[key]


## 0 ground, 1 half tone, 2 picture, at column `x` and `up` rows from the
## bottom of a chapter's cloth `tall` rows high.
static func tone(chapter: int, x: int, up: int, tall: int) -> int:
	var p := Vector2(x + 0.5, up + 0.5)
	var band := up / TALL
	var v := up % TALL
	match chapter:
		0: return _scarf(x, v, band)
		1: return _quilt(x % 16, v, x / 16 + band)
		2: return _ship(p)
		3: return _river(p, tall)
		4: return _kite(p)
	return _tree(p)


static func _scarf(x: int, v: int, band: int) -> int:
	if v == 0 or v == 15:
		return 2
	var c := absi(x % 16 - 8)
	match band % 6:
		0: return 2 if posmod(v - 2 - absi(x % 12 - 6), 6) < 2 else 0                      # zigzag
		1: return 2 if absi(v - 8) + c in [6, 5, 1, 0] else 0                              # diamonds
		2: return 2 if absf(v - 7.5 - 3.5 * sin(x * TAU / 16.0)) < 1.6 else (1 if absf(v - 7.5 + 3.5 * sin(x * TAU / 16.0)) < 1.2 else 0)
		3: return 2 if (c <= 1 and v > 2 and v < 14) or (absi(v - 8) <= 1 and c < 7) or (c == absi(v - 8) and c < 5) else 0   # stars
		4: return 2 if _heart((x % 16 - 7.5) / 6.0, (v - 8.0) / 6.0) else 0
	return 2 if (x / 4 + v / 4) % 2 == 0 else 0


static func _heart(x: float, y: float) -> bool:
	var a := x * x + y * y - 0.55
	return a * a * a - x * x * y * y * y * 0.9 < 0.0


static func _quilt(x: int, v: int, which: int) -> int:
	if x == 0 or v == 0:
		return 2
	var a := x - 8
	var b := v - 8
	match posmod(which * 5 + 1, 8):
		0: return 2 if a * a + b * b < 34 and a * a + b * b > 9 else 0
		1: return 2 if absi(a) + absi(b) < 6 else 0
		2: return 2 if (x + v) % 6 < 3 else 0
		3: return 2 if _heart(a / 6.0, b / 6.0) else 0
		4: return 2 if (a > 0) == (b > 0) else 1
		5: return 2 if absi(absi(a) - absi(b)) < 2 and absi(a) < 7 and absi(b) < 7 else 0
		6: return 2 if x % 5 > 2 or v % 5 > 2 else 0
	return 2 if absi(a) < 3 and absi(b) < 7 or absi(b) < 3 and absi(a) < 7 else 0


static func _ship(p: Vector2) -> int:
	var wave := 9.0 + 1.6 * sin(p.x * 0.55)
	if p.y < wave:
		return 2 if fposmod(p.y - 1.6 * sin(p.x * 0.55), 4.0) < 1.7 else 0
	if p.y > 11.0 and p.y < 21.0 and absf(p.x - 24.0) < 11.0 + (p.y - 11.0) * 0.6:
		return 2 if p.y > 18.0 or p.y < 16.5 else 1
	if absf(p.x - 24.0) < 0.9 and p.y > 20.0 and p.y < 68.0:
		return 2
	var up := (p.y - 24.0) / 40.0
	if up > 0.0 and up < 1.0:
		if p.x > 26.0 and p.x < 26.0 + 17.0 * (1.0 - up) + 1.0:
			return 2
		if p.x < 22.0 and p.x > 22.0 - 13.0 * (1.0 - up):
			return 1
	if p.y >= 66.0 and p.y < 71.0 and p.x > 24.0 and p.x < 33.0 - absf(p.y - 68.5):
		return 2
	if p.distance_to(Vector2(9, 67)) < 5.2:
		return 2
	return 0


static func _river(p: Vector2, tall: int) -> int:
	var middle := 24.0 + 11.0 * sin(p.y / tall * TAU * 1.15 + 0.6)
	var off := p.x - middle
	for fish in 3:
		var at := Vector2(24.0 + 11.0 * sin((12.0 + fish * 27.0) / tall * TAU * 1.15 + 0.6), 12.0 + fish * 27.0)
		var d := (p - at) * Vector2(1.0 if fish % 2 == 0 else -1.0, 1.0)
		if (d.x * d.x) / 20.0 + (d.y * d.y) / 6.0 < 1.0 or (d.x < -3.0 and d.x > -7.5 and absf(d.y) < (-d.x - 2.5) * 0.7):
			return 0
	if absf(off) < 9.0:
		return 2
	if absf(off) < 10.5:
		return 0
	# Reeds and flowers on the banks.
	var q := Vector2(fposmod(p.x, 12.0) - 6.0, fposmod(p.y + floorf(p.x / 12.0) * 7.0, 14.0) - 7.0)
	if q.length() < 2.3:
		return 2
	return 1 if absf(q.x) < 0.8 and q.y < 0.0 else 0


static func _kite(p: Vector2) -> int:
	var c := Vector2(26, 66)
	var d := p - c
	var tall := 24.0 if d.y > 0.0 else 30.0
	if absf(d.x) / 17.0 + absf(d.y) / tall < 1.0:
		if absf(d.x) < 0.9 or absf(d.y) < 0.9:
			return 0
		return 2 if (d.x > 0.0) == (d.y > 0.0) else 1
	var tail := 26.0 + 7.0 * sin((36.0 - p.y) * 0.22)
	if p.y < 37.0 and absf(p.x - tail) < 0.9:
		return 2
	for knot in 3:
		var y := 28.0 - knot * 10.0
		var k := p - Vector2(26.0 + 7.0 * sin((36.0 - y) * 0.22), y)
		if absf(k.x) < 4.2 and absf(k.y) < absf(k.x) * 0.75 + 0.4:
			return 2
	for cloud: Vector2 in [Vector2(6, 88), Vector2(42, 24), Vector2(6, 48), Vector2(8, 10)]:
		var e := p - cloud
		if e.y > -2.0 and (e.length() < 3.6 or (e - Vector2(4, -0.5)).length() < 2.9 or (e + Vector2(4, 0.5)).length() < 2.7):
			return 1
	return 0


static func _tree(p: Vector2) -> int:
	if p.y < 4.0:
		return 2 if int(p.x) % 4 < 2 else 1
	var x := p.x - 24.0
	if p.y < 34.0 and absf(x) < 2.2 + maxf(0.0, 10.0 - p.y) * 0.7:
		return 2
	for branch: Array in [[30.0, 15.0, 9.0], [42.0, 13.0, 9.0], [52.0, 0.0, 10.5], [38.0, 0.0, 9.0], [22.0, 17.0, 5.5]]:
		for side in [-1.0, 1.0]:
			var d := p - Vector2(24.0 + side * branch[1], branch[0])
			if d.length() < branch[2]:
				var leaf := Vector2(fposmod(p.x, 5.0) - 2.5, fposmod(p.y, 5.0) - 2.5)
				return 0 if leaf.length() < 1.1 else 2
	if absf(p.y - 24.0 - absf(x) * 0.55) < 1.0 and absf(x) < 16.0:
		return 2
	var sun := p - Vector2(24, 71)
	if sun.length() < 5.0:
		return 2
	if sun.length() < 8.5 and sun.length() > 6.2 and fposmod(sun.angle() + PI, TAU / 10.0) < 0.32:
		return 2
	for bird: Vector2 in [Vector2(7, 66), Vector2(41, 66), Vector2(8, 12), Vector2(40, 12)]:
		var e := p - bird
		if absf(absf(e.x) * 0.7 - e.y) < 0.9 and absf(e.x) < 5.0:
			return 2
	return 0
