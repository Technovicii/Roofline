extends SceneTree
## Blender dimensions and real game input are tested separately. Route
## coordinates are the authoring survey [east,north,up], not engine axes.
const KEYS = preload("res://game/keybindings.gd")
const STAGE = preload("res://game/openstory/stage.gd")
const CASES = preload("res://game/openstory/cases.gd")
const PILOT = preload("res://game/player.gd")
var w
var p
var s
var game
var native := false
var pressed := {}
var failures := 0
var assertions := 0
var metres := 0.
var route := ""
var target := ""
var events := []
var detailed := false

func _initialize() -> void:
	call_deferred("_run")

func wait(frames:int) -> void:
	for i in frames:
		await physics_frame

func check(ok: bool, msg: String) -> bool:
	assertions += 1
	if not ok:
		failures += 1
		print("FAIL ", route, " / ",msg, " at ",p.position if is_instance_valid(p) else null, " state=",p.state if is_instance_valid(p) else null)
	return ok

func key(code:int,down:bool) -> void:
	if pressed.get(code,false)==down:return
	pressed[code]=down
	var k:=InputEventKey.new()
	k.physical_keycode=code
	k.keycode=code
	k.pressed=down
	Input.parse_input_event(k)
	Input.flush_buffered_events()

func tap(code:int) -> void:
	key(code,true)
	await wait(2)
	key(code,false)
	await wait(4)

func relax() -> void:
	for code in pressed.keys(): key(code,false)

func point(step:Variant) -> Vector3:
	if step is String:return w.anchors[step]
	return Vector3(step[0],step[2],-step[1])

func aim(axis: Vector3) -> void:
	var yaw := atan2(-axis.x,-axis.z)
	if native and DisplayServer.get_name()!="headless":
		var ev := InputEventMouseMotion.new()
		ev.screen_relative=Vector2(-angle_difference(p.yaw,yaw)/p.sensitivity,0.)
		ev.relative=ev.screen_relative
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	else:
		p.yaw=yaw
		p.aim.rotation.y=yaw

func walk(step:Variant) -> bool:
	var goal := point(step)
	var d:Vector3=goal-p.position
	d.y=0.
	if d.length()<.72 and absf(goal.y-p.position.y)<.31:return true
	var axis:=d.normalized()
	var opts:Dictionary=step[3] if step is Array and step.size()>3 else {}
	aim(axis)
	await wait(1)
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)
	var hit:=false
	var jumped:=false
	var jump_hold:=0
	var hanging:=0
	var history:=""
	var last:Vector3=p.position
	var peak:=last.y
	var previous:=""
	var soared:=false
	for frame in 180+int(d.length()*17):
		var pos:Vector3=p.position
		metres+=pos.distance_to(last)
		last=pos
		peak=maxf(peak,pos.y)
		var remaining:float=(goal-pos).dot(axis)
		var floor_contact:bool=p.is_on_floor()
		if not soared and p.glide.active:
			soared=true
			history+="glide@%.1f "%remaining
			if detailed: print("  ",frame," glide ",snappedf(remaining,.01),"m ",pos)
		if previous!=p.state:
			previous=p.state
			history+="%s@%.1f "%[previous,remaining]
			if detailed: print("  ",frame, " ",p.state, " ",snappedf(remaining,.01),"m ",pos)
		if floor_contact and absf(pos.y-goal.y)<.267 and remaining<1.13 and remaining> -1.61 and not p.state in ["vault","slide","hang","climb"]:
			hit=true
			break
		if pos.y< -2.7 or remaining< -5.5:break
		if floor_contact and opts.has("jump") and not jumped and remaining<=float(opts.jump):
			jumped=true
			jump_hold=3
		if p.state=="hang":
			hanging+=1
			if hanging==10:jump_hold=3
		else:
			hanging=0
		var busy:bool=p.state in ["vault","hang","climb"]
		key(KEY_E,not busy and opts.has("grip") and remaining<opts.grip)
		key(KEY_SPACE,jump_hold>0 or (not busy and jumped and opts.has("wing") and remaining>float(opts.wing)))
		key(KEY_C,opts.has("slide") and remaining<opts.slide and remaining>opts.slide-5.41)
		jump_hold-=1
		await physics_frame
	relax()
	await wait(21)
	var success:bool=hit and p.position.distance_to(goal)<1.93 and absf(p.position.y-goal.y)<.29
	if detailed or not success:
		print("  cross ",route,": ",goal," got ",p.position," max=",snappedf(peak,.01)," / ",history.left(200))
	if not check(success, "reach %s"%[goal]):return false
	if opts.has("require") and not check(str(opts.require) in history,"expected "+str(opts.require)+", got "+history.left(140)):return false
	return true
const WEST = [[-143,34,5.4],[-142,50,5.72,{"jump":12.26}],[-143,62.8,8.19,{"jump":9.9,"grip":9}],[-145,77,10.42,{"jump":10.95,"grip":8.8}],"task_a"]
const EAST = [[132,-1,0],[132,61,15.2],[135,97,11.5,{"jump":28.23,"wing":4.3}],"task_b"]
const START = ["coordinator",[0,-16,0],[-22,-16,0],[-22,.2,0],[-46,.2,0],[-46,6.52,0],[-68,6.52,0],[-143,1.5,0]]
const INTERCHANGE = [[-120,76,0,{"jump":18.3}],[-120,118,0],[113,118,0],[113,-1,0]]
const RETURN = [[113,96,0],[113,-1,0],[107,3.9,0],[85,3.9,0],[68,7.66,0],[49,7.66,0],[49,3.9,0],[22,3.9,0],[22,-14.3,0],[22,-16,0],[3.99,-16,0],"visitor_0",[4.236,-22.52,0],[7.82,-22.52,0]]
const DROP = [[13.9,-22.52,3.6],[16.93,-22.65,3.6],[20.15,-26.55,4.95],[21.53,-31,4.95],[35,-31,5.6,{"jump":10.48}]]
const BELL = [[0,46,0],[-5.4,46,0],[-5.4,64,0],[0,67,0],[0,97,9.36],[0,125,10.25,{"jump":23.07}],[0,123.85,10.25],[41,123.85,10.25],"visitor_1",[48,127,10.25],[48,148,8.8],[79,148,11.9],[95,148,10.1,{"jump":12.55}],[95,156,10.1],[95,162,11.96,{"jump":5.3,"grip":7.3}],[95,177,12,{"jump":13.5}],"bell_pad"]
const WIND = [[36,124,10.25],[42.6,127,10.25],[0,127,18.7],"lookout",[-6,130,18.7],[-6,147,23.6],[2,184,23.6,{"jump":32.28,"wing":7.9}],"echo_2"]
const POST = [[80,-46,0],[80,-78,5.95],[80,-90,7.96,{"grip":10.2}],[93,-90,7.96,{"slide":8.9}],[107,-90,8.18,{"jump":10.2}],[106,-101,10.25,{"grip":9}],"optional2_a"]
const GARDEN = [[-111,-81,0],[-111,-110,5.6],[-111,-123,5.6,{"jump":9.4}],[-111,-131,7.35,{"grip":7.6}],"echo_1"]
const CARGO = [[140,-101.7,0],[141.2,-135.8,11.05],[147,-157,11.18,{"jump":19.32}],"echo_0"]
const RECARGO = [[132,-155.5,0],[132,-133,7.30],[135.86,-133.,9.12,{"grip":3.65}],[140.1,-133.,11.05,{"grip":3.29}],[141.15,-136.,11.05],[147,-157,11.18,{"jump":19.41}],"echo_0"]
const CARGO_CLEAN = [[140.,-101.7,0],[140,-136.,11.05],[147,-157.,11.18,{"jump":19.44}],"echo_0"]
const INSIDE = [[144.2,-136,0],[144.1,-148,1.03],[151,-148,1.03],[151,-162,1.03],[143,-162,1.03],[143,-172,0]]
const RECOVER = [[132,60,15.2],[132,84,5.31,{"jump":15.46}],[145,78,5.31],[145,48,15.2],[139,48,15.2],[139,59,15.2],[132,62,15.2]]
const ALT = [[-162,22,0],[-162,49,8.19],[-162,61.5,8.19,{"slide":9.24}],[-155,61.5,8.19],[-155,75,8.19,{"jump":8.92}],[-145,74,10.42,{"jump":7.92,"grip":7.13}]]
const WESTHIGH = [[-16,-12,0],[-16,10,5],[-37,10,5],[-48.5,10.85,5.6,{"jump":8.83}],[-46,27,5.6],[-57,27,5.6],[-81,27,8.2],[-82,25,8.2],[-104,25,10.9],[-104,32,10.9],[-143,32,5.4,{"jump":32.11,"wing":5.61}]]
const EASTHIGH = [[16,-16,0],[16,12,5.15],[39,12,5.15],[39,15,5.15],[53,15,4.54,{"jump":11.8}],[57,19,4.54],[86,19,5.8],[86,25,5.8],[86,45,7.3,{"jump":16.97,"grip":14.7}],[108,45,13.55],[132,45,11.136,{"jump":18.39,"wing":5.7}]]
const MED = ["optional_npc",[-22,-1.8,0],[-22,-16,0],[-9.5,-16,0],[-9.5,-12.5,1.3,{"grip":4}],[-9.5,-7,3.55,{"grip":7}],"optional_a",[-15,13.9,5,{"jump":4.25,"grip":4.1}],[-18,10,5],[-35,10,5],[-35,4.5,5],[-35,-4.95,4.1,{"jump":9.42}],[-39,-12,4.1],[-39,-20.37,3.88,{"jump":7.92}],[-39,-27.02,5.2,{"jump":5.79,"grip":5.91}],"optional_b"]
const EAST_STAIRS = [[132.,-1.,0.],[135.243,-13.113,0.],[143.781,-13.113,0.],[144.517,-23.823,0.],[141.89,-24.783,0.],[141.89,-10.713,3.79],[139.432,-9.247,3.79]]
const DORM_WALL = [[139.432,-9.247,3.79],[156.379,-9.247,3.79,{"jump":11.973,"require":"wallrun"}],[155.336,-12.153,3.79],[155.336,-17.062,5.126,{"jump":6.13,"grip":4.656}],[150.99,-17.062,6.57,{"jump":5.87,"grip":4.373}],[144.644,-17.062,8.2,{"jump":5.11,"grip":4.91}]]
const DORM_SAFE = [[147.542,-30.2,0.],[147.542,-24.938,0.],[158.263,-24.938,3.79],[158.263,-21.136,3.79],[144.021,-21.136,8.2]]
const DORM_RETURN = [[144.644,-17.062,8.2],[140.038,-17.062,8.2],[128.34,-17.062,6.7,{"jump":10.86}],[122.466,-10.91,6.7],[105.,-3.288,.364]]
const LAUNDRY = [[-146.,-18.,0.],[-146.,-26.625,1.219,{"jump":5.66}],[-146.,-32.471,2.581,{"jump":5.71,"grip":4.72}],[-146.,-39.671,4.42,{"jump":5.89,"grip":5.8}]]
const HEAT = [[-146.,-39.671,4.42],[-132.694,-39.671,4.42,{"slide":9.63}],[-132.694,-33.107,5.147,{"jump":5.97}],[-132.694,-29.634,6.639,{"jump":4.18,"grip":4.36}],[-132.694,-26.709,8.23,{"jump":3.01,"grip":3.86}],[-132.694,-22.6,10.2,{"jump":3.52,"grip":4.7}]]
const WASHSTAIR = [[-128.628,-18.,0.],[-128.628,-39.671,4.42],[-150.034,-39.671,4.42,{"slide":13.73}],[-150.034,-27.151,6.72],[-137.671,-27.151,10.2],[-138.94,-22.537,10.2],[-139.,-3.41,0.]]
const WASHFLOOR = [[-155.53,-29.241,0.],[-141.53,-29.241,0.],[-141.53,-35.72,0.],[-146.,-35.72,0.],[-146.,-44.35,0.]]
const WASHRETURN = [[-132.694,-22.6,10.2],[-139.,-22.6,10.2],[-139.,-3.42,0.],[-146.,-4.,0.],[-146.,-18.,0.]]
const NORTH_IN = [[134.43,124.,10.25],[134.43,141.,12.5,{"jump":11.12,"grip":8.7}],[129.,151.,12.5],[129.,168.,14.103,{"jump":9.35}],[128.,178.,14.9,{"grip":8.9}],"station_vista_0"]
const NORTH_OUT = [[127.,188.,14.90],[127.,181.92,14.9],[135.63,182.,14.90],[151.7,183.67,13.70,{"jump":13.588}],[154.,179.,13.70],[154.,144.25,5.22,{"jump":23.31,"wing":10.8}],[154.,127.,10.25],[134.43,124.,10.25]]
const NORTH_LOW = [[175.46,154.,0.],[175.46,191.41,12.40],[166.,191.41,13.7,{"grip":6.1}],[155.,176.58,13.7],[130.,176.58,14.9,{"slide":15.25}],"station_vista_0"]
const KILN_IN = [[-153.8,-17.881,0.],[-181.,-17.881,10.3],[-181.,7.375,14.6],[-172.81,7.72,14.6],[-171.27,15.81,16.115,{"jump":7.56,"grip":5.8}],[-164.,15.98,16.16,{"jump":8.}],[-164.,25.78,18.58,{"slide":8.11}],[-164.,40.,18.39],[-164.,55.52,18.51,{"slide":8.5}],"station_vista_1"]
const KILN_OUT = [[-164.,82.5,17.77],[-168.12,83.94,18.13],[-193.,84.,12.2,{"jump":20.14,"wing":7.99}],[-192.,75.,12.2],[-192.,57.,14.4],[-193.,46.,14.4],[-193.,30.,12.,{"jump":12.47}],[-189.,14.,12.],[-189.,-11.,10.3],[-181.,-17.881,10.3],[-153.8,-17.881,0.]]
const KILN_CROSS = [[-110.03,33.,10.9],[-110.03,52.03,17.61],[-121.,52.03,17.66],[-121.,67.32,17.73],[-164.,67.32,17.73],"station_vista_1"]
const SILL_IN = [[-21.,-163.4,0.],[-21.,-191.,10.2],[-14.29,-191.,10.2],[-14.29,-185.59,10.2],[1.59,-185.59,10.2],[1.59,-201.43,12.30,{"grip":15.4}],[26.43,-201.43,13.893,{"grip":4.83}],[46.6,-201.43,15.2,{"grip":19.2}],[62.62,-201.43,17.5,{"jump":11.46,"grip":6.93}],"station_vista_2"]
const SILL_OUT = [[70.,-201.5,17.5],[78.,-201.5,17.5],[78.,-194.56,17.5],[84.,-162.,12.9,{"jump":27.241,"wing":5.1}],[80.,-161.89,12.9],[61.,-161.89,10.8,{"jump":15.66}],[39.5,-161.89,7.,{"jump":13.65,"wing":7.3}],[-21.,-161.89,7.],[-21.,-174.2,3.874]]
const SILL_DOWN = [[70.,-201.5,17.5],[79.,-201.5,17.5],[79.,-192.57,17.5],[89.,-192.57,13.1],[89.,-190.,13.1],[105.,-190.,13.1],[105.,-165.,14.7],[114.,-165.,14.7],[114.,-118.,0.]]
var ROUTES = {
	"guest":EAST_STAIRS,"wall":DORM_WALL,"quiet":DORM_SAFE,"dorm_out":DORM_RETURN,
	"wash":LAUNDRY,"baffle":HEAT,"staff":WASHSTAIR,"ground_wash":WASHFLOOR,"wash_back":WASHRETURN,
	"north":NORTH_IN,"north_out":NORTH_OUT,"north_low":NORTH_LOW,
	"kiln":KILN_IN,"kiln_out":KILN_OUT,"kiln_link":KILN_CROSS,
	"sill":SILL_IN,"sill_out":SILL_OUT,"sill_down":SILL_DOWN,
	"west":START+WEST, "east":EAST,"west_return":INTERCHANGE,"east_return":RETURN,
	"bell":BELL,"wind":WIND,"post":POST,"tea":GARDEN,"cargo":CARGO,
	"recargo":RECARGO,"clean_cargo":CARGO_CLEAN,"coach":INSIDE,"recover":RECOVER+EAST.slice(2),"alternate":ALT+["task_a"],
	"west_high":WESTHIGH+WEST,"east_high":EASTHIGH+EAST.slice(1),"med":MED,"drop":DROP
}

func run_route(list:Array,reset:bool=true) -> bool:
	var at:=0
	if reset:
		p.respawn(point(list[0])+Vector3.UP*.055,Vector3.FORWARD)
		await wait(12)
		at=1
	var start := metres
	for i in range(at,list.size()):
		if not await walk(list[i]):return false
		if native and list[i] is String and str(list[i]) not in ["lookout","echo_0","echo_1","echo_2"]:
			if not await interact(str(list[i])):return false
	print("PASS ",route," steps=",list.size()-at," metres=",snappedf(metres-start,.1))
	return true

func _standalone() -> void:
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	w.build(2,CASES.districts()[2])
	p=PILOT.new()
	root.add_child(p)
	p.configure_glide(true)
	w.apply_results([0,0,0])
	p.set_comfort({"toggle_sprint":"toggle" in args})
	if w.has_node("EastPassenger"): w.get_node("EastPassenger").pilot=p
	await wait(8)
	print("Plateau ",w.bounds," anchors=",w.anchors.size()," features=",w.atlas.size())
	check(w.bounds==Vector2(216,212),"station restored")
	check(w.has_meta("east_lift_ready"),"passenger lift")
	check(w.has_meta("call_train"),"signal")
	check(w.has_meta("station_train"),"train clock")
	check(get_nodes_in_group(&"v64_lift").size()>=4,"wind")
	if "audit" in args or "all" in args:
		_check_devices()
		await _surface_audit()
		await _check_cylinders()
		await _motion_audit()
	for id:String in ROUTES:
		if not (id in args or "all" in args):continue
		route=id
		if id=="west_return":await run_route(["task_a"]+INTERCHANGE)
		elif id=="east_return":await run_route(["task_b"]+RETURN)
		elif id=="bell":await run_route(["spawn"]+BELL)
		elif id=="west":await run_route(["spawn"]+START+WEST)
		else:await run_route(ROUTES[id])
	p.queue_free()
	w.queue_free()
	await wait(5)

var args: PackedStringArray
func _run() -> void:
	args=OS.get_cmdline_user_args()
	if args.size()==0:args.append("all")
	detailed="detail" in args
	native="native" in args
	if native: await _native()
	else: await _standalone()
	print("Station walk: ",assertions-failures,"/",assertions," checks, metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)

func interact(id:String) -> bool:
	var delta:Vector3=w.anchors[id]-p.position
	delta.y=0
	if delta.length()>.175:aim(delta.normalized())
	await wait(14)
	if not check(s._near==id,"interaction %s (sensed %s)"%[id,s._near]):return false
	await tap(KEY_ENTER)
	await wait(16)
	print("  contact ",id," flow=",s.flow," flags=",s.marks[2]," trial=",s.trials.active)
	if s.flow=="viewfinder":
		if not check(not p.visible and s._talk_cam.current, "view camera"):return false
		var line:Node = w.get_node("NorthLine")
		var clock:float=line.elapsed
		var position:Vector3=p.position
		var alarm:float=w.get_meta("station_train").call().remaining
		await wait(32)
		check(line.elapsed>clock+.449,"life outside frame")
		check(absf(float(w.get_meta("station_train").call().remaining)-alarm)<.02 and position.distance_to(p.position)<.01,"challenge and player paused")
		await tap([KEY_TAB,KEY_E,KEY_ESCAPE][int(id.right(1))])
		if not check(p.visible and p.get("camera").current, "camera returned"):return false
	elif s.flow=="console":
		for k in [KEY_UP,KEY_RIGHT,KEY_UP,KEY_UP,KEY_RIGHT,KEY_UP,KEY_ENTER]:
			await tap(k)
		await wait(34)
		if s.flow=="dialog":await tap(KEY_ESCAPE)
	elif s.flow=="dialog":
		await tap(KEY_ENTER)
	await wait(24)
	return check(s.flow=="play","resume after "+id+" / "+s.flow)

func _native() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file="user://station-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await wait(22)
	await tap(KEY_F5)
	await wait(21)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	await wait(69)
	s=game.story
	w=s.stage
	p=game.player
	route="F5"
	if check(s.current==2 and s.flow=="play","cloudline "+str(s.current)+"/"+s.flow):
		p.set_comfort({"toggle_sprint":"toggle" in args})
		if "promenade" in args:
			await _promenade()
		elif "dorm" in args:
			route="shift"
			await run_route([[0.,-16.,0.],[22.,-16.,0.],[22.,3.9,0.],[49.,3.9,0.],[49.,7.66,0.],[68.,7.66,0.],[85.,3.9,0.],[107.,3.9,0.],[113.,-1.,0.]]+EAST_STAIRS+DORM_WALL.slice(1)+DORM_RETURN.slice(1),false)
		elif "wash" in args:
			route="washhouse"
			if await run_route(START.slice(1)+[[-146.,1.43,0.]]+LAUNDRY+HEAT.slice(1)+WASHRETURN.slice(1),false):
				await run_route(WASHSTAIR,false)
		elif "lift" in args:
			await _lift()
		elif "clinic" in args:
			await medicine()
		elif "bell" in args:
			route="dispatch"
			if await run_route(BELL,false):
				await wait(560)
				await interact("bell_pad")
				await wait(310)
				await interact("bell_pad")
				check(s.trials.active==-1 and s.trials.street.dispatch,"bell signed off")
		else:
			route="main"
			if await run_route(START+WEST+INTERCHANGE+EAST+RETURN,false):
				check(s.marks[2][0]>=3,"both circuits")
				await wait(358)
				if check(w.get_meta("east_lift_ready").call()==1,"boarding") and await run_route(DROP+["east_drop"],false):
					check(s.trials.active==-1 and s.trials.street.ridden,"lift signed off")
	s.leave()
	await wait(8)
	game.queue_free()
	await wait(5)

func medicine() -> void:
	route="Clinic"
	if not await run_route([[0,-16,0],[-22,-16,0],[-22,-1.8,0]],false):return
	for run in 3:
		if run!=0:
			if not await run_route([[-38,-33.,5.2],[-26,-33.,4.50,{"jump":9.4}],[-17.5,-33.,0],[-22,-33.,0],[-22,-1.8,0]],false):return
		if not await run_route(MED.slice(0,7),false):return
		if run and not check(s._replay_step==1,"replay started"):return
		if run==1:
			await wait(26)
			var prior:float=s._replay_time
			await tap(KEY_R)
			check(s.delivery.trial_faults==1 and s._replay_time>=prior+5. and s._replay_time<prior+5.3,"reset cost")
			await wait(32)
		var start:=metres
		if not await run_route(MED.slice(7),false):return
		check(s.delivery.clean[2][1]>0 and s.delivery.halfway[2][1]>0,"recorded route")
		if run!=0:check(s.delivery.trial_mid>0 and s.delivery.trial_faults==(1 if run==1 else 0),"split time")
		print("  MEDICAL ",run," distance=",snappedf(metres-start,.1),"m, ",s.delivery.stats(2,1,s.best)," flags=",s.marks[2]," replay=",s._replay_job, " trialFaults=",s.delivery.trial_faults)

func _lift() -> void:
	route="passenger car"
	var car=w.get_node("EastPassenger")
	var initial:=Vector3(7.82,.005,22.52)
	var gate:=Vector3(4.2,.005,22.52)
	var place:=Vector3(13.25,3.60,22.52)
	p.respawn(initial+Vector3.UP*.082,Vector3.RIGHT)
	await wait(422)
	check(car.trips()==0 and p.position.distance_to(initial)<.17,"stationary before current")
	w.apply_results([15,0,0])
	await wait(184)
	check(car.progress>.23 and car.progress<.55,"first ascending")
	await tap(KEY_TAB)
	var frozen:Vector3=car.position
	await wait(78)
	check(s.flow=="journal" and frozen.distance_to(car.position)<.002,"mid-lift pause")
	await tap(KEY_TAB)
	await wait(215)
	check(car.trips()==1 and absf(p.position.y-3.6)<.196,"carried upstairs")
	await wait(300)
	check(car.trips()==1 and absf(p.position.y-3.6)<.196,"upper dwell")
	await wait(313)
	check(car.trips()==1 and p.position.distance_to(initial)<.17,"returned downstairs")
	await wait(366)
	check(car.trips()==2 and absf(p.position.y-3.6)<.196,"repeat ascent")
	if not await walk([place.x,-place.z,place.y]):return
	await wait(590)
	check(car.trips()==2 and car.progress<=.001 and p.position.distance_to(place)<1.04,"empty descent after leaving")
	if not await walk([2.35,-22.52,0.]):return
	if not await walk([7.82,-22.52,0.]):return
	await wait(366)
	check(car.trips()==3 and absf(p.position.y-3.6)<.196,"third ascent")
	# Walk off the western lip, then back underneath the cab as a
	# passenger at street level. The sensor must hold the cab open.
	if not await walk([.5,-22.52,0.]):return
	if not await walk([7.82,-22.52,0.]):return
	await wait(618)
	check(car.trips()==3 and car.progress>=.999 and p.position.distance_to(initial)<.34,"no crush while beneath")
	if not await walk([gate.x,-gate.z,gate.y]):return
	await wait(627)
	check(car.trips()==3 and car.progress<=.001,"doorway vacated")
	w.apply_results([0,0,0])
	await wait(8)
	check(car.position.distance_to(initial)<.01,"deactivated")



func _promenade() -> void:
	# One continuous run, from F5 through three landmarks with no transfers.
	# Moving between districts is never faked by resetting the character.
	var reduced := "still" in args
	game.settings.options.reduced_motion=reduced
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":reduced})
	check(s.reduce_motion()==reduced,"motion preference")
	if not "kiln" in args and not "sill" in args:
		route="bay"
		if not await run_route(BELL.slice(0,8)+NORTH_IN+NORTH_OUT.slice(1),false):return
		route="trolley"
		if not await run_route([[44.,127.,10.25],[0.,127.,18.7],[-46.,127.,10.25],[-154.,127.,10.25],[-154.,103.,0.],[-176.38,103.,0.],[-176.38,-11.6,0.],[-153.8,-11.6,0.]],false):return
	if not "sill" in args:
		route="red iron"
		if "kiln" in args:
			if not await run_route(START.slice(1)+[[-143.,-17.88,0.]],false):return
		if not await run_route(KILN_IN+KILN_OUT.slice(1),false):return
		route="crossing"
		if not await run_route([[-143.,-17.88,0.],[-143.,1.5,0.],[-68.,6.52,0.],[-46.,6.52,0.],[-46.,.20,0.],[-22.,.20,0.],[-22.,-16.,0.],[0.,-16.,0.],[0.,-39.,0.],[-14.,-39.,0.]],false):return
	else:
		if not await run_route([[0.,-39.,0.],[-14.,-39.,0.]],false):return
	route="light"
	if not await run_route([[-14.,-110.,1.03],[-14.,-138.,.18],[-14.,-152.2,4.89],[-23.4,-152.2,0.]]+SILL_IN+SILL_OUT.slice(1),false):return
	if not ("sill" in args or "kiln" in args):
		check((s.observations[2]&7)==7,"three recorded windows")


func _surface_audit()->void:
	# Deliberately ask for another material as fallback, so an unannotated
	# surface cannot pass as correct just by matching the normal default.
	route="shoe samples"
	var audio=preload("res://game/sound.gd").new()
	audio.set_story_surface(2,0.,p)
	var sample_points=[
		[0.,-40.,0.,0,"station square"],
		[113.,1.,0.,0,"street"],
		[-9.5,14.66,3.55,1,"medicine car"],
		[9.,-4.,2.89,1,"eastern car"],
		[9.,11.,1.17,1,"flatbed"],
		[141.77,-9.649,3.79,3,"wood gallery"],
		[155.71,-12.076,3.79,3,"wood return"],
		[-133.313,-38.333,4.42,1,"wash deck"],
		[-132.694,-33.107,5.147,1,"heat baffle"],
		[-132.,146.,1.14,3,"car: same place below"],
		[-132.,146.,4.78,1,"car: same place above"],
		[-138.375,138.13,4.78,1,"diner south catwalk"],
		[-138.375,149.43,4.78,1,"diner north catwalk"],
		[-132.,166.032,9.53,1,"steel receiver"],
		[-132.,172.48,12.,0,"north concrete"],
		[-161.21,114.,23.843,1,"boiler takeoff"],
		[-43.,180.81,12.14,3,"wood stair over paving"],
		[-43.,180.81,8.60,0,"paving below stair"],
		[-34.123,175.02,15.22,3,"theatre timber span"],
		[-34.123,168.18,15.22,3,"theatre timber takeoff"],
		[-29.964,166.716,7.52,0,"tower return"],
		[-98.659,180.198,14.864,3,"theatre timber bench"],
		[-98.659,179.40,14.4,0,"concrete by theatre bench"],
		[-132.,155.154,1.14,3,"timber floor by north door"],
		[-132.,155.154,4.78,1,"steel roof above north door"],
		[-132.,164.38,9.53,1,"receiver steel leading edge"]
	]
	for marker in sample_points:
		p.respawn(point(marker)+Vector3.UP*.05,Vector3.RIGHT)
		await wait(18)
		var id:int=audio._surface_at_step()
		if detailed:print(marker[4]," material ",id," at ",p.position)
		check(absf(p.position.y-float(marker[2]))<.085 and p.is_on_floor() and id==marker[3],str(marker[4])+" sound "+str(id))
	# The southern and northern catwalk use identical dimensions.
	# Pooling may share the shape, never the physical owner or its tag.
	var pair:Array[CollisionShape3D]=[]
	for node in w._static.get_children():
		if node is CollisionShape3D and absf(node.position.x+138.375)<.01 and absf(node.position.y-4.49)<.01:
			pair.append(node)
	if check(pair.size()==2,"both car catwalks"):
		check(pair[0]!=pair[1] and (pair[0].shape==pair[1].shape)==w._pool_static_shapes,"shape pooling flag")
		check(not pair[0].shape.has_meta(&"v64_footstep") and pair[0].has_meta(&"v64_footstep") and pair[1].has_meta(&"v64_footstep"),"tags stay on owners")
	audio.free()


func _check_devices() -> void:
	route="devices"
	var offsets:Dictionary=w.get_meta("v64_device_offsets",{})
	if not check(offsets.size()==6,"all six task props separated"):return
	var space:PhysicsDirectSpaceState3D=w.get_world_3d().direct_space_state
	for id:String in offsets:
		var anchor:Vector3=w.anchors[id]
		var expected:Vector3=anchor+offsets[id]
		var prop:Node3D=w.find_child("Post_"+id+"_*",true,false)
		if not check(is_instance_valid(prop),"real station prop "+id):continue
		check(prop.global_position.distance_to(expected)<.002,"outside landing "+id)
		var lamp:Node3D=w.equipment[id]
		check(absf(lamp.global_position.x-expected.x)<.002 and lamp.global_position.y>expected.y,"lamp aligned "+id)
		var extent:=AABB(expected,Vector3.ZERO)
		for m:MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
			extent=extent.merge(m.global_transform*m.get_aabb())
		var near:=Vector3(clampf(anchor.x,extent.position.x,extent.end.x),anchor.y,clampf(anchor.z,extent.position.z,extent.end.z))
		check(near.distance_to(anchor)>.387,"standing room "+id)
		if detailed:print("device ",id," clearance ",snappedf(near.distance_to(anchor),.01)," prop extents ",extent.size)
		var free:=true
		for fx in [-1.,0.,1.]:
			for fz in [-1.,0.,1.]:
				# Inset probes on flat mounting footprints, not on the cable lips.
				var pt:=expected+Vector3(fx*.239,0.,fz*.171)
				var query:=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*.57,pt-Vector3.UP*.08,1,[p.get_rid()])
				var support:Dictionary=space.intersect_ray(query)
				if support.is_empty() or absf(support.position.y-expected.y)>.05:free=false
		check(free,"base sits on platform "+id)

func _check_cylinders() -> void:
	route="station power"
	var line:Node=w.get_node("NorthLine")
	if not check(line.drums.size()==2,"both laundry drums installed"):return
	var first:Node3D=line.drums[0]
	var second:Node3D=line.drums[1]
	var before:=Vector2(first.rotation.x,second.rotation.x)
	await wait(17)
	check(Vector2(first.rotation.x,second.rotation.x).distance_to(before)<.0001,"motors idle before restoration")
	w.apply_results([7,0,0])
	await wait(14)
	var after:=Vector2(first.rotation.x,second.rotation.x)
	check(angle_difference(before.x,after.x)>.08 and angle_difference(before.y,after.y)<-.08,"counter-rotation after restoration")
	w.apply_results([0,0,0])
	await wait(14)
	check(Vector2(first.rotation.x,second.rotation.x).distance_to(after)<.0001,"motors stop on power loss")


func _motion_audit() -> void:
	# This is a deterministic schedule/mesh audit, not a route proof.
	route="nightline"
	var line:Node=w.get_node("NorthLine")
	var signal_box:Node=w.get_node("SignalBox")
	if not check(line.inbound!=null and line.following!=null,"local components"):return
	if not check(line.cups!=null and line.clock!=null,"moving brass details"):return
	if not check(signal_box.rolling.size()==2 and signal_box.standby!=null,"outer components"):return
	var lamps:=0
	for lamp:Node3D in line.lanterns:
		if not str(lamp.name).begins_with("Moving_Shore"):continue
		var light:=lamp.get_child(0) as Node3D
		check(light and not light.visible and light.position.length()<.01,"dark glass indexed "+str(lamps))
		lamps+=1
	check(lamps==11,"paper lamp count")
	w.apply_results([7,0,0])
	await wait(2)
	for lamp:Node3D in line.lanterns:
		if str(lamp.name).begins_with("Moving_Shore"):
			check(lamp.get_child(0).is_visible_in_tree(),"shade powered")
	w.apply_results([0,0,0])
	await wait(2)
	line.set_process(false)
	signal_box.set_process(false)
	var shuttle:Node3D=line.stock
	var local2:Node3D=line.following
	for fps:int in [30,60,144]:
		line.elapsed=3594.
		line._animate(0.)
		var ok:=true
		var pass_count:=0
		var old_flag:bool=line.inbound.visible
		var sweep:float=line.clock.rotation.z
		for frame in 36*fps:
			line._animate(1./fps)
			var flag:bool=line.inbound.visible
			var gap:float=absf(shuttle.position.x-local2.position.x)
			if absf(gap-315.)>.002:ok=false
			if absf(shuttle.position.z+228.)>.01 or absf(local2.position.z+228.)>.01:ok=false
			if absf(maxf(shuttle.position.x,local2.position.x)-98.)<34. and not flag:ok=false
			if old_flag!=flag and flag and frame>1:pass_count+=1
			old_flag=flag
		check(ok and pass_count==2 and absf(line.clock.rotation.z-sweep)>.2,"headway, lamp and loop "+str(fps))
		for test in range(2):
			check(signal_box.request(),"dispatch")
			var track:int=(signal_box.serial-1)%2
			check(not signal_box.request(),"concurrent train rejected")
			var lit_frames:=0
			ok=true
			for frame in int(8.24*fps):
				signal_box._process(1./fps)
				var car:Node3D=signal_box.rolling[track]
				var remaining:float=signal_box.forecast().remaining
				if signal_box.beacon.visible:
					if signal_box.standby.visible or not car.visible:ok=false
					lit_frames+=1
				if absf(remaining)<.5/fps:
					var leading := car.position+car.basis.x*19.521
					if absf(leading.x-95.)>52./fps or absf(leading.y-23.)>.01:ok=false
					if absf(car.position.z+235.55+6.26*track)>.01:ok=false
			check(ok and abs(lit_frames-3*fps)<=1 and not signal_box.forecast().running,"measured train window")
			for frame in 3*fps:signal_box._process(1./fps)
			var other:Node3D=signal_box.rolling[1-track]
			if signal_box.serial>1:check(not other.visible,"previous service clear")
	print("Local service and dispatch checked at 30, 60 and 144 fps.")
