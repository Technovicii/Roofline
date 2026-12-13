extends SceneTree
## Driver-independent camera cadence checks. Each test observes AFTER the player
## presents the current image. No teleport, camera correction or frame skipping
## during a sample window. The fixed-fps option controls only the simulated clock.
## Native, uncapped runs use "-- --measure" to report elapsed draw intervals
## without imposing a machine-specific throughput target.
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
class Sampler extends Node:
	signal image
	func _process(_delta: float) -> void:
		image.emit()
var p
var observer: Sampler
var measure := false
var failed := 0
var frames := 180
var stamp := 0
var elapsed: Array[float] = []
var measuring := false

func _initialize() -> void:
	call_deferred("_run")

func _solid(center: Vector3, extents: Vector3) -> void:
	var body := StaticBody3D.new()
	var hull := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = extents
	hull.shape = shape
	body.add_child(hull)
	body.position = center
	root.add_child(body)

func _ticks(count: int) -> void:
	for i in count: await physics_frame

func _check(ok: bool, title: String) -> void:
	if not ok and not measure:
		failed += 1
		printerr("FAIL ", title)

func _start(at: Vector3, first := false) -> void:
	for key in Keys.ACTIONS: Input.action_release(key)
	p.set_first_person(first)
	p.respawn(at)
	await _ticks(35)

func _run_line(name: String, at: Vector3, action: String, axis: Vector3, first := false) -> void:
	await _start(at, first)
	Input.action_press(action)
	Input.action_press("sprint")
	await _ticks(2)
	Input.action_release("sprint")
	await _ticks(41)
	var repeated := 0
	var worst := 0.
	var old := 0.
	var max_z := -INF
	measuring = true
	for i in frames + 1:
		await observer.image
		var pos: Vector3 = p.camera.get_camera_transform().origin
		var current := pos.dot(axis)
		if i > 0:
			var inc := current - old
			if inc < .0001: repeated += 1
			worst = maxf(worst, absf(inc - p.get_process_delta_time() * Player.SPRINT_SPEED))
		max_z = maxf(max_z, pos.z)
		old = current
	measuring = false
	print("%s: repeated=%d/%d max_step_residual_mm=%.3f" % [name, repeated, frames, worst * 1000.])
	_check(repeated == 0 and worst < .00015, name + " continuous translation")
	if action == "right":
		_check(max_z > 1.0 and max_z < 1.75, "contracted boom clears the wall")

func _look() -> void:
	await _start(Vector3(0, .05, 30))
	var worst := 0.
	var max_error := 0.
	var old := Vector3.ZERO
	var prior := Vector3.ZERO
	measuring = true
	for i in frames + 1:
		await observer.image
		var pos: Vector3 = p.camera.get_camera_transform().origin - p.aim.global_position
		var ideal: Vector3 = p.boom.global_basis.z * p.boom.spring_length
		if i > 0:
			worst = maxf(worst, ((pos-old)-(ideal-prior)).length())
			max_error = maxf(max_error, pos.distance_to(ideal))
		old = pos
		prior = ideal
		# Same raw axis as an unhandled mouse event; works under --headless.
		p.yaw = wrapf(p.yaw + p.get_process_delta_time()*4.5, -PI, PI)
		p.aim.rotation.y = p.yaw
	measuring = false
	print("orbit: max_axis_residual_mm=%.3f max_step_residual_mm=%.3f" % [max_error*1000.,worst*1000.])
	_check(max_error < .001 and worst < .001, "orbit tracks raw mouse between sweeps")

func _lens() -> void:
	await _start(Vector3(0,.05,30))
	Input.action_press("forward")
	Input.action_press("sprint")
	await _ticks(2)
	Input.action_release("sprint")
	await _ticks(16)
	var old := 0.
	var held := 0
	var n := 0
	var clock := 0.
	while clock < 0.42:
		await observer.image
		clock += p.get_process_delta_time()
		var f: float = p.camera.fov
		if n>0 and absf(f-old) < .00001: held += 1
		n += 1
		old = f
	print("fov: repeated=%d/%d" % [held,n-1])
	_check(held == 0, "sprint FOV changes on presentation frames")

func _turn_over() -> void:
	await _start(Vector3(90,4.05,-9.56))
	Input.action_press("crouch")
	await _ticks(7)
	Input.action_press("grab")
	await _ticks(2)
	Input.action_release("grab")
	await _ticks(4)
	var old := 0.0
	var elapsed_turn := 0.0
	var held := 0
	var n := 0
	while elapsed_turn < .22:
		await observer.image
		elapsed_turn += p.get_process_delta_time()
		var angle: float = p.aim.rotation.y
		if n>0 and absf(angle_difference(old,angle)) < .00001: held += 1
		n += 1
		old = angle
	print("grip turn: repeated=%d/%d" % [held,n-1])
	_check(held == 0 and p.state=="hang","reverse-grip rotation smooths the scripted turn without buffering the mouse")

func _after_draw() -> void:
	var now := Time.get_ticks_usec()
	if measuring and stamp > 0: elapsed.append((now-stamp)*.001)
	stamp = now if measuring else 0

func _run() -> void:
	measure = "--measure" in OS.get_cmdline_user_args()
	if measure and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_after_draw)
	Keys.install(Keys.DEFAULTS)
	_solid(Vector3(0,-.5,0),Vector3(512,1,512))
	_solid(Vector3(0,2,2),Vector3(512,4,.4))
	_solid(Vector3(90,2,-6),Vector3(8,4,8))
	p = Player.new()
	root.add_child(p)
	observer = Sampler.new()
	observer.process_priority = 100
	root.add_child(observer)
	await _ticks(8)
	print("camera cadence: simulation=%.2f Hz physics=%d jitter=%.2f" % [1./p.get_process_delta_time(), Engine.physics_ticks_per_second, Engine.physics_jitter_fix])
	await _run_line("clear",Vector3(0,.05,-10),"forward",Vector3.FORWARD)
	await _run_line("contracted",Vector3(-50,.05,0),"right",Vector3.RIGHT)
	await _run_line("eyes",Vector3(0,.05,-10),"forward",Vector3.FORWARD,true)
	await _look()
	await _lens()
	await _turn_over()
	if elapsed.size() > 1:
		elapsed.sort()
		var end := elapsed.size()-1
		print("native frame_post_draw n=%d / median %.3f ms / p95 %.3f ms / p99 %.3f ms / worst %.3f ms" % [elapsed.size(),elapsed[roundi(end*.50)],elapsed[roundi(end*.95)],elapsed[roundi(end*.99)],elapsed[end]])
	print("BETA_TIMING_FAILURES=", failed)
	quit(1 if failed else 0)
