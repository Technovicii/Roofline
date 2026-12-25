extends Node
## A shift meal on the public cable. Neither the street nor the north
## tenement is gated. The meal only departs when a runner has launched
## from the car, caught the updraft and physically reached the north roof.
## There is no time limit. The service boxes recover a missed second jump.
const ROOF := AABB(Vector3(-134.45,4.57,-155.82),Vector3(4.9,.42,10.99))
const APRON := AABB(Vector3(-135.76,9.33,-168.20),Vector3(10.,.42,4.37))
const NORTH := AABB(Vector3(-135.63,11.81,-177.95),Vector3(7.29,.43,7.12))
const STREET := AABB(Vector3(-150.7,-1.,-181.),Vector3(42.8,22.,50.))
const END := Vector3(-137.08,15.69,-174.08)
const RIDE_SECONDS := 3.87

var pilot: CharacterBody3D
var director: Node
var started := false
var raised := false
var ordered := false
var rolling := false
var served := false
var missed := false
var elapsed := 0.
var _last := Vector3.INF
var _origin:Vector3
var _basket:Node3D
var _idle:Node3D
var _waiting:Node3D
var _received:Node3D
var _bowls:Node3D

func place(stage:Node3D,moving:Dictionary) -> void:
	name="NightMeal"
	_basket=moving.get("Moving_HotMeal")
	_idle=moving.get("Moving_MealIdle")
	_waiting=moving.get("Moving_MealReady")
	_received=moving.get("Moving_MealServed")
	_bowls=moving.get("Moving_MealBowls")
	if not _basket or not _idle or not _waiting or not _received:
		queue_free()
		return
	_origin=_basket.position
	_waiting.hide()
	_received.hide()
	if _bowls:_bowls.hide()
	var scene:=stage.get_parent()
	if scene and scene.has_method("travel"):
		director=scene
		pilot=director.get("p") as CharacterBody3D
	process_physics_priority=15
	stage.add_child(self)

func _clear() -> void:
	if ordered:
		_idle.show()
		_waiting.hide()
	started=false
	raised=false
	ordered=false
	missed=false

func _physics_process(dt:float)->void:
	if served or not is_instance_valid(pilot):return
	if director and director.get("flow")!="play":return
	if rolling:
		elapsed=minf(elapsed+dt,RIDE_SECONDS)
		var still:=director!=null and director.has_method("reduce_motion") and bool(director.call("reduce_motion"))
		var weight:=smoothstep(0.,RIDE_SECONDS,elapsed)
		_basket.position=_origin.lerp(END,weight)
		_basket.rotation.x=0. if still else sin(weight*PI)*sin(weight*TAU*2.)*.059
		if elapsed>=RIDE_SECONDS:
			_basket.position=END
			_basket.rotation.x=0.
			rolling=false
			served=true
			_waiting.hide()
			_received.show()
			if _bowls:_bowls.show()
			set_physics_process(false)
		return
	var foot:=pilot.global_position
	if not STREET.has_point(foot):
		if started or raised or ordered:_clear()
		_last=Vector3.INF
		return
	if _last.is_finite() and _last.distance_squared_to(foot)>2.89:_clear()
	_last=foot
	var grounded:bool=pilot.is_on_floor() and pilot.get("state") not in ["hang","climb","vault","wallrun"]
	if ordered:
		if not grounded:return
		if foot.y<1.49:missed=true
		if NORTH.has_point(foot):
			rolling=true
		return
	if not started:
		if grounded and ROOF.has_point(foot):started=true
		return
	if foot.y<4.41:
		started=false
		raised=false
		return
	if not grounded:
		if absf(foot.x+132.)<5.28 and absf(foot.z+160.98)<5.28 and pilot.get("glide").lifting:
			raised=true
		return
	if ROOF.has_point(foot):
		raised=false
		return
	if raised and (APRON.has_point(foot) or NORTH.has_point(foot)):
		ordered=true
		rolling=NORTH.has_point(foot)
		_idle.hide()
		_waiting.show()
	else:_clear()
