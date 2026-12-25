extends SceneTree
## Seven delivery silhouettes. Fixtures measure real vertex extents in the
## interpolated garment's local frame, not the player's collision envelope.
const Case = preload("res://game/openstory/courier_case.gd")
const Runner = preload("res://game/runner.gd")
var checks := 0
var fails := 0
var actors := []

func _initialize() -> void:
	_entry.call_deferred()

func _check(key: String, valid: bool) -> void:
	checks += 1
	if not valid: fails += 1
	print("OK " if valid else "FAIL ",key)

func _snapshot(label: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var file := OS.get_environment("YH_PHOTOS").path_join(label+".jpg")
	var err := root.get_texture().get_image().save_jpg(file,.94)
	_check("snapshot "+file,err==OK)

func _entry() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#15212e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#eaf4ff")
	env.ambient_light_energy = .66
	var light := DirectionalLight3D.new()
	light.light_color = Color("#fff0cc")
	light.light_energy = 1.19
	root.add_child(light)
	light.look_at(Vector3(.54,-.73,.84),Vector3.UP)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#dfebff")
	fill.light_energy = .49
	root.add_child(fill)
	fill.look_at(Vector3(-.3,-.2,-1.),Vector3.UP)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.environment = env
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.02
	var tiles := []
	var models := []
	for d in 3:
		for i in 3:
			var art: String = Case.FILES[d][i]
			if art.is_empty(): continue
			var runner := Runner.new()
			root.add_child(runner)
			var sleeve := Case.attach(runner,d,i)
			_check("mounted "+art,is_instance_valid(sleeve))
			if not sleeve: continue
			var parent: Node3D = runner.bag.get_node("Garment")
			_check("uses presentation leaf",sleeve.get_parent()==parent)
			_check("no gameplay geometry",sleeve.find_children("*","CollisionObject3D",true,false).size()==0 and sleeve.find_children("*","CollisionShape3D",true,false).size()==0)
			var low := Vector3.INF
			var high := -Vector3.INF
			var faces := 0
			var surfaces := 0
			for mesh in sleeve.find_children("*","MeshInstance3D",true,false):
				var local: Transform3D = parent.global_transform.affine_inverse()*mesh.global_transform
				for j in mesh.mesh.get_surface_count():
					var arr: Array = mesh.mesh.surface_get_arrays(j)
					faces += int(arr[Mesh.ARRAY_INDEX].size()/3)
					surfaces += 1
					for point in arr[Mesh.ARRAY_VERTEX]:
						var at: Vector3 = local*point
						low = low.min(at)
						high = high.max(at)
			var fit := low.x>=-.075 and high.x<=.075 and low.y>=-.303 and high.y<=-.131 and low.z>=.056 and high.z<=.194
			_check("compact "+art+" "+str(low)+" .. "+str(high),fit)
			_check("one surface < 1600 triangles",faces>240 and faces<1600 and surfaces==1)
			tiles.append(art)
			models.append(sleeve)
			actors.append(runner)
	_check("seven assets",tiles.size()==7)
	for skin in Runner.SUITS:
		for i in actors.size():
			var runner = actors[i]
			runner.position = Vector3((i%4-1.5)*.59,-.718*floorf(i/4.),.0)
			if i>3: runner.position.x += .295
			var valid: bool = runner.set_skin(skin)
			for _t in 6:
				runner.set_pose("idle",.0,Vector3.ZERO,.01667)
			_check(str(skin)+" "+str(tiles[i]),valid and models[i].visible and models[i].global_position.is_finite() and models[i].position.is_equal_approx(Case.MOUNT))
		cam.size = 1.39
		cam.position = Vector3(0.,.809,4.0)
		if DisplayServer.get_name()!="headless" and OS.get_environment("YH_PHOTOS")!="":
			await _snapshot("parcels_"+skin)
	for i in actors.size():
		var runner = actors[i]
		var sleeve = models[i]
		var min_y := INF
		var lowest := ""
		var real_y := INF
		var all_vertices := PackedVector3Array()
		for child in sleeve.find_children("*","MeshInstance3D",true,false):
			for j in child.mesh.get_surface_count():
				var mat: Transform3D = sleeve.global_transform.affine_inverse()*child.global_transform
				var points: PackedVector3Array = child.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
				all_vertices.append_array(mat*points)
		for action in ["idle","sprint","jump","fall","roll","slide","hang","climb"]:
			for step in 24:
				runner.set_traversal_phase(float(step)/24.)
				runner.set_pose(action,6.0,Vector3(0.,0.,-6.),1./60.)
				sleeve.get_node("Webbing")._process(1./60.)
				if action in ["idle","sprint","roll","slide"]:
					var frame: Transform3D = runner.global_transform.affine_inverse()*sleeve.global_transform
					var along := Vector3(frame.basis.x.y,frame.basis.y.y,frame.basis.z.y)
					for v in all_vertices:
						var h := frame.origin.y+along.dot(v)
						if h<real_y:
							real_y = h
							lowest = "%s/%d local vertical %s"%[action,step,along]
					for child in sleeve.find_children("*","MeshInstance3D",true,false):
						var aabb: AABB = child.get_aabb()
						for j in 8:
							min_y = minf(min_y,(child.global_transform*aabb.get_endpoint(j)).y-runner.position.y)
				if not sleeve.global_position.is_finite(): _check("invalid pose "+action,false)
		print("FLOOR ",tiles[i]," AABB=",min_y," vertices=",real_y," ",lowest)
		_check("surface clearance "+str(tiles[i]),real_y>=-.001)
		runner.queue_free()
	await process_frame
	print("V64_CARRY_ART %d/%d"%[checks-fails,checks])
	quit(1 if fails else 0)
