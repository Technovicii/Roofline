extends Node
## 双叶台 · The fishmongers' mechanical vane. Two signed metal leaves
## respond independently to an uninterrupted flight from opposite bearings.
## A local landmark, not a quest, collectible, cutscene, or save flag.
enum Leaf { LANTERN, WINCH }
const VANE_ORIGIN := Vector3(46.92,-.364,-118.92)
const OPEN_ANGLE := 1.866
const RISE_SECONDS := .735
var lifted := 0
var _story: Node
var _pilot: CharacterBody3D
var _foils: Array[Node3D] = []
var _fires: Array[MeshInstance3D] = []
var _progress := PackedFloat32Array([0.,0.])
var _opening := 0
var _pending := -1
var _landings := 0
var _departure := Vector3.ZERO
var _last := Vector3.ZERO
var _remaining := 0.
var _grounded := 0.

func bind(port: Node3D, stage: Node3D) -> void:
	set_physics_process(false)
	_story=stage.get_parent()
	for i in 2:
		var vane:=port.find_child("WindTally_%d"%i,true,false) as Node3D
		var lamp:=port.find_child("WindGlass_%d"%i,true,false) as MeshInstance3D
		if not is_instance_valid(vane) or not is_instance_valid(lamp):return
		lamp.hide()
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_foils.append(vane)
		_fires.append(lamp)
	if not is_instance_valid(_story) or not _story.has_method("feet_planted"):return
	_pilot=_story.get("p")
	if is_instance_valid(_pilot) and _pilot.has_signal("action_performed"):
		_pilot.connect("action_performed",_on_action)

static func bearing(point: Vector3) -> int:
	# The flight receipt starts at deployment (about 4m after the jump),
	# not when the shoes leave the ground. Both a ledge drop and a normal
	# running jump are accepted. No perfectly centered takeoff required.
	if point.x>=103.8 and point.x<129.9 and point.z> -173.7 and point.z< -136.3 and point.y>=13.45 and point.y<17.7:
		return Leaf.LANTERN
	if point.x>=106.5 and point.x<127. and point.z> -125. and point.z< -103.1 and point.y>=18.23 and point.y<22.4:
		return Leaf.WINCH
	return -1

static func on_timber(point: Vector3) -> bool:
	var delta:=point-VANE_ORIGIN
	return absf(delta.x)<3.105 and absf(delta.z)<5.74 and absf(delta.y)<.082

func _on_action(label: String) -> void:
	if label!="开翼" or lifted==3 or not is_instance_valid(_pilot):return
	if not is_instance_valid(_story) or _story.get("flow")!="play":return
	_departure=_pilot.global_position
	var from:=bearing(_departure)
	if from<0 or (lifted & (1<<from))!=0:return
	_pending=from
	_last=_departure
	_landings=int(_pilot.get("glide").last_landing.get("count",0))
	_remaining=14.
	_grounded=0.
	set_physics_process(true)

func _watch(dt: float) -> void:
	var here:=_pilot.global_position
	_remaining-=dt
	if _remaining<=0. or _last.distance_squared_to(here)>2.56 or here.y< -1. or here.z> -100.5 or here.x<41.:
		_pending=-1
		return
	_last=here
	if not _pilot.is_on_floor():return
	if not on_timber(here):
		_pending=-1
		return
	_grounded+=dt
	if _grounded>.28:
		_pending=-1
		return
	# Only a stable, distinct landing recorded by the built-in wing counts.
	# Folding before touchdown still works; falling into the water, resetting,
	# crossing by foot, or touching the ramp first never awards a leaf.
	var card: Dictionary=_pilot.get("glide").last_landing
	if int(card.get("count",0))<=_landings:return
	var start: Vector3=card.get("from",Vector3.INF)
	var end: Vector3=card.get("to",Vector3.INF)
	if start.distance_squared_to(_departure)<.5 and on_timber(end) and float(card.get("metres",0.))>=39.:
		var flag:=1<<_pending
		lifted|=flag
		_opening|=flag
		_fires[_pending].show()
	_pending=-1

func _animate(dt: float) -> void:
	var quiet:bool=_story.has_method("reduce_motion") and bool(_story.call("reduce_motion"))
	for i in 2:
		var bit:=1<<i
		if (_opening & bit)==0:continue
		var t:=1. if quiet else minf(1.,_progress[i]+dt/RISE_SECONDS)
		_progress[i]=t
		var ease:=t*t*(3.-2.*t)
		# The leaf turns about its integral bronze gudgeon, clear of the
		# water and of the seaward flight corridor. No tween owns gameplay.
		_foils[i].rotation.x=(OPEN_ANGLE*ease+.078*sin(t*TAU)*sin(t*PI))*(1. if i==0 else -1.)
		if t>=1.:_opening&=~bit

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_story) or not is_instance_valid(_pilot):
		set_physics_process(false)
		return
	if _story.get("flow")!="play":return
	if _pending>=0:_watch(dt)
	if _opening!=0:_animate(dt)
	if _pending<0 and _opening==0:set_physics_process(false)
