extends SceneTree
## V4.1 | Physics-driven contact and camera regression tests.
## godot --headless --fixed-fps 60 --path . --script tests/motion_v41.gd
const Player = preload("res://game/player.gd")
const Runner = preload("res://game/runner.gd")
const Keys = preload("res://game/keybindings.gd")
var player
var rig
var checks := 0
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS ", label)
	else:
		errors += 1
		printerr("FAIL ", label)

func _frames(total: int) -> void:
	for i in total: await physics_frame

func _floor_box(center: Vector3, size: Vector3) -> void:
	var slab := StaticBody3D.new()
	var body := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	body.shape = shape
	slab.add_child(body)
	slab.position = center
	root.add_child(slab)

func _run_lane(speed: float) -> void:
	var stance := clampf(2.0*minf(.194+.024*speed,.401)*clampf(.76+.148*speed,.78,2.21)/speed,.16,.59)
	var last := [Vector3.ZERO,Vector3.ZERO]
	var planted := [false,false]
	var slip := Vector3.ZERO
	var count := 0
	var contacts := 0
	var max_height := 0.
	var min_height := 1.
	var max_tilt := 0.
	for tick in 260:
		await physics_frame
		if tick < 60: continue
		for i in 2:
			var sole: Vector3 = rig.ankles[i].to_global(Vector3(0,-.078,-.065))
			var phase := fposmod(rig.phase+.5*i,1.)
			var stance_now := phase>.1*stance and phase<.93*stance
			if stance_now:
				var h: float = sole.y-player.position.y
				min_height = minf(h,min_height)
				max_height = maxf(h,max_height)
				max_tilt = maxf(max_tilt,rig.ankles[i].global_basis.y.angle_to(Vector3.UP))
				contacts += 1
				if planted[i]:
					slip += (sole-last[i]).abs()
					count += 1
			planted[i] = stance_now
			last[i] = sole
	var mean := slip*1000/maxi(count,1)
	print("Ground speed=",player.get_speed()," m/s; mean |XYZ| slip mm/physics tick=",mean,"; n=",count,"; relative height m=",min_height,"..",max_height)
	_check(absf(player.get_speed()-speed)<.02 and count>33 and contacts>48, "both feet sampled at steady "+str(speed)+" m/s")
	_check(mean.x<1.0 and mean.z<1.5 and mean.y<1.5, "stance stays fixed in depth and laterally")
	_check(min_height>-.002 and max_height<.019 and max_tilt<.16, "loaded shoes meet the contact plane")
	_check(is_equal_approx(player._foot_phase,rig.gait_angle), "eye and animated limbs share a gait clock")

func _palms() -> void:
	var drift := 0.
	var worst := 0.
	var high := 0.
	var elbow_gap := 2.
	var elbow_span := 2.
	var nearest_knee := 2.
	var nearest_toe := 2.
	var farthest_toe := .0
	var prev := [Vector3.ZERO,Vector3.ZERO]
	var contacts := 0
	var samples := 0
	var raised := [0,0]
	var start: Vector3 = player.position
	for tick in 112:
		await physics_frame
		var smallest := 1.
		var lowest := 1.
		for i in 2:
			var palm: Vector3 = rig.wrists[i].to_global(Vector3(0,-.095,0))
			var diff: Vector3 = palm-player._lip
			var elbow: Vector3 = rig.elbows[i].global_position
			var toe: Vector3 = rig.ankles[i].to_global(Vector3(0,-.055,-.21))
			nearest_toe = minf(nearest_toe,toe.z-player._lip.z)
			farthest_toe = maxf(farthest_toe,toe.z-player._lip.z)
			nearest_knee = minf(nearest_knee,rig.knees[i].global_position.z-player._lip.z-.075)
			elbow_gap = minf(elbow_gap,elbow.z-player._lip.z)
			elbow_span = minf(elbow_span,absf(elbow.x-player._lip.x))
			if diff.y>.071: raised[i] += 1
			lowest = minf(lowest,diff.y)
			high = maxf(high,diff.y)
			worst = maxf(worst,absf(diff.z+.035))
			if tick>5: smallest = minf(smallest,absf(palm.x-prev[i].x))
			prev[i] = palm
		if tick>5:
			samples += 1
			if lowest>.025 and lowest<.045: contacts += 1
			drift += smallest
	print("Shimmy displacement m=",player.position.x-start.x,"; mean support-hand drift mm/physics tick=",1000*drift/maxi(1,samples),"; grip depth error m=",worst,"; handovers=",raised)
	_check(player.state=="hang" and absf(player.position.x-start.x)>3., "real ledge traversal covers the lane")
	_check(contacts>=samples-1 and worst<.008 and high<.11, "at least one palm remains level with the coping")
	_check(raised[0]>=10 and raised[1]>=10 and drift/maxi(1,samples)<.002, "hands alternate planting and lifting, both directions")
	print("Knee clearance and toe distances m=",nearest_knee,"; ",nearest_toe,"..",farthest_toe)
	_check(nearest_knee>.0 and nearest_toe>-.005 and farthest_toe<.085, "braced shoes and knees stay outside the wall")
	_check(elbow_gap>.035 and elbow_span>.155, "elbows stay outside body and wall")

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	_floor_box(Vector3(0,-.5,0),Vector3(60,1,360))
	_floor_box(Vector3(17,.94,-2.5),Vector3(20,1.88,2))
	player = Player.new()
	root.add_child(player)
	rig = player.visual
	player.respawn(Vector3(0,.05,70.))
	await _frames(16)
	var faces := 0
	for mesh in Runner._wardrobe.values():
		faces += mesh.surface_get_array_index_len(0)/3
	print("Rig triangles=",faces,"; opaque joint surfaces=",Runner._wardrobe.size())
	_check(faces<19000 and Runner._wardrobe.size()<=17, "courier uses fewer than 19k triangles and no new draw surfaces")
	var facing: float = player.avatar_pivot.rotation.y
	player.yaw = .91
	await _frames(24)
	_check(rig.head.rotation.y > .29 and rig.spine.rotation.y>.019 and is_equal_approx(facing,player.avatar_pivot.rotation.y), "gaze and shoulders follow camera without turning the body")
	player.yaw = 0.
	Input.action_press("forward")
	await _run_lane(Player.WALK_SPEED)
	Input.action_press("sprint")
	await physics_frame
	Input.action_release("sprint")
	await _run_lane(Player.SPRINT_SPEED)
	player.use_gear("speed")
	await _run_lane(Player.SPRINT_SPEED*Player.SPEED_SCALE)
	player.set_first_person(true)
	await _frames(12)
	_check(rig._body_stale and rig._view.visible and is_equal_approx(player._foot_phase,rig.gait_angle), "first-person skips hidden IK and retains gait phase")
	player.set_comfort({"reduced_motion":true})
	await _frames(15)
	_check(is_zero_approx(player._bob_weight) and is_zero_approx(player.camera.rotation.z), "motion reduction prevents camera oscillation")
	player.set_first_person(false)
	Input.action_release("forward")
	player.respawn(Vector3(17,.05,-.70))
	await _frames(22)
	Input.action_press("grab")
	await _frames(2)
	Input.action_release("grab")
	await _frames(22)
	_check(player.state=="hang", "caught a physical ledge")
	for move in ["left","right"]:
		Input.action_press(move)
		await _palms()
		Input.action_release(move)
		await _frames(17)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(70)
	_check(player.position.y>1.80 and player.is_on_floor(), "mantle still exits onto the correct roof")
	print("MOTION_V41_PASS_COUNT=",checks-errors,"/",checks)
	quit(1 if errors else 0)
