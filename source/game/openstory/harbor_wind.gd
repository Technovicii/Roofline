extends Node
## One breeze drives the west kites and the open-ended weather vanes.
## The rigid visual pivots never affect the pilot, camera or the thermal.
## Reduced motion parks them in place, including on settings-panel resume.
const FULL_SQ := 84. * 84.
const STILL_SQ := 164. * 164.
var _host: Node
var _pilot: CharacterBody3D
var _mounts: Array[Node3D]=[]
var _bias := PackedFloat32Array()
var _anchors := PackedVector3Array()
var _wake := PackedVector2Array()
var _kites := 0
var _phase := 0.
var _active := 0

func bind(port: Node3D, stage: Node3D) -> void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	_host=stage.get_parent()
	if is_instance_valid(_host) and _host.has_method("feet_planted"):
		_pilot=_host.get("p") as CharacterBody3D
	for reel in port.find_children("KiteReel_*","Node3D",true,false):
		_add(reel,float(_kites)*.66)
		_kites+=1
	for sleeve in port.find_children("Sleeve_*","Node3D",true,false):
		_add(sleeve,0.)
	_sync()

func _add(mount:Node3D, lag:float) -> void:
	var pos:=mount.global_position
	_mounts.append(mount)
	_anchors.append(pos)
	_bias.append(pos.x*.035+pos.z*.026-lag)
	_wake.append(Vector2.ZERO)

func _sync() -> void:
	var park:=not is_instance_valid(_host) or (_host.has_method("reduce_motion") and bool(_host.call("reduce_motion")))
	set_process(not park and not _mounts.is_empty())

func _notification(what: int) -> void:
	if what==NOTIFICATION_UNPAUSED and is_inside_tree() and is_instance_valid(_host):
		_sync()

func _process(delta:float) -> void:
	var cam:=get_viewport().get_camera_3d()
	if not is_instance_valid(cam):return
	var eye:=cam.global_position
	var dt:=minf(delta,.1)
	_phase=fmod(_phase+dt,TAU*100.)
	var runner:=Vector3.INF
	var slip:=Vector2.ZERO
	if is_instance_valid(_pilot):
		runner=_pilot.global_position+Vector3.UP*1.28
		var trace:=Vector2(_pilot.velocity.x,_pilot.velocity.z)
		var rate:=trace.length()
		if rate>4.2:
			slip=(trace/rate)*smoothstep(4.2,11.,rate)
	var gain:=1.-exp(-dt*4.25)
	var now:=0
	for i in _mounts.size():
		var mark:=_anchors[i]
		var d2:=mark.distance_squared_to(eye)
		if d2>=STILL_SQ:
			if (_active & (1<<i))!=0:
				_mounts[i].rotation=Vector3.ZERO
				_wake[i]=Vector2.ZERO
			continue
		now|=1<<i
		var effect:=1.-smoothstep(FULL_SQ,STILL_SQ,d2)
		var wash:=slip*(1.-smoothstep(10.,136.,mark.distance_squared_to(runner)))
		var flurry:=_wake[i].lerp(wash,gain)
		_wake[i]=flurry
		var t:=_phase+_bias[i]
		var slow:=sin(.81*t)+.36*sin(1.72*t+.46)
		var roll:=cos(1.21*t+.35)
		var sway:=sin(.46*t+1.75)
		var r: Vector3
		if i<_kites:
			r=Vector3(.046*slow-.034*flurry.y,.044*roll+.033*sway,.064*sway+.013*roll+.061*flurry.x)
		else:
			r=Vector3(.052*roll-.123*flurry.y,.141*sway+.048*roll+.18*(flurry.x-flurry.y),.047*slow+.114*flurry.x)
		_mounts[i].rotation=r*effect
	_active=now
