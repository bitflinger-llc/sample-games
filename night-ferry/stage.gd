extends Control
## The screen: the picture, a box of words that write themselves out, the
## choices as buttons, and cards for the title, chapters, endings, the log
## and the menu. Sizes are in dp, so the words read the same on a phone as on
## a desk. Keys: space or enter reads on, 1 to 4 choose, Esc the menu, L the
## log, S skips lines already read.
##
## Nothing takes a press made before it showed: each new line, choice and card
## waits a moment, and a press has to start after that.

const Ferry := preload("res://layers/night-ferry/ferry.gd")
const Art := preload("res://layers/night-ferry/art.gd")
const SAVE_VERSION := 2
const GUARD := 0.35
const ENDING_GUARD := 0.9
const LETTERS_A_SECOND := 55.0
const INK := Color("17141f")
const PEARL := Color("f0ecfa")
const CITRINE := Color("f6b93b")
const AMETHYST := Color("7b4fe0")

var story: Ferry
var art: Art
var u := 1.0
var panel: PanelContainer
var scroll: ScrollContainer
var grid: GridContainer
var name_label: Label
var words: Label
var choice_box: VBoxContainer
var hint: Label
var bar: HBoxContainer
var menu_button: Button
var log_button: Button
var skip_button: Button
var cover: ColorRect
var card_panel: PanelContainer
var card_scroll: ScrollContainer
var card_title: Label
var card_body: Label
var card_buttons: VBoxContainer
var card_outer: VBoxContainer     # the scrolling words, then the buttons
var card_box: VBoxContainer       # inside the scroll: title, words (and buttons, when they don't fit below)
var card_kind := ""
var skip_read := false
var can_save := true
var notice := ""
var notice_kind := ""       # "", "newer" or "broken"
var _guard := 0.0
var _press_ok := false
var _press_at := Vector2.ZERO
var _shown := 0.0
var _skip_wait := 0.0
var _carded := ""           # the chapter scene whose card has been shown
var _ending_shown := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	story = Ferry.new({
		"scenes": Variations.rule("story.scenes", {}),
		"start": Variations.rule("story.start", ""),
		"chapters": Variations.rule("story.chapters", []),
		"clues": Variations.rule("story.clues", {}),
		"endings": Variations.rule("story.endings", []),
	})
	_build()
	_load()
	resized.connect(_fit)
	_fit()
	_title()


# --- Saving ------------------------------------------------------------------

## What the save keeps: this reading, and across readings what has been read,
## the endings found and the chapters reached.
func save_value() -> Dictionary:
	return {"version": SAVE_VERSION, "story": story.snapshot(), "skip_read": skip_read}


func _load() -> void:
	var saved: Variant = Variations.loaded("night-ferry", null)
	if saved == null:
		return
	if saved is Dictionary and int(saved.get("version", 0)) > SAVE_VERSION:
		can_save = false
		notice_kind = "newer"
		notice = "This save was made by a newer Night Ferry. Update the game to carry on. Nothing in this save will be changed."
		return
	if saved is Dictionary and int(saved.get("version", 0)) == SAVE_VERSION and saved.get("story") is Dictionary and story.restore(saved.story):
		skip_read = bool(saved.get("skip_read", false))
		return
	can_save = false
	notice_kind = "broken"
	notice = "This save couldn't be read, so you're starting fresh. It won't be written over until you begin a new crossing."


func _save() -> void:
	if not can_save:
		return
	var label := "The first crossing" if story.classic else ("Chapter %d: %s" % [story.chapter, story.chapter_title(story.chapter)] if story.chapter > 0 else "The Night Ferry")
	Variations.checkpoint(label)


# --- Building ----------------------------------------------------------------

func _style(colour: Color, border: Color, radius: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(radius))
	return box


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press)
	_style_button(b)
	return b


func _style_button(b: Button) -> void:
	var r := 10.0 * u
	b.add_theme_stylebox_override("normal", _style(Color("2c2447"), AMETHYST, r))
	b.add_theme_stylebox_override("hover", _style(Color("3a2f5e"), CITRINE, r))
	b.add_theme_stylebox_override("pressed", _style(Color("4a3a78"), CITRINE, r))
	b.add_theme_stylebox_override("focus", _style(Color(0, 0, 0, 0), CITRINE, r))
	b.add_theme_stylebox_override("disabled", _style(Color("231d38"), Color("4a3f6e"), r))
	b.add_theme_color_override("font_color", PEARL)
	b.add_theme_color_override("font_hover_color", PEARL)
	b.add_theme_color_override("font_pressed_color", PEARL)
	b.add_theme_color_override("font_focus_color", PEARL)
	b.add_theme_color_override("font_disabled_color", Color(PEARL, 0.6))
	b.add_theme_font_size_override("font_size", int(19.0 * u))
	b.custom_minimum_size = Vector2(0, 52.0 * u)


func _build() -> void:
	art = Art.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(scroll)
	grid = GridContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)
	var talk := VBoxContainer.new()
	talk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(talk)
	name_label = Label.new()
	talk.add_child(name_label)
	words = Label.new()
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk.add_child(words)
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	talk.add_child(hint)
	choice_box = VBoxContainer.new()
	choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(choice_box)
	bar = HBoxContainer.new()
	add_child(bar)
	menu_button = _button("Menu", _menu)
	log_button = _button("Log", _log)
	skip_button = _button("Skip read", _toggle_skip)
	for b in [skip_button, log_button, menu_button]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		bar.add_child(b)
	cover = ColorRect.new()
	cover.color = Color(INK, 0.72)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(cover)
	card_panel = PanelContainer.new()
	cover.add_child(card_panel)
	card_outer = VBoxContainer.new()
	card_panel.add_child(card_outer)
	card_scroll = ScrollContainer.new()
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_outer.add_child(card_scroll)
	card_box = VBoxContainer.new()
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.add_child(card_box)
	card_title = Label.new()
	card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(card_title)
	card_body = Label.new()
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_box.add_child(card_body)
	card_buttons = VBoxContainer.new()
	card_box.add_child(card_buttons)


## dp: how many of the screen's units make one density-independent pixel.
func units() -> float:
	var screen := get_viewport().get_visible_rect().size
	var density := DisplayServer.screen_get_scale()
	if DisplayServer.get_name() == "Android":
		density = DisplayServer.screen_get_dpi() / 160.0
	var window := Vector2(get_window().size) / maxf(1.0, density)
	return clampf(screen.x / window.x, 0.5, 6.0) if window.x > 0.0 else 1.0


func portrait() -> bool:
	return size.y > size.x


func _fit() -> void:
	u = units()
	art.u = u
	var m := 12.0 * u
	panel.add_theme_stylebox_override("panel", _padded(_style(Color(INK, 0.93), AMETHYST, 14.0 * u), 16.0 * u))
	card_panel.add_theme_stylebox_override("panel", _padded(_style(Color("1d1830"), CITRINE, 16.0 * u), 20.0 * u))
	name_label.add_theme_font_size_override("font_size", int(18.0 * u))
	words.add_theme_font_size_override("font_size", int(20.0 * u))
	words.add_theme_color_override("font_color", PEARL)
	words.add_theme_constant_override("line_spacing", int(4.0 * u))
	hint.add_theme_font_size_override("font_size", int(15.0 * u))
	hint.add_theme_color_override("font_color", Color(PEARL, 0.65))
	card_title.add_theme_font_size_override("font_size", int(26.0 * u))
	card_title.add_theme_color_override("font_color", CITRINE)
	card_body.add_theme_font_size_override("font_size", int(19.0 * u))
	card_body.add_theme_color_override("font_color", PEARL)
	card_body.add_theme_constant_override("line_spacing", int(4.0 * u))
	for box in [choice_box, card_buttons]:
		box.add_theme_constant_override("separation", int(10.0 * u))
	grid.add_theme_constant_override("h_separation", int(16.0 * u))
	grid.add_theme_constant_override("v_separation", int(12.0 * u))
	bar.add_theme_constant_override("separation", int(8.0 * u))
	for b in [menu_button, log_button, skip_button] + choice_box.get_children() + card_buttons.get_children():
		_style_button(b)
	for b in [menu_button, log_button, skip_button]:
		b.add_theme_font_size_override("font_size", int(16.0 * u))
		b.custom_minimum_size = Vector2(56.0 * u, 48.0 * u)
	bar.position = Vector2(size.x - m - bar.get_combined_minimum_size().x, m)
	bar.size = bar.get_combined_minimum_size()
	var card_w := minf(size.x - 2.0 * m, 640.0 * u)
	card_panel.custom_minimum_size = Vector2(card_w, 0)
	_place_panel()
	_place_card()
	_place_panel.call_deferred()
	_place_card.call_deferred()


func _padded(box: StyleBoxFlat, pad: float) -> StyleBoxFlat:
	box.content_margin_left = pad
	box.content_margin_right = pad
	box.content_margin_top = pad * 0.8
	box.content_margin_bottom = pad * 0.8
	return box


## The box of words sits at the bottom, as tall as its words and choices
## need, and the picture has the rest. On a wide, short screen, such as a
## phone on its side, the box stands on the right and the picture on the left.
func _place_panel() -> void:
	var m := 12.0 * u
	var side := not portrait() and size.y / u < 560.0
	bar.position = Vector2(size.x - m - bar.size.x, m)
	var top := bar.position.y + bar.size.y + 4.0 * u
	var wide := not side and not portrait() and size.x > 630.0 * u and choice_box.get_child_count() > 0 and choice_box.visible
	grid.columns = 2 if wide else 1
	var width := minf(size.x - 2.0 * m, 900.0 * u)
	if side:
		width = minf(size.x * 0.58, 560.0 * u)
	var pad := 32.0 * u
	var inner := width - pad
	grid.custom_minimum_size = Vector2(inner, 0)
	var text_width := (inner - 16.0 * u) * 0.55 if wide else inner
	words.custom_minimum_size = Vector2(text_width, 0)
	var choice_width := (inner - 16.0 * u) * 0.45 if wide else inner
	choice_box.custom_minimum_size = Vector2(choice_width, 0)
	# A button that wraps its words needs its width set to know its height.
	for b in choice_box.get_children():
		b.custom_minimum_size = Vector2(choice_width, 52.0 * u)
	var want := grid.get_combined_minimum_size().y + pad * 0.8
	if side:
		# The buttons move to the picture's corner, so the words get the
		# whole height.
		bar.position = Vector2(m, m)
		# A little more room below than above, so the box's lower edge is
		# never lost at the bottom of a short screen.
		var low := m + 8.0 * u
		var tall_side := minf(size.y - m - low, maxf(want, size.y * 0.5))
		panel.size = Vector2(width, tall_side)
		panel.position = Vector2(size.x - width - m, size.y - tall_side - low)
		scroll.custom_minimum_size = Vector2(0, tall_side - pad * 0.8)
		art.frame = Rect2(0, top, panel.position.x - 6.0 * u, size.y - top - m)
		art.queue_redraw()
		return
	var most := size.y * (0.84 if portrait() else 0.8) - m
	var least := size.y * (0.3 if portrait() else 0.34)
	var tall := clampf(want, least, most)
	panel.size = Vector2(width, tall)
	panel.position = Vector2((size.x - width) / 2.0, size.y - tall - m)
	scroll.custom_minimum_size = Vector2(0, tall - pad * 0.8)
	art.frame = Rect2(0, top, size.x, maxf(40.0 * u, panel.position.y - top - 6.0 * u))
	art.queue_redraw()


## The buttons stay in sight below the words, which scroll (so Back is
## never lost under a long list). Only when the buttons alone would take
## more than about half the screen do they scroll along with the words.
func _place_card() -> void:
	var m := 12.0 * u
	var width := card_panel.custom_minimum_size.x
	for b in card_buttons.get_children():
		b.custom_minimum_size = Vector2(width - 40.0 * u, 52.0 * u)
	card_body.custom_minimum_size = Vector2(width - 40.0 * u, 0)
	card_title.custom_minimum_size = Vector2(width - 40.0 * u, 0)
	card_outer.add_theme_constant_override("separation", int(12.0 * u))
	card_box.add_theme_constant_override("separation", int(8.0 * u))
	var room := size.y - 2.0 * m - 32.0 * u
	var buttons_tall := card_buttons.get_combined_minimum_size().y
	var pin := buttons_tall + 12.0 * u <= room * 0.55
	var holder := card_outer if pin else card_box
	if card_buttons.get_parent() != holder:
		card_buttons.get_parent().remove_child(card_buttons)
		holder.add_child(card_buttons)
	var words_tall := card_box.get_combined_minimum_size().y
	var below := buttons_tall + 12.0 * u if pin else 0.0
	var scroll_tall := minf(words_tall, room - below)
	card_scroll.custom_minimum_size = Vector2(0, scroll_tall)
	var tall := scroll_tall + below + 32.0 * u
	card_panel.size = Vector2(width, tall)
	card_panel.position = Vector2((size.x - width) / 2.0, (size.y - tall) / 2.0)


# --- Cards -------------------------------------------------------------------

## A card over everything: a title, some words, and buttons. Buttons wait a
## moment before they take a press.
func _card(kind: String, title: String, body: String, buttons: Array, wait := GUARD) -> void:
	card_kind = kind
	cover.visible = true
	card_title.text = title
	card_body.text = body
	card_body.visible = body != ""
	for child in card_buttons.get_children():
		child.queue_free()
		card_buttons.remove_child(child)
	for pair in buttons:
		var b := _button(str(pair[0]), pair[1])
		b.disabled = true
		card_buttons.add_child(b)
	_guard = wait
	_press_ok = false
	card_scroll.scroll_vertical = 0
	_fit()
	Variations.emit_event("card.shown", {"kind": kind})


func _close_card() -> void:
	card_kind = ""
	cover.visible = false


func _title() -> void:
	var buttons := []
	var has_reading := story.scene != "" and not story.finished
	if has_reading:
		var where := "the first crossing" if story.classic else story.chapter_title(story.chapter)
		buttons.append(["Continue: " + where, _resume])
	buttons.append(["New crossing", _ask_new])
	if story.reached.size() > 1:
		buttons.append(["Chapters", _chapters])
	buttons.append(["Endings: %d of %d found" % [story.found_count(), story.endings_total()], _gallery])
	buttons.append(["The first crossing, as it was", func() -> void: _new(true)])
	var body := "Six crossings on the night boat, a month apart. A stranger at the rail, a locked case, and a clock that stopped at ten past one."
	if notice != "":
		body = notice + "\n\n" + body
	_card("title", str(Variations.rule("story.title", "The Night Ferry")), body, buttons)


func _ask_new() -> void:
	if story.scene != "" and not story.finished:
		_card("confirm", "Start again?", "Your place in %s will be lost. Endings you've found stay found, and so do chapters you've reached." % ("the first crossing" if story.classic else story.chapter_title(story.chapter)),
			[["Start from November", func() -> void: _new(false)], ["Back", _title]])
	else:
		_new(false)


func _new(first_crossing: bool) -> void:
	if notice_kind == "broken" and not first_crossing:
		# Starting a new crossing is the reader's say-so to replace what
		# couldn't be read.
		can_save = true
		notice = ""
		notice_kind = ""
	story.begin(first_crossing)
	_carded = ""
	_show()


func _resume() -> void:
	_carded = story.scene
	_show()


func _chapters() -> void:
	var buttons := []
	var numbers := story.reached.keys()
	numbers.sort_custom(func(a, b) -> bool: return int(a) < int(b))
	for n in numbers:
		var at := int(n)
		buttons.append(["%d  %s" % [at, story.chapter_title(at)], func() -> void: _from_chapter(str(at))])
	buttons.append(["Back", _title])
	_card("chapters", "Chapters", "Start again from the beginning of a chapter you've reached, as things stood then.", buttons)


func _from_chapter(n: String) -> void:
	var saved: Dictionary = story.reached[n]
	story.restore_reading(saved)
	story.go(str(saved.scene))
	_carded = ""
	_show()


func _gallery() -> void:
	var lines := []
	for e in story.endings:
		var got: bool = story.found.has(str(e.id))
		lines.append(("%s  %s" % ["\u2605" if got else "\u2606", e.title]) if got else ("\u2606  Not found yet. %s" % str(e.get("hint", ""))))
	_card("endings", "Endings: %d of %d" % [story.found_count(), story.endings_total()], "\n\n".join(lines), [["Back", _title]])


func _menu() -> void:
	if card_kind != "":
		return
	_card("menu", "Paused", "", [["Carry on", _carry_on], ["Log", _log], ["Skip read lines: %s" % ("on" if skip_read else "off"), func() -> void:
		_toggle_skip()
		_menu()], ["Title", _title]])


func _carry_on() -> void:
	_close_card()
	_guard = GUARD


func _log() -> void:
	var parts := []
	if not story.clues.is_empty():
		var known := ["What you know"]
		for id in story.clues:
			known.append("\u2022 " + str(story.clue_words.get(id, id)))
		parts.append("\n".join(known))
	parts.append("What was said")
	for line in story.log.slice(maxi(0, story.log.size() - 30)):
		parts.append(("%s: %s" % [_name_of(str(line[0])), line[1]]) if str(line[0]) != "" else str(line[1]))
	_card("log", "Log", "\n\n".join(parts), [["Back", _carry_on]])
	# The newest lines are at the bottom.
	await get_tree().process_frame
	card_scroll.scroll_vertical = int(card_scroll.get_v_scroll_bar().max_value)


func _toggle_skip() -> void:
	skip_read = not skip_read
	skip_button.text = "Skip read: on" if skip_read else "Skip read"
	_save()


# --- The story ---------------------------------------------------------------

func _name_of(who: String) -> String:
	var people: Dictionary = Variations.rule("story.people", {})
	var p: Dictionary = people.get(who, {})
	var named: Dictionary = p.get("named", {})
	if not named.is_empty() and str(named.get("clue", "")) in story.clues:
		return str(named.get("name", who))
	return str(p.get("name", who))


func _show() -> void:
	var f := story.facts()
	if f.has("chapter") and _carded != story.scene and not story.classic:
		_carded = story.scene
		_save()
		Variations.emit_event("chapter.started", {"chapter": story.chapter, "title": story.chapter_title(story.chapter)})
		var title := story.chapter_title(story.chapter)
		_card("chapter", "Chapter %d" % story.chapter, title, [["Begin", _show]])
		return
	_close_card()
	_ending_shown = false
	var who := str(f.get("who", ""))
	var people: Dictionary = Variations.rule("story.people", {})
	var present: Array = f.get("people", [who] if who != "" else [])
	if who != "" and not who in present:
		present = present + [who]
	var list := []
	for name in present:
		var p: Dictionary = people.get(name, {}).duplicate()
		p.name = name
		list.append(p)
	var places: Dictionary = Variations.rule("story.places", {})
	art.show_scene(str(f.get("place", "")), places.get(str(f.get("place", "")), {}), list, who, f.get("props", []))
	name_label.text = _name_of(who) if who != "" else ""
	name_label.visible = who != ""
	name_label.add_theme_color_override("font_color", Color(str(people.get(who, {}).get("colour", "f0ecfa"))))
	words.text = story.says()
	words.add_theme_color_override("font_color", PEARL if who != "" else Color("d9d2ec"))
	_shown = float(words.text.length()) if skip_read and story.read.has(story.scene) else 0.0
	words.visible_characters = int(_shown)
	_skip_wait = 0.18
	for child in choice_box.get_children():
		choice_box.remove_child(child)
		child.queue_free()
	var shown := story.choices()
	for i in shown.size():
		var b := _button("%d  %s" % [i + 1, shown[i].text], _choose.bind(i))
		b.disabled = true
		choice_box.add_child(b)
	choice_box.visible = false
	hint.text = ""
	_guard = GUARD
	_press_ok = false
	Variations.emit_event("scene.shown", {"scene": story.scene})
	if f.has("ending"):
		Variations.emit_event("story.ended", {"ending": str(f.ending), "found": story.found_count()})
	_save()
	_fit()
	_update_written()


## Shows the rest of the words at once.
func finish_words() -> void:
	_shown = words.text.length()
	words.visible_characters = -1
	_update_written()


func written() -> bool:
	return _shown >= words.text.length()


func _update_written() -> void:
	if not written():
		return
	story.read[story.scene] = true
	var f := story.facts()
	if choice_box.get_child_count() > 0:
		if not choice_box.visible:
			# The choices come up unpressable for a moment, so the tap that
			# finished the words can't pick one.
			choice_box.visible = true
			for b in choice_box.get_children():
				b.disabled = true
			_guard = maxf(_guard, GUARD)
			_fit()
			_show_last_choice.call_deferred()
	elif f.has("ending"):
		hint.text = "Tap to see the ending"
	elif f.has("end_chapter"):
		hint.text = "Tap: next month"
	else:
		hint.text = "Tap to read on"


## When the words and choices are taller than their box (a phone on its
## side), scroll just far enough that the last choice is in sight.
func _show_last_choice() -> void:
	await get_tree().process_frame
	if choice_box.get_child_count() > 0 and choice_box.visible:
		scroll.ensure_control_visible(choice_box.get_child(choice_box.get_child_count() - 1))


func read_on() -> void:
	if card_kind != "" or _guard > 0.0:
		return
	if not written():
		finish_words()
		_guard = 0.15
		return
	var f := story.facts()
	if choice_box.get_child_count() > 0:
		return
	if f.has("ending"):
		_ending()
		return
	var before := story.scene
	story.read_on()
	if story.scene != before:
		_show()


func _choose(i: int) -> void:
	if card_kind != "" or _guard > 0.0 or not written():
		return
	var shown := story.choices()
	if i < 0 or i >= shown.size():
		return
	Variations.emit_event("choice.made", {"scene": story.scene, "choice": str(shown[i].text)})
	story.choose(i)
	_show()


func _ending() -> void:
	if _ending_shown:
		return
	_ending_shown = true
	var f := story.facts()
	story.finished = true
	_save()
	var body := "Ending %d of %d found." % [story.found_count(), story.endings_total()]
	if story.classic:
		body += "\nThat was the first crossing, as it used to be told."
	_card("ending", str(f.get("ending", "The End")), body, [["Cross again", _title], ["Endings", _gallery]], ENDING_GUARD)


func _process(delta: float) -> void:
	if _guard > 0.0:
		_guard = maxf(0.0, _guard - delta)
		if _guard == 0.0:
			for b in choice_box.get_children() + card_buttons.get_children():
				b.disabled = false
			if card_kind != "" and card_buttons.get_child_count() > 0:
				card_buttons.get_child(0).grab_focus()
	if card_kind != "":
		return
	if not written():
		_shown = minf(_shown + delta * LETTERS_A_SECOND, words.text.length())
		words.visible_characters = int(_shown)
		_update_written()
	elif skip_read and story.read.has(story.scene) and choice_box.get_child_count() == 0 and not story.facts().has("ending") and _guard == 0.0:
		_skip_wait -= delta
		if _skip_wait <= 0.0:
			read_on()


# --- Input -------------------------------------------------------------------

func _on_button(point: Vector2) -> bool:
	for b in [menu_button, log_button, skip_button] + choice_box.get_children():
		if b.is_visible_in_tree() and b.get_global_rect().has_point(point):
			return true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.keycode
		if card_kind != "":
			if key == KEY_ESCAPE and card_kind in ["menu", "log"]:
				_carry_on()
				get_viewport().set_input_as_handled()
			return
		if key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			read_on()
			get_viewport().set_input_as_handled()
		elif key >= KEY_1 and key <= KEY_4:
			_choose(key - KEY_1)
			get_viewport().set_input_as_handled()
		elif key in [KEY_ESCAPE, KEY_M]:
			_menu()
			get_viewport().set_input_as_handled()
		elif key in [KEY_L, KEY_J]:
			_log()
			get_viewport().set_input_as_handled()
		elif key == KEY_S:
			_toggle_skip()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if card_kind != "" or _on_button(event.position):
			return
		if event.pressed:
			_press_ok = _guard == 0.0
			_press_at = event.position
		elif _press_ok:
			_press_ok = false
			# A drag scrolls the words; only a tap reads on.
			if event.position.distance_to(_press_at) < 14.0 * u:
				read_on()
