extends "res://tests/v64_harbor_sounding.gd"
## All trials start on documented footings. Walk/crouch versus sprint-slide.
## Evaluate rejection and benign failure as well as the successful launch.
const PUMP=Vector3(9.61,1.445,-26.95)
func through(x:float, duck_m:float, launch_m:float, sprint:=true):
	clear()
	events.clear()
	var from:=Vector3(x,0.,-7.82)
	p.respawn(from+Vector3.UP*.08,Vector3.FORWARD)
	await frames(10)
	var ok:=p.is_on_floor() and from.distance_to(p.position)<.17
	hit(KEY_W,true)
	if sprint:hit(KEY_SHIFT,true)
	var tick:=0
	var fire:=-1
	var last:=""
	var blocked:=false
	var low:=false
	var b:Vector3=p.position
	while tick<480:
		await physics_frame
		tick+=1
		var at:Vector3=p.position
		var n:float=-at.z
		if tick==5:hit(KEY_SHIFT,false)
		if at.distance_to(b)>1.2:ok=false;break
		b=at
		if trace and (tick%8==0 or last!=p.state):print(tick," ",p.state," ",at," ",p.velocity)
		last=p.state
		if n>=duck_m and n<18.17:hit(KEY_CTRL,true)
		elif n>18.18:hit(KEY_CTRL,false)
		if n>15.19 and n<17.84 and p._low:low=true
		if launch_m>0 and n>=launch_m and fire<0:fire=tick
		if fire>=0:
			hit(KEY_SPACE,tick-fire<2 or (p.state=="hang" and tick%8<2))
			hit(KEY_E,true)
		if n>=26.05 or (launch_m<0 and n>=20.781) or at.y<-.4 or (tick>138 and n<17. and absf(p.velocity.z)<.025):
			blocked=n<15.4 and tick>138
			break
	clear()
	await frames(22)
	var proper:=events.has("滑铲") if sprint else low
	var label:="lane %.3f duck %.2f takeoff %.2f sprint %s result "%[x,duck_m,launch_m,str(sprint)]+str(p.position)+" "+str(events)
	if launch_m>0:
		check(ok and proper and low and (PUMP-p.position).length()<1.42 and p.is_on_floor(),label)
	elif duck_m>=99 and x<10.7:
		check(ok and blocked and not low,label)
	else:
		check(ok and -p.position.z>20.1 and p.is_on_floor() and (low or x>10.72),label)
func run():
	var args=OS.get_cmdline_user_args()
	await setup(false)
	p.action_performed.connect(act)
	trace="trace" in args
	await frames(6)
	test_anchor("local1")
	var first:Node3D=s.find_child("Relief_Locker",true,false)
	var spare:Node3D=s.find_child("Power1_Rescue",true,false)
	var receipt:Node3D=s.find_child("Power2_FirstCatch",true,false)
	check(is_instance_valid(first) and is_instance_valid(spare) and is_instance_valid(receipt),"Three delivery outcomes have distinct 3D parts")
	if not first or not spare or not receipt:quit(1);return
	for stage_flags in [[0,0,0],[0,1,1],[0,4,1],[0,1,4],[15,4,4],[15,0,0]]:
		s.apply_results(stage_flags)
		await frames(3)
		check(first.visible and spare.visible==bool(stage_flags[1]&4) and receipt.visible==bool(stage_flags[2]&4),"Only delivered equipment changes the quay "+str(stage_flags))
	for id in ["task_a","task_b","optional_a","optional_b","optional2_a","optional2_b"]:
		var device:Node3D=s.find_child("Post_"+id+"_*",true,false)
		var normal:Vector3=device.position-s.anchors[id] if device else Vector3.ZERO
		var light:MeshInstance3D=s.equipment[id]
		check(normal.length()>.78 and normal.length()<.82 and absf(normal.y)<.001 and absf(light.position.x-device.position.x)<.001,"Lamp and apparatus beside the standing zone: "+id)
	for x in ([9.61] if trace else [9.61,9.35,9.87]):
		for launch in ([19.78] if trace else [18.48,18.87,19.2,19.75,20.24,20.81,21.18]):
			for duck in ([13.23] if trace else [12.54,13.23,14.03]):
				await through(x,duck,launch)
		await through(x,99.,-1.)
		await through(x,12.75,-1.,false)
	for x in [10.956,11.041,11.189]:await through(x,99.,-1.,false)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
