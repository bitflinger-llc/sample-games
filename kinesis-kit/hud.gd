extends Control
## What is on screen while playing: Strain, who you are, what is in the two
## slots, the next thing on the Planner, a prompt when something can be
## used, and passing remarks.

const Students := preload("res://layers/kinesis-kit/students.gd")
const Skills := preload("res://layers/kinesis-kit/skills.gd")
const Ui := preload("res://layers/kinesis-kit/ui.gd")
## Strain past which it says so, out of 100.
const WARN := 70.0

var controls: CanvasLayer
var player: CharacterBody3D
var objective := ""
## A line under the objective: how things stand with it here.
var detail := ""
## A table a room wants shown: see _panel.
var panel: Dictionary = {}
var prompt := ""
## Places worth finding, by name: [{text, at}]. Each is named on the screen
## where it is, or an arrow says which way.
var signs: Array = []
## Something worth knowing about where the student is standing.
var tip := ""
## True while someone is talking or a menu is open.
var hushed := false
## The other students in the room: [{id, strain}], next to swap to first.
var others: Array = []
## What is in slot A and slot B, by name. "" is an empty slot.
var slots: Array = ["Excite", "Draw"]
## Where everything drawn this frame went, by what it is. Whatever is drawn
## later keeps clear of what is already here.
var placed: Dictionary = {}
## Where the student is on the screen. Words about other things keep off them.
var _student := Rect2()
## Clear of the student's own box on the left, and of Pause on the right.
var _left := 0.0
var _right := 0.0
var _toast := ""
var _toast_left := 0.0
var _beat := 0.0
var _saved := ""
var _saved_left := 0.0
var _flash_left := 0.0
var _chime: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## A place was written to the save: a word in the corner, and no more.
func saved(label: String) -> void:
	_saved = "Checkpoint saved: %s" % label
	_saved_left = 2.5


func toast(text: String, seconds := 3.5) -> void:
	_toast = text
	_toast_left = seconds


## Pulses both slots and plays a short two-note chime, to say what is in
## them has just changed.
func flash_slots() -> void:
	_flash_left = 1.2
	if controls != null:
		controls.slot_flash = 1.2
	if _chime == null:
		_chime = AudioStreamPlayer.new()
		_chime.stream = _make_chime()
		_chime.volume_db = -10.0
		add_child(_chime)
	_chime.play()


## Two soft notes, a fifth apart, made here rather than shipped as a file.
static func _make_chime() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var notes := [[660.0, 0.0], [990.0, 0.09]]
	var length := int(rate * 0.42)
	data.resize(length * 2)
	for i in length:
		var t := float(i) / rate
		var v := 0.0
		for note in notes:
			var since: float = t - float(note[1])
			if since >= 0.0:
				v += sin(TAU * float(note[0]) * since) * exp(-since * 9.0) * 0.4
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _process(delta: float) -> void:
	_toast_left = maxf(0.0, _toast_left - delta)
	_flash_left = maxf(0.0, _flash_left - delta)
	_saved_left = maxf(0.0, _saved_left - delta)
	_beat += delta
	queue_redraw()


func _draw() -> void:
	# A reader needs the screen: while someone is talking, none of this is
	# drawn under them.
	placed.clear()
	_student = Rect2()
	if player == null or not is_instance_valid(player) or hushed:
		return
	var font := ThemeDB.fallback_font
	var big := Ui.grow(self, controls)
	var student: Dictionary = player.student
	# Clear of a phone's rounded corners and notch.
	var at := Vector2(maxf(36.0, size.x * 0.035), 24.0)
	var short := str(student.get("short", ""))
	var full: float = clampf(player.strain / player.STRAIN_CAP, 0.0, 1.0)
	var tired := full * 100.0 >= WARN
	var letters := int(16 * big)
	var warn := ("Getting strained. %s" % ("Swap to give %s a rest." % short if not others.is_empty() else "Let go and rest a moment.")) if tired else ""
	var under := 60.0 + letters + (Ui.tall(warn, 300.0, letters) + 4.0 if tired else 0.0)
	var step := letters * 1.65
	# On a dark strip, so it reads against a bright window.
	var mine := Rect2(at - Vector2(12, 8), Vector2(320.0 if tired or big > 1.0 else 268.0, under + 12.0 + others.size() * step))
	draw_rect(mine, Color(Jewel.INK, 0.6))
	placed["you"] = mine
	_left = mine.end.x + 12.0
	_right = 12.0
	var zones: Array = controls.zones()
	for i in zones.size():
		placed["button-%d" % i] = zones[i]
		if i == 0:
			_right = size.x - (zones[i] as Rect2).position.x + 12.0
	if controls.device != "touch":
		_slots()
	draw_string(font, at + Vector2(0, 22), short, HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * minf(big, 1.2)), Jewel.PEARL)
	var bar := Rect2(at + Vector2(0, 34), Vector2(240, 14))
	draw_rect(bar, Color(Jewel.INK, 0.9))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * full, bar.size.y)), Jewel.CITRINE.lerp(Jewel.RUBY, smoothstep(0.55, 0.95, full)))
	# A tick where it starts to matter, and a frame that beats past it.
	draw_line(bar.position + Vector2(bar.size.x * WARN / 100.0, -3), bar.position + Vector2(bar.size.x * WARN / 100.0, 17), Color(Jewel.PEARL, 0.8), 2.0)
	var beat := 0.5 + 0.5 * sin(_beat * 7.0) if tired else 0.0
	draw_rect(bar.grow(3.0 * beat), Color(Jewel.PEARL, 0.7 + 0.3 * beat), false, 2.0 + beat)
	draw_string(font, at + Vector2(0, 52 + letters), "Strain %d%%" % int(round(full * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(Jewel.PEARL, 1.0 if tired else 0.75))
	Ui.write(self, warn, at + Vector2(0, 60.0 + letters), 300.0, letters, Jewel.CITRINE.lightened(0.25))
	# Who else is here. The first is who Swap would make you.
	for i in others.size():
		var other: Dictionary = Students.get_student(str(others[i].id))
		var row := at + Vector2(0, under + letters + i * step)
		var key := ""
		if i == 0 and controls.device != "touch":
			key = controls.button_name("swap") + "  "
		draw_string(font, row, key + str(other.get("short", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * big), Color(Jewel.PEARL, 0.9 if i == 0 else 0.65))
		var small := Rect2(row + Vector2(118 * big, -10), Vector2(90, 7))
		draw_rect(small, Color(Jewel.INK, 0.9))
		draw_rect(Rect2(small.position, Vector2(small.size.x * clampf(float(others[i].strain) / 100.0, 0.0, 1.0), small.size.y)), Color(Jewel.CITRINE, 0.8))
		draw_rect(small, Color(Jewel.PEARL, 0.4), false, 1.0)
	# What to do next, with how far along it is, top middle.
	var top := 24.0
	if objective != "":
		top += _lines(objective, top, int(20 * minf(big, 1.25)), Color(Jewel.PEARL, 0.95), 2)
		if detail != "":
			top += _lines(detail, top, int(16 * big), Color(Jewel.PEARL, 0.8), 2)
	if not panel.is_empty():
		top = _panel(top + 8.0)
	if _toast_left > 0.0:
		_pill("toast", _toast, Vector2(_middle(520.0), top + 14.0), Color(Jewel.PEARL, minf(1.0, _toast_left)), true, 20, minf(760.0, _room()))
	if prompt != "" and controls.device != "touch":
		_pill("prompt", "%s  %s" % [controls.button_name("use"), prompt], Vector2(size.x / 2.0, size.y - 56.0), Jewel.PEARL)
	elif tip != "":
		_pill("prompt", tip, Vector2(size.x / 2.0, size.y - 56.0), Jewel.PEARL, false, 20, 520.0)
	var every := Skills.all()
	if player.last_skill.ago < 0.9 and player.last_skill.id != "" and player.last_skill.hit:
		_pill("skill", str(every.get(player.last_skill.id, {}).get("name", "")), Vector2(size.x / 2.0, size.y * 0.62), Color(Jewel.PEARL, 1.0 - player.last_skill.ago))
	_student = _where_student()
	_reticle()
	_speech()
	_signs()
	if _saved_left > 0.0:
		# In its own corner, which nothing else is put in.
		draw_string(font, Vector2(at.x, size.y - 22.0), _saved, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * big), Color(Jewel.PEARL, 0.75 * minf(1.0, _saved_left)))


## How wide something at the top can be, between the two corners.
func _room() -> float:
	return maxf(280.0, size.x - _left - _right)


## Where the middle of something `wide` goes at the top: the middle of the
## screen, or as near to it as leaves the corners clear.
func _middle(wide: float) -> float:
	return clampf(size.x / 2.0, minf(_left + wide / 2.0, size.x / 2.0 + _left / 2.0), maxf(size.x / 2.0, size.x - _right - wide / 2.0)) if wide <= _room() else (_left + size.x - _right) / 2.0


## A line or two in the middle at the top, on a dark strip so it reads over
## any room. Returns how tall it came out.
func _lines(text: String, top: float, letters: int, colour: Color, most: int) -> float:
	# Between the student's name on one side and Pause on the other.
	var wide := minf(_room() - 28.0, 620.0)
	var tall := Ui.tall(text, wide, letters, most)
	var across := minf(ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x, wide) + 28.0
	var middle := _middle(across)
	var box := Rect2(middle - across / 2.0, top - 3.0, across, tall + 6.0)
	placed["goal"] = box.merge(placed.goal) if placed.has("goal") else box
	draw_rect(box, Color(Jewel.INK, 0.6))
	Ui.write(self, text, Vector2(middle - wide / 2.0, top), wide, letters, colour, HORIZONTAL_ALIGNMENT_CENTER, most)
	return tall + 6.0


## A small table a room asks for: {title, rows: [{name, mark, text, extra,
## good, alert}], foot}. Marks and words carry it. Colour only helps.
func _panel(top: float) -> float:
	var font := ThemeDB.fallback_font
	var letters := int(16 * minf(Ui.grow(self, controls), 1.25))
	var rows: Array = panel.get("rows", [])
	var wide := minf(420.0 * letters / 16.0, _room())
	var each := letters + 9.0
	var foot := str(panel.get("foot", ""))
	var foot_tall := Ui.tall(foot, wide - 24.0, letters)
	var box := Rect2(_middle(wide) - wide / 2.0, top, wide, rows.size() * each + foot_tall + 16.0)
	placed["panel"] = box
	draw_rect(box, Color(Jewel.INK, 0.82))
	draw_rect(box, Color(Jewel.PEARL, 0.4), false, 1.5)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var line := Rect2(box.position + Vector2(4, 5 + i * each), Vector2(wide - 8, each))
		if bool(row.get("alert", false)):
			draw_rect(line, Color(Jewel.RUBY, 0.35))
			draw_rect(line, Color(Jewel.PEARL, 0.8), false, 1.5)
		var base := line.position + Vector2(8, letters + 2.0)
		var colour := Jewel.EMERALD.lightened(0.45) if bool(row.get("good", false)) else Jewel.PEARL
		draw_string(font, base, str(row.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, wide * 0.3, letters, Jewel.PEARL)
		_mark(str(row.get("mark", "")), base + Vector2(wide * 0.32, -letters * 0.36), letters * 0.42, colour)
		draw_string(font, base + Vector2(wide * 0.38, 0), str(row.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, wide * 0.3, letters, colour)
		draw_string(font, base + Vector2(wide * 0.68, 0), str(row.get("extra", "")), HORIZONTAL_ALIGNMENT_LEFT, wide * 0.3, letters, Color(Jewel.PEARL, 0.9))
	Ui.write(self, foot, Vector2(box.position.x + 12.0, box.position.y + 7.0 + rows.size() * each), wide - 24.0, letters, Jewel.CITRINE.lightened(0.3))
	return box.end.y + 4.0


## An arrow up or down, or a tick, drawn so no font has to have one.
func _mark(kind: String, at: Vector2, r: float, colour: Color) -> void:
	match kind:
		"up", "down":
			var way := -1.0 if kind == "up" else 1.0
			draw_line(at + Vector2(0, -r * way), at + Vector2(0, r * way), colour, 2.5)
			draw_line(at + Vector2(0, r * way), at + Vector2(-r * 0.7, r * 0.2 * way), colour, 2.5)
			draw_line(at + Vector2(0, r * way), at + Vector2(r * 0.7, r * 0.2 * way), colour, 2.5)
		"tick":
			draw_line(at + Vector2(-r * 0.8, 0), at + Vector2(-r * 0.2, r * 0.7), colour, 2.5)
			draw_line(at + Vector2(-r * 0.2, r * 0.7), at + Vector2(r * 0.9, -r * 0.7), colour, 2.5)


## The two slots, bottom right, each with the key or button that uses it.
## On a touch screen the buttons themselves say what they hold.
func _slots() -> void:
	var font := ThemeDB.fallback_font
	var keys := [controls.button_name("slot_a"), controls.button_name("slot_b")]
	# What changes them is a button of its own, and nobody finds it in a menu.
	var how := "%s  Change slots" % controls.button_name("routines")
	var letters := int(15 * minf(Ui.grow(self, controls), 1.25))
	var long := font.get_string_size(how, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 20.0
	var strip := Rect2(size.x - 30.0 - long, size.y - 86.0 - letters - 10.0, long, letters + 10.0)
	draw_rect(strip, Color(Jewel.INK, 0.7))
	draw_string(font, strip.position + Vector2(10, letters + 2.0), how, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, Color(Jewel.PEARL, 0.9))
	placed["slots"] = Rect2(size.x - 396.0, size.y - 78.0, 366.0, 46.0)
	placed["slots-how"] = strip
	for slot in 2:
		var box := Rect2(size.x - 396.0 + slot * 190.0, size.y - 78.0, 176.0, 46.0)
		var word := str(slots[slot])
		draw_rect(box, Color(Jewel.INK, 0.8))
		var tint := Jewel.CITRINE if word == "Excite" else (Jewel.AQUA if word == "Draw" else Jewel.AMETHYST.lightened(0.35))
		draw_rect(box, Color(tint, 0.9 if word != "" else 0.35), false, 2.0)
		if _flash_left > 0.0:
			# A frame that swells out and fades: these just changed.
			var grow := 1.0 - _flash_left / 1.2
			draw_rect(box.grow(3.0 + 10.0 * grow), Color(Jewel.PEARL, 0.9 * (1.0 - grow)), false, 3.0)
		draw_string(font, box.position + Vector2(12, 30), keys[slot], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Jewel.CITRINE, 0.9))
		draw_string(font, box.position + Vector2(48, 31), word if word != "" else "empty", HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 56.0, 20, Color(Jewel.PEARL, 1.0 if word != "" else 0.35))


## A ring on whatever is targeted with its name beside it, an arc that fills
## as the routine sets, and a small gauge of how warm or cold the thing is.
## One the player picked has brackets round it as well. When the thing is
## off the screen, or behind what is written on it, an arrow points to it.
func _reticle() -> void:
	var target: Node3D = player.target if is_instance_valid(player.target) else null
	var note := ""
	if float(player.aim_note.left) > 0.0:
		note = str(player.aim_note.text)
		var about := str(player.aim_note.get("about", ""))
		if about != "":
			# "Target out of range" says less than "Feed valve: Out of range".
			note = note.trim_prefix("Target ")
			note = "%s: %s" % [_named(about), note[0].to_upper() + note.substr(1)]
	if player.locked:
		return
	if target == null or player.camera.is_position_behind(target.anchor_point()):
		if note != "":
			_pill("aim", note, Vector2(size.x / 2.0, size.y * 0.55), Jewel.PEARL)
		return
	var says := _named(str(target.title))
	if player.casting != 0:
		says = "%s: %s" % ["Excite" if player.casting > 0 else "Draw", str(target.title)]
	elif target.steadied > 0.0:
		says += ", steady %ds" % ceili(target.steadied)
	elif target.state != "ambient":
		says += ", %s" % target.state
	if note != "":
		says = note
	var spot: Vector2 = player.camera.unproject_position(target.anchor_point())
	var tint := Jewel.PEARL
	if player.casting > 0:
		tint = Jewel.CITRINE
	elif player.casting < 0:
		tint = Jewel.AQUA
	var ring := Rect2(spot - Vector2(34, 34), Vector2(68, 84))
	if not _clear(ring):
		_point_to("ring", "aim", spot, says, tint)
		return
	placed["ring"] = ring
	# Dark under light, so the ring shows on a bright window and a dark wall.
	draw_arc(spot, 24.0, 0, TAU, 40, Color(Jewel.INK, 0.75), 6.5, true)
	draw_arc(spot, 24.0, 0, TAU, 40, Color(tint, 1.0 if player.casting != 0 or player.picked else 0.75), 2.5, true)
	if player.casting != 0:
		draw_arc(spot, 32.0, -PI / 2.0, -PI / 2.0 + TAU * player.set_fraction(), 40, tint, 4.0, true)
	if player.picked:
		for turn in 4:
			var corner := Vector2(1, 1).rotated(PI / 2.0 * turn) * 27.0
			for along in [Vector2(corner.x, 0), Vector2(0, corner.y)]:
				var tip_at: Vector2 = spot + corner - along * 0.35
				draw_line(spot + corner, tip_at, Color(Jewel.INK, 0.8), 6.0)
				draw_line(spot + corner, tip_at, Jewel.PEARL, 3.0)
	# What a thing that fights has left, as pips.
	if target.has_method("pips"):
		var left: Vector2i = target.pips()
		for i in left.y:
			var pip := Rect2(spot + Vector2(-left.y * 7.0 + i * 14.0 + 2.0, -48), Vector2(10, 6))
			draw_rect(pip, Color(Jewel.INK, 0.8))
			if i < left.x:
				draw_rect(pip.grow(-1.0), Jewel.RUBY)
	var heat: float = target.heat
	var gauge := Rect2(spot + Vector2(-30, 42), Vector2(60, 6))
	draw_rect(gauge.grow(1.5), Color(Jewel.INK, 0.8))
	if heat > 0.0:
		draw_rect(Rect2(gauge.position + Vector2(30, 0), Vector2(30 * heat, 6)), Jewel.CITRINE.lerp(Jewel.RUBY, heat))
	elif heat < 0.0:
		draw_rect(Rect2(gauge.position + Vector2(30 + 30 * heat, 0), Vector2(-30 * heat, 6)), Jewel.AQUA)
	draw_line(gauge.position + Vector2(30, -2), gauge.position + Vector2(30, 8), Jewel.PEARL, 1.5)
	_pill("aim", says, spot + Vector2(0, 74), Jewel.PEARL, false, 16)


static func _named(title: String) -> String:
	return title if title == "" else title[0].to_upper() + title.substr(1)


## An arrow, as near to `spot` as there is a clear place for it, and what it
## points at.
func _point_to(what: String, name_it: String, spot: Vector2, says: String, tint: Color) -> void:
	var middle := size * Vector2(0.5, 0.55)
	var at := spot
	for i in 41:
		at = spot.lerp(middle, i / 40.0)
		if _clear(Rect2(at - Vector2(26, 26), Vector2(52, 52))):
			break
	var way := (spot - at).normalized() if spot.distance_to(at) > 1.0 else Vector2.UP
	var across := way.orthogonal()
	var head := PackedVector2Array([at + way * 20.0, at - way * 12.0 + across * 15.0, at - way * 12.0 - across * 15.0])
	draw_colored_polygon(PackedVector2Array([at + way * 27.0, at - way * 17.0 + across * 21.0, at - way * 17.0 - across * 21.0]), Color(Jewel.INK, 0.8))
	draw_colored_polygon(head, tint)
	placed[what] = Rect2(at - Vector2(26, 26), Vector2(52, 52))
	_pill(name_it, says, at + Vector2(0, 46), Jewel.PEARL, false, 16)


## What the Ushers, droids and rivals nearby are saying, over their heads or
## as near as there is room. Someone out of the picture is named.
func _speech() -> void:
	var talking := []
	for one: Node3D in get_tree().get_nodes_in_group("usher") + get_tree().get_nodes_in_group("rival"):
		var words: Dictionary = one.words() if one.has_method("words") and one.is_inside_tree() else {}
		if not words.is_empty():
			words["far"] = one.global_position.distance_to(player.global_position)
			talking.append(words)
	talking.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	for i in mini(talking.size(), 2):
		var words: Dictionary = talking[i]
		var behind: bool = player.camera.is_position_behind(words.at)
		var spot: Vector2 = Vector2(size.x / 2.0, size.y * 0.7) if behind else player.camera.unproject_position(words.at)
		var out := behind or not Rect2(Vector2.ZERO, size).has_point(spot)
		var box := _pill("speech-%d" % i, ("%s: %s" % [_named(str(words.who)), words.text]) if out else str(words.text), spot, Jewel.PEARL, false, 18, 420.0)
		if not out and box.has_area() and not box.grow(6.0).has_point(spot):
			# A line back to whoever it is, if the words had to move.
			var from := Vector2(clampf(spot.x, box.position.x + 12.0, box.end.x - 12.0), box.end.y if spot.y > box.get_center().y else box.position.y)
			if from.distance_to(spot) < 160.0:
				draw_line(from, spot, Color(Jewel.INK, 0.8), 5.0)
				draw_line(from, spot, Color(Jewel.PEARL, 0.8), 2.0)


func _where_student() -> Rect2:
	var camera: Camera3D = player.camera
	var head: Vector3 = player.global_position + Vector3(0, 1.85, 0)
	if camera.is_position_behind(head) or camera.is_position_behind(player.global_position):
		return Rect2()
	var top := camera.unproject_position(head)
	var foot := camera.unproject_position(player.global_position)
	var half := maxf(24.0, absf(foot.y - top.y) * 0.2)
	return Rect2(minf(top.x, foot.x) - half, minf(top.y, foot.y), absf(top.x - foot.x) + half * 2.0, absf(foot.y - top.y))


func _signs() -> void:
	for i in signs.size():
		var at: Vector3 = signs[i].at
		if player.global_position.distance_to(at) < 1.0:
			# Standing at it: the prompt says so.
			continue
		var camera: Camera3D = player.camera
		if camera.is_position_behind(at):
			# Behind: the edge of the screen on the side it is nearer by.
			var side := signf((at - camera.global_position).dot(camera.global_basis.x))
			_point_to("sign-arrow-%d" % i, "sign-%d" % i, Vector2(size.x * (0.5 + side), size.y * 0.55), str(signs[i].text), Jewel.CITRINE)
			continue
		var spot := camera.unproject_position(at + Vector3(0, 1.5, 0))
		if Rect2(Vector2.ZERO, size).grow(-60.0).has_point(spot):
			_pill("sign-%d" % i, str(signs[i].text), spot, Jewel.CITRINE.lightened(0.3), false, 16)
		else:
			_point_to("sign-arrow-%d" % i, "sign-%d" % i, spot, str(signs[i].text), Jewel.CITRINE)


## Whether `box` is on the screen with nothing drawn there yet.
func _clear(box: Rect2) -> bool:
	if not Rect2(Vector2.ZERO, size).grow(-10.0).encloses(box):
		return false
	for what in placed:
		if (placed[what] as Rect2).grow(3.0).intersects(box):
			return false
	return true


## The place nearest `box` where all of it is on the screen and clear.
func _find_room(box: Rect2) -> Rect2:
	box.position = box.position.clamp(Vector2(12, 12), (size - box.size - Vector2(12, 12)).max(Vector2(12, 12)))
	if _clear(box) and not _student.intersects(box):
		return box
	var best := box
	var gap := INF
	# If there is nowhere that leaves the student clear as well, over them
	# is better than over other words.
	var worse := box
	var worse_gap := INF
	for down in range(-24, 25):
		for along in range(-14, 15):
			var way := Vector2(along * 36.0, down * 18.0)
			# Up or down is less of a move than off to one side.
			var far := absf(way.y) + absf(way.x) * 1.2
			var there := Rect2(box.position + way, box.size)
			var over := _student.intersects(there)
			if far >= (worse_gap if over else gap) or not _clear(there):
				continue
			if over:
				worse_gap = far
				worse = there
			else:
				gap = far
				best = there
	return best if gap < INF else worse


## Words on a dark strip, wrapped if they are long, never past the edge of
## the screen and never over anything drawn before them. `centre` is its
## middle, or with `hung` the middle of its top edge. Returns where it went.
func _pill(what: String, text: String, centre: Vector2, colour: Color, hung := false, letters := 20, most := 760.0) -> Rect2:
	var font := ThemeDB.fallback_font
	letters = int(letters * minf(Ui.grow(self, controls), 1.25))
	most = minf(size.x - 48.0, most)
	var wide := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x + 4.0, most - 32.0)
	var tall := Ui.tall(text, wide, letters)
	var box := _find_room(Rect2(centre - Vector2(wide / 2.0 + 16.0, 0.0 if hung else tall / 2.0 + 6.0), Vector2(wide + 32.0, tall + 12.0)))
	placed[what] = box
	draw_rect(box, Color(Jewel.INK, 0.85 * colour.a))
	Ui.write(self, text, box.position + Vector2(16, 6), wide, letters, colour, HORIZONTAL_ALIGNMENT_CENTER)
	return box
