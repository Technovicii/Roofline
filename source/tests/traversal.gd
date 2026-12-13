extends SceneTree
## Godot 4.5.1 --headless --path . --fixed-fps 60 --script tests/traversal.gd
## Tests use real collision shapes and the same player inputs as a normal run.
var player
var arena: Node3D
var moves: Array[String] = []
var checks := 0
var failed := 0
const KEYS := ["left", "right", "forward", "back", "jump", "sprint", "crouch", "grab", "view"]

func _initialize() -> void:
	call_deferred("_test")

func _check(verified: bool, message: String) -> void:
	checks += 1
	if verified:
		print("PASS ", message)
	else:
		failed += 1
		printerr("FAIL ", message, " at ", player.global_position, " ", player.state, " : ", moves)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _block(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.position = center
	body.add_child(collision)
	arena.add_child(body)

func _place(position: Vector3) -> void:
	for key in KEYS:
		Input.action_release(key)
	player.respawn(position)
	await _frames(14)
	moves.clear()

func _run_up(x: float) -> void:
	await _place(Vector3(x, 0.08, 7.5))
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 70:
		if player.global_position.z <= 0.66:
			break
		await physics_frame
	Input.action_press("jump")
	await _frames(1)
	Input.action_release("jump")

func _test() -> void:
	for key in KEYS:
		if not InputMap.has_action(key):
			InputMap.add_action(key)
	arena = Node3D.new()
	root.add_child(arena)
	# Two parallel attempts: a bare 8.8 m gap versus an identical gap with a left wall.
	_block(Vector3(4, -0.5, 7), Vector3(16, 1, 14))
	_block(Vector3(4, -0.5, -15.8), Vector3(16, 1, 14))
	_block(Vector3(-0.80, 1.5, -3), Vector3(0.4, 8, 22))
	# A corridor to catch a kick, a head-on solid wall, and a shimmy lane with a pillar.
	_block(Vector3(38, -0.5, 0), Vector3(48, 1, 56))
	_block(Vector3(18.8, 1.5, -4), Vector3(0.4, 8, 26))
	_block(Vector3(17.2, 1.5, -4), Vector3(0.4, 8, 26))
	_block(Vector3(23.8, 1.5, -4), Vector3(0.4, 8, 26))
	_block(Vector3(31, 1.5, -2.5), Vector3(7, 8, 0.8))
	_block(Vector3(40, 0.94, -2.5), Vector3(6, 1.88, 2))
	_block(Vector3(41.7, 1.6, -0.6), Vector3(0.55, 3.2, 2))
	# A low, narrow vault, and a second one under a canopy over the approach only.
	_block(Vector3(48, 0.40, -1.55), Vector3(3, 0.8, 0.52))
	_block(Vector3(56, 0.40, -1.55), Vector3(3, 0.8, 0.52))
	_block(Vector3(56, 2.15, -0.72), Vector3(3, 0.20, 1.0))
	# Two 30 cm curbs, the second without enough overhead clearance for a standing step.
	_block(Vector3(48, 0.15, 14), Vector3(3, 0.30, 5))
	_block(Vector3(56, 0.15, 14), Vector3(3, 0.30, 5))
	_block(Vector3(56, 2.01, 16.5), Vector3(3, 0.15, 3.0))
	_block(Vector3(60, 1.40, 0), Vector3(3, 0.60, 4))
	player = preload("res://game/player.gd").new()
	arena.add_child(player)
	var launch_defaults: Dictionary = player.get_comfort()
	_check(bool(launch_defaults.toggle_sprint), "V4 starts with tap-to-toggle sprint")
	player.set_comfort({"toggle_sprint":false}) # Legacy hold-to-run wall fixture.
	player.action_performed.connect(func(action: String): moves.append(action))
	await _run_up(7.0)
	await _frames(69)
	_check(not moves.has("蹬墙跑") and player.global_position.y < -1.0, "open-air jump cannot clear the long gap")
	await _run_up(0.0)
	await _frames(15)
	_check(player.state == "wallrun" and player._wall_side == -1.0, "left wall latches only beside a real surface")
	_check(player.get_hint().contains("蹬墙跳") and player.camera.rotation.z > 0.03, "wall hint and camera bank reflect contact")
	await _frames(56)
	_check(player.global_position.z < -9.0 and player.is_on_floor(), "wall run clears the 8.8 metre gap and lands")
	_check(moves.count("蹬墙跑") == 1 and player.global_position.x > -0.29, "no attachment loop or wall penetration")
	await _run_up(23.0)
	await _frames(18)
	_check(player.state == "wallrun" and player._wall_side == 1.0, "right wall uses a mirrored stance")
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	_check(player.state == "wallkick" and player.velocity.x < -5.0 and player.velocity.y > 5.0, "wall kick separates sideways and upward")
	await _frames(33)
	_check(player.global_position.x < 21.0 and player.global_position.y > 1.3, "kick reaches a new lateral line")
	await _run_up(18.0)
	await _frames(17)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(17)
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(13)
	_check(moves.count("蹬墙跑") == 1 and moves.count("蹬墙跳") == 1, "opposite wall cannot recharge an airborne kick")
	_check(absf(player.global_position.x - 18.0) < 0.31, "kick collides with close opposite wall")
	await _run_up(23.0)
	await _frames(16)
	Input.action_press("crouch")
	await _frames(2)
	Input.action_release("crouch")
	_check(player.state != "wallrun" and not moves.has("蹬墙跳"), "Ctrl cancels without awarding a kick")
	await _run_up(31.0)
	await _frames(42)
	_check(not moves.has("蹬墙跑") and player.global_position.z > -2.0, "frontal wall does not count as a side wall")
	await _place(Vector3(40.0, 0.05, -0.7))
	Input.action_press("grab")
	await _frames(2)
	Input.action_release("grab")
	await _frames(12)
	Input.action_press("left")
	await _frames(30)
	_check(player.state == "hang" and player.get_state_label() == "横移" and player.global_position.x < 39.4, "A moves grip and body together")
	await _frames(88)
	Input.action_release("left")
	_check(player.global_position.x >= 37.22 and player.global_position.x < 37.38, "unsupported corner halts shimmy")
	Input.action_press("right")
	await _frames(150)
	Input.action_release("right")
	_check(player.global_position.x > 40.6 and player.global_position.x < 41.15, "D reverses, stopping short of a pillar")
	_check(moves.count("悬挂横移") == 2, "no event spam while holding a blocked shimmy key")
	var side_x: float = player.global_position.x
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _frames(67)
	_check(absf(player.global_position.x - side_x) < 0.12 and player.global_position.y > 1.80 and player.is_on_floor(), "mantle plants feet at the new grip, not the original one")
	await _place(Vector3(40, 0.05, 3.1))
	Input.action_press("forward")
	Input.action_press("grab")
	await _frames(51)
	_check(player.state == "hang", "holding E during a run-up catches without auto-mantling")
	Input.action_release("forward")
	Input.action_press("crouch")
	await _frames(2)
	Input.action_release("crouch")
	await _frames(28)
	_check(player.state == "idle" and moves.count("抓住屋檐") == 1, "release a lip without instantly regrabbing it while E stays down")
	await _place(Vector3(48, 0.05, 20.0))
	Input.action_press("forward")
	Input.action_press("sprint")
	await _frames(45)
	_check(player.global_position.y >= 0.29 and player.global_position.z < 16.0 and player.is_on_floor(), "sprint steps smoothly onto a 30 cm rim")
	await _place(Vector3(56, 0.05, 20.0))
	Input.action_press("forward")
	Input.action_press("sprint")
	await _frames(45)
	_check(player.global_position.z > 16.5 and player.global_position.y < 0.08, "automatic curb step respects low ceilings")
	await _place(Vector3(48, 0.05, 7.5))
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 70:
		if player.global_position.z < 0.85:
			break
		await physics_frame
	Input.action_press("grab")
	await _frames(1)
	Input.action_release("grab")
	await _frames(7)
	_check(player.state == "vault", "a slightly early tap of E buffers into the approaching hurdle")
	await _frames(23)
	_check(player.global_position.z < -2.1 and player.get_speed() > 7.0, "running vault returns its incoming momentum")
	await _place(Vector3(56, 0.06, -0.52))
	Input.action_press("grab")
	await _frames(1)
	Input.action_release("grab")
	await _frames(31)
	_check(player.global_position.z > -1.1 and player.global_position.y < 0.4 and player.is_on_floor(), "canopy blocks the swept path even with a clear far landing")
	await _run_up(0.0)
	await _frames(20)
	player.set_first_person(true)
	player.respawn(Vector3(31, 0.08, 3.0))
	_check(player.state == "idle" and player.camera.rotation.z == 0.0 and not player._wall_running and player.boom.spring_length == 0.0, "respawn cancels wall state and resets lean without switching view")
	await _comfort()

	print("TRAVERSAL_PASS_COUNT=", checks - failed, "/", checks)
	quit(1 if failed else 0)

func _comfort() -> void:
	var original: Dictionary = player.get_comfort()
	_check(is_equal_approx(original.sensitivity, 1.0) and original.fov == 77.0 and not original.toggle_sprint and not original.reduced_motion, "default controls preserve the original feel")
	player.set_comfort({"sensitivity": 3.0, "fov": 45.0, "toggle_sprint": true})
	var limited: Dictionary = player.get_comfort()
	_check(is_equal_approx(limited.sensitivity, 2.0) and limited.fov == 65.0 and limited.toggle_sprint, "sensitivity and field of view clamp to safe limits")
	player.set_comfort({"sensitivity": -1.0, "fov": 200.0, "toggle_sprint": "unknown"})
	player.set_comfort({"fov": NAN, "sensitivity": INF})
	limited = player.get_comfort()
	_check(is_equal_approx(limited.sensitivity, 0.35) and limited.fov == 95.0 and limited.toggle_sprint, "invalid saved values do not poison the camera")
	await _place(Vector3(31.0, 0.05, 15.0))
	Input.action_press("forward")
	Input.action_press("sprint")
	await _frames(3)
	Input.action_release("sprint")
	await _frames(30)
	_check(player.get_speed() > 9.0 and player.sprint_enabled(), "one Shift tap sustains sprint without holding the key")
	player.set_comfort({"sensitivity": 1.5})
	_check(player.sprint_enabled() and is_equal_approx(player.sensitivity, 0.003675), "partial look change preserves the sprint latch")
	Input.action_press("sprint")
	await _frames(2)
	Input.action_release("sprint")
	await _frames(14)
	_check(player.get_speed() < 6.0 and not player.sprint_enabled(), "a second Shift tap returns to ordinary running")
	player.set_comfort({"reduced_motion": true, "toggle_sprint": false, "fov": 89.0})
	player.set_first_person(true)
	await _run_up(0.0)
	await _frames(22)
	_check(player.state == "wallrun" and player.camera.fov == 89.0 and is_zero_approx(player.camera.rotation.z), "reduced motion locks first-person FOV and removes wall bank")
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	_check(player.state == "wallkick" and player.camera.fov == 89.0 and is_zero_approx(player.camera.rotation.z), "wall kick does not introduce camera roll in reduced mode")
	await _place(Vector3(31.0, 0.08, -3.58))
	player.set_first_person(false)
	_check(player.camera.position.z < 0.58 and not player.avatar_pivot.visible and player.camera.fov == 72.0, "switch near a wall casts immediately and hides the inside of the hood")
	await _frames(4)
	_check(player.camera.global_position.z < -2.91 and player.camera.position.z < 0.58, "third-person camera remains in front of the obstruction")
	player.yaw = PI
	await _frames(5)
	_check(player.camera.position.z > 0.78 and player.camera.position.z < 3.4, "camera extends progressively when the wall clears")
	await _frames(48)
	_check(player.avatar_pivot.visible and player.camera.position.z > 3.48, "restored shoulder view shows the runner again")
	player.set_comfort(original)
	player.set_first_person(true)
	await _place(Vector3(60.0, 0.05, 7.60))
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 65:
		if player.global_position.z <= 3.0:
			break
		await physics_frame
	Input.action_press("crouch")
	await _frames(11)
	_check(player.state == "slide" and player.camera.global_position.y < 1.05 and absf(player.global_position.z) < 2.0, "first-person slide clears a real low ceiling")
	Input.action_release("crouch")
	await _frames(8)
	_check(player.capsule.height < 1.0 and player.camera.global_position.y < 1.05, "early Ctrl release cannot stand or clip the view into the lintel")
