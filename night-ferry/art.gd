extends Control
## The picture behind the words: sky, sea and far shore, the boat around you,
## the weather and the light, and the people of the scene. Everything is drawn
## from shapes in the Jewel colours, inside `frame`, so the words never cover
## a face.

const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")
const SAPPHIRE := Color("2f6bea")
const RUBY := Color("e3386b")
const AQUA := Color("2ee6c5")
const EMERALD := Color("12a87e")

## The part of the screen the picture may use for people and things.
var frame := Rect2()
var place: Dictionary = {}
var place_name := ""
var people: Array = []        # [{name, colour, side, look, small}]
var speaker := ""
var props: Array = []
## Screen units in a dp, so marks keep their size on a phone.
var u := 1.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_scene(where: String, facts: Dictionary, who_list: Array, speaking: String, things: Array) -> void:
	place_name = where
	place = facts
	people = who_list
	speaker = speaking
	props = things
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if is_visible_in_tree():
		queue_redraw()


func _c(key: String, fallback: Color) -> Color:
	return Color(str(place[key])) if place.has(key) else fallback


func _draw() -> void:
	var f := frame if frame.size.x > 0.0 else Rect2(Vector2.ZERO, size)
	var kind := str(place.get("kind", "deck"))
	var sky := _c("sky", Color("211b33"))
	var horizon := _c("horizon", sky.lightened(0.18))
	var sea := _c("ground", Color("24448f"))
	# Sky: a band of colour down to the horizon, under everything.
	var sea_y := f.position.y + f.size.y * float(place.get("sea_at", 0.58))
	_gradient(Rect2(0, 0, size.x, sea_y), sky, horizon)
	var light := str(place.get("light", "night"))
	# No stars through fog, snow cloud or rain.
	if light == "night" and str(place.get("weather", "")) in ["", "fog_lift"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(place_name)
		for i in 40:
			var p := Vector2(rng.randf() * size.x, rng.randf() * sea_y * 0.85)
			var twinkle := 0.35 + 0.35 * sin(_time * 1.3 + i)
			draw_circle(p, (1.0 + rng.randf() * 1.2) * u, Color(PEARL, twinkle))
	if place.get("moon", light == "night"):
		var m := Vector2(size.x * 0.8, f.position.y + f.size.y * 0.16)
		draw_circle(m, f.size.y * 0.11, Color(PEARL, 0.08))
		draw_circle(m, f.size.y * 0.065, Color("f3ead7"))
	if light == "dawn" or light == "spring":
		var sun := Vector2(size.x * 0.3, sea_y)
		draw_circle(sun, f.size.y * 0.16, Color(CITRINE, 0.18))
		draw_circle(sun, f.size.y * 0.09, Color(CITRINE, 0.85))
	# The sea, moving, and the far shore with its few lamps.
	draw_rect(Rect2(0, sea_y, size.x, size.y - sea_y), sea)
	for row in 6:
		var y := sea_y + 8.0 + row * (size.y - sea_y) / 6.0
		var points := PackedVector2Array()
		for i in 25:
			var x := i * size.x / 24.0
			points.append(Vector2(x, y + sin(x * 0.02 + _time * (0.8 + row * 0.15) + row) * (2.0 + row)))
		draw_polyline(points, Color(PEARL, 0.07 + row * 0.015), 1.5 * u)
	if place.get("shore", true):
		var shore := PackedVector2Array([Vector2(0, sea_y)])
		for i in 13:
			var x := i * size.x / 12.0
			shore.append(Vector2(x, sea_y - f.size.y * (0.02 + 0.03 * abs(sin(i * 1.7)))))
		shore.append(Vector2(size.x, sea_y))
		draw_colored_polygon(shore, sky.darkened(0.45))
		for i in 7:
			var x := size.x * (0.12 + i * 0.12)
			var glow := 0.6 + 0.4 * sin(_time * 0.7 + i * 2.1)
			draw_circle(Vector2(x, sea_y - f.size.y * 0.025), 2.0 * u, Color(CITRINE, glow))
	match kind:
		"deck":
			_deck(f, sea_y)
		"quay":
			_quay(f, sea_y)
		"saloon":
			_room(f, Color("3b2a4f"), Color("5a3d2b"))
			_window_row(f, sea, sky)
			_urn(f)
		"wheelhouse":
			_room(f, Color("2a2a44"), Color("4a3a2a"))
			_window_row(f, sea, sky)
			_wheel(f)
			_bracket(f, place.get("clock", false))
		"engine":
			_engine(f)
		"workshop":
			_room(f, Color(str(place.get("wall", "3a2b3f"))), Color(str(place.get("floor", "4d3424"))))
			_shelves(f)
	_weather(f, str(place.get("weather", "")))
	_people(f)
	if float(place.get("dim", 0.0)) > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, float(place.dim)))


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _deck(f: Rect2, sea_y: float) -> void:
	# The rail across the front, the deck under it, and the wheelhouse behind.
	var deck_y := f.end.y - f.size.y * 0.12
	draw_rect(Rect2(0, deck_y, size.x, size.y - deck_y), Color("3a2a2a"))
	for i in 12:
		draw_line(Vector2(i * size.x / 11.0, deck_y), Vector2(i * size.x / 11.0 - 40.0, size.y), Color(INK, 0.35), 2.0)
	var house := Rect2(size.x * 0.04, sea_y - f.size.y * 0.32, size.x * 0.18, f.size.y * 0.32 + (deck_y - sea_y))
	draw_rect(house, Color("24448f").darkened(0.35))
	draw_rect(Rect2(house.position + Vector2(house.size.x * 0.12, house.size.y * 0.1), Vector2(house.size.x * 0.76, house.size.y * 0.22)), Color(CITRINE, 0.55))
	var rail_y := deck_y - f.size.y * 0.2
	draw_line(Vector2(0, rail_y), Vector2(size.x, rail_y), PEARL.darkened(0.25), maxf(3.0, f.size.y * 0.012))
	draw_line(Vector2(0, rail_y + f.size.y * 0.09), Vector2(size.x, rail_y + f.size.y * 0.09), PEARL.darkened(0.45), 2.0)
	for i in 9:
		var x := i * size.x / 8.0
		draw_line(Vector2(x, rail_y), Vector2(x, deck_y), PEARL.darkened(0.4), 3.0)
	if "cups" in props:
		for i in 2:
			var c := Vector2(size.x * (0.58 + i * 0.05), rail_y)
			var w := f.size.y * 0.03
			draw_rect(Rect2(c.x - w / 2.0, c.y - w * 1.2, w, w * 1.2), PEARL)
			draw_arc(Vector2(c.x + w * 0.55, c.y - w * 0.6), w * 0.3, -PI / 2.0, PI / 2.0, 8, PEARL, 2.0)
			for k in 3:
				var steam := Vector2(c.x + sin(_time * 2.0 + k + i) * 3.0, c.y - w * 1.5 - k * w * 0.5)
				draw_circle(steam, 2.0, Color(PEARL, 0.25 - k * 0.07))


func _quay(f: Rect2, sea_y: float) -> void:
	var quay_y := f.end.y - f.size.y * 0.14
	draw_rect(Rect2(0, quay_y, size.x, size.y - quay_y), Color("3f3a4a"))
	for i in 10:
		draw_line(Vector2(i * size.x / 9.0, quay_y), Vector2(i * size.x / 9.0, size.y), Color(INK, 0.3), 2.0)
	# The Nightjar alongside: blue hull, a row of lit portholes, her name.
	var hull := Rect2(size.x * 0.46, sea_y - f.size.y * 0.1, size.x * 0.62, f.size.y * 0.22)
	draw_rect(hull, Color("2f6bea").darkened(0.3))
	draw_rect(Rect2(hull.position.x, hull.position.y - f.size.y * 0.14, hull.size.x * 0.4, f.size.y * 0.14), Color("2f6bea").darkened(0.5))
	for i in 6:
		draw_circle(Vector2(hull.position.x + hull.size.x * (0.1 + i * 0.15), hull.position.y + hull.size.y * 0.35), f.size.y * 0.018, Color(CITRINE, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(hull.position.x + hull.size.x * 0.08, hull.end.y - f.size.y * 0.03), "NIGHTJAR", HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(12.0, f.size.y * 0.05)), Color(PEARL, 0.7))
	# A lamp post and its pool of light.
	var lamp := Vector2(size.x * 0.2, quay_y - f.size.y * 0.42)
	draw_circle(Vector2(lamp.x, quay_y), f.size.y * 0.22, Color(CITRINE, 0.08))
	draw_line(lamp, Vector2(lamp.x, quay_y), INK.lightened(0.15), 4.0)
	draw_circle(lamp, f.size.y * 0.03, Color(CITRINE, 0.9))
	draw_circle(lamp, f.size.y * 0.08, Color(CITRINE, 0.12))
	for i in 2:
		var b := Vector2(size.x * (0.36 + i * 0.5), quay_y)
		draw_rect(Rect2(b.x - 8, b.y - 18, 16, 18), INK.lightened(0.1))


func _room(f: Rect2, wall: Color, floor_colour: Color) -> void:
	var floor_y := f.end.y - f.size.y * 0.12
	draw_rect(Rect2(0, 0, size.x, floor_y), wall)
	for i in 8:
		draw_line(Vector2(i * size.x / 7.0, 0), Vector2(i * size.x / 7.0, floor_y), Color(INK, 0.25), 3.0)
	draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), floor_colour)
	draw_rect(Rect2(0, floor_y - 6, size.x, 6), Color(CITRINE, 0.35))


func _window_row(f: Rect2, sea: Color, sky: Color) -> void:
	for i in 3:
		var w := Rect2(size.x * (0.12 + i * 0.28), f.position.y + f.size.y * 0.12, size.x * 0.2, f.size.y * 0.32)
		_gradient(Rect2(w.position, Vector2(w.size.x, w.size.y * 0.6)), sky, sky.lightened(0.15))
		draw_rect(Rect2(w.position.x, w.position.y + w.size.y * 0.6, w.size.x, w.size.y * 0.4), sea)
		draw_rect(w, PEARL.darkened(0.35), false, 4.0)
		var streak := fposmod(_time * 30.0 + i * 50.0, w.size.x)
		draw_line(Vector2(w.position.x + streak, w.position.y + w.size.y * 0.7), Vector2(w.position.x + streak + 12, w.position.y + w.size.y * 0.7), Color(PEARL, 0.3), 2.0)


func _urn(f: Rect2) -> void:
	var base := Vector2(size.x * 0.88, f.end.y - f.size.y * 0.12)
	var h := f.size.y * 0.16
	draw_rect(Rect2(base.x - h * 0.3, base.y - h, h * 0.6, h), Color("8a8a9a"))
	draw_rect(Rect2(base.x - h * 0.34, base.y - h - 6, h * 0.68, 6), CITRINE)
	for k in 3:
		draw_circle(Vector2(base.x + sin(_time * 1.5 + k) * 4.0, base.y - h - 12 - k * 10), 3.0, Color(PEARL, 0.2))


func _wheel(f: Rect2) -> void:
	var c := Vector2(f.position.x + f.size.x * 0.5, f.end.y - f.size.y * 0.2)
	var r := f.size.y * 0.13
	draw_arc(c, r, 0, TAU, 32, Color("8a5a2b"), maxf(4.0, r * 0.12))
	for i in 8:
		var a := i * TAU / 8.0 + sin(_time * 0.3) * 0.1
		draw_line(c, c + Vector2(cos(a), sin(a)) * r * 1.25, Color("8a5a2b"), 4.0)
	draw_circle(c, r * 0.15, CITRINE)


func _bracket(f: Rect2, with_clock: bool) -> void:
	var at := Vector2(f.position.x + f.size.x * 0.82, f.position.y + f.size.y * 0.5)
	var s := f.size.y * 0.14
	if not with_clock:
		draw_rect(Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)), Color(PEARL, 0.12))
		for p in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			draw_circle(at + p * s * 0.38, 2.5, INK)
		draw_rect(Rect2(at.x - s * 0.6, at.y + s * 0.5, s * 1.2, 6), CITRINE.darkened(0.2))
	else:
		_clock_face(at, s * 0.55)
		draw_rect(Rect2(at.x - s * 0.6, at.y + s * 0.5, s * 1.2, 6), CITRINE.darkened(0.2))


func _clock_face(at: Vector2, r: float) -> void:
	draw_circle(at, r * 1.12, CITRINE.darkened(0.15))
	draw_circle(at, r, Color("f3ead7"))
	for i in 12:
		var a := i * TAU / 12.0
		draw_line(at + Vector2(cos(a), sin(a)) * r * 0.82, at + Vector2(cos(a), sin(a)) * r * 0.95, INK, 2.0)
	# Ten past one, and the second hand going round.
	var hour_a := (1.0 + 10.0 / 60.0) / 12.0 * TAU - PI / 2.0
	var min_a := 10.0 / 60.0 * TAU - PI / 2.0
	draw_line(at, at + Vector2(cos(hour_a), sin(hour_a)) * r * 0.5, INK, 3.0)
	draw_line(at, at + Vector2(cos(min_a), sin(min_a)) * r * 0.75, INK, 2.0)
	var sec_a := fmod(_time, 60.0) / 60.0 * TAU - PI / 2.0
	draw_line(at, at + Vector2(cos(sec_a), sin(sec_a)) * r * 0.8, RUBY, 1.5)


func _engine(f: Rect2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1c1a26"))
	for i in 5:
		var y := f.position.y + f.size.y * (0.15 + i * 0.14)
		draw_line(Vector2(0, y), Vector2(size.x, y + sin(i) * 20.0), Color("5a5a6a"), maxf(6.0, f.size.y * 0.03))
	var torch := Vector2(size.x * 0.3, f.position.y + f.size.y * 0.3)
	draw_colored_polygon(PackedVector2Array([torch, Vector2(size.x * 0.75, f.end.y), Vector2(size.x * 0.45, f.end.y)]), Color(CITRINE, 0.16 + 0.04 * sin(_time * 7.0)))
	draw_rect(Rect2(size.x * 0.5, f.end.y - f.size.y * 0.3, size.x * 0.3, f.size.y * 0.3), Color("3a3a4a"))


func _shelves(f: Rect2) -> void:
	for row in 3:
		var y := f.position.y + f.size.y * (0.22 + row * 0.2)
		draw_rect(Rect2(size.x * 0.05, y, size.x * 0.9, 6), Color("8a5a2b"))
		for i in 7:
			var c := Vector2(size.x * (0.1 + i * 0.13), y - f.size.y * 0.05)
			draw_circle(c, f.size.y * 0.04, Color("f3ead7").darkened(0.1 + 0.05 * i))
			var a := _time * (0.3 + i * 0.1) + row
			draw_line(c, c + Vector2(cos(a), sin(a)) * f.size.y * 0.03, INK, 1.5)
	draw_circle(Vector2(size.x * 0.5, f.position.y + f.size.y * 0.05), f.size.y * 0.2, Color(CITRINE, 0.08))


func _weather(f: Rect2, weather: String) -> void:
	match weather:
		"snow":
			for i in 70:
				var x := fposmod(i * 97.0 + sin(_time + i) * 20.0, size.x)
				var y := fposmod(i * 53.0 + _time * (30.0 + i % 5 * 8.0) * u, size.y)
				draw_circle(Vector2(x, y), (1.5 + i % 3) * u, Color(PEARL, 0.75))
		"rain":
			for i in 90:
				var x := fposmod(i * 71.0 - _time * 260.0 * u, size.x + 80.0) - 40.0
				var y := fposmod(i * 37.0 + _time * 700.0 * u, size.y)
				draw_line(Vector2(x, y), Vector2(x - 8.0 * u, y + 14.0 * u), Color(PEARL, 0.3), 1.2 * u)
		"fog", "fog_lift":
			var thick := 0.55 if weather == "fog" else 0.25
			for i in 5:
				var y := f.position.y + f.size.y * (0.2 + i * 0.16) + sin(_time * 0.4 + i) * 10.0
				draw_rect(Rect2(0, y, size.x, f.size.y * 0.22), Color(Color("b9b3cc"), thick * 0.35))
			draw_rect(Rect2(Vector2.ZERO, size), Color(Color("8e88a3"), thick * 0.45))


## People: spread across the picture, those who stand on the left first,
## the one speaking lit and the rest in shadow.
func _people(f: Rect2) -> void:
	var order := []
	for p in people:
		if str(p.get("side", "left")) != "right":
			order.append(p)
	for p in people:
		if str(p.get("side", "left")) == "right":
			order.append(p)
	var n := order.size()
	for i in n:
		var x := f.position.x + f.size.x * (i + 0.5) / float(n)
		if n == 1:
			x = f.position.x + f.size.x * (0.3 if str(order[0].get("side", "left")) != "right" else 0.7)
		var facing := 1.0 if x < f.get_center().x else -1.0
		# Narrow pictures with many people: everyone a little smaller.
		var room := f.size.x / float(maxi(n, 1)) / (f.size.y * 0.5)
		var tall := f.size.y * clampf(room, 0.6, 1.0)
		var half := tall * 0.78 * 0.3
		x = clampf(x, f.position.x + half, f.end.x - half)
		_person(order[i], Vector2(x, f.end.y - f.size.y * 0.04), tall, facing)


func _person(p: Dictionary, feet: Vector2, tall: float, facing: float) -> void:
	var lit: bool = speaker == "" or str(p.name) == speaker
	var colour := Color(str(p.get("colour", "f0ecfa")))
	if not lit:
		colour = colour.darkened(0.55)
	var scale := 0.62 if p.get("small", false) else 0.78
	var h := tall * scale
	var breathe := sin(_time * 1.6 + feet.x) * h * 0.006
	var head := Vector2(feet.x, feet.y - h * 0.82 + breathe)
	var r := h * 0.1
	var look := str(p.get("look", ""))
	if lit and speaker != "":
		draw_circle(head + Vector2(0, h * 0.3), h * 0.4, Color(colour, 0.08))
	var shoulders := head.y + r * 1.4
	var body := PackedVector2Array([Vector2(feet.x - h * 0.2, feet.y), Vector2(feet.x - h * 0.13, shoulders), Vector2(feet.x + h * 0.13, shoulders), Vector2(feet.x + h * 0.2, feet.y)])
	if look == "stick":
		body = PackedVector2Array([Vector2(feet.x - h * 0.2, feet.y), Vector2(feet.x - h * 0.1 + facing * h * 0.04, shoulders), Vector2(feet.x + h * 0.14 + facing * h * 0.04, shoulders + r * 0.3), Vector2(feet.x + h * 0.2, feet.y)])
	if look == "pack":
		draw_rect(Rect2(feet.x - facing * h * 0.2 - h * 0.12, shoulders, h * 0.24, h * 0.34), colour.darkened(0.35))
	draw_colored_polygon(body, colour)
	draw_circle(head, r, colour.lightened(0.15) if lit else colour)
	match look:
		"cap":
			draw_rect(Rect2(head.x - r * 1.05, head.y - r * 1.05, r * 2.1, r * 0.7), INK.lightened(0.15))
			draw_rect(Rect2(head.x + facing * r * 0.2 - r * 0.2, head.y - r * 0.45, r * 1.4 * facing, r * 0.22), INK.lightened(0.15))
		"hair":
			# Dark hair to the shoulders, a face in front of it.
			var hair := Color("2a1a2a") if lit else Color("151015")
			draw_circle(head + Vector2(0, -r * 0.1), r * 1.12, hair)
			draw_rect(Rect2(head.x - r * 1.12, head.y - r * 0.1, r * 2.24, r * 1.7), hair)
			draw_circle(head + Vector2(facing * r * 0.12, r * 0.2), r * 0.82, colour.lightened(0.35) if lit else colour)
		"scarf":
			draw_rect(Rect2(head.x - r * 1.1, shoulders - r * 0.3, r * 2.2, r * 0.6), AQUA if lit else AQUA.darkened(0.55))
		"stick":
			draw_line(Vector2(feet.x + facing * h * 0.3, feet.y), Vector2(feet.x + facing * h * 0.24, shoulders + h * 0.15), Color("8a5a2b"), 4.0)
			for k in 3:
				draw_arc(head + Vector2(0, r * 0.2), r * (0.5 + k * 0.08), 0.2, PI - 0.2, 8, Color(PEARL, 0.5), 1.0)
	# Eyes, looking the way they face.
	if lit or speaker == "":
		for side in [-1.0, 1.0]:
			draw_circle(head + Vector2(side * r * 0.32 + facing * r * 0.18, r * 0.15), maxf(1.5, r * 0.09), INK)
	# What they carry.
	if str(p.name) == "Ines":
		var arms := Vector2(feet.x, shoulders + h * 0.22)
		if "case" in props:
			var w := h * 0.3
			draw_rect(Rect2(arms.x - w / 2.0, arms.y - w * 0.35, w, w * 0.7), Color("6b3f22") if lit else Color("3a2414"))
			draw_rect(Rect2(arms.x - w * 0.06, arms.y - w * 0.1, w * 0.12, w * 0.18), CITRINE)
		elif "clock" in props:
			_clock_face(arms, h * 0.11)
	if str(p.name) == "Kaur" and "trays" in props:
		for k in 3:
			draw_rect(Rect2(feet.x - h * 0.25 - facing * h * 0.2, feet.y - h * (0.35 + k * 0.08), h * 0.4, h * 0.05), Color("d9a066") if lit else Color("6b5033"))
