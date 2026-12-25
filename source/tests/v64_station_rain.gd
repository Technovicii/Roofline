extends "res://tests/v64_pilot.gd"
## Runtime acceptance for the station's overcast and high-detail looks. All
## gameplay and persistent settings use the pilot's private throwaway state.
func _initialize():run.call_deferred()

func level(q:int,motion:=false)->void:
	game.settings.options.quality=q
	game.settings._apply("quality")
	game.world.set_reduced_motion(motion)
	await ticks(23)

func _owned(slots:Array,on:bool)->bool:
	for pair in slots:
		var original=pair[0].get_surface_override_material(pair[1])
		if original!=(pair[2] if on else null):return false
	return true

func light(n,on:bool)->bool:
	for m in n.witnesses:
		if m.get_shader_parameter("powered")!=on:return false
	return n.witnesses.size()==3

# Scan the actual continuous train body, independent of the facing mesh.
# A vent cap or the trim must not become a new grab/landing surface.
func _skin()->bool:
	var state:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	for j in 94:
		var z=lerpf(-37.41,8.10,j/93.)
		for height in [1.46,1.94,2.53,2.70,3.49]:
			var q=PhysicsRayQueryParameters3D.create(Vector3(-11.65,height,z),Vector3(-10.60,height,z),1)
			var hit=state.intersect_ray(q)
			if hit.is_empty() or absf(hit.position.x+11.17)>.001:return false
	return true

func _cold()->bool:
	return not ResourceLoader.has_cached("res://assets/v64/station/WestService.glb") and not ResourceLoader.has_cached("res://game/openstory/vista/enamel.gdshader")

func run()->void:
	await launch_game()
	await level(3)
	if not await visit(2):
		await report("YUNTAI_RAIN")
		return
	var vista=story.stage.vista
	var feed=story.stage.find_child("Restored2",true,false)
	var old=feed.visibility_changed.get_connections().size()
	var initial=story.marks[2].duplicate()
	var shapes=story.stage.find_children("*","CollisionShape3D",true,false).size()
	var lights=story.stage.find_children("*","Light3D",true,false).size()
	check(_skin(),"470 west face samples at economy entry")
	check(_cold(),"no model or shader in resource cache at economy entry")
	check(story.stage.find_child("AftSheet_2142",true,false)==null,"no cabinet in lean mode")
	check(vista._night_shift==null and not vista.is_film_active(),"no allocations at economy entry")
	await level(1)
	var n=vista._night_shift
	if not check(n!=null and n.wet_slots.is_empty(),"standard retains legacy lights only"):
		await report("YUNTAI_RAIN")
		return
	check(_cold() and not is_instance_valid(n.cabinet),"no model or shader cache in standard before cinema")
	await level(2)
	if not check(is_instance_valid(n.cabinet),"loaded only with cinematic film"):
		await report("YUNTAI_RAIN")
		return
	check(not _cold(),"film may warm the service assembly")
	var body=n.cabinet
	var detail=body if body is MeshInstance3D else body.find_child("AftSheet_2142",true,false)
	var box=detail.global_transform*detail.mesh.get_aabb()
	check(body.name!=&"WestService","keeps the original west service house by name")
	check(detail.mesh.get_surface_count()==1 and detail.mesh.surface_get_array_index_len(0)==5661,"one back panel")
	check(_skin(),"470 west face samples with detail")
	check(detail.cast_shadow==0 and detail.gi_mode==0 and detail.visibility_range_end==52.,"no lighting pass")
	check(box.position.x> -11.17 and box.end.x< -11.1295 and box.position.z> -37.54 and box.end.z<8.22,"within train width & length")
	check(box.position.y>1.45 and box.end.y<2.71,"clearance under roof")
	check(story.stage.find_children("*","CollisionShape3D",true,false).size()==shapes and story.stage.find_children("*","Light3D",true,false).size()==lights,"same lights and collision")
	var wet=n.wet_slots.duplicate()
	var ordinary=n.slots.duplicate()
	check(n.film_enabled and wet.size()==12 and _owned(wet,true),"all film surfaces")
	check(feed.visibility_changed.get_connections().size()==old+1 and light(n,false),"one passive observer")
	story.stage.apply_results([4,4,0])
	check(light(n,false),"workshop does not switch on the station")
	story.stage.apply_results([0,0,4])
	check(light(n,true) and feed.visible,"powered lamps reflected")
	for profile in [[3,false],[2,true],[2,false],[0,false],[1,false],[2,false]]:
		await level(profile[0],profile[1])
		var movie=profile[0]==2 and not profile[1]
		check(vista.is_film_active()==movie and n.film_enabled==movie and _owned(wet,movie),"materials "+str(profile))
		check(n.cabinet==body and n.cabinet.visible==movie,"cabinet reused "+str(profile))
		check(n.wet_slots==wet and _owned(ordinary,profile[0]!=3),"legacy surfaces "+str(profile))
		check(feed.visibility_changed.get_connections().size()==old+int(movie),"disconnect "+str(profile))
		if movie:check(light(n,true),"powered after re-entry")
	vista.set_film_enabled(false)
	check(not n.film_enabled and _owned(wet,false) and _owned(ordinary,true),"deliberate A")
	vista.set_film_enabled(true)
	check(n.film_enabled and _owned(wet,true) and light(n,true),"deliberate B")
	story.stage.apply_results(initial)
	check(light(n,false) and initial==story.marks[2],"no progress write")
	var train=story.stage.find_child("LastLocal",true,false)
	check(body.get_parent()==train and not body.is_processing() and not body.is_physics_processing(),"no follower script")
	var original_pose=train.transform
	var relative=train.global_transform.affine_inverse()*detail.global_transform
	# A temporary visual-only displacement, restored before physics.
	train.transform=Transform3D(Basis(Vector3.UP,.32),Vector3(.19,.27,.11))*original_pose
	check(detail.global_transform.is_equal_approx(train.global_transform*relative),"exact rigid follow in same statement")
	train.transform=original_pose
	var frame=detail.global_transform
	var bounds=detail.global_transform*detail.mesh.get_aabb()
	check(bounds==box,"exact pose restored before advancing")
	for pass_id in 3:
		vista.unmount()
		check(story.stage.find_children("AftSheet_2142","MeshInstance3D",true,false).is_empty() and not is_instance_valid(body),"same-stage detach frees shell "+str(pass_id))
		check(feed.visibility_changed.get_connections().size()==old,"same-stage release lamp")
		vista.mount(story.stage,game.world,2)
		await ticks(5)
		n=vista._night_shift
		body=n.cabinet
		if not check(is_instance_valid(body),"same-stage mount "+str(pass_id)):
			await report("YUNTAI_RAIN")
			return
		detail=body if body is MeshInstance3D else body.find_child("AftSheet_2142",true,false)
		var box_now=detail.global_transform*detail.mesh.get_aabb()
		check(body.get_parent()==train and body.is_visible_in_tree(),"attached to original parent on each remount")
		check(detail.global_transform==frame and box_now==bounds and _skin(),"identical world bounds & supports")
		check(story.stage.find_children("AftSheet_2142","MeshInstance3D",true,false).size()==1,"same-stage single sheet")
		check(feed.visibility_changed.get_connections().size()==old+1,"same-stage single observer")
	await visit(1)
	check(not is_instance_valid(body) and not is_instance_valid(feed) and not n.film_enabled and not n.enabled,"unload disconnects observer")
	await report("YUNTAI_RAIN")
