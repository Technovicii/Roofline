extends SceneTree
## Demo 2 | Movement regression at 60 physics ticks/s. Lanes are physical
## StaticBodies; after each start line, only mapped controls affect the run.
## godot --headless --fixed-fps 60 --path . --script tests/motion_d2.gd
const Keys = preload("res://game/keybindings.gd")
const Player = preload("res://game/player.gd")
var p
var lane: Node3D
var logbook: Array[String] = []
var errors := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(valid: bool, caption: String) -> void:
	checks += 1
	if valid:
		print("PASS ", caption)
	else:
		errors += 1
		printerr("FAIL ", caption, ": ", p.position, " ", p.velocity, " ",p.state," ",logbook)

func _ticks(n: int) -> void:
	for _i in n: await physics_frame

func _press(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_press(code, true)
	await _ticks(2)
	_press(code, false)

func _start(at: Vector3, facing := Vector3.FORWARD) -> void:
	for code in Keys.DEFAULTS + [KEY_P, KEY_J, KEY_I]: _press(code, false)
	p.respawn(at, facing)
	await _ticks(15)
	logbook.clear()

func _run() -> void:
	_press(KEY_W, true)
	await _tap(KEY_SHIFT)

func _block(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	lane.add_child(body)

func _build() -> void:
	lane = Node3D.new()
	root.add_child(lane)
	_block(Vector3(0,-.5,0), Vector3(160,1,160))
	# A 1.10 m opening, two real 1.88 m lips and one blocked backstroke.
	_block(Vector3(10,1.4,0), Vector3(4,.60,4))
	for x in [20,30]: _block(Vector3(x,.94,-1), Vector3(5,1.88,2))
	_block(Vector3(30,2,1.12), Vector3(4,4,.28))
	# Mirrored transfer lanes, a narrow anti-farm slot, and a single wall.
	for x in [40,50,60,70]:
		_block(Vector3(x-.8,3,0), Vector3(.4,9,45))
		if x != 70:
			var width := 1.52 if x == 60 else 3.1
			_block(Vector3(x-.6+width+.2,3,0), Vector3(.4,9,45))
	# Hurdle, then a beam, then a second hurdle for a linked physical route.
	_block(Vector3(-20,.46,13), Vector3(4,.92,.58))
	_block(Vector3(-20,1.4,0), Vector3(4,.60,3))
	_block(Vector3(-20,.43,-13), Vector3(4,.86,.62))
	# A full standing headroom check during the arc, lower than the 2nd apex.
	_block(Vector3(-35,3.72,0),Vector3(4,.2,7))
	# A ledge with open air below and a tight return platform behind.
	_block(Vector3(-50,2.5,-2), Vector3(6,5,4))
	_block(Vector3(-50,2.45,5.25), Vector3(6,4.9,5.5))
	p = Player.new()
	lane.add_child(p)
	p.action_performed.connect(func(label: String): logbook.append(label))

func _footwork() -> void:
	await _start(Vector3(0,.05,35))
	await _run()
	var sprint := 2
	while p.get_speed() < 9.19 and sprint < 32:
		await physics_frame
		sprint += 1
	_check(sprint <= 19 and p.get_speed() <= 9.21, "quick start keeps 9.2 m/s cap")
	_press(KEY_W,false)
	var stop := 0
	var braking_start: float = p.position.z
	while p.get_speed() > .01 and stop < 30:
		await physics_frame
		stop += 1
	print("Sprint from rest: ",sprint," ticks. Full stop: ",stop," ticks / ",braking_start-p.position.z," m.")
	_check(stop <= 15 and braking_start - p.position.z < 1.09, "stop in one metre at full sprint")
	_press(KEY_W,true)
	await _ticks(24)
	_press(KEY_W,false)
	_press(KEY_S,true)
	await _ticks(13)
	_check(p.velocity.z > .0, "counter-step reverses direction in 13 ticks")
	_press(KEY_S,false)
	_press(KEY_W,true)
	await _ticks(26)
	await _tap(KEY_SPACE)
	_press(KEY_W,false)
	var pace: float = p.get_speed()
	await _ticks(12)
	_check(absf(p.get_speed()-pace) < .01, "letting go in the air does not brake")
	_press(KEY_W,true)
	_press(KEY_D,true)
	await _ticks(18)
	_check(p.velocity.x > 2.35 and p.velocity.z < -7.6, "air aim bends without an abrupt loss of carry")
	await _start(Vector3(-20,.05,14.1))
	_press(KEY_S,true)
	await _tap(KEY_SPACE)
	_check(p.state=="jump" and not logbook.has("撑跃"), "backwards jump not stolen by a forward obstacle")

func _slide() -> void:
	for first in [false,true]:
		p.set_first_person(first)
		await _start(Vector3(10,.05,11))
		await _run()
		for i in 95:
			if p.position.z < 3.45: break
			await physics_frame
		_press(KEY_C,true)
		await _ticks(13)
		_check(p.state=="slide" and p.position.z < 1.9, "sprinting slide enters 1.1 m gap")
		_press(KEY_C,false)
		await _ticks(7)
		_check(p._low and p.capsule.height < 1.0 and p.get_speed()>8.25 and (not first or p.camera.global_position.y<1.10), "early release keeps low momentum in view "+str(first))
		for i in 40:
			if p.position.z < -1.40: break
			await physics_frame
		await _tap(KEY_SPACE)
		_check(p._low and p.velocity.y < .25, "cannot jump through a lintel")
		await _ticks(8)
		_check(p.state=="jump" and p.position.z < -2.25 and p.velocity.y>5.0 and logbook.count("滑铲接跳")==1, "buffered jump launches at first safe exit")
		await _tap(KEY_SPACE)
		await _ticks(10)
		_check(logbook.count("滑铲接跳")==1 and not logbook.has("起跳"), "slide jump never recharges in air")
	p.set_first_person(false)
	await _start(Vector3(0,.05,25))
	await _run()
	await _ticks(30)
	var peak := 0.
	for i in 12:
		await _tap(KEY_C)
		peak = maxf(peak,p.get_speed())
		await _ticks(2)
	_check(peak <= 10.12, "repeated crouch edges cannot pump slide speed")

func _roll() -> void:
	await _start(Vector3(0,.05,25))
	await _run()
	await _ticks(29)
	await _tap(KEY_SPACE)
	await _ticks(18)
	await _tap(KEY_F)
	for i in 42:
		if p.state=="roll": break
		await physics_frame
	_check(p.state=="roll" and logbook.count("俯冲翻滚")==1, "dive hands off to a grounded roll")
	await _ticks(17)
	_check(p.get_hint().contains("滚身接跳"), "cue appears while roll jump can be buffered")
	await _tap(KEY_SPACE)
	await _ticks(5)
	_check(p.state=="roll" and p.capsule.height<1.0, "no launch while weight is on the shoulder")
	await _ticks(6)
	_check(p.state=="jump" and logbook.count("滚身接跳")==1 and p.velocity.y>6.0 and p.get_speed()>6.7, "roll plants and rebounds before the old lockout ends")
	await _ticks(55)
	_check(logbook.count("滚身接跳")==1 and p.is_on_floor(), "single buffered press gives one rebound")
	for delay in [0,1,4]:
		await _start(Vector3(0,.05,25))
		await _run()
		await _ticks(25)
		await _tap(KEY_SPACE)
		for i in 70:
			if p.is_on_floor(): break
			await physics_frame
		await _ticks(delay)
		await _tap(KEY_C)
		if delay <= 1:
			_check(p.state=="roll" and not logbook.has("滑铲"), "impact correction at tick "+str(delay+2))
		else:
			_check(p.state=="slide" and not logbook.has("落地翻滚"), "delayed Ctrl remains a slide outside 50 ms")
	# Only a fresh press during recovery can flow into another slide.
	for fresh in [true,false]:
		await _start(Vector3(0,.05,25))
		await _run()
		await _ticks(25)
		await _tap(KEY_SPACE)
		await _ticks(34)
		_press(KEY_C,true)
		for i in 25:
			if p.state=="roll": break
			await physics_frame
		if fresh: _press(KEY_C,false)
		await _ticks(25)
		if fresh: _press(KEY_C,true)
		await _ticks(13)
		if fresh: _check(p.state=="slide" and p.get_speed()>7.7, "fresh hold on roll-out carries into the next slide")
		else: _check(not logbook.has("滑铲") and p._low, "held landing key cannot auto-slide")
	await _start(Vector3(0,.05,20))
	await _tap(KEY_SPACE)
	await _ticks(39)
	await _tap(KEY_SPACE)
	paused = true
	await _ticks(4)
	paused = false
	await _ticks(12)
	_check(p.is_on_floor() and logbook.count("起跳")==1, "pause clears pending jump without displacing the body")

func _hang() -> void:
	await _start(Vector3(20,.05,.7))
	_press(KEY_E,true)
	await physics_frame
	_press(KEY_E,false)
	await _ticks(20)
	_check(p.state=="hang" and not logbook.has("攀上屋顶"), "very short grab tap cannot also trigger a mantle")
	paused = true
	_press(KEY_SPACE,true)
	await _ticks(4)
	paused = false
	await _ticks(7)
	_check(p.state=="hang", "a key held while the menu was open does not climb on resume")
	_press(KEY_SPACE,false)
	await _ticks(2)
	await _tap(KEY_SPACE)
	await _ticks(6)
	_check(p.state=="climb", "a fresh post-pause edge still climbs")
	await _start(Vector3(20,.05,.7))
	_press(KEY_SPACE,true)
	_press(KEY_E,true)
	await _ticks(14)
	_check(p.state=="hang" and logbook.count("抓住屋檐")==1, "catch never consumes an old jump as a mantle")
	_press(KEY_SPACE,false)
	_press(KEY_E,false)
	await _ticks(2)
	_press(KEY_W,true)
	_press(KEY_S,true)
	await _tap(KEY_SPACE)
	await _ticks(3)
	_check(p.state=="jump" and logbook.has("蹬檐后跳"), "backstroke intention wins over a still-held approach key")
	await _start(Vector3(20,.05,.7))
	await _tap(KEY_E)
	await _ticks(12)
	_check(p.state=="hang" and p.get_hint().contains("后跳") and not p.use_air_step(), "hang offers dismount and refuses the air chip")
	_press(KEY_S,true)
	_press(KEY_D,true)
	await _tap(KEY_SPACE)
	_press(KEY_S,false)
	_press(KEY_D,false)
	await _ticks(4)
	_check(logbook.count("蹬檐后跳")==1 and p.state=="jump" and p.velocity.x>2. and p.velocity.z>5.0, "hang dismount takes the selected side")
	_check(absf(p.yaw)<.001, "no forced camera spin on dismount")
	await _tap(KEY_SPACE)
	await _ticks(9)
	_check(not logbook.has("起跳") and not logbook.has("攀上屋顶"), "no stale floor or duplicate mantle at the lip")
	await _start(Vector3(30,.05,.51))
	await _tap(KEY_E)
	await _ticks(15)
	_press(KEY_S,true)
	await _tap(KEY_SPACE)
	_press(KEY_S,false)
	await _ticks(6)
	_check(p.state=="hang" and logbook.has("后方受阻") and p.position.z<.68, "blocked backstroke keeps the grip")
	# Real gap crossing with the same controls remapped to J + P.
	var layout := Keys.DEFAULTS.duplicate()
	layout[Keys.ACTIONS.find("back")] = KEY_J
	layout[Keys.ACTIONS.find("jump")] = KEY_P
	Keys.install(layout)
	await _start(Vector3(-50,5.05,-.44),Vector3.BACK)
	_press(KEY_C,true)
	await _ticks(4)
	await _tap(KEY_E)
	_press(KEY_C,false)
	await _ticks(38)
	_check(p.state=="hang" and p.get_hint().contains("J+P"), "reverse grip shows remapped keys")
	_press(KEY_J,true)
	await _tap(KEY_P)
	_press(KEY_J,false)
	await _ticks(38)
	_check(p.is_on_floor() and p.position.z > 2.6 and p.position.y > 4.89 and logbook.has("蹬檐后跳"), "reverse grip into a dismount across a real 2.5 m gap")
	Keys.install(Keys.DEFAULTS)

func _walls() -> void:
	for lane_id in [40,50,60,70,41]:
		var mirror: bool = lane_id==50
		var cx: int = 40 if lane_id==41 else lane_id
		var entry := float(cx) + (1.90 if mirror else .0)
		await _start(Vector3(entry,.05,11))
		await _run()
		await _ticks(26)
		await _tap(KEY_SPACE)
		await _ticks(13)
		_check(p.state=="wallrun" and p._wall_side==(1.0 if mirror else -1.0), "geometric first wall "+str(lane_id))
		await _tap(KEY_SPACE)
		var side := KEY_A if mirror else KEY_D
		if lane_id!=41: _press(side,true)
		for i in 30:
			if p.state=="wallrun": break
			await physics_frame
		if lane_id not in [40,50]:
			_check(not logbook.has("换墙跑"), "no false transfer: "+str(lane_id))
			continue
		_check(p.state=="wallrun" and p.get_state_label()=="换墙跑" and logbook.count("换墙跑")==1 and p._wall_side==(-1.0 if mirror else 1.0), "deliberate opposing-wall catch "+str(lane_id))
		_press(side,false)
		await _ticks(5)
		await _tap(KEY_SPACE)
		_check(p.state=="wallkick" and logbook.count("换墙跳")==1 and (p.velocity.x>5.0 if mirror else p.velocity.x< -5.0), "second kick returns across lane "+str(lane_id))
		_press(KEY_D if mirror else KEY_A,true)
		await _ticks(26)
		await _tap(KEY_SPACE)
		await _ticks(6)
		_check(logbook.count("换墙跑")==1 and logbook.count("换墙跳")==1 and not p.is_on_floor(), "third attachment blocked before landing")

func _span() -> void:
	# 13 m gap, opposed five-metre faces, 3.1 m between walls, no gear.
	var x := -65.
	_block(Vector3(x,4.,6.),Vector3(6.,8.,12.))
	_block(Vector3(x,4.,-20.),Vector3(6.,8.,14.))
	for side in [-.80, 2.70]:
		_block(Vector3(x+side, 9.5,-6.5),Vector3(.4,7.,17.))
	for final_kick in [false,true]:
		await _start(Vector3(x,8.05,7.5))
		await _run()
		for i in 80:
			if p.position.z < .55: break
			await physics_frame
		await _tap(KEY_SPACE)
		await _ticks(12)
		await _tap(KEY_SPACE)
		_press(KEY_D,true)
		for i in 35:
			if p._second_wall: break
			await physics_frame
		_press(KEY_D,false)
		if final_kick:
			await _ticks(19)
			await _tap(KEY_SPACE)
		for i in 110:
			await physics_frame
			if p.is_on_floor() or p.position.y<7.6: break
		if final_kick:
			_check(p.is_on_floor() and p.position.y>7.99 and p.position.z < -13.5 and logbook.count("换墙跳")==1, "timed wall-transfer chain crosses 13 m gap without gear")
		else:
			_check(not p.is_on_floor() and p.position.y<7.6 and logbook.has("换墙跑"), "missing final kick falls short of the same gap")

func _gear() -> void:
	await _start(Vector3(0,.05,25))
	_check(not p.use_air_step(), "no grounded chip consumption")
	await _run()
	await _ticks(26)
	await _tap(KEY_SPACE)
	_check(not p.use_air_step(), "no early chip consumption")
	await _ticks(23)
	paused = true
	_check(not p.use_air_step(), "menu cannot spend a chip")
	paused = false
	_press(KEY_D,true)
	_check(p.use_air_step() and p.velocity.y > 5.6 and p.velocity.x > 1.5, "chip gives a bounded directional correction")
	_press(KEY_D,false)
	var peak := 0.0
	await _ticks(16)
	_check(not p.use_air_step() and logbook.count("空踏跳")==1, "no second chip per flight")
	for i in 50:
		peak = maxf(peak,p.position.y)
		await physics_frame
		if p.is_on_floor(): break
	_check(peak>2.14 and peak<2.50 and p.is_on_floor(), "air chip arc returns to real ground below 2.5 m")
	await _tap(KEY_SPACE)
	await _ticks(17)
	_check(p.use_air_step(), "ground contact re-enables future chips")
	await _start(Vector3(-35,.05,0))
	await _tap(KEY_SPACE)
	await _ticks(22)
	_check(p.state=="jump" and not p.use_air_step() and not logbook.has("空踏跳"), "headroom rejects a chip without consuming it")
	await _start(Vector3(0,.05,25))
	p.use_gear("speed")
	await _tap(KEY_SPACE)
	await _ticks(22)
	_check(not p.use_air_step(), "no stacking with timed equipment")
	await _start(Vector3(0,.05,25))
	await _tap(KEY_SPACE)
	await _ticks(14)
	await _tap(KEY_F)
	_check(p.state=="dive" and not p.use_air_step(), "dive and air chip are mutually exclusive")

func _chain() -> void:
	await _start(Vector3(-20,.05,22))
	await _run()
	var flags := {}
	var peak := 0.
	var passed_beam := false
	var passed_lip := false
	for tick in 420:
		await physics_frame
		var z: float = p.position.z
		if z < 15.1 and not flags.has("reach"):
			flags.reach = true
			_press(KEY_E,true)
		if p.state=="vault" and p._action_phase()>.57 and not flags.has("spring"):
			flags.spring = true
			_press(KEY_E,false)
			await _tap(KEY_SPACE)
		if flags.has("spring") and p.state=="jump" and z<10.8 and not flags.has("dive"):
			flags.dive = true
			await _tap(KEY_F)
		if z < 3.8 and not flags.has("slide"):
			flags.slide = true
			_press(KEY_C,true)
		if absf(z)<1.4:
			passed_beam = passed_beam or p._low
		if z < -.85 and not flags.has("hop"):
			flags.hop = true
			_press(KEY_C,false)
			await _tap(KEY_SPACE)
		if z < -10.9 and not flags.has("last"):
			flags.last = true
			_press(KEY_E,true)
		if z < -13.5 and p.position.y>.72: passed_lip = true
		peak = maxf(peak,p.get_speed())
		if z < -18.0: break
	print("Linked run: ", logbook, "; peak ",peak," m/s; exit ",p.position)
	_check(p.position.z < -18.0 and passed_beam and passed_lip, "40 m linked lane exits across two rails and one beam")
	_check(logbook.slice(0,6)==["撑跃","借力接跳","俯冲翻滚","落地翻滚","滑铲","滑铲接跳"] and logbook.count("撑跃")==2, "vault, spring, dive, roll, slide and second vault without a reset")
	_check(peak<12.0 and p.get_speed()>8.5 and p.is_on_floor(), "exit carries sprint, no velocity stacking")

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	_build()
	await _footwork()
	await _slide()
	await _roll()
	await _hang()
	await _walls()
	await _span()
	await _gear()
	await _chain()
	print("MOTION_D2_PASS_COUNT=",checks-errors,"/",checks)
	quit(1 if errors else 0)
