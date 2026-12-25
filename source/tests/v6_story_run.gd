extends SceneTree
## Full V6.1 journey from the user's F5 entry point. No writes to player
## transforms, speed, progress or the game clock. --high takes the cyan
## roofs instead of the ochre passage; --east selects the archive rescue.
## Ticks are 60 Hz; recorded states come from the real capsule controller.
## --walk: Shift stays off. --delay-m=-0.68 / --bias-m=0.48: stress margins.
## --backtrack: native display only. Turn using the mouse, collect witnesses
## in reverse order and return over the same six roofs without using Tab.
var game
var d
var p
var pressed := {}
var plan: Array = []
var next := 0
var tag := ""
var started := 0
var elapsed := 0.
var meters := 0.
var interactions := 0
var east := false
var high := false
var hooked := false
var deployed := false
var hold_until := -1.
var grip_until := -1.
var last_z := 0.
var held := 0
var action_log := {}
var highest := 0.
var tracing := false
var walking := false
var cross_back := false
var direction := 1
var return_trip := 0
var way_bias := 0.
var delay_m := 0.
var all_faults := 0

func _turn(to: int) -> void:
	var event := InputEventMouseMotion.new()
	event.relative=Vector2((PI if to<0 else -PI)/p.sensitivity,0.)
	event.screen_relative=event.relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	direction=to
	return_trip += 1
	print("TURN ",return_trip," at ",p.position," yaw=",p.yaw," cursor=",Input.mouse_mode)
	held=0
	last_z=-p.position.z
	next=0
	hold_until=-1.
	grip_until=-1.
	_key(KEY_E,false)
	_key(KEY_C,false)
	_key(KEY_SPACE,false)
	# The original roofs are meant to work in both directions. This
	# reverse itinerary intentionally never asks for journal shortcuts.
	if to==-1:
		plan=[]
		for a in [
			[240,0.,""],[234,-2.25,""],[230.32,-2.25,"jump"],[223.65,-2.25,""],[220.72,-2.25,"jump"],[213.03,-2.25,"slide"],[206,-2.25,""],
			[194,2.25,""],[192.81,2.25,"vault"],[189,2.25,""],[186.16,2.25,"jump"],[180.12,2.25,""],[166,2.25,""],
			[154,-1.41,""],[149.0,-1.1,""],[148.44,-.81,"jump"],[141.,1.06,""],[138.3,1.06,""],[137.44,.65,"jump"],[130.45,-1.25,""],[126,-1.48,""],
			[114,-2.25,""],[112.02,-2.25,"jump"],[104.6,-2.25,""],[102.24,-2.25,"slide"],[96,-2.25,""],[86,-2.25,""],
			[74,2.25,""],[72.24,2.25,"vault"],[68.5,2.25,""],[62.65,2.25,"jump"],[56.16,2.25,""],[53.05,2.25,"vault"],[46,2.25,""],
			[34,2.2,""],[30.99,2.2,"jump"],[23.78,2.2,"jump"],[15.65,2.2,"jump"],[6,2.2,""],[0,0.,""]]:
			plan.append([240.-float(a[0]),a[1],0.,a[2]])
	else:
		plan=d.stage.route_path(false)
		started=Engine.get_physics_frames()

func _initialize() -> void:
	_run.call_deferred()

func _key(k: Key, down: bool) -> void:
	if pressed.get(k,false)==down: return
	pressed[k] = down
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.shift_pressed = down and k==KEY_SHIFT
	e.ctrl_pressed = down and k==KEY_CTRL
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _observe(label: String) -> void:
	action_log[label] = int(action_log.get(label,0))+1
	if tracing: print(" • ",snappedf(-p.position.z,.01)," ",label," ",p.position)

func _plan() -> void:
	var upper := east if d.stage.location==4 and d.chapter==7 else high
	plan = d.stage.route_path(upper)
	next = 0
	started = Engine.get_physics_frames()
	hold_until=-1.
	grip_until=-1.
	last_z=-p.position.z
	held=0
	print("RUN ",tag," district=",d.stage.location," upper=",upper," waymarks=",plan.size()," active_boxes=",d.stage.bodies.size())

func _mark(at: Array) -> void:
	var z := float(at[0])+delay_m
	if tracing: print(" > ",at," ",p.state," ",p.position," ",p.velocity)
	match at[3]:
		"jump":
			_key(KEY_C,false)
			_tap(KEY_SPACE)
		"climb","vault":
			_key(KEY_C,false)
			grip_until=z+3.3
			_key(KEY_E,true)
		"slide":
			_key(KEY_C,true)
			hold_until=z+4.15
		"glide":
			_key(KEY_SPACE,true)
		"hook":
			if d.stage.bridge_down:
				_tap(KEY_G)
				hooked=d.stage.reel>0.
				_key(KEY_SPACE,true)
		"release": _key(KEY_SPACE,false)

func _drive() -> void:
	var spot: String = "%d.%d"%[d.chapter,d.part]
	if tag!=spot:
		tag = spot
		_plan()
	var z: float = -p.position.z
	if cross_back and d.chapter==1:
		if return_trip==0 and z>238.7: _turn(-1)
		elif return_trip==1 and z<2.: _turn(1)
	if direction<0: z=240.-z
	var near := 1
	var look: float = z + clampf(-p.velocity.z*.080*direction,.18,.76)
	while near<plan.size()-1 and plan[near][0]<look: near+=1
	var a: Array=plan[near-1]
	var b: Array=plan[near]
	var t := clampf((look-float(a[0]))/maxf(.001,float(b[0])-float(a[0])),0.,1.)
	var dx: float = direction*(way_bias+lerpf(a[1],b[1],t)-p.position.x-p.velocity.x*.082)
	_key(KEY_W,true)
	_key(KEY_SHIFT,not p.sprint_enabled() and not walking)
	_key(KEY_A,dx<-.16)
	_key(KEY_D,dx>.16)
	while next<plan.size() and plan[next][0]+delay_m<=z:
		_mark(plan[next])
		next+=1
	if pressed.get(KEY_C,false) and z>hold_until: _key(KEY_C,false)
	if pressed.get(KEY_E,false) and (z>grip_until or p.state in ["hang","climb","vault"]): _key(KEY_E,false)
	if p.state=="hang" and p._hang_time>.11: _key(KEY_SPACE,true)
	elif p.state=="climb": _key(KEY_SPACE,false)
	if d.stage.bridge_down and d.stage.soaring and z>=209.: deployed=true
	if d.available>=0 and not (d.chapter==1 and cross_back and return_trip==0):
		interactions += 1
		_tap(KEY_ENTER)
	if tracing and Engine.get_physics_frames()%220==0:
		print("  @",roundi(z)," / ",p.state," x=",snappedf(p.position.x,.1)," next=",next)
	highest=maxf(highest,p.position.y)
	if absf(last_z-z)<.0001:held+=1
	else:held=0
	last_z=z

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--delay-m="): delay_m=arg.get_slice("=",1).to_float()
		if arg.begins_with("--bias-m="): way_bias=arg.get_slice("=",1).to_float()
	walking="--walk" in args
	cross_back = "--backtrack" in args
	if cross_back and DisplayServer.get_name()=="headless":
		print("Use a native window (can disable rendering) for --backtrack: headless cannot capture mouse.")
		quit(2)
		return
	east = "--east" in args
	high = "--high" in args
	tracing = "--trace" in args
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v61-story-run-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	for i in 4: await physics_frame
	p = game.player
	d = game.story
	p.action_performed.connect(_observe)
	_tap(KEY_F5)
	for i in 4: await physics_frame
	if not d.active or d.flow!="shelf":
		quit(2)
		return
	var last := Vector3.ZERO
	for frame in 66000:
		if d.flow!="play":
			for k in [KEY_W,KEY_A,KEY_D,KEY_C,KEY_SHIFT,KEY_E,KEY_SPACE]: _key(k,false)
			if d.flow=="finish":
				print("FINISH ",d.chapter," falls=",d.faults," journal=",d.done," personal=",d.race_best)
				all_faults+=d.faults
				if d.chapter==9: break
			_tap(KEY_2 if east and d.flow=="fork" else KEY_ENTER)
			for i in 2: await physics_frame
			last = p.position
			continue
		if d.faults>0 or held>128 or (Engine.get_physics_frames()-started>(8700 if cross_back and d.chapter==1 else 6600) and tag=="%d.%d"%[d.chapter,d.part]):
			print("STOP ",tag," current=",p.position," previous=",last," state=",p.state," slot=",d.near_slot," remaining=",plan.slice(next,mini(next+4,plan.size()))," falls=",d.faults)
			break
		var moved: float = last.distance_to(p.position)
		if moved<.6: meters+=moved
		last=p.position
		elapsed+=1./60.
		_drive()
		await physics_frame
	var ok: bool = hooked and deployed and d.unlocked==10 and d.flow=="finish" and d.saved_residents==7 and d.favors==31 and all_faults==0 and d.branch==int(east) and (not cross_back or return_trip==2) and action_log.get("攀上屋顶",0)>0 and action_log.get("撑跃",0)>0
	print("STORY_RUN result=",ok," hook=",hooked," wings=",deployed," branch=",d.branch," high=",high," walking=",walking," turns=",return_trip," elapsed=",elapsed," meters=",meters," highest=",highest," actions=",action_log," stops=",interactions," unlock=",d.unlocked)
	for k in [KEY_W,KEY_A,KEY_D,KEY_C,KEY_SHIFT,KEY_SPACE,KEY_E]: _key(k,false)
	game._show_menu()
	for i in 4: await physics_frame
	quit(0 if ok else 1)
