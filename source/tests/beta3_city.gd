extends SceneTree
## Production-root acceptance: entry point, city-specific art and LOD, original bodies.
## Pass a writable output folder after -- for optional native production captures.
var game
var checks:=0
var failed:=0
var out:=""
var view:Camera3D
func _initialize() -> void:
	call_deferred("_run")
func _expect(ok:bool,what:String) -> void:
	checks+=1
	if not ok: failed+=1
	print(("PASS " if ok else "FAIL ")+what)
func _key(code:Key) -> void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e)
	await physics_frame
	await physics_frame
func _capture(id:String) -> void:
	if out.is_empty(): return
	for frame in 12: await process_frame
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img:=root.get_texture().get_image()
	_expect(not img.is_empty() and img.save_jpg(out.path_join(id+".jpg"),.94)==OK,id)
	print("STAMP ",id," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _look(id:String,at:Vector3,target:Vector3,fov:=55.) -> void:
	view.global_position=at
	view.look_at(target,Vector3.UP)
	view.fov=fov
	view.make_current()
	await _capture(id)
func _run() -> void:
	if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size()>0:
		out=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(out)
		root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-%s.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	var city=game.city
	var kit=city.get_node_or_null("HarborWorks")
	_expect(kit!=null,"Original Blender city collection in production tree")
	if not kit:
		quit(1)
		return
	print("HARBOR WORKS ",kit.counts," full=",kit.total_count," details=",kit.fine_count," batches=",kit.batches," near=",kit.fine_batches)
	_expect(city.playable_roof_count==441 and city.courses.size()==4,"441 roofs and 4 races")
	_expect(kit.find_children("*","CollisionShape3D",true,false).is_empty(),"art imports no gameplay shapes")
	_expect(city.find_children("*","CollisionShape3D",true,false).size()==7233,"all original 7233 city colliders")
	_expect(kit.counts.size()==11 and kit._meshes.size()==18,"11 families / 18 authored mesh tiers")
	for id:String in kit._meshes:
		var m:Mesh=kit._meshes[id]
		var attr:=m.surface_get_arrays(0)
		var uvs:PackedVector2Array=attr[Mesh.ARRAY_TEX_UV]
		var paint:PackedColorArray=attr[Mesh.ARRAY_COLOR]
		var valid:=true
		for uv:Vector2 in uvs:
			if uv.x<.021 or not is_equal_approx(roundf(uv.x*8.-.5),uv.x*8.-.5):
				valid=false
				break
		_expect(valid and paint.size()>4 and uvs.size()==paint.size() and m.get_surface_count()==1,"%s : paint, finish map, single surface"%id)
	var persistent:=0
	var fine:=0
	var hardware_count:=0
	for node:Node in kit.find_children("*","MultiMeshInstance3D",true,false):
		var mm:MultiMesh=node.multimesh
		var aabb:=mm.custom_aabb
		if node.visibility_range_end>0.:
			fine+=mm.instance_count
			var clearance:float=node.visibility_range_end-node.visibility_range_end_margin-aabb.size.length()*.5
			if clearance<34.8: failed+=1
		else:
			persistent+=mm.instance_count
		if mm.use_colors and mm.use_custom_data and mm.mesh and aabb.has_volume(): hardware_count+=1
	_expect(persistent==kit.total_count and fine==kit.fine_count and hardware_count==kit.batches,"all batches have correct permanent or near geometry")
	await _capture("01-menu")
	await _key(KEY_ENTER)
	_expect(game.phase=="play","Enter starts the real course")
	await _capture("02-run")
	city.set_low_spec(true)
	_expect(kit.visible and not kit._close.visible,"iGPU removes trim only")
	await _capture("03-low")
	city.set_low_spec(false)
	_expect(kit._close.visible,"normal detail restored")
	if not out.is_empty():
		game.hud.visible=false
		game.player.visible=false
		view=Camera3D.new()
		game.add_child(view)
		view.far=1130.
		view.near=.045
		await _look("04-vault",Vector3(2.22,1.03,24.62),Vector3(4.,.752,21.8),51.)
		await _look("05-wall",Vector3(-1.28,1.8,24.655),Vector3(-6.5,2.4,19.84),58.)
		await _look("06-fan",Vector3(4.32,2.18,8.141),Vector3(6.,.86,6.),47.)
		await _look("07-sky",Vector3(-3.07,6.35,28.23),Vector3(.7,10.26,-70.),47.)
		await _look("08-cargo",Vector3(9.47,2.28,-1.11),Vector3(6.,1.,-6.),44.)
		var tank:Vector3=city.roof_point(2,-3)+Vector3(-6,-.1,-6)
		await _look("09-tank",tank+Vector3(-4.2,2.59,5.39),tank+Vector3.UP*1.89,49.)
		game.world.apply_preset(1)
		await _look("10-chiller-day",Vector3(7.26,2.75,7.963),Vector3(6.,.96,6.),48.)
	print("HARBOR_CHECKS ",checks," errors=",failed)
	game.free()
	quit(1 if failed else 0)
