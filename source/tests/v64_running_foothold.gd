extends "res://tests/v64_atlas_sessions.gd"
## Ordinary continuous sprint, with no teleport along the tested corridor.
## Seed two real points on the west bank's established street circuit so a
## regression can distinguish a true local checkpoint from an old rooftop.
func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g._save_file = "user://v64-running-foothold-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	await _tap(KEY_F5)
	s = g.story
	await side(0)
	var launch := s.stage.ground(Vector3(-66.,0.,0.)) as Vector3
	s.p.respawn(launch,Vector3.FORWARD)
	await _step(85)
	var parked: Vector3 = s._stable
	var marks: Array = s.marks.duplicate(true)
	_check(s.p.is_on_floor() and parked.distance_to(launch)<.4,"Real street fixture on the west bank")
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await _step(88)
	var at: Vector3 = s.p.global_position
	var stamp: Vector3 = s._stable
	_check(parked.distance_to(at)>9. and s.p.velocity.length()>7.5 and s.p.is_on_floor(),"One continuous legal sprint, no stop")
	_check(stamp.distance_to(parked)>5. and stamp.distance_to(at)<5.8 and s._safe_footprint(stamp),"Sprinting across a real wide street keeps a nearby safe foothold")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	await _tap(KEY_R)
	_check(s.p.global_position.distance_to(stamp)<.5 and s.marks==marks,"R returns locally without touching the story")
	await _step(40)
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	Input.action_press(&"jump")
	var airborne := false
	for once in 22:
		await physics_frame
		if not s.p.is_on_floor() and s.p.global_position.y>stamp.y+.35:
			airborne = true
			break
	_check(airborne and s._stable.distance_to(stamp)<.45,"Launch cannot record an airborne foothold")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	Input.action_release(&"jump")
	# Only this timer gate is seeded. The same actual sprint follows.
	s.p.respawn(launch,Vector3.FORWARD)
	await _step(85)
	var timer_launch: Vector3 = s._stable
	s.marks[0][1] = 9
	Input.action_press(&"forward")
	Input.action_press(&"sprint")
	await _step(88)
	_check(s.p.global_position.distance_to(timer_launch)>9. and s._stable.distance_to(timer_launch)<.6 and s.clocks[0][1]>1.,"A live courier retains the formal timing and recovery rules")
	Input.action_release(&"forward")
	Input.action_release(&"sprint")
	# A physical surface can be static in the scene tree but become a
	# moving conveyor when power returns after an already saved visit.
	s.marks[0][1] = marks[0][1]
	var belt := StaticBody3D.new()
	var plate := CollisionShape3D.new()
	var outer := BoxShape3D.new()
	outer.size = Vector3(5.,.4,4.)
	plate.shape = outer
	belt.position = Vector3(4.,40.8,4.)
	belt.add_child(plate)
	s.stage.add_child(belt)
	var at_belt := Vector3(4.,41.,4.)
	await _step(8)
	s.p.respawn(s.stage.ground(at_belt),Vector3.RIGHT)
	await _step(85)
	_check(s.p.is_on_floor() and s._stable.distance_to(at_belt)<.25,"an unplugged broad solid is initially a valid foothold")
	belt.constant_linear_velocity = Vector3.RIGHT*5.6
	await _step(4)
	_check(not s._safe_footprint(at_belt),"a powered carrier is no longer a fixed foothold")
	s.recover(false)
	_check(s.p.global_position.distance_to(s.stage.anchors.spawn)<.3 and s.marks==marks,"R rechecks the old foothold after power and returns to safe district entry")
	print("V64_RUNNING_FOOTHOLD checks=",checks," failures=",failed)
	quit(1 if failed else 0)
