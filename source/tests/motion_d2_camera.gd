extends SceneTree
## Run with --headless --fixed-fps 60 and --headless --fixed-fps 144.
## Fixed-fps here means render pacing only; physics stays at 60 ticks/s.
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
var p
var tick
var errors := 0
var checks := 0
class FrameProbe extends Node:
	signal rendered()
	func _process(_dt: float) -> void:
		rendered.emit()

func _initialize() -> void:
	call_deferred("_test")

func _check(valid: bool, caption: String) -> void:
	checks += 1
	if valid:
		print("PASS ",caption)
	else:
		errors += 1
		printerr("FAIL ",caption,", cam ",p.camera.global_position," runner ",p.position," state ",p.state)

func _ticks(n: int) -> void:
	for _i in n: await physics_frame

func _block(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	root.add_child(body)

func _start(at: Vector3) -> void:
	for action in Keys.ACTIONS: Input.action_release(action)
	p.respawn(at)
	await _ticks(12)

func _run() -> void:
	Input.action_press("forward")
	Input.action_press("sprint")
	await _ticks(2)
	Input.action_release("sprint")

func _steady(first: bool) -> void:
	p.set_first_person(first)
	await _start(Vector3(0,.05,48))
	await _run()
	await _ticks(50)
	var skipped := 0
	var worst := 0.
	var sample_count := 0
	var min_z := INF
	var max_z := -INF
	var last_z := INF
	var posed := true
	var expected_fps := 0.
	for i in 120:
		await tick.rendered
		var z: float = p.camera.global_position.z
		var step: float = p.get_process_delta_time()
		expected_fps = 1. / step
		if i>0:
			var dx := last_z - z
			if dx < 0.001: skipped += 1
			worst = maxf(worst,absf(dx-Player.SPRINT_SPEED*step))
			sample_count += 1
		last_z = z
		var relative: float = z - p.position.z
		min_z = minf(min_z,relative)
		max_z = maxf(max_z,relative)
		for skin in p._skins:
			posed = posed and skin.global_transform.is_finite() and skin.transform.origin.length() < 0.70
	var scope := "first" if first else "third"
	print(scope,": render target %.1f fps / " % expected_fps, sample_count, " intervals; repeats ", skipped, ", worst travel residual ", worst, " m, relative z ", min_z,"..",max_z)
	_check(posed and p._skins.size()==(4 if first else 17), scope+" garments interpolate independently from the rig")
	# Use a deterministic --fixed-fps target for cadence assertions.
	if absf(expected_fps-60.)<.1 or expected_fps>=75.:
		_check(skipped==0 and worst<0.0001,scope+" straight travel advances evenly between fixed ticks")
		if expected_fps>=75.:
			_check(p._sample_written and max_z-min_z>.065 and max_z-min_z<.16,scope+" subframes stay within one tick")
		else:
			_check(not p._sample_written,scope+" native 60 fps pays no subframe cost")
	var target := Vector3(6,.06,44)
	p.respawn(target)
	var exact: Vector3 = target + Vector3.UP * (1.59 if first else 1.57) + p.boom.global_basis.z * p.boom.spring_length
	var restored: bool = p.camera.global_position.distance_to(exact)<.002
	for skin in p._skins: restored = restored and skin.transform.is_equal_approx(Transform3D.IDENTITY)
	_check(restored,scope+" warp immediately clears preceding pose, eye and arm offset")

func _clearance() -> void:
	p.set_first_person(true)
	await _start(Vector3(10,.05,10))
	await _run()
	var inside := 0
	var min_clearance := INF
	var phase := 0
	for _i in 480:
		await tick.rendered
		if p.position.z < 3.45 and phase==0:
			phase=1
			Input.action_press("crouch")
		if p.position.z < 1.4 and phase==1:
			phase=2
			Input.action_release("crouch")
		var eye: Vector3=p.camera.global_position
		if absf(eye.z)<2.02:
			inside += 1
			min_clearance = minf(min_clearance,1.1-eye.y)
		if p.position.z < -5.0: break
	print("Beam samples ",inside,", minimum headroom ",min_clearance," m")
	_check(inside>10 and min_clearance>.12 and p.position.z< -4.9,"interpolated first-person eye stays below 1.10 m beam")
	p.set_first_person(false)
	await _start(Vector3(-10,.05,-.54))
	_check(p.camera.position.z<.45 and not p.avatar_pivot.visible, "near-wall third person never exposes hood interior")
	await _run()
	var crossed := false
	for i in 180:
		await tick.rendered
		if p.camera.global_position.z>-.10: crossed=true
		if p.position.z< -7.: break
	_check(not crossed and p.camera.position.z>3.14 and p.avatar_pivot.visible, "arm clears rear wall progressively without clipping")

func _orbit() -> void:
	# Four solid sides. Rotate the orbit between physics frames in the same
	# way a mouse event updates aim, including on a high-refresh monitor.
	for side in [-1.,1.]:
		_block(Vector3(0,2.,-20.+2.2*side),Vector3(4.8,4.,.4))
		_block(Vector3(2.2*side,2.,-20.),Vector3(.4,4.,4.8))
	await _start(Vector3(0,.05,-18.85))
	var outside := 0
	for i in 340:
		await tick.rendered
		var pos: Vector3 = p.camera.global_position - Vector3(0,0,-20)
		if maxf(absf(pos.x),absf(pos.z))>1.99: outside+=1
		p.yaw=wrapf(p.yaw+.043,-PI,PI)
		p.aim.rotation.y=p.yaw
	_check(outside==0, "swept camera stays inside a four-wall chamber during fast orbit")

func _mouse() -> void:
	if DisplayServer.get_name() == "headless": return
	await _start(Vector3(0,.05,10))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _ticks(8)
	for first in [false,true]:
		p.set_first_person(first)
		p.set_comfort({"sensitivity":1.5,"reduced_motion":true,"fov":83.})
		await _ticks(4)
		var orig: float = p.yaw
		var old_pitch: float = p.pitch
		var move := InputEventMouseMotion.new()
		move.screen_relative = Vector2(53.,-17.)
		root.push_input(move,true)
		_check(absf(angle_difference(orig-53.*1.5*Player.BASE_SENSITIVITY,p.aim.rotation.y))<.0001 and absf(p.boom.rotation.x-(old_pitch+17.*1.5*Player.BASE_SENSITIVITY))<.0001, "raw mouse look reaches the camera before another physics tick, view "+str(first))
		_check(is_zero_approx(p.camera.rotation.z) and is_equal_approx(p.camera.fov,83. if first else 72.), "stabilized gain does not roll or pulse")

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	_block(Vector3(0,-.50,0), Vector3(40,1,160))
	_block(Vector3(10,1.40,0), Vector3(4,.6,4))
	_block(Vector3(-10,1.80,.25),Vector3(4,3.6,.5))
	p = Player.new()
	root.add_child(p)
	tick = FrameProbe.new()
	tick.process_priority = 100
	root.add_child(tick)
	await _steady(false)
	await _steady(true)
	await _clearance()
	await _orbit()
	await _mouse()
	print("CAMERA_D2_PASS_COUNT=",checks-errors,"/",checks)
	quit(1 if errors else 0)
