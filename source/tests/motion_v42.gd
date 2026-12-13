extends SceneTree
## V4.2: check the actual courier through a sprint, grab, press and step.
## godot --headless --fixed-fps 60 --path . --script tests/motion_v42.gd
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
	if ok:
		print("PASS ", label)
	else:
		errors += 1
		printerr("FAIL ", label)

func _frames(count: int) -> void:
	for i in count: await physics_frame

func _floor_box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	root.add_child(body)

func _sprint() -> void:
	player.respawn(Vector3(0,.05,60.))
	await _frames(20)
	Input.action_press("forward")
	Input.action_press("sprint")
	await physics_frame
	Input.action_release("sprint")
	var startup := 0.
	var stroke := 0.
	var shoulder_span := 0.
	var clearance := 1.
	var wrist_peak := 0.
	var swing_error := 0.
	for frame in 145:
		await physics_frame
		if frame < 42:
			startup = maxf(startup,rig._inertia)
			continue
		var left: Vector3 = rig.wrists[0].global_position-player.position
		var right: Vector3 = rig.wrists[1].global_position-player.position
		var knee: Vector3 = rig.knees[0].global_position-rig.knees[1].global_position
		stroke = maxf(stroke,absf(left.z-right.z))
		wrist_peak = maxf(wrist_peak,maxf(left.y,right.y))
		shoulder_span = maxf(shoulder_span,absf(rig.arms[0].position.z-rig.arms[1].position.z))
		clearance = minf(clearance,minf(-left.x,right.x))
		# Peak front hand and contralateral knee should travel together.
		if absf(left.z-right.z)>.54 and knee.z*(left.z-right.z)>.01:
			swing_error += 1.
	print("Sprint • start impulse ",startup,"; stroke ",stroke,"; peak wrist ",wrist_peak,"; shoulder travel ",shoulder_span)
	_check(startup>.4 and absf(rig._inertia)<.001, "push-off settles at constant speed")
	_check(stroke>.55 and wrist_peak>1.05 and shoulder_span>.035, "elbow and shoulder pump up to the chest")
	_check(clearance>.10 and swing_error<2., "opposite knee leads the arm without wrist crossover")
	Input.action_release("forward")
	await _frames(6)
	_check(rig._inertia<-.26, "deceleration reverses the torso response")

func _mantle(start: Vector3, facing: Vector3, move: String) -> void:
	player.respawn(start,facing)
	await _frames(20)
	_check(absf(rig._inertia)<.001, "checkpoint clears launch and braking momentum")
	Input.action_press("grab")
	await _frames(2)
	Input.action_release("grab")
	await _frames(17)
	if move!="":
		Input.action_press(move)
		await _frames(55)
		Input.action_release(move)
		await _frames(17)
	_check(player.state=="hang","acquired ledge "+str(facing))
	var anchor: Vector3 = player._lip
	var frame: Basis = rig.global_basis.transposed()
	var palms := [rig.wrists[0].to_global(Vector3(0,-.095,0)),rig.wrists[1].to_global(Vector3(0,-.095,0))]
	var plant := Vector3.INF
	var lead_drift := 0.
	var support_drift := 0.
	var elbow_gap := 5.
	var knee_gap := 5.
	var toe_gap := 5.
	var foot_gap := 5.
	var wrist_gap := 5.
	var loaded := 0
	var tested := 0
	var planted := 0
	Input.action_press("jump")
	for tick in 60:
		await physics_frame
		if tick==1: Input.action_release("jump")
		if player.state!="climb": continue
		var progress: float = player._action_phase()
		for i in 2:
			var palm: Vector3 = rig.wrists[i].to_global(Vector3(0,-.095,0))
			var elbow: Vector3 = frame*(rig.elbows[i].global_position-anchor)
			var knee: Vector3 = frame*(rig.knees[i].global_position-anchor)
			var toe: Vector3 = frame*(rig.ankles[i].to_global(Vector3(0,-.055,-.21))-anchor)
			var sole: Vector3 = frame*(rig.ankles[i].to_global(Vector3(0,-.081,-.065))-anchor)
			if progress<(.45 if i==0 else .62):
				tested += 1
				support_drift = maxf(support_drift,palm.distance_to(palms[i]))
				elbow_gap = minf(elbow_gap,elbow.z)
			if knee.y < .06: knee_gap = minf(knee_gap,knee.z)
			if toe.y < .0: toe_gap = minf(toe_gap,toe.z)
			if sole.z<0: foot_gap = minf(foot_gap,sole.y)
			if i==0 and progress>.65 and progress<.84:
				if plant==Vector3.INF: plant = sole
				lead_drift = maxf(lead_drift,sole.distance_to(plant))
				planted += 1
			if progress>.55 and progress<.62 and i==1:
				wrist_gap = minf(wrist_gap,rig.wrists[0].global_position.distance_to(palms[0]))
				if palm.distance_to(palms[i])<.004: loaded += 1
	print("Mantle ",facing," • hand drift ",support_drift*1000.," mm; sole drift ",lead_drift*1000.," mm; elbow/knee/toe/sole clearance ",Vector4(elbow_gap,knee_gap,toe_gap,foot_gap))
	_check(tested>34 and support_drift<.006 and elbow_gap>.06,"pressed palms stay on the lip while elbows rotate outside")
	_check(loaded>=2 and wrist_gap>.095, "one arm recovers before the weight-bearing hand")
	_check(knee_gap>.076 and toe_gap>-.004 and foot_gap>-.004, "knees and shoes clear the coping before crossing")
	_check(planted>=6 and absf(plant.y)<.004 and plant.z<-.15 and lead_drift<.003, "front sole stays planted through support transfer")
	_check(player.position.y>1.83 and player.is_on_floor(),"movement exits onto the real ledge")

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	_floor_box(Vector3(0,-.5,0),Vector3(60,1,200))
	_floor_box(Vector3(17,.94,-2.5),Vector3(20,1.88,2))
	_floor_box(Vector3(-2.5,.94,-19),Vector3(2,1.88,18))
	player = Player.new()
	root.add_child(player)
	rig = player.visual
	await _frames(2)
	var faces := 0
	for mesh in Runner._wardrobe.values():
		faces += mesh.surface_get_array_index_len(0)/3
	print("Rig triangles=",faces,"; surfaces=",Runner._wardrobe.size())
	_check(faces<=17896 and Runner._wardrobe.size()==17, "V4.1 courier geometry and surface budgets")
	await _sprint()
	await _mantle(Vector3(17,.05,-.70),Vector3.FORWARD,"")
	await _mantle(Vector3(-.70,.05,-19),Vector3.LEFT,"right")
	print("MOTION_V42_PASS_COUNT=",checks-errors,"/",checks)
	quit(1 if errors else 0)
