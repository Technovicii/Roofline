extends "res://tests/v64_glide_follow.gd"
## F5, four real landings plus the press and two ground controls. Every sample
## is taken after presentation; there are no camera, steering or motor writes.
## --fixed-fps 30, 60, 144, 240 (physics stays at 60 Hz). Compare JOIN and MARK
## against the previous build. "still" is the reduced-motion control.
var opened := false
var age := -1.
var old_arm := INF
var old_rate := 0.
var old_y := INF
var speed := 0.
var kick := 0.
var drop_speed := 0.
var marks := PackedVector3Array()
var guide := PackedVector3Array()
var projected := 0
var sampled := 0
var scope = preload("res://tests/v64_glide_lens.gd").Scope.new()

func keep(id:String,goal:=Vector3.INF)->void:
	super.keep(id,goal)
	opened=false
	age=-1.
	old_arm=INF
	old_rate=0.
	old_y=INF
	speed=0.
	kick=0.
	drop_speed=0.
	marks.clear()
	guide.clear()
	projected=0
	sampled=0

func audit(dt:float)->void:
	if not seen or story.flow!="play":return
	super.audit(dt)
	var eye:Camera3D=p.camera
	var arm:float=p._arm_distance
	var y:float=eye.global_position.y
	var mark = p.glide.shadow
	var point:Vector3=mark.global_position if mark.is_visible_in_tree() else Vector3.ZERO
	marks.append(point)
	if mark.is_visible_in_tree():
		sampled+=1
		if scope.see_at(eye,point): projected+=1
	var dial=story.ui.compass
	guide.append(Vector3(dial._bearing,dial._range,dial._dy) if dial.is_visible_in_tree() else Vector3.ZERO)
	if p.glide.active and p.glide.weight>.98:opened=true
	if opened and not p.glide.active:age=0. if age<0. else age+dt
	if old_arm<INF:
		var rate:float=(old_arm-arm)/dt
		if age>=0. and age<=.32:
			speed=maxf(speed,rate)
			kick=maxf(kick,absf(rate-old_rate))
			drop_speed=maxf(drop_speed,(old_y-y)/dt)
		old_rate=rate
	old_arm=arm
	old_y=y

func note()->void:
	super.note()
	var fingerprint:=HashingContext.new()
	fingerprint.start(HashingContext.HASH_SHA256)
	fingerprint.update(marks.to_byte_array())
	fingerprint.update(guide.to_byte_array())
	print("MARK ",label," ",fingerprint.finish().hex_encode()," sight ",projected,"/",sampled," arm %.4f delta %.4f down %.4f"%[speed,kick,drop_speed])
	if label=="press" and not still:
		check(age>.32 and drop_speed<9.5,"beam compresses without a 60 Hz vertical step")

func sail(id:String,at:Vector3,to:Vector3,runup:float,drop:float,heading:=Vector3.ZERO)->void:
	var n:Vector3=(to-at).slide(Vector3.UP).normalized() if heading.is_zero_approx() else heading.normalized()
	await ready_at(at,n)
	p.set_comfort({"toggle_sprint":false,"reduced_motion":still})
	keep(id,to)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 140:
		if (p.position-at).dot(n)>=runup:break
		await physics_frame
	key(KEY_SPACE)
	var arrived:=false
	for i in 430:
		# At the optic the first contact is the approach ramp, not its top.
		if i>25 and p.is_on_floor() and p.position.distance_to(to)<1.60:
			arrived=true
			break
		if drop>0. and (to-p.position).dot(n)<=drop:key(KEY_SPACE,false)
		await physics_frame
	release()
	await ticks(55)
	note()
	check(arrived and opened and age>.32 and record.has("开翼"),id+" touchdown")
	check(hidden==0 and visible_goal==targets and arm_min>3.49 and absf(old_arm-3.5)<.001,id+" clean landing and return")
	if still:check(speed<.001 and kick<.001,id+" fixed reach")
	else:check(speed<4.8 and kick<2.65,id+" no 60 Hz fold pulse")

func run()->void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	scope.actor=p
	physics_frame.connect(tick)
	still="still" in args
	if await visit(0):
		await sail("market",Vector3(71.,20.,-104.55),Vector3(80.,13.6,-146.),4.35,0.,Vector3(9.,0.,-40.))
		await press(127.20,13,77,.29)
		await entry(0.)
	if await visit(1):
		await traverse("duct",Vector3(144.,0.,54.),Vector3(144.,11.4,103.),[38.69],true,999.,[13.25,18.25])
		await sail("lens",Vector3(-150.555,11.32,-101.93),Vector3(-108.,6.1,-93.),1.32,5.95)
		await sail("arch",Vector3(-162.,11.4,4),Vector3(-196.5,11.4,4),7.1,5.35)
	if await visit(2):
		await sail("tower",Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),4.35,6.9)
	physics_frame.disconnect(tick)
	scope.free()
	head.queue_free()
	await report("GLIDE_DOLLY")
