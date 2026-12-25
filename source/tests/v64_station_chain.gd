extends "res://tests/v64_station_walk.gd"
## Upper-floor skills. Each chain gets a single starting placement in the
## real physics scene. No warp, pause-to-steer, velocity edits, or retries
## inside the chain: an unbroken sprint and bounded 3-D turn rate.
const TURN_RATE:=5.62
var rotations:=TURN_RATE
var previous:Vector3
var run_flags:Dictionary
var history:Array
var frame_clock:int
const UPPER=[
 [139.432,-9.247,3.79],
 [155.612,-9.238,3.79,{"jump":11.19,"aim":2.208,"turn":1.871}],
 [155.336,-16.531,5.126,{"jump":5.437,"grip":3.338,"turn":2.15,"aim":3.95}],
 [150.99,-17.062,6.57,{"jump":3.779,"grip":3.5,"turn":1.733}],
 [144.644,-17.062,8.2,{"jump":5.47,"grip":4.929,"turn":1.03}],
 [128.34,-17.062,6.7,{"jump":10.74,"turn":1.478}],
 [122.21,-9.63,6.7,{"aim":1.2,"turn":1.18}],
 [104.,-3.,0.,{"turn":1.18}]
]
const LAUNDRY_RUN=[
 [-146.,-17.9,0.],
 [-146.,-26.625,1.219,{"jump":5.66,"turn":1.4}],
 [-146.,-32.471,2.581,{"jump":5.71,"grip":3.83,"turn":1.2}],
 [-146.,-39.671,4.42,{"jump":5.89,"grip":5.8,"aim":1.88,"turn":1.671}],
 [-132.694,-39.671,4.42,{"slide":9.63,"aim":3.596,"turn":2.33}],
 [-132.694,-33.107,5.147,{"jump":5.263,"turn":1.792}],
 [-132.694,-29.634,6.639,{"grip":4.36,"turn":1.13}],
 [-132.694,-26.709,8.23,{"jump":3.01,"grip":3.86,"turn":1.28}],
 [-132.694,-22.6,10.2,{"jump":3.52,"grip":4.7}]
]

# Two uninterrupted approaches. Pass the dormitory clock, stay on
# the roof or take the arcade below, then ascend the filter steps.
# Pay attention to the turn before jumping; the wings are released
# before the landing terrace and reopened at the second gate.
const LINK_NORTH := [
 [144.644,-17.062,8.2,{"jump":5.47,"grip":4.929,"turn":1.87,"aim":2.744}],
 [144.354,-11.52,8.2,{"turn":2.73,"aim":3.49}],
 [154.42,-12.283,8.2,{"turn":2.72,"aim":3.39}]]
const RISE := [
 [154.42,-.512,7.46,{"jump":9.24,"turn":1.48}],
 [154.42,11.912,9.96,{"aim":2.88,"turn":2.11}],
 [160.016,11.912,11.492,{"jump":5.586,"grip":4.21,"turn":1.44}],
 [164.337,11.912,13.073,{"jump":5.15,"grip":4.27,"aim":3.9,"turn":1.67}]]
const TRAVERSAL := [
 [163.616,16.748,14.646,{"jump":5.14,"grip":4.65,"aim":1.881,"turn":1.733}],
 [160.482,18.318,16.576,{"jump":3.91,"grip":4.11,"turn":1.231}],
 [158.467,21.066,18.32,{"jump":3.932,"grip":4.44,"turn":1.54}],
 [145.,49.,15.2,{"jump":21.66,"wing":5.843,"aim":3.21,"turn":2.34}],
 [139.,49.,15.2,{"turn":2.67,"aim":3.53}],
 [139.,59.,15.2,{"turn":2.343,"aim":3.276}],
 [132.,61.,15.2,{"turn":2.579,"aim":3.673}],
 [135.,97.,11.5,{"jump":28.31,"wing":5.8,"turn":1.751}]]
const BALCONY := [
 [162.601,-12.283,9.666,{"jump":6.461,"grip":5.55,"turn":1.271}],
 [166.194,-12.283,11.4,{"jump":5.21,"grip":4.461,"aim":1.173,"turn":1.684}],
 [166.194,3.99,12.09,{"turn":1.339}],
 [164.337,11.912,13.073,{"jump":6.716,"grip":5.97,"turn":1.538}]]
func _rain_path(tenant:bool)->Array:
	var near:=LINK_NORTH.duplicate(true)
	if tenant:near[2]=[154.42,-12.283,8.2,{"turn":1.19}]
	var last:=TRAVERSAL.duplicate(true)
	# Glass arcade: the approach is a right angle; put your feet back
	# under you before jumping. From the roof the approach is straight.
	if not tenant:
		last[0][3].jump=3.44
		last[0][3].grip=3.35
	return UPPER.slice(0,4)+near+(BALCONY if tenant else RISE)+last


func simulate(label:String,points:Array, drill:=false)->bool:
	route=label
	var side:String="East" if points[0][0]>0. else "West"
	var board:Node=w.get_node_or_null(side+"Punch")
	if not check(is_instance_valid(board),"shift clock fitted"):return false
	var old:int=board.strikes
	var prev:int=board.progress
	run_flags={}
	history=[]
	var start:=point(points[0])
	var forward:Vector3=point(points[1])-start
	forward.y=0
	if not native: p.respawn(start+Vector3.UP*.05,forward.normalized())
	elif not check((p.position-start).length()<1.55,"from street to entrance"):return false
	await wait(22)
	aim(forward.normalized())
	await physics_frame
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)
	frame_clock=0
	previous=p.position
	var was:String=""
	var in_flight:=false
	var jump_hold:=0
	var hung:=0
	var travelled:=0.
	for i in range(1,points.size()):
		var step=points[i]
		var goal:=point(step)
		var params:Dictionary=step[3] if step.size()>3 else {}
		var old_pos:Vector3=p.position
		var line:Vector3=goal-old_pos
		line.y=0
		line=line.normalized()
		var next:=Vector3.ZERO
		if i<points.size()-1:
			next=point(points[i+1])-goal
			next.y=0
			next=next.normalized()
		var advanced:=false
		var jumped:=false
		for t in (357 if params.has("wing") else 230):
			var pos:Vector3=p.position
			if prev!=board.progress:
				prev=board.progress
				if detailed:print("    index ",frame_clock," ",side," ",prev," ",pos)
			travelled+=pos.distance_to(previous)
			previous=pos
			frame_clock+=1
			var left:Vector3=goal-pos
			var rem:=left.dot(line)
			var grounded:bool=p.is_on_floor()
			var ok_level:=absf(left.y)<.31
			left.y=0
			if in_flight!=p.glide.active:
				in_flight=p.glide.active
				if in_flight:
					run_flags["glide"]=run_flags.get("glide",0)+1
					if detailed:print("    glide ",frame_clock," ",pos)
			if was!=p.state:
				was=p.state
				if was in ["hang","wallrun","vault","slide","roll","jump","climb"]:
					run_flags[was]=int(run_flags.get(was,0))+1
				history.append("%d:%s(%d)"%[frame_clock,was,i])
				if detailed:print(" ..",frame_clock,"   ",i," ",was, " ",pos," rem ",snappedf(rem,.01))
			if drill and i==5 and pos.y<4.10:
				# Deliberate late input: a player lets go of forward to catch
				# the return stair rather than steering underneath a ledge.
				relax()
				await wait(46)
				print("Catch position ",p.position)
				metres+=travelled
				return false
			if pos.y< -1.8 or rem< -5.:break
			if grounded and ok_level and left.length()<float(params.get("turn",1.08)) and not p.state in ["hang","climb","slide","vault"]:
				if detailed:print(" Step ",i," reached ",pos," v=",p.velocity)
				advanced=true
				break
			var face:Vector3=left.normalized() if rem>.45 else line
			if next.length()>.5 and params.has("aim") and rem<float(params.get("aim",0.)) and not p.state in ["hang","climb","vault"]:
				face=(left+next*(float(params.aim)-rem+.43)).normalized()
			var heading:=atan2(-face.x,-face.z)
			var slope:=clampf(angle_difference(p.yaw,heading),-rotations/60.,rotations/60.)
			aim(Basis(Vector3.UP,p.yaw+slope)*Vector3.FORWARD)
			var busy:=was in ["hang","climb","vault"]
			if params.has("jump") and rem<=float(params.jump) and not jumped and grounded and not busy:
				jump_hold=3
				jumped=true
			if was=="hang":
				jumped=true # A direct catch consumes the approach jump; do not queue a second jump on the roof.
				hung+=1
				if hung==6:jump_hold=3
			else:hung=0
			key(KEY_C,params.has("slide") and rem<=params.slide and rem>params.slide-5.64)
			key(KEY_E,params.has("grip") and rem<=params.grip and not busy)
			key(KEY_SPACE,jump_hold>0 or (jumped and params.has('wing') and rem>float(params.wing) and not busy))
			jump_hold-=1
			await physics_frame
		if not advanced:
			print("CHAIN STOP ",label, " i",i, " want ",goal, " got ",p.position," actions ",history.slice(-10))
			relax()
			await wait(12)
			return false
	relax()
	await wait(26)
	if not check(board.strikes==old+1 and board.progress==4 and board.phase==1.,"one completed roof ascent"):return false
	check(board._punched.is_visible_in_tree() and not board._fanfold.visible,"correct shutter")
	metres+=travelled
	print("CHAIN ",label, " frames=",frame_clock, " metres=",snappedf(travelled,.01), " actions ",run_flags, " end ",p.position)
	return true
func _run()->void:
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	native="native" in args
	if native and not "promenade" in args:args.append("promenade")
	if native:
		await _native()
		await wait(8)
		print("Station crossover ",assertions-failures,"/",assertions," metres=",snappedf(metres,.1))
		quit(0 if failures==0 else 1)
		return
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	w.build(2,CASES.districts()[2])
	p=PILOT.new()
	root.add_child(p)
	p.configure_glide(true)
	w.apply_results([0,0,0])
	p.set_comfort({"toggle_sprint":false})
	await wait(8)
	for side in ["East","West"]:
		var board:Node=w.get_node_or_null(side+"Punch")
		if check(board!=null,"installed "+side):board.pilot=p
	if "rain" in args:
		var tenant:bool="tenant" in args
		var top:=await simulate("Glass roof" if tenant else "Rain",_rain_path(tenant))
		check(top and run_flags.get("glide",0)>=2 and run_flags.has("wallrun"),"from wall through both galleries")
	elif "recover" in args:
		p.respawn(point(UPPER[0])+Vector3.UP*.045,Vector3.RIGHT)
		await wait(25)
		if await _miss_east():
			check(await simulate("dorm retry",UPPER),"east retry")
		p.respawn(point(LAUNDRY_RUN[0])+Vector3.UP*.045,Vector3.BACK)
		await wait(25)
		if await _miss_west():
			check(await simulate("wash retry",LAUNDRY_RUN),"west retry")
	elif "stairs" in args:
		await _negative()
	elif "spread" in args:
		await _sweep()
	elif not "wash" in args:
		var top:bool=await simulate("East quarters",UPPER)
		check(top and run_flags.has("wallrun"),"upper cut")
	if not "rain" in args and not "recover" in args and not "spread" in args and not "stairs" in args and not "east" in args:
		var wash:bool=await simulate("Wash circuit",LAUNDRY_RUN)
		check(wash and run_flags.has("slide") and run_flags.has("climb"),"wash cut")
	p.queue_free()
	w.queue_free()
	await wait(6)
	quit(0 if failures==0 else 1)


func _promenade() -> void:
	# This override intentionally starts on the same usable floor as promenade.
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	route="arrive east"
	var avenue:=[ [0.,-16.,0.],[22.,-16.,0.],[22.,3.9,0.],[49.,3.9,0.],[49.,7.66,0.],[68.,7.66,0.],[85.,3.9,0.],[107.,3.9,0.],[113.,-1.,0.] ]
	if "rain" in args:avenue.push_front("coordinator")
	if not await run_route(avenue+EAST_STAIRS,false):return
	if "rain" in args:
		var tenant:bool="tenant" in args
		var sky:=await simulate("Glass roof" if tenant else "Rain",_rain_path(tenant))
		if check(sky and run_flags.get("glide",0)>=2 and run_flags.has("wallrun"),"from wall through both galleries"):
			if await run_route(["task_b"],false):
				check((int(s.marks[2][0])&2)==2,"eastern supply on arrival")
		return
	if "recover" in args and not await _miss_east():return
	var success:=await simulate("East quarters",UPPER)
	if not check(success and run_flags.has("wallrun"),"dorm link"):return
	route="return west"
	avenue.reverse()
	if not await run_route([[113.,-1.,0.]]+avenue.slice(1,8)+START.slice(2)+[[-146.,1.43,0.],LAUNDRY_RUN[0]],false):return
	if "recover" in args and not await _miss_west():return
	success=await simulate("Wash circuit",LAUNDRY_RUN)
	if not check(success and run_flags.has("slide") and run_flags.has("climb"),"laundry link"):return
	route="crossing finished"
	await run_route(WASHRETURN.slice(1)+WASHSTAIR,false)

func _sweep()->void:
	# Each trial alters one human-controllable aim or takeoff window,
	# leaving the other turn cues and grips fixed to isolate a narrow input.
	for original:Array in [UPPER,LAUNDRY_RUN]:
		var east:=original==UPPER
		var name:="east" if east else "west"
		var passed:=0
		var count:=0
		for i in range(1,original.size()):
			var control:Dictionary=original[i][3]
			var field:="jump" if control.has("jump") else "slide"
			if not control.has(field):continue
			for amount in [-.65,-.32,.32,.65]:
				var test:=original.duplicate(true)
				test[i][3][field]+=amount
				var label:="%s %d %s %.2f"%[name,i,field,amount]
				var ok:bool=await simulate(label,test)
				passed+=int(ok)
				count+=1
		for rate in [4.8,5.1,5.3,5.97,6.2,6.7]:
			rotations=rate
			var ok:bool=await simulate(name+" turn "+str(rate),original)
			passed+=int(ok)
			count+=1
		rotations=TURN_RATE
		print("SPREAD ",name," entered=",count," passed=",passed)


func _negative() -> void:
	route="safe stairs"
	var east:Node=w.get_node_or_null("EastPunch")
	var west:Node=w.get_node_or_null("WestPunch")
	if east==null or west==null:return
	_fixtures(east,west)
	if not await run_route(DORM_SAFE):return
	check(east.progress==-1 and east.phase==0. and not east._punched.visible,"stair guest in dorm")
	if not await run_route(WASHSTAIR):return
	check(west.progress==-1 and west.phase==0. and not west._punched.visible,"stair guest in laundry")
	route="interruptions"
	# Reach the first landing, then independently respawn and approach from
	# the other side. The frame after a recovery cannot count as a landing.
	if not await run_route(DORM_WALL.slice(0,2)):return
	check(east.progress==1,"actual wall crossing")
	if not await run_route(DORM_SAFE):return
	check(east.progress==-1 and east.strikes==0,"upper landing alone cannot punch")
	if not await run_route(HEAT.slice(0,2)):return
	check(west.progress==0,"actual low pipe crossing")
	if not await run_route(WASHRETURN):return
	check(west.progress==-1 and west.strikes==0,"upper hatch alone cannot punch")
	print("PASS non-punitive stairs and interrupted approaches: ",assertions-failures,"/",assertions)


func _miss_east()->bool:
	route="dorm recovery"
	var clockwork:Node=w.get_node("EastPunch")
	var start:Vector3=p.position
	aim((Vector3(149.9,start.y,11.82)-start).normalized())
	await wait(2)
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)
	for i in 175:
		await physics_frame
		if p.position.x>=146.77:break
	relax()
	await wait(84)
	metres+=start.distance_to(p.position)
	print("Lost contact away from the wall, at ",p.position)
	if not check(p.is_on_floor() and p.position.y<.12 and clockwork.strikes==0,"mailroom floor remains safe"):return false
	return await run_route([[149.,-10.231,0.],[144.517,-10.42,0.]]+EAST_STAIRS.slice(3),false)

func _miss_west()->bool:
	route="laundry recovery"
	var clockwork:Node=w.get_node("WestPunch")
	var altered:=LAUNDRY_RUN.duplicate(true)
	altered[5][3]["jump"]-=.65
	var jumped_too_late:=not await simulate("late baffle",altered,true)
	if not check(jumped_too_late and clockwork.strikes==0,"late jump not credited"):return false
	if not check(p.is_on_floor() and p.position.y<3.73,"return stair is usable"):return false
	return await run_route([[-128.628,-24.41,0.],[-128.628,-17.9,0.],LAUNDRY_RUN[0]],false)


func _fixtures(east:Node,west:Node)->void:
	var space:PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
	for board in [east,west]:
		var first:Node3D=board._fanfold
		var second:Node3D=board._punched
		var angle:=PI*.5-.317 if board==east else -.511
		var front:=Basis(Vector3.UP,angle)*Vector3.BACK
		check(first.is_visible_in_tree() and not second.visible,"neutral flap")
		check(first.global_position.distance_to(second.global_position)<.002,"one shared axle")
		var pivot:=first.global_position
		var on_face:=pivot+front*.436
		var eye:=Vector3(145.11,9.763,17.06) if board==east else Vector3(-132.66,11.779,23.71)
		var is_clear:=PhysicsRayQueryParameters3D.create(eye,on_face,1,[p.get_rid()])
		check(space.intersect_ray(is_clear).is_empty(),"eye to shift plate")
		var lid:=PhysicsRayQueryParameters3D.create(pivot+Vector3.UP*2.,pivot,1,[p.get_rid()])
		var top:=space.intersect_ray(lid)
		check(not top.is_empty() and absf(top.position.y-pivot.y-.762)<.013,"matching instrument case")
	for plate in [Vector3(-133.313,4.42,38.333),Vector3(-132.694,8.23,26.447)]:
		for side in [-1.,0.,1.]:
			var point_on_tread:Vector3=plate+Vector3.RIGHT*float(side)
			var probe:=PhysicsRayQueryParameters3D.create(point_on_tread+Vector3.UP*.27,point_on_tread-Vector3.UP*.1,1,[p.get_rid()])
			var floor_hit:=space.intersect_ray(probe)
			check(not floor_hit.is_empty() and absf(floor_hit.position.y-plate.y)<.012,"broad flush tread")
