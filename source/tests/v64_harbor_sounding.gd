extends "res://tests/v64_harbor_walk.gd"
## Stress the optional lamp. Every attempt starts on a real roof. No
## teleport or manual flag is used during any successful traversal.
const Gauge=preload("res://game/openstory/harbor_sounding.gd")
class Controller extends Node3D:
	var p:CharacterBody3D
	var reduced:=false
	var flow:="play"
	func reduce_motion()->bool:return reduced
	func feet_planted()->bool:return p.is_on_floor()

func count_faces(switch)->int:
	var n=0
	for plate in switch._lights:
		if plate.visible:n+=1
	return n
func attempt(label:String, angle:float, jump_at:float, fold_at:float, wanted_peak:int, wanted_lit:bool, reduced:=false):
	var gauge=s.get_node("Sounding")
	clear()
	p.respawn(s.anchors.echo_1+Vector3.UP*.054,Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(angle)))
	await frames(9)
	var start=p.position
	var ext=0
	var first_glide=false
	var tick_landed=-1
	var lit_at=-1
	var hit_gate=false
	var used=false
	hit(KEY_SHIFT,true)
	hit(KEY_W,true)
	for tick in 415:
		await physics_frame
		var d=153.-p.position.z
		if not used and d>=jump_at and jump_at>0:
			used=true
			hit(KEY_SPACE,true)
		if d>=fold_at:hit(KEY_SPACE,false)
		if d>37.1:
			hit(KEY_SHIFT,false);hit(KEY_W,false)
		first_glide=first_glide or p.glide.active
		var count=count_faces(gauge)
		hit_gate=hit_gate or count>=2
		ext=maxi(ext,count)
		if count==4 and lit_at<0:lit_at=tick
		if p.is_on_floor() and d>10. and tick_landed<0:tick_landed=tick
		if p.position.y< -1.1 or (tick_landed>=0 and tick>=tick_landed+21):break
	clear()
	await frames(4)
	var lit=gauge.phase==Gauge.Phase.LIT
	check(lit==wanted_lit and ext==wanted_peak and (lit or count_faces(gauge)==0),label+" "+str(p.position)+" glow "+str(ext)+" glide "+str(first_glide))
	if wanted_lit:
		check(first_glide and hit_gate and tick_landed>=0 and lit_at>tick_landed,"Stable first, then crown")
		check((lit_at-tick_landed<=9)==reduced,"Reduced motion bypasses ornament sweep")
		check(not gauge.is_physics_processing(),"No further per-frame work")

func setup(reduced:bool):
	Keys.install(Keys.DEFAULTS)
	var d=Controller.new()
	root.add_child(d)
	d.reduced=reduced
	p=Player.new()
	d.p=p
	d.add_child(p)
	p.configure_glide(true)
	s=Stage.new()
	d.add_child(s)
	if not s.build(1,Cases.districts()[1]):quit(3);return
	s.apply_results([0,0,0])
	p.respawn(Vector3(0,9.27,153))
	await frames(10)
	check(count_faces(s.get_node("Sounding"))==0,"Walking on the lower road is not a pass")
func run():
	check(not Gauge.crosses(Vector3(0.,24.,149.),Vector3(0.,24.,149.7)),"Wrong direction")
	check(not Gauge.crosses(Vector3(0.,25.,162.),Vector3(0.,25.,140.)),"Warp over ring")
	check(not Gauge.crosses(Vector3(4.,25.,149.4),Vector3(4.,25.,149.1)),"Outside the rim")
	await setup(false)
	await attempt("Running without jumping",0.,-1.,0.,0,false)
	await attempt("Jump, no deployment",0.,2.1,2.65,2,false)
	await attempt("Enter obliquely and miss the pier",17.,2.2,22.2,2,false)
	await attempt("Too early",0.,2.15,10.2,2,false)
	await attempt("Too late",0.,2.18,34.7,2,false)
	await attempt("Through and home",4.,2.12,22.23,4,true)
	var old=s.get_parent()
	old.queue_free()
	await frames(3)
	await setup(true)
	await attempt("West return, quiet mode",-4.,2.17,22.39,4,true,true)
	print("RESULT ",checks-fails,"/",checks)
	quit(1 if fails else 0)
