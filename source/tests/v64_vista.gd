extends SceneTree
## Isolated atmosphere integration contract for all three districts.
## A compatibility window also covers the sky, water, people and wind.
const LIGHTING := preload("res://game/visual_atmosphere.gd")
const CAST := preload("res://game/v6_cast.gd")
const VISTA := preload("res://game/openstory/vista.gd")
class Fixture extends Node3D:
	var residents: Dictionary = {}
	var atlas: Array = [{"a":Vector2(0,0),"b":Vector2(30,30),"level":0.}]
	var _water_mat := StandardMaterial3D.new()
var checks := 0
var failed := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)
func _capture(cam: Camera3D, case_id: String, from: Vector3, to: Vector3) -> void:
	if DisplayServer.get_name()=="headless": return
	cam.position = from
	cam.look_at(to)
	await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	check(not im.is_empty(),"Empty frame "+case_id)
	var output := OS.get_environment("VISTA_SHOTS")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
		check(im.save_jpg(output.path_join(case_id+".jpg"),.94)==OK,"Write "+case_id)
func _run() -> void:
	var parent := Node3D.new()
	root.add_child(parent)
	var world = LIGHTING.install(parent)
	var camera := Camera3D.new()
	parent.add_child(camera)
	camera.far = 1500.
	camera.current = true
	for i in 3:
		var stage := Fixture.new()
		parent.add_child(stage)
		var surface := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		surface.mesh = sheet
		surface.material_override = stage._water_mat
		surface.position.y = VISTA.WATER_Y[i]
		if i!=2: stage.add_child(surface)
		var live := Node3D.new()
		var dormant := Node3D.new()
		for source in [live,dormant]:
			stage.add_child(source)
			source.add_to_group(&"v64_lift")
			source.set_meta("height",16.)
			source.set_meta("radius",6.)
			source.position = Vector3(-12. if source==live else 12.,8.,-26.)
		dormant.hide()
		var resident := CAST.make("xuyao")
		stage.add_child(resident)
		resident.rotation.y = PI
		stage.residents["test"] = resident
		var eye := resident.find_child("xuyao_Eyes",true,false) as MeshInstance3D
		var coat := resident.find_child("xuyao_Base",true,false) as MeshInstance3D
		var clay := coat.mesh.surface_get_material(0)
		var base_eye := eye.material_override
		var base_coat := coat.material_override
		var different := MeshInstance3D.new()
		resident.add_child(different)
		different.hide()
		different.mesh = coat.mesh
		var custom := StandardMaterial3D.new()
		different.material_override = custom
		var vista := VISTA.new()
		stage.add_child(vista)
		world.set_chapter_profile([1,5,10][i])
		var original: Sky = world.environment.sky
		var old_material := original.sky_material
		var old_size := original.radiance_size
		var old_fog: float = world.environment.fog_density
		var old_sun: Basis = world.sun.basis
		var old_air: int = world.environment.fog_mode
		vista.mount(stage,world,i)
		check(vista._active and vista.get_parent()==stage,"Mount")
		check(eye.material_override!=null and eye.material_override!=coat.material_override,"Separate eyelids and fibre")
		check(coat.material_override is ShaderMaterial and coat.material_override!=base_coat,"Local resident shading bound without editing base")
		check(coat.mesh.surface_get_material(0)==clay,"Do not overwrite imported material")
		check(different.material_override==custom,"Existing material override survives")
		await _capture(camera,"portrait"+str(i),Vector3(0.,1.48,1.85),Vector3(0.,1.31,0.))
		check(world.environment.sky==original,"Preserve host sky handle")
		check(original.sky_material==vista._sky_mat and old_material!=vista._sky_mat,"Plate attached")
		check(world.sun.basis.z.dot(vista._star)>.999,"Sun azimuth")
		check(not world.birds.visible,"Legacy birds hidden")
		check(vista._shore!=null,"Faults")
		check(vista._lanterns!=null,"Lanterns")
		check(vista._water_node.mesh.size.x>1300.,"Coastline")
		check(is_equal_approx(vista._water_node.position.y,VISTA.WATER_Y[i]),"Tide level")
		check((vista._water.get_shader_parameter("shelf") as Texture2D).get_width()==1024,"Shallows lookup")
		check(vista.find_children("*","CollisionShape3D",true,false).is_empty(),"No physical objects")
		check(vista._sources.size()==2,"Two sources")
		var mm: MultiMesh = vista._curls.multimesh
		check(mm.instance_count==2,"Wind batch")
		check(mm.get_instance_transform(0).origin==live.position or DisplayServer.get_name()=="headless","Live wind")
		check(mm.get_instance_transform(1).origin.y< -180. or DisplayServer.get_name()=="headless","Dormant wind")
		dormant.show()
		check(mm.get_instance_transform(1).origin==dormant.position or DisplayServer.get_name()=="headless","Enable wind")
		dormant.hide()
		check(mm.get_instance_transform(1).origin.y< -180. or DisplayServer.get_name()=="headless","Disable wind")
		if i!=2:
			check(vista._flight!=null,"Bird model")
			check(vista._flight.visible,"Birds")
			var route := VISTA._route(i)
			check(route.sample_baked(0.).distance_to(route.sample_baked(route.get_baked_length()))<.01,"Closed path")
			check(route.get_baked_length()>180.,"Path scale")
		check((vista._return!=null)==(not VISTA.GRAZE[i].is_empty()),"Local spill")
		await _capture(camera,"fine"+str(i),Vector3(0.,14.,7.),Vector3(0.,17.,-66.))
		await _capture(camera,"south"+str(i),Vector3(0.,8.,-27.),Vector3(0.,14.,105.))
		vista.reflect_results([0,4,4])
		check(not vista._powered and vista._reply==0.,"Side tasks do not energise the main receiver")
		vista.reflect_results([3,4,4])
		check(not vista._powered and not vista._relaying,"Unconfirmed west and east repairs remain quiet")
		if i==1: await _capture(camera,"beacon-off",Vector3(85.,19.,-115.),Vector3(52.,0.,-143.))
		vista.reflect_results([7,4,4])
		check(vista._powered and vista._relaying and vista._reply==0.,"First confirmed hand-in starts the return")
		vista._process(.84)
		var progress := vista._reply
		check(progress>.10 and progress<.4,"Single soft wave")
		vista.reflect_results([7,7,4])
		check(is_equal_approx(progress,vista._reply),"A duplicate callback cannot restart the ripple")
		vista._process(5.8)
		check(not vista._relaying and vista._reply==1.,"Settles")
		check(is_equal_approx(vista._water.get_shader_parameter("response"),1.),"Water settled")
		check(is_equal_approx(vista._mountain.get_shader_parameter("response"),1.),"Windows settled")
		vista.reflect_results([7,7,7])
		check(not vista._relaying and vista._reply==1.,"Redelivery is static")
		if i==1: await _capture(camera,"beacon-on",Vector3(85.,19.,-115.),Vector3(52.,0.,-143.))
		if i==0: await _capture(camera,"village-on",Vector3(0.,14.,7.),Vector3(0.,17.,-66.))
		if i==2: await _capture(camera,"station-on",Vector3(0.,8.,-27.),Vector3(0.,14.,105.))
		world.set_reduced_motion(true)
		vista._process(.27)
		check(vista._still,"Motion toggle")
		vista.reflect_results([0,0,0])
		vista.reflect_results([4,0,0])
		check(not vista._relaying and vista._reply==1.,"Reduced motion commits statically")
		check(bool(vista._water.get_shader_parameter("still")),"Still water")
		check(bool(vista._wind.get_shader_parameter("still")),"Still winds")
		if i!=2: check(not vista._flight.visible,"Still birds")
		world.set_reduced_motion(false)
		world.set_effects(3,true,true,true)
		vista._process(.27)
		check(vista._economy and not vista._still,"Economy")
		check(world.environment.sky.sky_material==vista._sky_mat,"Low sky restored")
		check(vista._lanterns.visible==(i!=1),"Economy keeps only settlement silhouettes")
		vista.reflect_results([0,0,0])
		vista.reflect_results([4,0,0])
		check(not vista._relaying and vista._reply==1.,"Economy commits statically")
		if vista._return!=null: check(not vista._return.visible,"Low spill")
		if i!=2: check(not vista._flight.visible,"Low birds")
		await _capture(camera,"low"+str(i),Vector3(0.,14.,7.),Vector3(0.,17.,-66.))
		world.set_effects(1,true,true,true)
		vista._process(.27)
		check(not vista._economy and world.sun.shadow_enabled,"Medium shadow")
		check(vista._lanterns.visible,"Medium details")
		check(live.visibility_changed.get_connections().size()==1,"Single listener")
		live.free()
		vista.unmount()
		check(dormant.visibility_changed.get_connections().size()==0,"Unbound")
		check(eye.material_override==base_eye and coat.material_override==base_coat,"Original resident material references restored")
		check(different.material_override==custom,"External material remains")
		check(world.environment.sky==original,"Dome restored")
		check(original.sky_material==old_material and old_size==original.radiance_size,"Restore exact host plate")
		check(is_equal_approx(world.environment.fog_density,old_fog),"Fog restored")
		check(world.environment.fog_mode==old_air,"Fog algorithm restored")
		check(world.sun.basis.is_equal_approx(old_sun),"Sun restored")
		check(surface.mesh==sheet and surface.material_override==stage._water_mat,"Original water")
		check(surface.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"Original water shadow flag")
		check(vista.get_child_count()==0,"Visual layer released")
		vista.mount(stage,world,i)
		check(vista._sources.size()==1,"Surviving source")
		check(vista._reply==1. and not vista._relaying,"Re-enter without replay")
		world.set_effects(3,true,true,true)
		vista._process(.27)
		vista.unmount()
		check(world.environment.sky.sky_material==world._lean,"Leave with economy sky")
		check(not world.bounce.visible,"Low-spec bounce unchanged")
		# Simulate a map interrupted between restoring the fine profile and
		# drawing its first frame. This used to strand a pair of GL textures.
		vista.mount(stage,world,i)
		check(world.environment.sky==original and original.radiance_size==Sky.RADIANCE_SIZE_32,"Low entry")
		check(vista._sky_mat.get_shader_parameter("plate")==VISTA.ROLL[i],"Correct district sky")
		world.set_effects(2,true,true,true)
		if i==2:surface.free()
		stage.free()
		await process_frame
		check(world.environment.sky==original and original.sky_material==world.film,"Interrupted return to film")
		check(original.radiance_size==Sky.RADIANCE_SIZE_128 and world.bounce.visible,"Interrupted full profile")
		check(world.sun.shadow_enabled,"Interrupted full shadows")
	parent.free()
	await process_frame
	print("VISTA_RESULT ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
