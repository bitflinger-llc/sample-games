extends Control
## The lake as it is seen: sky, banks, water, fish, boats, lamps. It only looks
## at an outing and draws it. One scale fits every screen; an upright phone
## shows a narrower, deeper stretch, and the view follows the boat.

const Species := preload("species.gd")
const WATER := preload("water.gdshader")
const DARK := preload("dark.gdshader")

var species := Species.new()
var sim: Object                # the outing, the quick outing, or an idle lake
var tint := {}                 # the `colours` rule
var place := {}                # the water being fished, from the `waters` rule
var u := 1.0                   # canvas pixels to a unit
var px := 1.0                  # canvas pixels to a design pixel
var top_y := 200.0             # the surface
var foot_y := 700.0            # the bed
var cam := 640.0
var motion := 1.0              # less with reduced motion
var clock := 0.0
var hush := false              # behind a menu: no hook, no marks
var finger_line := -1.0        # the depth under the finger
var keep_clear: Array = []      # screen rects the HUD covers: gauges move out from under them

var _back: Control
var _sea: ColorRect
var _life: Control
var _night: ColorRect
var _over: Control
var _drops: Array[Dictionary] = []
var _shown_hour := -1.0
var _seen_top := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_back = _canvas(_draw_back)
	_sea = _cover(WATER)
	_life = _brush(draw_life)
	_night = _cover(DARK)
	_over = _brush(_draw_over)
	resized.connect(refresh)


func _canvas(paint: Callable) -> Control:
	var made := Control.new()
	made.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	made.mouse_filter = MOUSE_FILTER_IGNORE
	made.draw.connect(paint)
	add_child(made)
	return made


func _cover(shader: Shader) -> ColorRect:
	var made := ColorRect.new()
	made.material = ShaderMaterial.new()
	made.material.shader = shader
	made.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(made)
	return made


## What twists draw on: a canvas with this lake's helpers.
func _brush(paint: Callable) -> Control:
	var made := Brush.new()
	made.lake = self
	made.paint = paint
	made.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	made.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(made)
	return made


## Fits the lake to the screen. `design` is canvas pixels to a design pixel.
func fit(design: float, surface: float, bed: float) -> void:
	px = design
	top_y = surface
	foot_y = bed
	u = px * (0.7 if size.y > size.x else 0.74)
	if size.y <= size.x and size.y / px > 470.0:
		u = px * 0.92
	if sim != null:
		sim.deep = (foot_y - top_y) / u
	refresh()


func refresh() -> void:
	if _sea == null:
		return
	_sea.position = Vector2(0, top_y)
	_sea.size = Vector2(size.x, maxf(size.y - top_y, 1.0))
	_night.position = _sea.position - Vector2(0, 90.0 * u)
	_night.size = _sea.size + Vector2(0, 90.0 * u)
	_back.queue_redraw()


func left_edge() -> float:
	return cam - size.x * 0.5 / u


func right_edge() -> float:
	return cam + size.x * 0.5 / u


func pos(x: float, depth: float) -> Vector2:
	return Vector2((x - cam) * u + size.x * 0.5, top_y + depth * (foot_y - top_y))


func unpos(at: Vector2) -> Vector2:
	return Vector2((at.x - size.x * 0.5) / u + cam, (at.y - top_y) / maxf(foot_y - top_y, 1.0))


func look_at_boat(at_once := false, delta := 0.0) -> void:
	if sim == null:
		return
	var half := size.x * 0.5 / u
	var goal: float = sim.boat_x + sim.flow * 0.35 + (sim.hook_x() - sim.boat_x - sim.flow * sim.d * sim.d) * 0.5
	if half * 2.0 >= sim.width:
		goal = sim.width * 0.5
	else:
		goal = clampf(goal, half - 20.0, sim.width - half + 20.0)
	cam = goal if at_once else lerpf(cam, goal, 1.0 - exp(-4.0 * delta))


func set_place(about: Dictionary) -> void:
	place = about
	_shown_hour = -1.0
	refresh()


func tick(delta: float) -> void:
	clock += delta
	for i in range(_drops.size() - 1, -1, -1):
		var drop := _drops[i]
		drop.t -= delta
		drop.at += drop.go * delta
		drop.go.y += 420.0 * delta
		if drop.t <= 0.0:
			_drops.remove_at(i)


## Water thrown up at `x`, where something broke the surface.
func splash(x: float, amount := 10) -> void:
	for i in int(amount * lerpf(0.4, 1.0, motion)):
		if _drops.size() < 60:
			_drops.append({"at": Vector2(x + randf_range(-14, 14), 0.0), "go": Vector2(randf_range(-90, 90), randf_range(-210, -80)), "t": randf_range(0.35, 0.75)})


func paint() -> void:
	if sim == null:
		return
	var hour: float = sim.get("hour") if sim.get("hour") != null else lerpf(8.0, 18.1, clampf(1.0 - sim.left / maxf(sim.length, 1.0), 0.0, 1.0))
	if absf(hour - _shown_hour) > 0.02:
		_shown_hour = hour
		Jewel.set_backdrop_hour(fposmod(hour, 24.0))
		var day := Jewel.daylight(fposmod(hour, 24.0))
		var water := Color(str(place.get("water", ""))) if place.has("water") else Color(tint.water)
		var deep := Color(str(place.get("deep", ""))) if place.has("deep") else Color(tint.deep).lerp(tint.water, 0.3)
		water = water.lerp(tint.water, 0.25)
		deep = deep.lerp(tint.deep, 0.2)
		var dusk := 1.0 - absf(day - 0.45) * 2.2
		water = water.darkened((1.0 - day) * 0.45).lerp(Color("c9558f"), clampf(dusk, 0.0, 1.0) * 0.22)
		if float(sim.plan.get("dark", 0.0)) > 0.0 and not hush:
			# The dark is laid over this, so what the lamps reach is clear.
			water = water.lerp(Color("3f7fd0"), 0.5)
			deep = deep.lerp(Color("2c5fae"), 0.6)
		if sim.plan.get("silhouettes", false) and not hush:
			# Shapes need something bright behind them.
			water = water.lerp(Color("d98adf"), 0.45)
			deep = deep.lerp(Color("9a5fc4"), 0.55)
		_sea.material.set_shader_parameter("top", water)
		_sea.material.set_shader_parameter("deep", deep.darkened((1.0 - day) * 0.35))
		_sea.material.set_shader_parameter("light", lerpf(0.25, 1.0, day))
		_back.queue_redraw()
	if absf(cam * u - _seen_top.x) > 0.4:
		_seen_top.x = cam * u
		_back.queue_redraw()
	_sea.material.set_shader_parameter("clock", clock)
	_sea.material.set_shader_parameter("motion", motion)
	_sea.material.set_shader_parameter("current", sim.flow * 0.55)
	_sea.material.set_shader_parameter("span", _sea.size / u)
	_sea.material.set_shader_parameter("from", left_edge())
	var dark := float(sim.plan.get("dark", 0.0)) if not hush else 0.0
	_night.visible = dark > 0.0
	if dark > 0.0:
		var lamps := []
		for twist in sim.twists:
			lamps.append_array(twist.lights(sim))
		var sent := PackedVector4Array()
		for i in 4:
			if i < lamps.size():
				var at := pos(lamps[i][0], lamps[i][1]) - _night.position
				sent.append(Vector4(at.x, at.y, float(lamps[i][2]) * u, 1.0))
			else:
				sent.append(Vector4.ZERO)
		_night.material.set_shader_parameter("lamps", sent)
		_night.material.set_shader_parameter("area", _night.size)
		_night.material.set_shader_parameter("shade", Color(0.03, 0.03, 0.1, dark))
	_life.queue_redraw()
	_over.queue_redraw()


# -------------------------------------------------------------- behind it all

func _draw_back() -> void:
	if sim == null:
		return
	var hour := _shown_hour if _shown_hour >= 0.0 else 12.0
	var day := Jewel.daylight(fposmod(hour, 24.0))
	# The colour of the sky from the rules, laid thinly over the shared one.
	_back.draw_rect(Rect2(0, 0, size.x, top_y), Color(tint.sky, 0.22))
	# Then the hour's own light, strongest at the water: peach early, clear at
	# noon, rose and red towards evening, nothing at night.
	var part_of_day := fposmod(hour, 24.0)
	var early := clampf(1.0 - absf(part_of_day - 7.0) / 3.0, 0.0, 1.0)
	var late := clampf(1.0 - absf(part_of_day - 17.7) / 2.4, 0.0, 1.0)
	var glow := Color("5f8cff").lerp(Color("ff7a45"), early).lerp(Color("ff4f6a"), late)
	var most := clampf(day * 0.55 + maxf(early, late) * 0.35, 0.0, 0.75)
	_back.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, top_y), Vector2(0, top_y)]), PackedColorArray([Color(glow, 0.0), Color(glow, 0.0), Color(glow, most), Color(glow, most)]))
	# Sun or moon, sinking with the light.
	var round_hour := fposmod(hour, 24.0)
	var up := clampf(sin((round_hour - 6.0) / 12.0 * PI), -0.1, 1.0)
	var disc := Vector2(size.x * clampf((round_hour - 5.0) / 14.0, 0.12, 0.88), lerpf(top_y - 8.0 * u, top_y - 150.0 * u, clampf(up, 0.0, 1.0)))
	if round_hour > 19.0 or round_hour < 5.5:
		_back.draw_circle(Vector2(size.x * 0.8, top_y - 105.0 * u), 17.0 * u, Color("dfe6ff"))
		_back.draw_circle(Vector2(size.x * 0.8 - 7.0 * u, top_y - 110.0 * u), 15.0 * u, Color("2a2150"))
	else:
		_back.draw_circle(disc, 30.0 * u, Color(1.0, 0.8, 0.5, 0.25))
		_back.draw_circle(disc, 20.0 * u, Color("ffd98a").lerp(Color("ff8a5c"), 1.0 - day))
	# Three rows of far land; the nearer the row, the more it moves with the boat.
	var far := Color(str(place.get("far", "3a2f7a")))
	for layer in 3:
		var shape := PackedVector2Array([Vector2(-10, top_y + 2.0)])
		var shift := cam * (0.12 + layer * 0.14)
		var steps := 26
		for i in steps + 1:
			var x := size.x * i / steps
			var at := x / u + shift
			var tall := 46.0 - layer * 11.0 + sin(at * 0.006 + layer * 2.0) * 20.0 + sin(at * 0.017 + layer) * 8.0
			if place.get("dress", "") == "cliffs":
				tall = tall * 1.35 + (12.0 if fposmod(at * 0.011 + layer, 1.0) > 0.5 else 0.0)
			shape.append(Vector2(x, top_y - maxf(tall, 5.0) * u))
		shape.append(Vector2(size.x + 10, top_y + 2.0))
		_back.draw_colored_polygon(shape, far.lerp(Color("6b4aa8"), 0.4 - layer * 0.16).darkened((1.0 - day) * 0.45))
	# Trees or stems on the near bank.
	var tree := far.darkened(0.35 + (1.0 - day) * 0.3)
	var gap := 74.0
	var first := floorf((left_edge() * 0.55 - 100.0) / gap)
	for i in int(size.x / u / gap) + 5:
		var number := first + i
		var x := (number * gap - left_edge() * 0.55) * u
		var random := fposmod(sin(number * 12.9) * 4375.5, 1.0)
		if place.get("dress", "") == "reeds":
			for k in 5:
				var lean := (k - 2) * 5.0 + random * 6.0
				_back.draw_line(Vector2(x + k * 7.0 * u, top_y), Vector2(x + (k * 7.0 + lean) * u, top_y - (34.0 + random * 26.0 + k % 2 * 9.0) * u), tree, 2.6 * u)
				if k % 2 == 0:
					_back.draw_line(Vector2(x + (k * 7.0 + lean * 0.8) * u, top_y - (32.0 + random * 24.0) * u), Vector2(x + (k * 7.0 + lean) * u, top_y - (44.0 + random * 26.0) * u), Color("8a4f5c"), 5.0 * u)
		elif random > 0.35:
			var tall := (30.0 + random * 26.0) * u
			_back.draw_line(Vector2(x, top_y), Vector2(x, top_y - tall), tree, 4.0 * u)
			_back.draw_colored_polygon(PackedVector2Array([Vector2(x - 17 * u, top_y - tall * 0.45), Vector2(x, top_y - tall * 1.5), Vector2(x + 17 * u, top_y - tall * 0.45)]), tree)
			_back.draw_colored_polygon(PackedVector2Array([Vector2(x - 12 * u, top_y - tall * 0.85), Vector2(x, top_y - tall * 1.75), Vector2(x + 12 * u, top_y - tall * 0.85)]), tree.lightened(0.06))


# ------------------------------------------------------------ in the water

## The canvas everything alive is drawn on. Twists call these helpers.
class Brush extends Control:
	var lake: Control
	var paint: Callable
	var u: float:
		get: return lake.u
	var tint: Dictionary:
		get: return lake.tint
	var motion: float:
		get: return lake.motion
	var species: RefCounted:
		get: return lake.species

	func pos(x: float, depth: float) -> Vector2:
		return lake.pos(x, depth)

	func left_edge() -> float:
		return maxf(lake.left_edge(), 0.0)

	func right_edge() -> float:
		return lake.right_edge()

	func dashes(from: Vector2, to: Vector2, colour: Color, wide := 2.0) -> void:
		draw_dashed_line(from, to, colour, wide * u, 9.0 * u)

	## A round badge with "!" or "?" in it, drawn as shapes.
	func mark(at: Vector2, what: String, colour: Color, big := 1.0) -> void:
		var r := 14.0 * u * big
		draw_circle(at, r + 2.0 * u, Color("17141f"))
		draw_circle(at, r, colour)
		var font := ThemeDB.fallback_font
		var tall := int(r * 1.7)
		draw_string(font, at + Vector2(-r, tall * 0.36), what, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, tall, Color("17141f"))

	## A small bar with a word over it.
	func gauge(at: Vector2, wide: float, part: float, colour: Color, word := "") -> void:
		var tall := 9.0 * u
		at = clear_of_hud(at, wide, tall, word)
		draw_rect(Rect2(at.x - wide * 0.5 - 2.0 * u, at.y - 2.0 * u, wide + 4.0 * u, tall + 4.0 * u), Color("17141f"))
		draw_rect(Rect2(at.x - wide * 0.5, at.y, wide * clampf(part, 0.0, 1.0), tall), colour)
		if word != "":
			tag(at + Vector2(0, -8.0 * u), word)

	## Where a gauge at `at` can be read: moved down, below whatever of the
	## HUD it would be under, word and all.
	func clear_of_hud(at: Vector2, wide: float, tall: float, word: String) -> Vector2:
		var above: float = (8.0 * u + 15.0 * lake.px * 1.3) if word != "" else 2.0 * u
		var back := get_global_transform().affine_inverse()
		for pass_ in 2:
			var box := Rect2(at.x - wide * 0.5 - 2.0 * u, at.y - above, wide + 4.0 * u, tall + above + 4.0 * u)
			for covered: Variant in lake.keep_clear:
				var r: Rect2 = back * (covered as Rect2)
				if r.intersects(box):
					at.y = r.end.y + above + 4.0 * lake.px
					box.position.y = at.y - above
		return at

	## Words on a dark patch, readable anywhere, `at` the middle of its foot.
	func tag(at: Vector2, text: String) -> void:
		if text == "":
			return
		var font := ThemeDB.fallback_font
		var tall := int(15.0 * lake.px)
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		var x := clampf(at.x - wide * 0.5, 8.0 * lake.px, size.x - wide - 8.0 * lake.px)
		draw_rect(Rect2(x - 6.0 * lake.px, at.y - tall * 1.15, wide + 12.0 * lake.px, tall * 1.45), Color(0.09, 0.08, 0.12, 0.85))
		draw_string(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, Color.WHITE)

	## Points to something off the side of the screen, with a word.
	func beyond(x: float, depth: float, text: String, colour: Color) -> void:
		var at: Vector2 = pos(x, depth)
		if at.x > -4.0 and at.x < size.x + 4.0:
			return
		var side := -1.0 if at.x < 0.0 else 1.0
		var px: float = lake.px
		var edge := Vector2(14.0 * px if side < 0.0 else size.x - 14.0 * px, at.y)
		draw_colored_polygon(PackedVector2Array([edge + Vector2(side * 9.0, 0) * px, edge + Vector2(-side * 5.0, -10.0) * px, edge + Vector2(-side * 5.0, 10.0) * px]), colour)
		var tall := int(15.0 * px)
		var wide := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		tag(Vector2(edge.x - side * (wide * 0.5 + 16.0 * px), at.y + 5.0 * px), text)

	func glint(at: Vector2, r: float) -> void:
		draw_arc(at, r, 0.0, TAU, 10, Color(0.85, 0.95, 1.0, 0.75), 1.6 * u)
		draw_circle(at + Vector2(-r * 0.3, -r * 0.3), r * 0.25, Color(1, 1, 1, 0.8))

	## A rowing boat with somebody in it. `way` is where the bow points.
	func boat(at: Vector2, colour: Color, way := 1.0, rock := 0.0) -> void:
		draw_set_transform(at, rock, Vector2(way * u, u))
		draw_colored_polygon(PackedVector2Array([Vector2(-62, -17), Vector2(60, -17), Vector2(74, -24), Vector2(54, 10), Vector2(-46, 10)]), colour)
		draw_colored_polygon(PackedVector2Array([Vector2(-55, -5), Vector2(64, -5), Vector2(54, 10), Vector2(-46, 10)]), colour.darkened(0.3))
		draw_line(Vector2(-64, -17), Vector2(74, -23), colour.lightened(0.4), 3.5)
		draw_line(Vector2(-58, -8), Vector2(66, -9), colour.darkened(0.45), 1.5)
		# The angler: a coat, a head, a wide hat.
		draw_colored_polygon(PackedVector2Array([Vector2(-26, -17), Vector2(-22, -42), Vector2(-8, -46), Vector2(4, -17)]), Color("4b3fa0"))
		draw_line(Vector2(-12, -38), Vector2(10, -30), Color("5d50bd"), 7.0)
		draw_circle(Vector2(-13, -52), 8.0, Color("e8b48c"))
		draw_line(Vector2(-27, -57), Vector2(2, -57), Color("2b2350"), 4.0)
		draw_rect(Rect2(-21, -67, 17, 10), Color("2b2350"))
		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		paint.call(self)


func draw_life(c: Control) -> void:
	if sim == null:
		return
	_dress(c)
	if not hush:
		for twist in sim.twists:
			twist.draw_under(c, sim)
	var flat: Variant = Color("0d0720") if sim.plan.get("silhouettes", false) else null
	var edge := 160.0
	for fish: Dictionary in sim.fishes:
		if fish.x < left_edge() - edge or fish.x > right_edge() + edge or not sim.visible(fish):
			continue
		_fish(c, fish, flat)
	if not hush:
		for twist in sim.twists:
			twist.draw_over(c, sim)
		_line(c, flat)
	# The surface, over everything that swims.
	var wave := PackedVector2Array()
	for i in 41:
		var x := size.x * i / 40.0
		wave.append(Vector2(x, top_y + sin((x / u + cam) * 0.03 + clock * 1.4 * motion) * 2.2 * u))
	c.draw_polyline(wave, Color(1, 1, 1, 0.55), 2.4 * u)
	if not hush:
		_boat(c)
	for drop in _drops:
		c.draw_circle(pos(drop.at.x, 0.0) + Vector2(0, minf(drop.at.y, 6.0) * u), 2.6 * u, Color(0.85, 0.95, 1.0, clampf(drop.t * 2.5, 0.0, 0.9)))


func _fish(c: Control, fish: Dictionary, flat: Variant) -> void:
	var at := pos(fish.x, fish.d)
	if fish.name == "boot":
		species.boot(c, at + Vector2(0, sin(fish.beat) * 3.0 * u * motion), 40.0 * u, flat if flat != null else tint.snag, sin(fish.beat * 0.5) * 0.3)
		return
	if fish.mood == "cruise":
		at.y += sin(fish.beat) * 3.0 * u * motion
	species.draw(c, fish.kind, at, fish.length * u, fish.way, fish.beat, 0.0, flat)
	if fish.mood == "look" or fish.mood == "come":
		c.mark(at + Vector2(0, -fish.length * 0.3 * u - 18.0 * u), "?", Color("ffe9a8"), 0.8)


func _dress(c: Control) -> void:
	# The bed, with a wavering edge, then what grows or lies on it.
	var bed := Color(str(place.get("bed", "4a3a5c"))).darkened(0.35)
	var ground := PackedVector2Array([Vector2(0, size.y + 4.0)])
	for i in 31:
		var x := size.x * i / 30.0
		var at := x / u + cam
		ground.append(Vector2(x, foot_y - (3.0 + sin(at * 0.013) * 5.0 + sin(at * 0.041) * 2.5) * u))
	ground.append(Vector2(size.x, size.y + 4.0))
	if ground[1].y < size.y:
		c.draw_colored_polygon(ground, bed)
		c.draw_polyline(ground.slice(1, 32), bed.lightened(0.3), 2.0 * u)
	var dress: String = place.get("dress", "lilies")
	var first := floorf((left_edge() - 80.0) / 64.0)
	for i in int(size.x / u / 64.0) + 4:
		var n := first + i
		var random := fposmod(sin(n * 78.2) * 4375.5, 1.0)
		var x := n * 64.0 + random * 40.0
		if x < 0.0 or x > sim.width:
			continue
		var foot := pos(x, 0.995)
		if random > 0.5 and dress != "stones":
			for k in 3:
				var sway := sin(clock * 0.8 * motion + n + k) * 5.0
				c.draw_line(foot + Vector2((k - 1) * 6.0, 0) * u, foot + Vector2((k - 1) * 9.0 + sway, -18.0 - 20.0 * random - k % 2 * 8.0) * u, Color("2f8f6a").darkened(0.15), 3.4 * u)
		elif random > 0.2:
			var big := (8.0 + random * 26.0) * (1.4 if dress in ["stones", "cliffs"] else 0.8)
			var stone := bed.lightened(0.18 + random * 0.2)
			c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-big, 3) * u, foot + Vector2(-big * 0.7, -big * 0.6) * u, foot + Vector2(big * 0.1, -big * 0.85) * u, foot + Vector2(big * 0.8, -big * 0.45) * u, foot + Vector2(big, 3) * u]), stone)
			c.draw_line(foot + Vector2(-big * 0.7, -big * 0.6) * u, foot + Vector2(big * 0.1, -big * 0.85) * u, stone.lightened(0.25), 1.6 * u)
		if dress == "lilies" and random > 0.62:
			var pad := pos(x, 0.0) + Vector2(0, 1.5 * u)
			c.draw_line(pad, pad + Vector2(sin(clock * 0.5 + n) * 6.0 * motion, 60.0 + 60.0 * random) * u, Color(0.2, 0.55, 0.42, 0.45), 1.6 * u)
			c.draw_rect(Rect2(pad + Vector2(-18, -2) * u, Vector2(36, 5) * u), Color("3fb083"))
			if random > 0.8:
				c.draw_colored_polygon(PackedVector2Array([pad + Vector2(-9, -2) * u, pad + Vector2(-5, -13) * u, pad + Vector2(0, -6) * u, pad + Vector2(5, -13) * u, pad + Vector2(9, -2) * u]), Color("ffc2dd"))
	# The banks at either end of the lake.
	for side in 2:
		var x := pos(0.0 if side == 0 else sim.width, 0.0).x
		if (side == 0 and x > 0.0) or (side == 1 and x < size.x):
			var out := -1.0 if side == 0 else 1.0
			var far_out := (absf(x) if side == 0 else size.x - x) + 40.0 * u
			var shore := PackedVector2Array([Vector2(x + out * far_out, top_y - 16.0 * u), Vector2(x + out * 8.0 * u, top_y - 12.0 * u), Vector2(x - out * 10.0 * u, top_y + 6.0 * u), Vector2(x - out * 2.0 * u, top_y + (foot_y - top_y) * 0.5), Vector2(x - out * 26.0 * u, foot_y), Vector2(x - out * 26.0 * u, size.y + 4.0), Vector2(x + out * far_out, size.y + 4.0)])
			c.draw_colored_polygon(shore, bed.darkened(0.15))
			c.draw_line(shore[0], shore[1], Color("3fb083"), 5.0 * u)


func _tip() -> Vector2:
	# The end of the rod, bending as the line tightens.
	var bend: float = sim.fight.get("tension", 0.0) if not sim.fight.is_empty() else 0.0
	return pos(sim.boat_x, 0.0) + Vector2(lerpf(30.0, 24.0, bend), lerpf(-74.0, -44.0, bend)) * u + Vector2(0, _bob())


func _bob() -> float:
	return sin(clock * 1.5) * 2.0 * u * motion


func _boat(c: Control) -> void:
	var at := pos(sim.boat_x, 0.0) + Vector2(0, _bob())
	c.boat(at, tint.boat, 1.0, sin(clock * 1.1) * 0.02 * motion + clampf((sim.aim_x - sim.boat_x) * 0.0006, -0.05, 0.05))
	var tip := _tip()
	var hand := at + Vector2(9, -31) * u
	c.draw_polyline(PackedVector2Array([hand, hand.lerp(tip, 0.55) + Vector2(-4, -8) * u, tip]), Color("ffe2a6"), 3.0 * u)
	if float(sim.plan.get("dark", 0.0)) > 0.0:
		var lamp := at + Vector2(-54, -34) * u
		c.draw_line(lamp + Vector2(0, 18) * u, lamp, Color("f0ecfa"), 2.0 * u)
		c.draw_circle(lamp, 13.0 * u, Color(1.0, 0.8, 0.4, 0.3))
		c.draw_circle(lamp, 6.0 * u, Color("ffd98a"))


func _line(c: Control, flat: Variant) -> void:
	var tip := _tip()
	var hook := pos(sim.hook_x(), sim.d)
	if sim.twitch > 0.0:
		hook += Vector2(randf_range(-2.0, 2.0), 5.0) * u * motion
	var tight := 0.0
	var fish := {}
	if not sim.fight.is_empty():
		tight = sim.fight.get("tension", 0.0)
		fish = sim.fight.fish
	elif sim.get("on_hook") != null and not sim.on_hook.is_empty():
		fish = sim.on_hook
	var leap := float(sim.fight.get("air", 0.0)) if not sim.fight.is_empty() else 0.0
	if leap > 0.0:
		hook = hook.lerp(pos(sim.hook_x(), 0.0) + Vector2(0, -46.0 * u), sin(leap * PI * 0.5))
	var colour: Color = tint.line
	if tight > 0.8:
		colour = Color("ff6b7a")
	var line := PackedVector2Array([tip])
	var slack := (1.0 - clampf(tight * 2.0, 0.0, 1.0)) if not fish.is_empty() else 0.25
	for i in range(1, 9):
		var part := i / 8.0
		var along := tip.lerp(hook, part)
		along.x -= sin(part * PI) * (slack * 14.0 + sim.flow * 0.12 * sim.d) * u
		line.append(along)
	c.draw_polyline(line, colour, (2.2 if tight < 0.8 else 3.0) * u)
	if sim.d > 0.02 and fish.is_empty():
		# The float marks where the line goes in, and dips at a nibble.
		var dip := 0.0
		if not sim.suitor.is_empty():
			dip = 16.0 if sim.suitor.mood == "bite" else (7.0 if sim.twitch > 0.0 else 0.0)
		var enters := pos(lerpf(sim.boat_x + 24.0, sim.hook_x(), 0.12), 0.0) + Vector2(0, (dip - 4.0) * u)
		c.draw_circle(enters, 7.0 * u, Color("f0ecfa"))
		c.draw_circle(enters + Vector2(0, -3.0 * u), 6.0 * u, Color("e3386b"))
	if fish.is_empty() or fish.name == "boot":
		_hook(c, hook)
	if not fish.is_empty():
		if fish.name == "boot":
			species.boot(c, hook + Vector2(0, 16.0 * u), 40.0 * u, flat if flat != null else tint.snag)
		else:
			var angle := -PI * 0.5 + 0.35
			var stage: String = sim.fight.get("stage", "")
			var way := 1.0
			if stage == "move" and sim.fight.move == "run":
				angle = 0.0
				way = sim.fight.side
			elif stage == "move" and sim.fight.move == "dive":
				angle = 1.1
			if sim.fight.get("tows", false):
				# It swims level, ahead of the boat.
				angle = 0.0
				way = sim.fight.side
			var from_mouth := Vector2(-way * fish.length * 0.46 * u, 0).rotated(angle)
			if sim.fight.is_empty():
				angle = -1.2
				from_mouth = Vector2(-fish.length * 0.46 * u, 0).rotated(angle)
			var belly: bool = sim.fight.get("belly", false)
			if belly:
				angle = 0.15
				from_mouth = Vector2(-way * fish.length * 0.46 * u, 0)
			if sim.fight.has("driver") and sim.fight.driver.has_method("draw_catch"):
				sim.fight.driver.draw_catch(c, sim, hook)
			else:
				species.draw(c, fish.kind, hook + from_mouth, fish.length * u, way, fish.beat, angle, flat, 1.0, belly)
	if sim.fight.has("driver") and sim.fight.driver.has_method("draw"):
		sim.fight.driver.draw(c, sim)


## The hook: big enough to see on a phone, with the bait on it.
func _hook(c: Control, at: Vector2) -> void:
	var r := 7.5 * u
	c.draw_circle(at, 13.0 * u, Color(1, 1, 1, 0.13))
	c.draw_line(at + Vector2(0, -12.0 * u), at + Vector2(0, 2.0 * u), Color("17141f"), 5.5 * u)
	c.draw_arc(at + Vector2(-r * 0.7, 1.0 * u), r * 0.75, 0.0, PI * 1.05, 10, Color("17141f"), 5.5 * u)
	c.draw_line(at + Vector2(0, -12.0 * u), at + Vector2(0, 2.0 * u), tint.line, 3.0 * u)
	c.draw_arc(at + Vector2(-r * 0.7, 1.0 * u), r * 0.75, 0.0, PI * 1.05, 10, tint.line, 3.0 * u)
	match str(sim.get("bait")):
		"bread":
			c.draw_circle(at + Vector2(-3, 5) * u, 6.0 * u, Color("ffe9c2"))
		"worm":
			c.draw_polyline(PackedVector2Array([at + Vector2(-9, 1) * u, at + Vector2(-5, 9) * u, at + Vector2(1, 4) * u, at + Vector2(6, 10) * u]), Color("ff8f9c"), 3.6 * u)
		"fly":
			c.draw_line(at + Vector2(-9, -3) * u, at + Vector2(4, 4) * u, Color("ffd34d"), 3.0 * u)
			c.draw_line(at + Vector2(-2, -10) * u, at + Vector2(-2, 4) * u, Color("a8f5e6"), 3.0 * u)
		"spoon":
			c.draw_set_transform(at + Vector2(-2, 6) * u, sin(clock * 5.0) * 0.5, Vector2(0.55, 1.0))
			c.draw_circle(Vector2.ZERO, 8.5 * u, Color("e6ecff"))
			c.draw_set_transform(Vector2.ZERO)


# ------------------------------------------------------- over the dark: signs

func _draw_over(_c: Control) -> void:
	if sim == null or hush:
		return
	if finger_line >= 0.0 and sim.phase == "fish":
		var y := pos(0.0, finger_line).y
		_over.draw_dashed_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.55), 1.8 * u, 10.0 * u)
	if absf(sim.aim_x - sim.boat_x) > 26.0 and sim.phase == "fish":
		# Where the boat will go.
		var at := pos(sim.aim_x, 0.0)
		var bounce := sin(clock * 5.0) * 4.0 * u * motion
		_over.draw_dashed_line(at + Vector2(0, -8.0 * u), at + Vector2(0, 26.0 * u), Color("ffe9a8"), 2.0 * u, 6.0 * u)
		_over.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -34) * u + Vector2(0, bounce), at + Vector2(12, -34) * u + Vector2(0, bounce), at + Vector2(0, -14) * u + Vector2(0, bounce)]), Color("ffe9a8"))
	if not sim.suitor.is_empty() and sim.suitor.mood == "bite":
		var hook := pos(sim.hook_x(), sim.d)
		var part: float = clampf(sim.suitor.t / maxf(sim.window(), 0.01), 0.0, 1.0)
		_over.draw_arc(hook, 34.0 * u, -PI * 0.5, -PI * 0.5 + TAU * part, 28, Color("ffd34d"), 6.0 * u)
		_badge(hook + Vector2(0, -58.0 * u), "!", Color("ffd34d"))
	if not sim.fight.is_empty() and sim.fight.get("stage", "") in ["tell", "move"] and sim.get("rules") != null:
		var move: Dictionary = sim.rules.moves.get(sim.fight.get("move", ""), {})
		if move.is_empty() and sim.fight.has("driver") and sim.fight.move != "":
			_arrow(pos(sim.hook_x(), sim.d), "side", sim.fight.side, false, sim.fight.stage == "move")
		elif not move.is_empty():
			_arrow(pos(sim.hook_x(), sim.d), str(move.arrow), sim.fight.side, str(move.answer) == "give", sim.fight.stage == "move")
	for twist in sim.twists:
		if twist.has_method("draw_signs"):
			twist.draw_signs(_over, sim)
	# Big fish in the dark leave rings on the surface.
	if float(sim.plan.get("dark", 0.0)) > 0.0:
		for fish: Dictionary in sim.fishes:
			if fish.length > 62.0 and not sim.visible(fish):
				var ring := fposmod(clock * 0.35 + fish.id * 0.37, 1.0)
				_over.draw_arc(pos(fish.x, 0.0) + Vector2(0, 5.0 * u), (5.0 + ring * 22.0) * u, 0.1, PI - 0.1, 12, Color(0.8, 0.9, 1.0, 0.7 * (1.0 - ring)), 2.0 * u)


func _badge(at: Vector2, what: String, colour: Color) -> void:
	var r := 17.0 * u
	_over.draw_circle(at, r + 3.0 * u, Color("17141f"))
	_over.draw_circle(at, r, colour)
	_over.draw_string(ThemeDB.fallback_font, at + Vector2(-r, r * 0.62), what, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 1.7), Color("17141f"))


## Which way the fish is about to go, by a big arrow; an open hand's colour for
## letting go, a warm one for holding on.
func _arrow(at: Vector2, which: String, side: float, give: bool, now: bool) -> void:
	var colour := Color("7ff0dc") if give else Color("ffb35c")
	var way := Vector2(side, 0)
	if which == "up":
		way = Vector2(0, -1)
	elif which == "down":
		way = Vector2(0, 1)
	var pulse := 1.0 + 0.12 * sin(clock * 12.0) * motion
	if which == "shake":
		for i in 3:
			_over.draw_arc(at, (34.0 + i * 11.0) * u, -0.6, 0.6, 8, colour, 5.0 * u)
			_over.draw_arc(at, (34.0 + i * 11.0) * u, PI - 0.6, PI + 0.6, 8, colour, 5.0 * u)
		return
	var from := at + way * 44.0 * u
	var tip := at + way * (92.0 if now else 78.0) * u * pulse
	var across := way.orthogonal()
	_over.draw_line(from, tip - way * 14.0 * u, Color("17141f"), 15.0 * u)
	_over.draw_colored_polygon(PackedVector2Array([tip + way * 5.0 * u, tip - way * 22.0 * u + across * 23.0 * u, tip - way * 22.0 * u - across * 23.0 * u]), Color("17141f"))
	_over.draw_line(from, tip - way * 14.0 * u, colour, 9.0 * u)
	_over.draw_colored_polygon(PackedVector2Array([tip, tip - way * 18.0 * u + across * 16.0 * u, tip - way * 18.0 * u - across * 16.0 * u]), colour)
