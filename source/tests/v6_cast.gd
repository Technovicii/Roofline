extends SceneTree
## Standalone consistency test. godot --headless --path . --script res://tests/v6_cast.gd
const Cast = preload("res://game/v6_cast.gd")
var assertions := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, desc:String) -> void:
	assertions += 1
	if not ok:
		push_error(desc)
		failed += 1

func low_point(parts:Array) -> float:
	var low := 10000.0
	for limb:MeshInstance3D in parts:
		for point:Vector3 in limb.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			low = minf(low, (limb.global_transform*point).y)
	return low

func run() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(.53,1.72,-1.86)
	cam.look_at(Vector3(0,1.53,0))
	check(Cast.canonical("阿栖")=="aqi" and Cast.canonical("林苒")=="linran","Alias mismatch")
	for id:String in Cast.INDEX:
		var a := Cast.make(id)
		root.add_child(a)
		a.set_process(false)
		var all := a.find_children("*","MeshInstance3D",true,false)
		check(all.size()>=5, id+": missing Blender scene")
		if all.is_empty():
			a.free()
			continue
		var feet := low_point(all)
		check(absf(feet)<.002,id+": not on the ground %.4f" % feet)
		var face := a.find_child(id+"_Head",true,false) as MeshInstance3D
		var eyes := a.find_child(id+"_Eyes",true,false) as MeshInstance3D
		var lips := a.find_child(id+"_Lip",true,false) as MeshInstance3D
		check(eyes!=null and lips!=null and face!=null,id+": missing head pivots")
		if not (eyes and lips and face):
			a.free()
			continue
		check(eyes.global_position.z < -.055,id+": not facing -Z")
		check(absf(eyes.global_position.y-(float(Cast.INDEX[id])-.14))<.065,id+": eye height")
		a.call("speak",true)
		var blink := false
		var talking := false
		for i in 300:
			a.call("_process",1.0/60.0)
			blink = blink or eyes.scale.y < .15
			talking = talking or lips.scale.y > 1.44
		check(blink and talking,id+": eye/lip animation")
		check(face.rotation.y<-.1,id+": gaze has wrong yaw")
		a.call("speak",false)
		for i in 20:
			a.call("_process",1.0/60.0)
		check(absf(lips.scale.y-1.)<.001,id+": lingering speech")
		if id=="zhou" or id=="linran":
			var legs := a.find_children("*Ankle","MeshInstance3D",true,false)
			check(legs.size()==2,id+": foot articulation")
			var worst := 100.
			var air := 0.0
			var l: MeshInstance3D = legs.front()
			var rest := l.global_position
			for n in 32:
				a.call("pace",n/32.0)
				var low := low_point(legs)
				worst = minf(worst,low)
				air = maxf(air,low)
			print("  ",id," cycle min/max foot height ",snappedf(worst,.0001)," / ",snappedf(air,.0001))
			check(absf(worst)<.015 and air>.025 and air<.30,id+": stride height")
			a.call("pace",-1.)
			check(l.global_position.distance_to(rest)<.001,id+": stride reset")
		if id=="linran":
			var gesture := a.find_child(id+"_Gesture",true,false) as Node3D
			a.call("wave",true)
			for i in 50:
				a.call("_process",1./60.)
			check(gesture.global_position.y>1.32, "station wave: elbow failed to rise")
			a.call("wave",false)
			for i in 49:
				a.call("_process",1./60.)
			check(gesture.global_position.y<1.14, "station wave: elbow failed to rest")
		print("✓ ",id," ",all.size()," articulated pieces")
		a.free()
	for key in ["","?"]:
		var blank := Cast.make(key)
		root.add_child(blank)
		blank.call("speak",true)
		blank.call("pace",0.25)
		blank.call("_process",1./60.)
		check(blank.get_child_count()==0,"non-person stage direction")
		blank.free()
	cam.free()
	print("YANHUI CAST ",assertions-failed,"/",assertions)
	quit(1 if failed else 0)
