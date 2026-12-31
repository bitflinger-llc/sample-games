extends Node
## The child still creates its own native controls above the den. The generic
## den.modal event lets any overlay pause the care simulation without knowing
## the parent's implementation. Its own name has a separate save part.
const OWNER := "burrowmate-name-tag"
const VERSION := 1
var _window: PanelContainer
var _box: LineEdit
var _tag: Button
var _shade: ColorRect
var _ask: Label
var _done: Button
var _cancel: Button
var _column: VBoxContainer
var _frame: Control
var _name := ""
var _unsupported := false

func _ready() -> void:
	Variations.set_rule("name.unnamed", "Your burrowmate")
	Variations.set_rule("name.ask", "What's your burrowmate called?")
	Variations.set_rule("name.example", "Pip")
	Variations.set_rule("name.longest", 16)
	var old: Variant = Variations.loaded("burrowmate-name-tag")
	if old is Dictionary:
		if (old.get("version") is int or old.get("version") is float) and float(old.version)>VERSION:
			_unsupported = true
		elif old.get("version")==VERSION and old.get("name") is String:
			_name = str(old.name).strip_edges().left(int(Variations.rule("name.longest")))
	Variations.save_part("burrowmate-name-tag",func() -> Variant:
		return old if _unsupported else {"version":VERSION,"name":_name})
	Variations.event.connect(func(event_name: String, _payload: Dictionary) -> void:
		if event_name == "world.ready":
			_build())

func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tag = _button("")
	_tag.pressed.connect(_open)
	_frame.add_child(_tag)
	_shade = ColorRect.new()
	_shade.color = Color(0.05,0.04,0.09,0.72)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_frame.add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window = PanelContainer.new()
	_shade.add_child(_window)
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_column = VBoxContainer.new()
	_window.add_child(_column)
	_ask = Label.new()
	_ask.text = str(Variations.rule("name.ask"))
	_ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ask.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ask.add_theme_color_override("font_color",Color("f0ecfa"))
	_column.add_child(_ask)
	_box = LineEdit.new()
	_box.max_length = int(Variations.rule("name.longest"))
	_box.placeholder_text = str(Variations.rule("name.example"))
	_box.select_all_on_focus = true
	_box.text_submitted.connect(func(_text: String) -> void: _choose())
	_column.add_child(_box)
	var row := HBoxContainer.new()
	_column.add_child(row)
	_done = _button("Keep name")
	_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_done.pressed.connect(_choose)
	row.add_child(_done)
	_cancel = _button("Cancel")
	_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cancel.pressed.connect(_close)
	row.add_child(_cancel)
	_shade.hide()
	_frame.resized.connect(_layout)
	_layout()
	_tag_text()
	if _unsupported:
		Variations.emit_event("den.save.blocked")
	if _name!="":
		Variations.emit_event("pet.name.present",{"name":_name})

func _layout() -> void:
	var s := _frame.size
	if s.x<=0 or s.y<=0:
		return
	var u := minf(s.x,s.y)/720.0
	var physical:=get_window().size
	var touch:=44.0*maxf(s.x/maxf(1,physical.x),s.y/maxf(1,physical.y))
	_tag.position = Vector2(s.x*0.55,8*u)
	_tag.size = Vector2(s.x*0.43-12*u,maxf(54*u,touch))
	_tag.add_theme_font_size_override("font_size",roundi(26*u))
	var back := StyleBoxFlat.new()
	back.bg_color = Color("2a2150")
	back.set_corner_radius_all(roundi(18*u))
	back.set_border_width_all(maxi(1,roundi(2*u)))
	back.border_color = Color("7b4fe0")
	back.set_content_margin_all(20*u)
	_window.add_theme_stylebox_override("panel",back)
	_column.add_theme_constant_override("separation",roundi(14*u))
	_ask.add_theme_font_size_override("font_size",roundi(28*u))
	_box.add_theme_font_size_override("font_size",roundi(30*u))
	_box.add_theme_color_override("font_color",Color("f0ecfa"))
	_box.add_theme_color_override("font_placeholder_color",Color("a99fd0"))
	var field := StyleBoxFlat.new()
	field.bg_color = Color("17141f")
	field.set_corner_radius_all(roundi(8*u))
	field.set_border_width_all(maxi(1,roundi(2*u)))
	field.border_color=Color("7b4fe0")
	field.set_content_margin_all(10*u)
	_box.add_theme_stylebox_override("normal",field)
	_box.add_theme_stylebox_override("focus",field)
	_box.custom_minimum_size = Vector2(0,maxf(58*u,touch))
	for b in [_done,_cancel]:
		b.custom_minimum_size = Vector2(0,maxf(52*u,touch))
		b.add_theme_font_size_override("font_size",roundi(25*u))
	var w := minf(s.x-50*u,650*u)
	_window.custom_minimum_size = Vector2(w,0)
	_ask.custom_minimum_size.x = w-40*u
	_window.size = Vector2(w,0)
	_fit_window.call_deferred()

func _fit_window() -> void:
	if not is_instance_valid(_window):
		return
	var s := _frame.size
	_window.size = Vector2(_window.custom_minimum_size.x,_window.get_combined_minimum_size().y)
	_window.position = (s-_window.size)/2

func _tag_text() -> void:
	_tag.text = "Name it" if _name=="" else "Name: "+_name
	_tag.tooltip_text = str(Variations.rule("name.unnamed")) if _name=="" else _name

func _open() -> void:
	if _shade.visible:
		return
	Variations.emit_event("den.modal",{"owner":OWNER,"open":true})
	_box.text = _name
	_shade.show()
	_layout()
	_box.grab_focus()
	_box.select_all()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_shade) or not _shade.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(_shade) and _shade.visible:
		_close()

func _close() -> void:
	_shade.hide()
	_box.release_focus()
	_tag.release_focus()
	Variations.emit_event("den.modal",{"owner":OWNER,"open":false})

func _choose() -> void:
	var chosen := _box.text.strip_edges().left(int(Variations.rule("name.longest")))
	if chosen != "" and chosen != _name:
		_name = chosen
		_tag_text()
		Variations.emit_event("pet.named",{"name":chosen})
		Variations.emit_event("den.checkpoint",{"label":"Burrowmate • Name tag"})
	_close()

func _button(words: String) -> Button:
	var button := Button.new()
	button.text = words
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_color_override("font_color",Color("f0ecfa"))
	button.add_theme_color_override("font_hover_color",Color("f0ecfa"))
	button.add_theme_color_override("font_pressed_color",Color("f0ecfa"))
	button.add_theme_color_override("font_focus_color",Color("f0ecfa"))
	for state in ["normal","hover","pressed","focus"]:
		var look := StyleBoxFlat.new()
		look.bg_color = Color("4a3c96") if state != "pressed" else Color("3a2f6e")
		look.set_corner_radius_all(12)
		if state=="focus":
			look.set_border_width_all(2)
			look.border_color = Color("2ee6c5")
		button.add_theme_stylebox_override(state,look)
	return button
