extends Control
## The squares, with a ruler above them and the rows' names beside them. A
## finger paints: whatever its first square becomes, the rest of the drag does
## the same.

const Tune := preload("tune.gd")

var desk: Control
var kit: RefCounted
var first := 0               # the first step on show
var shown := 16
var side := 56.0             # how wide the names are
var ruler := 18.0
var here := -1               # the step being heard on this pattern, or -1
var cursor := Vector2i(-1, -1)   # for keys: column, row
var _finger := -1
var _to := 0
var _last := Vector2.ZERO


func cell(row: int, step: int) -> Rect2:
	var wide := (size.x - side) / shown
	var tall := (size.y - ruler) / maxi(1, desk.rows.size())
	return Rect2(side + wide * (step - first), ruler + tall * row, wide, tall)


func _at(point: Vector2) -> Vector2i:
	if point.x < side or point.y < ruler or point.x >= size.x or point.y >= size.y:
		return Vector2i(-1, -1)
	return Vector2i(first + int((point.x - side) / (size.x - side) * shown), int((point.y - ruler) / (size.y - ruler) * desk.rows.size()))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			var at := _at(event.position)
			if at.x >= 0:
				if not desk.may_paint(at.y):
					return
				_finger = event.index
				_last = event.position
				desk.begin_change()
				_to = 0 if desk.level(at.y, at.x) == desk.pen else desk.pen
				desk.paint(at.y, at.x, _to)
			elif event.position.x < side and event.position.y > ruler:
				desk.open_row(clampi(int((event.position.y - ruler) / (size.y - ruler) * desk.rows.size()), 0, desk.rows.size() - 1))
		elif not event.pressed and event.index == _finger:
			let_go()
	elif event is InputEventScreenDrag and event.index == _finger:
		var hops := maxi(1, int(event.position.distance_to(_last) / (8 * kit.unit)))
		for i in hops:
			var at := _at(_last.lerp(event.position, (i + 1.0) / hops))
			if at.x >= 0 and desk.may_paint(at.y, false) and desk.level(at.y, at.x) != _to:
				desk.paint(at.y, at.x, _to)
		_last = event.position


func let_go() -> void:
	if _finger != -1:
		_finger = -1
		desk.end_change()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var unit: float = kit.unit
	var gap := 1.5 * unit
	for step in range(first, first + shown):
		var box := cell(0, step)
		var on_beat := step % 4 == 0
		if on_beat or shown <= 8:
			draw_string(font, Vector2(box.position.x, ruler - 5 * unit), str(step / 4 + 1) if on_beat else "·", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, roundi(12 * unit), Color(kit.ink, 0.95 if on_beat else 0.5))
		if step == here:
			draw_rect(Rect2(box.position.x + gap, ruler - 3 * unit, box.size.x - gap * 2, 3 * unit), kit.ink)
	for row in desk.rows.size():
		var rule: Dictionary = desk.rows[row]
		var band: Dictionary = desk.tune.rows[row]
		var colour := Color(str(rule.get("colour", "f0ecfa")))
		var quiet: bool = band.mute if desk.band.solo < 0 else desk.band.solo != row
		var usable: bool = desk.may_paint(row, false)
		var box := cell(row, first)
		var label := Rect2(0, box.position.y, side - 3 * unit, box.size.y).grow(-gap)
		draw_rect(label, Color(colour, 0.12 if quiet or not usable else 0.3))
		draw_rect(Rect2(label.position, Vector2(3 * unit, label.size.y)), Color(colour, 0.4 if quiet else 1.0))
		draw_string(font, Vector2(label.position.x + 6 * unit, label.get_center().y - 1 * unit), desk.row_name(row), HORIZONTAL_ALIGNMENT_LEFT, label.size.x - 7 * unit, roundi(14 * unit), Color(kit.ink, 0.5 if quiet else 1.0))
		draw_string(font, Vector2(label.position.x + 6 * unit, label.get_center().y + 12 * unit), "muted" if quiet else str(band.voice), HORIZONTAL_ALIGNMENT_LEFT, label.size.x - 7 * unit, roundi(11 * unit), Color(kit.ink, 0.75))
		for step in range(first, first + shown):
			var rect := cell(row, step).grow(-gap)
			var shade: Color = desk.tint.beat if (step / 4) % 2 == 0 else desk.tint.cell
			if step == here:
				shade = shade.lightened(0.15)
			if not usable:
				shade = Color(shade, 0.35)
			draw_rect(rect, shade)
			var level: int = desk.level(row, step)
			if level > 0:
				var lit := colour.lightened(0.45) if step == here and not quiet else colour
				if quiet:
					lit = Color(colour, 0.35)
				# Loudness is a size as well as a shade: small, whole, whole with a frame.
				if level == 1:
					draw_rect(rect.grow(-minf(rect.size.x, rect.size.y) * 0.25), Color(lit, lit.a * 0.8))
				else:
					draw_rect(rect, lit)
				if level == 3:
					draw_rect(rect.grow(-2 * unit), kit.ink, false, 2.5 * unit)
			if desk.is_hint(row, step):
				draw_rect(rect.grow(-3 * unit), Color(kit.ink, 0.8), false, 1.5 * unit)
			if cursor == Vector2i(step, row):
				draw_rect(rect, kit.ink, false, 3 * unit)
