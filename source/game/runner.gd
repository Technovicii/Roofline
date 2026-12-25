extends Node3D
## KITE / 07 · all-weather courier. Authored in metres, forward -Z, origin at feet.
## Tideglass edition. The 17 local parts come from the Blender GLB. Each pivot
## follows the live, contact-aware solver below; never a prerecorded action.

var pelvis: Node3D
var spine: Node3D
var head: Node3D
var bag: Node3D
var tail: Node3D
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var ankles: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var phase := 0.0
var gait_angle := 0.0
var clock := 0.0
var state_time := 0.0
var last_state := ""
var built := false
var smoothed_speed := 0.0
var grip_target := Vector3.ZERO
var has_grip_target := false
var _first_person := false
var _view_stale := true
var _look_target := Vector2.ZERO
var _view: Node3D
var _forearms: Array[Node3D] = []
var _gloves: Array[Node3D] = []
var _travel := Vector3.ZERO
var _wall := 0.0
var _turn := 0.0
var _lead := 0
var _hang_cycle := .25
var _last_vy := 0.0
var _absorb := 0.0
var _slide_release := 0.0
var _progress := -1.0
var _landing := 0.0
var _grip_turn := -1.0
var _support_normal := Vector3.UP
var _support_velocity := Vector3.ZERO
var _plant := [Vector3.ZERO, Vector3.ZERO]
var _sole_frame := [Basis.IDENTITY, Basis.IDENTITY]
var _reach_lift := 0.0
const GRIP_RATE := 1.58
const ARM := .282016
const FOREARM := .241
const SOLE_HEIGHT := .081
# The physical capsule sits a few mm above the runway at speed. Midsole load
# brings a running shoe down by 3 mm; climbing keeps the full heel-to-pad height.
const CONTACT_SOLE := .078
var _foot_down := [false, false]
var _previous_ph := [0.0, 0.0]
var _fine_motion := true
var _surface_hint := false
var _settle_turn := 0.0
var _push_off := 0.0
var _body_stale := false
var _entry_lead := 0
var _was_hinted := false
var _ribbon_angle := -.14
var _ribbon_rate := 0.0
var _pack_dip := 0.0
var _pack_rate := 0.0
var _pack_mount := Vector3(0,.34,.137)
var _inertia := 0.0
var _curl := Vector2.ZERO
var _rig_fabric: ShaderMaterial
var _wind := 0.
var _flight_requested := false
var _flight := 0.
var _pilot := Vector3.ZERO
var _pilot_input := Vector3.ZERO
var _pilot_space := Vector2.ONE
var _tether_anchor := Vector3.ZERO
var _tether_active := false
var _draw_line := 0.
var _flutter := 0.
var _arc := 0.
var _trail_roll := 0.
var _trail_rate := 0.
var _glance := 0.
var _held_progress := 0.
var _held_contact := false
var _held_grip := false
var _stow := 0.
const UPPER := 0.443
const LOWER := 0.412
const TAUT := 0.852
const TAU_F := TAU
const FLOOR_KEYS := ["idle","charge","walk","run","sprint","slide","roll","crouch","vault","climb","mantle"]
const GROUNDED_KEYS := ["walk","run","sprint","idle","crouch"]
const WALK_KEYS := ["walk","run","sprint"]
const HANG_KEYS := ["hang","ledge","ledge_grab"]
const AIR_KEYS := ["jump","fall","air","airborne"]

# One mesh per moving joint. Replays reuse the same geometry but may override
# materials independently with the time-trial ghost effect.
static var _wardrobe := {}
static var _textile: ShaderMaterial

const TIDEGLASS: PackedScene = preload("res://assets/beta3/runner/KITE07.glb")
const CUT_SHADER: Shader = preload("res://game/beta3_runner.gdshader")

# WIND-CARVED. Cache only the costumes that have actually been worn. Keep
# the motion rig, interpolation proxies, camera hands and story attachments
# alive across changes. Replays may apply their own material independently.
const SUITS := ["ferry", "foundry", "summit", "kite"]
const WIND_SHADER: Shader = preload("res://game/v6_lindu.gdshader")
static var _cuts := {}
var skin_id := "kite"
var worn_skin := "kite"
var memory_skin := false
var _fitted := {}
var _garments: Array[MeshInstance3D] = []

func set_skin(id: String) -> bool:
	if id not in SUITS or not built:
		return false
	if not memory_skin and not _wear(id):
		return false
	skin_id = id
	return true

func set_memory_skin(enabled: bool) -> bool:
	if not built or not _wear("school" if enabled else skin_id):
		return false
	if memory_skin != enabled:
		# A flashback is a cut, not a continuation of an airborne pose.
		var rig := spine.get_node_or_null("R03FlightRig")
		if is_instance_valid(rig) and rig.has_method("stow"): rig.call("stow")
		_flight_requested = false
		_flight = 0.
		_draw_line = 0.
		_tether_active = false
	memory_skin = enabled
	return true

func _wear(id: String) -> bool:
	if worn_skin == id:
		return true
	if id != "kite" and not _cuts.has(id):
		var scene := load("res://assets/v6/skins/" + id + ".glb") as PackedScene
		if not scene:
			return false
		var mannequin := scene.instantiate()
		var pieces := {}
		for child in mannequin.find_children("*", "MeshInstance3D", true, false):
			var part := child as MeshInstance3D
			if _wardrobe.has(part.name):
				var m := _laminate(part.mesh,part.name)
				m.resource_name = id + "_" + str(part.name)
				pieces[part.name] = m
		mannequin.free()
		if pieces.size() != _wardrobe.size():
			push_error("Invalid Lin Du costume: " + id)
			return false
		_cuts[id] = pieces
	_fitted = _wardrobe if id == "kite" else _cuts[id]
	for node in _garments:
		node.mesh = _fitted[node.get_parent().name]
	if is_instance_valid(_view):
		for index in 2:
			_forearms[index].get_node("ViewGarment").mesh = _fitted[elbows[index].name]
			_gloves[index].get_node("ViewGarment").mesh = _fitted[wrists[index].name]
	tail.position = Vector3(.082, -.032, -.022) if id == "school" else Vector3(.084,-.172,.074)
	_rig_fabric.shader = CUT_SHADER if id == "kite" else WIND_SHADER
	if id != "kite":
		_rig_fabric.set_shader_parameter("youth",id == "school")
	_rig_fabric.set_shader_parameter("threads", _textile.get_shader_parameter("threads"))
	_rig_fabric.set_shader_parameter("transfers", _textile.get_shader_parameter("transfers"))
	_rig_fabric.set_shader_parameter("tailoring", Vector4(_curl.x,_curl.y,_flutter,_wind))
	_rig_fabric.set_shader_parameter("details", Vector2(fposmod(clock,24.),_stow))
	worn_skin = id
	return true

func _ready() -> void:
	if _wardrobe.is_empty():
		_load_atelier()
	pelvis = _joint(self, "Pelvis", Vector3(0.0, 0.943, 0.0))
	spine = _joint(pelvis, "Spine", Vector3(0.0, 0.025, 0.0))
	head = _joint(spine, "Neck", Vector3(0.0, 0.523, 0.0))
	bag = _joint(spine, "MessengerPack", _pack_mount)
	tail = _joint(bag, "LooseWebbing", Vector3(.084,-.172,.074))
	for s in [-1,1]:
		_build_leg(s)
		_build_arm(s)
	# Player, time-trial echo and first-person arms reuse the same GLB geometry,
	# but each rider owns independent wrist flexion and loose ribbon animation.
	_rig_fabric = _textile.duplicate() as ShaderMaterial
	_fitted = _wardrobe
	_fit_outfit(pelvis)
	built = true
	set_pose("idle", 0.0, Vector3.ZERO, 1.0)

func _load_atelier() -> void:
	_textile = ShaderMaterial.new()
	_textile.shader = CUT_SHADER
	_textile.set_shader_parameter("threads", _weave_texture())
	_textile.set_shader_parameter("transfers", preload("res://assets/courier_v5.svg"))
	var mannequin := TIDEGLASS.instantiate()
	for child in mannequin.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		_wardrobe[piece.name] = _laminate(piece.mesh, piece.name)
	mannequin.free()

## Convert the editable Blender material groups to one opaque draw per bone.
## Local vertices are already in metres relative to their respective hinge.
## The GLB rest-pose transforms only stage the mannequin for Blender previews.
func _laminate(source: Mesh, mount: StringName) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uv := PackedVector2Array()
	var surface_info := PackedVector2Array()
	var dye := PackedColorArray()
	var indices := PackedInt32Array()
	for i in source.get_surface_count():
		var mat := source.surface_get_material(i) as StandardMaterial3D
		var panel := int(mat.resource_name.substr(1,2))
		var color := mat.albedo_color
		color.a = mat.roughness
		var material_id := Vector2(mat.metallic, float(panel))
		var surface := source.surface_get_arrays(i)
		var verts: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var visibility := PackedColorArray()
		if surface[Mesh.ARRAY_COLOR] != null:
			visibility = surface[Mesh.ARRAY_COLOR]
		var offset := points.size()
		points.append_array(verts)
		normals.append_array(surface[Mesh.ARRAY_NORMAL])
		tangents.append_array(surface[Mesh.ARRAY_TANGENT])
		uv.append_array(surface[Mesh.ARRAY_TEX_UV])
		for v in verts.size():
			surface_info.append(material_id)
			# Blender visibility was ray-baked on the *standing* mannequin.
			# Moderate the attenuation, so a moving elbow never leaves a hard
			# fake shadow at its rest position. The sun is still the in-game one.
			var ao := lerpf(1., visibility[v].r, .68) if not visibility.is_empty() else 1.
			dye.append(Color(color.r*ao,color.g*ao,color.b*ao,color.a))
		for index in surface[Mesh.ARRAY_INDEX]:
			indices.append(offset + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = surface_info
	arrays[Mesh.ARRAY_COLOR] = dye
	arrays[Mesh.ARRAY_INDEX] = indices
	var cut := ArrayMesh.new()
	cut.resource_name = "Tideglass_" + str(mount)
	var tiers := preload("res://game/v7_garment_lod.gd").layers(source,mount,indices)
	cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], tiers)
	return cut

func _fit_outfit(joint: Node3D) -> void:
	for child in joint.get_children():
		_fit_outfit(child)
	var skin := MeshInstance3D.new()
	skin.name = "Garment"
	_garments.append(skin)
	skin.mesh = _fitted[joint.name]
	skin.material_override = _rig_fabric
	if joint == spine:
		skin.extra_cull_margin = .25
	elif joint == tail or joint in wrists:
		skin.extra_cull_margin = .11
	joint.add_child(skin)

func _weave_texture() -> Texture2D:
	# Offline woven slopes + wear (linear RGB). One shared mip chain.
	return preload("res://assets/v7/garments/swallow_weave.png")

# V7: send the already-solved four local rotations to the cut gussets.
# A dedicated visual parameter, never used to solve or modify a pose.
func _fold_rotation(joint: Node3D) -> Vector4:
	var q := joint.quaternion
	return Vector4(q.x, q.y, q.z, q.w)

func _joint(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = label
	parent.add_child(n)
	n.position = at
	return n

func _build_leg(sign_x: int) -> void:
	var s := float(sign_x)
	var side := "Left" if sign_x < 0 else "Right"
	var thigh := _joint(pelvis,side+"Hip",Vector3(s*.094,-.018,0))
	var shin := _joint(thigh,side+"Knee",Vector3(0,-UPPER,0))
	var foot := _joint(shin,side+"Ankle",Vector3(0,-LOWER,0))
	legs.append(thigh)
	knees.append(shin)
	ankles.append(foot)

func _build_arm(sign_x: int) -> void:
	var s := float(sign_x)
	var side := "Left" if sign_x < 0 else "Right"
	var up := _joint(spine,side+"Shoulder",Vector3(s*.205,.371,.001))
	var fore := _joint(up,side+"Elbow",Vector3(0,-.282,.003))
	var hand := _joint(fore,side+"Wrist",Vector3(0,-.241,0))
	arms.append(up)
	elbows.append(fore)
	wrists.append(hand)

func _smooth_joint(n: Node3D, pitch: float, yaw: float, roll: float, weight: float) -> void:
	# Compound rotations change hemisphere during a roll. Blending unit
	# quaternions, not extracted Euler components, keeps the shoulders attached.
	var goal := Quaternion.from_euler(Vector3(pitch,yaw,roll))
	n.quaternion = n.quaternion.slerp(goal,weight).normalized()

## Floating-origin change: keep the currently planted soles and palm anchors
## in the same place relative to the runner.
func shift_anchors(shift: Vector3) -> void:
	grip_target += shift
	for i in _plant.size():
		_plant[i] += shift

func set_grip_target(world_point: Vector3) -> void:
	grip_target = world_point
	has_grip_target = true

func set_motion_hint(local_velocity: Vector3, wall_side: float, lean: float, gaze := Vector2.ZERO) -> void:
	_look_target = gaze
	_travel = local_velocity
	_wall = clampf(wall_side,-1,1)
	_turn = clampf(lean,-1,1)
	_was_hinted = true

func set_comfort(options: Dictionary) -> void:
	_fine_motion = not options.get("reduced_motion", false)

func set_contact_hint(anticipate: float, normal: Vector3, drift: Vector3, turning: float) -> void:
	_landing = clampf(anticipate, 0.0, 1.0)
	_grip_turn = turning
	_support_normal = normal if normal.y > .62 else Vector3.UP
	_support_velocity = drift
	_surface_hint = true

## Presentation only: the story director still owns every launch, pull,
## landing and release. The physical capsule never follows a costume.
func set_pilot_trim(bank: float, lift: bool, brake: bool) -> void:
	_pilot_input = Vector3(clampf(bank,-1.,1.),1. if lift else 0.,1. if brake else 0.)

func set_pilot_span(clearance: Vector2) -> void:
	_pilot_space = clearance

func set_flight_pose(enabled: bool) -> void:
	_flight_requested = enabled
	if not enabled:
		_pilot_input = Vector3.ZERO
		_pilot_space = Vector2.ONE

func set_tether(world_pos: Vector3) -> void:
	_tether_active = world_pos != Vector3.ZERO
	if _tether_active:
		_tether_anchor = world_pos

func _line_frame(axis: Vector3) -> Basis:
	var outer := global_basis.x.slide(axis)
	if outer.length_squared() < .0001: outer = global_basis.z.slide(axis)
	outer = outer.normalized()
	return Basis(outer,-axis,outer.cross(-axis)).orthonormalized()

func _load_cuff(strength: float) -> void:
	# Bend the upper arm slightly down and out; the forearm then points
	# directly along the line. Both axes refer to real FK hinges.
	var shoulder := arms[0].global_position
	var to_contact := _tether_anchor - shoulder
	if to_contact.length_squared() < .49: return
	var upper := (to_contact.normalized() - .10*global_basis.x + .13*Vector3.DOWN).normalized()
	var arm := spine.global_basis.orthonormalized().transposed() * _line_frame(upper)
	arms[0].quaternion = arms[0].quaternion.slerp(arm.get_rotation_quaternion(),strength).normalized()
	var lower := (_tether_anchor-elbows[0].global_position).normalized()
	var fore := arms[0].global_basis.orthonormalized().transposed() * _line_frame(lower)
	elbows[0].quaternion = elbows[0].quaternion.slerp(fore.get_rotation_quaternion(),strength).normalized()
	wrists[0].quaternion = wrists[0].quaternion.slerp(Quaternion(Vector3.DOWN,.12),strength).normalized()

func reset_motion() -> void:
	# Never carry a tucked shoulder, an impact spring or raised gloves through
	# a checkpoint teleport. Settle the articulated rest pose before drawing.
	phase = 0.0
	clock = 0.0
	state_time = 0.0
	last_state = "idle"
	smoothed_speed = 0.0
	_last_vy = 0.0
	_absorb = 0.0
	_slide_release = 0.0
	_hang_cycle = .25
	_reach_lift = 0.
	_progress = -1.0
	_was_hinted = false
	_landing = 0.0
	_grip_turn = -1.0
	_surface_hint = false
	_support_normal = Vector3.UP
	_support_velocity = Vector3.ZERO
	_foot_down.fill(false)
	_settle_turn = 0.0
	_push_off = 0.0
	_body_stale = false
	_view_stale = true
	_look_target = Vector2.ZERO
	_entry_lead = 0
	_ribbon_rate = 0.0
	_ribbon_angle = -.14
	_pack_dip = 0.0
	_pack_rate = 0.0
	_inertia = 0.0
	_curl = Vector2.ZERO
	_wind = 0.
	_flight_requested = false
	_flight = 0.
	_pilot = Vector3.ZERO
	_pilot_input = Vector3.ZERO
	_pilot_space = Vector2.ONE
	_draw_line = 0.
	_tether_active = false
	_flutter = 0.
	_arc = 0.
	_trail_roll = 0.
	_trail_rate = 0.
	_glance = 0.
	_held_progress = 0.
	_held_contact = false
	_held_grip = false
	_stow = 0.
	has_grip_target = false
	if not built: return
	for tick in 3:
		set_pose("idle", 0.0, Vector3.ZERO, 0.10)

func set_traversal_phase(progress: float) -> void:
	_progress = clampf(progress,0,1)

func _foot_ik(forward: float, down: float) -> Vector2:
	var d := clampf(sqrt(forward * forward + down * down),.10,TAUT)
	var k := -acos(clampf((d*d-UPPER*UPPER-LOWER*LOWER)/(2.0*UPPER*LOWER),-1.0,1.0))
	return Vector2(atan2(forward,down)-atan2(LOWER*sin(k),UPPER+LOWER*cos(k)),k)

# Contact is solved in metres: the ankle travels backward at ground speed.
# During recovery, heel folds toward the hip before the knee drives forward.
func _stride(ph: float, stance: float, reach: float, sprint: float, height: float, low: bool) -> Vector3:
	var heel := .0
	var toe := .0
	var fwd := .0
	if ph < stance:
		var t := ph/stance
		fwd = reach*(1.0 - 2.0*t)
		toe = .12*(1.0-smoothstep(.0,.32,t)) - (.27+.31*sprint)*smoothstep(.60,1.,t)
		heel = .175*maxf(-toe,.0)
	else:
		var t := (ph-stance)/(1.0-stance)
		var swing := sin(PI*t)
		# Extra arc behind the hip at higher cadence. Ankle dorsiflexion
		# before contact helps the foot read as reaching for the next roof.
		fwd = lerpf(-reach,reach,smoothstep(.18,.85,t))
		fwd -= sin(TAU*t)*(.048+.134*sprint)
		heel = .175*(.27+.31*sprint)*(1.0-smoothstep(.0,.40,t))
		heel += swing*(.102 + .29*sprint)*(.98+.50*cos(PI*t))
		toe = lerpf(-.27-.31*sprint,.12,smoothstep(.24,.93,t)) - swing*.29
		if low:
			heel *= .57
			toe *= .61
	var pair := _foot_ik(fwd,height-.097-heel)
	return Vector3(pair.x,pair.y,-pair.x-pair.y+toe)

func _tailoring(dt: float, key: String, p: float, step: float, run: float) -> void:
	# Positive curl closes the fingers, negative opens them for contact.
	# Relax each hand separately as the opposite knee drives through.
	var grip := Vector2(.13,.22)
	var open := Vector2(-.27,-.27)
	match key:
		"walk","run","sprint","wallrun":
			var pump := .14 * sin(step-.31) * run
			grip = Vector2.ONE * (.28+.70*run) + Vector2(pump,-pump)
			if key == "wallrun": grip[0 if _wall < 0. else 1] = -.21
		"charge": grip = Vector2.ONE * (.23-.46*p)
		"jump","fall","air","airborne","wallkick":
			grip = Vector2.ONE * (.56-.70*_arc-.46*_landing)
			grip[_lead] -= .18
		"dive": grip = open
		"hang","ledge","ledge_grab":
			grip = Vector2(-.032,-.032) # open fingers just enough for the thicker Tideglass glove pad
			for i in 2: grip[i] -= 5.5 * _hand_step(i).y
		"climb","mantle": grip = open + .68*Vector2(_lift_palm(0,p),_lift_palm(1,p))
		"vault": grip = Vector2(-.26+.70*smoothstep(.56,.98,p),-.13)
		"roll": grip = Vector2.ONE * (-.20+sin(PI*p)*1.12)
		"slide": grip = Vector2(-.24,.56)
	if _glance > 0.:
		grip.x += .44*_glance
		grip.y -= .13*_glance
	if _draw_line > .0: grip.x = lerpf(grip.x,.74,_draw_line)
	if _flight > .0: grip = grip.lerp(Vector2(-.19,-.14),_flight)
	_curl = _curl.lerp(grip,1.-exp(-24.*dt))
	var air := clampf(smoothed_speed * .104 + absf(_travel.y)*.039,0.,1.)
	if key in ["roll","slide","crouch","climb","mantle"]: air *= .22
	if not _fine_motion: air *= .24
	_wind = lerpf(_wind,air,1.-exp(-10.*dt))
	_flutter = fposmod(_flutter+dt*(4.1+14.9*_wind),2.*TAU)
	var tucked := key in ["dive","roll","slide"]
	_stow = lerpf(_stow,1. if tucked else 0.,1.-exp((-21. if tucked else -5.5)*dt))
	_rig_fabric.set_shader_parameter("tailoring",Vector4(_curl.x,_curl.y,_flutter,_wind))
	_rig_fabric.set_shader_parameter("details",Vector2(fposmod(clock,24.),_stow))

func _secondary(dt: float, pulse: float, fold: float, speed_mix: float) -> void:
	var target := clampf(pulse + .007*fold,-.013,.021)
	var fall := clampf(_travel.y*.032,-.35,.28)
	var ribbon := -.15-speed_mix*.78+fall*.68-.21*_wind+.11*sin(_flutter)*_wind+.19*fold
	var twist_goal := _turn*.65+.10*sin(clock*8.4) + .17*_wind*sin(_flutter*.5)
	ribbon = lerpf(ribbon,-.135,_stow)
	# First-person saves the contact clock, not hidden skeleton transforms.
	# A frozen photo must still recover the carried weight on its first frame.
	if dt == 0.:
		_pack_dip = target
		_pack_rate = 0.
		_ribbon_angle = ribbon
		_ribbon_rate = 0.
		_trail_roll = twist_goal
		_trail_rate = 0.
	# Damped spring integration in bounded substeps also behaves at low FPS.
	var count := maxi(1,ceili(dt*120))
	var h := dt/count
	for tick in count:
		_pack_rate += ((target-_pack_dip)*390.0-_pack_rate*20.0)*h
		_pack_dip += _pack_rate*h
		_ribbon_rate += ((ribbon-_ribbon_angle)*178.0-_ribbon_rate*12.0)*h
		_ribbon_angle += _ribbon_rate*h
		_trail_rate += ((twist_goal-_trail_roll)*123.-_trail_rate*9.6)*h
		_trail_roll += _trail_rate*h
	bag.position = _pack_mount + Vector3(-_turn*.009,_pack_dip,.003+absf(_pack_dip)*.26)
	bag.rotation = Vector3(-.029-_pack_dip*1.8,_turn*.047,-_turn*.051)
	tail.rotation = Vector3(_ribbon_angle,.38*sin(clock*7.1)*_wind,_trail_roll+.12)

## Save a contact patch and its direction at heel-strike. Reuse the
## controller's floor data instead of casting rays twice per physics tick.
## The two hinge rotations share a plane, tilted sideways through the hip,
## so the shoe stays planted laterally as the pelvis rocks over it.
func _place_foot(i: int, ph: float, stance: float, dt: float, reach: float, banking: float, hip_yaw: float, side: float) -> float:
	if not _surface_hint or ph >= stance or absf(banking) > .58 or smoothed_speed < 2.0:
		_foot_down[i] = false
		return .0
	var here := global_position
	var ground := _support_normal
	if not _foot_down[i] or ph < _previous_ph[i]:
		var right := global_basis.x.slide(ground).normalized()
		var floor_frame := Basis(right,ground,right.cross(ground))
		_sole_frame[i] = floor_frame.rotated(ground,-side*.052)
		# Back-date by the subframe fraction already spent in contact.
		# Reusing the last frame's swing pose would put the heel too far
		# forward at high speeds or on a small step.
		var span := reach*(1.0 - 2.0*ph/stance)
		_plant[i] = here + floor_frame*Vector3(side*.121,CONTACT_SOLE, -span)
		_foot_down[i] = true
	else:
		_plant[i] += _support_velocity * dt
	_previous_ph[i] = ph
	var ankle: Vector3 = _plant[i]
	if absf((ankle-here).dot(ground)-SOLE_HEIGHT) > .07 or ankle.distance_squared_to(here) > .44:
		_foot_down[i] = false
		return .0
	var target := (pelvis.to_local(ankle)-legs[i].position).rotated(Vector3.UP,-hip_yaw)
	if target.length_squared() > .805:
		_foot_down[i] = false
		return .0
	_solve_sole(i,target,hip_yaw,_sole_frame[i])
	return 1.0-smoothstep(.89,1.035,ph/stance)

func _solve_sole(i: int, target: Vector3, hip_yaw: float, frame: Basis) -> void:
	var pair := _foot_ik(-target.z, sqrt(target.x*target.x + target.y*target.y))
	var roll := atan2(target.x,-target.y)
	var plane := Basis(Vector3.UP, hip_yaw)*Basis(Vector3.BACK,roll)
	legs[i].basis = plane*Basis(Vector3.RIGHT,pair.x)
	knees[i].rotation = Vector3(pair.y,0,0)
	ankles[i].basis = (pelvis.global_basis * plane * Basis(Vector3.RIGHT,pair.x+pair.y)).transposed() * frame

## Lift outside the wall before crossing it. The first foot pauses on the
## coping as the other passes, trading a two-hand hang for three points of
## support. The same solver as a running contact keeps the sole level.
func _mount_foot(i: int, p: float) -> float:
	var front := i==0
	var side := -1. if front else 1.
	var lock := smoothstep(.215,.343,p)
	if lock<=0.: return 0.
	var lift := smoothstep(.26 if front else .44,.54 if front else .66,p)
	var sweep := smoothstep(.515 if front else .635,.649 if front else .87,p)
	var settle := smoothstep(.555 if front else .716,.65 if front else .925,p)
	var hip_above := pelvis.global_position.y-grip_target.y
	var depth := lerpf(.283 if front else .295,-.147 if front else -.373,sweep)
	var height := hip_above-lerpf(.695 if front else .532,.217 if front else .238,lift)
	height = lerpf(height,SOLE_HEIGHT,settle)
	if front and p>.842:
		var step_out := smoothstep(.842,1.06,p)
		depth -= .42*step_out
		height += .11*sin(PI*step_out)
	var across := lerpf(.206 if front else .167,.184 if front else .117,sweep)
	var at := grip_target+global_basis*Vector3(side*across,height,depth)
	var yaw := -side*lerpf(.55 if front else .456,.11,sweep)-pelvis.rotation.y
	var target := (pelvis.to_local(at)-legs[i].position).rotated(Vector3.UP,-yaw)
	if target.y>-.08 or target.length_squared()>.81: return 0.
	var shoe := global_basis*Basis(Vector3.UP,-side*lerpf(.32,.073,sweep))
	_solve_sole(i,target,yaw,shoe*Basis(Vector3.RIGHT,.32*(1.-lift)))
	return lock

func _lift_palm(i: int, progress: float) -> float:
	return smoothstep(.455 if i==0 else .626,.689 if i==0 else .791,progress)

## For half a cycle the hand is fixed in world space: dx/ds = -1 cancels
## the actual motion of the runner along the wall. The other hand lifts,
## advances one reach, then settles before this one leaves the coping.
func _hand_step(i: int) -> Vector2:
	var q := fposmod(_hang_cycle+.5*i,1.0)
	var handover := smoothstep(.5,1.,q)
	var lift := 4.0*handover*(1.0-handover)
	return Vector2((.25-q+handover)/GRIP_RATE, .054*lift*_reach_lift)

## Solve shoulder -> elbow -> wrist, not shoulder -> imaginary long forearm.
## A separate palm frame places the rubber pad flat *on* the ledge, with
## the wrist outside it. The pole points back/out to keep elbows off the wall.
func _brace(i: int, side: float, move: Vector2, contact: float, press: float) -> float:
	var frame := global_basis
	var wrist := grip_target + frame*Vector3(side*.213+move.x,.049+move.y,.059)
	var shoulder := arms[i].global_position
	var arm_path := wrist-shoulder
	var distance := arm_path.length()
	if distance < .05 or distance > .692: return 0.0
	var grip := contact*(1.-smoothstep(.519,.692,distance))
	if grip < .001: return 0.0
	var axis := arm_path/distance
	# As the shoulder overtakes the hand on a mantle, the hinge pole
	# sweeps back and out. A fixed down pole folds through the coping.
	var bend := Vector3(.66*side,-1.,.25).lerp(Vector3(.92*side,-.07,1.26),press)
	var pole := (frame*bend).slide(axis)
	if pole.length_squared() < .001: return 0.0
	pole = pole.normalized()
	var d := clampf(distance,.062,ARM+FOREARM-.001)
	var along := (d*d + ARM*ARM - FOREARM*FOREARM)/(2.*d)
	var upper := axis*along+pole*sqrt(maxf(.0,ARM*ARM-along*along))
	var lower := axis*d-upper
	var hinge := pole.cross(axis)
	var u := -upper.normalized()
	var f := -lower.normalized()
	# The model's elbow pivot has a 3 mm rearward offset.
	var arm_frame := Basis(hinge,u,hinge.cross(u))*Basis(Vector3.RIGHT,.010638)
	var sleeve := Basis(hinge,f,hinge.cross(f))
	var glove := frame*Basis(Vector3.UP*side,Vector3.BACK,Vector3.RIGHT*side)*Basis(Vector3.BACK,-side*.16)
	arms[i].basis = spine.global_basis.transposed()*arm_frame
	elbows[i].basis = arm_frame.transposed()*sleeve
	wrists[i].basis = sleeve.transposed()*glove
	return grip

# The forearm follows a solved arc to the chronograph. Aim the watch face
# at the eyes without turning the hidden player camera, capsule or heading.
func _dial_frame() -> Basis:
	var aim := Vector3(.93,.11,-.28).normalized()
	var lens := Vector3(0.,.81,.63).slide(aim).normalized()
	return Basis(-lens,-aim,lens.cross(aim))

func _inspect_watch(weight: float) -> void:
	var delta := Vector3(-.041,.312,-.320)-arms[0].position
	var d := delta.length()
	var axis := delta/d
	var pole := Vector3(-.49,-1.,-.22).slide(axis).normalized()
	var along := (d*d + ARM*ARM - FOREARM*FOREARM)/(2.*d)
	var upper := axis*along + pole*sqrt(maxf(0.,ARM*ARM-along*along))
	var lower := delta-upper
	var hinge := pole.cross(axis)
	var u := -upper.normalized()
	var f := -lower.normalized()
	var arm := Basis(hinge,u,hinge.cross(u))*Basis(Vector3.RIGHT,.010638)
	var sleeve := Basis(hinge,f,hinge.cross(f))
	var hand := sleeve.transposed()*_dial_frame()
	arms[0].quaternion = arms[0].quaternion.slerp(arm.get_rotation_quaternion(),weight)
	elbows[0].quaternion = elbows[0].quaternion.slerp((arm.transposed()*sleeve).get_rotation_quaternion(),weight)
	wrists[0].quaternion = wrists[0].quaternion.slerp(hand.get_rotation_quaternion(),weight)

func set_pose(state: String, speed: float, velocity: Vector3, dt: float) -> void:
	if not built: return
	# Player and pace echoes both supply normalized, lower-case state names.
	var key := state
	var old := last_state
	dt = clampf(dt,.0,.10)
	if not _was_hinted:
		_look_target = Vector2.ZERO
		_travel = Vector3(0,velocity.y,-speed)
		_turn = .0
		_wall = 1.0
	_was_hinted = false
	if key != old:
		state_time = 0.0
		if old == "slide": _slide_release = .228
		if key not in GROUNDED_KEYS: _slide_release = .0
		if key == "jump" or (key=="fall" and old not in ["jump","wallkick","wallrun"]):
			_lead = 0 if cos((phase+.12)*TAU) > 0.0 else 1
		if key == "wallkick": _lead = 0 if _wall > .0 else 1
		if key == "jump" and old == "charge":
			_push_off = .26
		elif key != "jump":
			_push_off = 0.0
		if key == "jump" and old in ["vault","climb"]:
			_settle_turn = .225
			_entry_lead = 1 if old=="vault" else 0
			_lead = _entry_lead
		if old in ["fall","air","airborne","wallkick","jump"] and key in GROUNDED_KEYS:
			_absorb = clampf(-_last_vy*.017,.023,.194)
			phase = .0 if _lead == 0 else .5
		last_state = key
	else:
		state_time += dt
	_last_vy = velocity.y
	clock += dt
	_settle_turn = maxf(0.0,_settle_turn - dt)
	_push_off = maxf(0.0, _push_off - dt)
	var p := _progress
	if p < 0:
		var duration := .58
		match key:
			"charge": duration = .55
			"dive": duration = .27
			"vault": duration = .41
			"climb","mantle": duration = .66
			"slide": duration = .98
			"wallkick": duration = .24
			"wallrun": duration = .90
		p = clampf(state_time/duration,0,1)
	_progress = -1.
	# A bounded speed residual drives the first two strides and the
	# braking recovery. This is secondary movement, never controller input.
	var impulse := clampf((absf(speed)-smoothed_speed)*.42,-1.,1.) if key in WALK_KEYS or key=="idle" else 0.
	_inertia = lerpf(_inertia,impulse,1.0-exp(-12.*dt))
	smoothed_speed = lerpf(smoothed_speed,absf(speed),1.0-exp(-14.0*dt))
	_slide_release = maxf(.0,_slide_release-dt)
	var stand := smoothstep(.0,1.0,1.0-_slide_release/.228)
	var weight := 1.0-exp(-19.0*dt)
	var limb_weight := 1.0-exp(-34.0*dt)
	var locomotion := key in WALK_KEYS or (key=="crouch" and smoothed_speed>.28)
	var hanging := key in HANG_KEYS
	var mounting := key=="climb" or key=="mantle"
	if not locomotion:
		_foot_down.fill(false)
	var transfer := smoothstep(.0,.225,_settle_turn)
	var rotate_grip := smoothstep(.06,.86,_grip_turn) if _grip_turn >= 0.0 else 1.0
	var low := key=="crouch"
	var running := clampf((smoothed_speed-1.6)/7.2,0,1)
	var pace := clampf(smoothed_speed*.18,.0,1.)
	var rate := clampf(.76+.148*smoothed_speed,.78,2.21)
	var reach := minf(.194+.024*smoothed_speed,.401)
	if low:
		rate = 1.19
		reach = .235
		running = .0
	var stance := clampf(2.0*reach*rate/maxf(.1,smoothed_speed),.16,.59)
	if locomotion:
		phase = fposmod(phase+dt*rate,1.0)
	elif key=="wallrun":
		phase = fposmod(phase+dt*2.23,1.0)
	if hanging:
		if key != old: _hang_cycle = .25
		_hang_cycle = fposmod(_hang_cycle + dt*_travel.x*GRIP_RATE,1.0)
		_reach_lift = lerpf(_reach_lift,minf(1.,absf(_travel.x)*1.8),1.0-exp(-25.*dt))
	else:
		_reach_lift = 0.0
	var step := TAU*(phase-stance*.5)
	gait_angle = step
	# The camera hands have their own rig. In first person keep the same
	# contact clock and all transitions, but skip solving 18 invisible joints.
	# Snap the hidden rig to this frame's pose on its first visible tick.
	var swing := clampf(absf(_travel.x)*.67,.0,1.)
	var hand_wave := -cos(_hang_cycle*TAU)*swing
	# Flight silhouette is tied to physical upward / downward velocity rather
	# than a canned clip length. A standing hop stays deliberately compact.
	var apex := (1.-smoothstep(.0,6.4,absf(velocity.y))) if key in AIR_KEYS else 0.
	apex *= smoothstep(.65,6.9,smoothed_speed) * (1.-_landing)
	_arc = lerpf(_arc,apex,1.-exp(-22.*dt)) if key in AIR_KEYS else 0.
	# One quiet, interruptible gesture after 6.5 s of standing. Motion
	# reduction and the camera-follow turn both take priority over it.
	var pause_time := fposmod(state_time,14.)
	_glance = 0.
	if key == "idle" and _fine_motion:
		_glance = smoothstep(6.5,7.21,pause_time) * (1.-smoothstep(8.03,8.62,pause_time))
		_glance *= 1.-smoothstep(.48,.96,absf(_look_target.x))
	var can_pull := key in AIR_KEYS or key in WALK_KEYS or key == "idle"
	_draw_line = move_toward(_draw_line,1.0 if _tether_active else 0.0,dt*(13. if _tether_active else 8.)) if can_pull else 0.
	_flight = move_toward(_flight,1.0 if _flight_requested else 0.0,dt*(4.85 if _flight_requested else 7.8)) if key in AIR_KEYS else 0.
	var fly := smoothstep(.0,1.,_flight) * (1.-_landing)
	if _flight>.001:
		_pilot = _pilot.lerp(_pilot_input,1.-exp(-dt*12.5))
	else: _pilot = Vector3.ZERO
	_tailoring(dt,key,p,step,running)
	if _first_person:
		_body_stale = true
		_held_progress = p
		_held_contact = _surface_hint
		_held_grip = has_grip_target
		_surface_hint = false
		_foot_down.fill(false)
		_absorb *= exp(-9.4*dt)
		_view_pose(key,p,dt,step)
		has_grip_target = false
		return
	var wave := sin(step)
	var tide := cos(2.0*step)
	var breath := sin(clock*1.92)
	var shift := sin(clock*.86)
	var fold := .0
	var root_x := .021+.014*shift
	var root_y := .920+.003*breath
	var root_z := -.003
	var lean := -.108+.016*breath
	var twist := -.080+.042*shift
	var sway := .032+.018*shift
	var look := .048-.017*breath
	var hip_roll := -.061+.015*shift
	var hip_turn := .061
	var roll_angle := .0
	var strafe := clampf(_travel.x*.145,-1.,1.)
	var banking := clampf(.82*_turn+.24*strafe,-1.,1.)
	var plant := smoothstep(.0, 1.0, p) if key == "charge" else 0.0
	var drive_up := smoothstep(.0, .17, _push_off)
	var exert := _inertia if _fine_motion else .0
	if locomotion:
		root_x = -.024*cos(step)-banking*.025
		root_y = .897-.049*running - (.014+.023*running)*tide
		lean = -.116-.224*running-.131*exert+.022*running*sin(2.*step)
		twist = (.134+.067*running)*sin(step+.21)-.095*banking
		sway = .041*cos(step)-.178*banking
		hip_turn = -.103*wave
		hip_roll = -.026*cos(step)-.067*banking
		look = -lean*.78
	elif key=="idle":
		root_z -= .036*exert
		lean += .089*exert
		look -= .047*exert
		twist += .113*_glance
		lean -= .13*_glance
		sway -= .056*_glance
		look -= .407*_glance
		root_x += .009*_glance
	if low:
		root_y = .461-(.021*tide if locomotion else 0.)
		root_z = .085
		lean = -1.21
		look = .40
		sway *= .56
		hip_roll *= .52
		twist *= .55
	if key == "charge":
		# Quarter-squat to compact plant, shoulders behind the toes. The
		# forward knee and planted rear heel share the launch load.
		root_y = .827-.244*plant+.003*breath
		root_z = .025+.077*plant
		root_x = -.014*plant
		lean = -.302-.57*plant
		twist = .071*plant
		sway = -.04*plant
		hip_turn = -.078*plant
		hip_roll = .026*plant
		look = .147+.425*plant
	elif key == "dive":
		# Reach through the arc; before a real floor contact, brace the
		# shoulder and draw the leading foot under the centre of mass.
		fold = smoothstep(.0,.88,p)
		root_y = .809-.098*fold-.134*_landing
		root_z = .051*fold
		root_x = .043*_landing
		lean = -.55-.51*fold+.20*_landing
		twist = .072+.16*_landing
		sway = -.147*_landing-.098*banking
		hip_turn = -.147*_landing
		hip_roll = .115*_landing
		look = .257-.57*_landing
	if key in AIR_KEYS:
		var lift := smoothstep(-5.,6.,velocity.y)
		root_y = .864+.038*lift
		root_x = -.026*banking
		lean = -.187-.123*lift
		look = -.07+.135*lift
		twist = (.235 if _lead==0 else -.235)*lift-.09*banking
		sway = -.122*banking
		hip_roll = -.094*banking
		hip_turn = -.57*twist
		# Counterbalance the folded lead leg with the opposite shoulder, then
		# open toward the landing before the real support probe takes over.
		var lead_sign := -1.0 if _lead == 0 else 1.0
		sway += .124*lead_sign*_arc
		twist -= .21*lead_sign*_arc
		hip_turn += .103*lead_sign*_arc
		hip_roll -= .072*lead_sign*_arc
		lean -= .173*_arc
		look += .118*_arc
		root_x -= .033*lead_sign*_arc
		# Lower the hips only when the swept landing predictor found a real
		# platform. The lower body opens before impact rather than after it.
		if key == "fall":
			root_y -= .038 * _landing
			lean -= .123 * _landing
			twist += (.102 if _lead==0 else -.102) * _landing
			look += .045 * _landing
		if drive_up > .0:
			lean -= .111*drive_up
			twist *= 1.0-.82*drive_up
			look += .17*drive_up
		if transfer > 0.0:
			root_x += .068 * transfer
			root_y -= .082 * transfer
			lean -= .125 * transfer
			sway += .103 * transfer
		if fly > .001:
			# Weight travels into the broad back strap. Keep the head up,
			# shoulders banked and both legs trailing until landing prep.
			var steer := .28*banking+.72*_pilot.x
			var light := _pilot.y
			var flare := _pilot.z
			root_y = lerpf(root_y,.945+.044*light-.115*flare,fly)
			root_z = lerpf(root_z,.138-.102*flare,fly)
			lean = lerpf(lean,-.973+.045*breath+.40*flare+.08*light,fly)
			twist = lerpf(twist,-.14*steer,fly)
			sway = lerpf(sway,-.29*steer+.03*shift,fly)
			hip_turn = lerpf(hip_turn,.04*steer,fly)
			hip_roll = lerpf(hip_roll,-.175*steer,fly)
			look = lerpf(look,.68-.28*flare,fly)
	if hanging:
		root_y = .833 + .025*absf(hand_wave)+.004*breath
		root_z = .098 + .021*exp(-4.*state_time)*sin(16.*state_time)
		root_x = .047*hand_wave
		lean = -.206
		twist = -.084*hand_wave
		hip_turn = .128*hand_wave
		sway = .112*hand_wave
		hip_roll = -.048*hand_wave
		look = .16
		if _grip_turn >= .0:
			var crouch_over := sin(PI*_grip_turn)
			root_y -= .346*crouch_over
			root_z += .055*crouch_over
			lean -= .639*crouch_over
			twist += .38*crouch_over
			look += .18*crouch_over
	if mounting:
		# Pull the chest up first, fold *over* the ledge, load the left
		# shoe and only then stand. The swept collision path stays intact.
		fold = smoothstep(.12,.51,p)*(1.-smoothstep(.62,.99,p))
		var rise := smoothstep(.63,.99,p)
		root_y = .833-.607*smoothstep(.10,.52,p)+.635*rise
		root_x = -.050*fold-.036*sin(PI*rise)
		root_z = .096+.034*sin(PI*smoothstep(.0,.4,p))-.068*fold-.093*rise
		root_z += .080*smoothstep(.245,.37,p)*(1.-smoothstep(.425,.58,p))
		lean = -.206-1.17*fold
		twist = .21*fold
		sway = -.139*fold
		hip_turn = -.19*fold
		hip_roll = .044*fold
		look = .16+.364*fold
	if key == "vault":
		fold = sin(PI*p)
		root_y = .781-.374*fold
		root_x = .171*fold
		root_z = .088*fold
		lean = -.27-.68*fold
		twist = -.46*fold
		sway = .36*fold
		hip_roll = .39*fold
		hip_turn = .23*fold
		look = .42*fold
	if key=="wallrun":
		root_y = .819-.034*tide
		root_x = -.032*_wall
		lean = -.27
		sway = .138*_wall
		hip_roll = .131*_wall
		hip_turn = .093*_wall
		twist = -.178*_wall+.105*wave
		look = .107
	if key=="wallkick":
		root_y = .818+.078*p
		root_x = -.043*_wall
		lean = -.221
		sway = -.113*_wall*sin(PI*p)
		twist = .37*_wall*(1.0-p)
		hip_roll = .35*_wall*(1.0-p)
		hip_turn = -.23*_wall*(1.0-p)
		look = .076
	if key == "slide":
		root_y = .179+.012*sin(PI*p)
		root_x = .035
		root_z = .012
		lean = .652-.12*sin(PI*p)
		sway = -.293
		hip_roll = -.122
		hip_turn = -.173
		twist = .278
		look = -.558
	if key == "roll":
		fold = smoothstep(.0,.26,p)*(1.-smoothstep(.67,1.,p))
		root_y = .470-.241*fold
		root_x = .089*sin(TAU*p)
		root_z = .049*fold
		lean = -.79-.47*fold
		# Axis is diagonal so the runner rolls over shoulder and upper back.
		roll_angle = -TAU * smoothstep(.066,.92,p)
		twist = .19*fold
		sway = -.26*fold
		hip_turn = -.20*fold
		hip_roll = .22*fold
		look = -.50-.52*fold
		limb_weight = 1.0-exp(-43.0*dt)
		weight = 1.0-exp(-32.0*dt)
	if key in GROUNDED_KEYS:
		root_y -= _absorb
		lean -= _absorb*1.55
		look += _absorb*.46
	if _slide_release>.0:
		# Rise on the tucked foot, not on an interpolated straight knee.
		# The shoulders travel forward before the runner pushes to standing.
		root_y = lerpf(.205,root_y,stand)
		root_z = lerpf(.012,root_z,stand)
		root_x = lerpf(.035,root_x,stand)
		lean = lerpf(.65,lean,smoothstep(.0,.66,stand))-.32*sin(PI*stand)
		hip_roll = lerpf(-.122,hip_roll,stand)
		hip_turn = lerpf(-.173,hip_turn,stand)
		look = lerpf(-.558,look,stand)
		sway = lerpf(-.293,sway,stand)
	_absorb *= exp(-9.4*dt)
	if _body_stale:
		weight = 1.0
		limb_weight = 1.0
		_body_stale = false
	pelvis.position = pelvis.position.lerp(Vector3(root_x,root_y,root_z),weight)
	if key == "roll":
		pelvis.quaternion = Quaternion(Vector3.UP,hip_turn)*Quaternion(Vector3.RIGHT,roll_angle)*Quaternion(Vector3.BACK,hip_roll)
	else:
		_smooth_joint(pelvis,.0,hip_turn,hip_roll,weight)
	# Let the eyes lead camera turns without steering the collision body.
	# Ease gaze back to the route for a rear view or a technical manoeuvre.
	var gaze_yaw := 0.
	if _fine_motion and (key == "idle" or locomotion):
		gaze_yaw = clampf(_look_target.x,-.62,.62)*(1.-smoothstep(1.52,2.70,absf(_look_target.x)))
		look += clampf(_look_target.y*.57,-.30,.245)
		twist += .19*gaze_yaw
	_smooth_joint(spine,lean,twist,sway,weight)
	_smooth_joint(head,look,-twist*.87-.14*banking+.80*gaze_yaw,-sway*.77,weight)
	_secondary(dt,(-.011*tide-.006*exert if locomotion else .001*breath)-.05*_absorb,fold,pace)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hip := .152 if i == 0 else .238
		var knee := -.173 if i == 0 else -.483
		var ankle := -hip-knee-.015
		var thigh_roll := side*.070
		var hip_yaw := -side*.103-hip_turn
		var foot_roll := -hip_roll-thigh_roll
		var shoulder := -.089 + side*.056+breath*.022
		var elbow := .404+.03*breath+side*.052
		var arm_spread := side*.123-sway
		var arm_yaw := -side*.135
		var wrist := -.134
		var hand_roll := .0
		var ph := fposmod(phase + float(i)*.5,1.0)
		var protract := .0
		var shrug := .0
		var lock := .0
		if locomotion:
			hip_yaw = -.48*hip_turn-.075*banking
			if not low and _slide_release<=.0:
				lock = _place_foot(i,ph,stance,dt,reach,banking,hip_yaw,side)
			else:
				_foot_down[i] = false
			# The support leg already has its solution; only sample the
			# swing path when the transition needs an actual FK pose.
			var leg := _stride(ph,stance,reach,running,root_y,low) if lock < 1. else Vector3.ZERO
			hip = leg.x
			knee = leg.y
			ankle = leg.z
			var drive := -side*sin(step+.17)
			var follow := -side*sin(step-.20)
			thigh_roll = side*.027+.056*banking
			foot_roll = -hip_roll-thigh_roll
			shoulder = -.084+(.390+.572*running+.048*exert)*drive+.094*maxf(drive,.0)
			elbow = .754+.610*running+.310*maxf(follow,.0)
			arm_spread = side*(.136+.052*running-.062*follow)-.043*banking
			arm_yaw = side*(.035+.194*maxf(drive,.0))
			# Scapular glide and relaxed wrist lag, driven by this footfall,
			# not an independent clock. The rear elbow opens before return.
			protract = drive*(.010+.015*running)
			shrug = (.007+.010*running)*maxf(.0,drive)+.004*exert
			elbow -= .247*maxf(.0,-follow)*running
			wrist = -.124-.070*running+.130*side*cos(step-.27)
			hand_roll = side*(.082+.106*follow)
		if low:
			if not locomotion:
				var pair := _foot_ik(.101*side,root_y-.098)
				hip = pair.x
				knee = pair.y
				ankle = -hip-knee
			shoulder = 1.034+(.205*sin(ph*TAU) if locomotion else -.136*side)
			arm_spread = .32*side
			elbow = .781
			thigh_roll = side*.235
			foot_roll = -thigh_roll
		match key:
			"charge":
				# Keep the feet in place while the hips travel back.
				var feet := _foot_ik(root_z-.115*side,root_y-.096)
				hip = feet.x
				knee = feet.y
				ankle = -hip-knee
				thigh_roll = side*(.089+.094*plant)
				hip_yaw = -side*.09-hip_turn
				foot_roll = -thigh_roll-hip_roll
				shoulder = -.37-.33*plant-.075*side
				elbow = .56-.236*plant
				arm_spread = side*(.19+.164*plant)
				wrist = -.071-.104*plant
			"dive":
				var leading := i==_lead
				hip = .74+.40*fold+.46*_landing if leading else .201+.17*fold+.75*_landing
				knee = -1.08-.38*fold-.58*_landing if leading else -.88-.304*fold-.694*_landing
				ankle = .306
				thigh_roll = side*.144
				shoulder = 1.51+.53*fold-.61*_landing-.082*side
				elbow = .499+.36*_landing
				arm_spread = side*(.32-.133*_landing)
				arm_yaw = side*.094
				wrist = -.237-.22*_landing
			"jump","fall","air","airborne":
				var lift := smoothstep(-6.,5.,velocity.y)
				var reach_down := smoothstep(-2.,-10.,velocity.y)
				var lead := i==_lead
				hip = lerpf(.36,1.30,lift) if lead else lerpf(.034,-.045,lift)
				knee = lerpf(-.65,-1.66,lift) if lead else lerpf(-.35,-1.15,lift)
				ankle = lerpf(.18,.27,lift)
				thigh_roll = side*.083-.064*banking
				shoulder = lerpf(.074,-.79,lift) if lead else lerpf(.43,1.02,lift)
				elbow = .53+.68*lift
				arm_spread = side*(.81-.66*lift+.12*reach_down)-.14*banking
				hip_yaw = -hip_turn
				hip += (.606 if lead else -.39)*_arc
				knee -= (.50 if lead else .411)*_arc
				ankle += (.11 if lead else -.117)*_arc
				shoulder += (-.43 if lead else .34)*_arc
				elbow += (-.38 if lead else -.26)*_arc
				arm_spread += side*(.50 if lead else .29)*_arc
				thigh_roll += side*.078*_arc
				wrist -= .19*_arc
				hand_roll += side*.26*_arc
				if key == "fall" and _landing > .001:
					var advance := lerpf(.055,.33,running) if lead else lerpf(-.061,-.276,running)
					var height := .735 if lead else .566
					var contact := _foot_ik(advance,height)
					hip = lerpf(hip,contact.x,_landing)
					knee = lerpf(knee,contact.y,_landing)
					ankle = lerpf(ankle,-contact.x-contact.y+.043,_landing)
					shoulder = lerpf(shoulder,-.59 if lead else .62,_landing)
					elbow += .36*_landing
					arm_spread *= 1.0-.46*_landing
				elif drive_up > .0:
					shoulder = lerpf(shoulder,1.73+side*.083,drive_up)
					elbow = lerpf(elbow,.48,drive_up)
					arm_spread = side*(.18+.12*drive_up)
					hip += (.208 if lead else -.094)*drive_up
				elif transfer > .0:
					hip += (.27 if lead else -.22)*transfer
					arm_spread += side*.245*transfer
					wrist -= .15*transfer
				if fly > .001:
					var drift := sin(4.8*clock+.65*side)
					var steer := _pilot.x*side
					var lift_gain := _pilot.y
					var flare := _pilot.z
					hip = lerpf(hip,(-.78 if lead else -.98)+steer*.30+lift_gain*.08+flare*(1.12 if lead else .72),fly)
					knee = lerpf(knee,(-.63 if lead else -.37)+.064*drift-.18*steer-.22*lift_gain-.43*flare,fly)
					ankle = lerpf(ankle,.16+.23*flare-.052*drift,fly)
					thigh_roll = lerpf(thigh_roll,side*(.175+.07*flare)-.135*_pilot.x,fly)
					shoulder = lerpf(shoulder,.27+.033*drift-.22*steer-.47*flare,fly)
					arm_spread = lerpf(arm_spread,(1.27-.41*flare+.11*lift_gain)*side-.147*_pilot.x,fly)
					elbow = lerpf(elbow,.30+.05*drift+.636*flare+.16*steer,fly)
					arm_yaw = lerpf(arm_yaw,side*(.09-.17*flare),fly)
					wrist = lerpf(wrist,-.20-.22*flare,fly)
					hand_roll = lerpf(hand_roll,side*(.20+.08*steer),fly)
					var tuck := 1.-smoothstep(.12,.45,_pilot_space[i])
					arm_spread = lerpf(arm_spread,.024*side,tuck)
					shoulder = lerpf(shoulder,.61,tuck)
					elbow = lerpf(elbow,1.14,tuck)
					arm_yaw = lerpf(arm_yaw,-.033*side,tuck)
			"wallrun":
				var near := side*_wall > .0
				var drive := sin((ph-.115)*TAU)
				hip = .48-.87*drive
				knee = -1.11-.56*maxf(drive,.0)
				ankle = .30
				thigh_roll = side*(.403 if near else .138)
				hip_yaw = -_wall*.11
				foot_roll = -_wall*1.06 if near else .10*side
				shoulder = 1.36+.256*drive if near else -.13+.73*drive
				elbow = .26 if near else 1.14
				arm_spread = side*(.18 if near else .67)
				arm_yaw = -.22*_wall if near else side*.14
				wrist = -.51 if near else .09
				hand_roll = -.68*_wall if near else .0
			"wallkick":
				var near := side*_wall > .0
				hip = lerpf(-.42,.096,p) if near else 1.23
				knee = lerpf(-.26,-1.017,p) if near else -1.64
				thigh_roll = side*lerpf(.65,.16,p) if near else side*.14
				ankle = .15
				shoulder = lerpf(-.23,.84,p) if near else lerpf(.27,-.63,p)
				elbow = .87
				arm_spread = side*lerpf(.79,.24,p)
			"hang","ledge","ledge_grab":
				# Staggered footholds: the loaded shoe braces on the wall
				# while the other knee unweights and shifts with the reach.
				var swing_out := side*hand_wave
				hip = (.75 if i==0 else 1.14) + .105*swing_out
				knee = (-.848 if i==0 else -1.45) - .165*swing_out
				hip_yaw = -side*(.195 if i==0 else .375)-hip_turn
				thigh_roll = side*.047-.083*hand_wave
				ankle = .52+.06*swing_out
				shoulder = 1.26
				elbow = 1.44
				arm_spread = side*.03
				arm_yaw = side*.08
				wrist = -.37
				if _grip_turn >= .0:
					var fold_to_lip := sin(PI*_grip_turn)
					hip += (.74 if i==0 else .57)*fold_to_lip
					knee -= .67*fold_to_lip
					shoulder = lerpf(-.09 if i==0 else .66,shoulder,rotate_grip)
					elbow *= .55+.45*rotate_grip
					arm_spread += .53*side*fold_to_lip
			"climb","mantle":
				var tuck := smoothstep(.26,.59,p)
				var rise := smoothstep(.69,.98,p)
				var trail := smoothstep(.51,.77,p)
				if i==0:
					hip = .75+1.54*tuck-1.65*rise
					knee = -.848-1.30*tuck+1.47*rise
					hip_yaw = .195-.122*tuck-hip_turn
					thigh_roll = -.047-.264*fold
					ankle = .52-.64*tuck+.21*rise
				else:
					hip = 1.14+.32*tuck+.31*trail-1.56*rise
					knee = -1.45-.72*tuck-.24*trail+1.82*rise
					hip_yaw = -.375+.199*tuck-hip_turn
					thigh_roll = .047+.228*fold
					ankle = .52-.18*fold
				if has_grip_target:
					lock = _mount_foot(i,p)
				shoulder = lerpf(1.35,-.12-.40*side,smoothstep(.0,.74,p))
				elbow = .72+.56*fold
				arm_spread = side*(.15+.161*fold)
				wrist = -.14-.31*fold
			"vault":
				hip = .56+(1.33 if i==0 else .91)*fold
				knee = -.84-(1.21 if i==0 else 1.02)*fold
				ankle = .34
				thigh_roll = .33*fold+side*.174
				hip_yaw = .28*fold
				shoulder = .48 if i==0 else -.61
				elbow = .23 if i==0 else 1.08
				arm_spread = side*(.31 if i==0 else .78)
				wrist = -.42 if i==0 else .14
			"slide":
				hip = 1.56 if i==0 else 2.29
				knee = -.15 if i==0 else -2.58
				ankle = -.53 if i==0 else .43
				thigh_roll = side*(.08 if i==0 else .34)
				shoulder = -.23 if i==0 else .88
				elbow = .36 if i==0 else .75
				arm_spread = side*.57
			"roll":
				hip = 1.05+1.21*fold
				knee = -1.76-.73*fold
				ankle = .33
				shoulder = 1.37-.44*fold
				elbow = 1.16+.91*fold
				arm_spread = side*.27
				thigh_roll = side*.17
				wrist = -.28
		if _slide_release>.0:
			var fwd := UPPER*sin(hip)+LOWER*sin(hip+knee)
			var down := UPPER*cos(hip)+LOWER*cos(hip+knee)
			var initial_fwd := .842 if i==0 else .215
			var from_y := .068 if i==0 else .095
			var toes := lerpf(.84 if i==0 else .14,hip+knee+ankle,stand)
			var pair := _foot_ik(lerpf(initial_fwd,fwd,stand),lerpf(from_y,down,stand))
			hip = pair.x
			knee = pair.y
			ankle = toes-hip-knee
			thigh_roll = lerpf(side*(.08 if i==0 else .34),thigh_roll,stand)
			foot_roll = -thigh_roll-hip_roll
		if lock < 1.:
			var foot_weight := (1.-lock) * (limb_weight if lock <= .0 else 1.)
			_smooth_joint(legs[i],hip,hip_yaw,thigh_roll,foot_weight)
			_smooth_joint(knees[i],knee,0,0,foot_weight)
			_smooth_joint(ankles[i],ankle,0,foot_roll,foot_weight)
		var grip := .0
		if has_grip_target and (hanging or mounting or (key=="vault" and i==0)):
			var lift := _hand_step(i) if hanging else Vector2.ZERO
			var contact := minf(rotate_grip,smoothstep(0.,.094,state_time)) if hanging else 1.
			var press := .0
			if mounting:
				# Keep the last shimmy spacing under load. The free hand
				# recovers first; the supporting palm follows as the foot loads.
				lift.x = _hand_step(i).x
				contact = 1.-_lift_palm(i,p)
				lift.y = .093*sin((1.-contact)*PI)
				press = smoothstep(.035,.286,p)
			protract = (.018+.011*press)*contact
			shrug = (.021+lift.y*.20-.043*press)*contact
			arms[i].position = Vector3(side*.205,.371+shrug,.001-protract)
			grip = _brace(i,side,lift,contact,press)
		else:
			var rest := Vector3(side*.205,.371+shrug,.001-protract)
			if arms[i].position != rest:
				arms[i].position = arms[i].position.lerp(rest,limb_weight)
		if grip < 1.:
			var arm_weight := (1.-grip) * (limb_weight if grip <= .0 else 1.)
			_smooth_joint(arms[i],shoulder,arm_yaw,arm_spread,arm_weight)
			_smooth_joint(elbows[i],elbow,0,-side*.04,arm_weight)
			_smooth_joint(wrists[i],wrist,side*.06,hand_roll,arm_weight)
	if _glance > .001:
		_inspect_watch(_glance)
	if _draw_line > .001 and not has_grip_target:
		_load_cuff(smoothstep(0.,1.,_draw_line))
	# A rising traversal capsule does not describe the ground under a
	# dangling leg. Using its bottom as a floor would lift palms off the lip.
	if key in FLOOR_KEYS and (not mounting or not has_grip_target):
		_ground_clearance(key)
	if worn_skin != "kite" and _rig_fabric != null:
		_rig_fabric.set_shader_parameter("knee_l", _fold_rotation(knees[0]))
		_rig_fabric.set_shader_parameter("knee_r", _fold_rotation(knees[1]))
		_rig_fabric.set_shader_parameter("elbow_l", _fold_rotation(elbows[0]))
		_rig_fabric.set_shader_parameter("elbow_r", _fold_rotation(elbows[1]))
	_surface_hint = false
	has_grip_target = false

# Evaluate a handful of joint-space support points, not a per-vertex CPU skin
# or physics query. The roll changes pivot from shoes to shoulder and back.
func _ground_clearance(key: String) -> void:
	var floor_y := 1.0
	var inclined := _support_normal.y<.999 and key in WALK_KEYS
	var n := global_basis.transposed()*_support_normal if inclined else Vector3.UP
	for i in 2:
		var boot := pelvis.transform*legs[i].transform*knees[i].transform*ankles[i].transform
		var pad := CONTACT_SOLE if key in WALK_KEYS else SOLE_HEIGHT
		var toe := boot*Vector3(0,-pad,-.186)
		var heel := boot*Vector3(0,-pad,.066)
		if inclined:
			floor_y = minf(floor_y,minf(toe.dot(n),heel.dot(n))/n.y)
		else:
			floor_y = minf(floor_y,minf(toe.y,heel.y))
	if key=="roll" or key=="slide" or key=="crouch":
		var body := pelvis.transform*spine.transform
		var skull := body*head.transform
		floor_y = minf(floor_y,(skull*Vector3(.0,.155,.006)).y-.11)
		floor_y = minf(floor_y,(body*Vector3(.0,.351,.052)).y-.17)
		floor_y = minf(floor_y,(body*bag.transform*Vector3(.0,-.190,.063)).y-.059)
		for i in 2:
			var arm := body*arms[i].transform*elbows[i].transform
			var hand := arm*wrists[i].transform
			floor_y = minf(floor_y,arm.origin.y-.055)
			floor_y = minf(floor_y,(hand*Vector3(.0,-.097,.0)).y-.035)
			floor_y = minf(floor_y,(pelvis.transform*legs[i].transform*knees[i].transform).origin.y-.068)
	if floor_y<.0:
		pelvis.position.y -= floor_y
	elif key=="idle" or key=="crouch" or key=="charge":
		pelvis.position.y -= minf(.032,floor_y)

# The camera rig is independent from the hidden full body. Its optical
# scale keeps the sleeves in front of nearby parapets; positions are
# specified at life size, then reduced in all axes about the eye.
func set_first_person(enabled: bool, camera: Camera3D) -> void:
	_view_stale = true
	_first_person = enabled
	if not enabled:
		if is_instance_valid(_view):
			_view.hide()
		if built and _body_stale:
			# F12 pauses in the same input event that reveals this body.
			# Solve the last real contact frame now, without advancing time.
			_progress = _held_progress
			has_grip_target = _held_grip
			_surface_hint = _held_contact
			_was_hinted = true
			set_pose(last_state,smoothed_speed,Vector3(.0,_last_vy,-smoothed_speed),0.)
		return
	if not built or not is_instance_valid(camera): return
	if not is_instance_valid(_view):
		_view = _joint(camera,"CourierHands",Vector3.ZERO)
		_view.scale = Vector3.ONE*.54
		_forearms.clear()
		_gloves.clear()
		for i in 2:
			var fore := _joint(_view,"Sleeve"+str(i),Vector3(0,-.58,-.24))
			var wrist := _joint(fore,"Glove"+str(i),Vector3(0,-.241,0))
			_forearms.append(fore)
			_gloves.append(wrist)
			for source in [elbows[i],wrists[i]]:
				var piece := MeshInstance3D.new()
				piece.name = "ViewGarment"
				piece.mesh = _fitted[source.name]
				piece.material_override = _rig_fabric
				piece.extra_cull_margin = .07
				piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if source == elbows[i]:
					fore.add_child(piece)
				else:
					wrist.add_child(piece)
	elif _view.get_parent() != camera:
		_view.reparent(camera,false)
	_view.show()

func _view_pose(key: String, p: float, dt: float, step: float) -> void:
	if not _first_person or not is_instance_valid(_view): return
	var camera := _view.get_parent() as Camera3D
	if camera == null: return
	_view.visible = camera.current
	if not camera.current:
		_view_stale = true
		return
	var weight := 1.0 if _view_stale else 1.0-exp(-28.0*dt)
	_view_stale = false
	var focus := clampf((smoothed_speed-.6)/8.,0.,1.)
	for i in 2:
		var s := float(i*2-1)
		var cycle := sin(step+PI*i)
		var pump := smoothstep(-.55,.96,cycle)
		var wrist := Vector3(s*.30,-.486+.007*sin(2.*clock),-.268)
		var aim := Vector3(-s*.18,.23,-.96)
		var twist := s*.41
		var curl := -.19
		match key:
			"charge":
				var load_up := smoothstep(0.,1.,p)
				wrist = Vector3(s*(.267+.052*load_up),-.293-.071*load_up-.024*s,-.407+.089*load_up)
				aim = Vector3(-s*.24,.48,-.84)
				twist = s*.72
				curl = -.283
			"dive":
				wrist = Vector3(s*(.306-.078*_landing),-.233+.067*p-.078*_landing-.024*s,-.448+.085*_landing)
				aim = Vector3(-s*.43,.298+.246*_landing,-.89)
				twist = s*1.13
				curl = -.298-.182*_landing
			"walk","run","sprint":
				# Share the body cadence, but let the wrist trail the elbow
				# through the bottom of the arc instead of moving as a block.
				var pickup := .5-.5*s*sin(step-.20)
				var force := _inertia if _fine_motion else 0.
				wrist = Vector3(s*(.306-.066*pump-.012*pickup)+.04*_turn,
						-.463+pump*(.101+.115*focus)+.020*pickup+.008*sin(2.*step),
						-.227-.133*pump-.019*force)
				aim = Vector3(-s*.35,.29+.52*pickup,-.68)
				twist = s*(.33+.42*pickup)
				curl = -.239+.092*s*cos(step-.27)
			"jump","fall","air","airborne":
				var leading := 1.0 if i!=_lead else .0
				var lift := smoothstep(-6.,6.,_travel.y)
				wrist = Vector3(s*(.344-.112*leading*lift),
						-.245+.124*leading*lift-.055*(1.-leading),
						-.37-.057*leading)
				aim = Vector3(-s*.31,.36+.33*lift*leading,-.84)
				twist = s*(.95-.275*_arc)
				wrist.x += s*(.047+.034*leading)*_arc
				wrist.y += (.048*leading-.022)*_arc
				curl += .22*_arc
				if _push_off > 0.0:
					var reach := smoothstep(.0,.17,_push_off)
					wrist = wrist.lerp(Vector3(s*.258,-.148,-.428),reach)
					aim = aim.lerp(Vector3(-s*.2,.55,-.81),reach)
			"hang","ledge","ledge_grab","climb","mantle","vault":
				var vault := key=="vault"
				var supported := key in HANG_KEYS
				var release := _lift_palm(i,p) if not vault and not supported else 0.
				wrist = Vector3(s*.225,-.112,-.341)
				if has_grip_target:
					var step_at := _hand_step(i) if supported else Vector2.ZERO
					if not supported and not vault: step_at.x = _hand_step(i).x
					var world := grip_target+global_basis*Vector3(.213*s+step_at.x,.044+step_at.y,.059)
					var at := camera.to_local(world)
					if at.z<-.10:
						wrist.x = s*clampf(absf(at.x),.156,.315)
						wrist.y = clampf(at.y-.072,-.262,-.027)
						wrist.z = clampf(at.z+.047,-.440,-.303)
				if vault:
					wrist.y -= .25*smoothstep(.44,.96,p)
				elif not supported:
					wrist = wrist.lerp(Vector3(s*.312,-.440,-.287),release)
				if vault and i==1:
					wrist = Vector3(.382,-.241,-.292)
				aim = Vector3(-s*.24,.79-.49*release,-.59-.21*release)
				twist = s*(1.10-.48*release)
				curl = -.80+.49*release
			"wallrun","wallkick":
				var near := _wall*s>.0
				var release := p if key=="wallkick" else .0
				wrist = Vector3(s*(.339+.068*release),-.078+.033*cycle-.219*release,-.392) if near else Vector3(s*.33,-.310+.084*cycle,-.349)
				aim = Vector3(s*.08,.53,-.84)
				twist = s*.69
				curl = -.54 if near else -.15
			"slide","roll":
				var fold := sin(p*PI) if key=="roll" else .0
				wrist = Vector3(s*(.33-.142*fold),-.332+.155*fold-.048*s,-.338)
				aim = Vector3(-s*.55,.37,-.76)
				twist = s*.88
				curl = -.37
		if key == "fall":
			wrist.y -= .048*_landing
			wrist.x += s*.035*_landing
		if not _fine_motion and key in ["walk","run","sprint","jump","fall","charge","dive"]:
			wrist = Vector3(s*.33,-.437,-.27).lerp(wrist,.52)
			twist *= .78
		if _glance > 0. and i == 0:
			wrist = wrist.lerp(Vector3(-.079,-.136,-.352),_glance)
			aim = aim.lerp(Vector3(.81,.51,-.35),_glance)
		if _flight > .001:
			var compression := _pilot.z
			var reach := _pilot.x if _fine_motion else 0.
			wrist = wrist.lerp(Vector3(s*(.46-.116*compression),-.268-.046*s*reach+.033*_pilot.y,-.424+.055*compression),_flight)
			aim = aim.lerp(Vector3(-.26*s+.061*reach,.29+.147*compression,-.91),_flight)
			curl = lerpf(curl,-.07-.23*compression,_flight)
		if i == 0 and _draw_line > .001:
			wrist = wrist.lerp(Vector3(-.333,-.314,-.648),_draw_line)
			aim = aim.lerp(Vector3(.30,.17,-.94),_draw_line)
			twist = lerpf(twist,-.58,_draw_line)
			curl = lerpf(curl,-.04,_draw_line)
		aim = aim.normalized()
		var fore := _forearms[i]
		var outer := Vector3(s*.29,.88,.79).slide(aim).normalized()*s
		var rot := Basis(outer,-aim,outer.cross(-aim)).get_rotation_quaternion()*Quaternion(Vector3.DOWN,s*1.12-twist)
		fore.position = fore.position.lerp(wrist-aim*.241,weight)
		fore.quaternion = fore.quaternion.slerp(rot,weight).normalized()
		_smooth_joint(_gloves[i],curl,0,-s*.057,weight)
		if _glance > .001 and i == 0:
			var face := fore.basis.transposed()*_dial_frame()
			_gloves[i].quaternion = _gloves[i].quaternion.slerp(face.get_rotation_quaternion(),_glance)
