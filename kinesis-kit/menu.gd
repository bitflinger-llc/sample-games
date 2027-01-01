extends Control
## The pause screen: tabs, walked with a stick, the arrow keys or a finger,
## each a list that wraps its lines and scrolls, and two buttons under it
## that never move. Routines says what each routine (the school's word for a
## spell) does and which slot it is in, Satchel does the same for items, and
## Student lays out the scores. It only reads the journal it is given, and
## asks the game to use an item or fill a slot by emitting `use_item` and
## `equip`, so nothing here can change a number.

signal closed
signal use_item(id: String)
## Put `id` in slot 0 or 1. An empty `id` clears the slot.
signal equip(slot: int, id: String)
signal quit_to_title
signal save_again
## The Notes tab has been looked at and left.
signal notes_read

const Students := preload("res://layers/kinesis-kit/students.gd")
const Ui := preload("res://layers/kinesis-kit/ui.gd")
const TABS := ["Routines", "Satchel", "Student", "Planner", "Pod", "Notes", "Controls"]
const SCORES := [
	["focus", "Focus", "How exact you are. The higher it is, the less of what you cast is wasted."],
	["output", "Output", "How much heat you move in a second, and how hard a routine lands."],
	["stamina", "Stamina", "How fast Strain drains away when you rest."],
	["mass", "Mass", "How much Strain your body soaks up before it shows."],
	["read", "Read", "How far you reach, and how soon you notice."],
	["rapport", "Rapport", "How well you work with other people, and with Ushers."],
]

var controls: CanvasLayer
## {student, strain, spells: [{id, name, about, strain}], slots: [id, id],
##  items: [{id, name, about, count}], tasks: [{text, done}], objective,
##  pod: [{title, about}], notes: [String], read: how many notes were seen}
var journal: Dictionary = {}
## How things stand with the save, from the kit: see title.gd.
var place: Dictionary = {}
## True when it was opened only to change what is in the slots.
var quick := false
var _tab := 0
var _row := 0
var _scroll := 0.0
var _said := ""
var _was: Array = []
var _asking := false
var _answer := 0
var _answers: Array = []
## Where each line starts and how tall it is, worked out as it is drawn.
var _tops: Array[float] = []
var _talls: Array[float] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## `fresh` false keeps the tab and the line where they were, for when the
## journal has only changed under them.
func open(with: Dictionary, fresh := true, only_slots := false) -> void:
	journal = with
	if fresh:
		_row = 0
		_scroll = 0.0
		_said = ""
		_asking = false
		quick = only_slots
		_was = (with.get("slots", ["", ""]) as Array).duplicate()
		if quick:
			_tab = TABS.find("Routines")
	_row = clampi(_row, 0, _rows().size() + 1)
	visible = true
	_measure()
	queue_redraw()


## A short line at the foot of the panel: what was just put where.
func say(text: String) -> void:
	_said = text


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
			if quick:
				for item in journal.get("items", []):
					rows.append({"title": "%s  x%d" % [item.name, item.count], "about": item.about, "slot": str(item.id)})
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
			var next := true
			for task in journal.get("tasks", []):
				var side := bool(task.get("side", false))
				var row := {"title": ("Done: " if task.done else ("Optional: " if side else ("Next: " if next else "Later: "))) + str(task.text), "about": "", "dim": task.done}
				if not task.done and not side:
					next = false
				rows.append(row)
			return rows
		"Pod":
			return journal.get("pod", [])
		"Notes":
			var rows := []
			var notes: Array = journal.get("notes", [])
			var read := int(journal.get("read", notes.size()))
			# The newest first, and marked until this tab has been looked at.
			for i in range(notes.size() - 1, -1, -1):
				rows.append({"title": ("New: " if i >= read else "") + str(notes[i]), "about": "", "small": true})
			if rows.is_empty():
				rows.append({"title": "No notes yet", "about": "Anything worth writing down turns up here."})
			return rows
		"Controls":
			var rows := []
			for line in controls.guide():
				rows.append({"title": "%s:  %s" % [line[0], line[1]], "about": ""})
			return rows
	return []


## The two buttons under the list.
func _actions() -> Array:
	return ["Done", "Put them back"] if quick else ["Resume", "Return to title"]


func _process(_delta: float) -> void:
	if not visible:
		return
	queue_redraw()
	var step: Vector2i = controls.take_nav()
	if controls.take("next"):
		step.x += 1
	if controls.take("prev"):
		step.x -= 1
	var tap: Variant = controls.take_tap()
	var press: bool = controls.take("jump") or controls.take("use")
	var out: bool = controls.take("pause") or controls.take("back")
	if _asking:
		_question(step, tap, press, out)
		return
	var rows := _rows()
	if step.x != 0:
		if _row >= rows.size():
			_row = rows.size() + posmod(_row - rows.size() + step.x, 2)
		elif not quick:
			_to_tab(posmod(_tab + step.x, TABS.size()))
	if step.y != 0:
		_row = clampi(_row + step.y, 0, _rows().size() + 1)
		_follow()
	_scroll = clampf(_scroll - controls.take_scroll(), 0.0, _most())
	if tap != null and _tapped(tap):
		return
	for slot in 2:
		if controls.take("slot_a" if slot == 0 else "slot_b"):
			_put(rows, slot)
			return
	if press:
		_choose(rows)
	elif out:
		_close()


func _to_tab(index: int) -> void:
	_leave_notes()
	_tab = index
	_row = 0
	_scroll = 0.0
	_said = ""
	_measure()


func _leave_notes() -> void:
	if TABS[_tab] == "Notes" and visible and not quick:
		journal["read"] = (journal.get("notes", []) as Array).size()
		notes_read.emit()


func _close() -> void:
	_leave_notes()
	visible = false
	closed.emit()


func _choose(rows: Array) -> void:
	if _row >= rows.size():
		_act(_row - rows.size())
		return
	var id: String = rows[_row].get("id", "")
	if id != "":
		use_item.emit(id)


func _act(which: int) -> void:
	if which == 0:
		_close()
	elif quick:
		for slot in 2:
			equip.emit(slot, str(_was[slot]))
		_close()
	else:
		_asking = true
		_answer = 0


## What leaving would mean, said only as far as it is known.
func _leaving() -> String:
	var label := str(place.get("label", ""))
	match str(place.get("state", "")):
		"saved":
			return "Your progress is saved at %s. A puzzle that isn't finished starts again from there." % label
		"saving":
			return "Saving... %s" % ("Until it finishes, your saved place is %s." % label if label != "" else "Nothing is saved yet.")
		"session":
			return "Nothing is saved on this device. You can continue from %s until you close the game." % label
		"held":
			return "Nothing is being saved, so that the save already here is kept as it was. Leaving loses this visit."
	return "Couldn't save. %s" % ("Your last saved place is %s. Anything since then would be lost." % label if label != "" else "Leaving now would lose this day.")


func _options() -> Array:
	return ["Keep playing", "Return to title"] + (["Try saving again"] if str(place.get("state", "")) == "failed" else [])


func _question(step: Vector2i, tap: Variant, press: bool, out: bool) -> void:
	var options := _options()
	_answer = clampi(_answer, 0, options.size() - 1)
	if step.x != 0:
		_answer = posmod(_answer + step.x, options.size())
	if tap != null:
		for i in mini(_answers.size(), options.size()):
			if (_answers[i] as Rect2).has_point(tap):
				_answer = i
				press = true
	if out:
		_asking = false
	elif press:
		match _answer:
			0:
				_asking = false
			1:
				_asking = false
				visible = false
				quit_to_title.emit()
			2:
				save_again.emit()


## Puts the chosen line's spell or item in `slot`, or takes it out if it
## is already there.
func _put(rows: Array, slot: int) -> void:
	if _row >= rows.size() or not rows[_row].has("slot"):
		return
	var id := str(rows[_row].slot)
	var slots: Array = journal.get("slots", ["", ""])
	equip.emit(slot, "" if slots[slot] == id else id)


# ------------------------------------------------------------- where it goes

func _panel() -> Rect2:
	var width := minf(size.x - 60.0, 1160.0)
	return Rect2((size.x - width) / 2.0, 24.0, width, size.y - 48.0)


func _tab_rect(index: int) -> Rect2:
	var panel := _panel()
	var each := panel.size.x / TABS.size()
	return Rect2(panel.position + Vector2(index * each, 0), Vector2(each, 62))


func _action_rect(which: int) -> Rect2:
	var panel := _panel()
	var half := (panel.size.x - 48.0 - 16.0) / 2.0
	return Rect2(panel.position.x + 24.0 + which * (half + 16.0), panel.end.y - 104.0, half, 60.0)


## The window the list is seen through.
func _view() -> Rect2:
	var panel := _panel()
	var top := panel.position.y + 62.0 + _head_tall()
	return Rect2(panel.position.x + 24.0, top, panel.size.x - 48.0, panel.end.y - 116.0 - top)


func _head_lines() -> Array:
	var student: Dictionary = journal.get("student", {})
	var lines := []
	if not student.is_empty():
		var where := str(place.get("label", ""))
		lines.append("%s, %s.   Strain %d%%%s" % [student.name, student.role, int(journal.get("strain", 0.0)), ("   " + where) if where != "" else ""])
	if str(journal.get("objective", "")) != "" and TABS[_tab] != "Controls":
		lines.append("Now: %s" % journal.objective)
	return lines


func _head_tall() -> float:
	var letters := int(17 * Ui.grow(self, controls))
	var tall := 16.0
	for line in _head_lines():
		tall += Ui.tall(line, _panel().size.x - 48.0, letters) + 4.0
	return tall


func _sizes(row: Dictionary) -> Vector2i:
	var big := Ui.grow(self, controls)
	return Vector2i(int((17 if row.get("small", false) else 20) * minf(big, 1.25)), int(15 * big))


func _text_wide(row: Dictionary) -> float:
	return _view().size.x - (172.0 if row.has("slot") else 40.0) - (24.0 if row.get("lock", false) else 0.0)


## Works out where every line goes, each as tall as its words need.
func _measure() -> void:
	_tops.clear()
	_talls.clear()
	var at := 0.0
	for row in _rows():
		var letters := _sizes(row)
		var tall := Ui.tall(str(row.title), _text_wide(row), letters.x) + Ui.tall(str(row.get("about", "")), _text_wide(row), letters.y) + 16.0
		if row.has("slot"):
			tall = maxf(tall, 58.0)
		_tops.append(at)
		_talls.append(tall)
		at += tall + 4.0


func _most() -> float:
	if _tops.is_empty():
		return 0.0
	return maxf(0.0, _tops[-1] + _talls[-1] - _view().size.y)


## Scrolls just far enough to show the line that is chosen.
func _follow() -> void:
	if _row < _tops.size():
		var view := _view().size.y
		_scroll = clampf(clampf(_scroll, _tops[_row] + _talls[_row] - view, _tops[_row]), 0.0, _most())


func _row_rect(index: int) -> Rect2:
	var view := _view()
	return Rect2(view.position.x, view.position.y + _tops[index] - _scroll, view.size.x, _talls[index])


## Where the A or B box sits at the end of a line that can go in a slot.
func _slot_rect(index: int, slot: int) -> Rect2:
	var row := _row_rect(index)
	return Rect2(row.end.x - 128.0 + slot * 62.0, row.get_center().y - 25.0, 56.0, 50.0)


## True if the tap closed the menu.
func _tapped(at: Vector2) -> bool:
	for i in 2:
		if _action_rect(i).has_point(at):
			_row = _rows().size() + i
			_act(i)
			return not visible
	if not quick:
		for i in TABS.size():
			if _tab_rect(i).has_point(at):
				_to_tab(i)
				return false
	if not _view().has_point(at):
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
	_measure()
	var font := ThemeDB.fallback_font
	var big := Ui.grow(self, controls)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Jewel.INK, 0.8))
	var panel := _panel()
	draw_rect(panel, Color("1d1a29"))
	var rows := _rows()
	var view := _view()
	for i in rows.size():
		var rect := _row_rect(i)
		if rect.end.y <= view.position.y or rect.position.y >= view.end.y:
			continue
		var row: Dictionary = rows[i]
		if i == _row:
			draw_rect(rect, Color(Jewel.PEARL, 0.1))
			draw_rect(Rect2(rect.position, Vector2(5, rect.size.y)), Jewel.AQUA)
		var dim: bool = row.get("dim", false)
		var wide := _text_wide(row)
		var at := rect.position + Vector2(16, 7)
		if row.get("lock", false):
			_padlock(at + Vector2(0, 2), Color(Jewel.PEARL, 0.6))
			at.x += 24.0
		var letters := _sizes(row)
		at.y += Ui.write(self, str(row.title), at, wide, letters.x, Color(Jewel.PEARL, 0.6 if dim else 1.0))
		Ui.write(self, str(row.get("about", "")), at, wide, letters.y, Color(Jewel.PEARL, 0.7))
		if row.has("slot"):
			# The two slots: lit, and ticked, if this line is in it.
			var slots: Array = journal.get("slots", ["", ""])
			for slot in 2:
				var box := _slot_rect(i, slot)
				var here: bool = slots[slot] == row.slot
				draw_rect(box, Jewel.AMETHYST if here else Color(Jewel.INK, 0.6))
				draw_rect(box, Color(Jewel.PEARL, 0.9 if here else 0.35), false, 3.0 if here else 1.5)
				draw_string(font, box.position + Vector2(0, box.size.y / 2.0 + 8.0), ("[%s]" if here else "%s") % "AB"[slot], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 22, Color(Jewel.PEARL, 1.0 if here else 0.55))
	# The list slides under these: the panel's head and foot.
	var head := Rect2(panel.position, Vector2(panel.size.x, view.position.y - panel.position.y))
	draw_rect(head, Color("1d1a29"))
	draw_rect(Rect2(panel.position.x, view.end.y, panel.size.x, panel.end.y - view.end.y), Color("1d1a29"))
	draw_rect(Rect2(0, 0, size.x, panel.position.y), Color("0f0d16"))
	draw_rect(panel, Color(Jewel.PEARL, 0.4), false, 2.0)
	var unread := maxi(0, (journal.get("notes", []) as Array).size() - int(journal.get("read", 0)))
	if quick:
		draw_string(font, panel.position + Vector2(24, 42), "What is in your two slots", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Jewel.PEARL)
	else:
		for i in TABS.size():
			var tab := _tab_rect(i)
			if i == _tab:
				draw_rect(tab, Jewel.AMETHYST)
				draw_rect(Rect2(tab.position + Vector2(0, tab.size.y - 5), Vector2(tab.size.x, 5)), Jewel.PEARL)
			var word: String = TABS[i]
			if word == "Notes" and unread > 0 and i != _tab:
				word = "Notes (%d new)" % unread
			draw_string(font, tab.position + Vector2(0, 40), word, HORIZONTAL_ALIGNMENT_CENTER, tab.size.x, Ui.fit(word, tab.size.x - 10.0, int(21 * minf(big, 1.2))), Jewel.PEARL if i == _tab else Color(Jewel.PEARL, 0.7))
	var line_at := panel.position + Vector2(24, 70)
	for line in _head_lines():
		line_at.y += Ui.write(self, line, line_at, panel.size.x - 48.0, int(17 * big), Color(Jewel.CITRINE if line.begins_with("Now: ") else Jewel.PEARL, 0.9)) + 4.0
	# A bar down the side when there is more than fits.
	if _most() > 0.0:
		var track := Rect2(view.end.x + 8.0, view.position.y, 6.0, view.size.y)
		var share := view.size.y / (view.size.y + _most())
		draw_rect(track, Color(Jewel.PEARL, 0.12))
		draw_rect(Rect2(track.position + Vector2(0, (track.size.y - track.size.y * share) * _scroll / _most()), Vector2(6, track.size.y * share)), Color(Jewel.PEARL, 0.6))
	for i in 2:
		Ui.button(self, _action_rect(i), _actions()[i], _row == rows.size() + i, int(20 * minf(big, 1.2)))
	var help := "Tap A or B to put a line in that slot. Drag to see more. Tap an item twice to use it."
	if controls.device == "pad":
		help = "Stick: tabs and lines    RT LT: put in slot A or B    A: press    B: close"
	elif controls.device == "keys":
		help = "Arrows: tabs and lines    J K: put in slot A or B    Space: press    Esc: close"
	if _said != "":
		help = _said
	draw_string(font, panel.position + Vector2(20, panel.size.y - 14), help, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x - 40, Ui.fit(help, panel.size.x - 40.0, int(16 * minf(big, 1.25))), Color(Jewel.PEARL, 0.95 if _said != "" else 0.65))
	if _asking:
		_answers = Ui.ask(self, _leaving(), _options(), _answer, big)


## A small padlock, drawn, with its top-left at `at`: a shackle over a body.
func _padlock(at: Vector2, colour: Color) -> void:
	draw_arc(at + Vector2(8, 8), 5.0, PI, TAU, 12, colour, 2.0, true)
	draw_line(at + Vector2(3, 8), at + Vector2(3, 10), colour, 2.0)
	draw_line(at + Vector2(13, 8), at + Vector2(13, 10), colour, 2.0)
	draw_rect(Rect2(at + Vector2(0, 10), Vector2(16, 11)), colour)
	draw_rect(Rect2(at + Vector2(7, 13), Vector2(2, 4)), Color(Jewel.INK, colour.a))
