extends Control
## Stitchgrid's screens: the menu, a collection's pictures, the board, the
## finished picture and the gallery. Everything is drawn here and every touch
## and key is handled here, so the whole game is one file to read.
##
## A square is clear, stitched or crossed. A picture is solved when every row
## and column reads the same as its clue, so any answer the clues allow
## counts, even one the picture's author didn't draw.

const Solver := preload("res://layers/stitchgrid/solver.gd")
const SAVE_VERSION := 2
const TOUCH := 44.0              # the smallest a square or button gets when zoomed
const MODES := ["stitch", "cross", "clear", "move"]

enum {CLEAR, STITCHED, CROSSED}

# The pictures that passed the check, each as a Dictionary: key, name,
# collection, habitat, rows, across, down, row_clues, column_clues, fair.
var pictures: Array = []
var problems: Array = []
var collections: Array = []

# Progress, saved.
var boards := {}                 # key -> String of "0", "1", "2" per square
var solved := {}                 # key -> {seconds, hints, thread}
var seconds := {}                # key -> seconds spent so far, unsolved
var hints := {}                  # key -> hints asked for so far, unsolved
var tutorial_done := false
var settings := {"mode": "stitch"}
var current := ""
var foreign := {}                # saved progress for pictures this game doesn't have
var blocked := false
var kept: Variant = null
var notice := ""

# What is on screen.
var screen := "menu"             # menu, collection, play, result, gallery, keys
var shelf := ""                  # the collection being looked at
var picked := ""                 # the gallery's chosen picture
var cells: Array = []
var undo: Array = []
var redo: Array = []
var mode := "stitch"
var zoom := false
var pan := Vector2.ZERO
var cursor := Vector2i.ZERO
var hint := {}                   # {kind, column, line, square, level, words}
var coach := ""
var message := ""
var focus := 0                   # the keyboard's button, off the board

var _stroke: Dictionary = {}     # a drag being painted
var _panning := false
var _pan_from := Vector2.ZERO
var _pressed_button := ""
var _scroll := 0.0               # how far a long menu is scrolled, in dp
var _content_h := 0.0
var _touch_from := Vector2.ZERO
var _scrolling := false
var _result_at := 0
var _armed := false
var _buttons: Array = []         # [{id, rect, words, on}] as last drawn
var _view := Rect2()             # where the squares are drawn
var _origin := Vector2.ZERO
var _cell := 32.0
var _clue_font := 18
var _row_clue_rect := Rect2()
var _column_clue_rect := Rect2()
var _tint := {}
var _threads: Array = []
var _u := 1.0                    # screen pixels per dp: everything below is measured in dp
var _s := Vector2(1280, 720)     # the screen's size in dp


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colours: Variant = Variations.rule("colours", {})
	var defaults := {"back": "17141f", "cloth": "2c2447", "stitch": "2ee6c5", "cross": "6e58cf", "ink": "f0ecfa", "done": "12a87e"}
	for key: String in defaults:
		var value: String = str(colours.get(key, defaults[key])) if colours is Dictionary else defaults[key]
		_tint[key] = Color(value) if Color.html_is_valid(value) else Color(defaults[key])
	_threads = [_tint.stitch, Jewel.CITRINE, Jewel.RUBY, Jewel.SAPPHIRE, Jewel.EMERALD, Jewel.AMETHYST, Jewel.PEARL]
	_check_pictures()
	resized.connect(queue_redraw)


# ----------------------------------------------------------------- pictures

## A game built on this one adds pictures as text, and text is easy to get
## wrong. Each picture is checked before it is played. One with a mistake is
## left out, and the game says which and why: on screen, in the check's
## output and as a `picture.refused` event.
func _check_pictures() -> void:
	var all: Variant = Variations.rule("pictures", [])
	if not all is Array:
		all = []
	var names := {}
	for index in all.size():
		var entry: Variant = all[index]
		var rows: Variant = entry.get("rows") if entry is Dictionary else entry
		var name := str(entry.get("name", "")) if entry is Dictionary else ""
		var problem := _problem(rows)
		if problem == "" and entry is Dictionary and name.strip_edges() == "":
			problem = "it needs a \"name\""
		if problem != "":
			var line := ("Picture \"%s\" left out: %s" % [name, problem]) if name != "" else ("Picture %d left out: %s" % [index + 1, problem])
			problems.append(line)
			push_warning("Stitchgrid: " + line)
			Variations.emit_event("picture.refused", {"picture": index, "problem": problem})
			continue
		var collection := str(entry.get("collection", "More pictures")) if entry is Dictionary else "More pictures"
		if name == "":
			name = "Picture %d" % (index + 1)
		var key := collection + "/" + name
		while names.has(key):
			key += "+"
		names[key] = true
		_add(key, name, collection, str(entry.get("habitat", "")) if entry is Dictionary else "", rows, index)
	if pictures.is_empty():
		_add("Spare/Cross", "Cross", "Spare", "", ["#.#", ".#.", "#.#"], -1)
	var first := str(Variations.rule("menu.first", ""))
	if collections.has(first):
		collections.erase(first)
		collections.push_front(first)


func _add(key: String, name: String, collection: String, habitat: String, rows: Array, index: int) -> void:
	var across := str(rows[0]).length()
	var down := rows.size()
	var grid := []
	for y in down:
		for x in across:
			grid.append(1 if str(rows[y])[x] == "#" else 0)
	var row_clues := []
	for y in down:
		row_clues.append(Solver.runs(Solver.row_of(grid, across, y)))
	var column_clues := []
	for x in across:
		column_clues.append(Solver.runs(Solver.column_of(grid, across, x)))
	pictures.append({"key": key, "name": name, "collection": collection, "habitat": habitat, "rows": rows, "index": index,
		"across": across, "down": down, "row_clues": row_clues, "column_clues": column_clues, "grid": grid,
		"fair": Solver.fair(row_clues, column_clues)})
	if not collections.has(collection):
		collections.append(collection)


## What is wrong with one picture, or "" when nothing is.
func _problem(picture: Variant) -> String:
	if not picture is Array:
		return "it should be a list of rows, like [\"#.#\", \".#.\"]"
	var rows: Array = picture
	if rows.size() < 2 or rows.size() > 15:
		return "it has %d rows, and a picture needs 2 to 15" % rows.size()
	var wide := str(rows[0]).length()
	if wide < 2 or wide > 15:
		return "row 1 is %d squares wide, and a picture needs 2 to 15" % wide
	var stitched := 0
	for y in rows.size():
		var row := str(rows[y])
		if row.length() != wide:
			return "row %d is %d squares wide, but row 1 is %d" % [y + 1, row.length(), wide]
		for x in row.length():
			if row[x] == "#":
				stitched += 1
			elif row[x] != ".":
				return "row %d has \"%s\" in it. Use # for a stitch and . for a gap" % [y + 1, row[x]]
	if stitched == 0:
		return "it has no stitches in it"
	return ""


func picture(key: String) -> Dictionary:
	for p: Dictionary in pictures:
		if p.key == key:
			return p
	return {}


func in_collection(collection: String) -> Array:
	return pictures.filter(func(p: Dictionary) -> bool: return p.collection == collection)


func tutorial_key() -> String:
	return pictures[0].key


# ----------------------------------------------------------------- saving

func snapshot() -> Variant:
	if blocked:
		return kept
	_store()
	var all_boards: Dictionary = foreign.get("boards", {}).duplicate()
	all_boards.merge(boards, true)
	var all_solved: Dictionary = foreign.get("solved", {}).duplicate()
	all_solved.merge(solved, true)
	return {"version": SAVE_VERSION, "boards": all_boards, "solved": all_solved, "seconds": seconds.duplicate(),
		"hints": hints.duplicate(), "tutorial": tutorial_done, "settings": settings.duplicate(), "current": current}


## Reads the save the game started from. Progress on a picture that isn't in
## this game (a child that was left out, say) is kept as it was, untouched.
func load_save(saved: Variant) -> void:
	if saved == null:
		return
	if saved is Dictionary and saved.get("version") is int and saved.version > SAVE_VERSION:
		blocked = true
		kept = saved
		notice = "This slot was saved by a newer Stitchgrid. Update the game to carry on: the slot is left as it is, and nothing here is saved."
		return
	if not saved is Dictionary or not saved.get("version") is int or saved.version < SAVE_VERSION:
		notice = "This slot holds an older Stitchgrid save that can't be carried on, so you start fresh."
		return
	for key in ["boards", "solved", "seconds", "hints", "settings"]:
		if not saved.get(key) is Dictionary:
			notice = "This slot's save couldn't be read, so you start fresh."
			return
	if not saved.get("tutorial") is bool or not saved.get("current") is String:
		notice = "This slot's save couldn't be read, so you start fresh."
		return
	foreign = {"boards": {}, "solved": {}}
	for key: Variant in saved.boards:
		var board: Variant = saved.boards[key]
		if not key is String or not board is String:
			continue
		var p := picture(key)
		if p.is_empty():
			if board.length() <= 225:
				foreign.boards[key] = board
		elif board.length() == p.across * p.down and _digits(board):
			boards[key] = board
	for key: Variant in saved.solved:
		var record: Variant = saved.solved[key]
		if not key is String or not record is Dictionary:
			continue
		if not _int(record.get("seconds"), 0, 10000000) or not _int(record.get("hints"), 0, 100000) \
				or not _int(record.get("thread"), 0, _threads.size() - 1):
			continue
		if picture(key).is_empty():
			foreign.solved[key] = record
		else:
			solved[key] = {"seconds": record.seconds, "hints": record.hints, "thread": record.thread}
	for key: Variant in saved.seconds:
		if key is String and not picture(key).is_empty() and (saved.seconds[key] is float or saved.seconds[key] is int) \
				and saved.seconds[key] >= 0 and saved.seconds[key] < 10000000:
			seconds[key] = float(saved.seconds[key])
	for key: Variant in saved.hints:
		if key is String and not picture(key).is_empty() and _int(saved.hints[key], 0, 100000):
			hints[key] = saved.hints[key]
	tutorial_done = saved.tutorial
	if MODES.has(saved.settings.get("mode")) and saved.settings.mode != "move":
		settings.mode = saved.settings.mode
	if not picture(saved.current).is_empty():
		current = saved.current


static func _int(value: Variant, low: int, high: int) -> bool:
	return value is int and value >= low and value <= high


static func _digits(text: String) -> bool:
	for c in text:
		if c != "0" and c != "1" and c != "2":
			return false
	return true


func _save(label := "") -> void:
	if blocked:
		return
	if label == "":
		var p := picture(current)
		label = "%s: %s" % [p.collection, _title_of(p)] if not p.is_empty() and screen == "play" else "%d pictures stitched" % solved.size()
	Variations.checkpoint(label.left(80))


## The board on screen, written back into `boards`.
func _store() -> void:
	if current == "" or cells.is_empty():
		return
	var text := ""
	for c in cells:
		text += str(c)
	boards[current] = text


# ----------------------------------------------------------------- moving about

## Scrolls a long screen so a button is in view.
func reveal(id: String) -> void:
	for b: Dictionary in _buttons:
		if b.id == id:
			if b.rect.position.y < 0.0:
				_scroll += b.rect.position.y - 8.0
			elif b.rect.end.y > _s.y:
				_scroll += b.rect.end.y - _s.y + 8.0
			_scroll = clampf(_scroll, 0.0, maxf(0.0, _content_h - _s.y))
			queue_redraw()
			return


func open_menu() -> void:
	_leave_board()
	screen = "menu"
	_scroll = 0.0
	focus = 0
	queue_redraw()


func open_collection(collection: String) -> void:
	_leave_board()
	shelf = collection
	screen = "collection"
	_scroll = 0.0
	focus = 0
	queue_redraw()


func open_gallery() -> void:
	_leave_board()
	screen = "gallery"
	_scroll = 0.0
	picked = ""
	focus = 0
	queue_redraw()


func _leave_board() -> void:
	if screen == "play":
		_store()
		_save()
	_stroke = {}
	_panning = false


## Starts or carries on a picture. Its own marks come back as you left them;
## no other picture's marks are touched.
func play(key: String) -> void:
	var p := picture(key)
	if p.is_empty():
		return
	_leave_board()
	current = key
	cells = []
	var board: String = boards.get(key, "")
	for i in p.across * p.down:
		cells.append(int(board[i]) if board.length() == p.across * p.down else CLEAR)
	undo = []
	redo = []
	mode = settings.mode
	zoom = false
	pan = Vector2.ZERO
	cursor = Vector2i.ZERO
	hint = {}
	message = ""
	screen = "play"
	_coach()
	if not p.fair:
		message = "A freeform picture: it may need a what-if, and any answer that fits the clues counts."
	queue_redraw()


func replay(key: String) -> void:
	_leave_board()
	screen = "menu"
	boards.erase(key)
	seconds.erase(key)
	hints.erase(key)
	play(key)
	_save()


func next_picture() -> void:
	var p := picture(current)
	var list := in_collection(p.collection)
	var at := list.find(p)
	for step in range(1, list.size() + 1):
		var other: Dictionary = list[(at + step) % list.size()]
		if not solved.has(other.key):
			play(other.key)
			return
	open_collection(p.collection)


func skip_tutorial() -> void:
	tutorial_done = true
	_save()
	queue_redraw()


# ----------------------------------------------------------------- marking

func _p() -> Dictionary:
	return picture(current)


## Marks squares as one stroke: the first square decides what the stroke
## does (stitch it, or clear it if it was already stitched), and every other
## square it passes gets that once.
func _begin_stroke(square: Vector2i) -> void:
	var p := _p()
	var i: int = square.y * p.across + square.x
	var want: int = {"stitch": STITCHED, "cross": CROSSED, "clear": CLEAR}.get(mode, STITCHED)
	var action: int = CLEAR if want != CLEAR and cells[i] == want else want
	_stroke = {"action": action, "seen": {}, "changes": [], "last": square}
	_paint(square)


func _paint(square: Vector2i) -> void:
	var p := _p()
	if square.x < 0 or square.y < 0 or square.x >= p.across or square.y >= p.down or _stroke.seen.has(square):
		return
	_stroke.seen[square] = true
	var i: int = square.y * p.across + square.x
	if cells[i] == _stroke.action:
		return
	_stroke.changes.append([i, cells[i], _stroke.action])
	cells[i] = _stroke.action
	cursor = square
	Variations.emit_event("square.changed", {"square": square, "state": cells[i]})


## Every square on the straight line from the last one, so a fast drag
## doesn't skip any.
func _drag_to(square: Vector2i) -> void:
	var from: Vector2i = _stroke.last
	var steps := maxi(absi(square.x - from.x), absi(square.y - from.y))
	for s in range(1, steps + 1):
		_paint(Vector2i((Vector2(from).lerp(Vector2(square), float(s) / steps)).round()))
	_stroke.last = square


func _end_stroke() -> void:
	if _stroke.is_empty():
		return
	if not _stroke.changes.is_empty():
		undo.append(_stroke.changes)
		redo.clear()
		hint = {}
		_after_change()
	_stroke = {}


## One square from the keyboard, as a stroke of one.
func mark(square: Vector2i, as_mode: String) -> void:
	var before := mode
	mode = as_mode
	_begin_stroke(square)
	_end_stroke()
	mode = before
	queue_redraw()


func step_back() -> void:
	if undo.is_empty():
		return
	var changes: Array = undo.pop_back()
	for c: Array in changes:
		cells[c[0]] = c[1]
	redo.append(changes)
	hint = {}
	_after_change()


func step_forward() -> void:
	if redo.is_empty():
		return
	var changes: Array = redo.pop_back()
	for c: Array in changes:
		cells[c[0]] = c[2]
	undo.append(changes)
	hint = {}
	_after_change()


func _after_change() -> void:
	_store()
	if is_solved():
		_finish()
	else:
		_coach()
		_save()
	queue_redraw()


func line_done(column: bool, index: int) -> bool:
	var p := _p()
	var line: Array = (Solver.column_of(cells, p.across, index) if column else Solver.row_of(cells, p.across, index)) \
		.map(func(c: int) -> int: return 1 if c == STITCHED else 0)
	return Solver.runs(line) == (p.column_clues[index] if column else p.row_clues[index])


func is_solved() -> bool:
	var p := _p()
	for y in p.down:
		if not line_done(false, y):
			return false
	for x in p.across:
		if not line_done(true, x):
			return false
	return true


func _finish() -> void:
	var p := _p()
	var time := int(seconds.get(current, 0.0))
	var asked: int = hints.get(current, 0)
	var thread: int = solved[current].thread if solved.has(current) else 0
	var best: Dictionary = solved.get(current, {})
	solved[current] = {"seconds": mini(time, best.get("seconds", time)) if not best.is_empty() else time,
		"hints": mini(asked, best.get("hints", asked)) if not best.is_empty() else asked, "thread": thread}
	if current == tutorial_key():
		tutorial_done = true
	seconds.erase(current)
	hints.erase(current)
	screen = "result"
	_result_at = Time.get_ticks_msec()
	_armed = false
	focus = 0
	coach = ""
	Variations.emit_event("picture.solved", {"picture": p.index, "seconds": float(time), "name": p.name, "collection": p.collection})
	if in_collection(p.collection).all(func(q: Dictionary) -> bool: return solved.has(q.key)):
		Variations.emit_event("collection.finished", {"collection": p.collection})
	_save("%s: %s, stitched" % [p.collection, p.name])


# ----------------------------------------------------------------- hints

## What you know, as line logic sees it: stitched is 1, crossed is 0.
func known() -> Array:
	return cells.map(func(c: int) -> int: return 1 if c == STITCHED else (0 if c == CROSSED else -1))


func _line_words(column: bool, index: int) -> String:
	return ("Column %d" if column else "Row %d") % (index + 1)


func _clue_words(clue: Array) -> String:
	return "0" if clue.is_empty() else " ".join(clue.map(func(n: int) -> String: return str(n)))


## Why one square must be what line logic says, in words.
func _why(step: Dictionary) -> String:
	var p := _p()
	var clue: Array = p.column_clues[step.line] if step.column else p.row_clues[step.line]
	var length: int = p.down if step.column else p.across
	var name := _line_words(step.column, step.line)
	var what := "stitched" if step.value == 1 else "empty"
	var total := 0
	for n: int in clue:
		total += n
	if clue.is_empty():
		return "%s's clue is 0: nothing in it is stitched." % name
	if total + clue.size() - 1 == length:
		return "%s's clue %s fills all %d squares exactly, with one gap between runs, so this square is %s." % [name, _clue_words(clue), length, what]
	if step.value == 0 and Solver.runs(Solver.column_of(known(), p.across, step.line) if step.column else Solver.row_of(known(), p.across, step.line)).size() > 0 \
			and _count_stitched(step) == total:
		return "%s already has all %d of its stitches, so the rest is empty." % [name, total]
	return "Every way %s's clue %s can fit with what you've marked makes this square %s." % [name, _clue_words(clue), what]


func _count_stitched(step: Dictionary) -> int:
	var p := _p()
	var line := Solver.column_of(known(), p.across, step.line) if step.column else Solver.row_of(known(), p.across, step.line)
	return line.count(1)


## The first wrong mark, by the picture's one answer, or (-1, -1).
func _mistake() -> Vector2i:
	var p := _p()
	if not p.fair:
		return Vector2i(-1, -1)
	for i in cells.size():
		if (cells[i] == STITCHED and p.grid[i] == 0) or (cells[i] == CROSSED and p.grid[i] == 1):
			return Vector2i(i % p.across, i / p.across)
	return Vector2i(-1, -1)


## The next step, never the answer: first which row or column to look at,
## and on a second ask, which square and why. A mark that can't be right is
## pointed out first. You still make every mark yourself.
func ask_hint() -> void:
	if screen != "play":
		return
	var p := _p()
	hints[current] = int(hints.get(current, 0)) + 1
	if not hint.is_empty() and hint.level == 1:
		hint.level = 2
		if hint.kind == "mistake":
			hint.words = "This square doesn't fit the clues. Clear it."
		else:
			hint.words = _why(hint)
		cursor = hint.square
		_show_hint()
		_save()
		queue_redraw()
		return
	var wrong := _mistake()
	if wrong.x >= 0:
		hint = {"kind": "mistake", "column": false, "line": wrong.y, "square": wrong, "level": 1,
			"words": "Something in row %d doesn't fit its clue. Look again, or ask once more to see where." % (wrong.y + 1)}
	else:
		var step := Solver.next_step(p.row_clues, p.column_clues, known())
		if step.is_empty():
			hint = {"kind": "none", "level": 2, "column": false, "line": -1, "square": Vector2i(-1, -1),
				"words": "No row or column on its own decides another square. Try a what-if: suppose a square is stitched and follow the clues. If they clash, it's empty."}
		else:
			hint = step
			hint.kind = "step"
			hint.level = 1
			hint.words = "%s can tell you something new. Ask again to see which square." % _line_words(step.column, step.line)
	_show_hint()
	_save()
	queue_redraw()


## Pans a zoomed board so the hint's line, and its square once shown, are
## in view. Laid out first, so the room the hint's words take is counted.
func _show_hint() -> void:
	_lay_out()
	if hint.is_empty() or int(hint.get("line", -1)) < 0:
		return
	if hint.level == 2 and hint.square.x >= 0:
		_show_cursor()
		return
	var line: int = hint.line
	if hint.column:
		var rect := square_rect(Vector2i(line, 0))
		pan.x += minf(0.0, rect.position.x - _view.position.x) + maxf(0.0, rect.end.x - _view.end.x)
	else:
		var rect := square_rect(Vector2i(0, line))
		pan.y += minf(0.0, rect.position.y - _view.position.y) + maxf(0.0, rect.end.y - _view.end.y)
	_lay_out()


## The tutorial's coach: on the first picture, until it is done once, it
## says the next step and why after every mark.
func _coach() -> void:
	coach = ""
	if tutorial_done or current != tutorial_key() or screen != "play":
		return
	var wrong := _mistake()
	if wrong.x >= 0:
		coach = "Row %d, column %d doesn't fit the clues. Tap it again to clear it, or use Undo." % [wrong.y + 1, wrong.x + 1]
		return
	var p := _p()
	var step := Solver.next_step(p.row_clues, p.column_clues, known())
	if step.is_empty():
		coach = "Every square is worked out. Stitch the rest to finish."
		return
	coach = "Row %d, column %d: %s Mark it %s." % [step.square.y + 1, step.square.x + 1,
		_why(step), "with Stitch" if step.value == 1 else "empty with Cross"]


# ----------------------------------------------------------------- layout

func _font() -> Font:
	return ThemeDB.fallback_font


func _upright() -> bool:
	return _s.x < _s.y


## How many of the game's pixels make one dp, the phone's own unit (a finger
## is about 44 dp across), so buttons and squares are the same size to the
## hand on a small phone and a big monitor.
func _units() -> void:
	var window := Vector2(get_window().size)
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var dp := window / maxf(1.0, density)
	_u = clampf(size.x / dp.x, 0.5, 6.0) if dp.x > 0.0 else 1.0
	_s = size / _u


## A rectangle in dp, as the screen's pixels: for tests and touch.
func to_screen(rect: Rect2) -> Rect2:
	return Rect2(rect.position * _u, rect.size * _u)


## Where the board, its pinned clues and the buttons go, for this screen
## size. Called before every draw and every touch.
func _lay_out() -> void:
	_units()
	var p := _p()
	if p.is_empty():
		return
	var small := minf(_s.x, _s.y) < 500.0
	_clue_font = 17 if small else 22
	var row_numbers := 1
	for clue: Array in p.row_clues:
		row_numbers = maxi(row_numbers, clue.size())
	var column_numbers := 1
	for clue: Array in p.column_clues:
		column_numbers = maxi(column_numbers, clue.size())
	var clue_w := row_numbers * _clue_font * 1.25 + 14.0
	var clue_h := column_numbers * _clue_font * 1.15 + 10.0
	var top := _heading_height() + 4.0 + _note_height()
	var bar := _toolbar_rect()
	# Zoomed in, a line under the board says which part is showing: keep
	# room for it above the buttons.
	var below := 26.0 if zoom else 0.0
	var area := Rect2(8.0, top, bar.position.x - 16.0, _s.y - top - 8.0 - below) if _side() \
		else Rect2(8.0, top, _s.x - 16.0, bar.position.y - top - 8.0 - below)
	var fit := floorf(minf((area.size.x - clue_w) / p.across, (area.size.y - clue_h) / p.down))
	fit = clampf(fit, 8.0, 72.0)
	_cell = maxf(TOUCH + 2.0, fit * 1.6) if zoom else fit
	var board := Vector2(_cell * p.across, _cell * p.down)
	var room := Vector2(area.size.x - clue_w, area.size.y - clue_h)
	var shown := Vector2(minf(board.x, room.x), minf(board.y, room.y))
	var left := area.position.x + (area.size.x - clue_w - shown.x) / 2.0
	_view = Rect2(Vector2(left + clue_w, area.position.y + clue_h), shown)
	pan = pan.clamp(Vector2.ZERO, (board - shown).max(Vector2.ZERO))
	_origin = _view.position - pan
	_row_clue_rect = Rect2(left, _view.position.y, clue_w - 6.0, shown.y)
	_column_clue_rect = Rect2(_view.position.x, area.position.y, shown.x, clue_h - 4.0)


func needs_zoom() -> bool:
	var was := zoom
	var panned := pan
	zoom = false
	_lay_out()
	var small := _cell < TOUCH
	zoom = was
	pan = panned
	_lay_out()
	return small


func _toolbar() -> Array:
	var tools := [["stitch", "Stitch"], ["cross", "Cross"], ["clear", "Clear"]]
	if zoom:
		tools.append(["move", "Move"])
	tools += [["undo", "Undo"], ["redo", "Redo"], ["zoom", "Zoom out" if zoom else "Zoom in"], ["hint", "Hint"], ["back", "Menu"]]
	if not needs_zoom() and not zoom:
		tools = tools.filter(func(t: Array) -> bool: return t[0] != "zoom")
	return tools


## A short, wide screen (a phone on its side) keeps the buttons in a column
## at the right, so the board gets the height.
func _side() -> bool:
	return _s.x > _s.y * 1.3 and _s.y < 600.0


func _toolbar_rect() -> Rect2:
	if _side():
		return Rect2(_s.x - 200.0, 62.0, 200.0, _s.y - 62.0)
	var per_row := maxi(1, int((_s.x - 16.0) / 92.0))
	var rows := ceili(float(_toolbar_count()) / per_row)
	var high := rows * 58.0 + 8.0
	return Rect2(0.0, _s.y - high, _s.x, high)


func _toolbar_count() -> int:
	return 9 if zoom else 8


## The square under a point on screen, or (-1, -1).
func square_at(point: Vector2) -> Vector2i:
	var p := _p()
	if p.is_empty() or not _view.has_point(point):
		return Vector2i(-1, -1)
	var square := Vector2i(((point - _origin) / _cell).floor())
	if square.x < 0 or square.y < 0 or square.x >= p.across or square.y >= p.down:
		return Vector2i(-1, -1)
	return square


## Where a square is drawn on screen.
func square_rect(square: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(square) * _cell, Vector2(_cell, _cell))


## Pans so the keyboard's square is in view.
func _show_cursor() -> void:
	_lay_out()
	var rect := square_rect(cursor)
	if not _view.encloses(rect):
		pan.x += minf(0.0, rect.position.x - _view.position.x) + maxf(0.0, rect.end.x - _view.end.x)
		pan.y += minf(0.0, rect.position.y - _view.position.y) + maxf(0.0, rect.end.y - _view.end.y)
		_lay_out()


# ----------------------------------------------------------------- input

func _process(delta: float) -> void:
	if screen == "play" and current != "":
		seconds[current] = float(seconds.get(current, 0.0)) + delta


func _unhandled_input(event: InputEvent) -> void:
	if pictures.is_empty():
		return
	_units()
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if screen == "play":
			_lay_out()
		if event.pressed:
			_press(event.position / _u)
		else:
			_release(event.position / _u)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index != 0:
			return
		_drag(event.position / _u, event.relative / _u)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and screen == "play" and zoom:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			pan.y += 40.0 * (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			_lay_out()
			queue_redraw()
	elif event is InputEventKey:
		if not event.pressed:
			if screen == "result" and Time.get_ticks_msec() - _result_at > 150:
				_armed = true
			return
		_key(event)
		get_viewport().set_input_as_handled()


func _press(point: Vector2) -> void:
	_pressed_button = ""
	_touch_from = point
	_scrolling = false
	for b: Dictionary in _buttons:
		if b.rect.has_point(point) and b.on:
			_pressed_button = b.id
			return
	if screen != "play":
		return
	var square := square_at(point)
	if mode == "move" or (square.x < 0 and zoom and _view.has_point(point)):
		_panning = true
		_pan_from = point
	elif square.x >= 0:
		_begin_stroke(square)
		queue_redraw()


func _drag(point: Vector2, relative: Vector2) -> void:
	if screen != "play":
		# A long menu scrolls under the finger; a button dragged off isn't pressed.
		if _scrolling or point.distance_to(_touch_from) > 10.0:
			_scrolling = true
			_pressed_button = ""
			_scroll -= relative.y
			queue_redraw()
		return
	if _panning:
		pan -= relative
		_lay_out()
		queue_redraw()
	elif not _stroke.is_empty():
		_lay_out()
		var square := Vector2i(((point - _origin) / _cell).floor())
		var p := _p()
		square = square.clamp(Vector2i.ZERO, Vector2i(p.across - 1, p.down - 1))
		_drag_to(square)
		queue_redraw()


func _release(point: Vector2) -> void:
	if screen == "result" and Time.get_ticks_msec() - _result_at > 150:
		if _armed or _pressed_button != "":
			_armed = true
	_panning = false
	if not _stroke.is_empty():
		_end_stroke()
	if _pressed_button != "":
		var id := _pressed_button
		_pressed_button = ""
		for b: Dictionary in _buttons:
			if b.id == id and b.rect.has_point(point) and b.on:
				act(id)
				return


## Does what a button does. Also how the keyboard presses buttons.
func act(id: String) -> void:
	if screen == "result" and not _armed:
		return
	if id.begins_with("collection:"):
		open_collection(id.trim_prefix("collection:"))
	elif id.begins_with("play:"):
		play(id.trim_prefix("play:"))
	elif id.begins_with("pick:"):
		picked = id.trim_prefix("pick:")
		queue_redraw()
	elif id in ["stitch", "cross", "clear", "move"]:
		mode = id
		if id != "move":
			settings.mode = id
		queue_redraw()
	else:
		match id:
			"tutorial": play(tutorial_key())
			"skip": skip_tutorial()
			"gallery": open_gallery()
			"keys":
				screen = "keys"
				focus = 0
				queue_redraw()
			"menu": open_menu()
			"undo": step_back()
			"redo": step_forward()
			"zoom":
				zoom = not zoom
				if not zoom and mode == "move":
					mode = settings.mode
				_show_cursor()
				queue_redraw()
			"hint": ask_hint()
			"back":
				var p := _p()
				open_collection(p.collection if not p.is_empty() else collections[0])
			"next": next_picture()
			"replay": replay(current)
			"thread":
				if solved.has(picked):
					solved[picked].thread = (int(solved[picked].thread) + 1) % _threads.size()
					_save()
					queue_redraw()
			"replay-picked": replay(picked)


func _key(event: InputEventKey) -> void:
	var code := event.keycode
	if event.echo and not code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return
	if screen == "result" and not _armed:
		return
	if code == KEY_F1 or code == KEY_K or (event.unicode == 63):
		if screen == "keys":
			open_menu()
		else:
			act("keys")
		return
	if screen != "play":
		var ids := _buttons.filter(func(b: Dictionary) -> bool: return b.on).map(func(b: Dictionary) -> String: return b.id)
		if ids.is_empty():
			return
		match code:
			KEY_DOWN, KEY_RIGHT, KEY_TAB:
				focus = posmod(focus + 1, ids.size())
				reveal(ids[focus])
			KEY_UP, KEY_LEFT:
				focus = posmod(focus - 1, ids.size())
				reveal(ids[focus])
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				act(ids[clampi(focus, 0, ids.size() - 1)])
				return
			KEY_ESCAPE, KEY_BACKSPACE:
				if screen == "collection" or screen == "gallery" or screen == "keys":
					open_menu()
				elif screen == "result":
					act("back")
				return
		queue_redraw()
		return
	var p := _p()
	var arrows := {KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}
	if arrows.has(code):
		cursor = (cursor + arrows[code]).clamp(Vector2i.ZERO, Vector2i(p.across - 1, p.down - 1))
		if event.shift_pressed:
			mark(cursor, settings.mode)
		_show_cursor()
		queue_redraw()
		return
	match code:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: mark(cursor, "stitch")
		KEY_X, KEY_PERIOD: mark(cursor, "cross")
		KEY_BACKSPACE, KEY_DELETE: mark(cursor, "clear")
		KEY_Z:
			if event.shift_pressed:
				step_forward()
			else:
				step_back()
		KEY_Y: step_forward()
		KEY_H: ask_hint()
		KEY_EQUAL, KEY_PLUS, KEY_MINUS, KEY_KP_ADD, KEY_KP_SUBTRACT:
			if needs_zoom() or zoom:
				act("zoom")
		KEY_1: act("stitch")
		KEY_2: act("cross")
		KEY_3: act("clear")
		KEY_ESCAPE, KEY_M: act("back")


# ----------------------------------------------------------------- drawing

func _title_of(p: Dictionary) -> String:
	return p.name if solved.has(p.key) else "%d×%d" % [p.across, p.down]


func _panel(rect: Rect2, fill := 0.86) -> void:
	draw_rect(rect, Color(Jewel.INK, fill))
	draw_rect(rect, Jewel.AMETHYST, false, 2.0)


## Words are drawn at the screen's own pixel size, not drawn small and
## scaled up with everything else, so they stay sharp on a phone.
func _words(text: String, at: Vector2, size_px: int, colour: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_set_transform(Vector2(0.0, -_scroll * _u), 0.0, Vector2.ONE)
	var px := roundi(size_px * _u)
	if width > 0.0:
		# Too long for its place: smaller, rather than cut off mid-word.
		var wide := _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if wide > width * _u:
			px = maxi(roundi(size_px * _u * 0.6), floori(px * width * _u / wide))
	draw_string(_font(), at * _u, text, align, width * _u if width > 0.0 else -1.0, px, colour)
	draw_set_transform(Vector2(0.0, -_scroll * _u), 0.0, Vector2(_u, _u))


## Wrapped words, all of them (no line cap), sharp like `_words`.
func _lines(text: String, at: Vector2, width: float, size_px: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_set_transform(Vector2(0.0, -_scroll * _u), 0.0, Vector2.ONE)
	draw_multiline_string(_font(), at * _u, text, align, width * _u, roundi(size_px * _u), -1, colour)
	draw_set_transform(Vector2(0.0, -_scroll * _u), 0.0, Vector2(_u, _u))


## How tall wrapped words are, in dp.
func lines_height(text: String, width: float, size_px: int) -> float:
	var px := roundi(size_px * _u)
	return _font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width * _u, px).y / _u


func _wrapped(text: String, rect: Rect2, size_px: int, colour: Color) -> float:
	_lines(text, rect.position + Vector2(0, size_px), rect.size.x, size_px, colour)
	return rect.position.y + lines_height(text, rect.size.x, size_px)


func _button(id: String, words: String, rect: Rect2, on := true, chosen := false) -> void:
	_buttons.append({"id": id, "rect": Rect2(rect.position - Vector2(0.0, _scroll), rect.size), "words": words, "on": on})
	_content_h = maxf(_content_h, rect.end.y + 12.0)
	var keyboard := screen != "play" and on and _buttons.filter(func(b: Dictionary) -> bool: return b.on).size() - 1 == focus
	var fill := Jewel.AMETHYST if chosen else Jewel.INK.lightened(0.1)
	draw_rect(rect, Color(fill, 0.95 if on else 0.4))
	draw_rect(rect, Jewel.CITRINE if keyboard or chosen else Jewel.AMETHYST, false, 3.0 if keyboard else 2.0)
	var font_px := 18 if rect.size.x < 110 else 20
	_words(words, Vector2(rect.position.x, rect.position.y + rect.size.y / 2.0 + font_px * 0.35), font_px,
		Jewel.PEARL if on else Jewel.PEARL.darkened(0.5), rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw() -> void:
	_units()
	if screen == "play":
		_scroll = 0.0
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _content_h - _s.y))
	draw_set_transform(Vector2(0.0, -_scroll * _u), 0.0, Vector2(_u, _u))
	_buttons = []
	_content_h = 0.0
	if pictures.is_empty():
		return
	match screen:
		"menu": _draw_menu()
		"collection": _draw_collection()
		"play": _draw_play()
		"result": _draw_result()
		"gallery": _draw_gallery()
		"keys": _draw_keys()


## The screen's title, and a line under it, both wrapped to fit. Gives
## back where the rest of the screen starts.
func _heading(text: String, sub: String = "") -> float:
	var title_h := maxf(34.0, lines_height(text, _s.x - 28, 28))
	var bar := title_h + 26.0
	_panel(Rect2(0, 0, _s.x, bar), 0.9)
	_lines(text, Vector2(14, 12 + 28 * 0.85), _s.x - 28, 28, Jewel.PEARL)
	if sub != "":
		var sub_h := lines_height(sub, _s.x - 28, 18)
		_lines(sub, Vector2(14, bar + 8 + 18 * 0.85), _s.x - 28, 18, Jewel.PEARL.darkened(0.15))
		return bar + sub_h + 20.0
	return bar + 12.0


## Row i of a list of buttons. Rows are always 70 apart, whatever the
## height asked for, so a shorter button never reaches up into the one above.
func _list_rect(i: int, y: float, high := 60.0) -> Rect2:
	var width := minf(_s.x - 28.0, 620.0)
	return Rect2((_s.x - width) / 2.0, y + i * 70.0, width, high)


func _draw_menu() -> void:
	var title := "Stitchgrid"
	var first := str(Variations.rule("menu.first", ""))
	if first != "":
		title += " " + first
	var y := _heading(title, "Fill in squares so each row and column matches its numbers. A picture comes out.")
	var i := 0
	if notice != "":
		_wrapped(notice, Rect2(14, y, _s.x - 28, 60), 17, Jewel.RUBY.lightened(0.3))
		y += 64
	for line in problems:
		_words(line, Vector2(14, y + 16), 16, Jewel.RUBY.lightened(0.2), _s.x - 28)
		y += 22
	if not tutorial_done:
		_button("tutorial", "Start here: learn to stitch (5×5)", _list_rect(i, y))
		i += 1
		_button("skip", "Skip the lesson: I know how", _list_rect(i, y))
		i += 1
	for collection: String in collections:
		var list := in_collection(collection)
		var done := list.filter(func(p: Dictionary) -> bool: return solved.has(p.key)).size()
		_button("collection:" + collection, "%s   %d of %d" % [collection, done, list.size()], _list_rect(i, y))
		i += 1
	_button("gallery", "Gallery: %d finished" % solved.size(), _list_rect(i, y))
	i += 1
	_button("keys", "Keys and controls", _list_rect(i, y))
	if tutorial_done:
		var rect := _list_rect(i + 1, y, 44)
		_button("tutorial", "The lesson again", rect)


func _draw_collection() -> void:
	var list := in_collection(shelf)
	var done := list.filter(func(p: Dictionary) -> bool: return solved.has(p.key)).size()
	var y := _heading(shelf, "%d of %d stitched. A picture's name shows once it's finished." % [done, list.size()])
	var across := maxi(2, int((_s.x - 20.0) / 150.0))
	var tile := (_s.x - 20.0 - (across - 1) * 10.0) / across
	var high := 104.0
	for i in list.size():
		var p: Dictionary = list[i]
		var rect := Rect2(10.0 + (i % across) * (tile + 10.0), y + (i / across) * (high + 10.0), tile, high)
		var words := _title_of(p)
		if boards.has(p.key) and not solved.has(p.key):
			words += " · started"
		_button("play:" + p.key, "", rect)
		if solved.has(p.key):
			_thumb(p, Rect2(rect.position + Vector2(8, 8), Vector2(rect.size.x - 16, high - 40)), _threads[solved[p.key].thread])
		elif p.habitat != "":
			_lines(p.habitat, rect.position + Vector2(10, 30), rect.size.x - 20, 16, Jewel.PEARL.darkened(0.2), HORIZONTAL_ALIGNMENT_CENTER)
		_words(words, Vector2(rect.position.x, rect.end.y - 12), 17, Jewel.PEARL, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if not p.fair:
			_words("freeform", rect.position + Vector2(8, 20), 14, Jewel.CITRINE)
	var rows := ceili(float(list.size()) / across)
	_button("menu", "Back", _list_rect(0, y + rows * (high + 10.0) + 4.0, 50))


func _thumb(p: Dictionary, rect: Rect2, thread: Color) -> void:
	var cell := minf(rect.size.x / p.across, rect.size.y / p.down)
	var at := rect.position + (rect.size - Vector2(p.across, p.down) * cell) / 2.0
	for i in p.grid.size():
		if p.grid[i] == 1:
			draw_rect(Rect2(at + Vector2(i % p.across, i / p.across) * cell, Vector2(cell, cell)).grow(-cell * 0.06), thread)


func _play_heading() -> String:
	var p := _p()
	return "%s · %s" % [p.collection, _title_of(p)]


func _heading_height() -> float:
	return maxf(34.0, lines_height(_play_heading(), _s.x - 28, 28)) + 26.0


## The words over the board: a hint, the lesson's coach, or a message.
func _note() -> String:
	if not hint.is_empty():
		return str(hint.words)
	if coach != "":
		return coach
	return message


func _note_width() -> float:
	return _toolbar_rect().position.x if _side() else _s.x


## The note's panel is as tall as all its words, however many lines.
func _note_height() -> float:
	var note := _note()
	if note == "":
		return 0.0
	return lines_height(note, _note_width() - 24, 16) + 14.0


func _draw_play() -> void:
	var p := _p()
	_lay_out()
	_heading(_play_heading())
	var note := _note()
	if note != "":
		var wide := _note_width()
		var top := _heading_height()
		_panel(Rect2(0, top, wide, _note_height()), 0.8)
		_lines(note, Vector2(12, top + 6 + 16 * 0.85), wide - 24, 16, Jewel.PEARL)
	var cloth: Color = _tint.cloth
	draw_rect(_view.grow(4), Color(Jewel.INK, 0.7))
	var lit_line := -1
	var lit_column := false
	if not hint.is_empty() and hint.line >= 0:
		lit_line = hint.line
		lit_column = hint.column
	# Squares, clipped to the view.
	for y in p.down:
		for x in p.across:
			var rect := square_rect(Vector2i(x, y))
			if not rect.intersects(_view):
				continue
			var shown := rect.intersection(_view).grow(-1.0)
			var state: int = cells[y * p.across + x]
			var focused: bool = y == cursor.y or x == cursor.x
			draw_rect(shown, cloth.lightened(0.08) if focused else cloth)
			if (not lit_column and y == lit_line) or (lit_column and x == lit_line):
				draw_rect(shown, Color(Jewel.CITRINE, 0.22))
			if not _view.encloses(rect):
				if state == STITCHED:
					draw_rect(shown, _tint.stitch)
				continue
			var inner := rect.grow(-maxf(2.0, _cell * 0.08))
			match state:
				STITCHED:
					draw_rect(inner, _tint.stitch)
					# A stitch: one bold slant, so it reads without colour.
					draw_line(inner.position + inner.size * Vector2(0.25, 0.75), inner.position + inner.size * Vector2(0.75, 0.25), Jewel.INK, maxf(2.0, _cell * 0.1))
				CROSSED:
					var c := rect.grow(-_cell * 0.28)
					draw_line(c.position, c.end, _tint.cross.lightened(0.25), maxf(2.0, _cell * 0.07))
					draw_line(Vector2(c.end.x, c.position.y), Vector2(c.position.x, c.end.y), _tint.cross.lightened(0.25), maxf(2.0, _cell * 0.07))
				_:
					draw_circle(rect.get_center(), maxf(1.5, _cell * 0.05), Jewel.PEARL.darkened(0.6))
	# Every fifth line heavier, to count by.
	for x in range(0, p.across + 1):
		var at: float = _origin.x + x * _cell
		if at >= _view.position.x - 0.5 and at <= _view.end.x + 0.5:
			var heavy: bool = x % 5 == 0 or x == p.across
			draw_line(Vector2(at, _view.position.y), Vector2(at, _view.end.y), Jewel.CITRINE if heavy else Color(Jewel.INK, 0.9), 3.0 if heavy else 1.0)
	for y in range(0, p.down + 1):
		var at: float = _origin.y + y * _cell
		if at >= _view.position.y - 0.5 and at <= _view.end.y + 0.5:
			var heavy: bool = y % 5 == 0 or y == p.down
			draw_line(Vector2(_view.position.x, at), Vector2(_view.end.x, at), Jewel.CITRINE if heavy else Color(Jewel.INK, 0.9), 3.0 if heavy else 1.0)
	var c := square_rect(cursor)
	if _view.encloses(c.grow(-1)):
		draw_rect(c.grow(-1), Jewel.PEARL, false, 3.0)
	if not hint.is_empty() and hint.level == 2 and hint.square.x >= 0:
		var h := square_rect(hint.square)
		if _view.intersects(h):
			draw_rect(h.grow(2), Jewel.RUBY if hint.kind == "mistake" else Jewel.CITRINE, false, 4.0)
	# Clues, pinned beside and above the view so they stay readable while
	# a big picture is panned.
	_panel(_row_clue_rect.grow(2), 0.75)
	_panel(_column_clue_rect.grow(2), 0.75)
	for y in p.down:
		var mid: float = _origin.y + (y + 0.5) * _cell
		if mid < _view.position.y or mid > _view.end.y:
			continue
		var done: bool = line_done(false, y)
		var lit: bool = y == cursor.y or (not lit_column and y == lit_line)
		var colour: Color = Jewel.PEARL.darkened(0.55) if done else (Jewel.CITRINE if lit else Jewel.PEARL)
		if done:
			_tick(Vector2(_row_clue_rect.position.x + 2.0, mid))
		_words(_clue_words(p.row_clues[y]), Vector2(_row_clue_rect.position.x, mid + _clue_font * 0.36), _clue_font, colour,
			_row_clue_rect.size.x - 4.0, HORIZONTAL_ALIGNMENT_RIGHT)
	for x in p.across:
		var mid: float = _origin.x + (x + 0.5) * _cell
		if mid < _view.position.x or mid > _view.end.x:
			continue
		var done: bool = line_done(true, x)
		var lit: bool = x == cursor.x or (lit_column and x == lit_line)
		var colour: Color = Jewel.PEARL.darkened(0.55) if done else (Jewel.CITRINE if lit else Jewel.PEARL)
		if done:
			_tick(Vector2(mid - 6.0, _column_clue_rect.position.y + 8.0))
		var clue: Array = p.column_clues[x] if not p.column_clues[x].is_empty() else [0]
		for i in clue.size():
			var at := Vector2(mid - _cell / 2.0, _column_clue_rect.end.y - 4.0 - (clue.size() - 1 - i) * _clue_font * 1.12)
			_words(str(clue[i]), at, _clue_font, colour, _cell, HORIZONTAL_ALIGNMENT_CENTER)
	if zoom:
		var board := Vector2(p.across, p.down) * _cell
		_words("Showing columns %d–%d, rows %d–%d" % [int(pan.x / _cell) + 1, mini(p.across, int((pan.x + _view.size.x) / _cell)),
			int(pan.y / _cell) + 1, mini(p.down, int((pan.y + _view.size.y) / _cell))], Vector2(_row_clue_rect.position.x, _view.end.y + 20), 15, Jewel.PEARL.darkened(0.2),
			_view.end.x - _row_clue_rect.position.x)
	_draw_toolbar()


## A small tick beside a finished clue, so done reads without colour.
func _tick(at: Vector2) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(0, 0), at + Vector2(4, 4), at + Vector2(11, -5)]), Jewel.EMERALD.lightened(0.3), 2.5)


func _draw_toolbar() -> void:
	var tools := _toolbar()
	var bar := _toolbar_rect()
	var per_row := 2 if _side() else maxi(1, int((_s.x - 16.0) / 92.0))
	per_row = mini(per_row, tools.size())
	var width := (bar.size.x - 16.0 - (per_row - 1) * 6.0) / per_row
	var top := bar.position.y + 4.0
	_panel(bar, 0.9)
	for i in tools.size():
		var t: Array = tools[i]
		var rect := Rect2(bar.position.x + 8.0 + (i % per_row) * (width + 6.0), top + (i / per_row) * 58.0, width, 52.0)
		var on := true
		if t[0] == "undo":
			on = not undo.is_empty()
		elif t[0] == "redo":
			on = not redo.is_empty()
		# The mode buttons carry a small mark at the left: keep the words clear of it.
		_button(t[0], ("   " + t[1]) if t[0] in ["stitch", "cross", "clear"] else t[1], rect, on, t[0] == mode)
		if t[0] in ["stitch", "cross", "clear"]:
			_mode_mark(t[0], Rect2(rect.position + Vector2(6, 6), Vector2(14, 14)))


## The small mark on each mode button, the same mark the squares use.
func _mode_mark(id: String, rect: Rect2) -> void:
	match id:
		"stitch":
			draw_rect(rect, _tint.stitch)
			draw_line(rect.position + Vector2(3, 11), rect.position + Vector2(11, 3), Jewel.INK, 2.0)
		"cross":
			draw_line(rect.position, rect.end, _tint.cross.lightened(0.3), 2.0)
			draw_line(Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y), _tint.cross.lightened(0.3), 2.0)
		"clear":
			draw_rect(rect, Jewel.PEARL.darkened(0.4), false, 1.5)


func _draw_result() -> void:
	var p := _p()
	var record: Dictionary = solved.get(current, {})
	var y := _heading("You stitched: %s" % p.name, "%s · %d×%d%s" % [p.collection, p.across, p.down, (" · " + p.habitat) if p.habitat != "" else ""])
	var wide := _s.x > _s.y
	var art := Rect2(20, y + 6, _s.x * 0.5 - 30, _s.y - y - 24) if wide else Rect2(20, y + 6, _s.x - 40, _s.y - y - 260)
	_panel(art.grow(6), 0.7)
	_thumb(p, art, _threads[record.get("thread", 0)])
	var words := "Best: %s, %s." % [_time_words(int(record.get("seconds", 0))), "no hints" if int(record.get("hints", 0)) == 0 else ("1 hint" if int(record.hints) == 1 else "%d hints" % record.hints)]
	var column := Rect2(_s.x * 0.5 + 10, y + 6, _s.x * 0.5 - 30, 0) if wide else Rect2(20, art.end.y + 8, _s.x - 40, 0)
	_words(words, Vector2(column.position.x, column.position.y + 24), 18, Jewel.PEARL, column.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var list := in_collection(p.collection)
	var left := list.filter(func(q: Dictionary) -> bool: return not solved.has(q.key)).size()
	var choices := [["next", "Next picture" if left > 0 else "Back to %s" % p.collection], ["replay", "Stitch it again"], ["menu", "Menu"]]
	for i in choices.size():
		_button(choices[i][0], choices[i][1], Rect2(column.position.x, column.position.y + 44 + i * 62, column.size.x, 52))
	if not _armed:
		_words("…", Vector2(0, _s.y - 8), 14, Jewel.PEARL.darkened(0.5), _s.x, HORIZONTAL_ALIGNMENT_CENTER)


func _time_words(total: int) -> String:
	return "%d:%02d" % [total / 60, total % 60]


func _draw_gallery() -> void:
	var y := _heading("Gallery", "Every finished picture. Choose one to change its thread or stitch it again.")
	var done := pictures.filter(func(p: Dictionary) -> bool: return solved.has(p.key))
	if done.is_empty():
		_words("Nothing finished yet.", Vector2(14, y + 30), 20, Jewel.PEARL)
	var across := maxi(3, int((_s.x - 20.0) / 110.0))
	var tile := (_s.x - 20.0 - (across - 1) * 8.0) / across
	for i in done.size():
		var p: Dictionary = done[i]
		var rect := Rect2(10.0 + (i % across) * (tile + 8.0), y + (i / across) * (tile + 30.0), tile, tile + 22.0)
		_button("pick:" + p.key, "", rect, true, picked == p.key)
		_thumb(p, Rect2(rect.position + Vector2(6, 6), Vector2(tile - 12, tile - 14)), _threads[solved[p.key].thread])
		_words(p.name, Vector2(rect.position.x, rect.end.y - 6), 14, Jewel.PEARL, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var bottom := y + ceili(float(done.size()) / across) * (tile + 30.0) + 6.0
	if picked != "":
		_button("thread", "Change thread colour", _list_rect(0, bottom, 50))
		_button("replay-picked", "Stitch %s again" % picture(picked).name, _list_rect(1, bottom, 50))
		bottom += 130.0
	_button("menu", "Back", _list_rect(0, bottom, 50))


func _draw_keys() -> void:
	var y := _heading("Keys and controls")
	var text := "\n".join([
		"Touch: tap or drag across squares. The first square decides: drag from a clear square to stitch a line, from a stitched one to clear it.",
		"Stitch, Cross and Clear choose what a tap does. Zoom in on big pictures; Move, or a drag outside the squares, slides the view. The clues stay pinned.",
		"Arrow keys move the square. Space or Enter stitches, X or . crosses, Backspace clears. Shift with an arrow marks as you go.",
		"Z undoes, Y or Shift+Z redoes. H asks for a hint: first which line, then which square. + and - zoom. Esc goes back. F1 or K shows this.",
		"Hints never fill a square for you, and there's no clock to beat.",
	])
	_lines(text, Vector2(16, y + 22), _s.x - 32, 18, Jewel.PEARL)
	_button("menu", "Back", _list_rect(0, _s.y - 70, 50))
