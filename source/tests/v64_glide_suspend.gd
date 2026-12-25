extends "res://tests/v64_glide_follow.gd"
## Pause on a presented frame, not between a physics tick and its presentation.
## The same camera crop and radial tests continue through the first wake frames.
var where := 0.
var before := Transform3D.IDENTITY
var point := Vector3.ZERO
var at := Vector3.ZERO
var after := 0
var overlay := 0
var enter := -1.
var leave := -1.
var shift := -1.
var clear := true
var steady := true
var started := false

func probe()->bool:
	var c:Camera3D=p.camera
	var gt:=c.global_transform
	var h:=2.*tan(deg_to_rad(c.fov)*.5)*c.near
	panel.size=Vector3(h*21./9.,h,.003)
	query.transform=gt.translated(-gt.basis.z*c.near)
	var hits:=c.get_world_3d().direct_space_state.intersect_shape(query,1)
	return hits.is_empty() and p._ray(p.aim.global_position,gt.origin).is_empty()

func projected()->Vector3:
	# Head garment rather than the physics joint: the mesh is interpolated.
	var piece:MeshInstance3D=p.visual.head.get_node("Garment")
	var pos:=piece.global_transform*piece.mesh.get_aabb().get_center()
	var rel:Vector3=p.camera.global_transform.affine_inverse()*pos
	return Vector3(rel.x,rel.y,0.)*324./(-rel.z*tan(deg_to_rad(p.camera.fov*.5)))

func audit(dt:float)->void:
	super.audit(dt)
	if not seen:return
	if not started:
		if where>0. and (p.position.x<where or p.state!="slide"):return
		before=p.camera.global_transform
		point=projected()
		at=p.position
		started=true
		key(KEY_F1);key(KEY_F1,false)
		check(paused and story.flow=="dialog" and p._wing_shoulder>0.,"F1 with actual chase offset")
		enter=before.origin.distance_to(p.camera.global_position)
		return
	if paused and story.flow=="dialog":
		overlay+=1
		if not before.is_equal_approx(p.camera.global_transform):steady=false
		if not probe():clear=false
		if overlay>=12:
			check(p.position==at,"no player drift")
			point=projected()
			before=p.camera.global_transform
			key(KEY_ESCAPE);key(KEY_ESCAPE,false)
		return
	after+=1
	if after<=8 and not probe():clear=false
	if after==1:
		leave=before.origin.distance_to(p.camera.global_position)
		shift=point.distance_to(projected())

func reset_case(distance:float)->void:
	where=distance
	enter=-1.
	leave=-1.
	shift=-1.
	after=0
	overlay=0
	clear=true
	steady=true
	started=false

func verify()->void:
	print("HOLD ",where," enter %.4f exit %.4f mesh %.2f"%[enter,leave,shift]," clear ",clear," at ",at)
	check(steady and after>=8 and overlay==12 and enter>=0. and enter<.0001 and leave>=0. and leave<.88,"stationary pause, resumes on natural stroke")
	check(clear,"safe through hold and wake")
	if where==0.:check(shift>=0. and shift<16.,"no lateral reset in open air")

func run()->void:
	await launch_game()
	head.sim=self
	head.process_mode=Node.PROCESS_MODE_ALWAYS
	head.process_priority=490
	root.add_child(head)
	physics_frame.connect(tick)
	if await visit(0):
		reset_case(0.)
		var start:=Vector3(71.,20.,-104.55)
		var course:=Vector3(9.,0.,-40.).normalized()
		await ready_at(start,course)
		key(KEY_W);key(KEY_SHIFT)
		for i in 100:
			if (p.position-start).dot(course)>4.35:break
			await physics_frame
		key(KEY_SPACE)
		await ticks(63)
		key(KEY_SPACE,false)
		await ticks(5)
		check(not p.glide.active and p.glide.weight>0.,"real mid-fold")
		keep("cross")
		await ticks(48)
		note()
		verify()
		release()
		for x in [138.36,138.74,139.25,139.85]:
			reset_case(x)
			await press(127.20,13,77,.29)
			verify()
	physics_frame.disconnect(tick)
	head.queue_free()
	await report("GLIDE_SUSPEND")
