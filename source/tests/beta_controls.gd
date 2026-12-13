extends SceneTree
## Production capsule, runner rig and input map. No fake collision contacts.
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
var p
var stage := Node3D.new()
var logbook: Array[String] = []
var checks := 0
var failures := 0

func _initialize() -> void:
	_test.call_deferred()

func _check(ok: bool, caption: String) -> void:
	checks += 1
	if ok:
		print("PASS ",caption)
	else:
		failures += 1
		printerr("FAIL ",caption," ",p.state," ",p.position," ",p.velocity," ",logbook)

func _solid(center: Vector3,size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	body.position = center
	stage.add_child(body)

func _edge(code: Key,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _ticks(n: int) -> void:
	for i in n: await physics_frame

func _tap(code: Key) -> void:
	_edge(code,true)
	await _ticks(2)
	_edge(code,false)

func _start(at: Vector3,first := false) -> void:
	for key in Keys.DEFAULTS + [KEY_I, KEY_J]: _edge(key,false)
	p.set_first_person(first)
	p.respawn(at)
	await _ticks(15)
	logbook.clear()

func _run() -> void:
	_edge(KEY_W,true)
	await _tap(KEY_SHIFT)

func _reach(z: float, n := 170) -> void:
	for i in n:
		if p.position.z <= z: return
		await physics_frame

func _vault_rollout(first: bool) -> void:
	var grab := KEY_J if first else KEY_E
	var crouch := KEY_I if first else KEY_CTRL
	var layout := Keys.DEFAULTS.duplicate()
	layout[Keys.ACTIONS.find("grab")] = grab
	layout[Keys.ACTIONS.find("crouch")] = crouch
	Keys.install(layout)
	await _start(Vector3(0,.08,13), first)
	await _run()
	await _reach(6.)
	_edge(crouch,true)
	await _reach(1.76)
	_check(p.state=="slide" and p._low, "slide through first beam, first-person="+str(first))
	await _tap(grab)
	_check(p.state=="slide" and p.capsule.height < 1.0, "early E cannot stand inside lintel")
	await _reach(1.03,14)
	_check(p.state=="vault" and not p._low and logbook==["滑铲","撑跃"],"buffered E converts only after beam clears")
	_edge(crouch,false)
	for i in 40:
		if p.state=="vault" and p._action_phase()>.59: break
		await physics_frame
	_edge(crouch,true)
	for i in 28:
		if p.state=="slide": break
		await physics_frame
	_check(p.state=="slide" and p.is_on_floor() and p.position.y>.80 and logbook.count("滑铲")==2,"fresh hold bridges vault to actual deck slide")
	await _reach(-3.1,40)
	_check(p._low and p.position.z < -3.0 and p.get_speed()>5., "slide enters upper beam with retained motion")
	await _reach(-4.74,40)
	await _tap(KEY_SPACE)
	_edge(crouch,false)
	await _ticks(12)
	print("PHYSICAL CHAIN: ",logbook)
	_check(logbook==["滑铲","撑跃","滑铲","滑铲接跳"] and p.state=="jump" and p.velocity.y>2.0,"chained exit with one supported takeoff")
	Keys.install(Keys.DEFAULTS)

func _roll_plant() -> void:
	await _start(Vector3(10,.05,16.))
	await _run()
	await _reach(12.0)
	await _tap(KEY_SPACE)
	await _ticks(35)
	await _tap(KEY_C)
	for i in 30:
		if p.state=="roll": break
		await physics_frame
	await _ticks(20)
	await _tap(KEY_E)
	_check(p.state=="roll" and p._low and p.is_on_floor(),"roll cannot cancel before foot plant")
	await _ticks(8)
	_check(p.state=="vault" and logbook==["起跳","落地翻滚","撑跃"],"rolling exit meets a real low rail without second grab")
	await _ticks(10)
	await _tap(KEY_SPACE)
	await _ticks(10)
	_check(p.state=="jump" and logbook.count("借力接跳")==1,"fresh jump links off the supported lip")

func _rejects() -> void:
	for variant in ["held","release","pause","air"]:
		var x := 20 if variant=="air" else 30
		await _start(Vector3(x,.05,9.))
		await _run()
		await _reach(3.1)
		if variant=="held": _edge(KEY_C,true)
		await _reach(1.2)
		await _tap(KEY_E)
		for i in 35:
			if p.state=="vault" and p._action_phase()>.60: break
			await physics_frame
		if variant!="held": _edge(KEY_C,true)
		await _ticks(2)
		if variant=="release": _edge(KEY_C,false)
		if variant=="pause":
			paused = true
			await _ticks(6)
			paused = false
		await _ticks(24)
		_check(logbook.has("撑跃") and logbook.count("滑铲")== (1 if variant=="held" else 0), "no free slide from "+variant)
	await _start(Vector3(40,.05,9.))
	await _run()
	await _reach(3.)
	_edge(KEY_C,true)
	await _reach(1.1)
	await _tap(KEY_E)
	await _ticks(9)
	_check(p.position.z>.28 and not logbook.has("撑跃") and not logbook.has("抓住屋檐"),"low transfer never bypasses a tall wall")

func _escape() -> void:
	await _start(Vector3(-12,.05,48))
	p.set_escape_run(true)
	await _ticks(25)
	_check(p.state=="sprint" and absf(p.velocity.z+Player.SPRINT_SPEED)<.01,"autorun reaches normal sprint speed without injecting actions")
	await _tap(KEY_SHIFT)
	_edge(KEY_D,true)
	await _ticks(47)
	_check(p.velocity.x>4.0 and p.velocity.z< -8.0 and not Input.is_action_pressed("forward"),"course-relative steering independent of Shift")
	_edge(KEY_D,false)
	_edge(KEY_S,true)
	await _ticks(19)
	_check(absf(p.velocity.z+Player.WALK_SPEED)<.01,"brake returns to jogging pace")
	_edge(KEY_S,false)
	p.yaw = PI
	p.set_escape_heading(Vector3.RIGHT)
	await _ticks(35)
	_check(p.velocity.x>9.1 and absf(p.velocity.z)<.01,"heading changes independently of mouse yaw")
	p.set_escape_heading(Vector3.FORWARD)
	await _ticks(39)
	await _tap(KEY_SPACE)
	await _ticks(5)
	var motion: Vector3 = p.velocity
	var at: Vector3 = p.position
	var eye: Vector3 = p.camera.global_position
	var phase: float = p.visual.gait_angle
	var shift := Vector3(0,0,256)
	p.offset_run_origin(shift)
	stage.position += shift
	_check(p.state=="jump" and motion==p.velocity and (p.position-at-shift).length()<.0001 and p.visual.gait_angle==phase,"floating origin retains velocity, flight and gait")
	_check((p.camera.global_position-eye-shift).length()<.0001,"camera and body rebase together")
	await _ticks(50)
	_check(p.is_on_floor() and p.velocity.z< -9. and absf(p.position.z-at.z-256.+50.*9.2/60.)<.01, "touchdown on rebased collision floor")
	stage.position -= shift
	await _start(Vector3.ZERO)
	await _ticks(20)
	_check(not p.sprint_enabled() and p.get_speed()<.001 and p.state=="idle","respawn restores manual controls")

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	root.add_child(stage)
	_solid(Vector3(0,-.5,0),Vector3(140,1,180))
	_solid(Vector3(0,1.4,3.08),Vector3(5,.60,3.36))
	_solid(Vector3(0,.44,-9),Vector3(5,.88,18))
	_solid(Vector3(0,2.28,-4),Vector3(5,.60,2.80))
	_solid(Vector3(10,.43,-.30),Vector3(5,.86,.60))
	_solid(Vector3(20,.43,-.30),Vector3(5,.86,.60))
	_solid(Vector3(30,.44,-9),Vector3(5,.88,18))
	_solid(Vector3(40,1.,-5),Vector3(5,2.,10))
	p = Player.new()
	root.add_child(p)
	p.action_performed.connect(func(label: String): logbook.append(label))
	await _vault_rollout(false)
	await _vault_rollout(true)
	await _roll_plant()
	await _rejects()
	await _escape()
	print("BETA_CONTROLS=",checks-failures,"/",checks)
	quit(1 if failures else 0)
