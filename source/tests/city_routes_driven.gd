extends SceneTree
## Integration test with real player acceleration, collision, gravity and input.
## Respawn once per starting line, then steer only by yaw and jump at each lip.
var city
var runner
var fails := 0

func _initialize() -> void:
	call_deferred("_start")

func _start() -> void:
	for a in ["left","right","forward","back","jump","sprint","crouch","grab","view","restart"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	city=load("res://game/city.gd").new()
	if "--low-spec" in OS.get_cmdline_user_args(): city.set_low_spec(true)
	root.add_child(city)
	runner=load("res://game/player.gd").new()
	root.add_child(runner)
	runner.set_comfort({"toggle_sprint": false}) # V3 route fixture
	await physics_frame
	await physics_frame
	var space:=root.world_3d.direct_space_state
	var low:=INF
	var high:=-INF
	var max_dy:=0.0
	for z in range(-city.RADIUS,city.RADIUS+1):
		for x in range(-city.RADIUS,city.RADIUS+1):
			var p:Vector3=city.roof_point(x,z)
			low=minf(low,p.y)
			high=maxf(high,p.y)
			if x<city.RADIUS: max_dy=maxf(max_dy,absf(p.y-city.roof_point(x+1,z).y))
			if z<city.RADIUS: max_dy=maxf(max_dy,absf(p.y-city.roof_point(x,z+1).y))
			var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.1,p-Vector3.UP*.3,1)
			var hit:=space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y-p.y+.1)>.03:
				printerr("unsafe roof center ",p)
				fails+=1
	for p in city.pickups:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.1,p-Vector3.UP*.15,1))
		if hit.is_empty() or not is_equal_approx(hit.position.y+10.0,p.y+10.0):
			printerr("unsupported pickup ",p)
			fails+=1
	print("%d roofs, %.2f m relief, max adjacent Δy %.2f, %d bridges, %d pickups" % [city.playable_roof_count,high-low,max_dy,city.bridges.size(),city.pickups.size()])
	for rail in city.highlines:
		await _ride(rail)
	for course in city.courses:
		await _drive(course)
	print("City route failures: ",fails)
	quit(1 if fails else 0)

func _drive(course:Dictionary) -> void:
	for a in ["forward","sprint","jump"]: Input.action_release(a)
	runner.respawn(course.spawn)
	var points:Array=course.points
	var target:=0
	var next_gate:=0
	var jumped:=false
	for i in 8: await physics_frame
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in range(points.size()*252):
		await physics_frame
		Input.action_release("jump")
		var pos:Vector3=runner.global_position
		if next_gate<course.gates.size() and pos.distance_to(course.gates[next_gate])<2.5:
			next_gate+=1
		var diff:Vector3=points[target]-pos
		diff.y=0
		if diff.length()<.98:
			target+=1
			jumped=false
			if target==points.size():
				print("%s: %.1f m, %d roofs, %d/%d gates in %d frames without warp/fall" % [course.title,course.length,points.size(),next_gate,course.gates.size(),i])
				if next_gate!=course.gates.size(): fails+=1
				return
			diff=points[target]-pos
			diff.y=0.
		runner.yaw=atan2(-diff.x,-diff.z)
		if target>0 and not jumped:
			var a:Vector3=points[target-1]
			var line:Vector3=points[target]-a
			line.y=0
			if (pos-a).dot(line.normalized())>8.0 and runner.is_on_floor():
				jumped=true
				Input.action_press("jump")
		if pos.y<-16:
			printerr(course.title," fell between roofs ",target," / ",target+1," at ",pos)
			fails+=1
			return
	printerr(course.title," timed out on leg ",target," at ",runner.global_position)
	fails+=1

func _ride(rail:Dictionary) -> void:
	for a in ["forward","sprint","jump"]: Input.action_release(a)
	var axis:Vector3=rail.axis
	var start:Vector3=rail.entry-axis*.99+Vector3.UP*.1
	var mid:Vector3=(rail.a+rail.b)*.5
	var jumped:=false
	var peak:=-INF
	runner.respawn(start,axis)
	for i in 8: await physics_frame
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in range(1800):
		await physics_frame
		Input.action_release("jump")
		var p:Vector3=runner.global_position
		peak=maxf(peak,p.y)
		if rail.gap and not jumped and (p-mid).dot(axis)>-3.15:
			Input.action_press("jump")
			jumped=true
		if (p-rail.exit).dot(axis)>-.50 and peak>=rail.a.y-.1:
			print("Elevated spur from ",rail.entry," length %.1f m, reached exit, jump: "%rail.entry.distance_to(rail.exit),jumped)
			return
		if p.y<-16. or ((p-rail.a).dot(axis)>2.0 and (p-rail.b).dot(axis)<-2.0 and p.y<rail.a.y-.12):
			printerr("Missed elevated spur ",rail.entry," at ",p)
			fails+=1
			return
	printerr("Timed out over elevated spur ",rail.entry," at ",runner.global_position)
	fails+=1
