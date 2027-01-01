extends RefCounted
## The classic race: one kettle, five kinds of machine and a goal to brew in
## one sitting. Tap the kettle, or hold it for a steady five taps a second.

const Art := preload("art.gd")

var on: Node
var cups := 0.0            # to spend
var brewed := 0.0          # every cup ever brewed: this is what the goal counts
var owned := {}
var taps := 0
var clock := 0.0
var over := false
var held := false
var _held_for := 0.0
var _puff := 0.0
var _since_save := 0.0
var _pops: Array = []


func begin(works: Node, from: Dictionary) -> void:
	on = works
	if not from.is_empty():
		cups = from.cups
		brewed = from.brewed
		owned = (from.owned as Dictionary).duplicate()
		taps = from.taps
		clock = from.clock


func keep() -> Dictionary:
	return {"cups": cups, "brewed": brewed, "owned": owned.duplicate(), "taps": taps, "clock": clock}


static func names() -> Array:
	return (Variations.rule("machines", {}) as Dictionary).keys()


func price(machine: String) -> float:
	var facts: Dictionary = (Variations.rule("machines") as Dictionary)[machine]
	var work_out: Callable = Variations.rule("price")
	# Snapped first, so a price that is whole on paper isn't rounded up a cup.
	return maxf(1.0, ceilf(snappedf(float(work_out.call(float(facts.get("cost", 1)), int(owned.get(machine, 0)))), 0.001)))


func rate() -> float:
	var machines: Dictionary = Variations.rule("machines")
	var sum := 0.0
	for machine in machines:
		sum += float(machines[machine].get("brews", 0)) * int(owned.get(machine, 0))
	return sum


func tap_gain() -> float:
	return float(Variations.rule("tap.cups", 1.0)) + rate() * float(Variations.rule("tap.share", 0.05))


func goal() -> float:
	return float(Variations.rule("goal", 1000000.0))


func tap() -> void:
	if over:
		return
	var gain := tap_gain()
	cups += gain
	brewed += gain
	taps += 1
	_puff = 0.15
	if _pops.size() < 8:
		_pops.append({"age": 0.0, "text": "+" + short(gain), "x": randf_range(-40.0, 40.0)})
	on.play("tap")


func buy(index: int) -> void:
	if index < 0 or index >= names().size() or over:
		return
	var machine: String = names()[index]
	var cost := price(machine)
	if cups < cost:
		on.play("meh")
		return
	cups -= cost
	owned[machine] = int(owned.get(machine, 0)) + 1
	on.play("buy")
	Variations.emit_event("machine.bought", {"machine": machine, "owned": owned[machine]})
	_since_save = 0.0
	on.save("Race: %s cups" % short(brewed))


func press_kettle() -> void:
	held = true
	_held_for = 0.0
	tap()


func release() -> void:
	held = false


func tick(delta: float) -> void:
	_puff = maxf(0.0, _puff - delta)
	for pop in _pops:
		pop.age += delta
	_pops = _pops.filter(func(pop: Dictionary) -> bool: return pop.age < 0.8)
	if over:
		return
	clock += delta
	var gain := rate() * delta
	cups += gain
	brewed += gain
	if held:
		var before := _held_for
		_held_for += delta
		var each := 1.0 / maxf(0.5, float(Variations.rule("hold.taps", 5.0)))
		if _held_for > 0.3 and int((_held_for - 0.3) / each) != int((before - 0.3) / each):
			tap()
	_since_save += delta
	if _since_save > 20.0:
		_since_save = 0.0
		on.save("Race: %s cups" % short(brewed))
	if brewed >= goal():
		over = true
		held = false
		on.race_over(clock, taps)


## Big numbers in a few characters: 1.2k, 34.5M.
static func short(amount: float) -> String:
	for step in [[1e9, "B"], [1e6, "M"], [1e3, "k"]]:
		if amount >= step[0]:
			return "%.1f%s" % [floorf(amount / step[0] * 10.0) / 10.0, step[1]]
	return str(int(amount)) if amount >= 10.0 or is_equal_approx(amount, roundf(amount)) else "%.1f" % amount


## Every cup of a price, with commas.
static func exact(amount: float) -> String:
	var text := str(int(amount))
	var out := ""
	while text.length() > 3:
		out = "," + text.right(3) + out
		text = text.left(-3)
	return text + out


# --- where things are -------------------------------------------------------
# The kettle and the machines never share a place, however the window is held.

func _parts() -> Dictionary:
	var page: Vector2 = on.page
	if on.upright:
		var rows := maxf(minf(page.y * 0.5, names().size() * 80.0), 100.0)
		return {"stats": Rect2(8, 54, page.x - 16, 96), "kettle": Rect2(8, 154, page.x - 16, page.y - 154 - rows - 12), "shop": Rect2(8, page.y - rows - 6, page.x - 16, rows)}
	var left := page.x * 0.44
	return {"stats": Rect2(8, 52, left - 12, 92), "kettle": Rect2(8, 148, left - 12, page.y - 156), "shop": Rect2(left + 4, 52, page.x - left - 12, page.y - 60)}


func _card(index: int) -> Rect2:
	var shop: Rect2 = _parts().shop
	var count := names().size()
	var across := 1 if shop.size.y / maxi(count, 1) >= 44.0 else 2
	var down := int(ceil(float(count) / across))
	var cell := Vector2(shop.size.x / across, shop.size.y / maxi(down, 1))
	return Rect2(shop.position + Vector2(index % across, index / across) * cell, cell).grow_individual(-2, -2.5, -2, -2.5)


func layout() -> void:
	on.button("kettle", _parts().kettle, "", press_kettle, {"draws": false, "key": KEY_SPACE})
	for i in names().size():
		on.button("machine%d" % i, _card(i), "", buy.bind(i), {"draws": false, "key": KEY_1 + i if i < 9 else 0})


# --- drawing ----------------------------------------------------------------

func draw() -> void:
	var parts := _parts()
	var stats: Rect2 = parts.stats
	on.box(stats, Color(on.tint.panel, 0.92), Color(on.tint.ink, 0.25))
	var half := stats.size.x / 2
	on.words(Rect2(stats.position + Vector2(8, 4), Vector2(half - 12, 34)), "%s cups" % short(cups), 25, on.tint.ink)
	on.words(Rect2(stats.position + Vector2(8, 37), Vector2(half - 12, 18)), "to spend", 13, on.tint.ink)
	on.words(Rect2(stats.position + Vector2(half, 5), Vector2(half - 8, 24)), "+%s a second" % short(rate()), 16, on.tint.ink, 1.0)
	on.words(Rect2(stats.position + Vector2(half, 30), Vector2(half - 8, 24)), "+%s a tap" % short(tap_gain()), 16, on.tint.ink, 1.0)
	on.meter(Rect2(stats.position + Vector2(8, 58), Vector2(stats.size.x - 16, 11)), brewed / goal(), on.tint.kettle)
	on.words(Rect2(stats.position + Vector2(8, 71), Vector2(stats.size.x - 80, 20)), "%s of %s brewed in all" % [short(brewed), short(goal())], 14, on.tint.ink)
	on.words(Rect2(stats.end.x - 70, stats.position.y + 71, 62, 20), "%d:%02d" % [int(clock) / 60, int(clock) % 60], 14, on.tint.ink, 1.0)
	var spot: Rect2 = parts.kettle
	on.box(spot, Color(on.tint.panel, 0.55), Color(on.tint.ink, 0.2))
	if on.focused("kettle"):
		on.box(spot, Color.TRANSPARENT, on.tint.ink, 3)
	var big := minf(spot.size.x / 3.0, (spot.size.y - 26) / 2.3)
	var at := Vector2(spot.get_center().x - big * 0.15, spot.get_center().y - 4)
	Art.flame(on, at + Vector2(0, big * 1.05), big * (1.2 + minf(1.0, rate() / 500.0) * 0.4))
	Art.kettle(on, at, big * (1.0 - 0.06 * _puff / 0.15), on.tint.kettle, Color("9fc8dd"), clampf(brewed / goal(), 0.15, 0.9), -0.05 * _puff / 0.15)
	if _puff > 0.0 or rate() > 0.0:
		Art.steam(on, at + Vector2(1.32, -0.6) * big, big * 0.55, 1.6 if _puff > 0.0 else 0.8)
	for pop in _pops:
		on.words(Rect2(at + Vector2(pop.x - 40, -big * 0.9 - pop.age * 40.0), Vector2(80, 22)), pop.text, 17, Color(on.tint.steam, 1.0 - pop.age), 0.5)
	on.words(Rect2(spot.position.x + 6, spot.end.y - 24, spot.size.x - 12, 20), "Tap, or hold", 15, on.tint.ink, 0.5)
	_draw_shop()


func _draw_shop() -> void:
	var machines: Dictionary = Variations.rule("machines")
	var all := names()
	var best := -1
	var soonest := INF
	for i in all.size():
		var pays := price(all[i]) / maxf(0.001, float(machines[all[i]].get("brews", 0)))
		var waits := maxf(0.0, price(all[i]) - cups) / maxf(1.0, rate() + tap_gain() * 3.0)
		if pays + waits < soonest and waits < 90.0:
			soonest = pays + waits
			best = i
	for i in all.size():
		var machine: String = all[i]
		var rect := _card(i)
		var cost := price(machine)
		var can := cups >= cost
		on.box(rect, on.tint.card if can else on.tint.card.lerp(on.tint.panel, 0.6), on.tint.good if can else Color(on.tint.ink, 0.22), 2.0 if can else 1.2)
		if on.focused("machine%d" % i):
			on.box(rect.grow(1), Color.TRANSPARENT, on.tint.ink, 3)
		var inside := rect.grow_individual(-8, -3, -8, -3)
		var ink: Color = on.tint.ink if can else Color(on.tint.ink, 0.8)
		var left := inside.size.x * 0.58
		var top := inside.size.y * 0.5
		var brews := float(machines[machine].get("brews", 0))
		on.words(Rect2(inside.position, Vector2(left, top)), "%s ×%d" % [machine.capitalize(), int(owned.get(machine, 0))], 17, ink, 0.0, 0.6)
		on.words(Rect2(inside.position + Vector2(0, top), Vector2(left, top - 5)), "+%s a second" % short(brews), 13.5, ink, 0.0, 0.3)
		on.words(Rect2(inside.position + Vector2(left, 0), Vector2(inside.size.x - left, top)), "%s cups" % exact(cost), 17, ink, 1.0, 0.6)
		var pays := cost / maxf(0.001, brews)
		on.words(Rect2(inside.position + Vector2(left, top), Vector2(inside.size.x - left, top - 5)), "%s in %d s" % ["Best buy: pays back" if i == best else "Pays back", int(ceil(pays))], 13, on.tint.good if i == best else ink, 1.0, 0.3)
		if not can:
			on.meter(Rect2(rect.position.x + 8, rect.end.y - 6, rect.size.x - 16, 3.5), cups / cost, on.tint.steam)
