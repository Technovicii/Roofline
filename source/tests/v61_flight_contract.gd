extends SceneTree
## Survey the production GLBs using the live physics space and the same F5
## controller. Unlike v6_story_run.gd, this tests the actual topology and
## clearances, not just whether the marked route can be cleared.
var g
var s
var state: PhysicsDirectSpaceState3D
var checks := 0
var fails := 0
var pads := 0
var leaps := 0
var slides := 0
var climbs := 0
var pacer_samples := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL ",what)

func _hit(from: Vector3, to: Vector3) -> Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,[g.player.get_rid()]))

func _floor(x: float, d: float, h: float = 4.85) -> float:
	var contact := _hit(Vector3(x,h,-d),Vector3(x,-.64,-d))
	return contact.position.y if not contact.is_empty() else -10.

func _survey(name: String, high: bool) -> void:
	var itinerary: Array = s.route_path(high)
	var tag := name + (" cyan" if high else " ochre")
	var rising := true
	for n in range(1,itinerary.size()):
		if itinerary[n-1][0] >= itinerary[n][0]: rising=false
	_check(rising and itinerary.front()[0]==0 and itinerary.back()[0]==240,tag+" has a complete 240 m line")
	var takeoffs := 0
	for n in range(itinerary.size()-1):
		var a:Array = itinerary[n]
		var b:Array = itinerary[n+1]
		var d:float=a[0]
		var x:float=a[1]
		var h:float=a[2]
		var label := "%s at %.2f m" % [tag,d]
		match a[3]:
			"jump","glide":
				# A minimum of 1.2 metres of missed floor proves the old
				# straight deck isn't secretly left beneath a designed gap.
				var clear := 0.
				var most := 0.
				var count := ceili((float(b[0])-d)/.16)
				for j in count:
					var f := float(j)/count
					var deck := _floor(lerpf(x,b[1],f),lerpf(d,b[0],f))
					if deck < -1.: clear += (float(b[0])-d)/count
					else: clear = 0.
					most=maxf(most,clear)
				_check(absf(_floor(x,d)-h)<.21,label+" takeoff on visible roof")
				_check(most>1.2,label+" air gap; longest open span = "+str(most))
				takeoffs += 1
				leaps+=1
			"climb":
				var lip:=_floor(x,d+2.45)-h
				_check(lip>1.84 and lip<2.16,label+" true climb")
				climbs+=1
			"slide":
				var origin:=Vector3(x,h+1.0,-d-2.48)
				var arch:=_hit(origin,origin+Vector3.UP*.83)
				_check(not arch.is_empty() and absf(arch.position.y-h-1.18)<.02,label+" crouch clearance")
				slides+=1
	_check(takeoffs>=5,tag+" varied action density")

func _pacer(key: String, start: float, end: float, who: String) -> void:
	var runner:Node3D=s.CAST.make(who)
	root.add_child(runner)
	runner.set_process(false)
	var joints:=runner.find_children("*Ankle","MeshInstance3D",true,false)
	var at_rest:Vector3=joints[0].global_position
	runner.call("pace",.12)
	runner.call("pace_flight",1.,.48)
	var low:=minf(joints[0].global_position.y,joints[1].global_position.y)
	_check(low>at_rest.y+.09 and runner.rotation.y>.02,key+" leading knee and trailing foot in flight")
	runner.call("pace",-1.)
	var peak_y:=0.
	var worst_step:=0.
	var blocked:=0
	var previous:Vector3=s.pacer_position(start)
	for j in range(roundi((end-start)*8.)+1):
		var d := start+j*.125
		var pos:Vector3=s.pacer_position(d)
		var mid:=pos+Vector3.UP*.31
		var limit:=pos+Vector3.UP*1.65
		if not _hit(mid,limit).is_empty(): blocked+=1
		peak_y=maxf(peak_y,pos.y)
		worst_step=maxf(worst_step,absf(pos.y-previous.y))
		previous=pos
		runner.call("pace",fposmod(d/3.7,1.))
		runner.call("pace_flight",s.pacer_lift,s.pacer_heading)
		pacer_samples+=1
	runner.call("pace",-1.)
	_check(joints[0].global_position.distance_to(at_rest)<.001,key+" pacer returns to idle")
	_check(peak_y>2.5 and worst_step<.36,key+" pacer arc max %.3f, step %.3f"%[peak_y,worst_step])
	_check(blocked==0,key+" no running through an arch (blocked samples = %d)"%blocked)
	runner.free()

func _run() -> void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-v61-flight-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	for i in 4:await physics_frame
	var event:=InputEventKey.new()
	event.keycode=KEY_F5
	event.physical_keycode=KEY_F5
	event.pressed=true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	for i in 3: await physics_frame
	event.pressed=false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	_check(g.story_active(),"F5 opens the actual story")
	# F5's shelf pauses physics. Resume the broad phase before changing
	# any collision masks, especially the emergency bridge on the relay.
	paused=false
	s=g.story.stage
	state=s.get_world_3d().direct_space_state
	for i in 7:
		var name:String=s.DISTRICTS[i]
		if not s.swap(i):
			_check(false,"load "+name)
			continue
		for tick in 3: await physics_frame
		var stale:=0
		for mesh in s.place.find_children("*","MeshInstance3D",true,false):
			var n:=str(mesh.name)
			if n.begins_with("Course_") or n.begins_with("Spine") or n.begins_with("Portal"): stale+=1
		_check(stale==0,name+" old artwork removed")
		for pad in 7:
			var walkable:=true
			for x in [-3.,0.,3.]:
				for z in [-3.,0.,3.]:
					if absf(_floor(x,pad*40.+z))>.11:walkable=false
			_check(walkable,name+" landing %d, centre and eight surrounds"%pad)
			pads+=1
		var anchor:Vector3=s.crest()
		for q in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			var y:=_floor(anchor.x+q.x,-anchor.z+q.y)
			_check(absf(y-anchor.y)<.025,name+" crest standing space "+str(q))
		for high in [false,true]: _survey(name,high)
		if i==1: _pacer(name,80.,240.,"zhou")
		if i==3: _pacer(name,3.45,120.,"linran")
		if i==4:
			for collapsed in [false,true,false]:
				s.set_bridge(collapsed)
				for tick in 2: await physics_frame
				for x in [-3.18,0.,3.18]:
					var y:=_floor(x,218.)
					_check(y< -1. if collapsed else absf(y)<.15,"storm bridge open=%s, x=%.1f"%[str(collapsed),x])
		print("SURVEY ",name," bodies=",s.bodies.size()," crest=",anchor)
	g._show_menu()
	for i in 4: await physics_frame
	print("V61_FLIGHT_CONTRACT ",checks-fails,"/",checks," pads=",pads," leaps=",leaps," slides=",slides," climbs=",climbs," pacer_samples=",pacer_samples)
	quit(1 if fails else 0)
