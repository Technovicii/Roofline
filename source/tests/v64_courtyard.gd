extends SceneTree
## Standalone turntable of the seven opt-in district residents. Verify actual
## GLB pivots, cast compatibility, skin colours, stage stature and tool silhouette.
const Cast = preload("res://game/v6_cast.gd")
const Practice = preload("res://game/openstory/harbor_trials.gd")
const Cases = preload("res://game/openstory/cases.gd")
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
	var data := Cases.districts()
	for d in 3:
		for i in Practice.ART[d].size():
			var id: String = Practice.IDS[i]
			var model: String = data[d].npcs[id].model
			var path := Practice.model_path(d,i)
			_check("art file for "+id,ResourceLoader.exists(path))
			var height: float = Practice.STATURE[d][i]
			var actor := Cast.make(model,path,height)
			root.add_child(actor)
			actor.call("set_district_role",Practice.ACTIVITY[d][i])
			var figure := actor.get_child(0) as Node3D
			_check("variant scene loaded: "+path,figure.scene_file_path==path)
			_check("linked head, chest and voice: "+model,actor.get("_head")!=null and actor.get("_body")!=null and actor.get("_mouth")!=null and actor.get("_eyes")!=null)
			_check("linked hand: "+model,actor.get("_gesture")!=null)
			var min_y := INF
			var max_y := -INF
			for child in figure.find_children("*","MeshInstance3D",true,false):
				var box: AABB = child.global_transform * child.get_aabb()
				min_y = minf(min_y,box.position.y)
				max_y = maxf(max_y,box.end.y)
			_check("standing at street level: %.3f"%min_y,absf(min_y)<.035)
			_check("stature includes headwear: %.3f ± %.3f"%[max_y,height],absf(max_y-height)<.09)
			actors.append(actor)
	if DisplayServer.get_name()!="headless" and OS.get_environment("YH_PHOTOS")!="":
		cam.position = Vector3(0,1.05,-4.2)
		cam.look_at(Vector3(0,.905,0),Vector3.UP)
		for angle in [0.,PI*.5,PI]:
			var serial := 0
			for actor in actors:
				actor.position = Vector3((3-serial)*.616,0,0)
				actor.rotation.y = angle
				serial += 1
			cam.size = 2.55
			await _snapshot("seven_"+str(roundi(rad_to_deg(angle))))
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 43.
		for i in actors.size():
			for j in actors.size(): actors[j].visible = j==i
			var actor = actors[i]
			actor.position = Vector3.ZERO
			actor.rotation.y = .22
			actor.call("speak",true)
			var y: float = actor.height_m-.39
			cam.position = Vector3(-.65,y+.12,-1.08)
			cam.look_at(Vector3(.02,y,0),Vector3.UP)
			await _snapshot("portrait_%d"%i)
	for actor in actors: actor.queue_free()
	await process_frame
	print("V64_COURTYARD %d/%d"%[checks-fails,checks])
	quit(1 if fails else 0)

