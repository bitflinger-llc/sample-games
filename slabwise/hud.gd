extends Control
## The words and gauges over the tower. The words are drawn again only when
## they change; what moves is on a layer of its own.

const PEARL := Color("f0ecfa")
const SOFT := Color("c9c2e6")
const GOLD := Color("ffd98a")
const GOOD := Color("8ff0d8")
const BAD := Color("ffb0be")
const PLATE := Color(0.085, 0.072, 0.15, 0.82)

var yard: Control
var ui: Control
var touch := false
var pause_at := Rect2()
var tries_at := Rect2()
var count_at := Rect2()
var need_at := Rect2()
var strip_at := Rect2()
var words_at := Rect2()
var hand_at := Rect2()
var play_at := Rect2()
var message := ""
var tone := PEARL

var _moving: Control
var _seen := 0
var _age := 0.0


func _ready() -> void:
	_moving = Control.new()
	_moving.mouse_filter = MOUSE_FILTER_IGNORE
	_moving.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_moving.draw.connect(_draw_moving)
	add_child(_moving)


func fresh() -> void:
	message = ""
	tone = PEARL
	_seen = 0


func lay_out() -> void:
	var px: float = ui.px
	var area: Vector2 = ui.design()
	var top := 10.0 + (24.0 if ui.upright and ui.phone and area.y > area.x * 1.95 else 0.0)
	var rects := {}
	if ui.upright or area.x < area.y * 1.25:
		var wide := minf(area.x - 20.0, 560.0)
		var x := (area.x - wide) * 0.5
		rects.tries = Rect2(x, top, 104.0, 48.0)
		rects.pause = Rect2(x + wide - 48.0, top, 48.0, 48.0)
		rects.count = Rect2(x + 108.0, top, wide - 216.0, 48.0)
		rects.need = Rect2(x + 58.0, top + 54.0, wide - 58.0, 26.0)
		var low := area.y - 10.0
		rects.hand = Rect2(x + wide - 92.0, low - 92.0, 92.0, 92.0)
		rects.words = Rect2(x, low - 66.0, wide - 100.0, 66.0)
		rects.strip = Rect2(x, low - 102.0, wide - 100.0, 32.0)
		rects.play = Rect2(0, top + 84.0, area.x, low - 108.0 - top - 84.0)
	else:
		var wide := clampf(area.x * 0.25, 190.0, 260.0)
		rects.tries = Rect2(12.0, top, 104.0, 48.0)
		rects.count = Rect2(12.0, top + 52.0, wide, 48.0)
		rects.need = Rect2(12.0, top + 104.0, wide, 48.0)
		rects.words = Rect2(12.0, area.y - 10.0 - 104.0, wide, 104.0)
		rects.strip = Rect2(12.0, area.y - 10.0 - 142.0, wide, 34.0)
		rects.pause = Rect2(area.x - 60.0, top, 48.0, 48.0)
		rects.hand = Rect2(area.x - 108.0, area.y - 106.0, 96.0, 96.0)
		rects.play = Rect2(wide + 14.0, 6.0, area.x - wide - 14.0 - 84.0, area.y - 12.0)
	for name: String in rects:
		set(name + "_at", Rect2(rects[name].position * px, rects[name].size * px))
	_seen = 0
	queue_redraw()


func hand_shown() -> bool:
	return not _button().is_empty()


## The words take the button's place while there is none.
func _wide(at: Rect2) -> Rect2:
	return at if not ui.upright or hand_shown() else Rect2(at.position, Vector2(hand_at.end.x - at.position.x, at.size.y))


func _button() -> Dictionary:
	var site: RefCounted = yard.site
	if site == null:
		return {}
	for twist in site.twists:
		var own: Dictionary = twist.button()
		if not own.is_empty():
			return own
	if site.hands > 0 or int(site.stats.get("hands", 0)) > 0:
		var using: bool = not site.active.is_empty() and site.active[0].slow
		return {"text": "Slowed" if using else "Slow it", "under": "%d left" % site.hands, "on": site.hands > 0 and not using and site.phase == "slide"}
	return {}


## What just happened, in words.
func heard(what: String, info: Dictionary) -> void:
	match what:
		"storey":
			if str(info.say) != "":
				say(str(info.say), GOLD)
		"landed":
			if info.perfect:
				var gift := str(info.get("gift", ""))
				if gift == "wide":
					say("%d in a row: half a metre wider!" % info.row, GOOD)
				elif gift == "hand":
					say("Perfect: you earn a slow hand", GOOD)
				else:
					say("Perfect!" if info.row < 2 else "Perfect, %d in a row" % info.row, GOOD)
			else:
				say(_how(info), PEARL)
		"missed":
			var words := {"missed": "Too %s: it went past" % ("early" if info.early > 0.0 else "late"), "thin": "Only a sliver held, so it fell", "cracked": "Not quite perfect: the glass cracked", "pegs": "A peg was left bare, so it slid off", "tipped": "That tipped the tower too far", "gone": "It went by"}
			var left := ""
			if info.lives < 1000:
				left = ". %s left" % ("One try" if info.lives == 1 else ("No tries" if info.lives == 0 else "%d tries" % info.lives))
			say(str(words.get(info.how, "It fell")) + left, BAD)
		"unmet":
			say(str(info.why) + " Six more slabs, for a try", BAD)
		"burst":
			if str(info.get("say", "")) != "":
				say(str(info.say), GOOD)
		"hurt":
			say(str(info.why), BAD)
		"hand":
			say("Slowed: the perfect mark is twice as wide", GOOD)


func _how(info: Dictionary) -> String:
	var ms := absf(info.early) * 1000.0
	var side := "early" if info.early > 0.0 else "late"
	var words := ("A touch " + side) if ms < 85.0 else (side.capitalize() if ms < 170.0 else "Much too " + side)
	if (yard.keep.flags.ms or str(yard.plan.id) == "yard") and ms < 1000.0:
		words += " by %d ms" % roundi(ms)
	if info.cut >= 0.05:
		words += ": %.1f m cut off" % maxf(info.cut, 0.1)
	elif str(info.kind) == "lintel":
		words += ", but both pegs are covered"
	elif yard.plan.get("balance", false):
		words += ". The needle is at %.1f" % yard.site.tilt
	return words


func say(text: String, colour := PEARL) -> void:
	message = text
	tone = colour


## Draws the words again if any of them changed.
func refresh() -> void:
	var site: RefCounted = yard.site
	var own := _button()
	var now := hash([site.height, site.lives, site.row, site.hands, site.storey, site.room, site.need_line(), message, own.get("text", ""), own.get("on", false), own.get("under", ""), touch])
	if now != _seen:
		_seen = now
		queue_redraw()
	_moving.queue_redraw()


func _text(at: Rect2, words: String, points: float, colour: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := ThemeDB.fallback_font
	var px: float = ui.px
	var size_px := int(points * px)
	while size_px > int(15.0 * px) and font.get_multiline_string_size(words, align, at.size.x, size_px).y > at.size.y:
		size_px -= maxi(1, int(px * 0.5))
	var tall := font.get_multiline_string_size(words, align, at.size.x, size_px).y
	var from := at.position + Vector2(0, (at.size.y - tall) * 0.5 + font.get_ascent(size_px))
	draw_multiline_string_outline(font, from, words, align, at.size.x, size_px, -1, int(4.0 * px), Color(0.06, 0.05, 0.12, 0.8))
	draw_multiline_string(font, from, words, align, at.size.x, size_px, -1, colour)


func _draw() -> void:
	var site: RefCounted = yard.site
	if site == null or ui == null:
		return
	var px: float = ui.px
	# Tries, as bricks. The last one glows.
	var lives: int = site.lives
	if lives < 100:
		_text(Rect2(tries_at.position, Vector2(tries_at.size.x, 22.0 * px)), "Tries", 15, SOFT, HORIZONTAL_ALIGNMENT_LEFT)
		for i in int(yard.plan.get("lives", 3)):
			var brick := Rect2(tries_at.position + Vector2(i * 25.0, 26.0) * px, Vector2(21.0, 13.0) * px)
			if i < lives:
				ui.plate_on(self, brick, Jewel.CITRINE if lives > 1 else Color("ff7d9b"), 3.0)
			else:
				ui.plate_on(self, brick, Color(0, 0, 0, 0.3), 3.0, Color("8d83bd"), 1.5)
	var words := str(site.height)
	if not site.endless():
		words += " / %d" % site.total()
	_text(count_at, words, 34, PEARL)
	var need: String = site.need_line()
	if need != "":
		_text(need_at, need, 17, GOLD)
	elif str(yard.plan.id) == "classic" and yard.keep.best["fair" if yard.keep.flags.fair else "classic"] > 0:
		_text(need_at, "Best %d" % yard.keep.best["fair" if yard.keep.flags.fair else "classic"], 17, GOLD)
	elif not site.endless():
		_text(need_at, "Storey %d of %d" % [site.storey + 1, yard.plan.storeys.size()], 17, SOFT)
	# Pause.
	ui.plate_on(self, pause_at, Color("4a3c96"), 12.0, Color(0.75, 0.68, 1.0, 0.3))
	for way in [-1.0, 1.0]:
		ui.plate_on(self, Rect2(pause_at.get_center() + Vector2(way * 6.0 - 2.5, -9.0) * px, Vector2(5.0, 18.0) * px), PEARL, 1.0)
	var words_in := _wide(words_at)
	ui.plate_on(self, words_in, PLATE, 12.0, Color(0.6, 0.5, 0.95, 0.4), 1.0)
	_text(words_in.grow_individual(-8.0 * px, -4.0 * px, -8.0 * px, -4.0 * px), message, 17, tone)
	var own := _button()
	if not own.is_empty():
		var on: bool = own.get("on", false)
		ui.plate_on(self, hand_at, Color("4a3c96") if on else Color("2a2350"), 14.0, Jewel.CITRINE if on else Color(0.75, 0.68, 1.0, 0.25), 2.0 if on else 1.0)
		var ink := PEARL if on else Color("b3acd2")
		var third := hand_at.size.y / 3.0
		_text(Rect2(hand_at.position + Vector2(4.0 * px, third * 0.35), Vector2(hand_at.size.x - 8.0 * px, third)), str(own.text), 17, ink)
		_text(Rect2(hand_at.position + Vector2(4.0 * px, third * 1.15), Vector2(hand_at.size.x - 8.0 * px, third)), str(own.get("under", "")), 15, GOLD if on else ink)
		if not touch:
			_text(Rect2(hand_at.position + Vector2(4.0 * px, third * 1.95), Vector2(hand_at.size.x - 8.0 * px, third)), "Key H", 15, ink)


# ------------------------------------------------------------- what moves

func _draw_moving() -> void:
	var site: RefCounted = yard.site
	if site == null or yard.screen != "play" and yard.screen != "pause":
		return
	var c := _moving
	var px: float = ui.px
	_draw_wind(c, site)
	var strip_in := _wide(strip_at)
	ui.plate_on(c, strip_in, PLATE, 10.0, Color(0.6, 0.5, 0.95, 0.4), 1.0)
	var font := ThemeDB.fallback_font
	var small := int(15.0 * px)
	var mid := strip_in.get_center()
	var base := mid.y + font.get_ascent(small) * 0.5 - font.get_descent(small) * 0.5
	if yard.plan.get("balance", false):
		_draw_scales(c, site)
	elif site.storey_plan().has("beats"):
		_draw_beats(c, site)
	else:
		# Early or late, and by how much; the bright part is perfect.
		c.draw_string(font, Vector2(strip_in.position.x + 8.0 * px, base), "early", HORIZONTAL_ALIGNMENT_LEFT, -1, small, SOFT)
		c.draw_string(font, Vector2(strip_in.position.x, base), "late", HORIZONTAL_ALIGNMENT_RIGHT, strip_in.size.x - 8.0 * px, small, SOFT)
		var half := strip_in.size.x * 0.5 - 52.0 * px
		var zone: float = site.window() / 0.25 * half
		ui.plate_on(c, Rect2(mid.x - half, mid.y - 2.0 * px, half * 2.0, 4.0 * px), Color("51409e"), 2.0)
		ui.plate_on(c, Rect2(mid.x - zone, mid.y - 6.0 * px, zone * 2.0, 12.0 * px), Color(Jewel.AQUA, 0.75), 3.0)
		if not site.last.is_empty():
			var early: float = site.last.early
			var x := mid.x - clampf(early / 0.25, -1.0, 1.0) * half
			var good: bool = site.last.perfect
			if good:
				c.draw_colored_polygon(PackedVector2Array([Vector2(x, mid.y - 11.0 * px), Vector2(x + 7.0 * px, mid.y), Vector2(x, mid.y + 11.0 * px), Vector2(x - 7.0 * px, mid.y)]), PEARL)
			else:
				c.draw_colored_polygon(PackedVector2Array([Vector2(x, mid.y - 1.0 * px), Vector2(x + 7.0 * px, mid.y - 13.0 * px), Vector2(x - 7.0 * px, mid.y - 13.0 * px)]), Color("ff8fa8"))
	# The row so far, as three gems under the tries.
	var at := tries_at.position + Vector2(8.0, 62.0) * px
	if ui.upright:
		at = Vector2(tries_at.position.x + 8.0 * px, need_at.get_center().y)
	else:
		at = Vector2(tries_at.end.x + 16.0 * px, tries_at.position.y + 32.0 * px)
	if not yard.plan.get("old", false):
		var full: int = 3 if site.row > 0 and site.row % 3 == 0 else site.row % 3
		for i in 3:
			var p := at + Vector2(i * 17.0 * px, 0)
			var gem := PackedVector2Array([p + Vector2(0, -7) * px, p + Vector2(6, 0) * px, p + Vector2(0, 7) * px, p + Vector2(-6, 0) * px])
			if i < full:
				c.draw_colored_polygon(gem, Jewel.AQUA)
			else:
				gem.append(gem[0])
				c.draw_polyline(gem, Color("8d83bd"), 1.5 * px)


## A needle that shows where the tower would lean if the slab stopped now.
func _draw_scales(c: Control, site: RefCounted) -> void:
	var strip_in := _wide(strip_at)
	var px: float = ui.px
	var mid := strip_in.get_center()
	var half := strip_in.size.x * 0.5 - 14.0 * px
	var limit := float(yard.plan.get("limit", 2.2))
	var most := limit * 1.35
	ui.plate_on(c, Rect2(mid.x - half, mid.y - 5.0 * px, half * 2.0, 10.0 * px), Color("e3386b"), 3.0)
	var safe := half * limit / most
	ui.plate_on(c, Rect2(mid.x - safe, mid.y - 5.0 * px, safe * 2.0, 10.0 * px), Color("2f6bea"), 2.0)
	ui.plate_on(c, Rect2(mid.x - safe * 0.12, mid.y - 7.0 * px, safe * 0.24, 14.0 * px), Jewel.AQUA, 2.0)
	var still := mid.x + clampf(site.tilt / most, -1.0, 1.0) * half
	c.draw_line(Vector2(still, mid.y - 9.0 * px), Vector2(still, mid.y + 9.0 * px), SOFT, 2.0 * px)
	if site.phase == "slide":
		var slab: Dictionary = site.active[0]
		var lands: float = slab.target.x + site.miss_at(slab, site.t)
		var after: float = site.tilt + float(slab.mass) * lands + float(slab.lean)
		var x := mid.x + clampf(after / most, -1.0, 1.0) * half
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, mid.y + 4.0 * px), Vector2(x - 8.0 * px, mid.y - 14.0 * px), Vector2(x + 8.0 * px, mid.y - 14.0 * px)]), PEARL)


## The beats to come, long and short, running down to the mark.
func _draw_beats(c: Control, site: RefCounted) -> void:
	var strip_in := _wide(strip_at)
	var px: float = ui.px
	var left := strip_in.position.x + 16.0 * px
	var mid := strip_in.get_center().y
	var each := (strip_in.size.x - 28.0 * px) / 5.0
	c.draw_line(Vector2(left, mid - 12.0 * px), Vector2(left, mid + 12.0 * px), Jewel.CITRINE, 3.0 * px)
	var at: float = site._beat_at - site.t
	var beats: Array = site.storey_plan().beats
	var tempo: float = float(site.storey_plan().get("tempo", 1.0)) * (1.25 if site.easy else 1.0)
	for i in 6:
		if at > 5.0:
			break
		var x := left + maxf(at, 0.0) * each
		var long := float(beats[(site._beat_n + i - 1 + beats.size()) % beats.size()]) if i > 0 else 1.0
		if at > -0.05 and x < strip_in.end.x - 8.0 * px:
			c.draw_circle(Vector2(x, mid), (7.0 if i == 0 else 5.0) * px, Jewel.AQUA if i == 0 else SOFT)
		at += float(beats[(site._beat_n + i) % beats.size()]) * tempo
		if x + 8.0 * px < strip_in.end.x - 8.0 * px and at > 0.0 and long > 0.0:
			var to := minf(left + at * each, strip_in.end.x - 8.0 * px)
			c.draw_line(Vector2(x + 8.0 * px, mid), Vector2(maxf(to - 8.0 * px, x + 8.0 * px), mid), Color("6f5fc4"), 3.0 * px)


## Streaks come first, then the gust.
func _draw_wind(c: Control, site: RefCounted) -> void:
	var gust: float = site.gust_in(site.t)
	if gust < 0.0 or gust > 1.0:
		return
	var px: float = ui.px
	var wind: Dictionary = site.storey_plan().wind
	var way := 1.0 if int((site.t - site.gust_from) / float(wind.every)) % 2 == 0 else -1.0
	var ink := Color(0.8, 0.93, 1.0, 0.55 if gust > 0.0 else 0.8)
	for i in 7:
		var y := play_at.position.y + play_at.size.y * (0.1 + 0.11 * i)
		var part := fposmod(site.t * (0.9 + 0.13 * i) + i * 0.37, 1.0)
		var x := play_at.position.x + play_at.size.x * (part if way > 0.0 else 1.0 - part)
		var long := (50.0 + 12.0 * (i % 3)) * px
		c.draw_line(Vector2(x, y), Vector2(x - way * long, y), ink, 2.0 * px)
	if gust > 0.0:
		var font := ThemeDB.fallback_font
		var points := int(18.0 * px)
		var at := Vector2(play_at.position.x, play_at.position.y + 20.0 * px)
		c.draw_string_outline(font, at, "Gust coming", HORIZONTAL_ALIGNMENT_CENTER, play_at.size.x, points, int(4.0 * px), Color(0.06, 0.05, 0.12, 0.8))
		c.draw_string(font, at, "Gust coming", HORIZONTAL_ALIGNMENT_CENTER, play_at.size.x, points, Color("cdeeff"))
