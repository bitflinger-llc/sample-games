extends Control
## The pause screen: six tabs, walked with a stick, the arrow keys or a
## finger. Routines says what each routine (the school's word for a spell) does and which slot it is in,
## Satchel does the same for items, and Student lays out the scores. It
## only reads the journal it is given, and asks the game to use an item or
## fill a slot by emitting `use_item` and `equip`, so nothing here can
## change a number.

signal closed
signal use_item(id: String)
## Put `id` in slot 0 or 1. An empty `id` clears the slot.
signal equip(slot: int, id: String)
signal quit_to_title

const Students := preload("res://layers/kinesis-kit/students.gd")
const TABS := ["Routines", "Satchel", "Student", "Planner", "Pod", "Notes"]
const SCORES := [
	["focus", "Focus", "How exact you are. The higher it is, the less of what you cast is wasted."],
	["output", "Output", "How much heat you move in a second, and how hard a routine lands."],
	["stamina", "Stamina", "How fast Strain drains away when you rest."],
	["mass", "Mass", "How much Strain your body soaks up before it shows."],
	["read", "Read", "How far you reach, and how soon you notice."],
	["rapport", "Rapport", "How well you work with other people, and with Ushers."],
]
const ROW := 58.0

var controls: CanvasLayer
## {student, strain, spells: [{id, name, about, strain}], slots: [id, id],
##  items: [{id, name, about, count}], tasks: [{text, done}],
##  pod: [{name, about}], notes: [String]}
var journal: Dictionary = {}
var _tab := 0
var _row := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## `fresh` false keeps the tab and the line where they were, for when the
## journal has only changed under them.
func open(with: Dictionary, fresh := true) -> void:
	journal = with
	if fresh:
		_row = 0
	_row = clampi(_row, 0, maxi(_rows().size() - 1, 0))
	visible = true
	queue_redraw()


func _rows() -> Array:
	var student: Dictionary = journal.get("student", {})
	match TABS[_tab]:
		"Routines":
			var set_time := Students.set_time(student)
			var pace := "instant" if set_time <= 0.0 else "%.2f s to set" % set_time
			var rows := [
				{"title": "Excite", "slot": "excite", "about": "Hold. Adds energy: warms, loosens, boils. %s, %d Strain a second up close." % [pace, int(round(Students.strain_rate(student)))]},
				{"title": "Draw", "slot": "draw", "about": "Hold. Takes energy away: chills, stiffens, freezes. The far edge of your reach costs more and does less."},
			]
			for spell in journal.get("spells", []):
				rows.append({"title": str(spell.name), "about": "%s %d Strain." % [spell.about, int(spell.strain)], "slot": str(spell.id)})
			for spell in journal.get("locked", []):
				var who: Array = spell.get("who", [])
				var them := ("%s can." % " and ".join(who)) if who.size() <= 2 else ("%s and %s can." % [", ".join(who.slice(0, -1)), who[-1]])
				rows.append({"title": str(spell.name), "lock": true, "dim": true,
					"about": "Locked: not how %s's mind works. %s" % [str(student.get("short", "this student")), them if not who.is_empty() else "Nobody here takes to it yet."]})
			if rows.size() == 2:
				rows.append({"title": "Only the raw two, so far", "about": "The rest are taught, in class and out of it. Each mind takes to different ones.", "dim": true})
			return rows
		"Satchel":
			var rows := []
			for item in journal.get("items", []):
				rows.append({"title": "%s  x%d" % [item.name, item.count], "about": item.about, "id": item.id, "slot": str(item.id)})
			if rows.is_empty():
				rows.append({"title": "Nothing yet", "about": "What you pick up is kept here. The whole pod shares it."})
			return rows
		"Student":
			var rows := []
			var mind := str(student.get("mind", ""))
			rows.append({"title": str(student.get("line", "")), "about": mind if mind != "" else str(Students.STYLE_WORDS.get(student.get("style", ""), ""))})
			var scores: Dictionary = student.get("scores", {})
			for score in SCORES:
				rows.append({"title": "%s  %d" % [score[1], int(scores.get(score[0], 0))], "about": score[2]})
			return rows
		"Planner":
			var rows := []
			for task in journal.get("tasks", []):
				rows.append({"title": ("[x] " if task.done else "[  ] ") + task.text, "about": "", "dim": task.done})
			return rows
		"Pod":
			return journal.get("pod", [])
		"Notes":
			var rows := []
			for note in journal.get("notes", []):
				rows.append({"title": note, "about": ""})
			if rows.is_empty():
				rows.append({"title": "Nothing worth writing down.", "about": ""})
			rows.append({"title": "Leave to the title screen", "about": "This stage does not save. You start the day again.", "id": "quit"})
			return rows
	return []


func _process(_delta: float) -> void:
	if not visible:
		return
	var rows := _rows()
	var step: Vector2i = controls.take_nav()
	if controls.take("next"):
		step.x += 1
	if controls.take("prev"):
		step.x -= 1
	if step.x != 0:
		_tab = posmod(_tab + step.x, TABS.size())
		_row = 0
	if step.y != 0:
		_row = clampi(_row + step.y, 0, maxi(_rows().size() - 1, 0))
	var tap: Variant = controls.take_tap()
	if tap != null:
		var done := _tapped(tap)
		if done:
			return
	for slot in 2:
		if controls.take("slot_a" if slot == 0 else "slot_b"):
			_put(rows, slot)
			return
	if controls.take("jump") or controls.take("use"):
		_choose(rows)
		return
	if controls.take("pause") or controls.take("back"):
		_close()
		return
	queue_redraw()


func _close() -> void:
	visible = false
	closed.emit()


func _choose(rows: Array) -> void:
	if _row >= rows.size():
		return
	var id: String = rows[_row].get("id", "")
	if id == "quit":
		visible = false
		quit_to_title.emit()
	elif id != "":
		use_item.emit(id)


## Puts the chosen line's spell or item in `slot`, or takes it out if it
## is already there.
func _put(rows: Array, slot: int) -> void:
	if _row >= rows.size() or not rows[_row].has("slot"):
		return
	var id := str(rows[_row].slot)
	var slots: Array = journal.get("slots", ["", ""])
	equip.emit(slot, "" if slots[slot] == id else id)


## Where the A or B box sits at the end of a line that can go in a slot.
func _slot_rect(index: int, slot: int) -> Rect2:
	var row := _row_rect(index)
	return Rect2(row.end.x - 124.0 + slot * 60.0, row.position.y + 6.0, 52.0, row.size.y - 12.0)


func _panel() -> Rect2:
	var width := minf(size.x - 80.0, 1040.0)
	return Rect2((size.x - width) / 2.0, 50.0, width, size.y - 100.0)


func _tab_rect(index: int) -> Rect2:
	var panel := _panel()
	var each := (panel.size.x - 100.0) / TABS.size()
	return Rect2(panel.position + Vector2(index * each, 0), Vector2(each, 60))


func _row_rect(index: int) -> Rect2:
	var panel := _panel()
	return Rect2(panel.position + Vector2(24, 150 + index * ROW), Vector2(panel.size.x - 48, ROW - 6))


func _close_rect() -> Rect2:
	var panel := _panel()
	return Rect2(panel.position + Vector2(panel.size.x - 90, 0), Vector2(90, 60))


## True if the tap closed the menu.
func _tapped(at: Vector2) -> bool:
	if _close_rect().has_point(at):
		_close()
		return true
	for i in TABS.size():
		if _tab_rect(i).has_point(at):
			_tab = i
			_row = 0
			return false
	var rows := _rows()
	for i in rows.size():
		if rows[i].has("slot"):
			for slot in 2:
				if _slot_rect(i, slot).has_point(at):
					_row = i
					_put(rows, slot)
					return false
		if _row_rect(i).has_point(at):
			if _row == i:
				_choose(rows)
				return not visible
			_row = i
	return false


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(Jewel.INK, 0.8))
	var panel := _panel()
	draw_rect(panel, Color("1d1a29"))
	draw_rect(panel, Color(Jewel.PEARL, 0.4), false, 2.0)
	for i in TABS.size():
		var tab := _tab_rect(i)
		if i == _tab:
			draw_rect(tab, Jewel.AMETHYST)
		draw_string(font, tab.position + Vector2(0, 38), TABS[i], HORIZONTAL_ALIGNMENT_CENTER, tab.size.x, 22, Jewel.PEARL if i == _tab else Color(Jewel.PEARL, 0.6))
	var close := _close_rect()
	draw_string(font, close.position + Vector2(0, 38), "Close", HORIZONTAL_ALIGNMENT_CENTER, close.size.x, 18, Color(Jewel.PEARL, 0.7))
	var student: Dictionary = journal.get("student", {})
	if not student.is_empty():
		var scores: Dictionary = student.scores
		var line := "%s, %s   Focus %d   Output %d   Stamina %d   Mass %d   Read %d   Rapport %d" % [
			student.name, student.role, scores.focus, scores.output, scores.stamina, scores.mass, scores.read, scores.rapport]
		draw_string(font, panel.position + Vector2(24, 104), line, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 48, 17, Color(Jewel.PEARL, 0.75))
		draw_string(font, panel.position + Vector2(24, 128), "Strain %d of 100" % int(journal.get("strain", 0.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Jewel.CITRINE, 0.9))
	var rows := _rows()
	for i in rows.size():
		var rect := _row_rect(i)
		if rect.end.y > panel.end.y - 40.0:
			break
		if i == _row:
			draw_rect(rect, Color(Jewel.PEARL, 0.1))
			draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), Jewel.AQUA)
		var dim: bool = rows[i].get("dim", false)
		var room := rect.size.x - (164.0 if rows[i].has("slot") else 32.0)
		var indent := 0.0
		if rows[i].get("lock", false):
			_padlock(rect.position + Vector2(16, 8), Color(Jewel.PEARL, 0.55))
			indent = 24.0
		draw_string(font, rect.position + Vector2(16 + indent, 22), str(rows[i].title), HORIZONTAL_ALIGNMENT_LEFT, room - indent, 20, Color(Jewel.PEARL, 0.5 if dim else 1.0))
		draw_string(font, rect.position + Vector2(16, 44), str(rows[i].get("about", "")), HORIZONTAL_ALIGNMENT_LEFT, room, 15, Color(Jewel.PEARL, 0.62))
		if rows[i].has("slot"):
			# The two slots: lit if this line is in it.
			var slots: Array = journal.get("slots", ["", ""])
			for slot in 2:
				var box := _slot_rect(i, slot)
				var here: bool = slots[slot] == rows[i].slot
				draw_rect(box, Jewel.AMETHYST if here else Color(Jewel.INK, 0.6))
				draw_rect(box, Color(Jewel.PEARL, 0.9 if here else 0.35), false, 2.0)
				draw_string(font, box.position + Vector2(0, box.size.y / 2.0 + 8.0), "AB"[slot], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, Color(Jewel.PEARL, 1.0 if here else 0.5))
	var help := "Tap a tab or a line. Tap A or B to put it in that slot. Tap an item twice to use it."
	if controls.device == "pad":
		help = "Stick: tabs and lines    RT LT: put in slot A or B    A: use    B: close"
	elif controls.device == "keys":
		help = "Arrows: tabs and lines    J K: put in slot A or B    Space: use    Esc: close"
	draw_string(font, panel.position + Vector2(0, panel.size.y - 16), help, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 15, Color(Jewel.PEARL, 0.5))


## A small padlock, drawn, with its top-left at `at`: a shackle over a body.
func _padlock(at: Vector2, colour: Color) -> void:
	draw_arc(at + Vector2(8, 8), 5.0, PI, TAU, 12, colour, 2.0, true)
	draw_line(at + Vector2(3, 8), at + Vector2(3, 10), colour, 2.0)
	draw_line(at + Vector2(13, 8), at + Vector2(13, 10), colour, 2.0)
	draw_rect(Rect2(at + Vector2(0, 10), Vector2(16, 11)), colour)
	draw_rect(Rect2(at + Vector2(7, 13), Vector2(2, 4)), Color(Jewel.INK, colour.a))
