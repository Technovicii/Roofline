extends SceneTree
## Two opt-in close-range batches and one local material response.
## New save; real F5. Respawn only sets up each approach. No mutation of
## the controller's pose or speed in flight or along either marked run-in.
const APPROACH = [Vector3(-168.13,0.,-64.5),Vector3(46.,.0,-110.1)]
var g
var s
var p
var tests:=0
var failures:=0
var folder:=""
func _initialize()->void:
	_run.call_deferred()

func _tick(count:=1)->void:
	for j in count:await physics_frame

func _check(ok:bool,why:String)->void:
	tests+=1
	if not ok:
		failures+=1
		push_error(why)

func _picture(which:String)->void:
	if folder.is_empty():return
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var frame:=root.get_texture().get_image()
	_check(not frame.is_empty() and frame.save_jpg(folder.path_join(which+".jpg"),.97)==OK,"Capture "+which)

func _pose(at:Vector3,towards:Vector3,dip:float)->void:
	p.respawn(at+.08*Vector3.UP,towards)
	p.pitch=dip
	await _tick(46)
	_check(p.position.distance_to(at)<.35 and p.is_on_floor(),"Stable setup at "+str(at))

func _key(code:Key)->void:
	for held in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=held
		root.push_input(e)
	await _tick(4)

func _run()->void:
	if DisplayServer.get_name()!="headless":
		folder=OS.get_environment("VISTA_SHOTS")
		if not folder.is_empty():DirAccess.make_dir_recursive_absolute(folder)
	g=load("res://main.tscn").instantiate()
	g._save_file="user://vista-banks-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _tick(12)
	await _key(KEY_F5)
	s=g.story
	p=g.player
	g.settings.options.quality=2
	g.settings._apply("quality")
	for i in 3:
		s.travel(i)
		for j in 680:
			await physics_frame
			if s.flow=="play" and is_instance_valid(s.stage) and s.stage.location==i:break
		if s.flow!="play" or not is_instance_valid(s.stage) or s.stage.location!=i:
			_check(false,"Travel "+str(i))
			break
		await _tick(23)
		var vista=s.stage.vista
		_check(vista._active,"Stage active")
		if i==0:
			var joinery=vista._joinery
			if not joinery:
				_check(false,"No joinery")
				continue
			_check(is_instance_valid(joinery.shops),"West bank present")
			if is_instance_valid(joinery.shops):
				_check(joinery.shops.mesh.get_surface_count()==1,"Single shop batch")
				_check(is_equal_approx(joinery.shops.visibility_range_end,114.),"Distance cap")
			_check(joinery.slots.size()==2,"Two batches")
			for entry in joinery.slots:
				var anchor:MeshInstance3D=entry[0]
				_check(anchor.get_surface_override_material(entry[1])==entry[2],"Local material")
				_check(anchor.mesh.surface_get_material(entry[1])!=entry[2],"Imported material not mutated")
			if not folder.is_empty():
				await _pose(Vector3(71.,20.,-106.7),Vector3(9.,0.,-39.3),-.137)
				_picture("loft")
				await _pose(Vector3(74.91,14.5,-80.84),Vector3(.109,0.,-1.),.078)
				_picture("ledger")
				await _pose(Vector3(80.,13.6,-143.77),Vector3(.167,0.,-1.),-.131)
				_picture("ramp")
		else:_check(not vista._joinery,"No foreign tint")
		if i==2:
			_check(not vista._perch,"No quay on the railway")
			continue
		var birds=vista._perch
		if not birds:
			_check(false,"Missing pier batch ("+str(i)+")")
			continue
		var group:MultiMeshInstance3D=birds.group
		_check(not group.visible and group.multimesh.instance_count==3,"Far budget")
		_check(group.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]!=null,"Deployment pose")
		if i==1:
			# A direct arrival at the herring pier is not a lane approach.
			await _pose(Vector3(46.92,-.364,-118.83),Vector3.FORWARD,-.16)
			Input.action_press("forward")
			await _tick(17)
			Input.action_release("forward")
			_check(not birds.armed and birds.departed==0,"The precision landing stays clear")
		var start:Vector3=APPROACH[i]
		await _pose(start,birds.outward,-.186)
		_check(birds.armed and group.visible,"On foot from land")
		var world=g.get("world")
		world.set_reduced_motion(true)
		vista._process(.24)
		_check(not group.visible,"Still mode")
		world.set_reduced_motion(false)
		world.set_effects(2,true,false,true)
		vista._process(.24)
		_check(not group.visible,"No birds")
		world.set_effects(3,true,true,true)
		vista._process(.24)
		_check(not group.visible,"Economy")
		if i==0:
			_check(not is_instance_valid(vista._joinery.shops) or not vista._joinery.shops.visible,"Hide relief")
			for row in vista._joinery.slots:
				_check(row[0].get_surface_override_material(row[1])==null,"Economy uses imported material")
		world.set_effects(2,true,true,true)
		vista._process(.24)
		_check(group.visible and birds.armed,"Re-enable")
		if i==0:_check(vista._joinery.enabled and is_instance_valid(vista._joinery.shops) and vista._joinery.shops.visible,"Re-enable wood")
		_picture(str(i)+"-near")
		var eye:Transform3D=p.camera.global_transform
		Input.action_press("forward")
		for tick in 122:
			await physics_frame
			if birds.air>=.0:break
		await _tick(14)
		Input.action_release("forward")
		_picture(str(i)+"-takeoff")
		await _tick(27)
		_picture(str(i)+"-exit")
		_check(birds.air>=.0 and birds.departed==1,"One flock")
		Input.action_press("back")
		for tick in 157:
			await physics_frame
			if (p.position-start).dot(birds.outward)<.18:break
		Input.action_release("back")
		await _tick(33)
		_check(p.position.distance_to(start)<.6,"Walk back")
		# Exact same camera for visual A/B, then advance only the ambient clock.
		await _pose(start,birds.outward,-.186)
		vista._process(8.)
		_check(not group.visible and birds.air<.0 and birds.quiet>20.,"Cooldown")
		_check(p.camera.global_position.distance_to(eye.origin)<.02 and p.camera.global_basis.z.dot(eye.basis.z)>.999,"Identical view")
		_picture(str(i)+"-return")
		vista._process(102.)
		_check(not group.visible,"No pop-in on return")
		await _pose(s.stage.anchors.task_a,birds.outward,-.186)
		_check(not group.visible and birds.quiet==.0,"Distant reset")
		await _pose(start,birds.outward,-.186)
		_check(group.visible and birds.departed==1,"Reperch on unseen edge")
	s.leave()
	g.queue_free()
	var deadline:=Time.get_ticks_msec()+460
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(6)
	print("VISTA_BANKS ",tests-failures,"/",tests)
	quit(0 if failures==0 else 1)
