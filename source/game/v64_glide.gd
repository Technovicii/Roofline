extends RefCounted
## 昼燕 R-03 · 鼠标只定向，不直接改写飞行速度。下降时开翼，
## 顺风换距、侧倾换向、减速换精度；所有位移由玩家原有的胶囊检测。
## This module owns no input map, scene, save slot or position writer.
const Touchdown := preload("res://game/v64_touchdown.gd")
const RIG := "res://game/v6_wings.gd"
const LIFT_GROUP := &"v64_lift"
const CRUISE := 11.20
const SINK := 2.65
const BANK_LIMIT := 2.56
const DEPLOY_DELAY := .095
const BRAKE_SPEED := 3.55
const TURN_HOLD := .10
const REOPEN := .11
var enabled := false
var active := false
var lifting := false
var braking := false
var hovering := false
var bank := 0.0
var weight := 0.0
var distance := 0.0
# Distance tracks the flown path. The kite maker instead needs the
# horizontal chord from first deployment to first foot contact. A brief
# fold continues the same attempt; walking or riding a lift after
# touchdown must never lengthen the line.
var span := 0.0
var measuring: bool:
	get: return _airborne or _confirm_in>0.
var best := 0.0
var landed_best := 0.0
var last_landing := {}
var _launch := Vector3.ZERO
var _touchdown := Vector3.ZERO
var _confirm_in := 0.
var _landings := 0
var flights := 0
var wind_rides := 0
var wing: Node3D
var _heading := Vector3.FORWARD
var _airborne := false
var _inflow := false
var _pending_jump := 0.
var _reopen := 0.
var _settle_window := 0.
var _flow_lock := 0.
var _flare_lock := 0.
var _trim_hold := 0.
var _steady_at_top := 0.
var _crown_rang := false
var touch_window := 0.
var clean := false
var shadow: Touchdown
var _target_speed := CRUISE
var _target_sink := -SINK
var _framing := 0.
var _prior_framing := 0.
var _rising := 0.
var _lintel := 0.
var _view_rate := 0.
var _dip := 0.
var _feather_probe := PhysicsRayQueryParameters3D.new()
var _cloth: PhysicsShapeQueryParameters3D
var _horizon: PhysicsShapeQueryParameters3D
var _preview_side := 0
var _preview := Vector2.ONE
var _available := Vector2.ONE

func configure(p: CharacterBody3D, allow: bool) -> void:
	reset()
	enabled = allow
	clean = false
	best = 0.0
	landed_best = 0.0
	last_landing = {}
	_landings = 0
	flights = 0
	wind_rides = 0
	if not allow:
		_cloth = null
		_horizon = null
		if is_instance_valid(shadow): shadow.free()
		shadow = null
		if is_instance_valid(wing): wing.free()
		wing = null
		return
	if not is_instance_valid(shadow):
		shadow = Touchdown.new()
		p.add_child(shadow)
	shadow.reserved.clear()
	_feather_probe.collision_mask = 1
	_feather_probe.collide_with_areas = false
	_feather_probe.exclude = [p.get_rid()]
	if _cloth==null:
		_cloth = _strip(Vector3(.055,.98,1.32),p.get_rid())
		_horizon = _strip(Vector3(.08,1.23,1.54),p.get_rid())
	if not is_instance_valid(wing) and ResourceLoader.exists(RIG):
		var actor: Node3D = p.get("visual")
		if actor != null and is_instance_valid(actor.get("spine")):
			wing = load(RIG).new()
			actor.get("spine").add_child(wing)

func clear_landing_ring_area(centres: Array) -> void:
	if not is_instance_valid(shadow): return
	shadow.reserved.clear()
	for at in centres:
		if at is Vector3: shadow.reserved.append(at)

func reset_view() -> void:
	_framing = 0.
	_prior_framing = 0.
	_rising = 0.
	_lintel = 0.
	_view_rate = 0.
	_dip = 0.

func shoulder_lift() -> float:
	# Keep the same base pivot as running; withdraw part of the extra
	# flight height so a partially interpolated eye still clears the lip.
	return .34-_dip

func _check_lintel(p: CharacterBody3D, dt: float) -> void:
	# The motor can fit under an eave that the elevated optical arm cannot.
	# Sample above the shoulder and farther along the *real* trajectory,
	# including descent. The release time lets the lens pass the rear lip.
	_lintel = maxf(0.,_lintel-dt)
	if not active or _lintel>1.28:return
	var origin := p.global_position
	var state := p.get_world_3d().direct_space_state
	var pivot: Node3D = p.get("aim")
	for offset in [Vector3.ZERO,pivot.global_basis.x*.61]:
		for lead in [0.,.12,.245,.37,.495]:
			var from: Vector3 = origin + Vector3.UP*.74 + p.velocity*float(lead) + offset
			_feather_probe.from = from
			_feather_probe.to = from + Vector3.UP*3.05
			var hit := state.intersect_ray(_feather_probe)
			if not hit.is_empty() and hit.normal.y<-.3:
				_lintel = 1.48
				return

func view_offset(pitch: float, phase: float) -> float:
	# Fade toward the natural lens at a deliberate high or low mouse angle.
	# The derivative stays below 0.5; this never locks the user's orientation.
	var manual := smoothstep(.055,.71,absf(pitch+.12))
	return -lerpf(_prior_framing,_framing,clampf(phase,0.,1.))*(1.-manual)

func clear_requests() -> void:
	_pending_jump = 0.
	_reopen = 0.
	_trim_hold = 0.

func reset() -> void:
	_clear_fold()
	reset_view()
	if is_instance_valid(shadow): shadow.clear()
	if is_instance_valid(wing): wing.call("stow")
	active = false
	lifting = false
	braking = false
	clear_requests()
	hovering = false
	weight = 0.0
	bank = 0.0
	distance = 0.0
	span = 0.0
	_confirm_in = 0.
	_airborne = false
	_inflow = false
	_settle_window = 0.
	_flow_lock = 0.
	_flare_lock = 0.
	_steady_at_top = 0.
	_crown_rang = false
	touch_window = 0.

func finish(landed := false) -> void:
	if active: _clear_fold()
	if active and is_instance_valid(shadow): shadow.clear()
	if active and is_instance_valid(wing): wing.call("set_deployed",false)
	active = false
	lifting = false
	braking = false
	_trim_hold = 0.
	hovering = false
	_inflow = false
	_steady_at_top = 0.
	if landed:
		_crown_rang = false
		_airborne = false
		clear_requests()
		_settle_window = 0.

func update_pose(p: CharacterBody3D, dt: float, quiet: bool) -> void:
	if active and is_instance_valid(shadow):
		var steady := not clean and not hovering and not lifting and absf(bank)<.12
		shadow.refresh(p,dt,_heading,_target_speed,_target_sink,braking,steady)
	touch_window = maxf(0.,touch_window-dt)
	_pending_jump = maxf(0.,_pending_jump-dt)
	_reopen = maxf(0.,_reopen-dt)
	_settle_window = maxf(0.,_settle_window-dt)
	_flow_lock = maxf(0.,_flow_lock-dt)
	_flare_lock = maxf(0.,_flare_lock-dt)
	weight = move_toward(weight,1. if active else 0.,dt*(4.2 if active else 5.6))
	if not active: bank = move_toward(bank,0.,dt*5.6)
	if quiet or p.get("first_person"):
		reset_view()
	else:
		# In level crossings the goal is near the horizon. In a steady
		# descent keep the wing below the near edge of the landing roof.
		# No destination, route or marker data enters this calculation.
		_prior_framing = _framing
		_check_lintel(p,dt)
		# As the rear of the arm clears, recover the height independently
		# of the tilt. A flared approach spends longer under the same roof.
		var coast := smoothstep(4.,10.5,Vector2(p.velocity.x,p.velocity.z).length())
		var tail := .115 + .61*coast
		_dip = lerpf(_dip,.20*smoothstep(tail,tail+.23,_lintel),1.-exp(-dt*11.))
		# Hold the horizon after breaking through an updraft; a quick
		# re-entry must not bob the camera twice at the edge of the current.
		_rising = 1. if lifting or hovering else maxf(0.,_rising-dt*.47)
		var down := smoothstep(.95,2.65,-p.velocity.y)*(1.-smoothstep(.0,.45,_rising))
		var ready := 1.-smoothstep(0.,.42,_lintel)
		if _lintel>0. and _lintel<.46 and active and p.velocity.y<-.5:
			# Avoid an extra nod toward the roof in the final second of a
			# short flight. Hidden HUD markers never influence this probe.
			_feather_probe.from = p.global_position+Vector3.UP*.035
			_feather_probe.to = p.global_position+p.velocity*1.13-Vector3.UP*.10
			var floor_hit := p.get_world_3d().direct_space_state.intersect_ray(_feather_probe)
			if not floor_hit.is_empty() and floor_hit.normal.y>.75:
				_lintel = .47
				ready = 0.
		var target := weight*(.105 + .073*down)*ready
		# Limit both speed and acceleration, including when a ledge grab
		# cancels the wing or a low ceiling enters one side of the view.
		var rate := clampf((target-_framing)*8.,-.61,.61)
		_view_rate = lerpf(_view_rate,rate,1.-exp(-dt*24.))
		_framing = clampf(_framing+dt*_view_rate,0.,.178)
		if _framing<.00005 and target==0.:
			_framing = 0.
			_view_rate = 0.
	if is_instance_valid(wing) and wing.has_method("set_airflow"):
		wing.call("set_airflow",bank,lifting,braking,quiet,hovering and _inflow)
		if active: wing.call("set_span",_cloth_clearance(p,dt))

# A wing is not a collider. These narrow vertical strips only decide
# how far the cloth may open. A pole or an awning can sit entirely
# between individual horizontal rays, particularly while braking.
func _strip(size: Vector3, pilot: RID) -> PhysicsShapeQueryParameters3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.collide_with_areas = false
	query.exclude = [pilot]
	return query

func _reach(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, motion: Vector3) -> float:
	query.motion = motion
	var sweep := space.cast_motion(query)
	if sweep.is_empty() or sweep[0]>=.999: return 1.
	return clampf((1.96*sweep[0]-.13)/1.86,.095,1.)

func _clear_fold() -> void:
	_preview_side = 0
	_preview = Vector2.ONE
	_available = Vector2.ONE

func _cloth_clearance(p: CharacterBody3D, dt: float) -> Vector2:
	if p.get("first_person"):
		_clear_fold()
		return Vector2.ONE
	var space := p.get_world_3d().direct_space_state
	var pilot: Node3D = p.get("avatar_pivot")
	var right := pilot.global_basis.x.normalized()
	var frame := Basis(right,Vector3.UP,right.cross(Vector3.UP))
	var center := p.global_position+frame.z*.39
	_cloth.transform = Transform3D(frame,center+Vector3.UP*1.33)
	_horizon.transform = Transform3D(frame,center+Vector3.UP*1.23+p.velocity*.06)
	# Look ahead on alternating sides for a short, progressive tuck.
	# A prediction can miss an obstacle if it starts inside the wall.
	# Always check BOTH present sides, even when the forecast is empty.
	_preview[_preview_side] = _reach(space,_horizon,right*(-1.96 if _preview_side==0 else 1.96))
	_preview_side = 1-_preview_side
	for i in 2:
		var now := _reach(space,_cloth,right*(-1.96 if i==0 else 1.96))
		_available[i] = minf(now,maxf(_preview[i],_available[i]-11.*dt))
	return _available

func caption() -> String:
	if hovering and _steady_at_top>=.08: return "悬停"
	if lifting or (hovering and _inflow): return "借风上升"
	if braking: return "收速"
	return "滑翔"

# Only the edge of a new press can reserve a late jump. This query never
# grants ground contact; the motor still checks a real foot plant and height.
func _near_footing(p: CharacterBody3D, foot: Vector3) -> bool:
	if p.velocity.y>=-2.:return false
	var probe := p.global_position + Vector3.UP*.08 + foot*minf(.08,.47/maxf(1.,-p.velocity.y))
	var floor_hit: Dictionary = p.call("_ray",probe,probe-Vector3.UP*.63)
	return not floor_hit.is_empty() and floor_hit.normal.y>.75

## Holding Space near touchdown leaves the normal buffered jump intact.
func engage(p: CharacterBody3D, allowed: bool, dt_air: float, foot: Vector3, steer: Vector2) -> bool:
	if not enabled: return false
	var held := Input.is_action_pressed("jump")
	if not allowed or p.is_on_wall() or p.is_on_ceiling(): _reopen = 0.
	elif active and _inflow and not held: _reopen = REOPEN
	if not allowed or not held:
		if not held: _pending_jump = 0.
		finish()
		return false
	if active:
		# A key-up + key-down pair can arrive in the same simulation tick.
		# Keep precisely the same landing behavior as a one-tick release.
		if Input.is_action_just_pressed("jump") and _near_footing(p,foot):
			_pending_jump = .123
			finish()
			return false
		return true
	if _pending_jump>.0 or dt_air < DEPLOY_DELAY:return false
	# Briefly packing in a live updraft must not impose the entire jump
	# ascent lockout again. No lift is stored: recheck the *current* air.
	var resume := _reopen>0. and _airborne and _air(p,-SINK)>0.
	_reopen = 0.
	if not resume and p.velocity.y > .001:return false
	var pole := false
	if foot.length_squared() < 1.0 and steer.is_zero_approx():
		if not resume and _air(p,-SINK)<.4:return false
		pole = true
	if p.is_on_wall() and foot.length_squared()<1.0 and steer.y<=0.:return false
	if _near_footing(p,foot):
		_pending_jump = .123
		return false
	if foot.length_squared()>.64:
		_heading = foot.normalized()
	else:
		_heading = p.call("_forward")
	active = true
	_inflow = resume
	hovering = pole
	if not _airborne:
		_launch = p.global_position
		_airborne = true
		distance = 0.0
		span = 0.0
		flights += 1
		p.emit_signal("action_performed","开翼")
	if is_instance_valid(wing): wing.call("set_deployed",true)
	return true

## Soft cylindrical vents. Never add overlapping updrafts.
func _air(p: CharacterBody3D, sink: float, still := false) -> float:
	var result := sink
	var pos := p.global_position
	for node in p.get_tree().get_nodes_in_group(LIFT_GROUP):
		if not node is Node3D or not node.is_inside_tree() or not node.is_visible_in_tree(): continue
		var local: Vector3 = pos - node.global_position
		var r := maxf(.35,float(node.get_meta("radius",5.0)))
		var h := maxf(1.,float(node.get_meta("height",12.0)))
		if local.y < -.08 or local.y > h:continue
		var d := local.x*local.x + local.z*local.z
		if d >= r*r:continue
		var gain := 1.0-smoothstep(.52,1.,d/(r*r))
		gain *= smoothstep(-.08,.38,local.y)
		var fade := minf(1.65,h*.42)
		var strength := clampf(float(node.get_meta("rise",5.5)),.5,12.)
		var target := lerpf(sink,strength,gain*(1.-smoothstep(h-fade,h,local.y)))
		if still and target>0.:
			# Inverse smoothstep finds the neutral height. Slow only when
			# holding a vertical ascent, not on transverse crossings.
			var neutral := clampf(-sink/((strength-sink)*gain),.0,1.)
			var rest := h-fade*(.5-sin(asin(1.-2.*neutral)/3.))
			var remaining := maxf(0.,rest-local.y)
			target = minf(target,minf(remaining*5.7,sqrt(25.*remaining)))
		result = maxf(result,target)
	return result

func steer_velocity(p: CharacterBody3D, dt: float, foot: Vector3, axis: Vector2, forward: Vector3) -> Vector3:
	var speed := foot.length()
	if hovering and (axis.y<-.1 or absf(axis.x)>.1):
		hovering = false
		_heading = forward
	var flare := not hovering and maxf(axis.y,Input.get_action_strength("back"))>.17
	if flare and not braking and _flare_lock<=0. and speed>6.:
		p.emit_signal("action_performed","展翼减速")
		_flare_lock = .66
	braking = flare
	var airspeed := CRUISE if axis.y<-.1 else 9.50
	if braking:airspeed = BRAKE_SPEED
	if hovering:airspeed = 0.
	# Back alone is a straight flare with free look. Opposed bindings
	# cancel in get_vector(), so check the forward action separately.
	# Require sustained overlap to ignore the handoff from run to brake.
	# Releasing either key restores the ordinary controls on this tick.
	var chord := braking and axis.is_zero_approx() and Input.is_action_pressed("forward")
	var follow := chord and _trim_hold >= TURN_HOLD-.0001
	_trim_hold = minf(TURN_HOLD,_trim_hold+dt) if chord else 0.
	var delta := 0.
	var rate := BANK_LIMIT*lerpf(1.23,1.,smoothstep(3.,CRUISE,speed))
	if follow or axis.y<-.1 or absf(axis.x)>.1:
		var offset := atan2(axis.x,maxf(.18,-axis.y))
		if braking:offset = axis.x*.86
		var goal := forward.rotated(Vector3.UP,-offset)
		delta = clampf(_heading.signed_angle_to(goal,Vector3.UP),-dt*rate,dt*rate)
		_heading = _heading.rotated(Vector3.UP,delta).normalized()
	bank = lerpf(bank,-delta/(dt*rate),1.-exp(-dt*9.))
	var magnitude := move_toward(speed,airspeed,(17.0 if braking else 6.50)*dt)
	var sink := -(SINK + absf(bank)*.70 + (1.0 if braking else 0.) + .33*(1.-smoothstep(4.,10.5,magnitude)))
	_target_speed = airspeed
	_target_sink = -(SINK + (1.0 if braking else 0.) + .33*(1.-smoothstep(4.,10.5,airspeed)))
	var vertical := _air(p,sink,hovering)
	if hovering:
		_target_sink = vertical
		_heading = forward
		if vertical< -1.5 and p.velocity.y < -.1:
			hovering = false
			finish()
			return Vector3.UP*p.velocity.y
	if vertical>.4 and not _inflow:
		_inflow = true
		if _flow_lock<=0.:
			wind_rides += 1
			p.emit_signal("action_performed","借风")
			_flow_lock = .85
	elif vertical<-.4:
		_inflow = false
	var rise := p.velocity.y
	var rate_y := 23.0
	if rise < -4. and vertical>rise:rate_y = 39.0
	elif rise > .0 and vertical<rise:rate_y = 20.5
	rise = move_toward(rise,vertical,dt*rate_y)
	lifting = rise > .10 and _inflow
	# Only an actual stationary equilibrium earns a chime. Crossing the
	# stream, hitting a ceiling, or fluttering in and out must stay silent.
	if hovering and _inflow and absf(vertical)<.10 and absf(rise)<.10 and not p.is_on_ceiling():
		_steady_at_top += dt
		if _steady_at_top>=.16 and _flow_lock<=0. and not _crown_rang:
			_crown_rang = true
			p.emit_signal("action_performed","风满")
	else:
		_steady_at_top = 0.
	return _heading*magnitude + Vector3.UP*rise

func after_move(p: CharacterBody3D, previous: Vector3) -> void:
	if _confirm_in>0.:
		if not p.is_on_floor() and p.velocity.y<3.:
			_confirm_in=0.
		else:
			_confirm_in -= p.get_physics_process_delta_time()
			if not p.is_on_floor() or _confirm_in<=.0001:
				_confirm_in = 0.
				_landings += 1
				landed_best = maxf(landed_best,distance)
				last_landing = {"count":_landings,"metres":distance,"span":span,"from":_launch,"to":_touchdown}
	if _airborne:
		var reach := p.global_position-_launch
		span = Vector2(reach.x,reach.z).length()
	if active:
		var flown := p.global_position-previous
		distance += Vector2(flown.x,flown.z).length()
		best = maxf(best,distance)
		if not p.is_on_wall() and not hovering: _settle_window = .145
		if p.is_on_wall():
			var along := Vector3(p.velocity.x,0.,p.velocity.z)
			if along.length_squared()>4.:_heading = along.normalized()
			else:finish()
	# Withdrawing the wing just before the sole lands should not erase a
	# skilled transition. Preserve existing speed only, never award impulse.
	if _settle_window>0. and (p.is_on_wall() or float(p.get("_dive_time"))>.0): _settle_window = 0.
	if p.is_on_floor():
		if _airborne and distance>.45 and p.get_floor_normal().y>.75:
			if _settle_window>0.:
				p.set("_carry_window",.19)
				touch_window = .19
			_touchdown = p.global_position
			_confirm_in = .1
		finish(true)
