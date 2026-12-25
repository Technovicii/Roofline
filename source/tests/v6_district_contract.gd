extends SceneTree
## Tests the real Blender-imported scene memberships/colliders, not drafts.
## Full user movement and chapter flow are exercised separately.
var g
var checks:=0
var issues:=0
var snapshots: Dictionary={}
func _initialize(): _start.call_deferred()
func _check(ok: bool,what: String):
	checks+=1
	if not ok: issues+=1
	print("PASS " if ok else "FAIL ",what)
func _frame(count:=3):
	for i in count: await physics_frame
func _global_nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
func _start():
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-district-v6-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _frame()
	if not is_instance_valid(g.story):
		_check(false,"production stage/controller present");quit(1);return
	g.story.open()
	if not g.story_active():
		_check(false,"story active");quit(1);return
	for lap in 2:
		for i in 7:
			var s=g.story.stage
			if not s.swap(i):
				_check(false,"GLB district present index "+str(i));continue
			s.grade([0,3,8,10,7,11,9][i])
			await _frame()
			var find:=s.place.find_children("*","MeshInstance3D",true,false) as Array
			_check(not find.is_empty() and s.bodies.size()>=10,"real meshes & authored collision markers "+str(s.DISTRICTS[i]))
			var start_pos: Vector3 = s.urban.pos(0) if s.urban.active() else Vector3.ZERO
			var ray:=PhysicsRayQueryParameters3D.create(start_pos+Vector3.UP*1.1,start_pos-Vector3.UP*1.1,1,[g.player.get_rid()])
			var vis: Dictionary=s.get_world_3d().direct_space_state.intersect_ray(ray)
			_check(not vis.is_empty() and absf(vis.position.y-start_pos.y)<.19,"coherent floor at authored player spawn "+str(s.DISTRICTS[i]))
			var count:=_global_nodes()
			if lap==0: snapshots[i]=count
			else:
				_check(absi(count-int(snapshots.get(i,count)))<6,"same scene retake does not accumulate scene nodes "+str(s.DISTRICTS[i]))
			print("DISTRICT ",s.DISTRICTS[i]," meshes=",find.size()," colliders=",s.bodies.size()," phase=",g.phase)
	g._show_menu()
	await _frame()
	_check(g.city.is_inside_tree() and g.menu_camera.current and not g.story_active(),"restore both the legacy scene and menu camera")
	print("V6_DISTRICT_CONTRACT ",checks-issues,"/",checks)
	quit(1 if issues else 0)
