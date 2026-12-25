extends Node
## Seven is a dispatch consequence, not a magic vehicle. No player positions
## are read or written by this controller. Only the final berth is solid.
const PORT:=Vector3(18.,0.,-131.27)
const OUTER:=Vector3(71.,0.,-184.)
const STRAIGHT:=36.73
const RADIUS:=16.
const RUN_IN:=37.
const LENGTH:=STRAIGHT+PI*RADIUS*.5+RUN_IN
const TRAVEL:=16.8
const SPINUP:=2.
const SLOW:=4.
const HOLD:=.32
const FIRST_LAMP:=.09
const SPEED:=LENGTH/(TRAVEL-(SPINUP+SLOW)*.5)
enum Phase { WAITING, APPROACH, MOORED }
var phase:int=Phase.WAITING
var _age:=0.
var _armed:=false
var _signal:MeshInstance3D
var _hull:MeshInstance3D
var _wake:MeshInstance3D
var _gate:MeshInstance3D
var _ramp:MeshInstance3D
var _lights:Array[MeshInstance3D]=[]
var _main:Node
var _shape:Array=[]
var _bars:Array=[]
var _map:Array=[]
var _signal_reply:=Callable()

func bind(port:Node3D,w:Node3D,shapes:Array,gates:Array,panels:Array)->void:
	_main=w.get_parent()
	_hull=port.find_child("FerrySeven",true,false)
	_wake=port.find_child("FerryWake",true,false)
	_signal=port.find_child("Power0_LastLight",true,false)
	_gate=port.find_child("FerryGate",true,false)
	_ramp=port.find_child("FerryGangway",true,false)
	if not is_instance_valid(_hull) or not is_instance_valid(_signal):
		set_process(false)
		return
	for i in 5:
		_lights.append(port.find_child("PilotLight_%d"%i,true,false))
	_shape=shapes
	_bars=gates
	_map=panels
	_signal.visibility_changed.connect(_trigger)
	_wait_offshore()
	if _signal.visible: _dock()
	get_tree().process_frame.connect(_arm,CONNECT_ONE_SHOT)

func _arm()->void:
	_armed=true

func _reduced()->bool:
	return is_instance_valid(_main) and _main.has_method("reduce_motion") and bool(_main.call("reduce_motion"))

func _landing(open:bool)->void:
	_ramp.visible=open
	_gate.visible=not open
	for shape in _shape: shape.set_deferred("disabled",not open)
	for gate in _bars: gate.set_deferred("disabled",open)
	for panel in _map: panel.show=open

func _wait_offshore()->void:
	_signal_reply=Callable()
	phase=Phase.WAITING
	_age=0.
	_landing(false)
	_hull.position=OUTER
	_hull.rotation=Vector3(0.,PI*.5,0.)
	_wake.hide()
	for lamp in _lights:lamp.hide()
	set_process(false)

func _dock()->void:
	phase=Phase.MOORED
	_age=HOLD+TRAVEL
	_hull.rotation=Vector3.ZERO
	_hull.position=PORT
	_wake.hide()
	_landing(true)
	for lamp in _lights:lamp.show()
	set_process(_signal_reply.is_valid())

# Bind only on the first live signature; saved berths have no pending sound.
func defer_reply(play_reply:Callable)->bool:
	if phase!=Phase.APPROACH or _age>=FIRST_LAMP:return false
	_signal_reply=play_reply
	return true

func _play_reply()->void:
	if not _signal_reply.is_valid():return
	var play_now:=_signal_reply
	_signal_reply=Callable()
	play_now.call()

func _trigger()->void:
	if not _signal.visible:
		if phase!=Phase.WAITING:_wait_offshore()
		return
	if phase!=Phase.WAITING:return
	# A previously cleared district loads directly into the settled state.
	if not _armed or _reduced() or (_main.has_method("reduce_motion") and _main.get("flow")=="loading"):
		_dock()
		return
	phase=Phase.APPROACH
	_age=0.
	set_process(true)

static func arc_distance(t:float)->float:
	if t<=0.:return 0.
	if t>=TRAVEL:return LENGTH
	if t<SPINUP:return SPEED*t*t/(2.*SPINUP)
	if t<=TRAVEL-SLOW:return SPEED*(t-.5*SPINUP)
	return LENGTH-SPEED*(TRAVEL-t)*(TRAVEL-t)/(2.*SLOW)

static func berth_basis(metres:float)->Transform3D:
	# Tangency-matched line, quarter circle, line. No corner yaw snap.
	var t:=clampf(metres,0.,LENGTH)
	if t<STRAIGHT:
		return Transform3D(Basis(Vector3.UP,PI*.5),OUTER+Vector3.BACK*t)
	var a:=(t-STRAIGHT)/RADIUS
	if a<PI*.5:
		var pos:=Vector3(55.+RADIUS*cos(a),0.,-147.27+RADIUS*sin(a))
		return Transform3D(Basis(Vector3.UP,PI*.5-a),pos)
	return Transform3D(Basis.IDENTITY,PORT+Vector3.RIGHT*(LENGTH-t))

func _process(dt:float)->void:
	if not is_instance_valid(_main):return
	var is_reading:bool=_main.has_method("reduce_motion") and _main.get("flow")!="play"
	if phase!=Phase.APPROACH:
		# If the player enabled reduced motion under pause, the ramp is
		# settled but a pending reply should still wait for actual play.
		if not is_reading:
			_play_reply()
			set_process(false)
		return
	if _reduced():
		_dock()
		return
	if is_reading:return
	_age+=dt
	var t:=_age-HOLD
	if t>=TRAVEL:
		_dock()
		return
	for i in _lights.size():_lights[i].visible=_age>=FIRST_LAMP+.252*i
	if _age>=FIRST_LAMP and _age-dt<FIRST_LAMP:_play_reply()
	var pose:=berth_basis(arc_distance(t))
	var gain:=smoothstep(0.,SPINUP,t)*(1.-smoothstep(TRAVEL-SLOW,TRAVEL,t))
	pose.origin.y+=.054*gain*sin(_age*2.34)
	_hull.transform=pose
	_wake.visible=gain>.14
	if _wake.visible:
		pose.origin.y-=.1*(1.-gain)
		_wake.transform=pose

