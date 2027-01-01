extends Control
## The lane as drawn: the notes coming in from the right to the line where
## they are played, the runner on the line, the count-in and the judgements.
## Drawn from the same song time the judge uses, so what is seen on the line
## is what is judged.

var game: Node                  # lane.gd
var popups: Array = []          # {text, colour, left}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	for p in popups.duplicate():
		p.left -= delta
		if p.left <= 0.0:
			popups.erase(p)
	queue_redraw()


func say(text: String, colour: Color) -> void:
	popups = [{"text": text, "colour": colour, "left": 0.6}]


func floor_y() -> float:
	return size.y * 0.74


func target_x() -> float:
	return clampf(size.x * 0.16, 50.0, 260.0)


## How many dp a beat is on screen: about four beats can be seen coming.
func beat_px() -> float:
	return clampf((size.x - target_x()) / 4.2, 56.0, 240.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var fy := floor_y()
	var tx := target_x()
	var reduced: bool = game.reduced
	var accent: Color = game.accent()
	draw_rect(Rect2(0, 0, w, h), Jewel.INK)
	if game.chart.is_empty():
		return
	var now: float = game.song_time()
	var beat_len: float = game.beat_len()
	var pulse := 0.0 if reduced or now < 0.0 else exp(-fposmod(now, beat_len) * 8.0)
	# Back wall: a soft band of the lane's colour, brighter on the beat.
	draw_rect(Rect2(0, fy - h * 0.55, w, h * 0.55), Color(accent, 0.06 + 0.06 * pulse))
	draw_rect(Rect2(0, fy, w, h - fy), Color(Jewel.AMETHYST, 0.22 + 0.1 * pulse))
	draw_line(Vector2(0, fy), Vector2(w, fy), Color(accent, 0.8), 3.0)
	# Beat marks on the floor, moving with the song.
	var px := beat_px()
	var first := int(floor(now / beat_len)) - 2
	for b in range(first, first + int(w / px) + 4):
		var x := tx + (b * beat_len - now) / beat_len * px
		draw_line(Vector2(x, fy + 2), Vector2(x, fy + 16), Color(Jewel.PEARL, 0.3 if b % 4 == 0 else 0.14), 2.0)
	# The line where notes are played.
	draw_line(Vector2(tx, fy - h * 0.55), Vector2(tx, fy + 10), Color(Jewel.CITRINE, 0.55), 2.0)
	# Notes, from the far ones in.
	var font := ThemeDB.fallback_font
	var notes: Array = game.judge.notes
	for i in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[i]
		var x := tx + (float(n.t) - now) / beat_len * px
		if x < -60.0 or x > w + 60.0:
			continue
		var done: bool = n.result != ""
		if done and n.result != "miss" and x < tx - 4.0:
			continue          # played: it has gone
		var faded := 0.35 if n.result == "miss" else 1.0
		if n.kind == "h":
			_block(Vector2(x, fy), faded, n.result == "miss")
		else:
			_bar(Vector2(x, fy), faded, n.result == "miss")
		# Assist: a ring that closes on the line as the note arrives.
		if game.assist and not done and x > tx:
			var lead_in: float = (float(n.t) - now) / beat_len
			if lead_in < 1.5:
				var y := fy - 18.0 if n.kind == "h" else fy - 95.0
				draw_arc(Vector2(tx, y), 18.0 + lead_in * 30.0, 0.0, TAU, 28, Color(Jewel.CITRINE, 0.8 - lead_in * 0.4), 2.0)
	_runner(Vector2(tx, fy), now)
	if game.phase == "calibrate" and now >= 0.0:
		var flash := exp(-fposmod(now, beat_len) * 10.0)
		draw_circle(Vector2(w * 0.6, h * 0.4), 30.0 + 20.0 * flash, Color(Jewel.CITRINE, 0.3 + 0.6 * flash))
	# The count-in.
	if now < 0.0 and game.phase == "play":
		var left := int(ceil(-now / beat_len))
		var words := "Ready" if left >= 4 else str(left)
		draw_string(font, Vector2(0, h * 0.42), words, HORIZONTAL_ALIGNMENT_CENTER, w, 48, Jewel.CITRINE)
	for p: Dictionary in popups:
		var rise := 0.0 if reduced else (0.6 - float(p.left)) * 30.0
		draw_string(font, Vector2(tx - 120, fy - h * 0.5 - rise), p.text, HORIZONTAL_ALIGNMENT_CENTER, 240, 22, Color(p.colour, clampf(float(p.left) * 3.0, 0.0, 1.0)))
	# Practice loop marks.
	if game.practice:
		for edge in [game.loop_from, game.loop_to]:
			var x: float = tx + (float(edge) - now) / beat_len * px
			if x > -10.0 and x < w + 10.0:
				draw_dashed_line(Vector2(x, fy - h * 0.6), Vector2(x, fy + 16), Color(Jewel.AQUA, 0.6), 2.0, 6.0)


## A block on the floor: hop over it. Square, standing, with an up arrow.
func _block(at: Vector2, alpha: float, missed: bool) -> void:
	# Blocks take the lane's colour, unless it is close to the bars' aqua:
	# the two kinds must never look alike.
	var own: Color = game.accent()
	if Vector3(own.r - Jewel.AQUA.r, own.g - Jewel.AQUA.g, own.b - Jewel.AQUA.b).length() < 0.35:
		own = Jewel.AMETHYST.lightened(0.15)
	var colour: Color = (Jewel.RUBY if missed else own) * Color(1, 1, 1, alpha)
	# Never wider than the gap between two notes half a beat apart.
	var half := minf(20.0, beat_px() * 0.22)
	var r := Rect2(at + Vector2(-half, -38), Vector2(half * 2.0, 38))
	draw_rect(r, colour)
	draw_rect(r, Color(Jewel.PEARL, 0.6 * alpha), false, 2.0)
	var c := r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-9, 5), c + Vector2(0, -6), c + Vector2(9, 5)]), Color(Jewel.PEARL, alpha), 3.0)


## A bar hanging from above: duck under it. Wide, hanging, with a down arrow.
func _bar(at: Vector2, alpha: float, missed: bool) -> void:
	var colour: Color = (Jewel.RUBY if missed else Jewel.AQUA) * Color(1, 1, 1, alpha)
	var top := at.y - size.y * 0.55
	draw_line(Vector2(at.x, top), Vector2(at.x, at.y - 120), Color(Jewel.PEARL, 0.35 * alpha), 2.0)
	var half := minf(30.0, beat_px() * 0.22)
	var r := Rect2(at + Vector2(-half, -120), Vector2(half * 2.0, 50))
	draw_rect(r, colour)
	draw_rect(r, Color(Jewel.PEARL, 0.6 * alpha), false, 2.0)
	var c := r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(-9, -5), c + Vector2(0, 6), c + Vector2(9, -5)]), Color(Jewel.INK, alpha), 3.0)


func _runner(at: Vector2, now: float) -> void:
	var tall := 52.0
	var lift := 0.0
	var hop_for := minf(0.34, game.beat_len() * 0.7)
	var since_hop: float = now - float(game.hop_at)
	var since_duck: float = now - float(game.duck_at)
	if since_hop >= 0.0 and since_hop < hop_for:
		lift = sin(since_hop / hop_for * PI) * 64.0
	elif since_duck >= 0.0 and since_duck < hop_for:
		tall = 26.0
	var feet := at - Vector2(0, lift)
	var body := Rect2(feet + Vector2(-16, -tall), Vector2(32, tall))
	draw_rect(body, Jewel.CITRINE)
	draw_rect(Rect2(feet + Vector2(-16, -tall), Vector2(32, 8)), Jewel.CITRINE.lightened(0.3))
	draw_circle(feet + Vector2(7, -tall + 16), 4.0, Jewel.INK)
	if lift > 0.0:
		draw_circle(at, 10.0 - lift / 10.0, Color(Jewel.INK, 0.5))
