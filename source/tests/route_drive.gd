extends SceneTree
var roof
var p
func _initialize() -> void:
	call_deferred("drive")
func drive() -> void:
	for a in ["left","right","forward","back","jump","sprint","crouch","grab","view","restart"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	roof=load("res://game/city.gd").new()
	root.add_child(roof)
	p=load("res://game/player.gd").new()
	root.add_child(p)
	p.set_comfort({"toggle_sprint": false}) # V3 route fixture
	p.respawn(roof.spawn_point)
	var points:Array=roof.route_points
	var target := 0
	var jumped := false
	for i in 8:
		await physics_frame
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 5200:
		await physics_frame
		Input.action_release("jump")
		var diff:Vector3=points[target]-p.global_position
		diff.y=0
		if diff.length()<0.98:
			print("Reached roof ",target+1," of ",points.size()," at frame ",i)
			target+=1
			jumped=false
			if target==points.size():
				print("CLEARED FULL ROUTE without warps or checkpoint resets")
				quit(0)
				return
			diff=points[target]-p.global_position
			diff.y=0
		p.yaw=atan2(-diff.x,-diff.z)
		if target>0 and not jumped:
			var a:Vector3=points[target-1]
			var line:Vector3=points[target]-a
			line.y=0
			if (p.global_position-a).dot(line.normalized())>8.0 and p.is_on_floor():
				jumped=true
				Input.action_press("jump")
		if p.global_position.y<-10:
			printerr("fell at ",i," trying roof ",target+1," ",p.global_position)
			quit(1)
			return
	printerr("timed out at ",p.global_position)
	quit(1)
