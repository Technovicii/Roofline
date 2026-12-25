extends RefCounted
## Point-of-interest bearings, not paths. The runner can approach a roof from
## any side. A landmark pin temporarily overrides a task, then releases it.
const Keys = preload("res://game/keybindings.gd")
const Letters = preload("res://game/openstory/letters.gd")
const CLIENTS := ["coordinator","optional_npc","optional_npc2"]
const BRASS := Color("#ffd487")
const MINT := Color("#8de3bd")
const LILAC := Color("#d2b5ff")
const BLUE := Color("#92daf9")
var s
var book := {}
var show_nav := true
var panel := 0
var cur_page := 0
var pan := Vector2.ZERO
var zoom := 1.
var atlas_layer := 0
var keyboard_point := Vector2.INF
var _surveys := [{},{},{}]
var override := ""
var custom := Vector3.ZERO
var via := ""
var _other_access: Dictionary = {}
var alt := false
var _pinned_order: Array = [-1,-1,-1]
var _orders := [[-1,-1,-1],[-1,-1,-1],[-1,-1,-1]]
var _near_end: Array[int] = [0,0,0]

func bind(host) -> void:
	s = host
	_pinned_order=_orders[s.current]
	_near_end.fill(0)
	book = s.stage.get_meta("v64_guidebook",{})
	# An optional counterpart is a second entrance to one freely explorable
	# site, not an ordered waypoint. Merge once rather than every compass tick.
	_other_access.clear()
	for id in book:
		var hint: Dictionary = book[id]
		if not hint.has("alternate") or not hint.has("via"): continue
		var alt_note: Dictionary = hint.alternate
		if alt_note.has("via") and alt_note.has("via_name"):
			_other_access[id] = hint.merged(alt_note,true)
	panel = 0
	cur_page = 0
	var last: Dictionary = _surveys[s.current]
	zoom = last.get("zoom",1.)
	pan = last.get("pan",Vector2.ZERO)
	atlas_layer = last.get("layer",0)
	keyboard_point = last.get("keyboard",Vector2.INF)
	reset()

func clear_surveys() -> void:
	for pair: Array in _orders: pair.fill(-1)
	for each: Dictionary in _surveys: each.clear()

func remember_atlas(atlas: Control) -> void:
	zoom = atlas.zoom
	pan = atlas.pan
	atlas_layer = atlas.floor_view
	keyboard_point = atlas.key_position
	_surveys[s.current] = {"zoom":zoom,"pan":pan,"layer":atlas_layer,"keyboard":keyboard_point}

func reset() -> void:
	clear_mark()
	alt = false

# Clearing a temporary pinpoint must not discard the journal context,
# a preferred first repair, the player's map view or the compass setting.
func clear_mark() -> void:
	override = ""
	custom = Vector3.ZERO
	via = ""

func marked_id() -> String:
	return via if override=="@via" else override

func reached(id: String) -> void:
	if id!="" and marked_id()==id: clear_mark()

func advise(id: String) -> Dictionary:
	var primary: Dictionary = book.get(id,{})
	if not _other_access.has(id): return primary
	var mirror: Dictionary = _other_access[id]
	# Once explicitly pinned, use that entrance even after crossing the
	# bisector. The caption, plotted point and approach must remain together.
	var point: Vector3 = custom if override=="@via" and via==id else s.p.global_position
	var a: Vector3 = primary.via-point
	var b: Vector3 = mirror.via-point
	return mirror if b.x*b.x+b.z*b.z < a.x*a.x+a.z*a.z else primary

func current_task() -> int:
	return s._replay_job if s._replay_job>=0 else s.selected[s.current]

func both(i: int) -> bool:
	return (int(s.marks[s.current][i])&15)==8 and bool(s.data().tasks[i].get("unordered",false))

# A survey pointer, never a quest gate. Only accepted, still-unrepaired
# pairs can change suggestion. A 42m lead is needed on both sides: walking
# back across the midline or turning in place cannot oscillate the pointer.
func _prefer_second(i: int) -> bool:
	if _pinned_order[i]>=0:
		alt=_pinned_order[i]==1
		return alt
	if override=="" and is_instance_valid(s.stage):
		var at:Vector3=s.p.global_position
		var pair:Array=s.TASK_POINTS[i]
		var a:Vector3=s.stage.anchors.get(pair[0],Vector3.INF)
		var b:Vector3=s.stage.anchors.get(pair[1],Vector3.INF)
		if a.is_finite() and b.is_finite():
			var difference:=at.distance_to(a)-at.distance_to(b)
			if difference>42.: _near_end[i]=1
			elif difference< -42.: _near_end[i]=0
	alt=_near_end[i]==1
	return alt

func fixed_order(i: int) -> bool:
	return _pinned_order[i]>=0

func choose_other() -> void:
	var i:=current_task()
	if not both(i):return
	var previous:=_prefer_second(i)
	clear_mark()
	_pinned_order[i]=0 if previous else 1
	alt=not previous

func resume_nearest() -> void:
	var i:=current_task()
	if not both(i):return
	_pinned_order[i]=-1
	_prefer_second(i)

func destination(i: int) -> String:
	if i==s._replay_job: return s.TASK_POINTS[i][s._replay_step]
	var taken := int(s.marks[s.current][i])
	if taken&s.DONE: return ""
	if not taken&s.OPEN: return CLIENTS[i]
	return s.TASK_POINTS[i][1 if taken&s.A or (i==current_task() and both(i) and _prefer_second(i)) else 0]

func current() -> String:
	if override!="": return override
	if panel==2 and s.trials.active>=0:
		return s.trials.bearing(s)
	return destination(current_task())

func current_position(id: String) -> Vector3:
	return custom if id.begins_with("@") else s.stage.anchors.get(id,Vector3.ZERO)

func title(id: String) -> String:
	if id=="@pin": return "自由标记"
	if id=="@via": return str(advise(via).get("via_name","接近点"))
	if id=="exit": return "换乘点"
	if id=="lookout": return s.VISTAS[s.current][0]
	if s._is_observation(id): return str(s.views()[id][0])
	if id=="return_parcels": return "告示板前的物资"
	if s.trials.PLACES.has(id): return s.trials.PLACES[id]
	if s.trials.street.NAMES.has(id): return s.trials.street.NAMES[id]
	if s.data().npcs.has(id): return str(s.data().npcs[id].name)
	if Letters.slot(id)>=0: return Letters.NAMES[s.current][Letters.slot(id)]
	if advise(id).has("landmark"): return str(advise(id).landmark)
	var i: int = s._task_index(id)
	if i>=0: return str(s.data().tasks[i].a_name if id.ends_with("_a") else s.data().tasks[i].b_name)
	return str(s.LANDMARKS[s.current].get(id,""))

func caption(id: String) -> String:
	if id=="@pin": return "自由探索"
	if id=="lookout" or s._is_observation(id): return "街景记忆"
	if id=="@via": return "靠近后回到目标"
	if id in CLIENTS:
		return "回访" if int(s.marks[s.current][CLIENTS.find(id)])&s.DONE else "交谈"
	if s.data().npcs.has(id):
		if Letters.pending(s,Letters.RESIDENTS.find(id)): return "交回执"
		return str(s.data().npcs[id].role)
	if id in s.trials.PLACES or id in s.trials.street.NAMES: return "街坊挑战"
	if Letters.slot(id)>=0: return "重读回执" if Letters.carried(s,Letters.slot(id)) else "取回回执"
	var i: int = s._task_index(id)
	if i>=0: return s.job_action(i,id)
	return "街区地标"

func focus(id: String, at: Vector3) -> void:
	if not at.is_finite(): return
	if id=="@via":
		pin_access()
		return
	if id!="@pin" and not s.stage.anchors.has(id): return
	override = id
	custom = at
	via = ""
	show_nav = true

func pin_access() -> void:
	var id := current()
	if id=="@via": return
	var hint := advise(id)
	if not hint.has("via"): return
	override = "@via"
	via = id
	custom = hint.via
	show_nav = true

func _release_pin() -> void:
	if override not in ["@pin","@via"]: return
	var gap: Vector3 = custom-s.p.global_position
	if Vector2(gap.x,gap.z).length()>3.1 or (override=="@via" and absf(gap.y)>1.8): return
	override = via if override=="@via" and via!=destination(current_task()) else ""
	via = ""

func guide() -> void:
	_release_pin()
	var id := current()
	var widget: Control = s.ui.compass
	widget.visible = not s._clean and show_nav and id!="" and (id.begins_with("@") or s.stage.anchors.has(id))
	if not widget.visible: return
	var tint := BRASS
	if Letters.slot(id)>=0: tint = LILAC
	elif id.begins_with("@"): tint = BLUE
	elif s._task_index(id)>0 or id in CLIENTS.slice(1): tint = MINT
	var name := title(id)
	if id in CLIENTS and not int(s.marks[s.current][CLIENTS.find(id)])&s.OPEN: name = "拜访"+name
	widget.follow(s.p,id,name,current_position(id),caption(id),id==s._near,tint,advise(id).get("via",Vector3.INF))

func movement(id: String) -> String:
	match str(advise(id).get("skill","")):
		"glide": return "按住 %s 展翼，松手收翼。橙色 V 提醒减速，按 %s。临落地按住 %s 接滑铲。"%[Keys.caption("jump"),Keys.caption("back"),Keys.caption("crouch")]
		"climb": return "%s 抓住边缘，松开跳跃再按 %s 上爬。"%[Keys.caption("grab"),Keys.caption("jump")]
		"slide": return "压低身体穿过低矮的开口。"
		"jump","vault": return "助跑接近边沿，按 %s 起跳。"%Keys.caption("jump")
	return ""

func _append(out: Array[Dictionary], used: Dictionary, id: String, kind: String, name_override := "") -> void:
	if id=="" or used.has(id) or (not id.begins_with("@") and not s.stage.anchors.has(id)): return
	var spot: Vector3 = advise(current()).get("via",custom) if id=="@via" else current_position(id)
	out.append({"id":id,"kind":kind,"label":title(id) if name_override=="" else name_override,"position":spot})
	used[id] = true

func map_pins() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var used := {}
	var i := current_task()
	if override!="": _append(out,used,override,"pin")
	if panel==1:
		for view_id in s.views(): _append(out,used,str(view_id),"place")
		var seek: bool = s.letters_known(cur_page) and not int(s.found_mail[s.current])&(1<<cur_page)
		_append(out,used,Letters.key(cur_page) if seek else Letters.RESIDENTS[cur_page],"mail")
	elif panel==2:
		var goals: Array = s.trials.chart_points(s)
		if goals.is_empty(): goals = [s.trials.IDS[s.trials.page]]
		for id in goals: _append(out,used,id,"trial")
	else:
		_append(out,used,destination(i),"goal")
		if both(i): _append(out,used,s.TASK_POINTS[i][0 if alt else 1],"other")
	var clue := advise(current())
	if clue.has("via"): _append(out,used,"@via","via",str(clue.get("via_name","接近点")))
	for j in 3:
		if s.letters_known(j) and not int(s.found_mail[s.current])&(1<<j): _append(out,used,Letters.key(j),"mail")
		if j!=i or panel!=0:
			_append(out,used,destination(j),"job" if int(s.marks[s.current][j])&s.OPEN else "client")
	for id in s.LANDMARKS[s.current]:
		_append(out,used,id,"place",str(s.LANDMARKS[s.current][id]))
	for id in ["exit","lookout","return_parcels"]: _append(out,used,id,"place")
	for id in s.NPCS:
		if s.data().npcs.has(id): _append(out,used,id,"actor")
	return out
