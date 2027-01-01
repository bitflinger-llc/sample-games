extends Control
## The word being spelled, the seven tiles and the keys around them. Draws
## them, and says which one a finger is on. A thread runs from tile to tile.

signal tile_pressed(index: int)
signal pad_pressed(pad: String)

const SPREAD := 1.12              # from the middle tile to the others, in tiles
const PADS := {                   # name -> [caption, the key that does the same]
	"hint": ["Hint", "Tab"], "mix": ["Mix", "Space"], "clear": ["Clear", "Delete"],
	"back": ["Take back", "Backsp."], "enter": ["Enter", "Enter"],
}

var unit := 1.0
var letters: Array = []           # by tile
var spots: Array = []             # tile -> place in the ring; 0 is the middle
var used: Array = []              # tiles in the word, in order
var captions := {}                # pad -> caption, when it isn't the usual one
var hidden_pads: Array = []
var tint := {}
var tile_size := 0.0
var pads := {}                    # name -> Rect2
var word_box := Rect2()
var _centres: Array = []          # place -> centre
var _drawn: Array = []            # tile -> where it is drawn now
var _held := {}                   # finger -> the tile it is on, or -1
var _lit := ""                    # pad being pressed
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Places everything in the control's own size. `stacked` puts the keys in a
## row under the tiles; otherwise they stand on both sides.
func arrange(points_unit: float, stacked: bool) -> void:
	unit = points_unit
	var word_high := 40.0 * unit
	word_box = Rect2(0, 0, size.x, word_high)
	var gap := 6.0 * unit
	var room := Rect2(0, word_high + gap, size.x, size.y - word_high - gap)
	pads.clear()
	var order := ["hint", "mix", "clear", "back", "enter"].filter(func(pad: String) -> bool: return not pad in hidden_pads)
	if stacked:
		var high := 54.0 * unit
		var share := {"hint": 1.15, "mix": 0.8, "clear": 0.9, "back": 1.35, "enter": 1.2}
		var shares := 0.0
		for pad: String in order:
			shares += share[pad]
		var across := (room.size.x - gap * (order.size() + 1)) / shares
		var x := gap
		for pad: String in order:
			var w: float = across * share[pad]
			pads[pad] = Rect2(x, room.end.y - high - gap, w, high)
			x += w + gap
		room.size.y -= high + gap * 2.0
		tile_size = minf(room.size.y / (SPREAD * 2.0 + 1.0), (room.size.x - gap * 2.0) / (SPREAD * 1.732 + 1.0))
		tile_size = minf(tile_size, 84.0 * unit)
	else:
		var w := clampf(size.x * 0.222, 80.0 * unit, 104.0 * unit)
		tile_size = minf(room.size.y / (SPREAD * 2.0 + 1.0), (size.x - 2.0 * w - 26.0 * unit) / (SPREAD * 1.732 + 1.0))
		var left := order.filter(func(pad: String) -> bool: return pad in ["hint", "mix", "clear"])
		var high := minf(tile_size * (SPREAD * 2.0 + 1.0), room.size.y)
		var top := room.position.y + (room.size.y - high) / 2.0
		var each := (high - gap * (left.size() - 1)) / left.size()
		for i in left.size():
			pads[left[i]] = Rect2(gap, top + i * (each + gap), w, each)
		pads["back"] = Rect2(size.x - w - gap, top, w, high * 0.38)
		pads["enter"] = Rect2(size.x - w - gap, top + high * 0.38 + gap, w, high * 0.62 - gap)
	var middle := room.get_center()
	_centres = [middle]
	for i in 6:
		_centres.append(middle + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * tile_size * SPREAD)
	settle(true)


## Moves the tiles to their spots.
func settle(at_once: bool) -> void:
	if _tween != null:
		_tween.kill()
	if at_once or _drawn.size() != letters.size() or not is_inside_tree():
		_drawn = spots.map(func(spot: int) -> Vector2: return _centres[spot])
		queue_redraw()
		return
	var from := _drawn.duplicate()
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void:
		for i in _drawn.size():
			_drawn[i] = from[i].lerp(_centres[spots[i]], t)
		queue_redraw(), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func centre_of(tile: int) -> Vector2:
	return _centres[spots[tile]]


func tile_at(point: Vector2, reach: float) -> int:
	for i in letters.size():
		if centre_of(i).distance_to(point) <= tile_size * reach:
			return i
	return -1


## A finger went down, moved or came up. Points are in this control's space.
func finger_down(finger: int, point: Vector2) -> void:
	var tile := tile_at(point, 0.56)
	_held[finger] = tile
	if tile >= 0:
		tile_pressed.emit(tile)
		return
	for pad: String in pads:
		if pads[pad].has_point(point):
			_lit = pad
			queue_redraw()
			pad_pressed.emit(pad)
			return


## Sliding from tile to tile spells too. Only the heart of a tile counts, so a
## finger can pass between two of them, and back onto the one before to undo.
func finger_moved(finger: int, point: Vector2) -> void:
	if int(_held.get(finger, -1)) < 0:
		return
	var tile := tile_at(point, 0.36)
	if tile < 0 or tile == _held[finger]:
		return
	if not tile in used:
		_held[finger] = tile
		tile_pressed.emit(tile)
	elif used.size() > 1 and used[-2] == tile and used[-1] == _held[finger]:
		_held[finger] = tile
		tile_pressed.emit(used[-1])


func finger_up(finger: int) -> void:
	_held.erase(finger)
	if _lit != "":
		_lit = ""
		queue_redraw()


func forget_fingers() -> void:
	_held.clear()
	_lit = ""
	queue_redraw()


func caption_of(pad: String) -> String:
	return captions.get(pad, PADS[pad][0])


func _draw() -> void:
	var font := get_theme_default_font()
	# The word so far.
	var cell := minf(34.0 * unit, word_box.size.x / 8.0)
	var count := maxi(used.size(), 1)
	var x := word_box.get_center().x - cell * count / 2.0
	for i in count:
		var box := Rect2(x + i * cell + 2.0 * unit, word_box.position.y + 2.0 * unit, cell - 4.0 * unit, word_box.size.y - 4.0 * unit)
		draw_line(Vector2(box.position.x, box.end.y), box.end, tint.accent, 2.0 * unit)
		if i < used.size():
			_centred(font, letters[used[i]], box, int(28 * unit), tint.tile)
	for i in letters.size():
		_draw_tile(i)
	# The thread.
	if used.size() > 1:
		var line := PackedVector2Array(used.map(func(tile: int) -> Vector2: return _drawn[tile]))
		draw_polyline(line, Color(tint.accent, 0.55), 6.0 * unit, true)
	for i in letters.size():
		_centred(font, letters[i], Rect2(_drawn[i] - Vector2.ONE * tile_size / 2.0, Vector2.ONE * tile_size), int(tile_size * 0.56), Jewel.PEARL if i in used else Color("1d1736"))
	for pad: String in pads:
		var box: Rect2 = pads[pad]
		var base := Color("6a3fd0") if pad == "enter" else Color("3d3180")
		draw_style_box(_box(base.darkened(0.3) if _lit == pad else base, 11.0), box)
		var name_size := int(minf(18.0 * unit, (box.size.x - 8.0 * unit) / maxf(1.0, font.get_string_size(caption_of(pad), HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0)))
		name_size = maxi(name_size, int(15.0 * unit))
		var middle := box.get_center().y
		_centred(font, caption_of(pad), Rect2(box.position.x, middle - 21.0 * unit, box.size.x, 22.0 * unit), name_size, Jewel.PEARL)
		_centred(font, PADS[pad][1], Rect2(box.position.x, middle + 1.0 * unit, box.size.x, 20.0 * unit), int(15 * unit), Color("cfc6ee"))


func _draw_tile(i: int) -> void:
	var at: Vector2 = _drawn[i]
	var last: bool = not used.is_empty() and used[-1] == i
	var on := i in used
	var points := PackedVector2Array()
	for k in 8:
		points.append(at + Vector2.from_angle(TAU * (k + 0.5) / 8.0) * tile_size * 0.54)
	draw_colored_polygon(points, Color("2a2352") if on else tint.tile)
	if not on:
		# Facets: the top catches the light.
		draw_colored_polygon(PackedVector2Array([points[4], points[5], points[6], points[7], at + Vector2(0.3, -0.22) * tile_size, at + Vector2(-0.3, -0.22) * tile_size]), Color(1, 1, 1, 0.28))
		draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2], points[3], at + Vector2(-0.3, 0.26) * tile_size, at + Vector2(0.3, 0.26) * tile_size]), Color(0.1, 0.05, 0.3, 0.16))
	points.append(points[0])
	draw_polyline(points, tint.accent if on else Color(1, 1, 1, 0.5), (3.5 if last else 1.5) * unit, true)


func _box(colour: Color, round_by: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(int(round_by * unit))
	box.border_color = colour.lightened(0.25)
	box.border_width_top = int(maxf(1.0, 1.5 * unit))
	return box


func _centred(font: Font, words: String, box: Rect2, pixels: int, colour: Color) -> void:
	var y := box.get_center().y + (font.get_ascent(pixels) - font.get_descent(pixels)) / 2.0
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
	draw_string(font, Vector2(box.get_center().x - w / 2.0, y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, colour)
