extends CharacterBody3D
## Meter-scale controller. All authored traversal is swept along the full capsule;
## a curved reach only crosses the wall plane once the soles have cleared the lip.
## Carry is redirected, never repeatedly multiplied. A second wall requires
## a deliberate transfer and verified contact. No wall or ledge jump in air.
signal action_performed(label: String)

const Keys = preload("res://game/keybindings.gd")
const Flight = preload("res://game/v64_glide.gd")
var glide := Flight.new()
var _takeoff_belt := RID()
var _takeoff_drift := Vector3.ZERO

func configure_glide(allow: bool) -> void:
	glide.configure(self,allow)
	_takeoff_belt = RID()
	_reset_follow()
	_wing_slide = 0.0
	_wing_jump_in = false
	if is_instance_valid(boom):
		boom.rotation.x = pitch
		boom.spring_length = 0. if first_person else 3.5

const CHARGE_TIME := 0.55
const DIVE_GRAVITY := 30.0
const DIVE_EARLIEST := 0.10
const GEAR_DURATION := 8.0
const SPEED_SCALE := 1.20
const JUMP_SCALE := 1.14
const RADIUS := 0.32
const BASE_SENSITIVITY := 0.00245
const FULL_HEIGHT := 1.78
const LOW_HEIGHT := 0.92
const WALK_SPEED := 5.75
const SPRINT_SPEED := 9.2
const JUMP_SPEED := 8.0
const GRAVITY := 20.5
const ROLL_TIME := 0.58
const SLIDE_TIME := 0.98
const WALL_TIME := 0.90
const KICK_TIME := 0.24
const WALL_REACH := 0.82
const SHIMMY_SPEED := 1.95
const BACK_GRIP_DURATION := 0.49
const LINK_BUFFER := 0.175
const TIGHT_LINK_BUFFER := 0.225
const ROLL_PLANT := 0.79
const LATE_ROLL := 0.050
const GROUND_GRACE := 0.125
const WALL_EXIT_GRACE := 0.110
const TRANSFER_WINDOW := 0.56
const TRANSFER_DURATION := 0.56
const AIR_STEP_LIFT := 5.80
const SLIDE_LIMIT := 10.30
const APPROACH_SECONDS := 0.165
const WING_TUCK_EYE := 1.235
const LABELS := {
	"idle": "站立", "walk": "慢行", "run": "跑动", "sprint": "冲刺",
	"crouch": "蹲伏", "slide": "滑铲", "jump": "腾空", "fall": "下落",
	"hang": "悬挂", "climb": "攀上", "vault": "撑跃", "roll": "落地翻滚",
	"wallrun": "蹬墙跑", "wallkick": "蹬墙跳",
	"charge": "蓄力", "dive": "俯冲"
}

var state: String = "idle"
var yaw: float = 0.0
var pitch: float = -0.12
var sensitivity: float = BASE_SENSITIVITY
var _escape_run := false
var _escape_pace := SPRINT_SPEED
var _escape_air_rate := 1.0
var _escape_hook := false
var _escape_drift := Vector3.ZERO
var _escape_scrape := 0.0
var _escape_impact := 0.0
var _escape_cover := 0.0
var _escape_tuck := 0.0
var _course_basis := Basis.IDENTITY
var _toggle_sprint := true
var _sprint_latched := false
var _reduced_motion := false
var _first_fov := 77.0
var _arm_distance := 3.5
var _prior_reach := 3.5
var _prior_ceiling := INF
var _wing_shoulder := 0.
var _follow_roof := INF
var _follow_span := 0.
var _flank_limit := INF
var _follow_clamp := INF
var _arm_stage_frame := -1
# Presentation-only subframes. The camera and garment leaves can run faster
# than the fixed motor without moving a bone, hitbox or input sample.
# Start without interpolation on true 1:1 displays. Once a mismatch is
# observed, keep one clock until the view is switched, even across VRR dips.
var _last_present_tick := -1
var _interpolate := false
var _lens_fov := 73.0
var _prior_fov := 73.0
var _prior_bank := 0.0
var _script_turn := 0.0
var _sampled := false
var _sample_written := false
var _skins: Array[MeshInstance3D] = []
var _joints: Array[Node3D] = []
var _previous_pose: Array[Transform3D] = []
var _old_eye := Vector3.ZERO
var _eye_shift := Vector3.ZERO
var _eye_test: PhysicsShapeQueryParameters3D
var first_person: bool = false
var camera: Camera3D
var aim: Node3D
# A SpringArm3D moves children only on fixed ticks. Solve the collision
# sphere at the *presented* pivot instead, including the current raw mouse
# angle. No second physics writer can undo the result between render frames.
class CameraBoom extends Node3D:
	var spring_length := 3.5
var boom: CameraBoom
var visual: Node3D
var avatar_pivot: Node3D
var capsule: CapsuleShape3D
var collider: CollisionShape3D
var _probe_shape: CapsuleShape3D

var _charge := 0.0
var _charge_dir := Vector3.FORWARD
var _dive_buffer := 0.0
var _dive_time := 0.0
var _gear_kind := ""
var _gear_left := 0.0
var _jump_buffer := 0.0
var _grace := 0.0
var _roll_buffer := 0.0
var _late_roll := 0.0
var _last_slide := 0.0
var _carry_window := 0.0
var _link_slide := false
var _vault_crouch := false
var _deck_slide := 0.0
var _wing_slide := 0.0
var _wing_jump_in := false
var _air_step_used := false
var _cast_back := false
var _cast_side := 0.0
var _hang_jump_held := false
var _exited_ledge := false
var _slide_left := 0.0
var _roll_left := 0.0
var _regrab := 0.0
var _carry_dir := Vector3.FORWARD
var _low := false
var _air_time := 0.0
var _grounded_once := false
var _lip := Vector3.ZERO
var _top_target := Vector3.ZERO
var _wall_normal := Vector3.BACK
var _traverse_start := Vector3.ZERO
var _recovery_length := 0.0
var _approach_speed := 0.0
var _traversal_velocity := Vector3.ZERO
var _shimmy_speed := 0.0
var _shimmy_sign := 0.0
var _release_grip := false
var _grab_buffer := 0.0
var _wall_running := false
var _wall_used := false
var _wall_elapsed := 0.0
var _wall_grace := 0.0
var _wall_side := 0.0
var _wall_axis := Vector3.FORWARD
var _wall_nearby := false
var _kick_left := 0.0
var _transfer_left := 0.0
var _transfer_start := Vector3.ZERO
var _transfer_hint := false
var _second_wall := false
var _recovery_time := 0.0
var _hang_time := 0.0
var _probe_delay := 0.0
var _candidate: Dictionary = {}
var _foot_phase := 0.0
var _lean := 0.0
var _impact := 0.0
var _visual_yaw := 0.0
var _turn_lean := 0.0
var _impact_velocity := 0.0
var _last_height := 0.0
var _eye_lag := 0.0
var _eye_height := 1.57
var _bob_weight := 0.0
var _turn_inertia := 0.0
var _last_yaw := 0.0
var _back_grip := false
var _back_start := Vector3.ZERO
var _back_pivot := Vector3.ZERO
var _back_yaw := 0.0
var _back_elapsed := 0.0
var _anticipate := 0.0
var _landing_eta := INF
var _drop_hint := false
var _grip_probe_delay := 0.0

func _ready() -> void:
	# Isolated controller scenes may not have loaded the settings profile.
	# The game installs the actual bindings through Keybindings.install().
	for action in [&"precision", &"dive"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.23
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true
	safe_margin = 0.012

	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = FULL_HEIGHT
	collider = CollisionShape3D.new()
	collider.name = "MovementCapsule"
	collider.shape = capsule
	collider.position.y = FULL_HEIGHT * 0.5
	add_child(collider)
	_probe_shape = CapsuleShape3D.new()
	_probe_shape.radius = RADIUS - 0.025
	_probe_shape.height = FULL_HEIGHT - 0.045

	avatar_pivot = Node3D.new()
	avatar_pivot.name = "Facing"
	add_child(avatar_pivot)
	if ResourceLoader.exists("res://game/runner.gd"):
		visual = load("res://game/runner.gd").new()
		avatar_pivot.add_child(visual)

	aim = Node3D.new()
	aim.name = "ViewPivot"
	aim.position.y = 1.6
	add_child(aim)
	boom = CameraBoom.new()
	boom.name = "CameraCollision"
	boom.spring_length = 3.5
	var camera_sphere := SphereShape3D.new()
	camera_sphere.radius = 0.16
	aim.add_child(boom)
	_eye_test = PhysicsShapeQueryParameters3D.new()
	_eye_test.shape = camera_sphere
	_eye_test.collision_mask = 1
	_eye_test.exclude = [get_rid()]
	_eye_test.collide_with_areas = false
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.065
	camera.far = 1550.0
	camera.fov = 73.0
	camera.position.z = boom.spring_length
	boom.add_child(camera)
	camera.current = true
	aim.rotation.y = yaw
	boom.rotation.x = pitch
	if first_person:
		set_first_person(true)
	else:
		_cache_garments()
	set_comfort({})

## Public control preferences, independent of how the menu stores them.
## sensitivity: look gain multiplier [0.35, 2.0], default 1.
## toggle_sprint: tap instead of hold, true by default. Spawn clears the latch.
## reduced_motion: suppress roll, banking, bob, impact and FOV pulses, default false.
## fov: first-person vertical field of view in degrees [65, 95], default 77.
## A partial update leaves all other options unchanged.
func set_comfort(options: Dictionary) -> void:
	var gain: Variant = options.get("sensitivity")
	if (gain is int or gain is float) and is_finite(float(gain)):
		sensitivity = BASE_SENSITIVITY * clampf(float(gain), 0.35, 2.0)
	var angle: Variant = options.get("fov")
	if (angle is int or angle is float) and is_finite(float(angle)):
		_first_fov = clampf(float(angle), 65.0, 95.0)
	if options.get("toggle_sprint") is bool:
		if _toggle_sprint != bool(options.toggle_sprint):
			_sprint_latched = false
		_toggle_sprint = bool(options.toggle_sprint)
	if options.get("reduced_motion") is bool:
		_reduced_motion = bool(options.reduced_motion)
	if _reduced_motion:
		_lean = 0.0
		_turn_inertia = 0.0
		_prior_bank = 0.0
		_bob_weight = 0.0
		_impact = 0.0
		_impact_velocity = 0.0
		if camera != null:
			camera.rotation.z = 0.0
	if camera != null and (_reduced_motion or (first_person and options.has("fov"))):
		_fix_fov(_first_fov if first_person else 72.0)
	if visual != null and visual.has_method("set_comfort"):
		visual.call("set_comfort", get_comfort())

func get_comfort() -> Dictionary:
	return {
		"sensitivity": sensitivity / BASE_SENSITIVITY,
		"toggle_sprint": _toggle_sprint,
		"reduced_motion": _reduced_motion,
		"fov": _first_fov
	}

## Course-relative steering. Only the escape director enables this. Turning
## the camera never changes a pending vault, lane correction or wall probe.
func set_escape_run(enabled: bool, heading := Vector3.FORWARD) -> void:
	if enabled != _escape_run:
		_sprint_latched = false
	_escape_run = enabled
	_escape_pace = SPRINT_SPEED
	_escape_air_rate = 1.
	_escape_hook = false
	_escape_drift = Vector3.ZERO
	_escape_scrape = 0.0
	_escape_impact = 0.0
	_escape_cover = 0.0
	_escape_tuck = 0.0
	set_escape_heading(heading)

func set_escape_pace(value: float, hook := false) -> void:
	if not _escape_run: return
	_escape_pace = clampf(value,8.85,24.)
	_escape_hook = hook
	# Shorten the ballistic clock and roll as forward pace rises. The same
	# 7–8 m arc must still fit between a late gap and the physical shutter.
	# Neither the capsule, the map scale nor world time changes.
	_escape_air_rate = maxf(1.,_escape_pace/SPRINT_SPEED)

func _escape_planar(planar: Vector3,grounded: bool,rushing: bool,dt: float) -> Vector3:
	# Independent acceleration on each course-relative axis. A last-instant
	# cut, especially on a bridge, cannot steal forward momentum at takeoff.
	var forward := -_course_basis.z
	var right := _course_basis.x
	var lateral := Input.get_axis("left","right")
	var excess := maxf(0.,_escape_pace-SPRINT_SPEED)
	var target := _escape_pace if rushing else WALK_SPEED
	var drag := _slide_left>0. or _roll_left>0.
	if _low and not drag: target = 2.2
	var speed := planar.dot(forward)
	if drag: target = minf(target,maxf(2.65,speed-.92*dt))
	var coast := 41.0+excess*1.68 if grounded else 15.5+excess*.8
	speed = move_toward(speed,target,coast*dt)
	var side := planar.dot(right)
	var limit := 6.5+excess*.57
	var bite := 61.+excess*6.1 if grounded else 46.+excess*5.45
	if absf(lateral)<.05 or lateral*side<0.: bite *= 1.29
	if drag:
		limit *= .92
		bite *= .94
	elif _low:
		limit = 3.8
	side = move_toward(side,lateral*limit,bite*dt)
	var result := forward*speed+right*side
	if drag and result.length_squared()>.01: _carry_dir = result.normalized()
	return result

func _jump_rate() -> float:
	return _escape_air_rate if _escape_run else 1.

func _fall_gravity() -> float:
	return GRAVITY*_escape_air_rate*_escape_air_rate if _escape_run else GRAVITY

func set_escape_heading(heading: Vector3) -> void:
	var axis := Vector3(heading.x, 0.0, heading.z)
	if axis.is_finite() and axis.length_squared() > 0.0001:
		_course_basis = Basis.looking_at(axis.normalized(), Vector3.UP)

func _drive_axis() -> Vector2:
	if not _escape_run or state == "hang":
		return Input.get_vector("left", "right", "forward", "back")
	return Vector2(0.51 * Input.get_axis("left", "right"), -1.0).normalized()

func _intent(axis: Vector2) -> Vector3:
	var frame := _course_basis if _escape_run else Basis(Vector3.UP, yaw)
	return frame * Vector3(axis.x, 0.0, axis.y)

## Move the reference frame, not the motor. Call from the same physics tick
## that moves the streamed deck. All world-space anchors move with it.
func offset_run_origin(shift: Vector3) -> void:
	if not shift.is_finite() or shift.is_zero_approx(): return
	global_position += shift
	_lip += shift
	_top_target += shift
	_back_start += shift
	_back_pivot += shift
	_transfer_start += shift
	_traverse_start += shift
	_last_height += shift.y
	_old_eye += shift
	_candidate = {}
	_probe_delay = 0.0
	if visual != null and visual.has_method("shift_anchors"):
		visual.call("shift_anchors", shift)
	reset_physics_interpolation()

func sprint_enabled() -> bool:
	if _escape_run:
		return not Input.is_action_pressed("back")
	return _sprint_latched if _toggle_sprint else Input.is_action_pressed("sprint")

## A pickup is spent only on success. It cannot overwrite another live effect.
## Effects run on the player's physics clock: menus and cutscenes freeze time.
func use_gear(kind: String) -> bool:
	if _gear_left > 0.0 or kind not in ["speed", "jump"]:
		return false
	_gear_kind = kind
	_gear_left = GEAR_DURATION
	return true

func gear_status() -> Dictionary:
	return {"kind": _gear_kind, "remaining": _gear_left}

## Called by the inventory on an explicit gear press, never bound here.
## One chip may correct a normal flight near the apex or on the way down.
## Reject a premature press or a blocked launch WITHOUT consuming the item.
func use_air_step() -> bool:
	if not is_inside_tree() or get_tree().paused or not _grounded_once or is_on_floor():
		return false
	if _air_step_used or _low or _gear_left > 0.0 or _air_time < 0.10:
		return false
	if state not in ["jump", "fall"] or velocity.y > 4.0 or velocity.y < -18.0:
		return false
	if test_move(global_transform, Vector3.UP * 0.46, null, safe_margin):
		return false
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	var input_axis := _drive_axis()
	var wish := _intent(input_axis)
	if wish.length_squared() > 0.05:
		planar = planar.move_toward(wish.normalized() * maxf(planar.length(), WALK_SPEED), 3.6)
	velocity = planar.limit_length(maxf(SLIDE_LIMIT,_escape_pace+1.) if _escape_run else SLIDE_LIMIT)
	velocity.y = AIR_STEP_LIFT*_jump_rate()
	_air_step_used = true
	_clear_wall_run()
	_wall_used = true
	_grace = 0.0
	_clear_requests()
	state = "jump"
	action_performed.emit("空踏跳")
	return true

func _clear_requests() -> void:
	if glide.enabled: glide.clear_requests()
	_jump_buffer = 0.0
	_grab_buffer = 0.0
	_roll_buffer = 0.0
	_dive_buffer = 0.0
	_late_roll = 0.0
	_vault_crouch = false
	_deck_slide = 0.0
	_wing_slide = 0.0
	_wing_jump_in = false
	_link_slide = false
	_cast_back = false
	_cast_side = 0.0
	_charge = 0.0

func _notification(what: int) -> void:
	# A queued edge must not replay after a menu, key remap or focus change.
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_requests()
		_hang_jump_held = state == "hang"
		# Freeze the presented shoulder, not the bare physics boom behind it.
		# Leave all input clearing above intact. Present again via the live sweep.
		if what == NOTIFICATION_PAUSED and glide.enabled and not first_person and not _reduced_motion and _wing_shoulder>0. and _sample_written:
			return
		_reset_samples()

func _unhandled_input(event: InputEvent) -> void:
	# A new jump press owns this landing even when a physical key event
	# arrives one motor step before is_action_just_pressed turns true.
	if event is InputEventKey and glide.touch_window > 0.0 and event.is_action_pressed("jump"):
		_wing_jump_in = true
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - event.screen_relative.x * sensitivity, -PI, PI)
		pitch = clampf(pitch - event.screen_relative.y * sensitivity, -1.31, 1.24)
		aim.rotation.y = yaw
		boom.rotation.x = pitch

func _physics_process(dt: float) -> void:
	var wing_jump := _wing_jump_in
	_wing_jump_in = false
	_sample_pose()
	if _gear_left > 0.0:
		_gear_left = maxf(0.0, _gear_left - dt)
		if _gear_left <= 0.00001:
			_gear_left = 0.0
			_gear_kind = ""
	if not _escape_run and _toggle_sprint and Input.is_action_just_pressed("sprint"):
		_sprint_latched = not _sprint_latched
	if Input.is_action_just_pressed("view"):
		set_first_person(not first_person)
	_regrab = maxf(0.0, _regrab - dt)
	_roll_buffer = maxf(0.0, _roll_buffer - dt)
	_last_slide = maxf(0.0, _last_slide - dt)
	_carry_window = maxf(0.0, _carry_window - dt)
	_probe_delay -= dt
	_grip_probe_delay -= dt
	var input_axis := _drive_axis()
	var intent := _intent(input_axis)
	# Space is one edge. Preserve the chosen side of a hang dismount even
	# if the key is released while the hands are finishing their catch.
	var linking := _slide_left > 0.0 or _roll_left > 0.0 or state in ["vault", "climb"]
	var jump_edge := Input.is_action_just_pressed("jump")
	if state == "hang":
		# A newly held key after contact is enough to climb, even when the
		# platform reports its edge late. Never reuse the takeoff key.
		var jump_held := Input.is_action_pressed("jump")
		jump_edge = (jump_edge or jump_held) and not _hang_jump_held
		_hang_jump_held = jump_held
	if jump_edge:
		_jump_buffer = TIGHT_LINK_BUFFER if linking else LINK_BUFFER
		_cast_back = state == "hang" and Input.is_action_pressed("back")
		_cast_side = input_axis.x
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - dt)
	# A very short tap may present its held state one physics frame before
	# the just-pressed edge. Never reuse the catch edge as a second climb.
	var grab_edge := Input.is_action_just_pressed("grab") and not _release_grip
	if not Input.is_action_pressed("grab"):
		_release_grip = false
	_grab_buffer = (TIGHT_LINK_BUFFER if linking else 0.15) if grab_edge else maxf(_grab_buffer - dt, 0.0)

	if state in ["hang", "climb", "vault"]:
		var before := global_position
		_traverse(dt, input_axis.x)
		_traversal_velocity = (global_position - before) / dt
		_animate(dt, input_axis.x)
		return

	# move_and_collide on a climb does not update CharacterBody3D's previous
	# floor flag. A failed catch must not grant a grounded takeoff in midair.
	var grounded := is_on_floor() and not _exited_ledge
	_exited_ledge = false
	var crouch_edge := Input.is_action_just_pressed("crouch")
	var crouching := Input.is_action_pressed("crouch")
	if grounded:
		_grace = GROUND_GRACE
		_grounded_once = true
		_air_step_used = false
		_wall_used = false
		_clear_wall_run()
	else:
		_grace = maxf(0.0, _grace - dt)
		_air_time += dt
		if crouch_edge or (crouching and _air_time > 0.25 and velocity.y < -1.0):
			_roll_buffer = 0.38
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	if _escape_run and _escape_scrape>0.:
		# A crouch within nine ticks of clipping a shutter can salvage part
		# of the lost pace. A real low-capsule sweep rejects posts and walls.
		if grounded and crouching and not _low and not Input.is_action_pressed("back"):
			_set_low(true)
			if not test_move(global_transform,-_course_basis.z*.55,null,safe_margin):
				planar.z = minf(planar.z,-_escape_impact*.62)
				crouch_edge = true
			else:
				_set_low(false)
			_escape_scrape = 0.
		else:
			_escape_scrape = maxf(0.,_escape_scrape-dt)
	# Input can arrive a few milliseconds after the simulation's impact.
	# Correct ONLY a genuine hard landing: a normal Ctrl press remains a slide.
	if _late_roll > 0.00001 and grounded and crouch_edge and _jump_buffer <= 0.0:
		planar = _plant_roll(planar)
	_late_roll = maxf(0.0, _late_roll - dt) if grounded else 0.0
	# A deliberate two-key chord at walking pace. Never steal ordinary vaults,
	# a sprint slide or a wall run. Both key orders work at a standstill.
	if grounded and crouching and planar.length_squared() < 8.5 and _regrab <= 0.0 and _roll_left == 0.0 and _slide_left == 0.0:
		if _grip_probe_delay <= 0.0 or grab_edge or crouch_edge:
			_grip_probe_delay = 0.11
			var hold := _reverse_grip()
			_drop_hint = not hold.is_empty()
			if _drop_hint and (grab_edge or (crouch_edge and Input.is_action_pressed("grab"))):
				_turn_over_lip(hold)
				_animate(dt, input_axis.x)
				return
	else:
		_drop_hint = false

	# Idle prompts are cheap. Catch presses and held-air grabs always use a fresh
	# collision query: at sprint speed a cached 100 ms old lip is almost a metre away.
	var reach := (Input.is_action_pressed("grab") and not _release_grip) or _grab_buffer > 0.0
	var jump_reach := grounded and _jump_buffer > 0.0 and input_axis.y < -0.15
	var asking := reach or jump_reach
	# Consume the assist only on a real late catch of a walkable low lip.
	# Manual presses always take precedence; never cross an unsupported gap.
	var assisted := _escape_run and _escape_hook and not asking and grounded and not _low and _regrab<=0. and not Input.is_action_pressed("crouch")
	# A fresh E near a low obstacle can plant a hand directly from a slide
	# or the planted foot of a roll. Never stand through a crossbeam, auto-
	# climb a tall wall, steal a jump, or leave the ground without support.
	var low_exit := _slide_left > 0.0 or (_roll_left > 0.0 and _roll_left <= ROLL_TIME * (1.0 - ROLL_PLANT))
	if grounded and low_exit and _grab_buffer > 0.0 and _jump_buffer <= 0.0 and _regrab <= 0.0 \
			and input_axis.y < -0.15 and _carry_dir.dot(_forward()) > 0.60 and _can_fit(global_position, FULL_HEIGHT):
		var hand := _find_ledge()
		if not hand.is_empty() and hand.top.y - global_position.y <= 1.16:
			_set_low(false)
			_begin_ledge(hand, true)
			_animate(dt, input_axis.x)
			return
	if _low or _regrab > 0.0:
		_candidate = {}
	elif _probe_delay <= 0.0 or asking or assisted:
		_probe_delay = 0.09
		_candidate = _find_ledge()
		_wall_nearby = grounded and planar.length() >= 4.0 and not _side_wall().is_empty()
	if assisted and not _candidate.is_empty():
		var ahead: float = (_candidate.top-global_position).dot(_forward())
		if ahead<=maxf(.69,_escape_pace*.036) and _candidate.top.y-global_position.y<=1.16:
			_escape_hook = false
			_begin_ledge(_candidate,true)
			action_performed.emit("抓钩助跃")
			_animate(dt,input_axis.x)
			return
	if asking and not _candidate.is_empty():
		var rise: float = _candidate.top.y - global_position.y
		var quick := grounded and rise <= 1.16
		if quick or (reach and rise >= 0.70 and rise <= 2.22):
			_begin_ledge(_candidate, quick)
			_animate(dt, input_axis.x)
			return

	# A NEW, held low input during the last part of a roll can meet the
	# next beam at speed. Holding the original roll key never starts it.
	if not grounded or not crouching or _jump_buffer > 0.0:
		_link_slide = false
	elif crouch_edge and _roll_left > 0.0 and _roll_left <= TIGHT_LINK_BUFFER:
		_link_slide = true
	var from_roll := _link_slide and _roll_left <= dt
	if from_roll:
		_roll_left = 0.0
		_link_slide = false
	# A late crouch press on a sprint vault waits for an actual floor contact.
	# Releases, jump overrides and runoff over a drop cancel it; no phantom slide.
	var from_deck := _deck_slide > 0.0 and grounded and crouching and _jump_buffer <= 0.0
	_deck_slide = maxf(0.0, _deck_slide - dt) if crouching and not grounded and _jump_buffer <= 0.0 else 0.0
	# The last fraction of a second before wing contact counts as one plant.
	# Just holding crouch from takeoff never arms a slide; brake authority,
	# impact rolls, real support and the standard speed cap all stay intact.
	var begin_slide := crouch_edge or from_roll or from_deck
	if grounded and glide.enabled and glide.touch_window > 0.0:
		var veto := wing_jump or _jump_buffer > 0.0 or Input.is_action_pressed("back") or Input.is_action_pressed("dive")
		begin_slide = (begin_slide or _wing_slide > 0.0) and crouching and not veto
	_wing_slide = maxf(0.0, _wing_slide - dt) if crouching and not grounded else 0.0
	if grounded and begin_slide and planar.length() > 5.0 and _roll_left <= 0.0 and _slide_left <= 0.0:
		_slide_left = SLIDE_TIME
		_carry_dir = planar.normalized()
		# Re-tapping Ctrl should not act as a speed pump.
		if _last_slide <= 0.0:
			var limit := SPRINT_SPEED * SPEED_SCALE if _gear_kind == "speed" else SLIDE_LIMIT
			if _escape_run: limit = maxf(_escape_pace,planar.length())
			planar = _carry_dir * clampf(planar.length() + 0.85, 6.4, limit)
		_last_slide = 0.80
		action_performed.emit("滑铲")
	var was_sliding := _slide_left > 0.0
	var was_rolling := _roll_left > 0.0
	_slide_left = maxf(0.0, _slide_left - dt*_jump_rate())
	_roll_left = maxf(0.0, _roll_left - dt*_jump_rate())
	# Let go under a crossbeam: coast to the first safe stand-up point
	# instead of losing momentum to the crouch speed inside the tunnel.
	if not grounded or (was_sliding and not crouching and _can_fit(global_position, FULL_HEIGHT)):
		_slide_left = 0.0
	if was_sliding and _slide_left <= 0.0:
		_carry_window = 0.12
	_set_low(_roll_left > 0.0 or _slide_left > 0.0 or (grounded and crouching))

	# Plant both feet before the long jump. Q does not reserve a future
	# takeoff in the air. A normal jump, crouch or grab explicitly cancels it.
	var launch := -1.0
	if not grounded or _low or _jump_buffer > 0.0 or reach:
		_charge = 0.0
	elif Input.is_action_pressed("precision") and (_charge > 0.0 or Input.is_action_just_pressed("precision")):
		_charge = minf(CHARGE_TIME, _charge + dt)
		_charge_dir = intent.normalized() if intent.length_squared() > 0.05 else _forward()
	elif _charge > 0.0:
		# Check the first head-clearance sweep. move_and_slide handles all
		# later impacts, including lips and the far side of the gap.
		if _can_fit(global_position, FULL_HEIGHT) and not test_move(global_transform, Vector3.UP * 0.32, null, safe_margin):
			launch = _charge / CHARGE_TIME
		else:
			action_performed.emit("上方空间不足")
		_charge = 0.0

	# A single airborne tuck trades hang time for a predictable, short landing.
	# Buffer a tap immediately after takeoff, never a tap made on the ground.
	if grounded:
		_dive_buffer = 0.0
		_dive_time = 0.0
	elif _dive_time <= 0.0 and _grounded_once and not _low:
		_dive_buffer = 0.14 if Input.is_action_just_pressed("dive") else maxf(0.0, _dive_buffer - dt)
		if _dive_buffer > 0.0 and _air_time >= DIVE_EARLIEST:
			_dive_buffer = 0.0
			_dive_time = dt
			_clear_wall_run()
			_wall_used = true
			_grace = 0.0
			_jump_buffer = 0.0
			planar *= 0.88
			velocity.y = minf(-4.5, velocity.y)
			action_performed.emit("俯冲翻滚")
	elif _dive_time > 0.0:
		_dive_time += dt

	var soaring := false
	if glide.enabled:
		var free_air := not grounded and not _escape_run and _grounded_once and _grace<=.0 and not _low and _dive_time<=.0 and not _wall_running and _kick_left<=.0
		soaring = glide.engage(self, free_air, _air_time, planar, input_axis)
		if soaring: _jump_buffer = 0.0
		if not soaring or is_on_wall() or Input.is_action_pressed("back") or velocity.y > -1.5:
			_wing_slide = 0.0
		elif crouch_edge and crouching:
			_wing_slide = 0.14
	var rushing := sprint_enabled() and input_axis.y <= 0.25
	if launch >= 0.0:
		planar = _charge_dir * lerpf(5.0, 10.45, launch)
		if _gear_kind == "speed":
			planar *= SPEED_SCALE
	elif _charge > 0.0:
		planar = planar.move_toward(Vector3.ZERO, 75.0 * dt)
	elif _dive_time > 0.0:
		# Permit minor steering without a second horizontal impulse.
		var axis := intent.normalized() if not intent.is_zero_approx() else planar.normalized()
		planar = planar.move_toward(axis * maxf(0.0, planar.length() - 3.0 * dt), 5.0 * dt)
	elif soaring:
		var flight := glide.steer_velocity(self,dt,planar,input_axis,_forward())
		planar = Vector3(flight.x,0.,flight.z)
		velocity.y = flight.y
	elif _escape_run and _kick_left <= 0.0:
		planar = _escape_planar(planar,grounded,rushing,dt)
	elif _roll_left > 0.0 or _slide_left > 0.0:
		var braking := 3.9 if _slide_left > 0.0 else 2.45
		if intent.length_squared() > 0.05:
			var heading := intent.normalized()
			if _carry_dir.dot(heading) > -0.60:
				# Allow a clean line adjustment without a sideways snap.
				var grip := 3.1 if _slide_left > 0.0 else 2.65
				_carry_dir = _carry_dir.lerp(heading, 1.0 - exp(-grip * dt)).normalized()
			else:
				braking += 8.5
		planar = _carry_dir * maxf(2.5, planar.length() - braking * dt)
	else:
		var target_speed := 2.2 if _low else (SPRINT_SPEED if rushing else WALK_SPEED)
		if _gear_kind == "speed" and not _low:
			target_speed *= SPEED_SCALE
		if grounded:
			planar = _ground_drive(planar, intent, target_speed, rushing, dt)
		elif intent.length_squared() > 0.001:
			# Redirect rather than braking on small midair aiming corrections.
			# Full reversals and the first moments of a wall kick stay ballistic.
			var grip := 7.6
			if _kick_left <= 0.0 and planar.dot(intent) > 0.0:
				grip = 9.6
			planar = planar.move_toward(intent * maxf(target_speed, planar.length()), grip * dt)
	velocity.x = planar.x
	velocity.z = planar.z
	var jumped := false
	var wall_step := false
	if not grounded and _dive_time <= 0.0 and not soaring:
		wall_step = _wall_step(dt, rushing and input_axis.y < -0.35 and not crouching, planar, input_axis.x)
	if wall_step:
		# Velocity is already projected onto the wall, or away from it for the kick.
		planar = Vector3(velocity.x, 0.0, velocity.z)
	elif launch >= 0.0:
		_grace = 0.0
		velocity.y = lerpf(6.2, 9.05, launch) * (JUMP_SCALE if _gear_kind == "jump" else 1.0)
		jumped = true
		action_performed.emit("蓄力远跳")
	elif _dive_time > 0.0:
		velocity.y = maxf(-37.0, velocity.y - DIVE_GRAVITY * dt)
		_roll_buffer = 0.38
	elif _jump_buffer > 0.0 and _grace > 0.0 and _roll_left <= ROLL_TIME * (1.0 - ROLL_PLANT) and _can_fit(global_position, FULL_HEIGHT):
		# The shoulder is already upright and the foot is planted before
		# the roll is cancellable. Nothing bypasses the overhead fit test.
		var slide_link := was_sliding or _carry_window > 0.0
		var wing_link := glide.enabled and glide.touch_window>0.0 and not was_sliding and _carry_window>0.0
		_jump_buffer = 0.0
		_grace = 0.0
		_slide_left = 0.0
		_roll_left = 0.0
		_late_roll = 0.0
		_carry_window = 0.0
		_set_low(false)
		velocity.y = JUMP_SPEED * (JUMP_SCALE if _gear_kind == "jump" else 1.0) * _jump_rate()
		jumped = true
		action_performed.emit("滚身接跳" if was_rolling else ("翼降接跳" if wing_link else ("滑铲接跳" if slide_link else "起跳")))
	elif soaring:
		_wall_grace = 0.0
		_transfer_left = 0.0
		_transfer_hint = false
	elif not grounded:
		velocity.y = maxf(-37.0, velocity.y - _fall_gravity() * dt)
	else:
		velocity.y = -0.25
	var impact_speed := -velocity.y
	if grounded and not jumped and not _low and planar.length_squared() > 1.0:
		_step_over_curb(planar * dt)
	if grounded and glide.enabled:
		_takeoff_drift = get_platform_velocity()
		_takeoff_belt = _belt_underfoot(_takeoff_drift)
	var pre_move := global_position
	move_and_slide()
	if glide.enabled: glide.after_move(self,pre_move)
	if _escape_run and grounded and is_on_wall():
		var delta_pos := global_position-pre_move
		# A shallow hit on the exact tangent of a box can cancel both axes.
		# Retry only the unused sideways motion, swept, never the forward step.
		if absf(delta_pos.x)<.001 and absf(delta_pos.z)<.005 and absf(planar.x)>1.:
			move_and_collide(Vector3.RIGHT*planar.x*dt)
		if not _low and -planar.z>7. and (absf(delta_pos.z)<.045 or absf(velocity.z)<4.) and _escape_scrape<=0.:
			_escape_scrape = .15
			_escape_impact = minf(-planar.z,_escape_pace)
	if _wall_running and (is_on_floor() or is_on_ceiling() or get_speed() < 2.0):
		_clear_wall_run()
	if is_on_floor() and not grounded:
		# Godot adds floor drift on takeoff. Re-landing on that very belt
		# makes velocity floor-relative again. Remove only shared forward
		# motion: never subtract from a crosswind or force a reverse step.
		if _takeoff_belt.is_valid() and _takeoff_drift.is_equal_approx(get_platform_velocity()) and _takeoff_belt == _belt_underfoot(_takeoff_drift):
			var belt := _takeoff_drift
			var overlap := belt * clampf(velocity.dot(belt) / belt.length_squared(),0.,1.)
			velocity -= overlap
			planar -= overlap
		_takeoff_belt = RID()
		_clear_wall_run()
		var tucked := _dive_time > 0.0
		_dive_time = 0.0
		_dive_buffer = 0.0
		if _grounded_once and (_air_time > 0.15 or tucked) and impact_speed > 3.4:
			if not _reduced_motion:
				_impact_velocity = clampf((impact_speed/_jump_rate() - 2.0) * 0.47, 0.0, 6.0)
			if _roll_buffer > 0.0 and impact_speed >= 4.0:
				var carry := _plant_roll(planar)
				velocity.x = carry.x
				velocity.z = carry.z
			else:
				_late_roll = LATE_ROLL if impact_speed >= 4.0 else 0.0
				action_performed.emit("落地")
		_roll_buffer = 0.0
		_air_time = 0.0
	if _roll_left > 0.0:
		state = "roll"
	elif _slide_left > 0.0:
		state = "slide"
	elif _charge > 0.0 and is_on_floor():
		state = "charge"
	elif _dive_time > 0.0:
		state = "dive"
	elif _wall_running:
		state = "wallrun"
	elif _kick_left > 0.0 and not is_on_floor():
		state = "wallkick"
	elif not is_on_floor() or jumped:
		state = "jump" if velocity.y > 0.15 else "fall"
	elif _low:
		state = "crouch"
	elif get_speed() > 6.3:
		state = "sprint"
	elif get_speed() > 2.4:
		state = "run"
	elif get_speed() > 0.12:
		state = "walk"
	else:
		state = "idle"
	_animate(dt, input_axis.x)

func _belt_underfoot(drift: Vector3) -> RID:
	if drift.is_zero_approx() or drift.y != 0.: return RID()
	for index in get_slide_collision_count():
		var hit := get_slide_collision(index)
		var carrier := hit.get_collider() as StaticBody3D
		if carrier and not carrier is AnimatableBody3D and hit.get_normal().y>.99 and carrier.constant_linear_velocity.is_equal_approx(drift):
			return carrier.get_rid()
	return RID()

func _ground_drive(planar: Vector3, intent: Vector3, target: float, running: bool, dt: float) -> Vector3:
	if intent.is_zero_approx():
		return planar.move_toward(Vector3.ZERO, 40.0 * dt)
	# A firm foot plant gives quick cutbacks; simply raising maximum speed
	# would have changed the jump geometry and made narrow landings harder.
	var alignment := planar.normalized().dot(intent.normalized())
	var acceleration := 31.0 if running else 35.0
	if alignment < 0.9 and planar.length_squared() > 2.0:
		acceleration = lerpf(46.0, acceleration, smoothstep(-0.85, 0.90, alignment))
	if _carry_window > 0.0 and running and alignment > 0.75 and not _low:
		target = maxf(target, planar.length() - 4.0 * dt)
	return planar.move_toward(intent * target, acceleration * dt)

func _plant_roll(planar: Vector3) -> Vector3:
	_late_roll = 0.0
	_roll_left = ROLL_TIME
	_set_low(true)
	_carry_dir = planar.normalized() if planar.length() > 0.4 else _forward()
	# Approach speed matters. Keep the impulse bounded even on a long dive.
	var limit := SPRINT_SPEED * SPEED_SCALE if _gear_kind == "speed" else 9.65
	if _escape_run: limit = maxf(_escape_pace,planar.length())
	var carry := clampf(planar.length() + 0.8, 3.8, limit)
	action_performed.emit("落地翻滚")
	return _carry_dir * carry

func _step_over_curb(motion: Vector3) -> void:
	# Flat roof flashings and 30 cm rims should not stop a run dead. Verify
	# both the cap and overhead clearance, then perform the rise as a sweep.
	var front := motion.normalized() * (RADIUS + 0.025) + motion
	var ankle := global_position + Vector3.UP * 0.075
	var face := _ray(ankle, ankle + front)
	if face.is_empty() or absf(face.normal.y) > 0.18:
		return
	var ahead := global_position + front
	var top := _ray(ahead + Vector3.UP * 0.36, ahead + Vector3.UP * 0.035)
	if top.is_empty() or top.normal.y < 0.95:
		return
	var lift := float(top.position.y) - global_position.y
	if lift < 0.055 or lift > 0.335:
		return
	var raise_by := Vector3.UP * (lift + 0.018)
	if test_move(global_transform, raise_by, null, safe_margin):
		return
	var raised := global_transform.translated(raise_by)
	if test_move(raised, motion, null, safe_margin):
		return
	move_and_collide(raise_by)

func _clear_wall_run() -> void:
	_wall_running = false
	_wall_elapsed = 0.0
	_wall_grace = 0.0
	_kick_left = 0.0
	_wall_side = 0.0
	_transfer_left = 0.0
	_transfer_hint = false
	_second_wall = false

func _side_wall() -> Dictionary:
	# Two spaced contacts reject rails, single poles and the very end of a wall.
	# Once latched, casts follow the original face rather than the camera heading.
	var forward := _forward()
	var right := forward.cross(Vector3.UP)
	var origin := global_position + Vector3.UP * 0.38
	for side in [-1.0, 1.0]:
		if _wall_running and _wall_side != float(side):
			continue
		var toward := -_wall_normal if _wall_running else right * float(side)
		var hit := _ray(origin, origin + toward * WALL_REACH)
		if hit.is_empty():
			continue
		var normal: Vector3 = hit.normal
		if absf(normal.y) > 0.10 or normal.dot(toward) > -0.86:
			continue
		normal = Vector3(normal.x, 0, normal.z).normalized()
		var line := _wall_axis if _wall_running else forward.slide(normal).normalized()
		if _wall_running and normal.dot(_wall_normal) < 0.98:
			continue
		var lead := origin + line * 0.36 + Vector3.UP * 0.45
		var next := _ray(lead, lead - normal * WALL_REACH)
		if next.is_empty() or next.normal.dot(normal) < 0.98:
			continue
		var distance := (origin - Vector3(hit.position)).dot(normal)
		if absf(distance - (lead - Vector3(next.position)).dot(normal)) > 0.075:
			continue
		return {"normal": normal, "axis": line, "side": float(side), "distance": distance}
	return {}

func _wall_step(dt: float, wants_wall: bool, planar: Vector3, strafe: float) -> bool:
	_wall_grace = maxf(0.0, _wall_grace - dt)
	_kick_left = maxf(0.0, _kick_left - dt)
	_transfer_left = maxf(0.0, _transfer_left - dt)
	if Input.is_action_pressed("crouch"):
		_transfer_left = 0.0
		_wall_grace = 0.0
	if not _wall_running and _kick_left <= 0.0:
		_wall_side = 0.0 if _wall_grace <= 0.0 else _wall_side
	# A switch is not a refreshed wall run. Require a previous real kick,
	# an explicit strafe INTO the other wall, and room to cross a real gap.
	# Looking around, a narrow slot, or an extra Space alone can't trigger it.
	var transfer := _transfer_left > 0.0 and not _second_wall and wants_wall and (
		_forward().cross(Vector3.UP).dot(_wall_normal) * strafe > 0.45 and
		(global_position - _transfer_start).dot(_wall_normal) >= 1.10 and
		planar.dot(_wall_normal) > 0.15)
	if not _wall_running and ((_wall_used and not transfer) or not _grounded_once or not wants_wall or
			_air_time < 0.095 or velocity.y < -4.5 or planar.length_squared() < 22.1 or _low):
		if _wall_grace > 0.0 and _jump_buffer > 0.0 and not Input.is_action_pressed("crouch"):
			_launch_kick(planar)
			return true
		return false
	var contact := _side_wall()
	if _wall_running and (Input.is_action_pressed("crouch") or not wants_wall or _forward().dot(_wall_axis) < 0.36):
		# Keep simultaneous jump + Shift release responsive, but Ctrl explicitly drops.
		if _jump_buffer > 0.0 and not Input.is_action_pressed("crouch"):
			_launch_kick(planar)
			return true
		_clear_wall_run()
		return false
	if not _wall_running:
		if contact.is_empty() or planar.normalized().dot(contact.axis) < (0.52 if transfer else 0.65):
			return false
		if transfer and (contact.normal.dot(_wall_normal) > -0.90 or contact.axis.dot(_wall_axis) < 0.82):
			return false
		_wall_axis = contact.axis
		_wall_normal = contact.normal
		_wall_side = contact.side
		_wall_running = true
		_wall_used = true
		_second_wall = transfer
		_transfer_left = 0.0
		_kick_left = 0.0
		_grace = 0.0
		_wall_elapsed = 0.0
		velocity.y = clampf(velocity.y, -1.1, 2.1) if transfer else clampf(velocity.y, 0.6, 4.25)
		action_performed.emit("换墙跑" if transfer else "蹬墙跑")
	if _jump_buffer > 0.0:
		_launch_kick(planar)
		return true
	_wall_elapsed += dt
	if contact.is_empty() or _wall_elapsed >= (TRANSFER_DURATION if _second_wall else WALL_TIME):
		_wall_running = false
		_wall_grace = WALL_EXIT_GRACE
		return false
	var goal := SPRINT_SPEED * SPEED_SCALE if _gear_kind == "speed" else SPRINT_SPEED
	var speed := move_toward(planar.length(), goal, 7.5 * dt)
	var correction := clampf((0.375 - float(contact.distance)) * 13.0, -3.55, 0.65)
	var along := _wall_axis * speed + _wall_normal * correction
	velocity = Vector3(along.x, velocity.y - dt * 8.6, along.z)
	return true

func _launch_kick(planar: Vector3) -> void:
	_takeoff_belt = RID()
	_wall_running = false
	_wall_grace = 0.0
	_kick_left = KICK_TIME
	_jump_buffer = 0.0
	_grace = 0.0
	velocity = _wall_axis * clampf(planar.length() * 0.78, 5.1, 8.6) + _wall_normal * 6.1
	velocity.y = 5.70 if _second_wall else 6.45
	if not _second_wall:
		_transfer_left = TRANSFER_WINDOW
		_transfer_start = global_position
		# A hint only when there actually is an opposing face ahead.
		# Both capsule-height probes are still required at point of contact.
		var ahead := global_position + _wall_axis * 2.1 + Vector3.UP * 1.15
		var opposite := _ray(ahead, ahead + _wall_normal * 4.1)
		_transfer_hint = not opposite.is_empty() and opposite.normal.dot(_wall_normal) < -0.90 and (
			(opposite.position - ahead).dot(_wall_normal) > 1.45)
	action_performed.emit("换墙跳" if _second_wall else "蹬墙跳")

func _forward() -> Vector3:
	if _escape_run: return -_course_basis.z
	return Basis(Vector3.UP, yaw) * Vector3.FORWARD

func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(a, b, 1, [get_rid()])
	ray.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(ray)

func _can_fit(feet: Vector3, height: float) -> bool:
	# Slightly smaller query capsule and a 2 cm sole offset tolerate contact with floors.
	_probe_shape.height = height - 0.045
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe_shape
	query.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (height * 0.5 + 0.025))
	query.collision_mask = 1
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func can_respawn_standing(feet: Vector3) -> bool:
	return feet.is_finite() and _can_fit(feet,FULL_HEIGHT)

func _set_low(requested: bool) -> void:
	if _low == requested:
		return
	if not requested and not _can_fit(global_position, FULL_HEIGHT):
		return
	_low = requested
	var height := LOW_HEIGHT if _low else FULL_HEIGHT
	capsule.height = height
	collider.position.y = height * 0.5

func _find_ledge() -> Dictionary:
	var origin := global_position
	var forward := _forward()
	# At 24 m/s the runner moves 40 cm per 60 Hz tick. Lengthen the
	# approach ray for a manual plant; all landing and sweep checks remain.
	var reach := 1.28+(.58*smoothstep(11.,24.,_escape_pace) if _escape_run else 0.)
	for elevation in [0.295, 1.00, 1.65]:
		var start := origin + Vector3.UP * float(elevation)
		var wall := _ray(start, start + forward * reach)
		if wall.is_empty():
			continue
		var normal: Vector3 = wall.normal
		if absf(normal.y) > 0.24 or forward.dot(normal) > -0.58:
			continue
		normal.y = 0.0
		normal = normal.normalized()
		var point: Vector3 = wall.position
		# Probe just inside the lip, then verify a second load-bearing spot for the feet.
		var inside := point - normal * 0.10
		var upcast := Vector3(inside.x, origin.y + 2.30, inside.z)
		var surface := _ray(upcast, Vector3(inside.x, origin.y + 0.25, inside.z))
		if surface.is_empty() or surface.normal.y < 0.80:
			continue
		var top: Vector3 = surface.position
		var rise := top.y - origin.y
		if rise < 0.31 or rise > 2.22:
			continue
		# A 0.52 m deep parapet is wide enough for a planted foot. Sampling
		# too far back incorrectly classifies the game's training barriers as walls.
		var finish := top - normal * 0.27
		var floor_test := _ray(finish + Vector3.UP * 0.41, finish - Vector3.UP * 0.36)
		if floor_test.is_empty() or floor_test.normal.y < 0.78:
			continue
		finish.y = float(floor_test.position.y) + 0.045
		# For low narrow obstacles prefer a true pass over the rail. Verify the far
		# side is a real walkable landing; never vault blindly out over a street.
		if rise <= 1.16:
			var far_side := top - normal * 0.98
			var back := _ray(far_side + Vector3.UP * 0.23, far_side - Vector3.UP * 1.53)
			if not back.is_empty() and back.normal.y > 0.78:
				var far_height: float = back.position.y
				if top.y - far_height > 0.35 and far_height >= origin.y - 0.47 and _can_fit(back.position, FULL_HEIGHT):
					finish = Vector3(far_side.x, top.y + 0.045, far_side.z)
		if not _can_fit(finish, FULL_HEIGHT):
			continue
		return {"top": Vector3(point.x, top.y, point.z), "finish": finish, "normal": normal}
	return {}

## The near side must be able to carry both hands and provide a place to
## climb back to. Probe the full arc before committing; never snap through
## a rail, cantilevered lip, nearby floor, or a tight overhead structure.
func _reverse_grip() -> Dictionary:
	var start := global_position
	if not _can_fit(start, FULL_HEIGHT):
		return {}
	var forward := _forward()
	var under := start - Vector3.UP * 0.16
	var hit := _ray(under + forward * 1.02, under - forward * 0.08)
	if hit.is_empty() or absf(hit.normal.y) > 0.07 or forward.dot(hit.normal) < 0.83:
		return {}
	var normal: Vector3 = hit.normal
	normal = normal.slide(Vector3.UP).normalized()
	var surface: Vector3 = hit.position
	var reach := (surface - start).dot(normal)
	if reach < -0.10 or reach > 0.88:
		return {}
	var side := Vector3.UP.cross(normal)
	var lip := Vector3(surface.x, start.y, surface.z)
	for lateral in [-0.25, 0.0, 0.25]:
		var grasp := lip + side * float(lateral)
		var cap_at := grasp - normal * 0.09
		var cap := _ray(cap_at + Vector3.UP * 0.20, cap_at - Vector3.UP * 0.16)
		var face := _ray(grasp + normal * 0.12 - Vector3.UP * 0.22, grasp - normal * 0.13 - Vector3.UP * 0.22)
		if cap.is_empty() or face.is_empty() or face.normal.dot(normal) < 0.98 or cap.normal.y < 0.96 or absf(cap.position.y - start.y) > 0.07:
			return {}
		lip.y = cap.position.y
	var finish := lip - normal * 0.39 + Vector3.UP * 0.045
	var floor_hit := _ray(finish + Vector3.UP * 0.11, finish - Vector3.UP * 0.15)
	var elbow := lip + normal * (RADIUS + 0.065) + Vector3.UP * 0.09
	var hang := lip + normal * (RADIUS + 0.065) - Vector3.UP * 1.48
	if floor_hit.is_empty() or floor_hit.normal.y < 0.93 or not _can_fit(finish, FULL_HEIGHT) or not _can_fit(hang, FULL_HEIGHT):
		return {}
	# Always test the standing hull, even when Ctrl was held first.
	var was_low := _low
	_set_low(false)
	var blocked := test_move(global_transform, elbow - start, null, safe_margin)
	if not blocked:
		blocked = test_move(global_transform.translated(elbow - start), hang - elbow, null, safe_margin)
	_set_low(was_low)
	if blocked:
		return {}
	return {"normal":normal, "top":lip, "finish":finish, "elbow":elbow}

func _turn_over_lip(hit: Dictionary) -> void:
	_set_low(false)
	_back_grip = true
	_back_start = global_position
	_back_elapsed = 0.0
	_back_pivot = hit.elbow
	_back_yaw = angle_difference(yaw, atan2(hit.normal.x, hit.normal.z))
	_begin_ledge(hit, false)

func _settle_grip(dt: float) -> void:
	var before := clampf(_back_elapsed / BACK_GRIP_DURATION, 0.0, 1.0)
	_back_elapsed += dt
	var t := minf(_back_elapsed / BACK_GRIP_DURATION, 1.0)
	var end := _lip + _wall_normal * (RADIUS + 0.065) - Vector3.UP * 1.48
	var target := _back_start.lerp(_back_pivot, smoothstep(0.0, 0.47, t))
	target += (end - _back_pivot) * smoothstep(0.47, 1.0, t)
	var turn := smoothstep(0.0, 0.91, t) - smoothstep(0.0, 0.91, before)
	_script_turn = turn * _back_yaw
	yaw = wrapf(yaw + _script_turn, -PI, PI)
	var col := move_and_collide(target - global_position)
	if col and global_position.distance_to(target) > 0.045:
		_leave_ledge(false)
		return
	if t >= 1.0:
		_back_grip = false
		_hang_time = 0.11

func _begin_ledge(hit: Dictionary, quick: bool) -> void:
	_takeoff_belt = RID()
	if glide.enabled: glide.finish(true)
	_charge = 0.0
	_dive_time = 0.0
	_dive_buffer = 0.0
	_release_grip = true
	_lip = hit.top
	_top_target = hit.finish
	_wall_normal = hit.normal
	var cap := SPRINT_SPEED * SPEED_SCALE if _gear_kind == "speed" else SLIDE_LIMIT
	if _escape_run: cap = maxf(cap,_escape_pace+.35)
	_approach_speed = clampf(velocity.dot(-_wall_normal), 0.0, cap)
	var approach_side := velocity.slide(_wall_normal)
	_escape_drift = Vector3.ZERO
	velocity = Vector3.ZERO
	_traversal_velocity = Vector3.ZERO
	_shimmy_speed = 0.0
	_shimmy_sign = 0.0
	_slide_left = 0.0
	_roll_left = 0.0
	_jump_buffer = 0.0
	_grab_buffer = 0.0
	_grace = 0.0
	_roll_buffer = 0.0
	_late_roll = 0.0
	_carry_window = 0.0
	_vault_crouch = false
	_deck_slide = 0.0
	_wing_slide = 0.0
	_wing_jump_in = false
	_link_slide = false
	_cast_back = false
	_air_time = 0.0
	_hang_time = 0.0
	_hang_jump_held = Input.is_action_pressed("jump")
	_candidate = {}
	_clear_wall_run()
	_wall_used = true
	if quick:
		_start_recovery(true)
		# A fast diagonal plant continues across the top of a long crate.
		# Require both a real matching lip and a free landing capsule before
		# committing. Never transfer sideways off an unsupported beam.
		if _escape_run and absf(approach_side.x)>1.:
			approach_side.y = 0.
			var shift := (approach_side*_recovery_length*.72).limit_length(1.12)
			var end := _top_target + shift
			var post := _ray(end+Vector3.UP*.25,end-Vector3.UP*.21)
			if not post.is_empty() and post.normal.y>.88 and absf(post.position.y-_lip.y)<.08 and _can_fit(end,FULL_HEIGHT):
				_escape_drift = shift
	else:
		state = "hang"
		action_performed.emit("抓住屋檐")

func _start_recovery(quick: bool) -> void:
	state = "vault" if quick else "climb"
	_traverse_start = global_position
	_recovery_time = 0.0
	_jump_buffer = 0.0
	_grab_buffer = 0.0
	_shimmy_speed = 0.0
	var rise := _top_target.y - global_position.y
	var depth := (global_position - _top_target).dot(_wall_normal)
	if quick:
		_recovery_length = clampf(0.25 + rise * 0.105 + depth * 0.068 - _approach_speed * 0.012, 0.32, 0.51)
	else:
		_recovery_length = clampf(0.38 + rise * 0.18, 0.55, 0.73)
	if _escape_run:
		var fast := smoothstep(11.,22.,_escape_pace)
		_recovery_length *= (1.-fast*(.10 if quick else .14))/_escape_air_rate
	action_performed.emit("撑跃" if quick else "攀上屋顶")

func _shimmy(dt: float, axis: float) -> void:
	if is_zero_approx(axis):
		_shimmy_sign = 0.0
	_shimmy_speed = move_toward(_shimmy_speed, axis * SHIMMY_SPEED, dt * 17.0)
	if is_zero_approx(_shimmy_speed):
		return
	var side := Vector3.UP.cross(_wall_normal)
	var shift := side * _shimmy_speed * dt
	# Keep the leading palm on the same wall and the opposite foot landing clear.
	# A corner, gap or pillar ends sideways travel without losing the current grip.
	var lead := _lip + shift + side * signf(_shimmy_speed) * 0.245
	var palm := lead - Vector3.UP * 0.19
	var wall := _ray(palm + _wall_normal * 0.11, palm - _wall_normal * 0.16)
	var top := lead - _wall_normal * 0.09
	var cap := _ray(top + Vector3.UP * 0.115, top - Vector3.UP * 0.10)
	var support := _top_target + shift
	var floor_hit := _ray(support + Vector3.UP * 0.12, support - Vector3.UP * 0.13)
	if (wall.is_empty() or wall.normal.dot(_wall_normal) < 0.985 or cap.is_empty() or
			cap.normal.y < 0.8 or floor_hit.is_empty() or floor_hit.normal.y < 0.8 or
			not _can_fit(support, FULL_HEIGHT) or
			test_move(global_transform, shift + side * signf(_shimmy_speed) * 0.026, null, safe_margin)):
		_shimmy_speed = 0.0
		return
	_lip += shift
	_top_target += shift
	if signf(_shimmy_speed) == signf(axis) and _shimmy_sign != signf(axis):
		_shimmy_sign = signf(axis)
		action_performed.emit("悬挂横移")

func _traverse(dt: float, sideways: float) -> void:
	if _back_grip:
		_settle_grip(dt)
		return
	if state == "hang":
		_hang_time += dt
		if Input.is_action_just_pressed("crouch"):
			_leave_ledge(false)
			return
		if _hang_time > 0.10:
			_shimmy(dt, sideways)
		var hold := _lip + _wall_normal * (RADIUS + 0.065) - Vector3.UP * 1.48
		var contact := move_and_collide((hold - global_position).limit_length(7.5 * dt))
		# Grounded reaches and low lips can hit the floor before reaching the face.
		# Finish the tangential movement without pushing through that obstruction.
		if contact:
			move_and_collide(contact.get_remainder().slide(contact.get_normal()))
		if _hang_time > 0.08 and (_jump_buffer > 0.0 or _grab_buffer > 0.0):
			if _jump_buffer > 0.0 and _cast_back:
				_cast_off_lip(hold)
			else:
				_start_recovery(false)
		return

	_recovery_time += dt
	var phase := clampf(_recovery_time / _recovery_length, 0.0, 1.0)
	var quick := state == "vault"
	if quick and phase >= 0.50:
		if not Input.is_action_pressed("crouch") or _jump_buffer > 0.0:
			_vault_crouch = false
		elif Input.is_action_just_pressed("crouch") and _approach_speed > 5.4:
			_vault_crouch = true
	var cross_at := 0.44 if quick else 0.59
	var apex := maxf(_lip.y, _top_target.y) + 0.09
	var approach := maxf((_traverse_start - _lip).dot(_wall_normal) - RADIUS - 0.045, 0.0)
	if _escape_run and quick:
		# A longer high-speed reach cannot turn into a one-tick lunge.
		# Keep the pre-lip sweep at runway speed until the knees clear.
		cross_at = maxf(cross_at,minf(.59,approach/(_escape_pace*_recovery_length)))
	var near_point := _traverse_start - _wall_normal * approach
	var rise := smoothstep(0.0, cross_at + 0.04, phase)
	var push := clampf((phase - cross_at) / (1.0 - cross_at), 0.0, 1.0)
	# Hermite horizontal travel reaches the landing with a nonzero exit speed.
	# There is no diagonal shortcut through the lip: at cross_at the soles already
	# clear the top. Every sub-path is still a capsule sweep, including the last.
	var towards := minf(1.0, phase / cross_at)
	var pos := _traverse_start.lerp(near_point, towards if _escape_run and quick else 1.0 - (1.0 - towards) * (1.0 - towards))
	var edge_to_end := _top_target - near_point
	var blended := push * push * (2.0 - push) if quick else smoothstep(0.0, 1.0, push)
	pos += edge_to_end * blended
	if _escape_run and quick: pos += _escape_drift*phase
	pos.y = lerpf(_traverse_start.y, apex, rise) - 0.073 * push * push
	var swept := move_and_collide(pos - global_position)
	if swept and global_position.distance_to(pos) > 0.02:
		_leave_ledge(false)
		return
	# A fresh Space near the end of the reach can launch from the supported
	# lip. The button that started a climb or vault was consumed on entry.
	if phase >= 0.76 and _jump_buffer > 0.0 and _spring_from_lip(quick):
		return
	if phase >= 1.0:
		if quick and _vault_crouch:
			var support := _ray(global_position + Vector3.UP*.035, global_position - Vector3.UP*.20)
			if not support.is_empty() and support.normal.y > .88:
				_deck_slide = .15
		_leave_ledge(true)

## A controlled dismount from a real hold; the camera stays in the
## player's hands. S+Space cannot pull a climber through a slab behind.
func _cast_off_lip(hold: Vector3) -> void:
	# Wait for the upper body to meet the grip. A low floor may prevent
	# full extension, so check the horizontal distance, not exact height.
	var reach := (global_position - hold).dot(_wall_normal)
	if reach > 0.09:
		return
	var sideways := Vector3.UP.cross(_wall_normal) * _cast_side
	var off := (_wall_normal + sideways * 0.69).normalized()
	var push := off * 0.39 + Vector3.UP * 0.48
	var hand := _lip - Vector3.UP * 0.17
	var support := _ray(hand + _wall_normal * 0.13, hand - _wall_normal * 0.15)
	if support.is_empty() or support.normal.dot(_wall_normal) < 0.92 or test_move(global_transform, push, null, safe_margin):
		_jump_buffer = 0.0
		_grab_buffer = 0.0
		_cast_back = false
		action_performed.emit("后方受阻")
		return
	_leave_ledge(false)
	_clear_requests()
	_grace = 0.0
	_wall_used = true
	velocity = off * 6.7
	velocity.y = 8.18
	state = "jump"
	# Consume this tick and refresh the old floor flag before accepting
	# any new action. No snap, teleport, or implicit camera reversal.
	move_and_slide()
	action_performed.emit("蹬檐后跳")

func _spring_from_lip(quick: bool) -> bool:
	if Input.is_action_pressed("crouch") or test_move(global_transform, Vector3.UP * 0.29, null, safe_margin):
		return false
	var anchored := false
	for back in [0.0, 0.24, 0.48, 0.65]:
		var sole := global_position + _wall_normal * float(back)
		var support := _ray(sole + Vector3.UP * 0.05, sole - Vector3.UP * 0.22)
		if not support.is_empty() and support.normal.y > 0.88 and absf(support.position.y - _lip.y) < 0.12:
			anchored = true
			break
	if not anchored:
		return false
	_leave_ledge(true)
	var carried := maxf(4.4, _approach_speed * 0.97) if quick else 4.1
	if not _escape_run and not Input.is_action_pressed("forward"):
		carried = minf(carried, 1.55)
	velocity = -_wall_normal * carried
	velocity.y = JUMP_SPEED * (JUMP_SCALE if _gear_kind == "jump" else 1.0) * _jump_rate()
	_grace = 0.0
	_air_time = 0.0
	state = "jump"
	# Consume the takeoff on this physics tick. The swept mantle uses
	# move_and_collide(), so is_on_floor() otherwise still describes the
	# ledge entrance and could cancel or recharge this jump on the next tick.
	move_and_slide()
	action_performed.emit("借力接跳")
	return true

func _leave_ledge(succeeded: bool) -> void:
	_back_grip = false
	_vault_crouch = false
	var was_vault := state == "vault"
	state = "fall"
	_exited_ledge = true
	_candidate = {}
	_regrab = 0.12 if succeeded else 0.32
	_release_grip = Input.is_action_pressed("grab") and not succeeded
	_jump_buffer = 0.0
	if not succeeded:
		_grab_buffer = 0.0
	_cast_back = false
	_shimmy_speed = 0.0
	_air_time = 0.0
	if succeeded:
		var carry := maxf(_approach_speed * 0.96, 3.0) if was_vault else 1.5
		if not _escape_run and not Input.is_action_pressed("forward"):
			carry = minf(carry, 1.5)
		elif not was_vault and sprint_enabled():
			carry = maxf(2.5,_approach_speed*.84) if _escape_run else clampf(_approach_speed * 0.50, 2.5, 4.5)
		velocity = -_wall_normal * carry
		if _escape_run and was_vault: velocity += _escape_drift/_recovery_length
		velocity.y = -0.28
	else:
		velocity = _wall_normal * 0.85
		velocity.y = -1.0

func _action_phase() -> float:
	match state:
		"charge":
			return _charge / CHARGE_TIME
		"dive":
			return minf(_dive_time / 0.27, 1.0)
		"vault", "climb":
			return clampf(_recovery_time / _recovery_length, 0.0, 1.0)
		"roll":
			return 1.0 - _roll_left / ROLL_TIME
		"slide":
			return 1.0 - _slide_left / SLIDE_TIME
		"wallrun":
			return _wall_elapsed / (TRANSFER_DURATION if _second_wall else WALL_TIME)
		"wallkick":
			return 1.0 - _kick_left / KICK_TIME
	return 0.0

## Forecast ground contact along the actual ballistic arc. Only a walkable
## top can prepare a foot plant: empty space and vertical faces leave the
## runner in a free-fall silhouette. This never changes physical velocity.
func _forecast_landing(dt: float) -> void:
	var target := 0.0
	_landing_eta = INF
	if (state == "fall" or state == "dive") and velocity.y < -1.6:
		var horizon := APPROACH_SECONDS
		var gravity := DIVE_GRAVITY if state == "dive" else _fall_gravity()
		var ahead := global_position + velocity * horizon - Vector3.UP * (gravity * horizon * horizon * 0.5)
		var hit := _ray(global_position + Vector3.UP * 0.04, ahead)
		if not hit.is_empty() and hit.normal.y > 0.74:
			var dy := maxf(0.0, global_position.y - float(hit.position.y))
			var down := -velocity.y
			_landing_eta = (sqrt(down * down + 2.0 * gravity * dy) - down) / gravity
			target = 1.0 - smoothstep(0.015, horizon, _landing_eta)
	_anticipate = lerpf(_anticipate, target, 1.0 - exp(-32.0 * dt))

func _animate(dt: float, strafe: float) -> void:
	if glide.enabled:
		glide.update_pose(self,dt,_reduced_motion)
		if not first_person:
			boom.spring_length = 3.5 + (0. if _reduced_motion else .85*glide.weight)
	_forecast_landing(dt)
	var speed := get_speed()
	var face := Vector3(velocity.x, 0.0, velocity.z)
	if state in ["hang", "climb", "vault"]:
		face = -_wall_normal
	elif state == "roll" or state == "slide":
		face = _carry_dir
	elif state == "wallrun":
		face = _wall_axis
	elif state == "charge":
		face = _charge_dir
	elif glide.enabled and glide.hovering:
		face = _forward()
	elif first_person and face.length() < 0.15:
		face = _forward()
	var turn := 0.0
	if _back_grip:
		_visual_yaw = yaw
	elif face.length_squared() > 0.015:
		var desired := atan2(-face.x, -face.z)
		turn = -clampf(angle_difference(_visual_yaw, desired) * 1.45, -1.0, 1.0)
		_visual_yaw = lerp_angle(_visual_yaw, desired, 1.0 - exp(-15.0 * dt))
	_turn_lean = lerpf(_turn_lean, turn, 1.0 - exp(-9.0 * dt))
	avatar_pivot.rotation.y = _visual_yaw
	if visual != null and visual.has_method("set_pose"):
		var traversing := state in ["hang", "climb", "vault"]
		if traversing and visual.has_method("set_grip_target"):
			visual.call("set_grip_target", _lip)
		if visual.has_method("set_motion_hint"):
			var motion := _traversal_velocity if traversing else velocity
			var gaze := Vector2(angle_difference(_visual_yaw,yaw),pitch+.12)
			visual.call("set_motion_hint", avatar_pivot.global_basis.transposed() * motion, _wall_side, _turn_lean, gaze)
		if visual.has_method("set_contact_hint"):
			var support := get_floor_normal() if is_on_floor() else Vector3.UP
			var drift := get_platform_velocity() if is_on_floor() else Vector3.ZERO
			visual.call("set_contact_hint", _anticipate, support, drift, _back_elapsed / BACK_GRIP_DURATION if _back_grip else -1.0)
		if visual.has_method("set_traversal_phase"):
			visual.call("set_traversal_phase", _action_phase())
		visual.call("set_pose", state, speed, velocity, dt)
	_camera_motion(dt, speed, strafe)
	if _sampled:
		_protect_eye()

func _reset_follow() -> void:
	_prior_reach = 3.5
	_prior_ceiling = INF
	_follow_roof = INF
	_follow_clamp = INF
	_follow_span = 0.
	_flank_limit = INF
	_wing_shoulder = 0.

## A valid body pass can be too low for the raised boom. Sample the real
## approach (including vertical speed) before the lens reaches the beam.
## Remember its underside through the length of the trailing camera, then
## recover independently from the motor, without rotating a mouse view.
func _follow_clearance(dt: float, speed: float) -> void:
	_follow_span = maxf(0., _follow_span - maxf(2.,speed)*dt)
	if _follow_span <= 0.: _follow_roof = INF
	var at := global_position
	var rise := maxf(0.,-sin(pitch)-.14) * boom.spring_length
	if _low or glide.active:
		for lead in [0.,.11,.22,-.08]:
			# V can return to chase just after the body clears the lip.
			# Reacquire it from space, never from an old camera sample.
			if lead<0. and (not _low or _follow_roof<at.y+1.30): break
			var origin := at + Vector3.UP*.42 + velocity*float(lead)
			var hit := _ray(origin,origin+Vector3.UP*2.52)
			if hit.is_empty() or hit.normal.y>-.55:continue
			var room := float(hit.position.y) - at.y
			if room<(.76 if _low or _wing_slide>0. else 1.34):continue
			var cap := float(hit.position.y)-.23
			_follow_span = boom.spring_length+.35+minf(0.,speed*float(lead))
			_follow_roof = minf(_follow_roof,cap)
			# The roof directly above may be higher than the next lintel.
			if lead<=0.: _follow_clamp=minf(_follow_clamp,cap)
	if _follow_span>0.:
		var top := minf(_follow_clamp,at.y+2.04+.34*glide.weight+rise)
		# The first predictive duck can start before the lens approaches
		# the beam. Start from what the user actually saw, not the
		# nominal un-tilted tower height. An overhead hit above and
		# the final camera sphere still bypass predictive easing.
		if _follow_clamp==INF and _low and glide.weight>0. and not _reduced_motion:
			var eye := camera.get_camera_transform().origin
			if eye.y>top and _sweep_length(aim.global_position,eye-aim.global_position)>.999:
				top = eye.y
		_follow_clamp = move_toward(top,_follow_roof,dt*(8.6+rise*5.5))
	elif _follow_clamp<INF:
		_follow_clamp += (5.5+rise*3.5+maxf(0.,velocity.y))*dt
		if _follow_clamp>at.y+2.50+rise: _follow_clamp=INF
	# Side-on running: pre-contract for a post instead of alternating
	# full and minimum zoom between posts. The final sweep is mandatory.
	_flank_limit = minf(4.35,_flank_limit+dt*4.)
	if is_on_floor() and speed>3.8 and (absf(velocity.dot(aim.global_basis.x))>3.8 or pitch<-.28):
		var height := clampf(_follow_roof-at.y,.71,1.55)
		var side := boom.global_basis.z * boom.spring_length
		side.y = minf(side.y,_follow_roof-at.y-height)
		for ahead in [.10,.20]:
			var origin := at + Vector3.UP*height + velocity*float(ahead)
			var ratio := _sweep_length(origin,side)
			if ratio<1.: _flank_limit = minf(_flank_limit,boom.spring_length*ratio)

func _camera_motion(dt: float, speed: float, strafe: float) -> void:
	# Separate head motion from world movement. Exponential settling remains
	# stable at different frame rates, and first person never somersaults.
	var grounded_motion := not _reduced_motion and is_on_floor() and state in ["walk", "run", "sprint"]
	if grounded_motion:
		# Share the pose clock in both camera modes. The eye reaches its
		# low point just after stance loading, with no independent drift.
		if visual != null and "gait_angle" in visual:
			_foot_phase = visual.get("gait_angle")
		else:
			_foot_phase = fposmod(_foot_phase + dt * (5.5 + speed * 1.02), TAU)
	_bob_weight = lerpf(_bob_weight, minf(speed, 10.0) if grounded_motion else 0.0, 1.0 - exp(-13.0 * dt))
	var eye := 1.59 if first_person else 1.57
	if glide.enabled and not first_person and not _reduced_motion: eye += glide.shoulder_lift()*glide.weight
	if state == "slide" or state == "roll":
		eye = 0.73 if first_person else 1.12
	elif _low:
		eye = 0.81 if first_person else 1.22
	elif state == "hang":
		eye = 1.40
	elif not _reduced_motion and state == "charge":
		eye -= 0.29 * smoothstep(0.0, 1.0, _action_phase())
	elif not _reduced_motion and state == "dive":
		eye -= 0.21 * _action_phase() + 0.12 * _anticipate
	elif not _reduced_motion and state in ["vault", "climb"]:
		eye -= 0.29 * sin(_action_phase() * PI)
	if first_person and glide.enabled and _wing_slide>0. and speed>5.:
		# The low key is already held. Lower the eye a little over the
		# confirmed walkable patch, ahead of the full slide on contact.
		# This never shrinks the capsule and does not tilt the view.
		if (glide.active and _landing_eta<.105) or (is_on_floor() and glide.touch_window>0.):
			eye = minf(eye, WING_TUCK_EYE)
	if _escape_run and _escape_cover>0.:
		_escape_cover = maxf(0.,_escape_cover-maxf(3.,-velocity.z)*dt)
	if _low and speed > 1.0:
		# Ease down before reaching a beam, leaving enough clearance even if
		# a quick slide begins just a few frames before the opening.
		var ahead := global_position + Vector3(velocity.x, 0, velocity.z).limit_length(9.0) * 0.12
		var lintel := _ray(ahead + Vector3.UP * 0.43, ahead + Vector3.UP * 1.80)
		if not lintel.is_empty():
			eye = minf(eye, maxf(0.64, float(lintel.position.y) - global_position.y - 0.25))
			if _escape_run and not first_person:
				_escape_cover = 5.15
	# Critically damped compression: first tick does not move the image abruptly.
	var spring := _impact_velocity + 14.0 * _impact
	_impact = (_impact + spring * dt) * exp(-14.0 * dt)
	_impact_velocity = (_impact_velocity - spring * 14.0 * dt) * exp(-14.0 * dt)
	var offset := 0.14 if first_person else 0.22
	if _reduced_motion:
		offset = 0.07
	else:
		offset -= 0.058 * _anticipate
	_eye_lag = clampf((_eye_lag + _last_height - global_position.y) * exp(-17.0 * dt), -offset, offset)
	_last_height = global_position.y
	if first_person and glide.enabled:
		# Spend half of the normal descent lag as the wings open. Otherwise
		# a fast approach can put the lens above the top of the capsule.
		_eye_lag = minf(_eye_lag, lerpf(.14, .07, glide.weight))
	var eased := lerpf(_eye_height, eye, 1.0 - exp(-14.0 * dt))
	# Limit the first step out of a tuck, never the protective drop
	# under a near beam. The floor and cursor stay fully player-driven.
	if first_person and glide.enabled and is_on_floor() and not _low:
		eased = minf(eased,_eye_height+6.6*dt)
	_eye_height = eased
	var bob := -cos(_foot_phase * 2.0 - 0.22) * _bob_weight * (0.00155 if first_person else 0.00090)
	var pivot := _eye_height + bob - _impact + _eye_lag
	# When the capsule slides under a roof before the eye has eased down, never
	# let the camera inspect the inside of that roof.
	if first_person and glide.enabled and ((_low and pivot>.76) or pivot>1.62):
		# A centre ray alone only sees a beam once the eye is directly
		# beneath it. Sweep the camera sphere up from within the crouched
		# body (or on a high approach): the near plane arrives sooner.
		var room := pivot-.52
		var safe_lift := _sweep_length(global_position+Vector3.UP*.52, Vector3.UP*room)
		if safe_lift<1.0:
			pivot = .52+room*safe_lift
			if _low: _eye_height = minf(_eye_height,pivot)
	elif _low or pivot > 1.62:
		var ceiling := _ray(global_position + Vector3.UP * 0.43, global_position + Vector3.UP * (pivot + 0.18))
		if not ceiling.is_empty():
			pivot = minf(pivot, float(ceiling.position.y) - global_position.y - 0.18)
	if glide.enabled and not first_person:
		_follow_clearance(dt, speed)
		if _follow_clamp<INF:
			var limit := maxf(.83,_follow_clamp-global_position.y)
			pivot = minf(pivot,limit)
			_eye_height = minf(_eye_height,limit)
	if _escape_run and not first_person:
		# Ease the chase lens under a beam, do not collapse the 3.5 m arm
		# into the hood. Hold clearance by travelled distance, then lift.
		var tuck := _low or _escape_cover>0.
		_escape_tuck = move_toward(_escape_tuck,1. if tuck else 0.,dt*(13. if tuck else 7.))
		if _low and _escape_cover>0. and pivot<1.03: _escape_tuck = 1.
		if _escape_tuck>0.:
			var limit := lerpf(1.57,.91,_escape_tuck)
			_eye_height = minf(_eye_height,limit)
			pivot = minf(pivot,limit)
	aim.position.y = pivot

	var pace := maxf(speed, _approach_speed * 0.92) if state == "vault" else speed
	var target_fov := _first_fov if first_person else 72.0
	if _reduced_motion:
		_fix_fov(target_fov)
		camera.rotation.z = 0.0
		aim.rotation.y = yaw
		boom.rotation.x = pitch
		_last_yaw = yaw
		return
	target_fov += clampf((pace - 4.2) * 1.56, 0.0, 8.0)
	if glide.enabled: target_fov += 1.6*glide.weight
	if _escape_run: target_fov += 4.9*smoothstep(9.4,24.,_escape_pace)
	if state == "wallrun" or state == "wallkick":
		target_fov += 2.5
	elif state == "charge":
		target_fov -= 3.6 * _action_phase()
	elif state == "dive":
		target_fov += 2.0 * (1.0 - _anticipate)
	_lens_fov = lerpf(_lens_fov, target_fov, 1.0 - exp(-5.4 * dt))
	if not _sampled:
		camera.fov = _lens_fov
	var turn := clampf(angle_difference(_last_yaw, yaw) / dt * 0.009, -0.035, 0.035)
	_last_yaw = yaw
	_turn_inertia = lerpf(_turn_inertia, turn, 1.0 - exp(-7.5 * dt))
	var tilt := -strafe * 0.022 + _turn_inertia if speed > 2.5 else 0.0
	if glide.enabled: tilt -= glide.bank * glide.weight * (.006 if first_person else .026)
	if state == "slide":
		tilt += 0.085
	elif state == "roll":
		tilt += 0.11 * sin(_action_phase() * TAU)
	elif state == "wallrun":
		tilt -= _wall_side * (0.14 if first_person else 0.10)
	elif state == "wallkick":
		tilt += _wall_side * 0.06 * sin(_action_phase() * PI)
	elif state == "vault":
		tilt += 0.065 * sin(_action_phase() * PI)
	_lean = lerpf(_lean, tilt, 1.0 - exp(-9.0 * dt))
	if not _sampled:
		camera.rotation.z = _lean
	aim.rotation.y = yaw
	boom.rotation.x = pitch

func _fix_fov(value: float) -> void:
	_lens_fov = value
	_prior_fov = value
	camera.fov = value

func _sweep_length(origin: Vector3, motion: Vector3) -> float:
	# This project uses Godot's single-threaded 3D physics space. A single
	# reused query handles radial clearance AND pivot interpolation. A render
	# sample never writes to the world or reads a stale arm length.
	if motion.length_squared() < 0.0000001:
		return 1.0
	_eye_test.transform = Transform3D(Basis.IDENTITY, origin)
	_eye_test.motion = motion
	var space := get_world_3d().direct_space_state
	if space == null:
		return 0.0
	var hit := space.cast_motion(_eye_test)
	if hit.size() < 1 or hit[0] >= 1.0: return 1.0
	return maxf(0.0, hit[0] - 0.02 / motion.length())

func _stage_camera() -> void:
	_reset_samples()
	_interpolate = false
	_last_present_tick = -1
	var length := boom.spring_length
	if length > 0.0 and is_inside_tree():
		length *= _sweep_length(aim.global_position, boom.global_basis.z * length)
	_arm_distance = length
	_arm_stage_frame = Engine.get_physics_frames()
	camera.position = Vector3.BACK * length
	avatar_pivot.visible = not first_person and length > 0.66

func _cache_garments() -> void:
	_skins.clear()
	_joints.clear()
	if visual != null:
		var rig: Node3D = camera if first_person else visual
		var leaf := "ViewGarment" if first_person else "Garment"
		for item in rig.find_children(leaf, "MeshInstance3D", true, false):
			# Only the fitted, identity-local leaves are presentation proxies.
			if item.transform.is_equal_approx(Transform3D.IDENTITY):
				_skins.append(item)
				_joints.append(item.get_parent())
	_previous_pose.resize(_skins.size())

func _reset_samples() -> void:
	_sampled = false
	_eye_shift = Vector3.ZERO
	if _script_turn != 0.0 and aim != null:
		aim.rotation.y = yaw
	_script_turn = 0.0
	if _sample_written:
		for skin in _skins:
			skin.transform = Transform3D.IDENTITY
		if camera != null:
			camera.position = Vector3.BACK * _arm_distance
			camera.fov = _lens_fov
			camera.rotation.z = _lean
		_sample_written = false

func _sample_pose() -> void:
	_script_turn = 0.0
	if not _interpolate or not camera.current or is_physics_interpolated_and_enabled():
		if _sampled: _reset_samples()
		return
	# Previous joint transforms are authoritative: rendered leaves from the
	# last subframe never become inputs to the next IK or motor solution.
	_sampled = true
	_old_eye = aim.global_position
	_prior_fov = _lens_fov
	_prior_bank = _lean
	_prior_reach = boom.spring_length
	_prior_ceiling = _follow_clamp
	var space := camera.global_transform.affine_inverse() if first_person else Transform3D.IDENTITY
	for i in _joints.size():
		_previous_pose[i] = space * _joints[i].global_transform

func _protect_eye() -> void:
	_eye_shift = _old_eye - aim.global_position
	if _eye_shift.length_squared() > 0.81:
		_reset_samples() # Never smear a warp or checkpoint across the screen.
		return
	# Validate the pivot return even if the boom is shortened. A separate
	# radial cast in _process guards the lens against walls during fast turns.
	_eye_shift *= _sweep_length(aim.global_position, _eye_shift)
	# The current joint already places each garment correctly. Compute a
	# joint-local residual ONCE per tick instead of doing two world transforms
	# plus a parent inverse for every visible joint at 144+ Hz.
	var frame := camera.global_transform if first_person else Transform3D.IDENTITY
	for i in _joints.size():
		_previous_pose[i] = _joints[i].global_transform.affine_inverse() * frame * _previous_pose[i]

func _present_subframe(dt: float) -> Vector3:
	var tick := Engine.get_physics_frames()
	if not _interpolate and _last_present_tick >= 0:
		_interpolate = tick - _last_present_tick != 1 or absf(dt * Engine.physics_ticks_per_second - 1.0) > 0.015
	_last_present_tick = tick
	if not _sampled: return Vector3.ZERO
	var t := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	# Keep mouse rotation live while the lens, bank, world position and outfit
	# share one interpolation phase. Never feed this pose back to the motor.
	if _script_turn != 0.0:
		# Reverse grip turns the camera with the hands. Smooth only that
		# scripted contribution; any intervening mouse input stays live.
		aim.rotation.y = yaw - _script_turn * (1.0 - t)
	camera.fov = lerpf(_prior_fov, _lens_fov, t)
	camera.rotation.z = lerpf(_prior_bank, _lean, t)
	for i in _skins.size():
		_skins[i].transform = _previous_pose[i].interpolate_with(Transform3D.IDENTITY, t)
	_sample_written = true
	return _eye_shift * (1.0 - t)

func _process(dt: float) -> void:
	if not camera.current or _arm_stage_frame == Engine.get_physics_frames():
		return
	var offset := _present_subframe(dt)
	var ceiling := _follow_clamp
	var length := boom.spring_length
	if glide.enabled and not first_person and not _reduced_motion:
		# Add only an optical correction. Neither mouse input nor locomotion
		# sees a modified pitch or yaw. Cast from this same, rendered pose.
		var phase := clampf(Engine.get_physics_interpolation_fraction(),0.,1.) if _sampled else 1.
		boom.rotation.x = pitch + glide.view_offset(pitch,phase)
		# Match the arm and its under-beam path to the rendered rider.
		# Ease only a free fold, before the cast: a wall always wins.
		if length<_arm_distance:
			length = lerpf(_prior_reach,length,phase)
			if ceiling==INF:
				var tail := (_arm_distance-length)*exp(-dt*18.)
				if tail>.00025: length+=tail
		if not glide.active and glide.weight>0. and ceiling<_prior_ceiling and _prior_ceiling<INF:
			ceiling = lerpf(_prior_ceiling,ceiling,phase)
	var axis := boom.global_basis
	if first_person:
		camera.position = axis.transposed() * offset
		return
	var motion := axis.z*length
	if glide.enabled and not _reduced_motion:
		_wing_shoulder = lerpf(_wing_shoulder,.61*glide.weight,1.-exp(-dt*11.))
		if _wing_shoulder<.0005: _wing_shoulder=0.
		motion += axis.x*_wing_shoulder
	else: _wing_shoulder = 0.
	if _escape_run and _escape_tuck>0.:
		motion.y -= clampf(motion.y-.03,0.,1.5)*_escape_tuck
	if ceiling<INF:
		var limited := minf(motion.y, maxf(-.85,ceiling-aim.global_position.y-offset.y))
		var manual := smoothstep(.45,.68,-pitch)
		motion.y = lerpf(limited, motion.y, manual)
	var safe := length * _sweep_length(aim.global_position + offset, motion)
	# Contract immediately on obstruction. Dampen only the outward stroke.
	if glide.enabled:
		safe = minf(safe,maxf(_flank_limit,_arm_distance-dt*(26. if _low else 17.)))
		# Respect a deliberate overhead look; shorten along the requested
		# angle rather than flattening the arm and losing the runner.
		if pitch<-.45 and _follow_span>length+.04 and _follow_roof-global_position.y<2.6:
			var compact := lerpf(length,.18,smoothstep(.45,.56,-pitch))
			safe = minf(safe,maxf(compact,_arm_distance-dt*25.5))
		if _follow_span>1.90 and _follow_roof-global_position.y<1.34 and (_low or _arm_distance<2.):
			safe = minf(safe,maxf(1.52,_arm_distance-dt*10.))
	if safe < _arm_distance:
		_arm_distance = safe
	else:
		_arm_distance = lerpf(_arm_distance, safe, 1.0 - exp(-10.0 * dt))
		if safe - _arm_distance < 0.002:
			_arm_distance = safe
	if ((_escape_run and _escape_tuck>0.) or _wing_shoulder>.0 or _follow_clamp<INF) and length>.001:
		camera.position = axis.transposed()*(offset+motion*(_arm_distance/length))
	else:
		camera.position = Vector3.BACK * _arm_distance + axis.transposed() * offset
	# Hysteresis avoids showing the inside of the hood at tight corners.
	avatar_pivot.visible = _arm_distance > (0.56 if avatar_pivot.visible else 0.80)

func set_first_person(enabled: bool) -> void:
	first_person = enabled
	if enabled and glide.enabled:
		# A mid-flight V switch must not inherit the elevated chase pivot.
		var upper := WING_TUCK_EYE if _wing_slide>0. else 1.59
		_eye_height = minf(_eye_height, .81 if _low else upper)
	_reset_follow()
	if avatar_pivot != null:
		avatar_pivot.visible = not enabled
	if boom != null:
		if glide.enabled:
			boom.rotation.x = pitch
			glide.reset_view()
		boom.spring_length = 0.0 if enabled else 3.5
	if camera != null:
		if _reduced_motion:
			_fix_fov(_first_fov if first_person else 72.0)
		_stage_camera()
	if camera != null and visual != null and visual.has_method("set_first_person"):
		visual.call("set_first_person", enabled, camera)
		_cache_garments()

func is_first_person() -> bool:
	return first_person

func get_speed() -> float:
	var motion := _traversal_velocity if state in ["hang", "climb", "vault"] else velocity
	return Vector2(motion.x, motion.z).length()

func get_state_label() -> String:
	if glide.active: return glide.caption()
	if state == "idle" and _toggle_sprint and _sprint_latched:
		return "疾跑待命"
	if state == "hang" and absf(_shimmy_speed) > 0.1:
		return "横移"
	if _second_wall:
		if state == "wallrun": return "换墙跑"
		if state == "wallkick": return "换墙跳"
	return LABELS.get(state, state)

func get_hint() -> String:
	if _back_grip:
		return "反身挂边"
	if state == "charge":
		return "蓄力 %d%%    松开 %s  远跳    %s  取消" % [roundi(_action_phase() * 100.0), Keys.caption("precision"), Keys.caption("crouch")]
	if _drop_hint and _low and state == "crouch":
		return "按 %s  反身挂边" % Keys.caption("grab")
	if state == "vault" and _action_phase() > 0.50 and _approach_speed > 5.4:
		return "%s  借力接跳    按住 %s  落台滑铲" % [Keys.caption("jump"), Keys.caption("crouch")]
	if state in ["vault", "climb"] and _action_phase() > 0.50:
		return "再按%s  借力接跳" % Keys.caption("jump")
	if state == "hang":
		if Input.is_action_pressed("back"):
			return "%s  蹬檐后跳     %s / %s  偏转" % [Keys.caption("jump"),Keys.caption("left"),Keys.caption("right")]
		return "%s/%s横移  %s攀上  %s+%s后跳  %s松手" % [Keys.caption("left"), Keys.caption("right"), Keys.caption("jump"), Keys.caption("back"), Keys.caption("jump"), Keys.caption("crouch")]
	if state == "wallrun":
		return "%s  %s    %s  松开" % [Keys.caption("jump"), "换墙跳" if _second_wall else "蹬墙跳", Keys.caption("crouch")]
	if _transfer_left > 0.0 and _transfer_hint:
		var side := "right" if _forward().cross(Vector3.UP).dot(_wall_normal) > 0.0 else "left"
		return "按住 %s + %s  换墙跑" % [Keys.caption("forward"),Keys.caption(side)]
	if state == "roll" and _action_phase() >= 0.36:
		if _action_phase() > 0.60 and get_speed() > 5.0:
			return "%s  接跳    %s  接撑跃    按住 %s  接滑铲" % [Keys.caption("jump"), Keys.caption("grab"), Keys.caption("crouch")]
		return "%s  滚身接跳" % Keys.caption("jump")
	if state == "slide":
		return "出梁  %s  接跳    %s  接撑跃" % [Keys.caption("jump"), Keys.caption("grab")]
	if state in ["vault", "climb", "roll", "wallkick"]:
		return ""
	if not _candidate.is_empty():
		if is_on_floor() and float(_candidate.top.y) - global_position.y <= 1.16:
			return "%s / %s  撑跃" % [Keys.caption("jump"), Keys.caption("grab")]
		return "按住 %s  抓攀" % Keys.caption("grab")
	if _wall_nearby and state in ["run", "sprint"]:
		if _toggle_sprint: return "贴墙冲刺 + %s  蹬墙跑" % Keys.caption("jump")
		return "%s + %s  贴墙起跳" % [Keys.caption("sprint"), Keys.caption("forward")]
	if state == "fall" and velocity.y < -4.0:
		return "落地前轻按 %s  翻滚" % Keys.caption("crouch")
	if state == "jump" and _air_time > DIVE_EARLIEST:
		return "%s  俯冲翻滚" % Keys.caption("dive")
	return ""

func respawn(at: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	_takeoff_belt = RID()
	if glide.enabled:
		glide.reset()
		_reset_follow()
		if is_instance_valid(boom): boom.spring_length = 0. if first_person else 3.5
	global_position = at
	_escape_run = false
	_escape_pace = SPRINT_SPEED
	_escape_air_rate = 1.
	_escape_hook = false
	_clear_requests()
	_air_step_used = false
	_exited_ledge = false
	_last_slide = 0.0
	_carry_window = 0.0
	_dive_time = 0.0
	_gear_kind = ""
	_gear_left = 0.0
	_back_grip = false
	_back_elapsed = 0.0
	_drop_hint = false
	_grip_probe_delay = 0.0
	_anticipate = 0.0
	_landing_eta = INF
	_sprint_latched = false
	velocity = Vector3.ZERO
	yaw = atan2(-facing.x, -facing.z) if Vector2(facing.x, facing.z).length_squared() > 0.0001 else 0.0
	pitch = -0.12
	_visual_yaw = yaw
	_slide_left = 0.0
	_roll_left = 0.0
	_grace = 0.0
	_regrab = 0.15
	_air_time = 0.0
	_impact = 0.0
	_impact_velocity = 0.0
	_eye_lag = 0.0
	_last_height = at.y
	_eye_height = 1.59 if first_person else 1.57
	_last_yaw = yaw
	_turn_inertia = 0.0
	_turn_lean = 0.0
	_lean = 0.0
	_bob_weight = 0.0
	_foot_phase = 0.0
	_probe_delay = 0.0
	_traversal_velocity = Vector3.ZERO
	_shimmy_speed = 0.0
	_shimmy_sign = 0.0
	_release_grip = false
	_wall_used = false
	_wall_nearby = false
	_clear_wall_run()
	_grounded_once = false
	_candidate = {}
	state = "idle"
	_carry_dir = Vector3.FORWARD
	if collider != null:
		_low = false
		capsule.height = FULL_HEIGHT
		collider.position.y = FULL_HEIGHT * 0.5
		aim.position.y = _eye_height
		aim.rotation.y = yaw
		boom.rotation.x = pitch
		camera.rotation.z = 0.0
		_fix_fov(_first_fov if first_person else 72.0)
		avatar_pivot.rotation.y = yaw
		_stage_camera()
		if visual != null and visual.has_method("reset_motion"):
			visual.call("reset_motion")
		reset_physics_interpolation()
