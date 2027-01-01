extends Control
## The pier at night: sky, sea, the boards, the stalls on their plots, the
## visitors walking by and, on a parade day, the band. Drawn in dp: the
## screen scales it. Each plot is a Button on top, so it can be tapped or
## reached with the arrow keys.

signal plot_pressed(index: int)

var game: Node                  # pier.gd
var plot_buttons: Array[Button] = []
var floaters: Array = []        # {plot, amount, left}
var clock := 0.0


func _ready() -> void:
	clip_contents = true
	resized.connect(place_plots)


func build_plots(count: int) -> void:
	for button in plot_buttons:
		button.queue_free()
	plot_buttons.clear()
	for i in count:
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_ALL
		button.tooltip_text = "Plot %d" % (i + 1)
		var none := StyleBoxEmpty.new()
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, none)
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color(0, 0, 0, 0)
		ring.border_color = Jewel.CITRINE
		ring.set_border_width_all(3)
		ring.set_corner_radius_all(8)
		button.add_theme_stylebox_override("focus", ring)
		var index := i
		button.pressed.connect(func() -> void: plot_pressed.emit(index))
		add_child(button)
		plot_buttons.append(button)
	place_plots()


func place_plots() -> void:
	for i in plot_buttons.size():
		var r := plot_rect(i)
		# The whole slot, gap and all, so a plot is at least 48 dp wide.
		plot_buttons[i].position = r.position - Vector2(3, 4)
		plot_buttons[i].size = r.size + Vector2(6, 26)


func deck_y() -> float:
	return size.y * 0.7


## A plot's stall, standing on the deck. Never taller than it is wide by
## much, so the stalls keep their shape on a tall, narrow screen.
func plot_rect(index: int) -> Rect2:
	var n: int = maxi(1, game.plots.size())
	var wide := size.x * 0.92 / n
	var tall := minf(minf(size.y * 0.5, wide * 1.25), 170.0)
	tall = maxf(tall, 48.0)
	return Rect2(size.x * 0.04 + index * wide + 3.0, deck_y() - tall, wide - 6.0, tall)


func _process(delta: float) -> void:
	clock += delta
	for f in floaters.duplicate():
		f.left -= delta
		if f.left <= 0.0:
			floaters.erase(f)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var deck := deck_y()
	var weather: String = game.weather_today()
	# Sky: dark ink, lifting to violet at the horizon.
	draw_rect(Rect2(0, 0, w, h), Jewel.INK)
	for band in 6:
		draw_rect(Rect2(0, deck * (0.35 + band * 0.11), w, deck * 0.12), Color(Jewel.AMETHYST, 0.05 + band * 0.025))
	for i in 24:
		var sx := fposmod(i * 97.3, w)
		var sy := fposmod(i * 41.7, deck * 0.6)
		draw_circle(Vector2(sx, sy), 1.2, Color(Jewel.PEARL, 0.25 + 0.2 * sin(clock + i)))
	match weather:
		"sun":
			draw_circle(Vector2(w * 0.82, deck * 0.28), 22.0, Color(Jewel.CITRINE, 0.9))
			draw_circle(Vector2(w * 0.82, deck * 0.28), 34.0, Color(Jewel.CITRINE, 0.15))
		"rain":
			for i in 40:
				var rx := fposmod(i * 53.1 + clock * 40.0, w)
				var ry := fposmod(i * 29.3 + clock * 260.0, deck)
				draw_line(Vector2(rx, ry), Vector2(rx - 3, ry + 10), Color(Jewel.AQUA, 0.35), 1.2)
		"wind":
			for i in 7:
				var wy := deck * (0.15 + i * 0.09)
				var wx := fposmod(clock * 90.0 + i * 131.0, w + 120.0) - 60.0
				draw_line(Vector2(wx, wy), Vector2(wx + 50, wy - 3), Color(Jewel.PEARL, 0.3), 2.0)
		"family":
			for i in 3:
				var bx := w * (0.2 + i * 0.3)
				var by := deck * 0.3 + sin(clock + i) * 6.0
				draw_line(Vector2(bx, by + 10), Vector2(bx, by + 40), Color(Jewel.PEARL, 0.4), 1.0)
				draw_circle(Vector2(bx, by), 9.0, [Jewel.RUBY, Jewel.AQUA, Jewel.CITRINE][i])
	# Sea.
	draw_rect(Rect2(0, deck + 10, w, h - deck - 10), Color(Jewel.SAPPHIRE, 0.45).darkened(0.35))
	for i in 9:
		var y := deck + 24 + i * (h - deck) / 9.0
		var x0 := fposmod(clock * 12.0 * (1 + i % 3) + i * 60.0, 80.0) - 80.0
		var x := x0
		while x < w:
			draw_line(Vector2(x, y), Vector2(x + 28, y), Color(Jewel.AQUA, 0.18), 1.5)
			x += 80.0
	# The deck, its posts and lanterns.
	for i in int(w / 46.0) + 1:
		draw_rect(Rect2(i * 46.0 + 8, deck + 10, 7, h - deck), Color("3a2a1e"))
	draw_rect(Rect2(0, deck, w, 12), Color("6b4a2a"))
	for i in int(w / 18.0) + 1:
		draw_line(Vector2(i * 18.0, deck), Vector2(i * 18.0, deck + 12), Color("4a3220"), 1.0)
	draw_line(Vector2(0, deck), Vector2(w, deck), Color(Jewel.CITRINE, 0.35), 1.5)
	var n: int = game.plots.size()
	for i in n + 1:
		var lx := size.x * 0.04 + i * size.x * 0.92 / maxi(1, n)
		draw_line(Vector2(lx, deck), Vector2(lx, deck - 30), Color("8a6a4a"), 2.0)
		draw_circle(Vector2(lx, deck - 32), 4.0, Jewel.CITRINE)
		draw_circle(Vector2(lx, deck - 32), 9.0, Color(Jewel.CITRINE, 0.18))
	# Stalls.
	var font := ThemeDB.fallback_font
	var sim: RefCounted = game.sim if game.phase == "open" or game.phase == "paused_open" else null
	for i in n:
		var r := plot_rect(i)
		var plot: Variant = game.plots[i]
		if i == game.selected:
			draw_rect(r.grow(4), Color(Jewel.CITRINE, 0.16))
		if plot == null:
			_empty(r, i)
		else:
			_stall(r, plot)
			var name: String = game.stall_name(plot.kind)
			draw_string(font, Vector2(r.position.x, deck + 26), name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Jewel.PEARL)
			if sim and sim.left[i] <= 0:
				_ribbon(r, "Sold out")
		if i == game.marked and game.band_today():
			_flag(Vector2(r.get_center().x, r.position.y - 8))
	# Visitors, and the band.
	if sim:
		for walker: Dictionary in sim.walkers:
			_visitor(Vector2(walker.x * w, deck), int(walker.look))
		for group: Dictionary in sim.groups:
			if group.band and group.started and group.x < 1.15:
				_band(Vector2(group.x * w, deck))
	for f: Dictionary in floaters:
		var r := plot_rect(int(f.plot))
		var y := r.position.y - 6.0 - (0.9 - float(f.left)) * 30.0
		draw_string(font, Vector2(r.position.x, y), "+%d" % int(f.amount), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(Jewel.CITRINE, clampf(float(f.left) * 2.0, 0.0, 1.0)))


func _empty(r: Rect2, i: int) -> void:
	var font := ThemeDB.fallback_font
	var base := Rect2(r.position.x + 4, r.end.y - minf(r.size.y, 60.0), r.size.x - 8, minf(r.size.y, 60.0))
	draw_dashed_line(base.position, Vector2(base.end.x, base.position.y), Color(Jewel.PEARL, 0.35), 1.5, 5.0)
	draw_dashed_line(base.position, Vector2(base.position.x, base.end.y), Color(Jewel.PEARL, 0.35), 1.5, 5.0)
	draw_dashed_line(Vector2(base.end.x, base.position.y), base.end, Color(Jewel.PEARL, 0.35), 1.5, 5.0)
	draw_string(font, Vector2(base.position.x, base.get_center().y + 6), "+", HORIZONTAL_ALIGNMENT_CENTER, base.size.x, 22, Color(Jewel.PEARL, 0.5))
	draw_string(font, Vector2(base.position.x, deck_y() + 26), "Plot %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, base.size.x, 14, Color(Jewel.PEARL, 0.5))


## Each kind of stall has a shape of its own; a kind nobody drew gets a hut.
func _stall(r: Rect2, plot: Dictionary) -> void:
	var stall: Dictionary = game.stall_facts(plot.kind)
	var colour := Color(stall.colour)
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var bottom := r.end.y
	var counter := Rect2(x + w * 0.1, bottom - h * 0.42, w * 0.8, h * 0.42)
	match str(stall.look):
		"ices":
			draw_rect(counter, Color(Jewel.PEARL, 0.9))
			draw_rect(Rect2(counter.position, Vector2(counter.size.x, 6)), colour)
			var top := Vector2(x + w * 0.5, y + h * 0.05)
			draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.38, y + h * 0.3), Vector2(x + w * 0.62, y + h * 0.3), Vector2(x + w * 0.5, y + h * 0.55)]), Jewel.CITRINE)
			draw_circle(top + Vector2(0, h * 0.2), w * 0.14, colour)
			draw_circle(top + Vector2(-w * 0.08, h * 0.24), w * 0.09, Jewel.AQUA)
			draw_line(Vector2(x + w * 0.15, counter.position.y), Vector2(x + w * 0.15, y + h * 0.35), Color(Jewel.PEARL, 0.6), 2)
			draw_line(Vector2(x + w * 0.85, counter.position.y), Vector2(x + w * 0.85, y + h * 0.35), Color(Jewel.PEARL, 0.6), 2)
		"chips":
			draw_rect(counter, colour.darkened(0.35))
			var awning_y := bottom - h * 0.62
			var stripes := 6
			for s in stripes:
				var sx := x + w * 0.05 + s * w * 0.9 / stripes
				draw_rect(Rect2(sx, awning_y, w * 0.9 / stripes, h * 0.14), Jewel.RUBY if s % 2 == 0 else Jewel.PEARL)
			draw_line(Vector2(x + w * 0.08, awning_y), Vector2(x + w * 0.08, bottom - 8), Color("8a6a4a"), 2)
			draw_line(Vector2(x + w * 0.92, awning_y), Vector2(x + w * 0.92, bottom - 8), Color("8a6a4a"), 2)
			draw_circle(Vector2(x + w * 0.25, bottom - 4), 6, Jewel.INK)
			draw_circle(Vector2(x + w * 0.75, bottom - 4), 6, Jewel.INK)
			draw_circle(Vector2(x + w * 0.25, bottom - 4), 3, colour)
			draw_circle(Vector2(x + w * 0.75, bottom - 4), 3, colour)
		"hoopla":
			var peak := Vector2(x + w * 0.5, y + h * 0.1)
			draw_colored_polygon(PackedVector2Array([peak, Vector2(x + w, bottom - h * 0.35), Vector2(x, bottom - h * 0.35)]), colour)
			draw_colored_polygon(PackedVector2Array([peak, Vector2(x + w * 0.62, bottom - h * 0.35), Vector2(x + w * 0.38, bottom - h * 0.35)]), colour.darkened(0.3))
			draw_rect(Rect2(x + w * 0.06, bottom - h * 0.35, w * 0.88, h * 0.35), Color(colour, 0.35))
			for p in 3:
				var px := x + w * (0.25 + p * 0.25)
				draw_line(Vector2(px, bottom - 2), Vector2(px, bottom - h * 0.22), Jewel.PEARL, 2)
				draw_arc(Vector2(px, bottom - h * 0.24), 5, 0, TAU, 10, Jewel.CITRINE, 2)
			draw_line(peak, peak + Vector2(0, -10), Jewel.PEARL, 1.5)
			draw_colored_polygon(PackedVector2Array([peak + Vector2(0, -10), peak + Vector2(10, -7), peak + Vector2(0, -4)]), Jewel.RUBY)
		"kites":
			draw_line(Vector2(x + w * 0.2, bottom), Vector2(x + w * 0.2, y + h * 0.4), Color("8a6a4a"), 2)
			draw_line(Vector2(x + w * 0.8, bottom), Vector2(x + w * 0.8, y + h * 0.4), Color("8a6a4a"), 2)
			draw_rect(Rect2(x + w * 0.12, y + h * 0.36, w * 0.76, h * 0.1), colour)
			draw_rect(counter.grow_individual(0, -h * 0.12, 0, 0), colour.darkened(0.4))
			for k in 2:
				var sway := sin(clock * 1.3 + k) * 5.0
				var kite := Vector2(x + w * (0.3 + k * 0.4) + sway, y + h * (0.08 + k * 0.08))
				draw_colored_polygon(PackedVector2Array([kite + Vector2(0, -9), kite + Vector2(7, 0), kite + Vector2(0, 11), kite + Vector2(-7, 0)]), [Jewel.AQUA, Jewel.RUBY][k])
				draw_line(kite + Vector2(0, 11), Vector2(x + w * (0.3 + k * 0.4), y + h * 0.36), Color(Jewel.PEARL, 0.5), 1)
		_:
			draw_rect(counter.grow_individual(0, h * 0.15, 0, 0), colour.darkened(0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, bottom - h * 0.57), Vector2(x + w * 0.5, y + h * 0.15), Vector2(x + w + 4, bottom - h * 0.57)]), colour)
	# Upgrades: a lantern for each serve level, a star on the sign for each sign level.
	for s in int(plot.get("serve", 0)):
		var at := Vector2(x + w * (0.3 + s * 0.4), bottom - h * 0.46)
		draw_circle(at, 4, Jewel.CITRINE)
		draw_circle(at, 8, Color(Jewel.CITRINE, 0.2))
	var signs := int(plot.get("sign", 0))
	if signs > 0:
		var board := Rect2(x + w * 0.5 - 14 - signs * 4, y - 4, 28 + signs * 8, 14)
		draw_rect(board, Jewel.INK)
		draw_rect(board, Jewel.CITRINE, false, 1.5)
		for s in signs:
			var c := Vector2(board.get_center().x + (s - (signs - 1) * 0.5) * 11, board.get_center().y)
			draw_colored_polygon(_star(c, 5.0), Jewel.CITRINE)


func _star(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + k * PI / 5
		out.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	return out


func _ribbon(r: Rect2, text: String) -> void:
	var band := Rect2(r.position.x, r.position.y + r.size.y * 0.45, r.size.x, 18)
	draw_rect(band, Color(Jewel.RUBY, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(band.position.x, band.position.y + 14), text, HORIZONTAL_ALIGNMENT_CENTER, band.size.x, 14, Jewel.PEARL)


func _flag(at: Vector2) -> void:
	draw_line(at, at + Vector2(0, -26), Jewel.PEARL, 2)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -26), at + Vector2(18, -21), at + Vector2(0, -16)]), Jewel.CITRINE)
	draw_string(ThemeDB.fallback_font, at + Vector2(-40, -30), "Band stop", HORIZONTAL_ALIGNMENT_CENTER, 80, 14, Jewel.CITRINE)


## Six kinds of visitor, so the crowd reads as people: grown-ups, a child,
## one in a hat, one with a balloon, one with a dog.
func _visitor(at: Vector2, look: int) -> void:
	var body := Color("b9b2d6") if look % 2 == 0 else Color("8f87b8")
	var tall := 24.0 if look != 2 else 16.0
	draw_rect(Rect2(at + Vector2(-5, -tall), Vector2(10, tall - 6)), body)
	draw_line(at + Vector2(-3, -6), at + Vector2(-3, 0), body, 3)
	draw_line(at + Vector2(3, -6), at + Vector2(3, 0), body, 3)
	draw_circle(at + Vector2(0, -tall - 5), 5.0, Color("d9b38c"))
	match look:
		3:
			draw_rect(Rect2(at + Vector2(-7, -tall - 11), Vector2(14, 3)), Jewel.INK)
			draw_rect(Rect2(at + Vector2(-4, -tall - 17), Vector2(8, 7)), Jewel.INK)
		4:
			draw_line(at + Vector2(5, -tall + 4), at + Vector2(9, -tall - 22), Color(Jewel.PEARL, 0.6), 1)
			draw_circle(at + Vector2(9, -tall - 26), 6, Jewel.RUBY)
		5:
			draw_rect(Rect2(at + Vector2(-20, -8), Vector2(11, 6)), Color("6b4a2a"))
			draw_circle(at + Vector2(-9, -9), 3, Color("6b4a2a"))


func _band(at: Vector2) -> void:
	# A drummer and a tuba under a banner.
	draw_rect(Rect2(at + Vector2(-46, -58), Vector2(64, 18)), Jewel.RUBY)
	draw_string(ThemeDB.fallback_font, at + Vector2(-46, -44), "Parade", HORIZONTAL_ALIGNMENT_CENTER, 64, 14, Jewel.PEARL)
	for k in 2:
		var p := at + Vector2(-20 + k * 18, 0)
		draw_rect(Rect2(p + Vector2(-5, -24), Vector2(10, 18)), Jewel.SAPPHIRE)
		draw_circle(p + Vector2(0, -28), 5, Color("d9b38c"))
		draw_rect(Rect2(p + Vector2(-5, -36), Vector2(10, 5)), Jewel.CITRINE)
	draw_circle(at + Vector2(-12, -14), 7, Jewel.PEARL)
	draw_arc(at + Vector2(10, -18), 7, 0, TAU, 12, Jewel.CITRINE, 3)
