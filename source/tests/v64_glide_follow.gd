extends "res://tests/v64_glide_eye.gd"
## F5, actual collision models, a single spawn per trial. After that proceed
## only by player actions. Initial aim is fixed per run. The observer does not steer.
## "still" checks reduced motion. "views" sweeps additional pitch/side cases.
## Each digest contains every physics position, velocity and action, independent
## of the camera and display phase. Compare before/after at the same fixed FPS.
var label:=""
var arm_prev:=INF
var arm_min:=INF
var delta_arm:=0.
var hidden:=0
var lens_jump:=0.
var last_lens:=Vector3.INF
var end_near:=0
var visible_goal:=0
var target:=Vector3.INF
var targets:=0
var samples:=PackedVector3Array()
var optics:=PackedVector3Array()
var faces:=[]
var slope:=-.12
var mood:=""
var flipping:=false
var used:=false
var back:=false
var cutsview:=0

func _initialize()->void:run.call_deferred()
func tick()->void:
	if seen and story.flow=="play":
		samples.append(p.position)
		samples.append(p.velocity)
		# Raw player steering; deliberately not the projected camera basis.
		samples.append(Vector3(p.pitch,p.yaw,float(p.first_person)))
func keep(id:String,goal:=Vector3.INF)->void:
	label=id+mood
	target=goal
	probes=0
	arm_prev=INF
	arm_min=INF
	delta_arm=0.
	hidden=0
	lens_jump=0.
	last_lens=Vector3.INF
	visible_goal=0
	targets=0
	blocked=0
	cuts=0
	hands=0
	cutsview=0
	drift=0.
	tilt=0.
	end_near=0
	seen=true
	samples.clear()
	optics.clear()
	query.shape=panel
	query.collision_mask=1
	query.exclude=[p.get_rid()]
	query.collide_with_areas=false
	faces.clear()
	for m in p.avatar_pivot.find_children("*","MeshInstance3D",true,false):
		if m.mesh==null or m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or m.name=="TipVortices": continue
		faces.append(m)
func note()->void:
	seen=false
	var trace:=HashingContext.new()
	trace.start(HashingContext.HASH_SHA256)
	trace.update(samples.to_byte_array())
	trace.update(str(record).to_utf8_buffer())
	var lens:=HashingContext.new()
	lens.start(HashingContext.HASH_SHA256)
	lens.update(optics.to_byte_array())
	print("JOIN ",label," ",trace.finish().hex_encode()," ",lens.finish().hex_encode()," ",record)
	print("OBS ",label," n",probes," near",cuts," lost",blocked," hidden",hidden," hood",hands," min%.2f max%.2f pos%.2f tilt%.2f drift%.2f"%[arm_min,delta_arm,lens_jump,tilt,drift]," target",visible_goal,"/",targets," @ ",p.position)
	check(probes>10 and cuts==0 and blocked==0 and hands==0,label+" clear crop and hood")
	check(end_near==0 and p.avatar_pivot.is_visible_in_tree(),label+" no stuck close view")
	if label in ["press","duct","chute"]:
		check(delta_arm<=.42 and hidden==0 and lens_jump<.81,label+" no forced zoom or cut")
	if still and not flipping:check(drift<.001 and tilt<.001,label+" fixed lens")
func audit(_dt:float)->void:
	if not seen or story.flow!="play":return
	if p.first_person:
		cutsview+=1
		arm_prev=INF
		last_lens=Vector3.INF
		return
	var eye:Camera3D=p.camera
	var gt:=eye.global_transform
	var now:=gt.origin
	var basis:=gt.basis
	var arm:float=p._arm_distance
	var phase:=clampf(Engine.get_physics_interpolation_fraction(),0.,1.) if p._sampled else 1.
	var pivot:Vector3=p.aim.global_position+p._eye_shift*(1.-phase)
	var height:=2.*tan(deg_to_rad(eye.fov)*.5)*eye.near
	panel.size=Vector3(height*21./9.,height,.003)
	query.transform=gt.translated(-basis.z*eye.near)
	var hits:=eye.get_world_3d().direct_space_state.intersect_shape(query,1)
	var body:bool=p.avatar_pivot.is_visible_in_tree()
	if not hits.is_empty():
		if cuts==0:print("CLIP ",label," ",p.position," ",now," ",arm," ",hits[0].shape)
		cuts+=1
	if arm>.08 and not p._ray(pivot,now).is_empty():blocked+=1
	if not body:hidden+=1
	end_near=end_near+1 if not body or arm<.65 else 0
	if body and arm<1.45:
		for m in faces:
			if not m.is_visible_in_tree() or absf(m.global_basis.determinant())<.000001:continue
			var id:RID=m.mesh.get_rid()
			if not meshes.has(id):meshes[id]=m.mesh.generate_triangle_mesh()
			if not meshes[id]:continue
			var inv:Transform3D=m.global_transform.affine_inverse()*gt
			for x in [-.08,0.,.08]:
				for y in [-.08,0.,.08]:
					var dir:=Vector3(x,y,-1.)
					if not meshes[id].intersect_segment(inv*(dir*eye.near),inv*(dir*.27)).is_empty():
						if not hands:print("HOOD ",label," ",p.position," ",now," ",arm," ",m.get_parent().name)
						hands+=1
	var shift:=rad_to_deg(asin(clampf(-basis.z.y,-1.,1.))-float(p.pitch))
	optics.append(Vector3(eye.fov,p.pitch,p.yaw))
	tilt=maxf(tilt,absf(shift))
	drift=maxf(drift,absf(eye.fov-72.))
	arm_min=minf(arm_min,arm)
	if is_finite(arm_prev):
		delta_arm=maxf(delta_arm,arm_prev-arm)
		lens_jump=maxf(lens_jump,last_lens.distance_to(now))
	arm_prev=arm
	last_lens=now
	if target.is_finite() and p.position.distance_to(target)>1.85 and p.position.distance_to(target)<16.:
		targets+=1
		var goal:=target+Vector3.UP*.21
		var rel:=gt.affine_inverse()*goal
		if rel.z<-.12 and absf(rel.y/rel.z)<tan(deg_to_rad(eye.fov)*.5) and absf(rel.x/rel.z)<1. and p._ray(now,goal).is_empty():visible_goal+=1
	probes+=1
func ready_at(at: Vector3, dir: Vector3)->void:
	await super.ready_at(at,dir)
	if slope!=-.12:
		# Headless equivalent of changing only the initial mouse pitch.
		p.pitch=slope
		p.boom.rotation.x=slope
		await ticks(10)
func flip(a:float,b:float)->void:
	for i in 175:
		await physics_frame
		if not used and p.position.x>=a:
			used=true
			key(KEY_V)
			key(KEY_V,false)
		elif used and not back and p.position.x>=b:
			back=true
			key(KEY_V)
			key(KEY_V,false)
			return
func begin(_fov:int) -> void:
	p.set_comfort({"toggle_sprint":false,"reduced_motion":still})
	if p.first_person:await tap(KEY_V)
	keep("press",Vector3(142.4,4.11,78.))
func end(_id:String) -> void:note()
func traverse(task:String,from:Vector3,to:Vector3,jumps:=[],grab:=true,fold:=999.,slide:=[-3.,-1.],angle:=0.,tight:=false)->void:
	var toward:=((to-from)*Vector3(1,0,1)).normalized()
	var headon:=toward.rotated(Vector3.UP,deg_to_rad(angle))
	await ready_at(from,headon)
	p.set_comfort({"toggle_sprint":false,"reduced_motion":still})
	var valid:bool=p.is_on_floor() and p.position.distance_to(from)<.24
	var ok:=false
	var n:=0
	var held:=false
	var tapping:=-1
	keep(task,to)
	if absf(angle)<86.:key(KEY_W)
	if angle>30.:key(KEY_D)
	if angle< -30.:key(KEY_A)
	key(KEY_SHIFT,task!="copper")
	var hand:=false
	for i in 1000:
		await physics_frame
		var at:Vector3=p.position
		var left:float=(to-at).dot(toward)
		var done:float=(at-from).dot(toward)
		if story.flow!="play":break
		if p.is_on_floor() and absf(at.y-to.y)<.19 and (left<=.07 if tight else absf(left)<1.60) and at.distance_to(to)<2.:
			ok=true
			break
		if at.y<minf(from.y,to.y)-1.7 or left< -1.85:break
		if n<jumps.size() and done>=absf(jumps[n]):
			held=jumps[n]<0.
			tapping=i+2
			n+=1
		elif p.state=="hang" and i%11==0:tapping=i+2
		if done>=fold:held=false
		key(KEY_SPACE,held or i<tapping)
		var reached:bool=grab and n>0 and not p.is_on_floor()
		if hand!=reached:
			hand=reached
			key(KEY_E,hand)
		key(KEY_CTRL,done>=slide[0] and done<=slide[1])
	release()
	await ticks(9)
	note()
	check(valid and ok,task)
	if story.flow=="dialog":await tap(KEY_ESCAPE)
func entry(turn_angle:float,depth:=.54,fold:=3.35)->void:
	var start:=Vector3(125.72,4.85,78.)
	var dir:=Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(turn_angle))
	await ready_at(start,dir)
	p.set_comfort({"toggle_sprint":false,"reduced_motion":still})
	keep("cargo"+str(turn_angle),Vector3(111.9,4.34,78.))
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 155:
		await physics_frame
		if p.position.x<122.80+depth and p.position.x>115.12+fold:key(KEY_SPACE)
		if p.position.x<115.12+fold:key(KEY_SPACE,false)
		if i>45 and p.is_on_floor():break
		if p.position.y<3.1 or p.position.x<108.6:break
	release()
	await ticks(18)
	note()
	check(p.position.x<114.72 and p.position.x>109.15 and p.is_on_floor() and absf(p.position.y-4.34)<.13,"cargo")
func run()->void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	physics_frame.connect(tick)
	still="still" in args
	if not "port" in args and await visit(0):
		await press(127.20,13,77,.29)
		for deg in [0.,-6.,6.]:await entry(deg)
		mood="_late"
		await press(127.20,13,95,.09)
		mood="_denied"
		await press(127.35,13,95,.29,true)
		for pair in [[134.3,135.42],[137.3,138.46],[138.7,139.32],[139.,141.07]]:
			used=false
			back=false
			flipping=true
			mood="_V"+str(pair[0])
			flip(pair[0],pair[1])
			await press(127.20,13,77,.29)
			check(used and back and cutsview>0 and not p.first_person and absf(p.boom.rotation.x-p.pitch)<.01,"V handoff")
			flipping=false
		if "views" in args:
			for angle in [-64,-25,-12,12,40]:
				slope=deg_to_rad(angle)
				mood="_pitch"+str(angle)
				await press(127.20,13,77,.29)
		mood=""
		slope=-.12
	if not "market" in args and await visit(1):
		for lane in [-47.17,-43.91]:
			for angle in [0.,-90.,90.]:
				await traverse("brace%.2f/%d"%[lane,angle],Vector3(lane,4.29,5.45),Vector3(lane,6.89,11.21),[],false,999.,[-2.,-1.],angle,true)
		await traverse("duct",Vector3(144.,0.,54.),Vector3(144.,11.4,103.),[38.69],true,999.,[13.25,18.25])
		await traverse("winch",Vector3(117.,0.,-47.),Vector3(117.,14.2,-151.),[20.35,33.92,57.5,-72.3])
		await traverse("span",Vector3(-84.,9.2,153.),Vector3(0.,24.,153.),[26.1,63.6,75.46])
		await traverse("tea",Vector3(-108.,0.,-109.),Vector3(-75.,10.8,-109.),[15.11,22.98])
		await traverse("canal",Vector3(151.46,5.88,2.),Vector3(111.,5.7,2.),[2.15,10.13,24.91,33.37])
		await traverse("copper",Vector3(-146.5,8.64,-101.931),Vector3(-150.555,11.32,-101.93),[.04],true)
		await traverse("leap",Vector3(-150.555,11.32,-101.93),Vector3(-108.,6.1,-93.),[-1.32],true,37.6)
		for angle in [0.,-90.,90.,-45.,45.]:
			mood="" if angle==0. else "_yaw"+str(angle)
			await traverse("chute",Vector3(9.61,0.,-7.81),Vector3(9.61,1.445,-26.95),[11.1],true,999.,[5.81,10.32],angle)
		if "views" in args:
			for angle in [-64,-25,12,40]:
				slope=deg_to_rad(angle)
				mood="_pitch"+str(angle)
				await traverse("chute",Vector3(9.61,0.,-7.81),Vector3(9.61,1.445,-26.95),[11.1],true,999.,[5.81,10.32],0.)
	physics_frame.disconnect(tick)
	head.queue_free()
	await report("FOLLOW_BEAMS")
