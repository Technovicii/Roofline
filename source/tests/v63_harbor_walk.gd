extends SceneTree
const Stage=preload("res://game/openstory/stage.gd")
const Cases=preload("res://game/openstory/cases.gd")
const Player=preload("res://game/player.gd")
const Keys=preload("res://game/keybindings.gd")
var s:Node3D
var p:CharacterBody3D
var events:={}
var held:={}
var checks:=0
var fails:=0
var trace:=false
var inspect:=false
func _initialize():
	run.call_deferred()
func frames(n:int):
	for i in n:await physics_frame
func hit(code:Key,on:bool):
	if held.get(code,false)==on: return
	held[code]=on
	var ev:=InputEventKey.new()
	ev.physical_keycode=code
	ev.keycode=code
	ev.pressed=on
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func clear():
	for k in held.keys():hit(k,false)
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",label)
func ray(a:Vector3,b:Vector3)->Dictionary:
	var r:=PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(r)
func test_anchor(id:String):
	var v:Vector3=s.anchors[id]
	var ground:=ray(v+Vector3.UP*.2,v-Vector3.UP*.1)
	var n:=0
	for q in range(8):
		var d:=Vector3(cos(q*PI/4.),0,sin(q*PI/4.))
		var candidate:=v+d*1.65
		var a:=ray(candidate+Vector3.UP*.26,candidate-Vector3.UP*.22)
		if a.is_empty(): continue
		if not p._can_fit(candidate+Vector3.UP*.08,1.78):continue
		if not ray(candidate+Vector3.UP*1.34,v+Vector3.UP*.48).is_empty():continue
		n+=1
	check(not ground.is_empty() and p._can_fit(v+Vector3.UP*.055,1.78) and n>=2,id+" approach %d/8"%n)
func act(label:String):
	events[label]=events.get(label,0)+1
func reach(label:String,start:Vector3,target:Vector3,sprint:bool,edge:float,grab:bool=false):
	clear()
	events.clear()
	var d:Vector3=(target-start)*Vector3(1,0,1)
	var u:=d.normalized()
	p.respawn(start+Vector3.UP*.055,u)
	await frames(9)
	var ok:=false
	var origin:Vector3=p.position
	if not p.is_on_floor() or abs(origin.y-start.y)>.14 or origin.distance_to(start)>.30:
		print("START ISSUES ",label, " ",p.position)
	hit(KEY_W,true)
	if sprint:hit(KEY_SHIFT,true)
	var old:=""
	var count:=0
	var took:=false
	var ashore:=false
	var intentional:=false
	var gapend:Vector3=Vector3.ZERO
	for i in 410:
		await physics_frame
		var pos:=p.position
		var remaining:float=(target-pos).dot(u)
		var done:=d.length()-remaining
		if trace and (old!=p.state or i%24==0):
			print(i," ",p.state, " position=",pos, " vel=",p.velocity, " dist=",done)
		old=p.state
		if p.is_on_floor() and absf(pos.y-target.y)<.19 and absf(remaining)<1.76:
			ok=true
			break
		if pos.y<minf(start.y,target.y)-1.7 or remaining< -1.85:break
		if i==3: hit(KEY_SHIFT,false)
		if edge>0 and done>=edge and not took:
			hit(KEY_SPACE,true)
			took=true
			intentional=true
		elif intentional:
			hit(KEY_SPACE,false); intentional=false
		elif p.state=="hang" and i%9==0:hit(KEY_SPACE,true);intentional=true
		hit(KEY_E,grab)
	check(ok,label+(" Shift " if sprint else " W ")+str(events)+" "+str(p.position))
	clear()
	await frames(2)
func corner(label:String,sprint:bool,west:bool):
	clear(); events.clear()
	var start:=Vector3(36,0,-49) if west else Vector3(58.94,0,-7.5)
	p.respawn(start+Vector3.UP*.055, Vector3.BACK if west else Vector3.FORWARD)
	await frames(9)
	var t:=1 if west else -1
	var ok:=false; var old:=""; var turn:=false; var leap:=false; var pulse:=false
	var step:int=-1
	hit(KEY_W,true); hit(KEY_SHIFT,sprint); hit(KEY_E,true)
	for i in 650:
		await physics_frame
		var pos:=p.position
		if trace and (old!=p.state or i%28==0):
			print(label," ",i," ",p.state, " position=",pos, " vel=",p.velocity)
		old=p.state
		if i==3:hit(KEY_SHIFT,false)
		if p.is_on_floor() and absf(pos.y-8.)<.19 and pos.distance_to(s.anchors.task_b)<1.9:
			ok=true; break
		if pos.y< -1.7 or (pos.x-47)*t>2:break
		if pulse:hit(KEY_SPACE,false);pulse=false
		if p.state=="hang" and i%9==0:hit(KEY_SPACE,true);pulse=true
		if not turn and (pos.z+28.)*t>=(-.94 if sprint else -.37) and pos.y>6.2:
			hit(KEY_W,false);turn=true;step=i
		if turn and i==step+19:hit(KEY_A,true)
		if turn and not leap and (pos.x-(40 if west else 53.9))*t>=(-.58 if sprint else -.16):
			leap=true;hit(KEY_SPACE,true);pulse=true
	check(ok,label+(" Shift " if sprint else " W ")+str(events)+" "+str(p.position))
	clear();await frames(2)
func check_repairs(done:bool):
	s.apply_results([4,4,4] if done else [0,0,0])
	await frames(4)
	var lift:=not ray(Vector3(22,6,-12),Vector3(22,2,-12)).is_empty()
	var gangway:=not ray(Vector3(4,1,47),Vector3(4,-1,47)).is_empty()
	check(lift==done,"High-level crossing: "+str(done))
	check(gangway==done,"New boarding bridge: "+str(done))
func run():
	var args:=Array(OS.get_cmdline_user_args())
	trace="trace" in args
	Keys.install(Keys.DEFAULTS)
	s=Stage.new()
	root.add_child(s)
	if not s.build(1,Cases.districts()[1]):quit(3);return
	p=Player.new()
	root.add_child(p)
	p.action_performed.connect(act)
	s.apply_results([0,0,0])
	await frames(7)
	print("GEOMETRY ",s._static.get_child_count()," Shapes, ", s.atlas.size()," footprints, ",s.anchors.size()," points")
	for id in s.anchors:test_anchor(id)
	# Only genuine actions from a real floor/surface, no activation override.
	await check_repairs(false)
	for sp in [true,false]:
		await corner("B_west_ground",sp,true)
		await corner("B_east_ground",sp,false)
		await reach("A_north",Vector3(-50,0,6),s.anchors.task_a,sp,16.44-(1.15 if sp else .47),true)
		await reach("A_south",Vector3(-50,0,61),s.anchors.task_a,sp,18.95-(1.14 if sp else .47),true)
		await reach("A_east",Vector3(-35.,5.25,32),s.anchors.task_a,sp,5.8-(.91 if sp else .39),true)
		await reach("A_west",Vector3(-67.,5.1,32),s.anchors.task_a,sp,7.-(.82 if sp else .26),true)
		await reach("B_west",Vector3(34.94,6.81,-28),s.anchors.task_b,sp,5.06-(.72 if sp else .23),true)
		await reach("B_east",Vector3(60.75,6.33,-28),s.anchors.task_b,sp,6.84-(.82 if sp else .23),true)
		await reach("B_south",Vector3(47.,6.95,-16.62),s.anchors.task_b,sp,5.21-(.93 if sp else .25),true)
		await reach("G_look_north",Vector3(-34,0,-18),s.anchors.lookout,sp,17.-(.5 if sp else .25),true)
		await reach("G_look_west",Vector3(-46.85,7.742,3),s.anchors.lookout,sp,6.-(.82 if sp else .25),true)
		await reach("C_warehouse",Vector3(-55,0,-59),s.anchors.optional_a,sp,16.38-(1.06 if sp else .25),true)
		await reach("D_boat",Vector3(4,0,39.09),s.anchors.optional_b,sp,5.91-(.85 if sp else .16),true)
		await reach("E_pump",Vector3(-13.5,4.738,-48),s.anchors.optional2_a,sp,7.96-(.82 if sp else .27),true)
		await reach("F_cold",Vector3(58.,0,64),s.anchors.optional2_b,sp,21.17-(.92 if sp else .25),true)
		if "fast" in args:break
	await check_repairs(true)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
