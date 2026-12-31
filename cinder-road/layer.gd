extends Node
## Data in rules is the extension seam; the pixel screen remains sealed.
const Game = preload("res://layers/cinder-road/game.gd")
const Campaign = preload("res://layers/cinder-road/campaign.gd")
var _game: Node2D
var _view: TextureRect
var _buttons: Control
var _controls := {}
var _portrait := false
var _panel := Rect2()
var _layout_mode := ""
var _ux := 1.0

func _ready() -> void:
	Variations.set_rule("screen.size", Vector2i(320,180))
	Variations.set_rule("palette", ["17141f","3a2a7a","f6b93b","ffe08a"])
	Variations.set_rule("map.rows", Campaign.AREAS.trailhead.rows)
	Variations.set_rule("campaign.enabled", true)
	Variations.set_rule("campaign.areas", Campaign.AREAS)
	Variations.set_rule("campaign.puzzles", Campaign.PUZZLES)
	Variations.set_rule("campaign.objectives", Campaign.OBJECTIVES)
	Variations.set_rule("hero.hp",30)
	Variations.set_rule("hero.spirit",8)
	Variations.set_rule("hero.attack",6)
	Variations.set_rule("encounters.grass",["mossling","duskbat"])
	# Grass is optional, not required for campaign progression.
	Variations.set_rule("encounters.chance",0.09)
	Variations.set_rule("encounters.boss","wyrm")
	for pair in [
		["mossling",{"name":"Mossling","hp":12,"attack":3,"xp":4,"shape":"blob"}],
		["duskbat",{"name":"Dusk Bat","hp":9,"attack":4,"xp":5,"shape":"bat"}],
		["boar",{"name":"Bristle Boar","hp":58,"attack":6,"xp":12,"shape":"boar","heavy":true,"tactic":"ward"}],
		["fox",{"name":"Thorn Fox","hp":48,"attack":6,"xp":13,"shape":"fox","weak":"spark","heavy":true,"tactic":"charge"}],
		["wisp",{"name":"Reed Wisp","hp":45,"attack":7,"xp":14,"shape":"blob","weak":"strike","tactic":"mirror","heavy":true}],
		["sentinel",{"name":"Ember Sentinel","hp":84,"attack":9,"xp":18,"shape":"stone","weak":"spark","heavy":true,"tactic":"ward"}],
		["hawk",{"name":"Ash Hawk","hp":55,"attack":8,"xp":12,"shape":"bat","heavy":true,"tactic":"charge"}],
		["wyrm",{"name":"Cinder Wyrm","hp":64,"attack":7,"xp":50,"shape":"wyrm"}],
		["campaign-wyrm",{"name":"Cinder Wyrm","hp":164,"attack":11,"xp":25,"shape":"wyrm","weak":"spark","heavy":true,"tactic":"wyrm"}],
		["clam",{"name":"Iron Clam","hp":68,"attack":7,"xp":12,"shape":"stone","tactic":"mirror","heavy":true,"weak":"strike"}],
		["echo",{"name":"Echo Guardian","hp":96,"attack":9,"xp":14,"shape":"stone","tactic":"ward","heavy":true}],
		["gale",{"name":"Gale Sprite","hp":75,"attack":8,"xp":13,"shape":"bat","tactic":"charge","heavy":true,"weak":"spark"}],
		["glass",{"name":"Glass Shade","hp":82,"attack":9,"xp":14,"shape":"fox","tactic":"mirror","heavy":true,"weak":"strike"}],
		["guardian",{"name":"Cinder Guardian","hp":100,"attack":10,"xp":16,"shape":"stone","tactic":"ward","heavy":true}],
	]:
		Variations.set_rule("enemy."+pair[0],pair[1])
	# Register while this layer owns its namespace. Stable snapshot means a
	# coalesced checkpoint cannot accidentally capture a later half-battle.
	Variations.save_part(Game.SAVE_PART, func() -> Variant: return _game.stable_save() if is_instance_valid(_game) else {})
	Variations.event.connect(func(name: String, _payload: Dictionary) -> void:
		if name=="start":
			_build())

func _build() -> void:
	var size: Vector2i = Variations.rule("screen.size")
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	_game = Game.new()
	viewport.add_child(_game)
	_view = TextureRect.new()
	_view.texture = viewport.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_view)
	_buttons = Control.new()
	_buttons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons.draw.connect(_draw_controls)
	var controls := CanvasLayer.new()
	add_child(controls)
	controls.add_child(_buttons)
	_game.overlay = _buttons
	_buttons.resized.connect(_layout)
	_layout()
	Variations.emit_event("world.ready",{"game":_game})

func _process(_dt:float) -> void:
	if not is_instance_valid(_game) or not is_instance_valid(_buttons):return
	if _layout_mode != _game._mode:_layout()
	if _portrait:_buttons.queue_redraw()

func _layout() -> void:
	var size := _buttons.size
	if size.x<=0 or size.y<=0:return
	_controls.clear()
	_layout_mode=_game._mode
	_portrait=size.x/size.y<1.15 and size.y>520
	if _portrait:
		# Runtime root stretches a 1280-wide logical canvas to the phone.
		# Express portrait panel metrics in a 390-wide reference surface.
		_ux=maxf(1.0,size.x/390.0)
		var wanted := Vector2(320,180)*minf(size.x/320.0,(size.y*0.42)/180.0)
		var y:=58.0*_ux
		_view.position=Vector2((size.x-wanted.x)*0.5,y)
		_view.size=wanted
		_panel=Rect2(8*_ux,y+wanted.y+8*_ux,size.x-16*_ux,maxf(1,size.y-y-wanted.y-16*_ux))
		var mode:String=_game._mode
		var rows: int = 3 if mode=="battle" else (_game._pause_labels().size() if mode=="paused" else 2)
		var h:=clampf((size.y-_panel.position.y-110*_ux)/float(rows),56*_ux,70*_ux)
		var top:=size.y-float(rows)*h-8*_ux
		var w:=(size.x-24.0*_ux)/2
		if mode=="battle":
			for i in 5:
				_controls["cmd%d"%i]=Rect2(8*_ux+(i%2)*(w+8*_ux),top+floori(i/2.0)*h,w,h-6*_ux)
			_controls["pause"]=Rect2(16*_ux+w,top+2*h,w,h-6*_ux)
		elif mode in ["choice","paused"]:
			for i in rows:
				_controls["choice%d"%i]=Rect2(8*_ux,top+i*h,size.x-16*_ux,h-6*_ux)
		elif mode in ["talk","result"]:
			_controls["act"]=Rect2(8*_ux,top,w,h-6*_ux)
			_controls["pause"]=Rect2(16*_ux+w,top,w,h-6*_ux)
		else:
			var bw:=size.x/4.0
			for i in 4:
				_controls[["left","up","down","right"][i]]=Rect2(i*bw+4*_ux,top,bw-8*_ux,h-6*_ux)
			_controls["act"]=Rect2(8*_ux,top+h,w,h-6*_ux)
			_controls["pause"]=Rect2(16*_ux+w,top+h,w,h-6*_ux)
		_game.set_layout(Rect2(_view.position,wanted),_controls,true)
	else:
		var strip:=minf(size.y*0.19,140.0)
		var area:=Vector2(size.x,maxf(1,size.y-strip))
		var wanted:=Vector2(320,180)*minf(area.x/320.0,area.y/180.0)
		var y:=maxf(0,(area.y-wanted.y)*0.5)
		_view.position=Vector2((size.x-wanted.x)*0.5,y)
		_view.size=wanted
		var w:=minf(size.x/6.0,180.0)
		var left:=(size.x-w*6)*0.5
		for i in 6:
			_controls[["left","up","down","right","act","pause"][i]]=Rect2(left+i*w+5,size.y-strip+5,w-10,strip-10)
		_game.set_layout(Rect2(_view.position,wanted),_controls,false)
	_buttons.queue_redraw()

func _draw_controls() -> void:
	var labels := {"left":"←","up":"↑","down":"↓","right":"→","act":"A / OK","pause":"Pause"}
	var font := ThemeDB.fallback_font
	if _portrait:
		var size:=_buttons.size
		_buttons.draw_rect(Rect2(0,0,size.x,56*_ux),Color("17141f"))
		_buttons.draw_string(font,Vector2(8,19)*_ux,"LV%d  HP %d/%d  SP %d/%d"%[_game._level,_game._hp,_game._hp_max,_game._spirit,_game._spirit_max],HORIZONTAL_ALIGNMENT_LEFT,size.x-16*_ux,roundi(17*_ux),Color("ffe08a"))
		_buttons.draw_string(font,Vector2(8,41)*_ux,"%s  ·  XP %d/%d  ·  %d coins"%[_game._areas[_game._area].name,_game._xp,_game._level*10,_game._coins],HORIZONTAL_ALIGNMENT_LEFT,size.x-16*_ux,roundi(14*_ux),Color("f6b93b"))
		_buttons.draw_rect(_panel,Color("17141f"))
		var mode:String=_game._mode
		var words: String
		var heading: String
		match mode:
			"battle":heading=_game._tell();words=_game._text+"\nTap a command twice to act."
			"result":heading="Result";words=_game._text
			"paused":heading="Paused · "+_game._areas[_game._area].name;words=_game._goal()+"\n"+_game._notice
			"choice":heading="Choose";words=_game._text
			"talk":heading="Conversation";words=_game._text
			_:heading=_game._goal();words=_game._label_at(_game._at+_game._face)+"\n"+_game._notice
		var fs:=roundi(17*_ux)
		var p:=_panel.position+Vector2(4,18)*_ux
		_buttons.draw_multiline_string(font,p,heading,HORIZONTAL_ALIGNMENT_LEFT,_panel.size.x-8*_ux,fs,3,Color("f6b93b"))
		var lines:=font.get_multiline_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,_panel.size.x-8*_ux,fs,3)
		p.y+=maxf(24*_ux,lines.y)+6*_ux
		_buttons.draw_multiline_string(font,p,words,HORIZONTAL_ALIGNMENT_LEFT,_panel.size.x-8*_ux,fs,7,Color("ffe08a"))
	for id in _controls:
		var rect:Rect2=_controls[id]
		var title:String=labels.get(id,"")
		var selected:=false
		var available:=true
		if str(id).begins_with("cmd"):
			var index:=int(str(id).substr(3))
			title=_game._command_labels()[index]
			selected=_game._cursor==index
			available=_game._available(index)
			if index==2 and _game._hp==_game._hp_max:title="Mend · full HP"
		elif str(id).begins_with("choice"):
			var index:=int(str(id).substr(6))
			var options: Array = _game._pause_labels() if _game._mode=="paused" else _game._choice_labels()
			title=options[index];selected=_game._cursor==index
		_buttons.draw_rect(rect,Color("593b86") if selected else Color("17141fee"))
		_buttons.draw_rect(rect.grow(-1),Color("ffe08a") if selected else Color("f6b93b"),false,2)
		var font_size:=int(clampf(rect.size.y*0.34,16*_ux,28*_ux)) if _portrait else int(clampf(rect.size.y*0.34,24,42))
		if str(id).begins_with("cmd") or str(id).begins_with("choice"):font_size=roundi(16*_ux)
		var baseline:=rect.position.y+(rect.size.y+font.get_ascent(font_size)-font.get_descent(font_size))*0.5
		_buttons.draw_string(font,Vector2(rect.position.x,baseline),title,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,font_size,Color("fff3c5") if available else Color("aa9275"))

func _input(event: InputEvent) -> void:
	if _game != null:
		_game.handle_input(event)
