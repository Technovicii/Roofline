extends Node
## 海心台 • A two-note bridge ornament. A jump through the north hoop
## lights the lower sectors and points out a wooden pier; a controlled
## glide landing fills in both crowns. No saves or mandatory objective.
## Never drives movement, timestamps, or the task state machine.
const RIM_Z:=149.28
const HEIGHT:=27.46
const HOLE:=2.97
const VISTA:=Vector3(0.,2.85,115.)
const HOLD:=.095
enum Phase { REST, TAKEOFF, CROSS, LANDING, LIT }
var phase:int=Phase.REST
var _story:Node
var _runner:CharacterBody3D
var _lights:Array[MeshInstance3D]=[]
var _last:=Vector3.INF
var _flight:=false
var _landing:=0.
var _fade:=0.

func bind(port: Node3D, stage: Node3D)->void:
	_story=stage.get_parent()
	set_physics_process(false)
	for i in 4:
		var strip:=port.find_child("SoundingLamp_%d"%i,true,false) as MeshInstance3D
		if not is_instance_valid(strip):return
		strip.hide()
		strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lights.append(strip)
	if not is_instance_valid(_story) or not _story.has_method("feet_planted"):return
	_runner=_story.get("p")
	if is_instance_valid(_runner):set_physics_process(true)

static func crosses(previous: Vector3, at: Vector3) -> bool:
	# Interpolate the runner's centre at the arch plane. No circle shortcut
	# based on distance alone: standing below, or leaving south, never fires.
	if previous.z<RIM_Z or at.z>=RIM_Z or previous.distance_squared_to(at)>2.56:return false
	var t:float=(previous.z-RIM_Z)/(previous.z-at.z)
	var body:=previous.lerp(at,t)+Vector3.UP*.94
	return Vector2(body.x,body.y-HEIGHT).length_squared()<=HOLE*HOLE

func _clear_attempt()->void:
	phase=Phase.REST
	_flight=false
	_landing=0.
	for lamp in _lights:lamp.hide()

func _physics_process(dt: float)->void:
	if not is_instance_valid(_runner) or not is_instance_valid(_story):
		set_physics_process(false)
		return
	if _story.get("flow")!="play":return
	if phase==Phase.LIT:
		_fade+=dt
		if _fade>.089:_lights[2].show()
		if _fade>.192:
			_lights[3].show()
			set_physics_process(false)
		return
	var here:=_runner.global_position
	var prev:=_last
	_last=here
	if phase==Phase.REST:
		if absf(here.x)<4.72 and here.z>RIM_Z and here.z<156.96 and absf(here.y-24.)<.16 and _runner.is_on_floor():
			phase=Phase.TAKEOFF
		return
	# Changes of district, retries or a fall can't count as one crossing.
	if prev.distance_squared_to(here)>2.56 or here.y<2.52 or absf(here.x)>9.0 or here.z>157. or here.z<108.:
		_clear_attempt()
		return
	if phase==Phase.TAKEOFF:
		if _runner.is_on_floor() and absf(here.y-24.)>.16:
			_clear_attempt()
		elif here.z<RIM_Z:
			if _runner.is_on_floor() or not crosses(prev,here):
				_clear_attempt()
			else:
				phase=Phase.CROSS
				_lights[0].show()
				_lights[1].show()
		return
	if phase==Phase.CROSS and not _runner.is_on_floor():
		_flight=_flight or bool(_runner.get("glide").active)
		if here.z>RIM_Z+.35:_clear_attempt()
		return
	var offset:=here-VISTA
	if not _flight or not _runner.is_on_floor() or absf(offset.y)>.18 or absf(offset.x)>6.3 or absf(offset.z)>5.37:
		_clear_attempt()
		return
	phase=Phase.LANDING
	_landing+=dt
	if _landing>=HOLD:
		phase=Phase.LIT
		if _story.has_method("reduce_motion") and _story.call("reduce_motion"):
			_lights[2].show()
			_lights[3].show()
			set_physics_process(false)
