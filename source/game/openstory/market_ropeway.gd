extends AnimatableBody3D
## The bookbinders' freight basket. No automatic ride, no passenger parenting,
## no changes to input, avatar velocity, camera ownership or checkpoints.
## Both ridges must have been visited on foot before the first departure.
const Keys = preload("res://game/keybindings.gd")
const MODEL := "res://assets/v63/market/market_ropeway.glb"
const RIDGE := [Vector3(69.35,17.404,-162),Vector3(25.65,10.404,-170)]
const LAND := [Vector3(72.,17.4,-162),Vector3(23.1,10.4,-170)]
const NAMES := ["金钟塔","北岸书屋"]
const IDS := ["market_cable_0","market_cable_1"]
const TRIP := 6.45
const SIZE := Vector3(3.18,.232,3.55)
const RAMP_A := Vector3(19.1,9.8,-170)
const RAMP_B := Vector3(22.4,10.4,-170)
var car_stop:=0
var target:=0
var progress:=0.
var director
var pilot:CharacterBody3D
var lamps:Array[Node3D]=[]
var rollers:Array[Node3D]=[]
var _counter:=.0
var _readiness:=-1
var _freeze:=false
var _waiting:=false

func install(w:Node3D) -> void:
	name="BookbinderRopeway"
	set_meta(&"v64_footstep",3) # Timber basket floor; route landings stay independent.
	position=RIDGE[0]
	process_physics_priority=-12
	w.add_child(self)
	director=w.get_parent()
	if director and director.has_method("_persist"):
		pilot=director.get("p") as CharacterBody3D
	else:director=null
	w.set_meta("v64_ropeway",self)
	for j in 2:w.anchor(IDS[j],LAND[j])
	var art:Node3D=w.prop(MODEL,Vector3.ZERO)
	var car:=art.find_child("DriftSkiff",true,false)
	var modeled:=is_instance_valid(car)
	if modeled:
		car.reparent(self,false)
		for obj in art.find_children("CableRoller*","Node3D",true,false):
			obj.reparent(self,false)
			rollers.append(obj)
		for obj in art.find_children("CableOpen*","Node3D",true,false):
			lamps.append(obj)
			obj.hide()
		var course:Dictionary=w._ramp_data(RAMP_A,RAMP_B,4.,.18)
		w.collider(course.center,course.size,course.basis)
		w._surface_mark(RAMP_A,RAMP_B,4.,"rise")
		w.collider(Vector3(23.2,10.1,-170),Vector3(1.6,.6,4.))
		for j in 2:
			for side in [-1.,1.]:
				w.collider(LAND[j]+Vector3(0,2.74,side*2.24),Vector3(.34,5.48,.349))
	else:
		# This makes the geometry usable even in an unimported source checkout.
		w.ramp(RAMP_A,RAMP_B,4.,Color("#9b6555"))
		w.block(Vector3(23.2,10.1,-170),Vector3(1.6,.6,4.),Color("#995642"))
		var board:Node3D=w._mesh(Vector3.ZERO,SIZE,Color("#b6634c"))
		board.set_meta("v64_mutable",true)
		board.reparent(self,false)
		board.position=Vector3.DOWN*SIZE.y*.5
	var shape:=BoxShape3D.new()
	shape.size=SIZE
	var c:=CollisionShape3D.new()
	c.shape=shape
	c.position.y=-SIZE.y*.5
	add_child(c)
	set_physics_process(is_instance_valid(pilot))

func _visit(at:Vector3)->void:
	if int(director.market_cable)==3 or not pilot.is_on_floor():return
	var bits:=int(director.market_cable)
	if at.x>71. and at.x<89. and at.z< -159. and at.z> -176. and absf(at.y-17.4)<.21:
		bits|=1
	if at.x>8. and at.x<24. and at.z< -165.75 and at.z> -176. and at.y>=9.77 and at.y<=10.46:
		bits|=2
	if bits!=int(director.market_cable):
		director.market_cable=bits
		director._persist()

func _blocked() -> String:
	if director==null:return "暂停"
	if director._replay_job>=0 or director.trials.active>=0:return "挑战中不载客"
	for j in [1,2]:
		if director._timed(j) and (int(director.marks[0][j])&5)==1:return "送件中不载客"
	if (int(director.marks[0][0])&4)==0:return "先到金钟塔报平安"
	if (int(director.market_cable)&1)==0:return "先登金钟塔"
	if (int(director.market_cable)&2)==0:return "先登西边的北岸书屋"
	return ""

func _boarded(at:Vector3) -> bool:
	var v:=at-global_position
	return absf(v.y)<.17 and absf(v.x)<1.182 and absf(v.z)<1.419 and pilot.is_on_floor() and pilot.velocity.length_squared()<2.25

func offer(at:Vector3) -> String:
	if not is_instance_valid(pilot) or director.flow!="play" or car_stop!=target:return ""
	if _boarded(at):return IDS[car_stop]
	for j in 2:
		var v:Vector3=at-LAND[j]
		if absf(v.x)<1.37 and absf(v.z)<1.761 and absf(v.y)<.28:return IDS[j]
	return ""

func caption(id:String) -> String:
	var at:=IDS.find(id)
	if at<0:return ""
	var status:=_blocked()
	if not status.is_empty():return "索篮  ·  "+status
	if at!=car_stop:return "%s  按铃叫回索篮"%Keys.caption("grab")
	if not _boarded(pilot.global_position):return "索篮已到站  ·  走到篮中站稳"
	return "%s  去%s  ·  侧移 + %s 跳下"%[Keys.caption("grab"),NAMES[1-at],Keys.caption("jump")]

func use(id:String) -> void:
	if not is_instance_valid(pilot) or not _blocked().is_empty():return
	if offer(pilot.global_position)!=id:return
	var station:=IDS.find(id)
	if station<0 or (station==car_stop and not _boarded(pilot.global_position)):return
	progress=0.
	target=1-car_stop
	director.game.get("sound").play_event("checkpoint")

func safe_touchdown(_seconds:float) -> bool:
	# A stopped basket waits for explicit input. It never starts on a timer.
	return car_stop==target

func ride_point(f:float) -> Vector3:
	var travel:=f*f*(3.-2.*f)
	return RIDGE[0].lerp(RIDGE[1],travel)-Vector3.UP*(.27*sin(PI*travel))

func _physics_process(dt:float) -> void:
	if director.flow!="play" or director.current!=0 or not is_instance_valid(pilot):return
	var foot:=pilot.global_position
	_visit(foot)
	_counter-=dt
	if _counter<=0.:
		_counter=.27
		_freeze=director.reduce_motion() or bool(director.game.get("_graphics_economy"))
		var status:=int(_blocked().is_empty())
		if _readiness!=status:
			_readiness=status
			for lamp in lamps:lamp.visible=status==1
	if car_stop==target:return
	# An avatar hanging just below a lip or rising from below retains clearance.
	# The deck waits rather than driving into the player. Never snap the rider.
	var v:=foot-global_position
	_waiting=absf(v.x)<2.22 and absf(v.z)<2.411 and v.y<-.29 and v.y> -2.09
	if _waiting:return
	progress=minf(1.,progress+dt/TRIP)
	var next:=ride_point(progress if car_stop==0 else 1.-progress)
	var spin:float=(next.x-position.x)/.223
	position=next
	if not _freeze:
		for roller in rollers:roller.rotation.z-=spin
	if progress>=1.:
		car_stop=target
		if foot.distance_squared_to(next)<9.:director.game.get("sound").play_event("collect")
