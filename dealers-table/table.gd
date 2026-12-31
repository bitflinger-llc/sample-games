extends Control
## The short score-only game and an offline puzzle journey share the cards,
## palette, input and layout. No purchases, prizes, real money or bankroll.
const Book := preload("puzzle_book.gd")
const RANKS := ["A","2","3","4","5","6","7","8","9","10","J","Q","K"]
const SUITS := ["♥","♦","♠","♣"]
const SUIT_TEXT := ["heart","diamond","spade","club"]
var chips := 0
var _pack: Array[int] = []
var _yours: Array[int] = []
var _dealers: Array[int] = []
var _stake := 0
var _hand := 0
var _settled := false
var _over := false
var _note := ""
var _tint := {}
# The table's own jewel colours, from the look every Bitflinger demo shares.
const EDGE := Color("7b4fe0")
const GOLD := Color("f9d280")
const SOFT := Color("cdc3ee")
var _rng := RandomNumberGenerator.new()
var _touches := {}
var _keys := {}
var _buttons: Array[Dictionary] = []
var _mode := "quick"
var _next_puzzle := 0
var _puzzle_index := 0
var _puzzle: Dictionary = {}
var _selected: Array[int] = []
var _matched: Array[int] = []
var _revealed: Array[int] = []
var _mismatch := false
var _solved := false
var _feedback := ""
var _hint := false
var _save_supported := true
var _future_raw: Dictionary = {}
var _save_status := ""
var _save_for := 0.0
var _best := -1000000
var _has_best := false
var _title := "Dealer's Table"
var _cursor := 0
var _resume := 0
var _mastery: Array[int] = []
var _missed: Array[int] = []
var _turns := 0
var _memory_turns: Dictionary = {}
var _result_at := -1000
var _advance_at := -1000
var _chapter_list := false
var _mode_confirm := false
const RESULT_DELAY := 700
const ADVANCE_DELAY := 700

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_to_group("dealer_table")
	for key in Variations.rule("colours"):
		_tint[key]=Color(str(Variations.rule("colours")[key]))
	_rng.randomize()
	_title=str(Variations.rule("table.title","Dealer's Table"))
	_restore()
	Variations.save_part("dealer-table",func():return _saved_state())
	Variations.saved.connect(func(_label:String):
		_save_status="Checkpoint saved"
		_save_for=2.8)
	_begin()

func _target() -> int:
	return int(Variations.rule("target",21))

func _saved_state() -> Dictionary:
	if not _save_supported and not _future_raw.is_empty():
		return _future_raw.duplicate(true)
	return {"schema":2, "next_puzzle":_next_puzzle, "resume":_resume, "mastery":_mastery, "missed":_missed, "memory_turns":_memory_turns, "best":_best, "has_best":_has_best}

func _restore() -> void:
	var raw: Variant=Variations.loaded("dealer-table",{})
	if not raw is Dictionary or raw.is_empty():return
	if raw.get("schema") not in [1,2]:
		_save_supported=false
		_future_raw=raw.duplicate(true)
		_save_status="Newer save preserved; session only"
		_save_for=99999.0
		return
	if raw.get("next_puzzle") is int or raw.get("next_puzzle") is float:
		_next_puzzle=clampi(int(raw.next_puzzle),0,Book.TOTAL)
	_resume=clampi(int(raw.get("resume",_next_puzzle)),0,_next_puzzle)
	if raw.get("schema")==2:
		for val in raw.get("mastery",[]):
			if val is int or val is float:
				if int(val)>=0 and int(val)<_next_puzzle and not _mastery.has(int(val)):_mastery.append(int(val))
		for val in raw.get("missed",[]):
			if val is int or val is float:
				if int(val)>=0 and int(val)<Book.TOTAL and not _missed.has(int(val)):_missed.append(int(val))
	if raw.get("memory_turns") is Dictionary:
		for key in raw.memory_turns:
			var value: Variant=raw.memory_turns[key]
			if str(key).is_valid_int() and (value is int or value is float):
				_memory_turns[str(key)]=clampi(int(value),0,100000)
	if raw.get("best") is int or raw.get("best") is float:
		_best=clampi(int(raw.best),-1000000,1000000)
		_has_best=bool(raw.get("has_best",false))

func _checkpoint(text: String) -> void:
	if not _save_supported:
		_save_status="Newer save preserved; session only"
		_save_for=99999.0
	elif Variations.save_slot()==0:
		_save_status="Session only — no save slot"
		_save_for=4.0
	elif not Variations.checkpoint(text):
		_save_status="Could not save checkpoint"
		_save_for=4.0

func _begin() -> void:
	chips=int(Variations.rule("chips.start",100))
	_hand=0
	_over=false
	_pack.clear()
	_deal()

func _take() -> int:
	if _pack.is_empty():
		for card in Variations.slot("deck").build.call():
			if int(card)>=0 and int(card)<52:_pack.append(int(card))
		if _pack.is_empty():
			for card in 52:_pack.append(card)
		for i in range(_pack.size()-1,0,-1):
			var j:=_rng.randi_range(0,i)
			var keep:=_pack[i]
			_pack[i]=_pack[j]
			_pack[j]=keep
	return _pack.pop_back()

func _deal() -> void:
	_hand+=1
	_stake=int(Variations.rule("stake",10))
	_yours=[_take(),_take()]
	_dealers=[_take(),_take()]
	_settled=false
	_note=""
	_mode_confirm=false
	if _total(_yours)==_target():_settle()

func _total(cards: Array[int]) -> int:
	return Book.total(Book.ranks(cards),_target())

func _settle() -> void:
	var target:=_target()
	var mine:=_total(_yours)
	var natural:=mine==target and _yours.size()==2
	if mine<=target and not natural:
		# A custom child may provide a very low-ranked deck. Every card is
		# positive: this loop therefore terminates for finite standing rules.
		while _total(_dealers)<int(Variations.rule("dealer.stands",17)):_dealers.append(_take())
	var theirs:=_total(_dealers)
	var result:="tie"
	if mine>target:
		result="lost"
		_note="Over %d · −%d points"%[target,_stake]
	elif natural and theirs!=target:
		result="won"
		_stake=_stake*3/2
		_note="Exact target in two cards · +%d points"%_stake
	elif theirs>target or mine>theirs:
		result="won"
		_note="You win the hand · +%d points"%_stake
	elif mine<theirs:
		result="lost"
		_note="Dealer has %d · −%d points"%[theirs,_stake]
	else:
		_note="A tie · score unchanged"
	chips+=_stake if result=="won" else (-_stake if result=="lost" else 0)
	_settled=true
	_result_at=Time.get_ticks_msec()
	Variations.emit_event("hand.settled",{"result":result,"chips":chips})
	if _hand>=int(Variations.rule("hands",8)):
		_over=true
		_best=maxi(_best,chips)
		_has_best=true
		_checkpoint_quick()
		Variations.emit_event("sitting.ended",{"chips":chips})

func _checkpoint_quick() -> void:
	_checkpoint("Quick game: %d points"%chips)

func _play(move: String) -> void:
	if _settled:return
	_mode_confirm=false
	if move=="double" and _yours.size()==2:
		_stake*=2
		_yours.append(_take())
		_settle()
	elif move=="hit":
		_yours.append(_take())
		if _total(_yours)>=_target():_settle()
	elif move=="stand":_settle()

func _start_journey(index: int) -> void:
	_mode="journey"
	_chapter_list=false
	_cursor=0
	_turns=0
	_puzzle_index=clampi(index,0,Book.TOTAL)
	_puzzle={}
	_selected.clear()
	_matched.clear()
	_revealed.clear()
	_mismatch=false
	_solved=false
	_feedback=""
	_hint=false
	_mode_confirm=false
	if _puzzle_index<Book.TOTAL:
		_puzzle=Book.puzzle(_puzzle_index,_target(),clampi(int(Variations.rule("deck.ranks",13)),1,13))
	_resume=_puzzle_index
	if _puzzle_index==_next_puzzle:_turns=int(_memory_turns.get(str(_puzzle_index),0))

func _open_journey() -> void:
	if _mode=="quick" and not _over and not _mode_confirm:
		_mode_confirm=true
		_note="Leave this quick sitting? Press Journey again."
		return
	_start_journey(_resume)

func _open_quick() -> void:
	_checkpoint("Journey position")
	_mode="quick"
	_begin()

func _win_puzzle() -> void:
	if _solved:return
	_solved=true
	_result_at=Time.get_ticks_msec()
	_feedback="Puzzle solved again!"
	if _puzzle_index==_next_puzzle:
		_next_puzzle=mini(Book.TOTAL,_next_puzzle+1)
		_resume=_next_puzzle
		if not _missed.has(_puzzle_index) and (_puzzle.kind!="memory" or _turns<=int(_puzzle.budget)):
			_mastery.append(_puzzle_index)
			_feedback="Mastery star! Puzzle solved."
		else:_feedback="Puzzle solved! Onward."
		_checkpoint("Journey: %d/%d solved"%[_next_puzzle,Book.TOTAL])
	else:
		_resume=mini(_next_puzzle,_puzzle_index+1)
		_checkpoint("Journey replay position")

func _miss() -> void:
	if _puzzle_index==_next_puzzle and not _missed.has(_puzzle_index):
		_missed.append(_puzzle_index)
		_checkpoint("Puzzle attempt")

func _ready_for_next() -> bool:
	return Time.get_ticks_msec()-_result_at>=RESULT_DELAY

func _answer(value: int) -> void:
	if _solved:return
	if value==int(_puzzle.answer):_win_puzzle()
	else:
		_miss()
		_feedback="Not quite. Mastery lost; try another answer."

func _sum_value() -> int:
	var val:=0
	for i in _selected:val+=Book.rank(_puzzle.cards[i])
	return val

func _choose_card(index: int) -> void:
	if _solved or index<0 or index>=_puzzle.cards.size():return
	if _puzzle.kind=="sum":
		if _selected.has(index):_selected.erase(index)
		elif _selected.size()<int(_puzzle.pick):_selected.append(index)
		else:
			_feedback="Deselect a card before choosing another."
			return
		_feedback=""
	elif _puzzle.kind=="memory":
		if _mismatch:
			_feedback="Tap Hide pair to turn the two cards back."
			return
		if _matched.has(index) or _revealed.has(index):return
		_revealed.append(index)
		if _revealed.size()==2:
			_turns+=1
			if _puzzle_index==_next_puzzle:
				_memory_turns[str(_puzzle_index)]=_turns
				_checkpoint("Memory attempts")
			if _turns>int(_puzzle.budget):_miss()
			if Book.rank(_puzzle.cards[_revealed[0]])==Book.rank(_puzzle.cards[_revealed[1]]):
				_matched.append_array(_revealed)
				_revealed.clear()
				_feedback="A matching rank!"
				if _matched.size()==_puzzle.cards.size():_win_puzzle()
			else:
				_mismatch=true
				_feedback="Different ranks. Remember them, then hide the pair."

func _check_sum() -> void:
	if _selected.size()!=int(_puzzle.pick):
		_feedback="Choose exactly %d cards."%int(_puzzle.pick)
	elif _sum_value()==int(_puzzle.goal):
		if not Book.suits_fit(_puzzle,_selected):
			_miss()
			_feedback="Exact sum, but suit condition missed. No mastery."
		else:_win_puzzle()
	else:
		_miss()
		_feedback="That adds to %d. Mastery lost; try again."%_sum_value()

func _act(action: String) -> void:
	match action:
		"journey": _open_journey()
		"quick": _open_quick()
		"hit","stand","double": _play(action)
		"next_hand":
			if _settled and _ready_for_next():
				if _over:_begin()
				else:_deal()
				_advance_at=Time.get_ticks_msec()
		"hint":
			_hint=not _hint
			if _hint:_miss()
		"reset":
			if not _solved:
				if _turns>0:_miss()
				_start_journey(_puzzle_index)
		"next_puzzle":
			if _solved and _ready_for_next():
				_start_journey(_puzzle_index+1)
				_advance_at=Time.get_ticks_msec()
				_checkpoint("Journey position")
		"replay_book":
			_start_journey(0)
			_checkpoint("Journey replay")
		"chapters": _chapter_list=not _chapter_list
		"continue_journey":
			_start_journey(_next_puzzle)
			_checkpoint("Journey position")
		"select_card": _choose_card(_cursor)
		"submit": _check_sum()
		"hide":
			if _mismatch:
				_revealed.clear()
				_mismatch=false
				_feedback=""
		_:
			if action.begins_with("chapter:"):
				var chapter:=int(action.get_slice(":",1))
				if chapter*Book.COUNT>_next_puzzle:return
				_start_journey(_next_puzzle if chapter==_next_puzzle/Book.COUNT else chapter*Book.COUNT)
				_checkpoint("Journey position")
			elif action.begins_with("answer:"):_answer(int(action.get_slice(":",1)))
			elif action.begins_with("card:"):_choose_card(int(action.get_slice(":",1)))

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()
		_keys.clear()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			_touches.erase(event.index)
			return
		if _touches.has(event.index):return
		_touches[event.index]=true
		if Time.get_ticks_msec()-_advance_at<ADVANCE_DELAY:return
		var at: Vector2=event.position/_u()
		for button in _buttons:
			if button.enabled and button.rect.has_point(at):
				_act(button.id)
				return
	elif event is InputEventKey:
		var key: int=event.keycode if event.keycode!=0 else event.physical_keycode
		if not event.pressed:
			_keys.erase(key)
			return
		if event.echo or _keys.has(key):return
		_keys[key]=true
		if Time.get_ticks_msec()-_advance_at<ADVANCE_DELAY:return
		if key==KEY_J:
			if _mode=="quick":_open_journey()
			else:_open_quick()
		elif _mode=="quick":
			if _settled:
				if key in [KEY_SPACE,KEY_ENTER]:_act("next_hand")
			else:
				match key:
					KEY_H:_play("hit")
					KEY_S:_play("stand")
					KEY_D:_play("double")
		else:
			if key==KEY_L:
				_chapter_list=not _chapter_list
				return
			if _chapter_list:
				if key==KEY_ESCAPE:_chapter_list=false
				elif key in [KEY_SPACE,KEY_ENTER]:_act("continue_journey")
				elif key>=KEY_1 and key<=KEY_8:_act("chapter:%d"%(key-KEY_1))
				return
			if key in [KEY_SPACE,KEY_ENTER]:
				if _solved:_act("next_puzzle")
				elif _mismatch:_act("hide")
				elif _puzzle.get("kind")=="sum":_check_sum()
			elif key==KEY_I:_act("hint")
			elif key==KEY_R:_act("reset")
			elif not _solved and _puzzle.get("kind") in ["sum","memory"] and key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_C]:
				if key==KEY_C:_choose_card(_cursor)
				else:
					var step:=1 if key in [KEY_RIGHT,KEY_DOWN] else -1
					_cursor=posmod(_cursor+step,_puzzle.cards.size())
			elif key>=KEY_1 and key<=KEY_9 and not _solved:
				var n: int=key-KEY_1
				if _puzzle.get("kind") in ["total","pattern"] and n<_puzzle.choices.size():_answer(_puzzle.choices[n])
				elif _puzzle.get("kind") in ["sum","memory"] and n<_puzzle.cards.size():_choose_card(n)

func _process(delta: float) -> void:
	_save_for=maxf(0.0,_save_for-delta)
	queue_redraw()

# Coordinates are independent of the engine's logical viewport width.
func _u() -> float:
	return maxf(0.1,minf(size.x/390.0,size.y/390.0))

func _screen() -> Vector2:
	return size/_u()

func _label(at: Vector2, txt: String, px: int, tint: Color, width: float=-1.0, center := false) -> void:
	# Render glyphs at the actual logical framebuffer density, rather than
	# scaling low-resolution text under the art transform.
	var u:=_u()
	draw_set_transform(Vector2.ZERO)
	draw_string(ThemeDB.fallback_font,at*u,txt,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,(width+1)*u if width>=0 else -1,maxi(1,roundi(px*u)),tint)
	draw_set_transform(Vector2.ZERO,0.0,Vector2(u,u))

func _wrap_lines(txt: String, px: int, width: float) -> Array[String]:
	var lines: Array[String]=[]
	var line:=""
	# Match exactly the actual pixel font and available draw width; allow
	# glyph-overhang/raster rounding at narrow and fractional display scales.
	var u:=_u()
	var font_px:=maxi(1,roundi(px*u))
	var limit:=maxf(8,width*u-12)
	for word in txt.split(" ",false):
		var test:=line+" "+word if not line.is_empty() else word
		if not line.is_empty() and ThemeDB.fallback_font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,font_px).x>limit:
			lines.append(line)
			line=word
		else:line=test
	if not line.is_empty():lines.append(line)
	return lines

func _wrap(at: Vector2, txt: String, px: int, tint: Color, width: float, center:=false) -> void:
	var y:=at.y
	for line in _wrap_lines(txt,px,width):
		_label(Vector2(at.x,y),line,px,tint,width,center)
		y+=px+3

func _btn(rect: Rect2, id: String, text: String, enabled := true) -> void:
	var ink: Color=_tint.ink
	var box:=StyleBoxFlat.new()
	box.bg_color=_tint.button if enabled else _tint.button.darkened(0.5)
	box.set_corner_radius_all(9)
	box.set_border_width_all(1)
	box.border_color=Color(ink,0.16 if enabled else 0.08)
	draw_style_box(box,rect)
	_label(rect.position+Vector2(3,rect.size.y*0.5+5),text,14,ink if enabled else ink.darkened(0.45),rect.size.x-6,true)
	_buttons.append({"rect":rect,"id":id,"enabled":enabled})

func _card_rects(count: int, area: Rect2, max_width: float=100.0, max_columns: int=8) -> Array[Rect2]:
	var rects: Array[Rect2]=[]
	if count<=0:return rects
	var across:=mini(count,max_columns)
	if count>across:across=ceili(float(count)/ceili(float(count)/across))
	var rows:=ceili(float(count)/across)
	var gap:=5.0
	var width:=minf(max_width,minf((area.size.x-(across-1)*gap)/across,(area.size.y-(rows-1)*gap)/(rows*1.38)))
	width=maxf(8,width)
	var height:=width*1.38
	for i in count:
		var row:=i/across
		var col:=i%across
		var row_count:=mini(across,count-row*across)
		var left:=area.position.x+(area.size.x-row_count*width-(row_count-1)*gap)*0.5
		var top:=area.position.y+(area.size.y-rows*height-(rows-1)*gap)*0.5+row*(height+gap)
		rects.append(Rect2(left+col*(width+gap),top,width,height))
	return rects

func _card(rect: Rect2, code: int, covered:=false, marked:=false, complete:=false) -> void:
	var line:=EDGE
	draw_rect(Rect2(rect.position+Vector2(2,3),rect.size),Color(0.0,0.0,0.0,0.33))
	var corner:=minf(4,rect.size.x*0.08)
	var q:=rect.position
	var h:=rect.size.y
	var w0:=rect.size.x
	var edge:=PackedVector2Array([q+Vector2(corner,0),q+Vector2(w0-corner,0),q+Vector2(w0,corner),q+Vector2(w0,h-corner),q+Vector2(w0-corner,h),q+Vector2(corner,h),q+Vector2(0,h-corner),q+Vector2(0,corner),q+Vector2(corner,0)])
	draw_colored_polygon(edge,Color("3a2f6e") if covered else _tint.card)
	draw_polyline(edge,GOLD if marked else (Color("2ee6c5") if complete else line),3 if marked else 1.2,true)
	var w:=rect.size.x
	if covered:
		var inset:=rect.grow(-maxf(3.0,w*0.12))
		draw_rect(inset,Color("9a7cf0"),false,1)
		draw_line(inset.position,inset.end,Color("7b4fe0"),1.5)
		draw_line(Vector2(inset.end.x,inset.position.y),Vector2(inset.position.x,inset.end.y),Color("7b4fe0"),1.5)
		return
	if code<0:
		_label(rect.position+Vector2(0,rect.size.y*0.60),"?",maxi(12, int(w*0.5)),_tint.black,w,true)
		return
	var suit:=code/13
	var rank_text: String=RANKS[code%13]
	var col: Color=_tint.red if suit<2 else _tint.black
	var px:=clampi(int(w*0.34),12,26)
	_label(rect.position+Vector2(4,px+3),rank_text,px,col,w-8,false)
	_label(rect.position+Vector2(0,rect.size.y*0.72),SUITS[suit],clampi(int(w*0.49),14,38),col,w,true)
	if w>=52:
		_label(rect.position+Vector2(w-29,rect.size.y-7),rank_text,12,col,25,true)
	if complete:
		_label(rect.position+Vector2(w-17,15),"✓",13,Color("0b6b50"))

func _table_back(s: Vector2) -> void:
	# The shared night sky stays visible behind every Bitflinger demo. The felt
	# colour only quiets it a little, so the words stay easy to read.
	draw_rect(Rect2(Vector2.ZERO,s),Color(_tint.felt,0.42))
	var inset:=Rect2(Vector2(7,7),s-Vector2(14,14))
	draw_rect(inset,Color(EDGE,0.45),false,1.0)
	var mid:=s*Vector2(0.5,0.50)
	var ring:=minf(s.x,s.y)*0.32
	var subtle: Color=Color(EDGE,0.38)
	draw_arc(mid,ring,0,TAU,64,subtle,1.0,true)
	draw_arc(mid,ring+9,0,TAU,64,Color(EDGE,0.20),1.0,true)
	# Four embossed leaf/compass motifs on the felt, not gameplay targets.
	for a in [0.0,PI/2.0,PI,PI*1.5]:
		var dir:=Vector2.from_angle(a)
		var normal:=Vector2(-dir.y,dir.x)
		var at:=mid+dir*(ring+14)
		draw_line(at-dir*4,at+dir*14,subtle,1.0,true)
		var leaf:=PackedVector2Array([at,at+dir*7+normal*6,at+dir*16,at+dir*7-normal*6,at])
		draw_polyline(leaf,subtle,1.2,true)
	for x in [18.0,s.x-18.0]:
		for y in [s.y-18.0]:
			draw_circle(Vector2(x,y),3,Color(GOLD,0.7))

func _header(s: Vector2) -> void:
	var ink: Color=_tint.ink
	var title:=_title
	_label(Vector2(14,26),title,17,GOLD,s.x-144)
	_btn(Rect2(s.x-124,10,110,36),"journey" if _mode=="quick" else "quick","Journey [J]" if _mode=="quick" else "Quick game [J]")
	if _mode=="quick":
		_label(Vector2(14,48),"Practice only · no money",13,ink)
		_label(Vector2(14,68),"Hand %d/%d · %d points · hand value %d"%[_hand,int(Variations.rule("hands",8)),chips,_stake],14,ink,s.x-28)
		_label(Vector2(14,87),"Dealer draws to %d · A = 1 or 11"%int(Variations.rule("dealer.stands",17)),13,SOFT,s.x-28)
	else:
		_label(Vector2(14,49),"%d/%d solved · %d mastery stars"%[_next_puzzle,Book.TOTAL,_mastery.size()],15,ink,s.x-28)
		if _puzzle_index<Book.TOTAL:
			var chapter:=_puzzle_index/Book.COUNT
			_label(Vector2(14,71),"%s · %d/%d"%[Book.CHAPTERS[chapter],_puzzle_index%Book.COUNT+1,Book.COUNT],15,GOLD,s.x-28)

func _quick_draw(s: Vector2) -> void:
	var ink: Color=_tint.ink
	var narrow:=s.x<560
	var bottom:=s.y-(96 if _settled else 50)
	var dealer_top:=110.0
	var center:=(dealer_top+bottom)*0.5
	var cards_h:=maxf(32,(bottom-dealer_top-60)/2)
	_label(Vector2(14,105),"Dealer"+(" · %d"%_total(_dealers) if _settled else ""),14,ink,s.x-28,true)
	var drect:=_card_rects(_dealers.size(),Rect2(16,dealer_top,s.x-32,cards_h),100,6 if narrow else 10)
	for i in _dealers.size():_card(drect[i],_dealers[i],not _settled and i>0)
	if _settled:
		_wrap(Vector2(12,center-12),_note if not _mode_confirm else "Leave this sitting? Press Journey again.",14,GOLD,s.x-24,true)
		if _over:
			_label(Vector2(12,center+14),"Sitting complete · %d points · Best %d"%[chips,_best],13,ink,s.x-24,true)
	else:
		_label(Vector2(14,center-7),"You: %d · target %d"%[_total(_yours),_target()],17,ink,s.x-28,true)
		if _mode_confirm:
			_label(Vector2(14,center+10),_note,13,GOLD,s.x-28,true)
	if _settled:_label(Vector2(14,center+32),"You: %d · target %d"%[_total(_yours),_target()],14,ink,s.x-28,true)
	var ytop:=center+38
	var yrect:=_card_rects(_yours.size(),Rect2(16,ytop,s.x-32,maxf(28,bottom-ytop-2)),100,6 if narrow else 10)
	for i in _yours.size():_card(yrect[i],_yours[i])
	if _settled:
		_btn(Rect2(s.x*0.5-105,s.y-88,210,38),"next_hand","Read result…" if not _ready_for_next() else ("Play again [Space]" if _over else "Next hand [Space]"),_ready_for_next())
	else:
		var width:=(s.x-42)/3.0
		for i in 3:
			_btn(Rect2(12+i*(width+9),s.y-46,width,38),["hit","stand","double"][i],["Hit [H]","Stand [S]","Double [D]"][i],i<2 or _yours.size()==2)

func _journey_draw(s: Vector2) -> void:
	var ink: Color=_tint.ink
	var narrow:=s.x<560
	_btn(Rect2(s.x-124,51,110,29),"chapters","Chapters [L]")
	if _chapter_list:
		for i in Book.CHAPTERS.size():
			var col:=i%2
			var row:=i/2
			var width:=(s.x-42)/2
			var enabled:=i*Book.COUNT<=_next_puzzle
			_btn(Rect2(14+col*(width+14),100+row*56,width,48),"chapter:%d"%i,"%d. %s"%[i+1,Book.CHAPTERS[i]],enabled)
		_btn(Rect2(s.x*0.5-125,326,250,40),"continue_journey","Continue at %d [Space]"%(_next_puzzle+1) if _next_puzzle<Book.TOTAL else "Journey complete [Space]")
		return
	if _puzzle_index>=Book.TOTAL:
		_label(Vector2(14,s.y*0.35),"Festival complete!",26,GOLD,s.x-28,true)
		_wrap(Vector2(18,s.y*0.43),"All %d puzzles explored. Choose a chapter or replay at your pace. No timer or wager."%Book.TOTAL,16,ink,s.x-36,true)
		_btn(Rect2(s.x*0.5-100,s.y*0.65,200,42),"replay_book","Replay journey")
		return
	_wrap(Vector2(14,96),_puzzle.prompt,16,ink,s.x-28,true)
	var kind: String=_puzzle.kind
	var top:=maxi(134,96+(_wrap_lines(_puzzle.prompt,16,s.x-28).size()-1)*19+16)
	var area:=Rect2(14,top,s.x-28,maxf(48,s.y-top-165))
	var interactive:=kind in ["sum","memory"]
	var cols:=4 if narrow and kind=="memory" else (6 if narrow else mini(16,int((s.x-24)/48)))
	var rects:=_card_rects(_puzzle.cards.size(),area,95,cols)
	for i in _puzzle.cards.size():
		var marked:=_selected.has(i)
		var complete:=_matched.has(i)
		var hidden:=kind=="memory" and not complete and not _revealed.has(i)
		_card(rects[i],_puzzle.cards[i],hidden,marked,complete)
		if interactive and not _solved and i==_cursor:draw_rect(rects[i].grow(2),Color("2ee6c5"),false,2.0)
		if interactive and not _solved:_buttons.append({"rect":rects[i],"id":"card:%d"%i,"enabled":true})
	var yy:=s.y-135
	if interactive and not _solved:
		_label(Vector2(12,yy-14),"Arrows + C to select",11,ink,s.x-24,true)
	if kind=="sum" and not _solved:
		_label(Vector2(12,yy),"Selected %d/%d · sum %d / %d"%[_selected.size(),int(_puzzle.pick),_sum_value(),int(_puzzle.goal)],14,ink,s.x-24,true)
	elif kind=="memory" and not _solved:
		_label(Vector2(12,yy),"Pairs %d/%d · turns %d/%d for star"%[_matched.size()/2,_puzzle.cards.size()/2,_turns,int(_puzzle.budget)],14,ink,s.x-24,true)
	_wrap(Vector2(12,yy+18),_feedback if not _feedback.is_empty() else (_puzzle.hint if _hint else ""),13,GOLD,s.x-24,true)
	if _hint and not _feedback.is_empty():
		_wrap(Vector2(12,yy+36),_puzzle.hint,12,SOFT,s.x-24,true)
	if _solved:
		_btn(Rect2(maxf(169,s.x*0.5-55),s.y-92,110,34),"next_puzzle","Read result…" if not _ready_for_next() else "Next [Space]",_ready_for_next())
	elif kind in ["total","pattern"]:
		var width:=(s.x-42)/4.0
		for i in _puzzle.choices.size():
			_btn(Rect2(12+i*(width+6),s.y-47,width,38),"answer:%d"%int(_puzzle.choices[i]),str(_puzzle.choices[i])+" ["+str(i+1)+"]")
	elif kind=="sum" or _mismatch:
		_btn(Rect2(s.x*0.5-100,s.y-47,200,38),"submit" if kind=="sum" else "hide","Check sum [Space]" if kind=="sum" else "Hide pair [Space]")
	if not _solved:
		_btn(Rect2(12,s.y-92,151,34),"hint","Hint · no star [I]")
		_btn(Rect2(s.x-103,s.y-92,91,34),"reset","Reset [R]")

func _draw() -> void:
	if _tint.is_empty():return
	_buttons.clear()
	draw_set_transform(Vector2.ZERO,0.0,Vector2(_u(),_u()))
	var s:=_screen()
	_table_back(s)
	_header(s)
	if _mode=="quick":_quick_draw(s)
	else:_journey_draw(s)
	if _save_for>0.0:
		_label(Vector2(12,s.y-1),_save_status,11,SOFT,s.x-24,true)
	draw_set_transform(Vector2.ZERO)
