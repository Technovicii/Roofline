extends SceneTree
## Isolated street contract. F5 enters the live mode; the fixture mounts one
## chapter and poses the avatar at each edge's first mark. From that point,
## only movement keys, not direct avatar or velocity writes, are permitted.
## The driver reads support and clearance from actual collision shapes.
## Use -- sprint for the Shift-toggle suite; no item or tether is used.
## Four entries + 78 directed streets; the opening two descents are
## one-way, the rest are checked both ways. This is not a continuous run.
var g
var d
var p
var area
var held := {}
var flags := []
var failures := 0
var total := 0
var acts := {}

func _initialize() -> void: _test.call_deferred()

func _key(code: Key,down: bool) -> void:
	if bool(held.get(code,false)) == down: return
	held[code] = down
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _press(code: Key) -> void:
	_key(code,true)
	_key(code,false)

func _free() -> void:
	for k in held.keys(): _key(k,false)

func _event(name: String) -> void:
	acts[name]=int(acts.get(name,0))+1

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var test := PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(test)

func _floor(a: Vector3) -> float:
	var hit:=_ray(a+Vector3.UP*.47,a-Vector3.UP*.53)
	return float(hit.position.y) if not hit.is_empty() else -30.

func _frame(n: int=1) -> void:
	for i in n: await physics_frame

func _say(prefix: String,where: String,dist: float=0.) -> void:
	print(prefix," ",where," dist=%.3f"%dist," pos=",p.position," vel=",p.velocity," state=",p.state," flow=",d.flow," faults=",d.faults," lab=",d.post)

func _assert(ok: bool,label: String) -> void:
	total+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func _run_road(i: int,j: int,shift: bool,tag: String) -> bool:
	_free()
	var first: Vector3=area.pos(i)
	var goal: Vector3=area.pos(j)
	var direct:=Vector3(goal.x-first.x,0,goal.z-first.z)
	var length:=direct.length()
	var forward:=direct.normalized()
	p.respawn(first+Vector3.UP*.045,forward)
	var original:int=d.faults
	d.before=p.position
	d.post=mini(i,6)
	await _frame(7)
	if "views" in flags: _say("AT",tag)
	var timeout:=800
	var last_state: String=""
	var progress:=0.
	var standing:=0
	var cool:=0
	var jump:=0
	var sliding:=false
	var edge:=.84 if not shift else 1.26
	var grip:=0
	if shift:_press(KEY_SHIFT)
	_key(KEY_W,true)
	for count in timeout:
		await physics_frame
		var here:Vector3=p.position
		var along:float=(here-first).dot(forward)
		if "trace" in flags and (count%10==0 or p.state!=last_state): _say("TRACE",tag,along)
		last_state=p.state
		if original!=d.faults or d.flow!="play" or here.y<minf(goal.y,first.y)-3.5: break
		if p.is_on_floor() and absf(here.y-goal.y)<.18 and absf(along-length)<1.985: return true
		if along>length+2.0: break
		if along>length-1.3 and p.is_on_floor(): _key(KEY_W,false)
		if absf(progress-along)<.011:standing+=1
		else: standing=0
		if standing>108: break
		progress=along
		cool=maxi(cool-1,0)
		jump=maxi(jump-1,0)
		grip=maxi(grip-1,0)
		if p.state=="hang" and cool==0:
			jump=2;cool=11
		elif p.is_on_floor() and p.state not in ["vault","climb"]:
			var low_vis:=_ray(here+Vector3.UP*.51,here+Vector3.UP*.51+forward*1.03)
			var high_vis:=_ray(here+Vector3.UP*1.49,here+Vector3.UP*1.49+forward*1.46)
			var gate:=_ray(here+Vector3.UP*.81,here+Vector3.UP*1.68)
			if not gate.is_empty() or (low_vis.is_empty() and not high_vis.is_empty() and _ray(here+Vector3.UP*.5,here+Vector3.UP*.5+forward*1.51).is_empty()):
				sliding=true
			else:
				sliding=false
				if not low_vis.is_empty() and cool==0:
					grip=19
					if "trace" in flags:_say("GRAB",tag,along)
				elif _floor(here+forward*edge)<here.y-.42 and cool==0 and grip==0:
					# Do not throw a needless extra sprint jump over a
					# solid 2 m drop right beside the destination.
					if along+9.5>length and not _ray(here+forward*edge+Vector3.UP*.25,here+forward*edge-Vector3.UP*2.16).is_empty():
						continue
					if "trace" in flags:_say("LEAP",tag,along)
					jump=2;cool=14
		_key(KEY_C,sliding)
		_key(KEY_E,grip>0)
		_key(KEY_SPACE,jump>0)
	_say("MISS",tag,progress)
	return false

func _test() -> void:
	flags = Array(OS.get_cmdline_user_args())
	g = load("res://main.tscn").instantiate()
	g._save_file="user://qa-urban-lanes-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _frame(6)
	_press(KEY_F5)
	await _frame(7)
	if not g.story_active():
		print("FAIL F5")
		quit(1)
		return
	d=g.story
	p=g.player
	area=d.stage.urban
	p.action_performed.connect(_event)
	d.unlocked=9
	for c in [0,1,6,7]:
		if "one" in flags and not str(c) in flags: continue
		d.start(c,true)
		await _frame(4)
		for i in 26:
			if d.flow!="talk":break
			_press(KEY_ENTER)
			await _frame(2)
		_assert(d.flow=="play" and area.active() and area.chapter==c,"entry and district %d"%c)
		if failures>0 and not area.active():break
		if c==1:
			# Isolate all three revised routes. v62_urban_switches.gd
			# verifies the live interview actions, no mask fixture.
			d.done=7
			area.sync_state()
			await _frame(3)
		var roads: Array=area.edges()
		print("DISTRICT ",c," links=",roads," shapes=",d.stage.bodies.size())
		for section in roads:
			for rev in 2:
				if c==0 and rev==1 and section[0]<2: continue
				var i: int=section[rev]
				var j: int=section[1-rev]
				var tag:="%d/%d>%d"%[c,i,j]
				if "pick" in flags and not (tag in flags):continue
				var clear:bool=await _run_road(i,j,"sprint" in flags,tag)
				_assert(clear,tag)
				_free()
				await _frame(3)
	if is_instance_valid(g):g._show_menu()
	await _frame(3)
	print("URBAN_LINKS sprint=","sprint" in flags," ",total-failures,"/",total," events=",acts)
	quit(0 if failures==0 else 1)
