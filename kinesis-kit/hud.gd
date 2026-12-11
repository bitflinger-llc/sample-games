extends Control
## What is on screen while playing: Strain, who you are, what is in the two
## slots, the next thing on the Planner, a prompt when something can be
## used, and passing remarks.

const Students := preload("res://layers/kinesis-kit/students.gd")
const Skills := preload("res://layers/kinesis-kit/skills.gd")

var controls: CanvasLayer
var player: CharacterBody3D
var objective := ""
var prompt := ""
## The other students in the room: [{id, strain}], next to swap to first.
var others: Array = []
## What is in slot A and slot B, by name. "" is an empty slot.
var slots: Array = ["Excite", "Draw"]
var _toast := ""
var _toast_left := 0.0
var _flash_left := 0.0
var _chime: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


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
	queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var font := ThemeDB.fallback_font
	var student: Dictionary = player.student
	# Clear of a phone's rounded corners and notch.
	var at := Vector2(maxf(36.0, size.x * 0.035), 30.0)
	draw_string(font, at + Vector2(0, 20), str(student.get("short", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Jewel.PEARL)
	draw_string(font, at + Vector2(0, 62), "Strain", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Jewel.PEARL, 0.6))
	var bar := Rect2(at + Vector2(0, 30), Vector2(240, 13))
	var full: float = clampf(player.strain / player.STRAIN_CAP, 0.0, 1.0)
	draw_rect(bar, Color(Jewel.INK, 0.9))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * full, bar.size.y)), Jewel.CITRINE.lerp(Jewel.RUBY, smoothstep(0.55, 0.95, full)))
	draw_rect(bar, Color(Jewel.PEARL, 0.7), false, 2.0)
	var every := Skills.all()
	if player.last_skill.ago < 0.9 and player.last_skill.id != "":
		var cast := str(every.get(player.last_skill.id, {}).get("name", ""))
		_pill(cast if player.last_skill.hit else cast + ": nothing to take it", Vector2(size.x / 2.0, size.y * 0.62), Color(Jewel.PEARL, 1.0 - player.last_skill.ago))
	# Who else is here. The first is who Swap would make you.
	for i in others.size():
		var other: Dictionary = Students.get_student(str(others[i].id))
		var row := at + Vector2(0, 100 + i * 30)
		var key := ""
		if i == 0 and controls.device != "touch":
			key = "Y  " if controls.device == "pad" else "F  "
		draw_string(font, row, key + str(other.get("short", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Jewel.PEARL, 0.9 if i == 0 else 0.6))
		var small := Rect2(row + Vector2(130, -11), Vector2(110, 7))
		draw_rect(small, Color(Jewel.INK, 0.9))
		draw_rect(Rect2(small.position, Vector2(small.size.x * clampf(float(others[i].strain) / 100.0, 0.0, 1.0), small.size.y)), Color(Jewel.CITRINE, 0.8))
		draw_rect(small, Color(Jewel.PEARL, 0.4), false, 1.0)
	if objective != "":
		draw_string(font, Vector2(0, 50), objective, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(Jewel.PEARL, 0.85))
	if prompt != "" and controls.device != "touch":
		var key := "X" if controls.device == "pad" else "E"
		_pill("%s  %s" % [key, prompt], Vector2(size.x / 2.0, size.y - 70.0), Jewel.PEARL)
	if _toast_left > 0.0:
		_pill(_toast, Vector2(size.x / 2.0, 104.0), Color(Jewel.PEARL, minf(1.0, _toast_left)))
	if controls.device != "touch":
		_slots()
	_reticle()


## The two slots, bottom right, each with the key or button that uses it.
## On a touch screen the buttons themselves say what they hold.
func _slots() -> void:
	var font := ThemeDB.fallback_font
	var keys := ["RT", "LT"] if controls.device == "pad" else ["J", "K"]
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


## A ring on whatever is targeted, an arc that fills as the routine sets,
## and a small gauge of how warm or cold the thing is.
func _reticle() -> void:
	var target: Node3D = player.target
	if target == null or not is_instance_valid(target) or player.locked:
		return
	var at: Vector3 = target.anchor_point()
	if player.camera.is_position_behind(at):
		return
	var spot: Vector2 = player.camera.unproject_position(at)
	var tint := Jewel.PEARL
	if player.casting > 0:
		tint = Jewel.CITRINE
	elif player.casting < 0:
		tint = Jewel.AQUA
	draw_arc(spot, 24.0, 0, TAU, 40, Color(tint, 0.9 if player.casting != 0 else 0.55), 2.5, true)
	if player.casting != 0:
		draw_arc(spot, 32.0, -PI / 2.0, -PI / 2.0 + TAU * player.set_fraction(), 40, tint, 4.0, true)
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
	draw_rect(gauge, Color(Jewel.INK, 0.8))
	if heat > 0.0:
		draw_rect(Rect2(gauge.position + Vector2(30, 0), Vector2(30 * heat, 6)), Jewel.CITRINE.lerp(Jewel.RUBY, heat))
	elif heat < 0.0:
		draw_rect(Rect2(gauge.position + Vector2(30 + 30 * heat, 0), Vector2(-30 * heat, 6)), Jewel.AQUA)
	draw_line(gauge.position + Vector2(30, -2), gauge.position + Vector2(30, 8), Jewel.PEARL, 1.5)


func _pill(text: String, centre: Vector2, colour: Color) -> void:
	var font := ThemeDB.fallback_font
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 36.0
	var box := Rect2(centre - Vector2(wide / 2.0, 19), Vector2(wide, 38))
	draw_rect(box, Color(Jewel.INK, 0.85 * colour.a))
	draw_string(font, box.position + Vector2(18, 26), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, colour)
