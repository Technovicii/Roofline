extends "res://tests/v64_harbor_walk.gd"
## Dock activation, exact early/late state and natural rooftop return.
## godot --headless --fixed-fps 60 --path . --script res://tests/v64_harbor_dock.gd
const Ferry=preload("res://game/openstory/harbor_ferry.gd")
class Controller extends Node3D:
	var reduced:=false
	var flow:="play"
	func reduce_motion()->bool:return reduced

func _count_lamps(boat)->int:
	var on:=0
	for m in boat._lights:
		if m.visible:on+=1
	return on

func _clean(deck:Array,enabled:bool)->bool:
	if deck.is_empty():return false
	for shape in deck:
		if shape.disabled==enabled:return false
	return true

# Optional -- tolerance. Test a matrix of actual take-offs on an angled
# approach; no geometry or physics edits are applied by this regression.
func trial(x:float,n:float,trigger:float,ang:float):
	var start=Vector3(x,4.38,-n)
	var heading=Vector3(-1.,0.,0.).rotated(Vector3.UP,deg_to_rad(ang))
	clear()
	events.clear()
	p.respawn(start+Vector3.UP*.055,heading)
	await frames(8)
	if not p.is_on_floor():
		print("BAD ",start)
		return -1
	hit(KEY_W,true)
	hit(KEY_SHIFT,true)
	var tap_until=-1
	var fired=false
	for tick in 128:
		await physics_frame
		if not fired and p.position.x<=trigger:
			fired=true
			hit(KEY_E,true)
			tap_until=tick+2
		elif p.state=="hang" and tick%11==0:tap_until=tick+2
		hit(KEY_SPACE,tick<tap_until)
		if p.position.y>6.77 and p.is_on_floor():
			clear();return tick
		if p.position.y<4.03:break
	return -1


func run():
	var args:=Array(OS.get_cmdline_user_args())
	trace="trace" in args
	if args.size()>1:only=args[1]
	Keys.install(Keys.DEFAULTS)
	var controller:=Controller.new()
	root.add_child(controller)
	s=Stage.new()
	controller.add_child(s)
	if not s.build(1,Cases.districts()[1]):quit(3);return
	p=Player.new()
	root.add_child(p)
	p.configure_glide(true)
	p.action_performed.connect(act)
	p.respawn(Vector3(18,.666,-123))
	var boat=s.get_node("PortPilot")
	s.apply_results([0,0,0])
	await frames(8)
	check(boat.phase==Ferry.Phase.WAITING and _count_lamps(boat)==0,"Unlit channel")
	check(_clean(boat._shape,false) and _clean(boat._bars,true),"No invisible landing")
	var lamp_order:=true
	var largest:=0
	s.apply_results([15,0,0])
	for i in 1080:
		await physics_frame
		var lit:=_count_lamps(boat)
		if lit<largest or lit>largest+1:lamp_order=false
		largest=lit
		if i==100:check(boat.phase==Ferry.Phase.APPROACH and _clean(boat._shape,false) and _clean(boat._bars,true),"Moving hull has no moving colliders")
		if i==221:s.apply_results([15,15,0])
	check(lamp_order and largest==5,"Five sequential light pairs, no restart on unrelated completion")
	check(boat.phase==Ferry.Phase.MOORED and _clean(boat._shape,true) and _clean(boat._bars,false),"Berth, rail and passenger deck enabled together")
	check(boat._hull.position.distance_to(Ferry.PORT)<.002 and p.position.distance_to(Vector3(18,.61,-123))<.07,"No player push, no yaw drift")
	for rate in [60,144,240]:
		var before:=Ferry.OUTER
		var max_dist:=0.
		for i in int(rate*Ferry.TRAVEL)+1:
			var point:=Ferry.berth_basis(Ferry.arc_distance(i/float(rate))).origin
			max_dist=maxf(max_dist,before.distance_to(point))
			before=point
		check(max_dist*rate<7.22 and before.distance_to(Ferry.PORT)<.01,"Arc tangent continuity %d Hz"%rate)
	await reach("A_reach",Vector3(18.,0.,-92.),Vector3(18.,.969,-133.36),[],false)
	await reach("B_passage",Vector3(18.,.969,-128.3),Vector3(25.424,.969,-128.3),[],false)
	await reach("C_riser",Vector3(25.424,.969,-128.409),Vector3(25.424,2.653,-133.12))
	await reach("D_climb",Vector3(25.70,2.653,-132.83),Vector3(15.21,8.807,-132.83),[.81,3.04,7.17])
	await reach("E_glide",Vector3(15.21,8.807,-133.56),Vector3(15.21,6.228,-103.567),[-4.75],false)
	await reach("F_return",Vector3(18.,.969,-132.),Vector3(18.,0.,-99.),[],false)
	if "tolerance" in args:
		for v in [[132.86,0.],[132.72,5.],[132.38,-5.],[131.36,0.]]:
			for x in [23.14,22.84,22.65,22.48,22.31,22.12,21.91,21.6,21.32,20.9]:
				var tick:int=await trial(23.235,v[0],x,v[1])
				check(tick>=0,"Flybridge at %.2f, %.1f°, jump %.2f"%[v[0],v[1],x])
		clear()
	s.apply_results([0,0,0])
	await frames(2)
	check(boat.phase==Ferry.Phase.WAITING and _clean(boat._shape,false) and _count_lamps(boat)==0,"Before-completion snapshot")
	controller.reduced=true
	s.apply_results([15,0,0])
	await frames(2)
	check(boat.phase==Ferry.Phase.MOORED and _clean(boat._shape,true) and _count_lamps(boat)==5,"Reduced motion resolves immediately")
	s.apply_results([0,0,0])
	controller.reduced=false
	controller.flow="loading"
	s.apply_results([15,0,0])
	await frames(2)
	check(boat.phase==Ferry.Phase.MOORED and _clean(boat._shape,true),"Load saved success without replay")
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
