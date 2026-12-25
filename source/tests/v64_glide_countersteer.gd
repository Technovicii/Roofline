extends "res://tests/v64_glide_dolly.gd"
## Two S-cuts travelling at wing speed. Follow the real ledge with keyboard
## taps, then counter-steer across the final 9 m, through the actual fold.
## The native build uses captured mouse events; the headless harness applies
## the requested raw aim by turn(), never writes a velocity or a camera arm.
## 4:3 central crop of a horizontal arrival strip. The centre alone may be
## temporarily under a wing; fail on persistent loss of the whole strip.
var signum := 1.
var cursor := -1
var origin := 0.
var yaw_peak := 0.
var speed_peak := 0.
var body_cut:=0
var deck_cut:=0
var together:=0
var banked:=0
var body_gap:=10.
var deck_gap:=10.
var target_open:=0
var target_seen:=0
var exposed:=0
func keep(id:String,goal:=Vector3.INF)->void:
	super.keep(id,goal)
	cursor=-1
	origin=p.yaw
	yaw_peak=0.
	speed_peak=0.
	body_cut=0
	deck_cut=0
	together=0
	banked=0
	body_gap=10.
	deck_gap=10.
	exposed=0
	target_open=0
	target_seen=0
func tick()->void:
	super.tick()
	if not seen or story.flow!="play":return
	if cursor<0 and p.glide.active and p.position.distance_to(target)<9.35:cursor=0
	if cursor<0 or cursor>=24:return
	if cursor<16:
		if cursor==0:key(KEY_D if signum>0 else KEY_A)
		if cursor==4:
			key(KEY_D if signum>0 else KEY_A,false)
			key(KEY_A if signum>0 else KEY_D)
		if cursor==12:
			key(KEY_A if signum>0 else KEY_D,false)
			key(KEY_D if signum>0 else KEY_A)
		if cursor==15:key(KEY_D if signum>0 else KEY_A,false)
	var beats:=cursor+1 if cursor<4 else (7-cursor if cursor<12 else cursor-15)
	var goal:float=origin+deg_to_rad(7.5)*signum*float(beats)
	turn(goal if cursor<16 else origin,7.5)
	yaw_peak=maxf(yaw_peak,absf(rad_to_deg(angle_difference(origin,p.yaw))))
	speed_peak=maxf(speed_peak,p.get_speed())
	cursor+=1

func clearance(lens:Camera3D,at:Vector3)->float:
	var v:=lens.global_transform.affine_inverse()*at
	if v.z>=-.065:return -1.
	var h:float=-v.z*tan(deg_to_rad(lens.fov*.5))
	return .5-.5*maxf(absf(v.x)/(h*4./3.),absf(v.y)/h)
func audit(dt:float)->void:
	super.audit(dt)
	if not seen or story.flow!="play":return
	if cursor<0 or p.position.distance_to(target)<1.85:return
	var lens:Camera3D=p.camera
	var point:=target+Vector3.UP*.16
	var f:=clearance(lens,point)
	var b:=minf(clearance(lens,p.visual.pelvis.global_position),clearance(lens,p.visual.head.global_position))
	banked+=1
	body_gap=minf(body_gap,b)
	deck_gap=minf(deck_gap,f)
	if b<0. or not p.avatar_pivot.is_visible_in_tree():body_cut+=1
	if f<0.:deck_cut+=1
	if (b<0. or not p.avatar_pivot.is_visible_in_tree()) and f<0.:together+=1
	if cursor<=22 or age<.18:
		target_open+=1
		if scope.see_at(lens,point):
			target_seen+=1
			exposed+=1
		else:
			var side:Vector3=Vector3.RIGHT.rotated(Vector3.UP,origin)
			for offset in [-1.,1.,-.52,.52]:
				if scope.see_at(lens,point+side*float(offset)):
					exposed+=1
					break

func note()->void:
	super.note()
	print("CONTACT ",label," landing patch ",exposed,"/",target_open)
	print("CUT ",label," aim %.3f speed %.3f samples %d actor %d deck %d simultaneous %d margins %.4f/%.4f LOS %d/%d"%[yaw_peak,speed_peak,banked,body_cut,deck_cut,together,body_gap,deck_gap,target_seen,target_open])
	check(cursor>=16 and speed_peak>9.9 and yaw_peak>29.95 and banked>9,"full-speed 30 degree countersteer")
	check(together==0 and deck_cut==0 and body_cut==0,"body and landing in 4:3 gate")
	check(target_open>8 and exposed>.55*target_open,"landing strip remains readable")

func run()->void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	scope.actor=p
	physics_frame.connect(tick)
	still="still" in args
	if await visit(0):
		for s in [-1.,1.]:
			signum=s
			await sail("bells"+str(s),Vector3(71.,20.,-104.55),Vector3(80.,13.6,-146.),4.35,0.,Vector3(9.,0.,-40.))
	if await visit(1):
		for s in [-1.,1.]:
			signum=s
			await sail("optic"+str(s),Vector3(-150.555,11.32,-101.93),Vector3(-108.,6.1,-93.),1.32,5.95)
			await sail("reef"+str(s),Vector3(-162.,11.4,4),Vector3(-196.5,11.4,4),7.1,5.35)
	if await visit(2):
		for s in [-1.,1.]:
			signum=s
			await sail("tower"+str(s),Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),4.35,6.9)
	physics_frame.disconnect(tick)
	scope.free()
	head.queue_free()
	await report("GLIDE_ARC")
