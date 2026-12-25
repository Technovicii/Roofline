extends "res://tests/v64_harbor_winch.gd"
## -- lean tests low-spec first entry, before a player increases fidelity.
## -- quiet_exit leaves while both economy and reduced motion are on.
## Stage-level film QA. Rendering flags may change; locations, route and
## story marks must not. Use independently from movement regression tests.
var picks:=[]
# Validate the four top corners against the actual packed Blender mesh.
# No adjacent face may inherit a painted corner shared by interpolation.
func _exact_match(node:MeshInstance3D,slot:int)->bool:
	var arrays=node.mesh.surface_get_arrays(slot)
	var mesh_points=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	var indices=arrays[Mesh.ARRAY_INDEX]
	var used:={}
	var corners:={}
	for i in mesh_points.size():
		var v:Vector3=node.global_transform*mesh_points[i]
		var n:Vector3=node.global_basis*normals[i]
		if absf(absf(v.x-18.)-2.84)<.012 and absf(absf(v.z+114.5)-4.5)<.012 and absf(n.y-.99771)<.00049:
			if absf(v.y+(v.z+110.)*.61/9.)>.013:return false
			used[i]=true
			corners[Vector2i(signi(roundi(v.x-18.)),signi(roundi(v.z+114.5)))]=true
	var hits:=0
	for j in range(0,indices.size(),3):
		var n:=0
		for k in 3:
			if used.has(indices[j+k]):n+=1
		if n==3:hits+=1
		elif n>0:return false
	return hits==2 and corners.size()==4

func _setup_camera(walk):
	for id in ["WaitingGallery","Sluice_Filter","Fresnel_Lantern","Power0_LastLight"]:
		var node=walk.find_child(id,true,false)
		if not node:continue
		for i in node.mesh.get_surface_count():
			var m=node.mesh.surface_get_material(i)
			if m and m.resource_name.begins_with("共岸"):
				picks.append([node,i,m])

func _has_effect(enabled:bool):
	for c in picks:
		var src=c[0].mesh.surface_get_material(c[1])
		if not is_same(src,c[2]):return false
		var active=c[0].get_surface_override_material(c[1])
		if enabled and not active is ShaderMaterial:return false
		if not enabled and active!=null:return false
	return true

func _run():
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-glass-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	if "lean" in flags:game.world.set_low_spec(true)
	await _tap(KEY_F5)
	s=game.story
	_test(s.flow=="shelf","F5 opened the district list")
	s.travel(1)
	await _f(62)
	p=game.player
	w=s.stage
	if not is_instance_valid(w) or s.flow!="play":
		await _finish(4);return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	_setup_camera(w)
	var v=w.vista
	var world=v._world
	_test(picks.size()==4,"No lost Blender slots")
	var pier=w.find_child("Extension_Catwalk",true,false)
	var tea=w.find_child("TicketsAndTea",true,false) as MeshInstance3D
	var plank=tea.mesh.surface_get_material(3)
	_test(plank.resource_name=="Weathered larch" and _exact_match(tea,3),"Only two plank triangles at the tea house")
	var base_plate=pier.mesh.surface_get_material(0)
	_test(base_plate.resource_name.begins_with("共岸"),"Raw steel packing still available")
	var beacon=w.find_child("Power0_LastLight",true,false)
	var sign=w.find_child("Power2_FirstCatch",true,false)
	var at:Vector3=p.position
	_test(not beacon.visible and not sign.visible,"Neither event shown on arrival")
	if "lean" in flags:
		_test(v._economy and not v._harbor_glass and _has_effect(false),"No extra allocations on a cold economy entry")
		world.set_low_spec(false)
	for quality in [2,0,3,1,2]:
		world.set_effects(quality,true,true,true)
		for quiet in [false,true,false]:
			world.set_reduced_motion(quiet)
			await _f(32)
			var economy:bool=quality==3
			var film:bool=v.is_film_active() and not economy
			_test(v._economy==economy and v._still==quiet,"Settings reached the panorama: tier %d, still %s"%[quality,quiet])
			_test(_has_effect(not economy),"Original materials retained, correct finish tier %d"%quality)
			var ramp=tea.get_surface_override_material(3)
			_test((ramp is ShaderMaterial and ramp.shader.resource_path.ends_with("harbor_timber.gdshader") and ramp.get_shader_parameter("boards")==plank.albedo_texture and ramp.get_shader_parameter("ribs")==plank.normal_texture) if film else ramp==null,"Film-only larch uses the imported maps")
			_test(tea.mesh.surface_get_material(3)==plank and tea.get_surface_override_material(0)==null and tea.get_surface_override_material(1)==null and tea.get_surface_override_material(2)==null,"Other tea house surfaces untouched")
			var plate=pier.get_surface_override_material(0)
			_test((plate is ShaderMaterial and plate.shader.resource_path.ends_with("harbor_piles.gdshader")) if film else plate==null,"Pier treatment only on the film grade")
			_test(pier.mesh.surface_get_material(0)==base_plate and pier.get_surface_override_material(1)==null and pier.get_surface_override_material(3)==null,"Base material and walkable wood and concrete unchanged")
			var controller=v._harbor_glass
			if not controller:
				_test(economy,"No overlays owned outside the active district")
				continue
			var live:bool=is_instance_valid(controller._sources) and controller._sources.visible
			_test(live==film,"Practical lights active only for cinema")
			if live:
				_test(controller._sources.get_child_count()==2,"One small pool at each of two sites")
				for bulb in controller._sources.get_children():
					_test(bulb is SpotLight3D and not bulb.shadow_enabled and bulb.distance_fade_enabled and bulb.distance_fade_begin+bulb.distance_fade_length<=25.,"No unbounded spill or shadow maps")
			if not economy:
				var surface=beacon.get_surface_override_material(0)
				_test(surface and surface.get_shader_parameter("spin")== (film and not quiet),"Lens follows motion preference")
	_test(not beacon.visible and not sign.visible and s.marks[1]==[0,0,0],"Display cannot power the lighthouse or fish stall")
	_test(p.position.distance_to(at)<.05 and actions.is_empty(),"No action or relocation")
	_test(w.get_node("PortPilot").phase==0 and w.get_node("Sounding").phase==0,"Ferry and optional ring remain untriggered")
	if "quiet_exit" in flags:
		world.set_low_spec(true)
		world.set_reduced_motion(true)
		await _f(32)
		_test(v._economy and v._still and _has_effect(false),"Reduced and economy profile before leaving")
	var parent_ref=weakref(v._harbor_glass) if v._harbor_glass else null
	var light=v.find_child("PierPractical",true,false)
	var lamp_ref=weakref(light) if is_instance_valid(light) else null
	game._show_menu()
	# Director.leave() just detached the stage. Check the actual four
	# instances in this frame, before the deferred free releases them.
	_test(_has_effect(false),"Menu detached all four material overrides")
	_test(pier.get_surface_override_material(0)==null and pier.get_active_material(0)==base_plate,"Original pier returned before returning to city")
	_test(tea.get_surface_override_material(3)==null and tea.get_active_material(3)==plank,"Larch returned before city load")
	game._start_free()
	await _f(18)
	_test(not parent_ref or not parent_ref.get_ref(),"Binder released with the district")
	_test(not lamp_ref or not lamp_ref.get_ref(),"Light group freed with the district")
	_test(not root.find_child("PierPractical",true,false),"No film light in the original city")
	_test(game.free_run and game.phase=="play" and game.city.is_inside_tree() and not s.active and not is_instance_valid(w),"Playable city restored")
	await _finish()
