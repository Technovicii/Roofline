extends StaticBody3D
## Postal dispatch. The mail-room master switch already exists in the save
## (station, job 2, contact A). Do not gate it on the separate station lamp
## contact, general power, the dining car or necessarily speaking to anyone.
## Only this walkable surface moves. No velocity boost, jump assist, route
## trigger, collision toggles or player transform writes.
const TREAD_PITCH := 1.15
const METRES_PER_SECOND := 5.6
var powered := false
var phase := 0.
var motor_lamps: Node3D
var webbing: Node3D
var _rest := 0.
var _director: Node
var _pilot: Node3D
var _quiet := false

func install(stage: Node3D, support: CollisionShape3D, ring: Node3D) -> void:
	name = "PostalBelt"
	set_meta(&"v64_footstep",1)
	process_physics_priority = -12
	stage.add_child(self)
	# Keep the stage pool immutable. One owner, one planar contact velocity.
	global_transform = support.global_transform
	support.reparent(self,false)
	support.transform = Transform3D.IDENTITY
	motor_lamps = ring.find_child("Moving_PostalLamp",true,false)
	webbing = ring.find_child("Moving_PostalTread",true,false)
	if motor_lamps:
		motor_lamps.set_meta(&"v64_mutable",true)
		motor_lamps.hide()
	if webbing:
		webbing.set_meta(&"v64_mutable",true)
		_rest = webbing.position.z
	var parent:=stage.get_parent()
	if parent and parent.has_method("travel"):
		_director=parent
		_pilot=parent.get("p") as Node3D
		# On a return trip the director validates saved footholds while
		# the loading screen is still up. Restore contact motion first.
		if parent.get("current")==2:_read_switch()
	else:
		set_physics_process(false)

func _read_switch() -> void:
	if (int(_director.get("marks")[2][2])&1)==0:return
	powered=true
	constant_linear_velocity=Vector3.FORWARD*METRES_PER_SECOND
	if motor_lamps:motor_lamps.show()

func _physics_process(dt:float) -> void:
	if not _director or _director.get("flow")!="play" or _director.get("current")!=2:return
	if not powered:
		_read_switch()
		if not powered:return
	# A passenger continues to travel in comfort mode; only the cosmetic
	# strips are at rest. Physics, the lamps and the buffer are unchanged.
	if not webbing or not _pilot:return
	if _pilot.global_position.distance_squared_to(global_position)>9216.:return
	var quiet:bool=_director.has_method("reduce_motion") and _director.call("reduce_motion")
	if quiet:
		if not _quiet:webbing.position.z=_rest
		_quiet=true
		return
	_quiet=false
	phase=fposmod(phase+dt*METRES_PER_SECOND,TREAD_PITCH)
	webbing.position.z=_rest-phase
