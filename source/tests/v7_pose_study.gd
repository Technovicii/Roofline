extends SceneTree
## Neutral light rig for eyeballing the real model poses and materials.
## Not a gameplay camera. Native GL, -- <output-directory>.
const Form = preload("res://game/runner.gd")
const Wing = preload("res://game/v6_wings.gd")
const Tug = preload("res://game/escape/pursuer.gd")
var out: String
var stage:= Node3D.new()
var cam:=Camera3D.new()
var rider
var failures:=0
func _initialize() -> void:call_deferred("_run")
func _plate(label:String,at:Vector3,target:Vector3,fov:=33.) -> void:
	cam.fov=fov
	cam.position=at
	cam.look_at(target)
	cam.force_update_transform()
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	var img:=root.get_texture().get_image()
	if img.save_jpg(out.path_join(label+".jpg"),.97)!=OK:failures+=1
	print("V7 POSE ",label)

func _run() -> void:
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,540)
	root.add_child(stage)
	var w:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("333D49")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("DFEBFF")
	env.ambient_light_energy=.44
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	w.environment=env
	stage.add_child(w)
	var key:=DirectionalLight3D.new()
	key.light_color=Color("FCE5C9")
	key.light_energy=1.03
	key.rotation_degrees=Vector3(-36,138,0)
	stage.add_child(key)
	var bounce:=DirectionalLight3D.new()
	bounce.light_color=Color("F5F1EA")
	bounce.light_energy=.97
	bounce.rotation_degrees=Vector3(-24,-37,0)
	stage.add_child(bounce)
	stage.add_child(cam)
	cam.current=true
	await process_frame
	if not "--skip-runner" in OS.get_cmdline_user_args():
		rider=Form.new()
		stage.add_child(rider)
		var chosen := "kite" if "--kite" in OS.get_cmdline_user_args() else "ferry"
		rider.set_skin(chosen)
		for state in ["idle","sprint","crouch","wallrun","hang","roll","slide","fall"]:
			var speed:float=8. if state in ["sprint","wallrun","fall","roll","slide"] else 0.
			var vel:=Vector3(0,-2. if state=="fall" else 0.,-speed)
			var wing:Node3D
			if state=="fall":
				wing=Wing.new()
				rider.spine.add_child(wing)
				wing.set_deployed(true)
				rider.set_flight_pose(true)
				rider.set_pilot_trim(.26,false,false)
			for j in 29:
				rider.set_motion_hint(vel,-1.,0.)
				rider.set_traversal_phase(j/58.)
				rider.set_pose(state,speed,vel,1./60.)
				await process_frame
			var target:=Vector3.UP*.92
			if state=="slide" or state=="roll" or state=="crouch":target.y=.59
			match state:
				"idle":
					await _plate(chosen+"-head",Vector3(.51,1.61,-1.3),Vector3(0,1.514,0),30.)
					await _plate(chosen+"-shoulder",Vector3(-.46,1.75,1.49),Vector3(0,1.31,0),31.)
					await _plate(chosen+"-back",Vector3(.3,1.45,3.45),target)
				"fall":
					await _plate(chosen+"-glide",Vector3(-1.34,2.92,3.8),target,42.)
				"hang":
					await _plate(chosen+"-hang",Vector3(1.25,1.11,3.32),target,39.)
				_:
					await _plate(chosen+"-"+state,Vector3(2.24,target.y+.39,-1.91),target,39.)
			if is_instance_valid(wing):wing.free()
		rider.free()
	if "--skip-gannet" not in OS.get_cmdline_user_args():
		var tug:=Tug.new()
		stage.add_child(tug)
		tug.set_process(false)
		tug.transform=Transform3D.IDENTITY
		tug._shell.transform=Transform3D.IDENTITY
		if tug._hubs.size()!=2:failures+=1
		if tug.find_children("*","CollisionObject3D",true,false).size()>0:failures+=1
		await _plate("gannet-red",Vector3(-1.26,1.13,-3.43),Vector3.ZERO,32.)
		tug._tint(true)
		await _plate("gannet-blue",Vector3(.87,-.36,-3.31),Vector3.ZERO,30.)
		await _plate("gannet-back",Vector3(1.35,1.95,3.35),Vector3.ZERO,32.)
		tug.free()
	print("V7_POSE failures ",failures)
	quit(1 if failures else 0)
