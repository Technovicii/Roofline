extends Node3D
## The warden is a flying recovery tug, not a second runner. Its advance
## is integrated in course metres, so banking, jumps and camera yaw cannot
## fake extra separation. A tiny bounded trail follows the lane actually run.
const LIMIT := 128
const CONTACT := 1.65
const WARNING := 8.0
# Both actors derive their speed from the same road kilometre; unlike
# Engine.time_scale, this preserves fixed collision ticks, audio and input lag.
const CLASSIC_START := 11.2
const STORM_START := 12.8
const CLASSIC_CAP := 20.
const STORM_CAP := 24.
const ENTRY := 32.
const CLASSIC_FLAT := 2432.
const STORM_FLAT := 1952.
const PULSE_TIME := 1.15
const SHIELD_TIME := 1.30
const INSULATED := 4.5
const STAGES := 7
var travelled := -16.0
var speed := 0.0
var gap := 16.0
var stunned := 0.0
var resistance := 0.0
var grace := 0.0
var alert := false
var pressure := 0.0
var relaxed := true
var _trail := PackedFloat32Array()
var _furthest := 0
var _bank := 0.0
var _clock := 0.0
var _spin := 0.0
var _light: StandardMaterial3D
var _hubs: Array[Node3D] = []
var _cube := BoxMesh.new()
var _shell := Node3D.new()
var _prev := Transform3D.IDENTITY

func _ready() -> void:
	name = "Gannet"
	add_child(_shell)
	_trail.resize(LIMIT)
	var onyx := _surface(Color("182431"),.47)
	var enamel := _surface(Color("d6d8c8"),.27)
	var red := _surface(Color("ba3d27"),.33)
	var gold := _surface(Color("eb913a"),.32)
	var glass := _surface(Color("0b1a29"),.71)
	_light = _surface(Color("ff553d"),.19)
	_light.emission_enabled = true
	_light.emission = Color("ff432c")
	_light.emission_energy_multiplier = 2.35
	# Folded stabilisers and two shrouded ducted fans. Each shroud is
	# concentric with the fan but remains stationary around the hub.
	var torus := TorusMesh.new()
	torus.inner_radius = .39
	torus.outer_radius = .47
	torus.rings = 32
	torus.ring_segments = 8
	for s: int in [-1,1]:
		var fan := Node3D.new()
		fan.position = Vector3(s*.95,.1,.03)
		fan.rotation.x = .48
		_shell.add_child(fan)
		_piece(fan,torus,Vector3.ZERO,Vector3.ONE,enamel)
		_piece(fan,torus,Vector3(0,.025,0),Vector3(.902,.72,.902),_light)
		_piece(fan,_cube,Vector3.ZERO,Vector3(.18,.25,.18),red)
		var hub := Node3D.new()
		fan.add_child(hub)
		_hubs.append(hub)
		for j in 3:
			_piece(hub,_cube,Vector3.ZERO,Vector3(.079,.029,.737),onyx,Vector3(.034,PI*j/3.,.09))
		_piece(_shell,_cube,Vector3(s*.51,.05,.024),Vector3(.72,.13,.28),onyx,Vector3(0,0,s*.22))
		_piece(_shell,_cube,Vector3(s*.43,.08,.55),Vector3(.086,.58,.42),red,Vector3(.38,0,-.46*s))
		_piece(_shell,_cube,Vector3(s*.38,.004,-.18),Vector3(.146,.16,.51),gold,Vector3(.16,0,0))
		_piece(_shell,_cube,Vector3(s*.39,.05,-.45),Vector3(.082,.077,.069),_light)
	_piece(_shell,_cube,Vector3(0,.02,0),Vector3(.75,.50,1.05),onyx)
	_piece(_shell,_cube,Vector3(0,.20,.01),Vector3(.76,.22,1.04),red,Vector3(-.105,0,0))
	_piece(_shell,_cube,Vector3(0,.32,.12),Vector3(.38,.095,.60),enamel,Vector3(-.105,0,0))
	_piece(_shell,_cube,Vector3(0,-.12,-.36),Vector3(.69,.21,.47),enamel,Vector3(.10,0,0))
	_piece(_shell,_cube,Vector3(0,.035,-.59),Vector3(.70,.26,.16),glass)
	_piece(_shell,_cube,Vector3(0,.041,-.677),Vector3(.55,.061,.017),_light)
	_piece(_shell,_cube,Vector3(0,-.27,.17),Vector3(.39,.14,.48),red)
	reset(false)

func _surface(c: Color,m: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.metallic = m
	mat.roughness = .40
	return mat

func _piece(parent: Node,mesh: Mesh,p: Vector3,s: Vector3,surf: Material,rot := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = surf
	n.transform = Transform3D(Basis.from_euler(rot).scaled_local(s),p)
	parent.add_child(n)

func reset(hard: bool) -> void:
	relaxed = not hard
	_trail.fill(0.0)
	_furthest = 0
	gap = 12.5 if hard else 16.0
	travelled = -gap
	stunned = 0.0
	resistance = 0.0
	grace = 0.0
	speed = 0.0
	alert = false
	pressure = 0.0
	_clock = 0
	_spin = 0.0
	_bank = 0
	position = Vector3(0,3.7,gap)
	rotation = Vector3.ZERO
	_tint(false)
	_prev = transform
	_shell.transform = Transform3D.IDENTITY
	reset_physics_interpolation()

func _process(_dt: float) -> void:
	if get_tree().paused: return
	var t := clampf(Engine.get_physics_interpolation_fraction(),0.,1.)
	_shell.transform = transform.affine_inverse()*_prev.interpolate_with(transform,t)

func _tint(cold: bool) -> void:
	var c := Color("6aeaf5") if cold else Color("ff432c")
	_light.albedo_color = c
	_light.emission = c

func jam(seconds: float) -> bool:
	# No additive stun stacking. A decoy bought while the fans are still
	# insulated can only buy points. A shield has its own emergency grace.
	if resistance>0.: return false
	stunned = clampf(seconds,0.,PULSE_TIME)
	if stunned<=0.: return false
	resistance = INSULATED
	_tint(true)
	return true

static func ramp(metres: float,hard: bool) -> float:
	# Front loaded and continuous; no sudden speed change at a gate and no
	# long wait to feel the first increase after the opening gap.
	var progress := clampf((metres-ENTRY)/((STORM_FLAT if hard else CLASSIC_FLAT)-ENTRY),0.,1.)
	return progress*(1.68-.68*progress)

static func pace(metres: float,hard: bool) -> float:
	return lerpf(STORM_START,STORM_CAP,ramp(metres,true)) if hard else lerpf(CLASSIC_START,CLASSIC_CAP,ramp(metres,false))

static func stage(metres: float,hard: bool) -> int:
	return 1+mini(STAGES-1,floori((STAGES-1)*ramp(metres,hard)+.00001))

func warning_range() -> float:
	# At top speed an eight-metre light would flash too late to help.
	return maxf(WARNING,minf(15.05,CONTACT+speed*.56))

func advance(dt: float,metres: float,x: float,base: int,reduced: bool,course_speed := -1.) -> bool:
	_clock += dt
	_prev = transform
	var index := floori(metres)
	if index>_furthest:
		for j in range(_furthest+1,index+1): _trail[j%LIMIT] = x
		_furthest = index
	resistance = maxf(0.,resistance-dt)
	if stunned>0.0:
		stunned = maxf(0.0,stunned-dt)
		if stunned<=0.0: _tint(false)
	grace = maxf(0.0,grace-dt)
	# A clean runner always has a sustainable line. The drone settles closer
	# at high speed: losing a second now matters. It is still a physical
	# pursuer, not an imposed timer or an instant penalty on each mistake.
	var progress := ramp(metres,not relaxed)
	var cruise := course_speed if course_speed>0. else pace(metres,not relaxed)
	var trailing := lerpf(19.,18.6,progress) if relaxed else lerpf(16.,17.5,progress)
	var slack := lerpf(1.75,1.55,progress) if relaxed else lerpf(1.42,1.35,progress)
	var target := cruise+clampf((gap-trailing)*.49,-slack,1.6)
	# A pulse now costs the tug a fraction of its pace, never a dead stop.
	# Do not throttle it for a full second when the runner is already safe.
	if stunned>0.0:
		var relief := lerpf(.23 if relaxed else .185,.065,smoothstep(4.,trailing+5.,gap))
		target = minf(target,cruise*(1.-relief))
	speed = move_toward(speed,minf(25.,target),dt*(21.0 if stunned>0. else 17.0))
	if grace>0.0:
		# Only a shield or belay protects a contact. A pulse alone must
		# never let a stationary runner survive a real collision.
		speed = minf(speed,maxf(0.,metres-travelled-1.40)/maxf(dt,.00001))
	travelled += speed*dt
	gap = metres-travelled
	# Two thresholds stop a fluctuating lane change from retriggering the
	# warning sound, and a clean full-speed run never pins the red lights.
	alert = gap<warning_range()+(.74 if alert else 0.) and grace==0.0
	pressure = (1.-smoothstep(CONTACT,21.,gap))*(.14 if stunned>0.0 else 1.)
	var chase := maxi(0,floori(travelled))
	var lane := lerpf(_trail[chase%LIMIT],_trail[(chase+1)%LIMIT],fposmod(travelled,1.))
	if gap<6.: lane = lerpf(x,lane,smoothstep(CONTACT,6.,gap))
	var step := clampf(lane-position.x,-dt*15.4,dt*15.4)
	position.x += step
	position.z = base-travelled
	position.y = 4.24+(.0 if reduced else .13*sin(_clock*3.7))
	if gap<4.0: position.y -= (1.-smoothstep(1.6,4.,gap))*.48
	_bank = lerpf(_bank,-step*2.,minf(1.,dt*5.))
	rotation.z = 0. if reduced else _bank
	rotation.x = -.045 if stunned>.0 else -.12
	if not reduced:
		_spin = fmod(_spin+dt*(3.+speed*1.89),TAU)
		for j in _hubs.size(): _hubs[j].rotation.y = _spin*(1 if j else -1)
	if absf(position.z-_prev.origin.z)>2.: _prev = transform
	return gap<=CONTACT and grace==0.0
