extends SceneTree
## Native F5 → old port. The player is never respawned by this script.
## headless: godot --headless --fixed-fps 60 --script res://tests/v64_harbor_case.gd
## optional -- vents [apron] [stopover] [bail] / leaves / trace miss sundeck / residents / letters / cargo speed
const STAGE := preload("res://game/openstory/stage.gd")
const PLAYER := preload("res://game/player.gd")
const KEYS := preload("res://game/keybindings.gd")
var w
var p
var held := {}
var flags := []
var errors := 0
var checks := 0
var actions := {}
var meters := 0.
var mouse := false
var s
var stopped:=false
var game
func _initialize() -> void: _run.call_deferred()
func _key(code: Key, down: bool) -> void:
	if held.get(code,false)==down: return
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	held[code]=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _release() -> void:
	for code in held: _key(code,false)
func _f(n: int) -> void:
	for k in n: await physics_frame
func _test(result: bool, label:String) -> void:
	print("PASS " if result else "FAIL ",label)
	checks+=1
	if not result: errors+=1
func _act(label: String) -> void:
	actions[label]=int(actions.get(label,0))+1
	if "trace" in flags:print("  EVENT ",label," @",p.position)
func _aim(dir:Vector3) -> void:
	var yaw:=atan2(-dir.x,-dir.z)
	if mouse:
		var event:=InputEventMouseMotion.new()
		event.screen_relative=Vector2(-angle_difference(p.yaw,yaw)/p.sensitivity,0)
		event.relative=event.screen_relative
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		# Headless builds have no pointer. Set only the aim angle.
		p.yaw=yaw
		p.aim.rotation.y=yaw
func _tap(code: Key, n:=7):
	_key(code,true)
	await _f(2)
	_key(code,false)
	await _f(n)
func _leg(target, jumps:=[], grab:=false, opens:=false, fold_at:= -100., duck:=[], precision:=false) -> void:
	if stopped:return
	var v:Vector3=target if target is Vector3 else w.anchors[target]
	var start:Vector3=p.position
	var dist:Vector3=(v-start)*Vector3(1.,0.,1.)
	var heading:=dist.normalized()
	_aim(heading)
	await _f(2)
	_key(KEY_W,true);_key(KEY_SHIFT,not precision)
	var idx:=0
	var tap:=0
	var wing:=false
	var last:=start
	var prev:=""
	var stall:=0
	var success:=false
	for i in int(dist.length()*20.+290.):
		await physics_frame
		var pos:Vector3=p.position
		var remaining:float=(v-pos).dot(heading)
		var travel:=last.distance_to(pos)
		meters+=travel
		if "trace" in flags and (prev!=p.state or i%42==0):print(i," @",pos," ",p.state," to ",target," d=%.2f"%remaining)
		prev=p.state
		last=pos
		stall=(stall+1) if travel<.0015 else 0
		if p.is_on_floor() and p.state not in ["hang","climb","vault","grab","mantle"] and absf(pos.y-v.y)<.21 and remaining<(.424 if precision else .93):
			_release()
			await _f(18)
			meters+=pos.distance_to(p.position)
			success=p.position.distance_to(v)<1.4 and p.is_on_floor()
			break
		if travel>2.5 or remaining< -1.96 or stall>76 or pos.y<minf(start.y,v.y)-1.75:break
		if idx<jumps.size() and remaining<=jumps[idx]:
			idx+=1
			wing=opens and idx==jumps.size()
			tap=i+2
		elif p.state=="hang" and i%11==0:tap=i+2
		if remaining<=fold_at:wing=false
		_key(KEY_SPACE,wing or i<tap)
		_key(KEY_E,grab and idx>0)
		_key(KEY_CTRL,not duck.is_empty() and remaining<=duck[0] and remaining>duck[1])
	_release()
	_test(success,"Step "+str(target)+" from "+str(start)+" to "+str(p.position))
	stopped=not success
func _walk(points:Array) -> void:
	for xy in points:await _leg(Vector3(xy[0],0.,xy[1]))
func _talk(id:String) -> void:
	if stopped:return
	var d:Vector3=w.anchors[id]-p.position
	if d.length()>.19:_aim(d)
	await _f(13)
	_test(s._near==id,"Interaction "+id+" actual "+str(s._near))
	if s._near!=id:
		stopped=true
		return
	await _tap(KEY_E if id.begins_with("optional") else KEY_ENTER,17)
	if id=="task_b":
		_test(s.flow=="console","Beacon handwheel")
		for i in 13:await _tap(KEY_RIGHT,2)
		await _tap(KEY_ENTER,17)
	_test(s.flow=="dialog","Dialogue "+id+": "+s.flow)
	if s.flow!="dialog":
		stopped=true
		return
	await _tap(KEY_ENTER if id=="coordinator" or id.begins_with("visitor") else KEY_ESCAPE,18)
	_test(s.flow=="play","Control returned after "+id)
	if s.flow!="play":stopped=true
	print("MARKS ",s.marks[1])
func _miss() -> void:
	if stopped:return
	var v:Vector3=w.anchors.harbor_winch
	await _f(57)
	_test(s._stable.distance_to(v)<1.92,"Local retry on launch arm")
	_aim(Vector3.FORWARD)
	_key(KEY_W,true);_key(KEY_SHIFT,true)
	var lost:=false
	var returned:=false
	for i in 270:
		await physics_frame
		if p.position.y<3.:lost=true
		if lost:
			_release()
			if p.position.distance_to(v)<1.94:
				returned=true
				break
	_release()
	await _f(45)
	_test(lost and returned and p.is_on_floor() and (int(s.marks[1][0])&1)!=0,"Failed jump recovers without forgetting the registry")
const WEST:=Vector3(-81.85,3.716,66.60)
## Fold early to take the grating as a safe intermediate landing. Stay on
## the wing switch while vertical air builds, then take off once more.
func _well_elevator(end:Vector3,height:float,fold:float):
	if stopped:return
	var start:Vector3=p.position
	var d:=((end-start)*Vector3(1.,0.,1.)).normalized()
	_aim(d)
	await _f(17)
	var airborne:=false
	var moving:=false
	var folded:=false
	var landed:=false
	var previous:Vector3=p.position
	_key(KEY_SPACE,true)
	for tick in 480:
		await physics_frame
		var at:Vector3=p.position
		if previous.distance_to(at)>1.7:break
		meters+=previous.distance_to(at)
		previous=at
		var gap:float=(end-at).dot(d)
		if p.glide.hovering:airborne=true
		if not moving and at.y>=height:
			_key(KEY_W,true)
			moving=true
		if moving and not folded and gap<=fold:
			_key(KEY_SPACE,false)
			folded=true
		if at.y< -1. or gap< -2.12:break
		if moving and p.is_on_floor() and gap<1.21:landed=true;break
	_release()
	await _f(24)
	var ok:bool=airborne and moving and landed and p.position.distance_to(end)<2.25
	_test(ok,"Recover height from "+str(start)+" to "+str(p.position))
	if not ok:stopped=true

## Step deliberately into the inner basin. Only the production recovery
## code can bring the runner back. No script respawn or quest-state edits.
func _lose_footing()->void:
	if stopped:return
	await _f(46)
	var mark:Vector3=s._stable
	var was:int=s.marks[1][0]
	_test(p.position.distance_to(mark)<1.8,"Pause on pump-house roof retains western receipt")
	_aim(Vector3.FORWARD)
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	var lost:=false
	var back:=false
	for i in 240:
		await physics_frame
		if p.position.y< -.8:lost=true
		if lost:
			_release()
			if p.position.distance_to(mark)<1.83:
				back=true
				break
	_release()
	await _f(37)
	_test(back and was==int(s.marks[1][0]),"Miss above channel, auto return with register to "+str(p.position))
	if not back:stopped=true

func _vent_shortcut() -> void:
	# Presses are reproduced from the same western ticket desk and end at
	# the same southern ramp as the conservative north quay walk. All lift
	# and all landing surfaces come from the loaded production district.
	var gain:=int(actions.get("借风",0))
	if "apron" in flags:
		var climbs:=int(actions.get("攀上屋顶",0))
		await _leg(Vector3(-102.1,9.143,79.1),[30.81],true,true,9.17)
		_test(not stopped and int(actions.get("攀上屋顶",0))>climbs,"Western seam after an oblique glide")
	else:
		await _leg(Vector3(-102.513,9.971,102.933),[23.7])
		await _leg(Vector3(-102.35,10.77,91.422),[6.41])
		await _leg(Vector3(-102.1,9.143,79.1),[10.31])
	if "stopover" in flags:
		await _leg(WEST,[17.95],false,true,8.25)
		await _well_elevator(Vector3(-50.1,5.1,46.9),13.6,9.3)
	else:
		await _leg(Vector3(-50.1,5.1,46.9),[55.1],false,true,8.07)
	await _leg(Vector3(-50.1,6.2,31.6),[11.1])
	await _leg(Vector3(-50.1,5.,19.4),[10.1])
	await _leg(Vector3(-46.,6.89,11.84),[6.5],true)
	await _leg(Vector3(-46.1,7.7,3.6),[7.25],true)
	await _leg(Vector3(-34.4,9.,2.9),[9.5],true)
	await _leg(Vector3(-11.1,3.5,-20.1),[29.94],false,true,6.2)
	if "bail" in flags:await _lose_footing()
	await _leg(Vector3(35.4,5.6,-33.9),[45.3],true,true,6.13)
	await _leg(Vector3(47.9,4.6,-47.3),[16.11],true,true,3.2)
	await _leg(Vector3(49.6,5.5,-55.9),[7.27],true)
	await _leg(Vector3(95.3,0.,-53.),[38.35],false,true,2.3)
	await _leg(Vector3(117.,0.,-47.))
	_test(not stopped and int(actions.get("借风",0))-gain>=2,"Both pressure wells caught in one crossing")

func _main_case() -> void:
	await _leg("coordinator");await _talk("coordinator")
	await _walk([[-1,11],[-27,11],[-29.69,11],[-29.69,40.4],[-59,40.4],[-59,49.6],[-74,49.6],[-76,53],[-91,63],[-100,54],[-132,54]])
	await _leg("task_a",[30.86,20.56,5.79],true)
	await _talk("task_a")
	var then:=Engine.get_physics_frames()
	var before:=meters
	if "vents" in flags:
		await _vent_shortcut()
	else:
		await _leg(Vector3(-132,0,34),[63.4],false,true)
		await _walk([[-132,-95],[-127,-93]])
		await _leg(Vector3(4,0,-93),[109.7,56.06],true,true)
		await _walk([[100,-93],[104,-45],[117,-47]])
	print("WEST TO CRANE RAMP: %.2f s %.1f m"%[(Engine.get_physics_frames()-then)/60.,meters-before])
	await _leg("harbor_winch",[48.65,35.08,11.5],true)
	await _f(41)
	if "miss" in flags:await _miss()
	await _leg("task_b",[32.4],false,true)
	await _talk("task_b")
	_test(s.marks[1][0]==15,"New save → ferry register → calibrated beacon")
func _gold() -> void:
	if stopped:return
	_aim(Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(-4.)))
	await _f(2)
	_key(KEY_W,true);_key(KEY_SHIFT,true)
	var before:Vector3=p.position
	var prev:=before
	var started:=false
	var valid:=false
	for i in 580:
		await physics_frame
		var here:Vector3=p.position
		meters+=here.distance_to(prev)
		prev=here
		if not started and here.x> -193.48:
			_key(KEY_SPACE,true)
			started=true
		if started and p.glide.distance>=57.5:
			_key(KEY_W,false)
			_key(KEY_S,true)
		if i>40 and started and p.is_on_floor():
			valid=true
			break
		if here.y< -1.5:break
	_release();await _f(26)
	_test(valid and (s.trials.record_cm>=6000 or ("observations" in flags and float(p.glide.last_landing.get("metres",0.))>=60.)) and s.trials.active<0,"West thermal flight: "+str(p.glide.last_landing))
	if not valid:stopped=true
func _watch(id: String) -> void:
	if stopped:return
	var pos:Vector3=p.position
	_aim((w.anchors[id]-p.position).normalized())
	await _f(14)
	_test(s._near==id,"Viewfinder context "+id+" vs "+s._near)
	if s._near!=id:
		stopped=true
		return
	await _tap(KEY_E,14)
	var bit:=1<<int(id.right(1))
	_test(s.flow=="viewfinder" and int(s.observations[1])&bit!=0 and not p.visible,"Viewfinder "+id)
	if s.flow!="viewfinder":
		stopped=true
		return
	var eye:Camera3D=s._talk_cam
	var old_heading:=eye.global_basis
	_key(KEY_LEFT,true)
	await _f(17)
	_key(KEY_LEFT,false)
	await _tap(KEY_EQUAL,12)
	_test(not eye.global_basis.is_equal_approx(old_heading) and eye.fov<57.,"Turn and zoom without player motion")
	await _tap(KEY_ESCAPE,22)
	_test(s.flow=="play" and p.visible and p.position.distance_to(pos)<.12,"Original player pose and location")
	if s.flow!="play":stopped=true
func _letters() -> void:
	# No pre-marking, summons, fast travel, or player position writes.
	# Fly down through the actual bridge ring; follow the quay back to the organ.
	await _walk([[-132.,14.],[-127.05,64.75],[-130.55,92.05],[-130.,122.]])
	await _leg(Vector3(-130.,9.2,153.))
	await _leg(Vector3(-84.,9.2,153.))
	await _leg("echo_1",[57.9,20.4,8.54],true)
	await _talk("echo_1")
	await _leg(Vector3(0.,2.85,115.),[35.84],false,true,15.79)
	if "observations" in flags:
		await _f(20)
		var bridge=w.get_node("Sounding")
		_test(bridge.phase==4 and not bridge.is_physics_processing(),"North hoop plus glide plus settled landing on bell plate")
		for lamp in bridge._lights:_test(lamp.visible,"Bridge panel "+str(lamp.name))
		await _watch("harbor_vista_1")
	await _leg(Vector3(-6.45,2.85,115.))
	await _leg(Vector3(-54.,.47,102.))
	await _leg(Vector3(-60.,.47,102.))
	await _walk([[-60.,63.],[-67.94,63.27],[-72.45,58.45],[-70.7,15.75],[-66.5,10.5],[-64.4,-12.95],[-63.35,-17.5],[-62.65,-58.8],[-58.1,-67.2],[-56.35,-91.7],[-53.55,-95.9],[-50.05,-99.4],[-50.4,-109.9],[-54.,-118.]])
	await _leg("echo_0",[25.38,21.78,17.32,13.94,8.3],true)
	await _talk("echo_0")
	_test(s.found_mail[1]==7,"Three letters from the workshop, suspension bridge and organ")
	if "observations" in flags:
		await _leg(Vector3(-27.,4.8,-103.),[9.63])
		await _leg(Vector3(-27.,0.,-92.65),[],false,false,-100.,[],true)
		await _walk([[28.7,-91.7],[101.5,-93.1],[126.,-103.95],[140.,-114.45],[145.6,-117.95],[148.05,-119.7],[160.,-120.]])
		await _leg(Vector3(160.,8.38,-148.))
		await _leg("harbor_vista_2",[19.02,8.01],true)
		await _watch("harbor_vista_2")
		_test(int(s.observations[1])==7 and not stopped,"All three optional observations on foot")

func _residents() -> void:
	await _walk([[-1,11],[-27,11],[-29.69,11],[-29.69,40.4],[-59,40.4],[-59,49.6],[-74,49.6],[-76,53],[-91,63],[-100,54],[-132,54],[-132,24]])
	if "observations" in flags:
		await _walk([[-132.,32.]])
		await _leg(Vector3(-145.,2.218,32.))
		await _leg(Vector3(-145.,6.97,9.3),[22.61,8.54],true)
		await _leg(Vector3(-145.,8.82,2.),[3.54],true)
		await _leg("harbor_vista_0",[5.6])
		await _watch("harbor_vista_0")
		await _leg(Vector3(-163.,11.4,4.),[8.69],true)
	else:
		await _leg("visitor_0");await _talk("visitor_0")
		await _walk([[-142,26.24],[-150.91,26.24],[-150.91,36],[-163,36]])
		await _leg(Vector3(-163,11.4,4))
	await _leg("echo_2",[27.3],false,true,6.95)
	if "letters" in flags:await _talk("echo_2")
	await _gold()
	if "letters" in flags:
		await _letters()
		return
	await _walk([[-132,10],[-132,-95],[-127,-93]])
	await _leg(Vector3(4,0,-93),[109.7,56.06],true,true)
	await _walk([[18,-91]])
	await _leg("visitor_1");await _talk("visitor_1")
	await _walk([[18,-91.12],[-59,-91.12],[-64,-82],[-75,-82]])
	await _leg(Vector3(-75,10.8,-109),[11.3,9.1,6.77],true)
	_test(s.trials.found_bell,"Located the active bell")
	await _leg(Vector3(-132.3,0,-109),[52.6],false,true,8.7)
	await _walk([[-132,-95],[-127,-93]])
	await _leg(Vector3(4,0,-93),[109.7,56.06],true,true)
	await _walk([[100,-93],[104,-45],[158,-45],[158,-23]])
	await _leg("visitor_2");await _talk("visitor_2")
	await _walk([[156,-17],[150,-17]])
	await _leg(Vector3(150,5.88,2))
	await _leg(Vector3(111,5.7,2),[38.31,30.33,16.95,8.81],false)
	_test(s.trials.deck_ms>0 and s.trials.active<0,"Deck three rings in "+str(s.trials.deck_ms)+" ms")
func _stream(points:Array) -> void:
	if stopped:return
	var idx:=0
	var last:Vector3=p.position
	var held_frames:=0
	_key(KEY_SHIFT,true)
	_key(KEY_W,true)
	for i in 2220:
		var point:Array=points[idx]
		var aim:=Vector3(point[0],0.,point[1])
		var at:Vector3=p.position
		var to:Vector3=(aim-at)*Vector3(1.,0.,1.)
		var d:=at.distance_to(last)
		if d>2. or at.y< -1.7:break
		last=at
		meters+=d
		held_frames=held_frames+1 if d<.0015 else 0
		if held_frames>48:break
		if to.length()<.96:
			if "trace" in flags:print("SPRINT ",idx," at ",at," target ",aim)
			idx+=1
			if idx==points.size():break
			to=Vector3(points[idx][0]-at.x,0.,points[idx][1]-at.z)
		_aim(to.normalized())
		await physics_frame
	_release();await _f(20)
	if idx<points.size():
		print("MISS SPRINT ",p.position," toward ",points[idx])
		stopped=true
	_test(not stopped,"Nonstop delivery slalom → "+str(p.position))
func _courier(points:Array) -> void:
	if "speed" in flags:await _stream(points)
	else:await _walk(points)
func _delivery(i:int) -> void:
	# Isolated time trial: initialise at the pickup counter once, then
	# prohibit respawns, cutscene skips, clock writes and position changes.
	stopped=false
	var from:String="optional_a" if i==1 else "optional2_a"
	var to:String="optional_b" if i==1 else "optional2_b"
	p.respawn(w.anchors[from]+Vector3.UP*.055,Vector3.BACK)
	await _f(40)
	await _talk(from)
	_test((int(s.marks[1][i])&1)!=0,"Picked up "+from)
	if i==1:
		await _leg(Vector3(-132,0,-14),[60.2],false,true)
		await _courier([[-107,-11],[-52,-11],[-42.7,-9.45],[-33.6,-.35],[-28.35,7.35],[-9.45,15.05],[-6.2,18.42],[-2.6,36.21],[4,39]])
		await _leg(to,[9.84],true)
	else:
		await _leg(Vector3(32,0,-38),[27.4],false,true,5.9)
		await _courier([[33.8,-46.3],[40.25,-46.2],[52.15,-35.35],[64.84,-33.8],[75.25,-7.35],[76.3,-6.3],[94.5,-2.21],[95.55,-.7],[112.35,43.75],[113.4,44.8],[144,54]])
		await _leg(to,[10.31],true,false,-100.,[35.75,30.75])
	await _talk(to)
	_test((int(s.marks[1][i])&4)!=0,"Delivered "+to+" time "+str(s.clocks[1][i]))
## Negative control: leave the quay toward open water, not on a capsule
## tangent to the bridge foot. Keep the positive turn on the real deck.
## Only an actual fall followed by the game's normal recovery may precede
## the second, grounded attempt. No test-side position or state writes.
func _west_bend_miss()->void:
	if stopped:return
	await _f(55)
	var source:Vector3=p.position
	var mark:Vector3=s._stable
	var previous:=source
	var flags_before:int=s.marks[1][0]
	var water:=Vector3(-112.32,0.,-19.)
	var bridge:=Vector3(-110.,0.,-17.)
	var space=w.get_world_3d().direct_space_state
	var wet=space.intersect_ray(PhysicsRayQueryParameters3D.create(water+Vector3.UP*.5,water-Vector3.UP*2.2,1))
	var dry=space.intersect_ray(PhysicsRayQueryParameters3D.create(bridge+Vector3.UP*.5,bridge-Vector3.UP*.5,1))
	_test(wet.is_empty() and not dry.is_empty() and absf(dry.position.y)<.025,"Ray pair: open water, then the angled bridge at quay level")
	var chord:=(water-source)*Vector3(1.,0.,1.)
	_aim(chord.normalized())
	await _f(2)
	var dropped:=false
	var returned:=false
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	for i in 245:
		await physics_frame
		var here:Vector3=p.position
		if here.distance_to(previous)>2.:
			returned=dropped and here.distance_to(mark)<1.86
			break
		meters+=here.distance_to(previous)
		previous=here
		if here.y<-.65:
			# The latest wide support reached during the sprint supersedes
			# the older one at rest. Freeze that value before the reset.
			if not dropped:mark=s._stable
			dropped=here.x< -111. and here.x> -115.75 and here.z< -16. and here.z> -21.
			_release()
	_release()
	await _f(40)
	_test(dropped,"Deliberate sprint off the quay falls north of the angled span")
	var ok:bool=returned and p.is_on_floor() and mark.z< -20. and mark.distance_to(source)<20. and flags_before==15 and flags_before==int(s.marks[1][0])
	_test(ok,"Miss returns to the same quay with the light still on at "+str(p.position)+" from "+str(source)+" mark "+str(mark))
	stopped=not ok

func _bridge_return(east:bool)->void:
	if stopped:return
	if east:
		# North pier to the east edge of the map. Turn at the shipyard access,
		# pick the eastern inspection route. No roof launch required.
		await _walk([[18.,-92.],[100.,-93.],[104.,-45.],[113.94,110.14],[115.4,111.53],[126.7,119.],[130.,122.]])
	else:
		# Roof descent, old barriers and the unmarked passage under West Hall.
		s.nav.focus("echo_1",w.anchors.echo_1)
		s.nav.pin_access()
		_test(s.nav.title("@via")=="索桥东坡","Pin selected the near shore before turning")
		await _leg(Vector3(-22.,0.,-93.),[33.39],false,true,5.65)
		_test(s.nav.title("@via")=="索桥东坡" and s.nav.custom.x>129.,"East shore pin stays put on western detour")
		s.nav.reset()
		await _walk([[-53.2,-92.05],[-56.53,-88.83],[-59.15,-65.45],[-60.2,-64.4],[-81.2,-51.8],[-90.65,-49.],[-91.7,-47.95],[-98.,-32.2]])
		if "miss" in flags:await _west_bend_miss()
		# Run the centerline of the 4.1 m gangway rather than cutting water.
		await _walk([[-105.,-20.31],[-120.9,-10.66],[-126.35,-2.8],[-127.4,71.05],[-130.55,90.65],[-130.,122.]])
	var sign_:float=1. if east else -1.
	var note:Dictionary=s.nav.advise("echo_1")
	_test(absf(note.via.x-130.*sign_)<.1 and note.via.y==0.,"Bridge entrance at street level: "+note.via_name)
	await _leg(Vector3(130.*sign_,9.2,153.))
	await _leg(Vector3(84.*sign_,9.2,153.))
	await _leg("echo_1",[57.9,20.4,8.54],true)
	await _talk("echo_1")
	await _leg(Vector3(0.,2.85,115.),[35.84],false,true,15.79)
	if stopped:return
	await _f(22)
	_test(w.get_node("Sounding").phase==4,"Boarding deck → bridge → pier return")
	await _watch("harbor_vista_1")
	# Prove that the two side approaches work in both directions without
	# any jump or flight; the tiny light show must not gate photography.
	for side in [-1.,1.]:
		var end_x=side*60.
		await _leg(Vector3(side*6.45,2.85,115.))
		await _leg(Vector3(side*54.,.47,102.))
		await _leg(Vector3(end_x,.47,102.))
		s.nav.focus("harbor_vista_1",w.anchors.harbor_vista_1)
		s.nav.pin_access()
		_test(absf(s.nav.custom.x-end_x)<.1,"Near shore selected: "+s.nav.title("@via"))
		await _leg(Vector3(end_x,0.,64.7))
		_test(s.nav.current()=="harbor_vista_1","Pier access pin released")
		s.nav.reset()
		await _leg(Vector3(end_x,.47,102.))
		await _leg(Vector3(side*54.,.47,102.))
		await _leg(Vector3(side*6.45,2.85,115.))
		await _leg("harbor_vista_1")
		_test(not stopped,"Low tide footway out and back "+str(side))
func _sundeck() -> void:
	# Continue naturally from the calibrated lighthouse. Set no flags,
	# trigger no resets and do not change position between legs.
	await _leg(Vector3(92.,0.,-93.),[57.63],false,true,9.63)
	await _walk([[62.,-92.26],[18.,-91.85]])
	var vessel=w.get_node("PortPilot")
	await _leg(Vector3(18.,.61,-123.))
	_test(vessel.phase==2,"The ticket gate has opened by our return on foot")
	await _leg(Vector3(18.,.969,-128.34))
	if "east" in flags:
		await _bridge_return(true)
		return
	await _leg(Vector3(25.4,.969,-128.34))
	await _leg(Vector3(25.4,2.653,-132.79))
	await _leg(Vector3(15.21,8.807,-132.79),[10.02,7.49,3.09],true)
	await _leg(Vector3(15.21,6.214,-103.71),[24.99],false,true)
	_test(s.marks[1][0]==15 and not stopped,"Ferry to teahouse without teleport")
	if "west" in flags:await _bridge_return(false)
func _toward_leaves(from_crane:bool, miss:bool=false) -> void:
	if stopped:return
	var finish:=Vector3(46.92,-.364,-118.93)
	var start:Vector3=p.global_position
	var dir:=((finish-start)*Vector3(1.,0.,1.)).normalized()
	if miss:dir=dir.rotated(Vector3.UP,deg_to_rad(-7.))
	var length:float=(finish-start).dot(dir)
	var delay:=8.17 if from_crane else 7.46
	# Default controls match the two plaques and Ruan's spoken hints.
	# "flare" exercises the deeper coasting approach as a second solution.
	var coast:=from_crane and "flare" in flags
	var released:=(23.56 if coast else INF) if from_crane else 50.19
	var gate:=7.25 if coast else 10.0
	var vane=w.get_node("TwinLeaf")
	_aim(dir)
	await _f(42)
	var source:Vector3=s._stable
	var last:Vector3=p.global_position
	var contact:=false
	var returning:=false
	var started:=false
	var active:=false
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	for tick in 735:
		await physics_frame
		var pos:Vector3=p.global_position
		var along:float=(pos-start).dot(dir)
		var remaining:=length-along
		if pos.distance_to(last)>1.62:
			returning=pos.distance_to(s._stable)<1.4 and pos.y>12.
			break
		meters+=pos.distance_to(last)
		last=pos
		if along>=delay and not started:
			started=true
			_key(KEY_SPACE,true)
		if p.glide.active:active=true
		if active and along>=released:_key(KEY_W,false)
		if from_crane and remaining<gate:
			_key(KEY_W,true)
			_key(KEY_SPACE,false)
		if active and p.is_on_floor():
			contact=true
			break
		if "trace" in flags and tick%40==0:print("Sail ",tick," ",pos," goal remaining=",remaining," saved=",s._stable)
	_release()
	await _f(64)
	_test(active and int(s.marks[1][0])==15,"Keeper's log is still complete")
	if miss:
		_test(returning and not contact and vane.lifted==0 and p.position.distance_to(source)<10.1,"Missed by seven degrees, recovered near the signal at "+str(p.position))
		stopped=not returning
	else:
		_test(contact and vane.lifted==(3 if from_crane else 1) and p.position.distance_to(finish)<2.35,"Wind gauge "+str(vane.lifted)+" at "+str(p.position))
		stopped=not contact
func _twin_leaves()->void:
	# Full trip from title, no respawns except the deliberate missed delivery.
	# The pilot tries again from whatever foothold the game itself selected.
	await _leg(Vector3(117.,14.2,-149.71),[],false,false,-9.,[],true)
	await _toward_leaves(false,true)
	if stopped:return
	await _leg(Vector3(117.,14.2,-149.71),[],false,false,-9.,[],true)
	await _toward_leaves(false)
	await _leg(Vector3(46.92,-.364,-116.16),[],false,false,-9.,[],true)
	await _walk([[46.92,-93.],[100.,-93.],[104.,-45.],[117.,-47.]])
	await _leg("harbor_winch",[48.65,35.08,11.5],true)
	await _leg(Vector3(120.62,19.,-115.19),[],false,false,-9.,[],true)
	await _toward_leaves(true)
	_test(not stopped and w.get_node("TwinLeaf").lifted==3,"Both wings from real launch decks in the same visit")

func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-case-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	await _tap(KEY_F5)
	s=game.story
	_test(s.flow=="shelf","F5 opened the district list")
	s.travel(1)
	await _f(68)
	p=game.player
	w=s.stage
	if not is_instance_valid(w) or s.flow!="play":
		print("LOADING FAILED")
		quit(4)
		return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	if 'cargo' in flags:
		if not 'ice' in flags:await _delivery(1)
		if not 'ring' in flags:await _delivery(2)
	elif 'residents' in flags or 'letters' in flags:await _residents()
	else:
		await _main_case()
		if 'sundeck' in flags and not stopped:await _sundeck()
		if 'leaves' in flags and not stopped:await _twin_leaves()
	print("RESULT ",checks-errors,"/",checks,"  %.1f m  "%meters,actions)
	quit(1 if errors else 0)
