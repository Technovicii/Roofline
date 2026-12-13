extends SceneTree
## ROOFLINE V4: real input, collisions, articulated poses and gameplay time.
## Run in Godot 4.5.1 with --headless --fixed-fps 60 --script tests/motion_v4.gd.
const Keys = preload("res://game/keybindings.gd")
const Player = preload("res://game/player.gd")
var runner
var arena: Node3D
var events := []
var issues := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS ", message)
	else:
		issues += 1
		printerr("FAIL ", message, " at ", runner.position, " / ", runner.state, " / ", events)

func _ticks(count: int) -> void:
	for _i in count:
		await physics_frame

func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func _put(position: Vector3) -> void:
	for key in Keys.ACTIONS:
		Input.action_release(key)
	runner.respawn(position)
	await _ticks(15)
	events.clear()

func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	arena.add_child(body)

func _flight() -> Vector2:
	# Starting from the first takeoff tick, measure real height and airtime.
	var apex := 0.0
	var ticks := 0
	for _tick in 96:
		await physics_frame
		ticks += 1
		apex = maxf(apex, runner.position.y)
		if runner.is_on_floor(): break
	return Vector2(apex, ticks)

func _test() -> void:
	Keys.install(Keys.DEFAULTS)
	arena = Node3D.new()
	root.add_child(arena)
	_solid(Vector3(0,-.50,0), Vector3(18,1,180))
	# A low canopy, solid wall and a genuine 8 m gap.
	_solid(Vector3(5,2.08,10), Vector3(4,.25,4))
	_solid(Vector3(-5,2.5,0), Vector3(5,5,.25))
	_solid(Vector3(14,-.5,6), Vector3(6,1,12))
	_solid(Vector3(14,-.5,-14), Vector3(6,1,12))
	runner = Player.new()
	arena.add_child(runner)
	runner.action_performed.connect(func(value: String): events.append(value))
	await _put(Vector3(0,.05,20))
	_check(runner.get_comfort().toggle_sprint and not runner.sprint_enabled(), "tap sprint is the default, initially off")
	await _tap("sprint")
	_check(runner.get_state_label() == "疾跑待命", "standing still shows the sprint latch")
	Input.action_press("forward")
	await _ticks(33)
	_check(runner.sprint_enabled() and runner.get_speed() > 9.1, "tap before movement remains latched")
	await _tap("sprint")
	await _ticks(16)
	_check(not runner.sprint_enabled() and runner.get_speed() < 5.8, "second tap restores normal speed")
	runner.set_comfort({"toggle_sprint": false})
	Input.action_press("sprint")
	await _ticks(21)
	_check(runner.sprint_enabled() and runner.get_speed() > 9.1, "optional hold mode still works")
	Input.action_release("sprint")
	await _ticks(16)
	_check(not runner.sprint_enabled() and runner.get_speed() < 5.8, "hold mode stops when released")
	runner.set_comfort({"toggle_sprint": true})

	await _put(Vector3(0,.05,10))
	Input.action_press("precision")
	await _ticks(6)
	_check(runner.state == "charge" and runner.get_hint().contains("松开 Q") and runner._action_phase() < .25, "charge shows the active key and progress")
	Input.action_release("precision")
	var small := await _flight()
	var short_range: float = 10.0 - runner.position.z
	_check(events.count("蓄力远跳") == 1 and short_range > 2.5 and short_range < 5, "short press makes a controlled hop")
	await _put(Vector3(14,.05,.60))
	Input.action_press("precision")
	await _ticks(44)
	_check(runner.get_hint().contains("100%") and runner.visual.pelvis.position.y < .68 and runner.visual.spine.rotation.x < -.7, "full charge crouches torso over planted legs")
	_check(absf(runner.position.z - .60) < .02, "aiming does not walk off the roof")
	Input.action_release("precision")
	await _ticks(4)
	_check(runner.visual._push_off > .14 and runner.velocity.y > 7.5, "two-arm push-off accompanies takeoff")
	var full := await _flight()
	print("Charged range ", .6 - runner.position.z, "m / peak ", full.x, "m")
	_check(full.x > 1.96 and full.x > small.x + .6 and runner.is_on_floor() and runner.position.z < -8.3 and runner.position.y > -.02, "full charge jumps a real 8 m gap without sprint")
	await _put(Vector3(0,.05,0))
	Input.action_press("precision")
	Input.action_press("right")
	await _ticks(40)
	Input.action_release("precision")
	Input.action_release("right")
	await _ticks(10)
	_check(runner.position.x > 1.5 and absf(runner.position.z) < .05, "release follows the selected direction")
	await _put(Vector3(-5,.05,3))
	Input.action_press("precision")
	await _ticks(37)
	Input.action_release("precision")
	await _flight()
	_check(runner.position.z > .42 and runner.position.z < .56, "charged movement sweeps a real capsule into a wall")
	await _put(Vector3(5,.05,10))
	Input.action_press("precision")
	await _ticks(40)
	Input.action_release("precision")
	await _ticks(8)
	_check(not events.has("蓄力远跳") and events.has("上方空间不足") and runner.is_on_floor() and absf(runner.position.z-10.) < .03, "low overhead clearance rejects the takeoff")
	await _put(Vector3(0,.05,0))
	Input.action_press("precision")
	await _ticks(24)
	await _tap("crouch")
	await _ticks(5)
	Input.action_release("precision")
	await _ticks(6)
	_check(runner.is_on_floor() and not events.has("蓄力远跳"), "cancel does not rearm on a still-held key")
	Input.action_press("precision")
	await _ticks(20)
	paused = true
	Input.action_release("precision")
	await _ticks(3)
	paused = false
	await _ticks(5)
	_check(runner.is_on_floor() and runner.state == "idle", "releasing in a paused menu never launches")
	await _tap("dive")
	_check(not events.has("俯冲翻滚"), "no dive on ground")
	await _tap("jump")
	var normal := await _flight()
	_check(normal.x > 1.45 and normal.x < 1.75, "ordinary jump retains original arc")

	await _put(Vector3(0,.05,0))
	Input.action_press("forward")
	await _ticks(22)
	await _tap("jump")
	await _ticks(13)
	_check(runner.get_hint().contains("F"), "jump hint advertises the active dive key")
	await _tap("precision")
	await _tap("dive")
	await _ticks(3)
	_check(runner.state == "dive" and runner.velocity.y < -5.0 and runner.visual.spine.rotation.x < -.48, "dive cuts the upward arc and braces the body")
	await _tap("dive")
	await _tap("jump")
	var touchdown := await _flight()
	_check(touchdown.y < 14 and events.count("俯冲翻滚") == 1 and events.count("起跳") == 1 and not events.has("蓄力远跳"), "air inputs cannot generate a double jump or second dive")
	_check(runner.state == "roll" and events.has("落地翻滚") and runner.capsule.height < 1.0, "dive rolls on contact with a real floor")
	await _ticks(41)
	_check(runner.capsule.height > 1.7 and runner.is_on_floor() and runner.get_speed() > 4.5, "roll recovers to a run")
	await _put(Vector3(0,.05,0))
	await _tap("jump")
	await _tap("dive")
	await _ticks(11)
	_check(events.has("俯冲翻滚"), "very early air tap is buffered")

	await _put(Vector3(0,.05,0))
	_check(not runner.use_gear("unknown") and runner.gear_status().kind.is_empty(), "unknown item has no effect")
	_check(runner.use_gear("jump") and not runner.use_gear("speed") and runner.gear_status().kind == "jump", "active items cannot be overwritten")
	await _tap("jump")
	var boosted := await _flight()
	_check(boosted.x > normal.x*1.20 and boosted.x < normal.x*1.38, "jump item increases real peak height")
	var remaining: float = runner.gear_status().remaining
	paused = true
	await _ticks(40)
	_check(is_equal_approx(remaining, runner.gear_status().remaining), "pausing freezes the item clock")
	paused = false
	await _ticks(ceil(remaining*60.) as int + 1)
	_check(runner.gear_status().remaining == 0.0 and runner.gear_status().kind == "", "item expires after eight active seconds")
	_check(runner.use_gear("speed"), "another item can be activated after expiry")
	await _tap("sprint")
	Input.action_press("forward")
	await _ticks(42)
	_check(runner.get_speed() > 10.95, "speed item boosts running")
	await _put(Vector3(0,.05,0))
	_check(runner.gear_status().kind == "" and not runner.sprint_enabled(), "respawn clears the item and sprint latch")

	var bindings := Keys.DEFAULTS.duplicate()
	bindings[Keys.ACTIONS.find("precision")] = KEY_Z
	bindings[Keys.ACTIONS.find("dive")] = KEY_X
	Keys.install(bindings)
	runner.set_first_person(true)
	runner.set_comfort({"fov":82, "reduced_motion":true})
	Input.action_press("precision")
	await _ticks(39)
	_check(runner.get_hint().contains("松开 Z") and runner.visual._body_stale and runner.visual._view.visible, "first-person remapped charge animates gloves, not hidden skeleton")
	Input.action_release("precision")
	await _ticks(17)
	_check(runner.get_hint().contains("X") and not runner.get_hint().contains("F"), "air hint updates after rebinding")
	await _tap("dive")
	await _ticks(3)
	_check(is_equal_approx(runner.camera.fov,82.0) and absf(runner.camera.rotation.z)<.001 and runner.visual._forearms[0].transform.is_finite(), "comfort mode stabilizes the view and animated sleeves")
	runner.set_first_person(false)
	await _ticks(2)
	_check(not runner.visual._body_stale and runner.visual.last_state == "dive" and runner.visual.spine.rotation.x < -.5, "revealing the runner restores the current pose immediately")
	await _put(Vector3(0,.05,0))
	_check(runner.visual.pelvis.position.y>.82 and runner.visual._push_off == 0.0 and runner.state == "idle", "checkpoint reset removes skill poses")
	print("MOTION_V4_PASS_COUNT=", checks-issues,"/",checks)
	quit(1 if issues else 0)
