extends "res://tests/v64_station_walk.gd"
## The clockwise and counter-clockwise arcs, the stairs and the lower
## machinery are optional connections, not a required sequence. The same
## tests also use F5 from the main screen with no checkpoint reset.
const ENTRY=[
 [-132.694,-22.782,10.2],[-132.694,-23.86,10.2],
 [-115.82,-23.86,9.34,{"jump":10.53,"grip":8.9}],
 [-110.25,-23.86,9.34],
 [-110.25,-15.687,10.876,{"jump":6.31,"grip":5.991}]]
const EXIT=[[-108.279,16.261,10.9,{"jump":8.294,"grip":7.8}],[-104.,18.854,10.9]]
const BACK_MAIN=[
 [-110.25,-15.772,10.876],
 [-110.25,-26.817,9.34,{"jump":9.714}],
 [-114.911,-26.817,9.34],
 [-127.116,-26.817,10.2,{"jump":8.968,"grip":7.187}],
 [-127.116,-23.86,10.2],
 [-132.694,-23.86,10.2]]
const LOW=[
 [-122.262,-21.325,0.],
 [-122.262,-5.318,5.372],
 [-107.35,-5.318,5.372],[-107.35,-2.28,5.372],
 [-94.724,-2.28,0.]]
const UP=[
 [-110.25,-5.391,5.372],
 [-110.25,-2.39,6.663,{"jump":3.52,"grip":3.4}],
 [-110.25,1.644,8.111,{"jump":4.375,"grip":4.188}],
 [-110.25,3.929,9.393,{"jump":2.652,"grip":2.64}],
 [-110.25,6.9,10.876,{"jump":3.224,"grip":3.22}]]
const TO_KILN=[
 [-104.,32.,10.9],
 [-143.,32.,5.4,{"jump":32.11,"wing":5.61}]]
const CROSS_EAST=[
 [144.644,-17.062,8.2],[144.644,-12.283,8.2],[154.42,-12.283,8.2]]
const COVER=[
 [154.42,-.512,7.46,{"jump":9.07}],
 [154.42,11.912,9.96]]
const LOWER_CLOCK=[
 [151.682,14.486,9.96],[151.682,33.746,11.33],
 [142.888,33.746,11.26],
 [132.,33.746,8.55,{"jump":9.81}],
 [132.,61.,15.2]]
const PUBLIC=[
 [176.586,38.72,0.],[176.586,15.736,6.601],
 [154.42,15.736,9.96],[154.42,11.912,9.96]]
const OLD_STAIR=[
 [171.,7.031,0.],[171.,30.627,8.55],
 [139.281,30.627,8.55],[139.281,33.781,8.55],
 [132.,33.781,8.55]]
const HIGH=[
 [160.016,11.912,11.492,{"jump":5.16,"grip":4.21}],
 [164.337,11.912,13.073,{"jump":4.97,"grip":4.27}],
 [163.616,16.748,14.646,{"jump":5.14,"grip":4.65}],
 [160.482,18.318,16.576,{"jump":3.91,"grip":4.11}],
 [158.467,21.066,18.32,{"jump":3.932,"grip":4.44}]]
const RESIDENT=[
 [162.601,-12.283,9.666,{"jump":6.47,"grip":5.55}],
 [166.194,-12.283,11.4,{"jump":4.4,"grip":4.461}],
 [166.194,3.99,12.09],
 [164.337,11.912,13.073,{"jump":6.6,"grip":5.97}]]
const VENT_TOP=[
 [166.194,3.99,12.09],
 [154.42,3.99,13.754,{"jump":9.432,"grip":8.81}],
 [154.42,-2.09,13.754]]
const FLIGHT=[
 [145.,49.,15.2,{"jump":21.171,"wing":5.814,"require":"glide"}],
 [139.,49.,15.2],[139.,59.,15.2],[132.,61.,15.2]]
const REVERSE_LOW=[
 [132.,33.746,8.55],
 [143.11,33.746,11.26,{"jump":6.911,"grip":6.223}],
 [151.682,33.746,11.33],[151.682,14.486,9.96],
 [154.42,11.912,9.96],[154.42,-.512,7.46],
 [154.42,-12.283,8.2,{"jump":9.964,"grip":7.11}]]
func gallery()->void:
	route="east dorm"
	if not await run_route(["coordinator",[0.,-16.,0.],[22.,-16.,0.],[22.,3.9,0.],[49.,3.9,0.],[49.,7.66,0.],[68.,7.66,0.],[85.,3.9,0.],[107.,3.9,0.],[113.,-1.,0.]]+EAST_STAIRS+DORM_WALL.slice(1)+CROSS_EAST.slice(1),false):return
	if "street" in args:
		route="low crossing"
		if not await run_route(COVER+LOWER_CLOCK.slice(0,4),false):return
		route="south return"
		if not await run_route(REVERSE_LOW.slice(1),false):return
		route="street"
		await run_route(inverted(CROSS_EAST).slice(1)+DORM_RETURN.slice(1),false)
		return
	route="high crossing"
	var up:=RESIDENT+HIGH.slice(2) if "tenant" in args else COVER+HIGH
	if not await run_route(up,false):return
	route="follow glass wings"
	if not await run_route(FLIGHT+EAST.slice(2),false):return
	check((int(s.marks[2][0])&2)==2,"eastern supply")


func curve(indices:Array,jump_first:=false)->Array:
	var out:=[]
	var prev:int=indices[0]
	for index:int in indices:
		var a:=float(index)*PI*.125
		var x:=-110.25+9.18*cos(a)
		var n:=-2.28+9.18*sin(a)
		if jump_first and out.is_empty():
			out.append([x,n,10.876,{"jump":8.21,"grip":6.29}])
		elif abs(index-prev)==2:
			out.append([x,n,10.876,{"jump":6.974,"grip":6.47}])
		else:out.append([x,n,10.876])
		prev=index
	return out

func inverted(a:Array)->Array:
	var r:=a.duplicate(true)
	r.reverse()
	return r

func _promenade()->void:
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	if "gallery" in args:
		await gallery()
		return
	route="south approach"
	if not await run_route(START.slice(1)+[[-146.,1.43,0.]]+LAUNDRY+HEAT.slice(1),false):return
	route="ring"
	if not await run_route(ENTRY.slice(1)+curve([12,11,10,8,7,6,5,4])+EXIT,false):return
	if "through" in args:
		route="red hall"
		if not await run_route(TO_KILN+WEST.slice(1),false):return
		await run_route(INTERCHANGE,false)
		return
	route="factory return"
	if not await run_route(curve([4,2,1,0,-1,-2,-3,-4],true)+BACK_MAIN,false):return
	route="street"
	await run_route(WASHRETURN.slice(1),false)

func _standalone()->void:
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	w.build(2,CASES.districts()[2])
	p=PILOT.new()
	root.add_child(p)
	p.configure_glide(true)
	w.apply_results([0,0,0])
	p.set_comfort({"toggle_sprint":"toggle" in args})
	await wait(8)
	var arcs:={
		"covered":CROSS_EAST+COVER+LOWER_CLOCK,
		"cover_back":REVERSE_LOW,
		"public":PUBLIC+LOWER_CLOCK,
		"public_back":inverted(PUBLIC),
		"original":OLD_STAIR,
		"original_back":inverted(OLD_STAIR),
		"upper":CROSS_EAST+COVER+HIGH+FLIGHT+EAST.slice(2),
		"resident":CROSS_EAST+RESIDENT+HIGH.slice(2)+FLIGHT,
		"filters":[COVER[-1]]+HIGH,
		"flying":[HIGH[-1]]+FLIGHT+EAST.slice(2),
		"canopy":VENT_TOP,
		"west":ENTRY+curve([12,11,10,8,7,6,5,4])+EXIT,
		"east":ENTRY+curve([-4,-3,-2,-1,0,1,2,4])+EXIT,
		"west_back":[[-108.279,16.261,10.9]]+curve([4,5,6,7,8,10,11,12],true)+BACK_MAIN,
		"east_back":[[-108.279,16.261,10.9]]+curve([4,2,1,0,-1,-2,-3,-4],true)+BACK_MAIN,
		"low":LOW,
		"low_back":inverted(LOW),
		"inside":LOW.slice(0,2)+UP+EXIT,
		"inside_back":inverted(LOW).slice(0,3)+UP+EXIT,
		"through":ENTRY+curve([12,11,10,8,7,6,5,4])+EXIT+TO_KILN+WEST.slice(1)
	}
	for id:String in arcs:
		if id in args or "all" in args:
			route=id
			await run_route(arcs[id])
	p.queue_free()
	w.queue_free()
	await wait(5)

func _run()->void:
	args=OS.get_cmdline_user_args()
	if args.is_empty():args.append("all")
	detailed="detail" in args
	native="native" in args
	if native:
		args.append("promenade")
		await _native()
	else:await _standalone()
	await wait(22)
	print("Transfer loop: ",assertions-failures,"/",assertions," checks; ",snappedf(metres,.1)," metres")
	quit(0 if failures==0 else 1)

