extends SceneTree
const STAGE := preload("res://game/openstory/stage.gd")
const PLAYER := preload("res://game/player.gd")
const KEYS := preload("res://game/keybindings.gd")
var w
var p
var held := {}
var flags := []
var errors := 0
var checks := 0
var actions := {}
var meters := 0.
var mouse := false
var observed := {}
func _initialize() -> void: _run.call_deferred()
func _key(code: Key, down: bool) -> void:
	if held.get(code,false)==down: return
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	held[code]=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _release() -> void:
	for code in held: _key(code,false)
func _f(n: int) -> void:
	for k in n: await physics_frame
func _test(result: bool, label:String) -> void:
	print("PASS " if result else "FAIL ",label)
	checks+=1
	if not result: errors+=1
func _act(label: String) -> void:
	actions[label]=int(actions.get(label,0))+1
	if "trace" in flags:print("  EVENT ",label," @",p.position)
func _aim(dir:Vector3) -> void:
	var yaw:=atan2(-dir.x,-dir.z)
	if mouse:
		var event:=InputEventMouseMotion.new()
		event.screen_relative=Vector2(-angle_difference(p.yaw,yaw)/p.sensitivity,0)
		event.relative=event.screen_relative
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		# Headless builds have no pointer. Set only the aim angle.
		p.yaw=yaw
		p.aim.rotation.y=yaw
func _ray(a: Vector3,b: Vector3) -> Dictionary:
	var test := PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(test)
func _surface(v:Vector3)->float:
	var hit:=_ray(v+Vector3.UP*.35,v-Vector3.UP*.41)
	return hit.position.y if not hit.is_empty() else -20.
func _route(title:String,start:Vector3,goals:Array,fast:bool) -> void:
	_release()
	p.respawn(start+Vector3.UP*.055,Vector3.FORWARD)
	await _f(15)
	var walked:=0.
	var prev:Vector3=p.position
	var got:=[]
	var success:=true
	for goal in goals:
		var aim:Vector3=goal if goal is Vector3 else w.anchors[goal]
		var needed:Vector3=aim-p.position
		var dist:=Vector2(needed.x,needed.z).length()
		var dir:=Vector3(needed.x,0,needed.z).normalized()
		var reached:=false
		var cooldown:=0
		var press:=0
		var hold:=0
		var sliding:=false
		var stagnant:=0
		var previous:Vector3=p.position
		var state: String=""
		var begin:Vector3=p.position
		_aim(dir)
		await _f(2)
		_key(KEY_W,true)
		_key(KEY_SHIFT,fast)
		for i in int(250+14.*dist):
			await physics_frame
			var pos:Vector3=p.position
			var delta:Vector3=aim-pos
			walked+=pos.distance_to(prev)
			prev=pos
			var left:float=delta.dot(dir)
			if "trace" in flags and (p.state!=state or i%36==0): print("STEP ",title," #",got.size()," ",i," pos=",pos," ->",aim," state=",p.state," remaining=%.2f"%left)
			state=p.state
			var busy:bool=p.state in ["hang","climb","vault"]
			if not busy and p.is_on_floor() and absf(pos.y-aim.y)<.16 and left<(.97 if fast else .49):
				_release()
				await _f(17)
				reached=p.position.distance_to(aim)<1.38 and p.is_on_floor()
				if reached:got.append(goal)
				if reached and goal is String: observed[goal]=true
				break
			if left< -1.5 or pos.y<minf(begin.y,aim.y)-2.3: break
			if previous.distance_to(pos)<.002:stagnant+=1
			else:stagnant=0
			if stagnant>65:break
			previous=pos
			cooldown=maxi(cooldown-1,0)
			press=maxi(press-1,0)
			hold=maxi(hold-1,0)
			if p.state=="hang" and cooldown==0:
				press=2;cooldown=11
			elif busy:
				hold=0
			elif p.is_on_floor():
				var head:=_ray(pos+Vector3.UP*1.48,pos+Vector3.UP*1.48+dir*2.)
				var chest:=_ray(pos+Vector3.UP*.5,pos+Vector3.UP*.5+dir*1.32)
				var above:=_ray(pos+Vector3.UP*.46,pos+Vector3.UP*1.76)
				sliding=(not head.is_empty() and chest.is_empty() and "shutter" in title) or not above.is_empty()
				var look:=1.04 if fast else .59
				if fast and title=="Marquee return" and goal is String and goal=="optional_a":look=4.26
				if not sliding and not chest.is_empty() and cooldown==0:
					hold=14
				elif not sliding and _surface(pos+dir*look)<pos.y-.6 and left>2.2 and cooldown==0 and hold==0:
					var landing:=_ray(pos+dir*(look+.21)+Vector3.UP*.19,pos+dir*(look+.21)-Vector3.UP*2.23)
					if landing.is_empty():
						press=2;cooldown=11
			_key(KEY_C,sliding)
			_key(KEY_SPACE,press>0)
			_key(KEY_E,hold>0)
		_release()
		if not reached:
			print("FAIL_STEP ",title," speed=","fast" if fast else "normal"," got=",got," start=",begin," goal=",goal," here=",p.position," state=",p.state)
			success=false
			break
	meters+=walked
	_test(success,title+" "+("Shift" if fast else "W")+" (%.1f m)"%walked)
	await _f(5)
func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	mouse="mouse" in flags
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	var ok:bool=w.build(2,{})
	w.apply_results([0,0,0])
	p=PLAYER.new()
	root.add_child(p)
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	if mouse: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	await _f(7)
	print("Shapes=",w._static.get_child_count()," map=",w.atlas.size()," tags=",w.anchors.size()," outcomes=",[w.outcomes[0].size(),w.outcomes[1].size(),w.outcomes[2].size()])
	_test(ok and w._static.get_child_count()>218 and w.anchors.size()==15,"Imported physical district")
	for tag in w.anchors:
		var at:Vector3=w.anchors[tag]
		_test(absf(_surface(at)-at.y)<.05 and p._can_fit(at+Vector3.UP*.054,1.78),"Support + clearance: "+tag)
	var spawn:Vector3=w.anchors.spawn
	for i in 3:
		var t=w.outcomes[i][0]
		var flags_on:=[0,0,0]
		flags_on[i]=4
		var valid:bool=t.name==("Restored"+str(i)) and not t.visible
		w.apply_results(flags_on)
		await _f(3)
		for j in 3: valid=valid and (w.outcomes[j][0].visible==(j==i))
		valid=valid and ((_surface(Vector3(-46,5.175,-29.5))>5.)==(i==0))
		w.apply_results([0,0,0])
		await _f(3)
		_test(valid and not t.visible,"Reversible physical outcome "+str(i))
	for fast in [false,true]:
		if not "short" in flags:
			await _route("West signal",spawn,[Vector3(0,0,16),Vector3(-16,0,16),Vector3(-16,5,-10),Vector3(-52,5.6,-10),"task_a"],fast)
			await _route("West return",Vector3(-52,7.4,-21),[Vector3(-52,5.6,-10),Vector3(-16,5,-10),Vector3(-16,0,14)],fast)
			await _route("East clock",spawn,[Vector3(0,0,16),Vector3(16,0,16),Vector3(16,5.15,-12),Vector3(35,5.15,-12),Vector3(35,6.75,-21),"task_b"],fast)
			await _route("East return",Vector3(35,8.95,-34),[Vector3(35,7.05,-28),Vector3(35,6.75,-19),Vector3(35,5.15,-12),Vector3(16,5.15,-12),Vector3(16,0,16)],fast)
			await _route("North relay",Vector3(-51,0,-58),["task_a"],fast)
			await _route("Overpass",Vector3(16,0,16),[Vector3(16,5.15,-21),Vector3(16,5.95,-32.5),"optional2_b"],fast)
			await _route("Roof to shutter",Vector3(-35.5,5,-22),[Vector3(-35.5,5.95,-35.5),Vector3(-22,5.95,-32.5)],fast)
			await _route("shutter-under",Vector3(-22,5.95,-32.5),["optional2_b"],fast)
			await _route("Train medicine",spawn,[Vector3(0,0,16),Vector3(-9.5,0,16),"optional_a"],fast)
			await _route("Clinic",spawn,[Vector3(0,0,48),Vector3(-22,0,48),Vector3(-22,0,54.25),Vector3(-28,0,54.25),Vector3(-28,4.5,35),"optional_b"],fast)
			await _route("Post",spawn,[Vector3(0,0,48),Vector3(15,0,48),Vector3(15,0,54.25),Vector3(22,0,54.25),Vector3(22,4.95,31),Vector3(36,5.6,31),"optional2_a"],fast)
			await _route("Under city",spawn,["coordinator",Vector3(0,0,23),"contact",Vector3(0,0,-48),"local1"],fast)
		await _route("Marquee",spawn,[Vector3(0,0,16),Vector3(16,0,16),Vector3(16,5.15,-21),Vector3(16,5.95,-32.5),Vector3(0,5.95,-32.5),Vector3(0,4.8,-16),"lookout"],fast)
		await _route("Clinic via train",spawn,[Vector3(0,0,16),Vector3(-9.5,0,16),"optional_a",Vector3(-9.5,0,28),Vector3(0,0,28),Vector3(0,0,48),Vector3(-22,0,48),Vector3(-22,0,54.25),Vector3(-28,0,54.25),Vector3(-28,4.5,35),"optional_b"],fast)
		await _route("Marquee return",w.anchors.lookout,[Vector3(0,4.8,-14.66),"optional_a"],fast)
		var approach:=["coordinator",Vector3(0,0,16)]
		var west:=[Vector3(-16,0,16),Vector3(-16,5,-10),Vector3(-52,5.6,-10),"task_a"]
		var east:=[Vector3(16,0,16),Vector3(16,5.15,-12),Vector3(35,5.15,-12),Vector3(35,6.75,-21),"task_b"]
		var north:=[Vector3(-52,5.6,-10),Vector3(-35.5,5,-10),Vector3(-35.5,5,-22),Vector3(-35.5,5.95,-35.5),Vector3(-22,5.95,-32.5),Vector3(16,5.95,-32.5)]
		var south:=[Vector3(35,7.05,-28),Vector3(35,6.75,-19),Vector3(35,5.15,-12),Vector3(16,5.15,-12),Vector3(16,0,16)]
		await _route("West then East via shutter",spawn,approach+west+north+east.slice(1),fast)
		await _route("East then West via concourse",spawn,approach+east+south+west,fast)
		await _route("Staff",spawn,["coordinator",Vector3(-1.6,0,26),"local2",Vector3(-22,0,26),Vector3(-22,0,1.5),"optional_npc"],fast)
		await _route("Station Exit",spawn,["exit",Vector3(22,0,31),"optional_npc2"],fast)
		w.apply_results([4,4,4])
		await _f(4)
		await _route("Shortcut",Vector3(-46,4.75,-33),[Vector3(-46,5.6,-23)],fast)
		w.apply_results([0,0,0])
		await _f(4)
	_test(checks==(35 if "short" in flags else 59),"All runs accounted for")
	if not "short" in flags:
		_test(observed.size()==14,"Reached every landmark from a connected surface")
	print("TOTAL ",checks-errors,"/",checks," aim_mouse=",mouse," distance=%.1f"%meters," m events=",actions," reached=",observed.keys())
	w.queue_free()
	p.queue_free()
	await _f(5)
	quit(int(errors>0))
