extends Node
## A roof worker's shift clock, not a quest. It has no timer, prize,
## save data or collision side effects. Catching a ledge, slowing down and
## pausing to read the map do not break a successful climb.
##
## The face flips only after crossing the actual wall / low pipe and
## touching each rising work surface on the same uninterrupted ascent.
## The ordinary stair remains a fully usable public entrance.
const EAST_LANDINGS: Array[AABB] = [
	AABB(Vector3(153.181,3.60,8.658),Vector3(6.731,.38,6.393)),
	AABB(Vector3(153.252,4.936,14.989),Vector3(4.149,.38,4.151)),
	AABB(Vector3(149.101,6.38,14.862),Vector3(3.778,.38,4.423)),
	AABB(Vector3(137.63,8.01,13.458),Vector3(9.223,.38,6.414))
]
const WEST_LANDINGS: Array[AABB] = [
	AABB(Vector3(-134.821,4.957,30.949),Vector3(4.254,.38,4.316)),
	AABB(Vector3(-134.656,6.449,28.006),Vector3(3.924,.38,3.256)),
	AABB(Vector3(-134.812,8.04,25.008),Vector3(4.236,.38,3.402)),
	AABB(Vector3(-136.34,10.01,20.651),Vector3(7.703,.38,4.343))
]
const WEST_GALLERY := AABB(Vector3(-140.29,4.23,36.632),Vector3(10.931,.38,6.257))
const MAX_STEP := 1.7
const WAIT := -1
const COMPLETE := 4
var pilot: CharacterBody3D
var director: Node
var east := false
var progress := WAIT
var phase := 0.
var strikes := 0
var _armed := false
var _last := Vector3.INF
var _fanfold: Node3D
var _punched: Node3D
var _axis: Vector3
var _landings:Array[AABB]

func place(stage:Node3D, moving:Dictionary, side:String) -> void:
	name = side+"Punch"
	east = side=="East"
	_fanfold = moving.get("Moving_"+side+"Wait")
	_punched = moving.get("Moving_"+side+"In")
	if _fanfold==null or _punched==null:
		queue_free()
		return
	# Positive Blender Z rotations correspond to Godot positive Y.
	_axis = Basis(Vector3.UP,PI*.5-.317 if east else -.511)*Vector3.RIGHT
	_landings = EAST_LANDINGS if east else WEST_LANDINGS
	_face(0.)
	process_physics_priority = 14
	stage.add_child(self)
	var parent := stage.get_parent()
	if parent and parent.has_method("travel"):
		director = parent
		pilot = director.get("p") as CharacterBody3D

func _face(f:float) -> void:
	phase = clampf(f,0.,1.)
	var stamped:=phase>=.5
	_fanfold.visible = not stamped
	_punched.visible = stamped
	var panel:=_punched if stamped else _fanfold
	# Two thin, opaque slats replace each other edge-on, like a split-flap
	# indicator. No material swaps, fading letters or duplicate front plane.
	panel.basis = Basis(_axis,PI*(phase-1. if stamped else phase))

func _drop() -> void:
	_armed = false
	if progress!=COMPLETE:progress=WAIT

func _physics_process(dt:float) -> void:
	if not is_instance_valid(pilot):return
	if director and director.get("flow")!="play":return
	var goal:=1. if progress==COMPLETE else 0.
	if phase!=goal:
		var still:bool=director!=null and director.has_method("reduce_motion") and bool(director.call("reduce_motion"))
		_face(goal if still else move_toward(phase,goal,dt*3.71))
	var feet:=pilot.global_position
	if _last.is_finite() and feet.distance_squared_to(_last)>MAX_STEP*MAX_STEP:_drop()
	_last=feet
	# Far from these rooms there is no state query or transform to update.
	var outside:bool=feet.x<137.55 or feet.x>160.23
	if not east:outside=feet.x< -145.28 or feet.x> -128.51
	if outside or feet.y<3.13 or feet.z<8.29 or feet.z>43.23:
		_drop()
		return
	var transit:=feet.z<10.08 and feet.y<7.77 if east else absf(feet.z-39.671)<2.113 and absf(feet.y-4.42)<.18
	var gate:=149.51 if east else -139.47
	if transit and feet.x>=gate-(4.5 if east else 4.194) and feet.x<gate+.71 and pilot.velocity.x>2.:
		if pilot.get("state")==("wallrun" if east else "slide"):
			if feet.x<gate-(1.07 if east else .196):
				_armed=true
			elif _armed and feet.x>=gate:
				progress=0
				_armed=false
				return
	if _armed and (not transit or feet.x>gate+.72 or pilot.velocity.x< -1.):_armed=false
	if progress<0 or progress>=COMPLETE or not pilot.is_on_floor():return
	if pilot.get("state") in ["hang","vault","climb","wallrun"]:return
	if _landings[progress].has_point(feet):
		progress+=1
		if progress==COMPLETE:strikes+=1
	elif progress>0:
		if not _landings[progress-1].has_point(feet):_drop()
	elif east or not WEST_GALLERY.has_point(feet):_drop()
