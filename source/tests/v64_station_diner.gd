extends "res://tests/v64_station_walk.gd"
## Cloudline / Northwest lunch shift. Independent checks place the pilot
## once per run. 'native' starts from the F5 shelf and never changes position,
## speed, flags or quest marks; only keyboard events and camera yaw.
const SOUTH=[[-132.,128.,0.],[-132.,146.,1.14],[-132.,162.,0.]]
const SIDE=[[-144.,146.,0.],[-132.,146.,1.14],[-120.,146.,0.]]
const LOW=[[-144.12,166.,0.],[-144.12,138.13,4.78],[-132.,138.13,4.78],[-132.,151.,4.78,{"slide":11.81,"require":"slide"}]]
const WIND_RISE=[[-132.,151.,4.78],[-132.,166.21,9.53,{"jump":12.764,"wing":2.889,"grip":2.811,"require":"glide"}],[-132.,174.72,12.,{"jump":7.882,"grip":7.31,"require":"climb"}]]
const EMERGENCY=[[-112.,166.032,0.],[-115.18,166.032,1.238,{"jump":3.2,"grip":3.13}],[-117.58,166.032,2.782,{"jump":3.01,"grip":3.08}],[-119.98,166.032,4.372,{"jump":3.01,"grip":3.08}],[-122.38,166.032,6.088,{"jump":3.01,"grip":3.08}],[-124.78,166.032,7.786,{"jump":3.01,"grip":3.08}],[-132.,166.032,9.53,{"jump":7.901,"grip":7.93}]]
const SIDE2=[[-132.,169.52,0.],[-144.12,169.52,0.],[-144.12,149.43,4.78],[-132.,149.43,4.78]]

const RING_RETURN = [[-132.,174.72,12.],[-132.,181.88,12.],[-151.3,181.88,9.7,{"jump":12.57}],[-158.,168.5,9.7],[-176.,150.,0.],[-176.,160.21,0.],[-154.,160.21,0.],[-154.,127.,10.25],[-110.,127.,10.25],[-110.,161.73,0.]]
const REENTRY = [[-132.,169.49,0.],[-112.,169.49,0.],[-112.,166.032,0.]]
const THROUGH = [[-132.,118.,0.],[-132.,146.,1.14],[-132.,162.,0.],[-132.,146.,1.14],[-120.,146.,0.],[-132.,146.,1.14],[-146.86,146.,0.],[-146.86,166.,0.],[-144.12,166.,0.]]

var meal:Node

func _run()->void:
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	native="native" in args
	if native:
		args.append("promenade")
		await _native()
	else:
		KEYS.install(KEYS.DEFAULTS)
		w=STAGE.new()
		root.add_child(w)
		w.build(2,CASES.districts()[2])
		p=PILOT.new()
		root.add_child(p)
		p.configure_glide(true)
		w.apply_results([0,0,0])
		p.set_comfort({"toggle_sprint":"toggle" in args})
		await wait(9)
		meal=w.get_node("NightMeal")
		meal.pilot=p
		if "denied" in args or "all" in args:
			route="box stair is not a meal order"
			if await run_route(EMERGENCY+WIND_RISE.slice(2)):
				check(not meal.rolling and not meal.ordered and not meal.served,"no delivery for public access")
		if "all" in args:
			for way in [SOUTH,SIDE,LOW,EMERGENCY,SIDE2,RING_RETURN,THROUGH]:
				route="independent street check"
				await run_route(way)
		if not "denied" in args:await _meal(true)
		p.queue_free()
		w.queue_free()
		await wait(6)
	print("Station diner ",assertions-failures,"/",assertions," metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)

func _promenade()->void:
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	meal=w.get_node("NightMeal")
	route="from station"
	if not await run_route(START.slice(1)+WEST.slice(0,4)+INTERCHANGE.slice(0,2)+THROUGH,false):return
	await _meal(false)

func _meal(placement:bool)->void:
	route="diner"
	if not check(meal!=null,"suspended basket and street signs"):return
	if not check(meal._idle.is_visible_in_tree() and not meal.ordered,"meal is waiting"):return
	check(meal._bowls and not meal._bowls.visible,"table is laid, four empty places")
	if not await run_route(LOW+WIND_RISE.slice(1,2),placement):return
	if not check(meal.ordered and not meal.rolling and meal._waiting.is_visible_in_tree(),"cart accepted on the landing"):return
	if "safe" in args or "boxes" in args or "quick" in args:
		var start:=Engine.get_physics_frames()
		route="missed the north grip"
		if not await run_route(REENTRY.slice(0,1),false):return
		if not check(meal.missed and meal.ordered,"one physical fall keeps the order"):return
		if "quick" in args:
			route="service-box corner cut"
			if not check(await fast_boxes(-117.58),"cut across first step"):return
		elif "boxes" in args:
			route="five service boxes"
			if not await run_route(REENTRY.slice(1)+EMERGENCY.slice(1),false):return
		else:
			route="walk back, no low bridge"
			if not await run_route(SIDE2.slice(1)+WIND_RISE.slice(1,2),false):return
		print("Full retry including drop ",snappedf(float(Engine.get_physics_frames()-start)/60.,.01)," s")
		if not check(meal.ordered and not meal.served,"no credit until arrival"):return
	route="hand-off"
	if not await run_route(WIND_RISE.slice(2),false):return
	if not check(meal.rolling and not meal.served,"dispatch"):return
	var first:Vector3=meal._basket.position
	if native:
		await tap(KEY_TAB)
		var paused:float=meal.elapsed
		await wait(20)
		check(is_equal_approx(meal.elapsed,paused),"street map pauses basket")
		await tap(KEY_TAB)
	await wait(70)
	check(meal._basket.position.distance_to(first)>1.9,"suspended load is moving")
	await wait(200)
	check(meal.served and not meal.rolling,"meal delivered")
	check(not meal._waiting.visible and meal._received.is_visible_in_tree(),"arrival sign")
	check(meal._bowls and meal._bowls.is_visible_in_tree(),"four bowls arrived")
	check(meal._basket.position.distance_to(meal.END)<.002,"cable car docked")
	if native:
		route="west roof to both old north ring ramps"
		await run_route(RING_RETURN.slice(1),false)

# First turn on the north side of the lowest crate, where a runner
# can catch the second lid from the side. Keep W held over every box.
func fast_boxes(startx:float) -> bool:
	var begin:=Engine.get_physics_frames()
	if not await run_route([[startx,169.39,0.],[-117.58,166.032,2.782,{"jump":3.184,"grip":3.91}]],false):return false
	aim(Vector3.LEFT)
	await wait(1)
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)
	var hold:=0
	var hang:=0
	var last:Vector3=p.position
	var prev:=""
	for f in 600:
		metres+=last.distance_to(p.position)
		last=p.position
		if prev!=p.state:
			prev=p.state
			if detailed:print("quick: ",p.position,"   ",p.state, " ",f)
		if p.position.x< -131.3 and p.is_on_floor() and p.position.y>9.31:break
		if p.state=="hang":
			hang+=1
			if hang==7:hold=3
		else:hang=0
		if p.is_on_floor() and p.position.y<9.31 and not p.state in ["hang","climb","vault"]:
			if not Input.is_action_pressed("jump"):hold=3
		key(KEY_SPACE,hold>0)
		key(KEY_E,not p.state in ["hang","climb","vault"])
		hold-=1
		await physics_frame
	relax()
	await wait(19)
	print("Boxes ",(Engine.get_physics_frames()-begin)/60.," ",p.position)
	return p.position.distance_to(Vector3(-132.,9.53,-166.032))<1.44
