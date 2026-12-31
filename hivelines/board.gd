extends Control
## A lightweight strategy-puzzle game: the colonies/swarms are data, not
## hundreds of nodes.  All simulation stays in the documented 1280x720 space.
const Tour = preload("res://layers/hivelines/missions.gd")
const BOARD := Vector2(1280,720)
const PART := "hivelines"
const SAVE_VERSION := 1
const MAX_SWARMS := 512
const THEMES := {
	"Meadow":["16384b","2c6570"],"Orchard":["261e3d","775245"],"River":["102c47","426b8b"],
	"Sunset":["382441","875c4e"],"Night garden":["171b39","514f87"],"Crown":["2d2545","88663b"]
}
const DIFFICULTIES := ["Relaxed","Normal","Challenge"]
const FRACTIONS := [0.25,0.5,0.75]

var default_nodes: Array
var _tour: Array
var _project_id := -1
var _pending_project := ""
var _result_unlock_msec := 0
var _badge_rects := []
var _badge_layout_size := Vector2.ZERO
var _pending_mission := -2
var _ui_focus := ""
var _delivery_sources := {}
var hives: Array[Dictionary] = []
var swarms: Array[Dictionary] = []
var _classic: Array
var _campaign_allowed := true
var _nodes: Array
var _links: Array
var _types: Array
var _goals: Array
var _mission := -1
var _goal_i := 0
var _held := 0.0
var _delivered := 0.0
var _elapsed := 0.0
var _think := 0.0
var _idle_cap := 0.0
var _sends := 0
var _mode := "menu"
var _prior := "playing"
var _result := ""
var _why := ""
var _earned := 0
var _difficulty := 1
var _amount := 1
var _group := false
var _picked: Array[int] = []
var _focus := 0
var _finger_index := -1
var _press_hit := -1
var _press_at := Vector2.ZERO
var _finger := Vector2.ZERO
var _dragging := false
var _press_button := ""
var _pulse := 0.0
var _notice := ""
var _notice_time := 0.0
var _save_notice := ""
var _save_blocked := false
var _snapshot: Variant
var _active: Variant = null
var _unlocked := 0
var _records := {}
var _classic_record := 0
var _buttons := {}
var _base := Vector2.ZERO
var _scale := 1.0
var _portrait := false
var _board_rect := Rect2()
var _tint := {}
var _theme := "Meadow"

func _ready() -> void:
	var colours: Dictionary = Variations.rule("colours")
	_tint = {0:Color(colours.nobody),1:Color(colours.you),2:Color(colours.rival),"back":Color(colours.back),"grid":Color(colours.grid)}
	_tour=Tour.all()
	_classic = Variations.rule("map.nodes").duplicate(true)
	if not _valid_nodes(_classic):
		_classic = default_nodes.duplicate(true)
		_message("Invalid custom map. Using the classic garden.")
	_campaign_allowed = bool(Variations.rule("campaign.enabled",true)) and _classic == default_nodes
	_load_progress()
	Variations.saved.connect(_saved)
	resized.connect(queue_redraw)
	set_process(true)

func _valid_number(v: Variant, lo: float, hi: float) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) >= lo and float(v) <= hi

func _valid_int(v: Variant, lo: int, hi: int) -> bool:
	return _valid_number(v,lo,hi) and float(v) == floorf(float(v))

func _valid_nodes(nodes: Variant) -> bool:
	if not nodes is Array or nodes.size()<2 or nodes.size()>64:
		return false
	var ours := 0
	for node in nodes:
		if not node is Array or node.size()!=5 or not _valid_number(node[0],0,1280) or not _valid_number(node[1],0,720) or not _valid_int(node[2],0,2) or not _valid_number(node[3],0,100000) or not _valid_number(node[4],0.3,3.0):
			return false
		ours += int(node[2]==1)
	return ours>0

func _config(mission: int) -> Dictionary:
	if mission>=0:
		return _tour[mission]
	return {"name":"Classic glide", "theme":"Meadow", "hint":"All hives are reachable. Fly farther at a cost in time.", "nodes":_classic, "types":[], "goals":[{"kind":"outlast","text":"Outlast the rival colony"}], "pace":Variations.rule("rival.pace"),"growth":Variations.rule("growth.rate"),"speed":Variations.rule("swarm.speed"),"par":35}

func _set_config(mission: int) -> void:
	_mission = mission
	var cfg := _config(mission)
	_nodes = cfg.nodes.duplicate(true)
	_links = cfg.get("links",[]).duplicate(true)
	_types = cfg.get("types",[]).duplicate(true)
	_goals = cfg.goals.duplicate(true)
	_theme = str(cfg.theme)

func _start(mission: int) -> void:
	if mission>=0 and (not _campaign_allowed or mission>=_tour.size() or mission>_unlocked):
		return
	_set_config(mission)
	_badge_rects.clear()
	_badge_layout_size=Vector2.ZERO
	hives.clear()
	swarms.clear()
	for n in _nodes:
		hives.append({"at":Vector2(n[0],n[1]),"owner":int(n[2]),"units":float(n[3]),"size":float(n[4]),"project":""})
	_goal_i=0
	_held=0.0
	_delivered=0.0
	_delivery_sources.clear()
	_elapsed=0.0
	_think=0.0
	_idle_cap=0.0
	_sends=0
	_result=""
	_result_unlock_msec=0
	_project_id=-1
	_pending_project=""
	_why=""
	_earned=0
	_group=false
	_amount=1
	_clear_input()
	_focus=0
	for i in hives.size():
		if hives[i].owner==1:
			_focus=i
			break
	_mode="ready"
	_message("Ready when you are.")

func _message(words: String, seconds:=4.0) -> void:
	_notice=words
	_notice_time=seconds

func _clear_input(clear_selection:=true) -> void:
	_finger_index=-1
	_press_hit=-1
	_dragging=false
	_press_button=""
	if clear_selection:
		_picked.clear()

func _prune_selection() -> void:
	for id in _picked.duplicate():
		if id<0 or id>=hives.size() or hives[id].owner!=1:
			_picked.erase(id)
	if _press_hit>=0 and (_press_hit>=hives.size() or hives[_press_hit].owner!=1):
		_press_hit=-1
		_dragging=false

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_input()
		if _mode in ["playing","plan"]:
			_prior=_mode
			_mode="paused"

func _linked(from: int,to: int) -> bool:
	if from<0 or to<0 or from>=hives.size() or to>=hives.size() or from==to:
		return false
	if _links.is_empty():
		return true
	return [from,to] in _links or [to,from] in _links

func _can_send(from: int,to: int,actor: int) -> bool:
	if not _linked(from,to) or actor not in [1,2] or hives[from].owner!=actor or hives[from].units<2.0 or swarms.size()>=MAX_SWARMS:
		return false
	if bool(_config(_mission).get("slots",false)):
		for swarm in swarms:
			if swarm.from==from and swarm.owner==actor:return false
	return true

func _flight_speed(from:int)->float:
	return _speed()*(1.5 if hives[from].get("project","")=="beacon" else 1.0)

func _capacity(id:int)->float:
	return 40.0*hives[id].size+(16.0 if hives[id].get("project","")=="bloom" else 0.0)

func _project_enabled()->bool:
	return bool(_config(_mission).get("projects",false))

func _build_project(id:int,kind:String,confirmed:=false)->bool:
	if not _project_enabled() or id<0 or id>=hives.size() or hives[id].owner!=1 or kind not in ["bloom","beacon"]:
		_message("Choose one friendly colony that allows projects.")
		return false
	var current:String=hives[id].get("project","")
	if current==kind:
		_message("This hive already has a %s. No bees spent." % kind.capitalize())
		return false
	if current!="" and not confirmed:
		_message("Confirm a project replacement first (12 bees).")
		return false
	if hives[id].units<12:
		_message("Hive %d needs 12 resident bees. No bees spent." % [id+1])
		return false
	hives[id].units-=12
	hives[id].project=kind
	# Any already-launched flight retains the duration and boost it started with.
	_idle_cap=0.0
	_message(("Bloom: faster growth and more room. " if kind=="bloom" else "Beacon: faster outgoing flights. ")+ ("Project replaced (12 bees)." if current!="" else "Project built (12 bees)."))
	return true

func _close_project(changed:bool)->void:
	_project_id=-1
	_pending_project=""
	_mode=_prior
	_picked.clear()
	if changed:_checkpoint(true)

func _speed() -> float:
	return clampf(float(_config(_mission).speed),20.0,1000.0)

func _dispatch(from: int,to: int,actor: int,fraction: float) -> bool:
	if not _can_send(from,to,actor) or not is_finite(fraction) or fraction<=0.0 or fraction>=1.0:
		return false
	var count: float=floorf(hives[from].units*fraction)
	if count<1:
		return false
	hives[from].units-=count
	var seconds:float=maxf(0.05,hives[from].at.distance_to(hives[to].at)/_flight_speed(from))
	swarms.append({"from":from,"to":to,"owner":actor,"count":count,"gone":0.0,"seconds":seconds,"boost":hives[from].get("project","")=="beacon"})
	_idle_cap=0.0
	if actor==1:
		_sends+=1
	Variations.emit_event("swarm.sent",{"from":from,"to":to,"count":count})
	return true

## Public compatibility hook: a player-directed half-send. A rival hive can
## never be moved by a stale UI selection or by this entry point.
func send(from:int,to:int) -> bool:
	if not _mode in ["playing","plan"]:
		return false
	return _dispatch(from,to,1,0.5)

func _send_picked(to:int) -> void:
	_prune_selection()
	if _picked.is_empty():
		_message("Pick one of your colonies first.")
		return
	var sent:=0
	var count:=0
	for from in _picked.duplicate():
		if _can_send(from,to,1):
			var n:=int(floorf(hives[from].units*FRACTIONS[_amount]))
			if _dispatch(from,to,1,FRACTIONS[_amount]):
				sent+=1
				count+=n
	_picked.clear()
	if sent==0:
		_message("No flight: check the route, bee count, and whether a flight is already out.")
	else:
		_message("%d bees flying from %d %s." % [count,sent,"hive" if sent==1 else "hives"],2.0)

func _choose_hive(hit:int) -> void:
	_prune_selection()
	if hit<0:
		_picked.clear()
		return
	_focus=hit
	if hives[hit].owner==1 and (_picked.is_empty() or _group):
		if hit in _picked:
			_picked.erase(hit)
		else:
			if not _group:
				_picked.clear()
			_picked.append(hit)
		return
	if hit in _picked:
		_picked.erase(hit)
		return
	if not _picked.is_empty():
		_send_picked(hit)
	else:
		_message("Choose a striped teal hive first.",2.2)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if event.index==_finger_index:_clear_input()
			return
		if event.pressed:
			if _finger_index!=-1:
				return
			_finger_index=event.index
			_press_at=event.position
			_finger=event.position
			_press_button=_button_at(event.position)
			_press_hit=_hive_at(event.position) if _mode in ["playing","plan"] and _press_button=="" else -1
			_dragging=false
		elif event.index==_finger_index:
			var button:=_press_button
			var hit:=_hive_at(event.position)
			var moved:bool=_dragging or event.position.distance_to(_press_at)>12.0
			var source:=_press_hit
			_clear_input(false)
			if button!="" and _button_at(event.position)==button:
				_action(button)
			elif button=="" and _mode in ["playing","plan"]:
				if moved and source>=0:
					# Capture during a drag invalidates the original owner.
					if source<hives.size() and hives[source].owner==1:
						if not _group or _picked.is_empty():
							_picked=[source]
						elif source not in _picked:
							_picked.append(source)
						if hit>=0 and source!=hit:
							_send_picked(hit)
					else:
						_picked.clear()
						_message("That colony changed hands.")
				elif not moved:
					_choose_hive(hit)
	elif event is InputEventScreenDrag and event.index==_finger_index:
		_finger=event.position
		_dragging=event.position.distance_to(_press_at)>12.0

func _cycle_ui(step:int)->void:
	var ids:=_buttons.keys()
	if ids.is_empty():return
	var index:=ids.find(_ui_focus)
	_ui_focus=str(ids[posmod(index+step,ids.size())])

func _key(code: Key) -> void:
	if _mode=="result" and Time.get_ticks_msec()<_result_unlock_msec:return
	if not _mode in ["playing","plan"]:
		if code in [KEY_TAB,KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP]:
			_cycle_ui(-1 if code in [KEY_LEFT,KEY_UP] else 1)
			return
		if code in [KEY_SPACE,KEY_ENTER] and _ui_focus in _buttons:
			var id:=_ui_focus
			_ui_focus=""
			_action(id)
			return
	if code==KEY_ESCAPE:
		if _mode in ["playing","plan"]:
			_action("pause")
		elif _mode=="paused":
			_action("resume")
		elif _mode=="project":
			_action("project_cancel")
		elif _mode=="project_replace":
			_action("project_replace_no")
		elif _mode=="new_confirm":
			_action("new_no")
		elif _mode in ["ready","result"]:
			_action("menu")
		return
	if _mode=="menu":
		if code==KEY_ENTER or code==KEY_SPACE:
			_action("continue" if _active!=null else ("next" if _campaign_allowed else "classic"))
		elif code==KEY_C:
			_action("classic")
		return
	if _mode=="ready":
		if code in [KEY_SPACE,KEY_ENTER]:
			_action("begin")
		return
	if _mode=="result":
		if code in [KEY_SPACE,KEY_ENTER]:
			_action("next_round" if _result=="win" and _mission>=0 and _mission+1<_tour.size() else "replay")
		return
	if _mode=="paused":
		if code in [KEY_P,KEY_ENTER,KEY_SPACE]:
			_action("resume")
		return
	if _mode=="confirm":
		return
	if not _mode in ["playing","plan"]:
		return
	match code:
		KEY_P:_action("pause")
		KEY_R:_action("plan")
		KEY_F:_action("fraction")
		KEY_U:_action("project")
		KEY_G:_action("group")
		KEY_C:_picked.clear()
		KEY_SPACE:_choose_hive(_focus)
		KEY_ENTER:
			if not _picked.is_empty() and _focus not in _picked:_send_picked(_focus)
			else:_choose_hive(_focus)
		KEY_TAB:
			_focus=(_focus+1)%hives.size()
		KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN:
			_move_focus({KEY_LEFT:Vector2.LEFT,KEY_UP:Vector2.UP,KEY_RIGHT:Vector2.RIGHT,KEY_DOWN:Vector2.DOWN}[code])

func _move_focus(dir:Vector2) -> void:
	var at:Vector2=_screen(hives[_focus].at)
	var best:float=INF
	var chosen:=_focus
	for i in hives.size():
		if i==_focus:continue
		var dif:Vector2=_screen(hives[i].at)-at
		var align:=dif.normalized().dot(dir)
		if align<=0.2:continue
		var cost:=dif.length()/align
		if cost<best:
			best=cost
			chosen=i
	_focus=chosen

func _choose_start(mission:int)->void:
	if _active!=null and _mode=="menu":
		_pending_mission=mission
		_mode="new_confirm"
	else:
		_start(mission)

func _action(id:String) -> void:
	if _mode=="result" and Time.get_ticks_msec()<_result_unlock_msec:return
	_ui_focus=""
	_clear_input(false)
	match id:
		"continue":
			if _active!=null:
				_restore_active()
		"next":
			_choose_start(mini(_unlocked,_tour.size()-1))
		"classic":_choose_start(-1)
		"new_no":
			_pending_mission=-2
			_mode="menu"
		"new_yes":
			_start(_pending_mission)
			_pending_mission=-2
		"difficulty":
			_difficulty=(_difficulty+1)%DIFFICULTIES.size()
			_checkpoint(false)
		"begin":
			_mode="playing"
			_message("Pick a teal colony, then a destination. Drag or tap.",5.0)
			_checkpoint(true)
		"pause":
			_prior=_mode
			_clear_input()
			_mode="paused"
		"resume":
			_mode=_prior if _prior in ["playing","plan"] else "playing"
		"plan":
			_mode="plan" if _mode=="playing" else "playing"
			_message("Planning: time and rival are frozen." if _mode=="plan" else "Flights resumed.",2.5)
		"fraction":_amount=(_amount+1)%FRACTIONS.size()
		"group":
			_group=not _group
			_picked.clear()
			_message("Group: tap several teal hives, then an enemy or neutral. Drag to a friendly destination." if _group else "Single-colony orders.")
		"cancel":_picked.clear()
		"project":
			_prune_selection()
			if _project_enabled() and _picked.size()==1:
				_project_id=_picked[0]
				_prior=_mode
				_mode="project"
			else:
				_message("Pick one friendly colony to build a project.")
		"bloom","beacon":
			if _mode!="project" or _project_id<0 or _project_id>=hives.size():return
			var current:String=hives[_project_id].get("project","")
			if current!="" and current!=id:
				_pending_project=id
				_mode="project_replace"
			else:
				_close_project(_build_project(_project_id,id))
		"project_replace_no":
			if _mode=="project_replace":
				_pending_project=""
				_mode="project"
		"project_replace_yes":
			if _mode=="project_replace":_close_project(_build_project(_project_id,_pending_project,true))
		"project_cancel":
			_close_project(false)
		"save_resume":
			_checkpoint(true)
			_mode=_prior
		"save_menu":
			_checkpoint(true)
			_clear_input()
			_mode="menu"
		"concede":
			_mode="confirm"
		"confirm_no":
			_mode="paused"
		"confirm_yes":
			_finish("loss","You returned the garden to the rival.")
		"menu":
			_clear_input()
			_mode="menu"
		"replay":_start(_mission)
		"next_round":_start(_mission+1)
		_:
			if id.begins_with("mission:"):
				_choose_start(int(id.get_slice(":",1)))

func _growth_factor(id:int) -> float:
	return (1.35 if _type(id)=="nectar" else 1.0)*(1.55 if hives[id].get("project","")=="bloom" else 1.0)

func _type(id:int) -> String:
	return str(_types[id]) if id<_types.size() else ("home" if _nodes[id][2]!=0 else "flower")

func _grow(dt:float) -> void:
	var rate:float=clampf(float(_config(_mission).growth),0.0,10.0)
	for i in hives.size():
		var hive:Dictionary=hives[i]
		var room:float=_capacity(i)
		if hive.owner!=0 and hive.units<room:
			hive.units=minf(room,hive.units+rate*hive.size*_growth_factor(i)*dt)

func _fly(dt:float) -> void:
	for swarm in swarms.duplicate():
		swarm.gone+=dt
		if swarm.gone<swarm.seconds:
			continue
		swarms.erase(swarm)
		var hive:Dictionary=hives[swarm.to]
		if hive.owner==swarm.owner:
			hive.units=minf(100000.0,hive.units+swarm.count)
			if swarm.owner==1 and _goal_i<_goals.size() and _goals[_goal_i].kind=="deliver" and int(_goals[_goal_i].target)==swarm.to:
				var goal:Dictionary=_goals[_goal_i]
				if not goal.has("sources") or swarm.from in goal.sources:
					_delivered+=swarm.count
					var id:=str(swarm.from)
					_delivery_sources[id]=float(_delivery_sources.get(id,0))+swarm.count
		else:
			hive.units-=swarm.count
			if hive.units<0.0:
				hive.units=-hive.units
				hive.owner=swarm.owner
				hive.project=""
				_prune_selection()
				Variations.emit_event("hive.taken",{"hive":swarm.to,"owner":swarm.owner})
		_idle_cap=0.0

## Fictional colony rival: prefer one affordable flight. When no single hive
## can win a capped garden, several colonies can combine their half-sends.
## Growth in transit is budgeted, and linked missions respect their bridges.
func _rival() -> void:
	var best_from:=-1
	var best_to:=-1
	var best_cost:=INF
	for to in hives.size():
		if hives[to].owner==2:continue
		for from in hives.size():
			if not _can_send(from,to,2) or hives[from].units<10.0:continue
			var trip:float=hives[from].at.distance_to(hives[to].at)/_speed()
			var deficit:float=hives[to].units+1.0
			if hives[to].owner==1:
				deficit+=minf(trip*hives[to].size, maxf(0,_capacity(to)-hives[to].units))
			for swarm in swarms:
				if swarm.owner==2 and swarm.to==to:
					deficit-=swarm.count
			if deficit<=0.0 or floorf(hives[from].units*0.5)<=deficit:continue
			var cost:float=deficit+trip*5.0-hives[to].size*4.0
			if cost<best_cost:
				best_cost=cost
				best_from=from
				best_to=to
	if best_from>=0:
		_dispatch(best_from,best_to,2,0.5)
		return
	# Only combine if single-colony moves fail; avoid endless capped standoffs.
	# The Relaxed mode needs a larger reserve before joining together.
	var chosen:Array[int]=[]
	var group_target:=-1
	var group_cost:=INF
	for to in hives.size():
		if hives[to].owner==2:continue
		var candidates:Array=[]
		var incoming:=0.0
		for swarm in swarms:
			if swarm.owner==2 and swarm.to==to:
				incoming+=swarm.count
		for from in hives.size():
			if not _can_send(from,to,2):continue
			var force:=floorf(hives[from].units*0.5)
			if force<6.0:continue
			var trip:float=hives[from].at.distance_to(hives[to].at)/_speed()
			candidates.append({"id":from,"force":force,"trip":trip})
		candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.force/(1.0+a.trip*0.15)>b.force/(1.0+b.trip*0.15))
		var group:Array[int]=[]
		var total:=incoming
		var trip_max:=0.0
		for c in candidates:
			group.append(c.id)
			total+=float(c.force)
			trip_max=maxf(trip_max,float(c.trip))
			var growth:float=minf(trip_max*hives[to].size,maxf(0.0,_capacity(to)-hives[to].units)) if hives[to].owner==1 else 0.0
			var need:float=hives[to].units+growth+([6.0,3.0,1.0][_difficulty])
			if total>need and group.size()>=2:
				var cost:float=group.size()*15.0+need+trip_max
				if cost<group_cost:
					group_cost=cost
					group_target=to
					chosen=group.duplicate()
				break
			if group.size()>=4:break
	if group_target>=0:
		for from in chosen:
			_dispatch(from,group_target,2,0.5)

func _owned(actor:int) -> int:
	var count:=0
	for hive in hives:
		count+=int(hive.owner==actor)
	return count

func _alive(actor:int) -> bool:
	if _owned(actor)>0:return true
	for swarm in swarms:
		if swarm.owner==actor:return true
	return false

func _owns(ids:Array)->bool:
	for id in ids:
		if id>=hives.size() or hives[id].owner!=1:return false
	return true

func _goal_delta(dt:float) -> void:
	if _goal_i>=_goals.size():
		_finish("win","Every garden goal is complete.")
		return
	var g:Dictionary=_goals[_goal_i]
	var complete:=false
	match str(g.kind):
		"own":complete=_owns(g.targets)
		"territory":complete=_owned(1)>=int(g.count)
		"hold":
			_held=_held+dt if _owns(g.targets) else 0.0
			complete=_held>=float(g.seconds)
		"deliver":
			complete=_delivered>=float(g.amount) and _owns([g.target])
			for source in g.get("sources",[]):
				complete=complete and float(_delivery_sources.get(str(source),0))>=float(g.get("min_from",1))
			complete=complete and _owns(g.get("sources",[]))
		"project":
			complete=_owns(g.targets)
			for id in g.targets:
				complete=complete and hives[id].get("project","")!="" and (not g.has("project") or hives[id].project==g.project)
		"outlast":complete=not _alive(2)
	if complete:
		_goal_i+=1
		_held=0.0
		_delivered=0.0
		_delivery_sources.clear()
		if _goal_i>=_goals.size():
			_finish("win","Every garden goal is complete.")
		else:
			_message("Goal complete. Next: "+str(_goals[_goal_i].text),4.5)
			_checkpoint(true)

func _judge(dt:float) -> void:
	if not _alive(1):
		_finish("loss","The rival has the garden. Try a new route or a gentler pace.")
		return
	_goal_delta(dt)
	if _mode=="result":return
	# Do not let two fully grown, inactive colonies sit forever. If there is
	# no flight and neither side can grow, settle the garden by territory.
	# The practice meadow has no rival and is always playable.
	var capped:=swarms.is_empty() and _alive(2)
	if capped:
		for id in hives.size():
			var hive:Dictionary=hives[id]
			if hive.owner!=0 and hive.units<_capacity(id)-0.01:
				capped=false
				break
	_idle_cap=_idle_cap+dt if capped else 0.0
	if _idle_cap>=20.0:
		if _mission<0 and _owned(1)>_owned(2):
			_finish("win","Settled garden: your colony holds more hives.")
		elif _mission<0 and _owned(1)==_owned(2):
			_finish("draw","Settled garden: both colonies hold the same number of hives.")
		else:
			_finish("loss","Settled garden: this objective remains unfinished. Replan or replay.")

func _finish(outcome:String,reason:String) -> void:
	if _mode=="result":return
	_mode="result"
	_result_unlock_msec=Time.get_ticks_msec()+650
	_clear_input()
	_result=outcome
	_why=reason
	_earned=0
	if outcome=="win":
		_earned=1+int(_sends<=int(_config(_mission).par))+int(_difficulty>=1)
		if _mission>=0:
			var id:=str(_mission)
			var prev:Dictionary=_records.get(id,{})
			_records[id]={"stars":maxi(_earned,int(prev.get("stars",0))),"sends":mini(_sends,int(prev.get("sends",_sends))),"seconds":minf(_elapsed,float(prev.get("seconds",_elapsed)))}
			_unlocked=maxi(_unlocked,mini(_mission+1,_tour.size()-1))
		else:
			_classic_record+=1
	_active=null
	Variations.emit_event("match.over",{"won":outcome=="win"})
	_checkpoint(false)

func _process(dt:float) -> void:
	_pulse+=dt
	_notice_time=maxf(0.0,_notice_time-dt)
	if _mode=="playing":
		_elapsed+=dt
		_grow(dt)
		_fly(dt)
		_think+=dt
		var pace:float=maxf(0.25,float(_config(_mission).pace)*([1.45,1.0,0.72][_difficulty]))
		if _think>=pace:
			_think=0.0
			_rival()
		_judge(dt)
	queue_redraw()

func _match_state() -> Dictionary:
	var nodes_state:Array=[]
	for hive in hives:
		nodes_state.append([hive.owner,hive.units,hive.project])
	return {"mission":_mission,"nodes":_nodes.duplicate(true),"hives":nodes_state,"swarms":swarms.duplicate(true),
		"goal":_goal_i,"held":_held,"delivered":_delivered,"delivery_sources":_delivery_sources.duplicate(true),"seconds":_elapsed,"think":_think,
		"idle":_idle_cap,"sends":_sends,"difficulty":_difficulty,"amount":_amount}

func stable_save() -> Variant:
	return _snapshot.duplicate(true) if _snapshot is Dictionary or _snapshot is Array else _snapshot

func _saved(_label:String)->void:
	if not _save_blocked:
		_save_notice="Checkpoint saved."

func _checkpoint(active:bool) -> void:
	if _save_blocked:
		_save_notice="Existing slot untouched."
		return
	if active:
		_active=_match_state()
	_snapshot={"version":SAVE_VERSION,"unlocked":_unlocked,"records":_records.duplicate(true),"classic_wins":_classic_record,
		"difficulty":_difficulty,"active":_active.duplicate(true) if _active is Dictionary else null}
	if Variations.save_slot()==0:
		_save_notice="No save slot; progress stays here."
		return
	_save_notice="Saving checkpoint..."
	var label:String=str(_config(_mission).name) if active else ("Garden tour" if _campaign_allowed else "Classic garden")
	if not Variations.checkpoint(label):
		_save_notice="Save failed. Retry from pause."

func _valid_active(s: Variant, unlocked:int) -> bool:
	if s==null:return true
	if not s is Dictionary or not _valid_int(s.get("mission"),-1,_tour.size()-1) or int(s.mission)>unlocked:
		return false
	var mission:=int(s.mission)
	if mission>=0 and not _campaign_allowed:return false
	var cfg:=_config(mission)
	var nodes:Array=cfg.nodes
	var links:Array=cfg.get("links",[])
	if s.get("nodes")!=nodes or not s.get("hives") is Array or s.hives.size()!=nodes.size() or not s.get("swarms") is Array or s.swarms.size()>MAX_SWARMS:
		return false
	for hive in s.hives:
		if not hive is Array or hive.size()!=3 or not _valid_int(hive[0],0,2) or not _valid_number(hive[1],0,100000) or hive[2] not in ["","bloom","beacon"] or (hive[0]!=1 and hive[2]!=""):
			return false
	for swarm in s.swarms:
		if not swarm is Dictionary or not _valid_int(swarm.get("from"),0,nodes.size()-1) or not _valid_int(swarm.get("to"),0,nodes.size()-1) or swarm.from==swarm.to or not _valid_int(swarm.get("owner"),1,2) or not _valid_int(swarm.get("count"),1,100000) or not _valid_number(swarm.get("seconds"),0.05,10000) or not _valid_number(swarm.get("gone"),0,float(swarm.seconds)):
			return false
		if not links.is_empty() and not [swarm.from,swarm.to] in links and not [swarm.to,swarm.from] in links:return false
		var a:=Vector2(nodes[swarm.from][0],nodes[swarm.from][1])
		var b:=Vector2(nodes[swarm.to][0],nodes[swarm.to][1])
		if not swarm.get("boost") is bool:return false
		var expect:=maxf(0.05,a.distance_to(b)/(clampf(float(cfg.speed),20.0,1000.0)*(1.5 if swarm.boost else 1.0)))
		if absf(float(swarm.seconds)-expect)>0.01:return false
	if not _valid_int(s.get("goal"),0,cfg.goals.size()-1) or not _valid_number(s.get("held"),0,1000) or not _valid_number(s.get("delivered"),0,10000000) or not _valid_number(s.get("seconds"),0,86400) or not _valid_number(s.get("think"),0,100) or not _valid_number(s.get("idle"),0,20) or not _valid_int(s.get("sends"),0,1000000) or not _valid_int(s.get("difficulty"),0,2) or not _valid_int(s.get("amount"),0,2):
		return false
	if not s.get("delivery_sources") is Dictionary:return false
	for key in s.delivery_sources:
		if not key is String or not key.is_valid_int() or int(key)<0 or int(key)>=nodes.size() or not _valid_number(s.delivery_sources[key],0,10000000):return false
	return true

func _load_progress() -> void:
	var saved:Variant=Variations.loaded(PART,null)
	_snapshot={"version":SAVE_VERSION,"unlocked":0,"records":{},"classic_wins":0,"difficulty":1,"active":null}
	if saved==null:return
	var good:bool=saved is Dictionary and saved.get("version")==SAVE_VERSION and _valid_int(saved.get("unlocked"),0,_tour.size()-1) and _valid_int(saved.get("classic_wins"),0,100000) and _valid_int(saved.get("difficulty"),0,2) and saved.get("records") is Dictionary
	if good:
		for id in saved.records:
			var r:Variant=saved.records[id]
			if not id is String or not id.is_valid_int() or int(id)<0 or int(id)>=_tour.size() or int(id)>int(saved.unlocked) or not r is Dictionary or not _valid_int(r.get("stars"),1,3) or not _valid_int(r.get("sends"),0,1000000) or not _valid_number(r.get("seconds"),0,86400):
				good=false
				break
	if good:
		good=_valid_active(saved.get("active"),int(saved.unlocked))
	if not good:
		_snapshot=saved
		_save_blocked=true
		_save_notice="This slot belongs to a different or newer garden. It is untouched; play unsaved."
		return
	_unlocked=int(saved.unlocked)
	_records=saved.records.duplicate(true)
	_classic_record=int(saved.classic_wins)
	_difficulty=int(saved.difficulty)
	_active=saved.get("active")
	_snapshot=saved.duplicate(true)
	_save_notice="Checkpoint loaded."

func _restore_active() -> void:
	if not _valid_active(_active,_unlocked):
		_message("The garden cannot be resumed safely.")
		return
	var s:Dictionary=_active.duplicate(true)
	_start(int(s.mission))
	for i in hives.size():
		hives[i].owner=int(s.hives[i][0])
		hives[i].units=float(s.hives[i][1])
		hives[i].project=s.hives[i][2]
	swarms.assign(s.swarms)
	_goal_i=int(s.goal)
	_held=float(s.held)
	_delivered=float(s.delivered)
	_delivery_sources=s.delivery_sources.duplicate(true)
	_elapsed=float(s.seconds)
	_think=float(s.think)
	_idle_cap=float(s.idle)
	_sends=int(s.sends)
	_difficulty=int(s.difficulty)
	_amount=int(s.amount)
	_active=s
	_mode="paused"
	_prior="playing"
	_message("Welcome back. Resume when you are ready.")
	_save_notice="Checkpoint loaded."

func _layout_board() -> void:
	_portrait=size.y>size.x*1.1
	var top:float=300.0 if _portrait else 108.0
	var bottom:float=392.0 if _portrait else 104.0
	var free:=Vector2(maxf(100,size.x-48),maxf(100,size.y-top-bottom))
	var span:=Vector2(720,1280) if _portrait else BOARD
	_scale=minf(free.x/span.x,free.y/span.y)
	var shown:=span*_scale
	_base=Vector2((size.x-shown.x)*0.5,top+(free.y-shown.y)*0.5)
	_board_rect=Rect2(_base,shown)

func _screen(point:Vector2)->Vector2:
	return _base+(Vector2(point.y,point.x) if _portrait else point)*_scale

func _radius(hive:Dictionary)->float:
	return maxf(34.0,34.0*float(hive.size)*_scale) if not _portrait else maxf(60.0,32.0*float(hive.size)*_scale)

func _hive_at(point:Vector2)->int:
	if not _mode in ["playing","plan"]:return -1
	# Numbers identify a colony and are also ordinary tap targets.
	for i in mini(_badge_rects.size(),hives.size()):
		if _badge_rects[i].has_point(point):return i
	var best:=INF
	var chosen:=-1
	for i in hives.size():
		var dist:=_screen(hives[i].at).distance_to(point)
		var r:=_radius(hives[i])+maxf(12.0,8.0*_scale)
		if dist<r and dist<best:
			best=dist
			chosen=i
	return chosen

func _button_at(point:Vector2)->String:
	for id in _buttons:
		if _buttons[id].has_point(point):
			return id
	return ""

func _text(words:String,rect:Rect2,font_size:int,colour:=Color.WHITE,center:=false,lines:=1)->void:
	draw_multiline_string(ThemeDB.fallback_font,rect.position+Vector2(0,float(font_size)),words,
		HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,rect.size.x,font_size,lines,colour)

func _button(id:String,rect:Rect2,label:String,active:=false,enabled:=true,font_size:=24)->void:
	var fill:=Color("#253951") if not active else Color("#245d5b")
	var outline:=Color("#58778c") if enabled else Color("#363a4b")
	if not enabled:fill=Color("#171d2d")
	draw_rect(rect,fill)
	draw_rect(rect.grow(-1),Color("#ffdc83") if id==_ui_focus else outline,false,4.0 if id==_ui_focus else 2.0)
	var text_color:=Color.WHITE if enabled else Color("#7d8290")
	_text(label,Rect2(rect.position+Vector2(4,maxf(0,(rect.size.y-float(font_size)*1.5)*0.5)),Vector2(rect.size.x-8,rect.size.y)),font_size,text_color,true,2)
	if enabled:
		_buttons[id]=rect

func _hex(at:Vector2,r:float,rot:=PI/6.0)->PackedVector2Array:
	var poly:=PackedVector2Array()
	for i in 6:
		var angle:=rot+TAU*float(i)/6.0
		poly.append(at+Vector2(cos(angle),sin(angle))*r)
	return poly

func _hex_outline(at:Vector2,r:float,c:Color,w:=2.0)->void:
	var p:=_hex(at,r)
	p.append(p[0])
	draw_polyline(p,c,w,true)

func _bee(at:Vector2,r:float,colour:Color,angle:float)->void:
	var ahead:=Vector2(cos(angle),sin(angle))
	var side:=ahead.orthogonal()
	draw_circle(at-side*r*0.65,r*0.65,Color("#c6eaf2"))
	draw_circle(at+side*r*0.65,r*0.65,Color("#c6eaf2"))
	draw_circle(at,r,colour)
	draw_line(at-side*r*0.8,at+side*r*0.8,Color("#1b2435"),maxf(1.5,r*0.39),true)
	draw_circle(at+ahead*r*0.72,r*0.43,Color("#ffdb81"))

func _draw_colony(i:int)->void:
	var hive:=hives[i]
	var at:=_screen(hive.at)
	var r:=_radius(hive)
	var owner:int=hive.owner
	var tint:Color=_tint[owner]
	var kind:=_type(i)
	var fill:=Color("#17273a")
	if kind=="nectar":fill=Color("#463a28")
	if kind=="crown":fill=Color("#483658")
	draw_colored_polygon(_hex(at,r+8),Color(tint,0.13))
	draw_colored_polygon(_hex(at,r),fill)
	_hex_outline(at,r,tint,4.0)
	if owner==1:
		draw_line(at+Vector2(-r*0.52,-r*0.63),at+Vector2(-r*0.16,-r*0.88),Color("#d0fff4"),3,true)
		draw_line(at+Vector2(r*0.16,-r*0.88),at+Vector2(r*0.52,-r*0.63),Color("#d0fff4"),3,true)
	elif owner==2:
		draw_circle(at+Vector2(0,-r*0.75),maxf(3,r*0.08),Color("#ffe3e2"))
	else:
		draw_circle(at+Vector2(0,-r*0.72),maxf(2,r*0.05),Color("#bcb9c9"))
	var progress:=clampf(float(hive.units)/_capacity(i),0,1)
	draw_arc(at,r*0.86,-PI/2.0,-PI/2.0+TAU*progress,32,tint,maxf(3,r*0.09),true)
	var font_size:int=clampi(int(r*0.62),36 if _portrait else 24,46)
	_text(str(int(hive.units)),Rect2(at-Vector2(r,r*0.44),Vector2(r*2,r)),font_size,Color.WHITE,true)
	var symbol:String="YOU" if owner==1 else ("RIVAL" if owner==2 else "–")
	if hive.project=="bloom":symbol="BLOOM"
	if hive.project=="beacon":symbol="BEACON"
	_text(symbol,Rect2(at+Vector2(-r,r*0.28),Vector2(r*2,r)),clampi(int(r*0.31),20 if _portrait else 13,28),Color("#dce7ef"),true)
	if kind in ["nectar","crown"]:
		var marker:=at+Vector2(r*0.78,-r*0.68)
		draw_colored_polygon(_hex(marker,maxf(7,r*0.2)),Color("#e8bf67"))
		_hex_outline(marker,maxf(7,r*0.2),Color("#f9e4ac"),1.5)
	if i in _picked:
		_hex_outline(at,r+14.0+sin(_pulse*6.0)*2.0,Color("#bfffea"),3.5)
	if i==_focus and _mode in ["playing","plan"]:
		draw_arc(at,r+19,-PI*0.3,PI*0.3,10,Color("#ffdc83"),2.8,true)
	if _goal_i<_goals.size():
		var goal:Dictionary=_goals[_goal_i]
		if i in goal.get("sources",[]):
			draw_arc(at,r+10,PI*0.17,PI*0.83,18,Color("#8cdefa"),3.5,true)
		if i in goal.get("targets",[]) or i==int(goal.get("target",-1)):
			draw_arc(at,r+9,-PI*0.83,-PI*0.17,18,Color("#ffd67d"),3.5,true)

	if bool(_config(_mission).get("slots",false)):
		for swarm in swarms:
			if swarm.from==i and swarm.owner==owner:
				draw_arc(at,r+4,PI*0.2,PI*0.8,12,Color("#ffbd92"),3.0,true)
				break

## Number badges use fixed logical text sizes at phone widths. Place them just
## outside their hive, clear of neighbours, and above passing swarm counts.
func _place_badges()->void:
	if _mission<0:
		_badge_rects.clear()
		return
	if _badge_layout_size==size and _badge_rects.size()==hives.size():return
	_badge_rects.clear()
	_badge_layout_size=size
	var fs:=44 if _portrait else 26
	var dimensions:=Vector2(float(fs)*1.65,float(fs)*1.25)
	var dirs:=[Vector2(-1,-0.45).normalized(),Vector2(1,-0.45).normalized(),Vector2(-1,0.5).normalized(),Vector2(1,0.5).normalized(),Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]
	var bounds:=_board_rect.grow(20.0)
	for i in hives.size():
		var at:=_screen(hives[i].at)
		var r:=_radius(hives[i])
		var chosen:=Rect2()
		var least:=INF
		for d in dirs:
			var dist:=r+Vector2(absf(d.x)*dimensions.x,absf(d.y)*dimensions.y).length()*0.5+11.0
			var box:=Rect2(at+d*dist-dimensions*0.5,dimensions)
			var penalty:=0.0
			if not bounds.encloses(box):penalty+=1000.0
			for j in hives.size():
				if i==j:continue
				var peer:=_screen(hives[j].at)
				var close:=Vector2(clampf(peer.x,box.position.x,box.end.x),clampf(peer.y,box.position.y,box.end.y))
				penalty+=maxf(0.0,_radius(hives[j])+12.0-peer.distance_to(close))*3.0
			for existing in _badge_rects:
				if box.grow(4).intersects(existing):penalty+=400.0
			if penalty<least:
				least=penalty
				chosen=box
			if penalty==0.0:break
		_badge_rects.append(chosen)

func _draw_badges()->void:
	var fs:=44 if _portrait else 26
	for i in _badge_rects.size():
		var box:Rect2=_badge_rects[i]
		var at:=_screen(hives[i].at)
		var toward:Vector2=(box.get_center()-at).normalized()
		draw_line(at+toward*(_radius(hives[i])+3),box.get_center(),Color("#c8e5e8"),2.5,true)
		draw_rect(box,Color("#07121c"))
		draw_rect(box.grow(-1),Color("#e5e9d9"),false,2.5)
		_text(str(i+1),Rect2(box.position+Vector2(0,(box.size.y-float(fs)*1.06)*0.5),box.size),fs,Color("#fff4cc"),true)

func _draw_board() -> void:
	_layout_board()
	var colors:Array=THEMES.get(_theme,THEMES.Meadow)
	draw_rect(_board_rect.grow(14),Color(Color(colors[0]),0.87))
	draw_rect(_board_rect.grow(14),Color(colors[1]),false,2.0)
	for i in 14:
		var yy:float=_board_rect.position.y+(_board_rect.size.y/14.0)*i
		draw_line(Vector2(_board_rect.position.x,yy),Vector2(_board_rect.end.x,yy),Color(Color(colors[1]),0.22),1.0)
	if not _links.is_empty():
		for edge in _links:
			var a:=_screen(hives[edge[0]].at)
			var b:=_screen(hives[edge[1]].at)
			draw_line(a,b,Color("#604c40"),7.0,true)
			draw_line(a,b,Color("#e8c887"),3.1,true)
	for swarm in swarms:
		var a:=_screen(hives[swarm.from].at)
		var b:=_screen(hives[swarm.to].at)
		var head:=a.lerp(b,clampf(swarm.gone/swarm.seconds,0,1))
		var dif:=(b-a).normalized()
		var tint:Color=_tint[swarm.owner]
		draw_line(a,head,Color(tint,0.16),2.0,true)
		for j in mini(int(swarm.count),8):
			var pos:=head-dif*float(j)*maxf(7.0,6.0*_scale)+dif.orthogonal()*sin(_pulse*8+j*1.4)*4.0
			_bee(pos,maxf(4.0,4.4*_scale),tint,dif.angle())
		_text(str(int(swarm.count)),Rect2(head+Vector2(-32,-36),Vector2(64,32)),clampi(int(19*_scale),18,28),Color.WHITE,true)
	for i in hives.size():_draw_colony(i)
	_place_badges()
	_draw_badges()
	if _mode in ["playing","plan"]:
		var froms:Array[int]=_picked.duplicate()
		if _dragging and _press_hit>=0 and _press_hit<hives.size() and hives[_press_hit].owner==1 and _press_hit not in froms:
			froms.append(_press_hit)
		var target:=_hive_at(_finger)
		if _dragging:
			for from in froms:
				var at:=_screen(hives[from].at)
				var color:=Color("#c1ffe0") if target>=0 and _linked(from,target) else Color("#ebaf87")
				draw_dashed_line(at,_finger,color,3.0,10.0)
		if not froms.is_empty():
			if target>=0 and target not in froms:
				var flying:=0
				var eta:=0.0
				for from in froms:
					if _can_send(from,target,1):
						flying+=int(floorf(hives[from].units*FRACTIONS[_amount]))
						eta=maxf(eta,hives[from].at.distance_to(hives[target].at)/_flight_speed(from))
				var caption:="%d bees • %.1fs" %[flying,eta] if flying>0 else "Not a valid flight"
				var box:=Rect2(_screen(hives[target].at)+Vector2(-100,-_radius(hives[target])-46),Vector2(200,36))
				draw_rect(box,Color("#101a2c"))
				_text(caption,box,22,Color.WHITE,true)

func _goal_text()->String:
	if _goal_i>=_goals.size():return "Garden complete."
	var g:Dictionary=_goals[_goal_i]
	var note:String=str(g.text)
	match str(g.kind):
		"own":
			var n:=0
			for id in g.targets:n+=int(hives[id].owner==1)
			note+="  (%d/%d)" %[n,g.targets.size()]
		"territory":note+="  (%d/%d)" %[_owned(1),int(g.count)]
		"hold":note+="  (%.0f/%ds)" %[_held,int(g.seconds)]
		"deliver":
			note+="  (%d/%d)" %[int(_delivered),int(g.amount)]
			if g.has("sources"):
				var counts:Array[String]=[]
				for id in g.sources:counts.append("%d:%d" %[id+1,int(_delivery_sources.get(str(id),0))])
				note+=" · "+", ".join(counts)
		"project":
			var count:=0
			for id in g.targets:
				if hives[id].owner==1 and hives[id].project!="" and (not g.has("project") or hives[id].project==g.project):count+=1
			note+="  (%d/%d built)" %[count,g.targets.size()]
	return note

func _hud() -> void:
	var top:float=294.0 if _portrait else 102.0
	var font:=int(47 if _portrait else 27)
	var small:=int(36 if _portrait else 22)
	draw_rect(Rect2(0,0,size.x,top),Color("#111a2a"))
	var cfg:=_config(_mission)
	var label:=str(cfg.name)
	if _mission>=0:label="Garden %d/12 · Trial %d/3 · %s" %[int(_mission/3)+1,_mission%3+1,label]
	var elapsed_text:="%d:%02d" %[int(_elapsed)/60,int(_elapsed)%60]
	_text(label,Rect2(24,8,size.x-48,font+6),font,Color("#ffe1a1"))
	var score:="YOU %d  |  RIVAL %d  |  %s  |  Goal %d/%d" %[_owned(1),_owned(2),elapsed_text,mini(_goal_i+1,_goals.size()),_goals.size()]
	_text(score,Rect2(24,font+13,size.x-48,small*2),small)
	_text(_goal_text(),Rect2(24,font+small+19,size.x-48,small*3),small,Color("#ffdd99"),false,2)
	if _portrait:
		_text("PLAN freezes time · F changes amount · arrows and Space",Rect2(24,235,size.x-48,45),30,Color("#c8e1e6"),false,2)
	else:
		_text("Arrows/Tab, Space pick, Enter send · P/R/F/U",Rect2(size.x*0.57,7,size.x*0.41-15,29),19,Color("#b9cbd8"),true)
	var bottom:=size.y-(386.0 if _portrait else 98.0)
	draw_rect(Rect2(0,bottom,size.x,size.y-bottom),Color("#111a2a"))
	var gap:=9.0
	var ids:=["plan","fraction","group","cancel","pause"]
	var labels:=["Flight!" if _mode=="plan" else "Plan", "%d%% bees" % int(FRACTIONS[_amount]*100), "Group ON" if _group else "Group", "Clear pick","Pause"]
	if _project_enabled():
		ids.insert(4,"project")
		labels.insert(4,"Project · 12")
	var w:= (size.x-gap*(ids.size()+1))/ids.size()
	var bh:=57.0
	if _portrait:
		w=(size.x-gap*4)/3.0
		bh=132.0
		for i in ids.size():
			var row:=int(i/3)
			_button(ids[i],Rect2(gap+(w+gap)*(i%3),bottom+gap+row*(bh+gap),w,bh),labels[i],ids[i]=="plan" and _mode=="plan" or ids[i]=="group" and _group,true,42)
		_text(_notice if _notice_time>0 else ("Planning: orders cost bees; time is frozen." if _mode=="plan" else _save_notice),Rect2(20,bottom+298,size.x-40,83),34,Color("#cbe9dc"),true,2)
	else:
		for i in ids.size():
			_button(ids[i],Rect2(gap+(w+gap)*i,bottom+5,w,bh),labels[i],ids[i]=="plan" and _mode=="plan" or ids[i]=="group" and _group,true,24)
		_text(_notice if _notice_time>0 else ("Planning: both colonies are frozen." if _mode=="plan" else _save_notice),Rect2(16,bottom+64,size.x-32,30),20,Color("#cbe9dc"),true)

func _menu() -> void:
	_portrait=size.y>size.x*1.1
	var tall:=_portrait
	var font:=int(78 if tall else 44)
	var small:=int(42 if tall else 22)
	draw_rect(Rect2(0,0,size.x,size.y),Color("#142035"))
	# Decorative honeycomb header drawn procedurally, no dense particles.
	for i in 9:
		var pos:=Vector2(size.x*0.5-260+i*65,60+int(i%2)*36)
		_hex_outline(pos,44,Color("#3b5665"),2.0)
	_text("HIVELINES",Rect2(18,14,size.x-36,font+10),font,Color("#ffe2a2"),true)
	_text("A little strategy garden · plan, connect, and grow",Rect2(20,font+25,size.x-40,small*2),small,Color("#c1e6e5"),true,2)
	var y:=font+small*2+38.0
	var height:=146.0 if tall else 54.0
	var gap:=14.0
	var w:=(size.x-gap*5)/4.0
	var items:=["continue","next","classic","difficulty"] if _campaign_allowed else ["continue","classic","difficulty"]
	if not _campaign_allowed:w=(size.x-gap*4)/3.0
	var labels:Dictionary={"continue":"Continue","next":"Next trial","classic":"Classic play","difficulty":DIFFICULTIES[_difficulty]}
	if tall:
		w=(size.x-gap*3)/2.0
		for i in items.size():
			var id:String=items[i]
			_button(id,Rect2(gap+(w+gap)*(i%2),y+(height+gap)*int(i/2),w,height),labels[id],id=="continue",id!="continue" or _active!=null,small)
		y+=(height+gap)*int(ceilf(float(items.size())/2))+20
	else:
		for i in items.size():
			var id:String=items[i]
			_button(id,Rect2(gap+(w+gap)*i,y,w,height),labels[id],id=="continue",id!="continue" or _active!=null,small)
		y+=height+20
	if _campaign_allowed:
		_text("THE TOUR · %d/36 trials completed across 12 gardens" % _records.size(),Rect2(20,y,size.x-40,small*2),small,Color("#ffe6bb"),true)
		y+=small+24
		var cols:=2 if tall else 4
		var rows:=int(ceilf(12.0/cols))
		var bottom_space:=140.0 if tall else 65.0
		var card_h:=maxf(44.0,(size.y-y-bottom_space-gap*float(rows-1))/float(rows))
		var card_w:=(size.x-gap*(cols+1))/cols
		for i in 12:
			var completed:=0
			var stars:=0
			var pick:=i*3
			for j in 3:
				var index:=i*3+j
				var rec:Dictionary=_records.get(str(index),{})
				if not rec.is_empty():
					completed+=1
					stars+=int(rec.stars)
				elif pick==i*3 and j>0 and _records.has(str(i*3)):
					pick=index
					break
			if completed==3:pick=i*3
			var name:String="%d. %s" %[i+1,_tour[i*3].name]
			var summary:String="Locked" if i*3>_unlocked else ("%d/3 trials · %d/9 stars" %[completed,stars])
			var rect:=Rect2(gap+(card_w+gap)*(i%cols),y+(card_h+gap)*int(i/cols),card_w,card_h)
			_button("mission:%d"%pick,rect,name+"\n"+summary,stars>0,i*3<=_unlocked,small)
	else:
		_text("This variation changes the map: Classic play uses your custom garden.",Rect2(36,y+18,size.x-72,200),small,Color("#c1e6e5"),true,3)
	_text(_save_notice if _save_notice!="" else "Classic wins: %d · Stars reward completion, few sends and Normal/Challenge. Tab/arrows + Enter." %_classic_record,Rect2(20,size.y-(120.0 if tall else 55.0),size.x-40,110),small,Color("#bdd7d7"),true,3)

func _ready_goals()->String:
	var lines:Array[String]=[]
	for i in _goals.size():lines.append("%d. %s" % [i+1,str(_goals[i].text)])
	return "\n".join(lines)

func _wrapped_height(words:String,width:float,fs:int)->float:
	return ThemeDB.fallback_font.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,width,fs,-1).y

func _ready_panel()->void:
	var cfg:=_config(_mission)
	var slim:=_portrait
	var pw:=minf(size.x-28,1180.0 if slim else 1370.0)
	var ph:=minf(size.y-28,1960.0 if slim else 720.0)
	var rect:=Rect2((size-Vector2(pw,ph))*0.5,Vector2(pw,ph))
	draw_rect(Rect2(0,0,size.x,size.y),Color("#101828c8"))
	draw_rect(rect,Color("#152438"))
	draw_rect(rect.grow(-1),Color("#86aeba"),false,3.0)
	var title_fs:=56 if slim else 36
	var fs:=43 if slim else 25
	var gap:=20.0
	var bh:=146.0 if slim else 62.0
	var title_y:=rect.position.y+12.0
	_text(str(cfg.name)+" • Ready?",Rect2(rect.position.x+14,title_y,pw-28,title_fs*2),title_fs,Color("#ffdfa0"),true,2)
	var top:=title_y+title_fs*1.5+14.0
	var bottom:=rect.end.y-bh-24.0
	var goal_w:=(pw-54)*0.55 if not slim else pw-48
	var help_w:=pw-54-goal_w if not slim else goal_w
	var goals:=_ready_goals()
	var help:=str(cfg.hint)+"\n\nDrag or tap teal → destination. Plan freezes time; Space selects, Enter sends."
	if cfg.get("slots",false):help+="\nOne flight per hive. Orange arc = busy."
	if cfg.get("projects",false):help+="\nProjects cost 12 bees. Replace for 12 after confirming."
	var available:=bottom-top-12
	for _step in 10:
		var gh:=_wrapped_height(goals,goal_w,fs)+fs*1.6
		var hh:=_wrapped_height(help,help_w,fs)+fs*1.6
		if (gh+hh+gap if slim else maxf(gh,hh))<=available:break
		fs-=1 if not slim else 2
	var gx:=rect.position.x+24.0
	_text("ALL GOALS · IN ORDER",Rect2(gx,top,goal_w,fs*2),fs,Color("#ffdf9f"))
	_text(goals,Rect2(gx,top+fs*1.5,goal_w,available),fs,Color("#e2f1f1"),false,32)
	var hx:=gx if slim else gx+goal_w+gap
	var hy:=top+fs*1.6+_wrapped_height(goals,goal_w,fs)+gap if slim else top
	_text("HOW TO PLAY",Rect2(hx,hy,help_w,fs*2),fs,Color("#ffdf9f"))
	_text(help,Rect2(hx,hy+fs*1.5,help_w,available),fs,Color("#d2e7e6"),false,24)
	var bw:=(pw-30.0)*0.5
	_button("begin",Rect2(rect.position.x+10,rect.end.y-bh-12,bw,bh),"Start",true,true,fs)
	_button("menu",Rect2(rect.position.x+20+bw,rect.end.y-bh-12,bw,bh),"Garden menu",false,true,fs)

func _panel(title:String,body:String,items:Array,labels:Array,enabled:=true) -> void:
	var slim:=_portrait
	var panel_w:=minf(size.x-44.0,1050.0)
	var panel_h:=minf(size.y-40.0,1280.0 if slim else 555.0)
	var rect:=Rect2((size-Vector2(panel_w,panel_h))*0.5,Vector2(panel_w,panel_h))
	draw_rect(Rect2(0,0,size.x,size.y),Color("#101828b5"))
	draw_rect(rect,Color("#152438"))
	draw_rect(rect.grow(-1),Color("#86aeba"),false,3.0)
	var title_size:=int(60 if slim else 36)
	var font:=int(43 if slim else 25)
	_text(title,Rect2(rect.position+Vector2(16,12),Vector2(panel_w-32,title_size*2)),title_size,Color("#ffdfa0"),true,2)
	_text(body,Rect2(rect.position+Vector2(24,title_size+35),Vector2(panel_w-48,panel_h*0.60)),font,Color("#e2f1f1"),true,9 if slim else 6)
	var h:=146.0 if slim else 51.0
	var gap:=10.0
	var cols:=2 if items.size()>1 else 1
	var rows:=int(ceilf(float(items.size())/cols))
	var y:=rect.end.y-(h+gap)*rows-12
	var w:=(panel_w-gap*(cols+1))/cols
	for i in items.size():
		_button(str(items[i]),Rect2(rect.position.x+gap+(w+gap)*(i%cols),y+(h+gap)*int(i/cols),w,h),str(labels[i]),i==0,enabled,font)

func _draw() -> void:
	_buttons.clear()
	if _tint.is_empty():return
	if _mode=="menu" or _mode=="new_confirm":
		_menu()
		if _mode=="new_confirm":
			_buttons.clear()
			_panel("Start another garden?","The in-progress match checkpoint will be replaced once you begin. All completed trials and stars stay.",["new_no","new_yes"],["Keep saved match","Start another"])
		return
	if hives.is_empty():return
	_draw_board()
	_hud()
	# Modals are drawn over the board and consume all its actions.
	if _mode=="ready":
		_buttons.clear()
		_ready_panel()
	elif _mode=="paused":
		_buttons.clear()
		_panel("Garden paused","Time and all flights are frozen. Resume, save your current garden, or concede.\n"+_save_notice,["resume","save_resume","save_menu","concede"],["Resume","Save & resume","Save & menu","Concede"])
	elif _mode=="project":
		_buttons.clear()
		var current:String=hives[_project_id].get("project","") if _project_id>=0 and _project_id<hives.size() else ""
		var count:=int(hives[_project_id].units) if _project_id>=0 and _project_id<hives.size() else 0
		var words:="Hive %d · %d resident bees · %s.\nBuild or replace for 12 bees. The other project is removed.\nBloom: faster growth, +16 capacity.\nBeacon: flights from this hive are 50%% faster." % [_project_id+1,count,current.capitalize() if current!="" else "No project"]
		_panel("Colony projects",words,["bloom","beacon","project_cancel"],["Bloom installed" if current=="bloom" else ("Replace with Bloom" if current!="" else "Plant Bloom"),"Beacon installed" if current=="beacon" else ("Replace with Beacon" if current!="" else "Build Beacon"),"Cancel"])
	elif _mode=="project_replace":
		_buttons.clear()
		var current:String=hives[_project_id].get("project","") if _project_id>=0 and _project_id<hives.size() else ""
		var count:=int(hives[_project_id].units) if _project_id>=0 and _project_id<hives.size() else 0
		var words:="Hive %d: replace %s with %s?\nThis removes the old project and spends 12 resident bees. You have %d. %s\nFlights already in the air keep their speed." % [_project_id+1,current.capitalize(),_pending_project.capitalize(),count,"Not enough yet; return to the garden to grow or reinforce." if count<12 else "You can repair a mistaken choice at any time."]
		_panel("Replace this project?",words,["project_replace_no","project_replace_yes"],["Keep current","Replace · 12 bees"])

	elif _mode=="confirm":
		_buttons.clear()
		_panel("Return the garden?","This match will end. Completed gardens and stars stay.",["confirm_no","confirm_yes"],["Keep playing","Concede"])
	elif _mode=="result":
		_buttons.clear()
		var won:=_result=="win"
		var words:=_why+"\nGoals %d/%d · Sends %d · Time %d:%02d" %[_goal_i,_goals.size(),_sends,int(_elapsed)/60,int(_elapsed)%60]
		if won:words+="\nStars %d/3" %_earned
		if won and _mission==_tour.size()-1:words+="\nThe whole tour is complete. Visit any garden again."
		words+="\n"+_save_notice
		var ids:=["replay","menu"]
		var labels:=["Replay","Garden menu"]
		if won and _mission>=0 and _mission+1<_tour.size():
			ids.push_front("next_round")
			labels.push_front("Next trial" if (_mission+1)%3!=0 else "Next garden")
		_panel("Garden complete!" if won else ("Garden settled" if _result=="draw" else "Another flight awaits"),words,ids,labels,Time.get_ticks_msec()>=_result_unlock_msec)
