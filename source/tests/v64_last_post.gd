extends "res://tests/v64_harbor_case.gd"
## A single fresh application, harbour → station → market. No scripted
## stage grants, respawns, waypoint warps, flags or character changes.
## Keypresses drive the game; under headless only mouse aim is simulated
## with yaw. UI link names are used to focus the same in-game buttons.
const Rail = preload("res://tests/v64_station_walk.gd")
const Town = preload("res://tests/v64_market_walk.gd")
var city_order:=[1,2,0]
var travelled:=0.
var _prev:=Vector3.INF
var _area:=-1

func _key(code:Key,down:bool) -> void:
	# The stock preference is tap-to-toggle. Do not switch sprint off at
	# each bend, and do not change the player's chosen preference here.
	if code==KEY_SHIFT and down and p._toggle_sprint and p.sprint_enabled(): return
	super._key(code,down)

func _watch_step() -> void:
	if s==null or s.flow!="play" or not is_instance_valid(p):
		_prev=Vector3.INF
		return
	var x:Vector3=p.global_position
	if _prev.is_finite() and _area==s.current:
		var dist:=x.distance_to(_prev)
		if dist>1.9 and not stopped:
			_test(false,"unexpected displacement at "+str(x)+" from "+str(_prev))
			stopped=true
		travelled+=dist
	_prev=x
	_area=s.current

func _ok(value:bool,msg:String) -> bool:
	_test(value,msg)
	if not value: stopped=true
	return value

func _choose(part:String,accessible:=false,delay:=14) -> bool:
	await _f(17)
	if stopped:return false
	for item:Button in s.ui.screen.find_children("*","Button",true,false):
		var text:String=item.accessibility_name if accessible else item.text
		if text.contains(part) and item.is_visible_in_tree():
			item.grab_focus()
			await _tap(KEY_ENTER,delay)
			return true
	return _ok(false,"no choice "+part+" at "+str(s.flow))

func _travel_via_journal(d:int,first:bool) -> void:
	if stopped:return
	if first:
		await _tap(KEY_F5,16)
	else:
		await _tap(KEY_TAB,19)
		if not _ok(s.flow=="journal","opened journal, not a scripted map switch"): return
		if not await _choose("三个街区"): return
	if not _ok(s.flow=="shelf","district cards accessible"): return
	if not await _choose(str(s.districts[d].name),true,10):return
	for i in 980:
		if s.flow=="play":break
		await physics_frame
	if not _ok(s.flow=="play" and s.current==d,"arrive "+str(d)):return
	w=s.stage
	await _f(55)
	_ok(s.feet_planted() and p.position.distance_to(w.anchors.spawn)<.3,"starts at district entrance")

func _assign(id:String) -> void:
	if stopped:return
	if id=="coordinator":await _leg(id)
	else:await _f(11)
	if stopped:return
	if not _ok(s._near==id,"actual "+id+" in reach at "+str(p.position)):return
	await _tap(KEY_ENTER,20)
	if id=="task_b":
		if not _ok(s.flow=="console","terminal "+str(s.current)):return
		if s.current==2:
			for event in [KEY_UP,KEY_RIGHT,KEY_UP,KEY_UP,KEY_RIGHT,KEY_UP]:
				await _tap(event,3)
		else:
			for i in 16:await _tap(KEY_RIGHT,2)
		if not _ok(s.console.ready_now(),"device aligned"):return
		await _tap(KEY_ENTER,18)
	if not _ok(s.flow=="dialog","dialog opened"):return
	await _tap(KEY_ENTER if id=="coordinator" else KEY_ESCAPE,17)
	_ok(s.flow=="play","resume freely")

func _roofs(path:Array,rail:bool) -> void:
	for row in path:
		if stopped:return
		if row is String:
			await _assign(row)
			continue
		var at:=Vector3(row[0],row[2],-row[1])
		var delta:Vector3=at-p.position
		delta.y=0.
		if delta.length()<.6 and absf(at.y-p.position.y)<.21:continue
		var axis:=delta.normalized()
		_aim(axis)
		await _f(1)
		var opt:Dictionary=row[3] if rail and row.size()>3 else {}
		var jump:float=opt.get("jump",0.) if rail else (float(row[3]) if row.size()>3 else 0.)
		var grip:float=opt.get("grip",0.) if rail else (float(row[4]) if row.size()>4 else 0.)
		var wing:float=opt.get("wing",0.) if rail else (float(row[5]) if row.size()>5 else 0.)
		var slide:float=opt.get("slide",0.) if rail else (float(row[6]) if row.size()>6 else 0.)
		var stop:float=1.13 if rail else (1.12 if row.size()<8 else float(row[7]))
		var jumped:=false
		var hold:=0
		var hangs:=0
		var hit:=false
		var flying:=false
		_key(KEY_W,true)
		_key(KEY_SHIFT,true)
		for t in 280+int(delta.length()*15):
			await physics_frame
			if stopped:break
			var here:Vector3=p.position
			var left:float=(at-here).dot(axis)
			var ground:bool=p.is_on_floor()
			if "trace" in flags and t%24==0:print("roof ",at," at ",here," gap ",left," ",p.state)
			if ground and absf(here.y-at.y)<.267 and left<stop and left> -1.8 and p.state not in ["vault","slide","hang","climb"]:
				hit=true
				break
			if left< -4. or here.y< -2.7:break
			if ground and not jumped and jump>0 and left<jump:
				jumped=true
				hold=3 if rail else 2
				flying=wing>0.
			if p.state=="hang":
				hangs+=1
				flying=false
				if hangs%11==0:hold=2
			else:hangs=0
			var busy:bool=p.state in ["vault","climb","hang"]
			_key(KEY_E,not busy and grip>0. and left<grip)
			_key(KEY_C,slide>0. and left<slide and left>slide-5.4)
			_key(KEY_SPACE,hold>0 or (flying and not busy and left>wing))
			hold-=1
		_release()
		await _f(22)
		_ok(hit and p.position.distance_to(at)<2.20,"roof "+str(at)+" at "+str(p.position))

func _town_case() -> void:
	await _roofs([Town.THROUGH_MARKET[0]],false)
	if stopped:return
	if not _ok(s._near=="coordinator","registry clerk in reach"):return
	await _tap(KEY_ENTER,24)
	await _tap(KEY_ENTER,18)
	await _roofs(Town.THROUGH_MARKET.slice(1)+Town.BLUE_HALL+["task_a"]+Town.BELL+["task_b"],false)

func _walk_back() -> void:
	if stopped or s.current!=0:return
	# Glide to east avenue. This is one suggested return, not a quest route.
	var road:=[ [80,146,13.6], [91,105,0,38,0,10.8], [92,76.3,0], [92.1,30,0], [93,18,0], [93,-2,0], [80,-2,0], [65,0,0], [48,-1.4,0], [35,-1.4,0], [33,0,0], [8,0,0], [1.66,-2,0] ]
	await _roofs(road,false)
	if stopped:return
	if not _ok(s._near=="coordinator","returned to clerk on foot"):return
	await _tap(KEY_ENTER,18)
	if not _ok(s.flow=="dialog" and not s.home.checked_in,"reunion still optional"):return
	if not await _choose("我也平安",false,14):return
	_ok(s.home.checked_in and s.home.visited==1,"letter of safe return")
	await _tap(KEY_ESCAPE,18)
	_ok(s.flow=="play" and s.marks==[[15,0,0],[15,0,0],[15,0,0]],"no side tasks required")

func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://dispatch-run-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(24)
	p=game.player
	s=game.story
	p.action_performed.connect(_act)
	physics_frame.connect(_watch_step)
	if "stationfirst" in flags:city_order=[2,1,0]
	if "marketfirst" in flags:city_order=[0,2,1]
	for index in 3:
		if stopped:break
		var d:int=city_order[index]
		await _travel_via_journal(d,index==0)
		if stopped:break
		if d==1: await _main_case()
		elif d==2:await _roofs(Rail.START+Rail.WEST+Rail.INTERCHANGE+Rail.EAST,true)
		else:await _town_case()
		_ok(s.marks[d]==[15,0,0] and s.posted()==index+1,"one report at a time, no side requirements")
		print("DISPATCH district ",d," flags=",s.marks," travelled=",travelled)
	if not stopped:
		await _tap(KEY_TAB,20)
		if await _choose("听取回信"):
			_ok(s.flow=="ending" and not s.home.checked_in and s.posted()==3,"three answers accessible before any return")
			if await _choose("许遥"):
				await _f(52)
				_ok(s.flow=="play" and s.current==0 and s.nav.current()=="coordinator","optional return at runner's latest foothold")
	if "home" in flags and not stopped:await _walk_back()
	physics_frame.disconnect(_watch_step)
	_release()
	s.leave()
	await _f(6)
	game.queue_free()
	await _f(8)
	print("V64_LAST_POST %d/%d  %.2fm "%[checks-errors,checks,travelled],actions)
	quit(1 if errors or stopped else 0)
