extends SceneTree
## Geometry audit and reachability in the post-6.3 district. Standalone at 60 ticks.
## Each trial begins on an actual floor; all subsequent movement uses keyboard events.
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
var only:=''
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
func reach(label:String,start:Vector3,target:Vector3,jumps:Array=[],grab:=true,fold:=999.,slide:=[-3.,-1.],sprint:=true):
	if not only.is_empty() and not label.begins_with(only):return
	clear()
	events.clear()
	var d:Vector3=(target-start)*Vector3(1,0,1)
	var u:=d.normalized()
	p.respawn(start+Vector3.UP*.055,u)
	await frames(10)
	var ok:=false
	var valid:=p.is_on_floor() and p.position.distance_to(start)<.24
	if not valid: print("BAD FLOOR ",label," ",p.position," vs ",start)
	hit(KEY_W,true)
	hit(KEY_SHIFT,sprint)
	var old:=""
	var step:=0
	var air:=false
	var tap_until:=-1
	for i in 2300:
		await physics_frame
		var pos:=p.position
		var remaining:float=(target-pos).dot(u)
		var done:=d.length()-remaining
		if trace and (old!=p.state or i%19==0):
			print(label," ",i," ",p.state, " position=",pos, " vel=",p.velocity, " dist=",done," remain=",remaining)
		old=p.state
		if p.is_on_floor() and absf(pos.y-target.y)<.19 and absf(remaining)<1.76 and pos.distance_to(target)<2.0:
			ok=true
			break
		if pos.y<minf(start.y,target.y)-1.7 or remaining< -1.85:break
		if i==3:hit(KEY_SHIFT,false)
		if step<jumps.size() and done>=absf(jumps[step]):
			air = jumps[step] < 0.
			tap_until=i+2
			step+=1
		elif p.state=="hang" and i%11==0:tap_until=i+2
		if done>=fold:air=false
		hit(KEY_SPACE,air or i<tap_until)
		hit(KEY_E,grab)
		hit(KEY_CTRL,done>=slide[0] and done<=slide[1])
	if label.begins_with("T_low"):
		ok=ok and absf(p.position.z-target.z)<.014
	check(ok and valid,label+(" Shift " if sprint else " W ")+str(events)+" "+str(p.position))
	clear()
	await frames(2)
func check_repairs(done:bool):
	s.apply_results([4,4,4] if done else [0,0,0])
	await frames(4)
	var lift:=not ray(Vector3(22,6,-12),Vector3(22,2,-12)).is_empty()
	var gangway:=not ray(Vector3(4,1,47),Vector3(4,-1,47)).is_empty()
	var safety:=not ray(Vector3(114,19,-130),Vector3(114,13,-130)).is_empty()
	check(lift==done,"High-level crossing: "+str(done))
	check(gangway==done,"New boarding bridge: "+str(done))
	check(safety==done,"Lighthouse evacuation walk: "+str(done))
func run():
	var args:=Array(OS.get_cmdline_user_args())
	trace="trace" in args
	if args.size()>1:only=args[1]
	Keys.install(Keys.DEFAULTS)
	s=Stage.new()
	root.add_child(s)
	if not s.build(1,Cases.districts()[1]):quit(3);return
	p=Player.new()
	root.add_child(p)
	p.configure_glide(true)
	p.action_performed.connect(act)
	s.apply_results([0,0,0])
	await frames(7)
	print("GEOMETRY ",s._static.get_child_count()," Shapes, ", s.atlas.size()," footprints, ",s.anchors.size()," points")
	for id in s.anchors:test_anchor(id)
	check(s._static.get_child_count()>1500,"Imported collision set")
	check(s.anchors.size()>=22,"Anchors present")
	await check_repairs(false)
	var a:Dictionary=s.anchors
	await reach("A_north",Vector3(-132,0,54),a.task_a,[15.,25.4,39.44])
	await reach("A_west",Vector3(-155.8,7.16,100),a.task_a,[1.75,11.89])
	await reach("A_east",Vector3(-116,7.78,89.5),Vector3(-132,9.04,89.5),[2.8])
	await reach("A_ropewalk",Vector3(-103,9.971,102.922),Vector3(-133,11.3,102.922),[17.43])
	await reach("B_rise",Vector3(117,0,-47),a.harbor_winch,[20.35,33.92,57.5])
	await reach("B_direct",Vector3(117,0,-47),a.task_b,[20.35,33.92,57.5,-72.3])
	await reach("B_from_east",Vector3(154,8.1,-116),a.harbor_winch,[5.8,23.4,30.12])
	await reach("B_deploy",Vector3(117,19,-110),a.task_b,[-9.2],false)
	await reach("B_recover",Vector3(117,11.87,-137.29),a.task_b,[2.6])
	await reach("B_service",Vector3(160,8.38,-148),Vector3(117,14.2,-148),[3.37,14.38,25.46,31.98])
	await reach("C_outer",Vector3(-146,0,-45),a.optional_a,[16.5,22.06])
	await reach("D_boat",Vector3(4,0,39.09),a.optional_b,[5.06])
	await reach("E_pump",Vector3(-13.5,4.738,-48),a.optional2_a,[7.14])
	await reach("F_duct",Vector3(144,0,54),a.optional2_b,[38.69],true,999.,[13.25,18.25])
	await reach("G_look_north",Vector3(-34,0,-18),a.lookout,[16.49])
	await reach("G_look_west",Vector3(-46.85,7.742,3),a.lookout,[6.09])
	await reach("H_organ",Vector3(-54,0,-118),a.echo_0,[1.62,5.22,9.68,13.06,18.7])
	await reach("H_organ_south",Vector3(-27,4.8,-100),a.echo_0,[8.2])
	for side in [-1,1]:await reach("I_span"+str(side),Vector3(side*84,9.2,153),a.echo_1,[26.1,63.6,75.46])
	await reach("J_wind",Vector3(-161,11.4,4),a.echo_2,[-8.2],false,28.6)
	await reach("K_east",Vector3(151.46,5.88,2),Vector3(111,5.7,2),[2.15,10.13,24.91,33.37])
	await reach("K_west",Vector3(109.54,5.7,2),Vector3(150,5.88,2),[2.05,9.78,24.68,32.93])
	await reach("L_tea_west",Vector3(-108,0,-109),Vector3(-75,10.8,-109),[15.11,22.98])
	await reach("L_tea_south",Vector3(-75,0,-82),Vector3(-75,10.8,-109),[15.7,17.9,20.23])
	await reach("M_kite",Vector3(-145,3.277,29.1),Vector3(-145,6.97,9.3),[.41,11.25])
	await reach("N_arcade",Vector3(-127,0,-93),Vector3(2.1,0,-93),[21.3,-74.94])
	await reach("O_tram",Vector3(-158,0,79.45),Vector3(-173.,0,79.45),[],false)
	await reach("Q_to_paper",Vector3(-145,6.97,9.3),Vector3(-145,8.82,2.),[3.76])
	await reach("Q_paper",Vector3(-145,8.82,2.),a.harbor_vista_0,[3.52],false)
	await reach("R_mooring",a.echo_1,a.harbor_vista_1,[-2.16],false,22.21)
	await reach("S_pilot",Vector3(160,8.38,-148),a.harbor_vista_2,[3.37,14.38])
	# The sea observatory can also be reached without jumping: check the
	# straight approaches through the west vans and past the east ramp.
	await reach("T_west_entry",Vector3(-60.,0.,42.),Vector3(-60.,.47,102.),[],false)
	await reach("T_east_entry",Vector3(60.,0.,55.93),Vector3(60.,.47,102.),[],false)
	await reach("T_market",Vector3(54.852,0.,64.35),Vector3(54.852,5.288,49.),[],false)
	var clearance: Array=[2.332]
	if "bands" in args:clearance=[2.034,2.332,2.601]
	for gap in clearance:
		for bank in [-1.,1.]:
			var lane_z:float=153.+bank*gap
			for side in [-1.,1.]:
				var row:="T_low%d_z%.3f"%[side,lane_z]
				await reach(row,Vector3(side*130.,9.2,lane_z),Vector3(-side*130.,9.2,lane_z),[],false)
	await check_repairs(true)
	await reach("P_upgraded",Vector3(114,19,-116),Vector3(114,14.2,-151),[],false)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
