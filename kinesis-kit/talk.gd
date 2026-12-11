extends Control
## A conversation: one line at a time along the bottom of the screen. Jump,
## Use or a tap finishes the line that is still appearing, then moves on.

signal finished

const SPEED := 52.0

var controls: CanvasLayer
var _lines: Array = []
var _at := 0
var _shown := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Each line is {"who": "Abe Falk", "text": "..."}; no "who" is narration.
## A speaker named in the rule `kinesis.faces` is shown beside the line.
func start(lines: Array) -> void:
	_lines = lines
	_at = 0
	_shown = 0.0
	visible = not lines.is_empty()
	if not visible:
		finished.emit()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_shown += SPEED * delta
	var text: String = _lines[_at].get("text", "")
	var tapped: bool = controls.take_tap() != null
	if controls.take("jump") or controls.take("use") or tapped:
		if _shown < text.length():
			_shown = text.length()
		else:
			_at += 1
			_shown = 0.0
			if _at >= _lines.size():
				visible = false
				finished.emit()
				return
	queue_redraw()


func _draw() -> void:
	if _at >= _lines.size():
		return
	var line: Dictionary = _lines[_at]
	var who: String = line.get("who", "")
	var text: String = line.get("text", "")
	var font := ThemeDB.fallback_font
	var width := minf(size.x - 120.0, 980.0)
	var box := Rect2((size.x - width) / 2.0, size.y - 196.0, width, 156.0)
	draw_rect(box, Color(Jewel.INK, 0.93))
	draw_rect(box, Color(Jewel.PEARL, 0.5), false, 2.0)
	var colour := Jewel.PEARL
	var faces: Variant = Variations.rule("kinesis.faces", {})
	if faces is Dictionary and faces.get(who) is Texture2D:
		var face := Rect2(box.position + Vector2(-34, -250), Vector2(236, 236))
		draw_rect(face.grow(5), Color(Jewel.INK, 0.93))
		draw_texture_rect(faces[who], face, false)
		draw_rect(face.grow(5), line.get("tint", Jewel.AMETHYST), false, 3.0)
	if who != "":
		var plate := Rect2(box.position + Vector2(18, -18), Vector2(font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 28, 34))
		draw_rect(plate, line.get("tint", Jewel.AMETHYST))
		draw_string(font, plate.position + Vector2(14, 25), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Jewel.PEARL)
	else:
		colour = Color(Jewel.PEARL, 0.78)
	draw_multiline_string(font, box.position + Vector2(26, 50), text.substr(0, int(_shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 52, 24, 4, colour)
	if _shown >= text.length():
		var hint := "Tap" if controls.device == "touch" else ("A" if controls.device == "pad" else "Space")
		draw_string(font, box.end + Vector2(-110, -14), hint + "  >", HORIZONTAL_ALIGNMENT_RIGHT, 96, 18, Color(Jewel.PEARL, 0.6))
