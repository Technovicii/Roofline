extends "res://tests/v64_station_walk.gd"
## Default: F5 → actual postal switch → north sorting belt, climb, two
## aerial crossings and platform lights. No placement or save flag writes.
## east/west: two different physical retries after deliberately coming up
## short. cold: independent start points in a district without power.
const TOP:=8.18
var belt

const SETUP=[ [106.,-101.,10.25], [106.,-86.,TOP], [106.,-76.,8.1,{"jump":9.34}], [101.,-76.,8.1], [101.,-79.54,8.1],[96.,-79.54,TOP] ]
const LOWER=[ [96.,-20.,5.9], [96.,-18.71,5.9],[91.75,-18.71,5.9],[91.75,-43.,TOP],[96.,-43.,TOP] ]
const BOOST=[ [96.,-20.,10.32,{"jump":13.69,"grip":8.7,"require":"hang"}] ]
const MISS=[ [96.,-20.,5.9,{"jump":18.13,"grip":8.7}] ]
const EAST_BOX=[ [96.,-20.,5.9],[96.,-24.862,5.9],[99.32,-24.862,5.9],[99.32,-22.61,7.093,{"jump":2.29,"grip":2.31}],[99.32,-20.18,8.697,{"jump":2.354,"grip":2.34}],[96.,-20.,10.32,{"jump":3.213,"grip":3.1}] ]
const CROSS=[ [96.,-20.,10.32],[96.,-15.52,11.85,{"jump":4.76,"grip":4.22}],[96.,-10.83,13.58,{"jump":4.6,"grip":4.45}],[91.,21.,5.8,{"jump":29.97,"wing":8.09,"require":"glide"}],[91.,26.,5.8],[91.,37.,7.3,{"jump":9.33,"grip":8.23}] ]
const GROUND=[ [86.23,-31.91,0.],[86.23,-55.32,TOP],[91.75,-55.32,TOP],[91.75,-31.1,TOP,{"slide":15.3,"require":"slide"}],[91.75,-18.,5.9]]


func step_on():
	aim(Vector3.RIGHT)
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)
	for j in 90:
		if p.position.x>94.92:break
		await physics_frame
	relax()
	await wait(17)
	return check(absf(p.position.x-96.)<.8,"side access")
const TO_RING=[ [91.,37.,7.3],[91.,53.8,7.3],[95.092,53.8,7.3],[96.13,63.27,7.907,{"jump":7.48,"grip":7.71}],[92.693,67.984,10.5],[92.5,74.,10.5],[84.,87.,10.5],[84.,104.,12.2],[84.,112.,12.2],[84.,127.,10.25,{"jump":13.21,"wing":6.141}],[48.,127.,10.25] ]

const CABINET=[ [0.,-16.,0.],[22.,-16.,0.],"optional_npc2",[22.,-16.,0.],[49.,-16.,0.],[49.,-38.49,0.],[68.,-38.49,0.] ]
const LOBBY=[ [96.,-72.,0.],[96.,-32.,0.],[96.,-45.,0.],[85.,-45.,0.],[105.,-45.,0.] ]
const EAST_ROOF=[ [100.833,-57.321,TOP],[100.833,-37.338,13.43],[92.,-37.338,13.43],[92.,-55.,13.43],[92.,-37.338,13.43],[100.833,-37.338,13.43],[100.833,-57.321,TOP] ]
const YARD=[ [96.,-72.,TOP],[96.,-20.,5.9,{"jump":13.69,"grip":8.7}] ]
const WARM_UP=[ [96.,-62.,TOP],[96.,-79.54,TOP],[106.,-79.54,8.1],[106.,-87.53,TOP,{"jump":7.89}],[106.,-90.,TOP] ]
func cold():
	KEYS.install(KEYS.DEFAULTS)
	w=STAGE.new()
	root.add_child(w)
	w.build(2,CASES.districts()[2])
	p=PILOT.new()
	root.add_child(p)
	p.configure_glide(true)
	w.apply_results([0,0,0])
	p.set_comfort({"toggle_sprint":"toggle" in args})
	belt=w.get_node("PostalBelt")
	await wait(6)
	check(belt.constant_linear_velocity.is_zero_approx(),"unpowered carrier")
	check(not belt.motor_lamps.visible,"lamps off")
	for seg in [LOBBY,EAST_ROOF,GROUND,YARD]:
		route="public street" if seg==LOBBY else ("independent ramp" if seg==EAST_ROOF else ("under lintel" if seg==GROUND else "ordinary jump comes up short"))
		await run_route(seg)
	p.queue_free()
	w.queue_free()
	await wait(6)

func before_switch()->bool:
	route="cold first"
	if not await run_route(CABINET+POST.slice(0,-2)+SETUP.slice(1)+[WARM_UP[0]],false):return false
	await wait(62)
	if not check(not belt.powered and belt.constant_linear_velocity.is_zero_approx(),"cold carrier"):return false
	if not check(s._safe_footprint(p.position) and s._stable.distance_to(p.position)<1.62,"unpowered belt initially records safe contact: "+str(s._stable)):return false
	if not await run_route(WARM_UP.slice(1)+POST.slice(-2),false):return false
	return check(s._stable.distance_to(w.anchors.optional2_a)<2.11,"nearest solid by switch: "+str(s._stable))

func ride()->void:
	route="without input"
	aim(Vector3.FORWARD)
	key(KEY_W,true)
	for i in 120:
		await physics_frame
		if p.position.z<74.:break
	relax()
	await wait(19)
	if not check(p.is_on_floor() and p.get_platform_velocity().distance_to(Vector3(0.,0.,-5.6))<.01,"contact gives speed"):return
	check(absf(p.velocity.z)<.02 and p.velocity.length()<.02,"no velocity injection")
	check(not s._safe_footprint(p.position),"moving surfaces are not recovery points")
	var a:Vector3=p.position
	var phase:float=belt.webbing.position.z
	await wait(48)
	var observed:=a.distance_to(p.position)
	print("Postal carrier ",observed," metres per .8s; real speed ",p.get_real_velocity()," motor ",p.velocity)
	check(absf(observed-4.48)<.015,"surface carries an idle rider")
	check(("still" in args)==is_equal_approx(phase,belt.webbing.position.z),"cosmetic comfort does not alter speed")
	if "recover" in args:
		var safe:Vector3=s._stable
		check(not (absf(safe.x-96.)<2. and safe.z<77.5 and safe.z>31.5),"does not save moving belt")
		await tap(KEY_R)
		await wait(26)
		check(p.position.distance_to(safe)<.19 and p.get_platform_velocity().is_zero_approx(),"reset returns to latest solid "+str(safe))
		print("Postal recovery ",safe," -> ",p.position)
		return
	await tap(KEY_TAB)
	var paused:Vector3=p.position
	var strip:float=belt.phase
	await wait(30)
	check(paused.distance_squared_to(p.position)<.0001 and strip==belt.phase,"not running during map")
	await tap(KEY_TAB)
	await wait(10)
	if not check(s.flow=="play","resume"):return
	if "middle" in args:
		for j in 242:
			if p.position.z<46.191:break
			await physics_frame
		aim(Vector3.RIGHT)
		key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
		key(KEY_W,true)
		for j in 90:
			if p.position.x>99.33:break
			await physics_frame
		relax()
		await wait(23)
		check(p.position.x>98.245 and p.position.z<46. and p.is_on_floor() and absf(p.position.y-TOP)<.09 and p.get_platform_velocity().is_zero_approx(),"out onto east apron "+str(p.position))
		print("Postal mid exit ",p.position)
		if not await run_route([[100.085,-34.2,TOP],[100.085,-44.42,TOP],[109.6,-44.42,9.2,{"jump":8.17,"grip":7.49}]],false):return
		return
	await wait(442)
	check(p.is_on_floor() and absf(p.position.y-TOP)<.083 and p.position.z<=31.595 and p.position.z>29.81 and p.get_platform_velocity().is_zero_approx(),"stop on unpowered end plate "+str(p.position))
	var start:Vector3=p.position
	await wait(31)
	check(start.distance_squared_to(p.position)<.002,"no creep")
	print("Postal resting stop ",p.position)
	if not await run_route([[91.75,-31.121,TOP],[91.75,-18.338,5.9]],false):return
	check(p.is_on_floor() and absf(p.position.y-5.9)<.05,"west exit")
func _run():
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	if "cold" in args:
		await cold()
	else:
		native=true
		args.append("promenade")
		await _native()
	print("Station post ",assertions-failures,"/",assertions," metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)
func revisit() -> bool:
	var former:Vector3=p.global_position
	for district in [0,2]:
		s.travel(district)
		for j in 580:
			if s.flow!="loading":break
			await process_frame
		await wait(21)
		if s.flow=="dialog":await tap(KEY_ESCAPE)
		if not check(s.current==district and s.flow=="play","stage handoff"):return false
	w=s.stage
	belt=w.get_node("PostalBelt")
	if not check(p.global_position.distance_to(former)<2.35,"fixed return "+str(p.global_position)):return false
	return check(belt.powered and belt.motor_lamps.visible and not s._safe_footprint(Vector3(96.,TOP,61.)),"carry power but not a belt respawn")

func _promenade():
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	belt=w.get_node("PostalBelt")
	await wait(3)
	route="F5 and cabinet"
	if "reverse" in args:
		if not await run_route(BELL.slice(0,8)+["optional2_b"],false):return
		check(int(s.marks[2][2])&3==2 and not belt.powered,"north lamp by itself does not start the south belt")
		return
	if "recover" in args:
		if not await before_switch():return
	elif not await run_route(CABINET+POST,false):return
	if not check(int(s.marks[2][2])&1==1,"post switch"):return
	if not check(belt.powered and belt.motor_lamps.is_visible_in_tree() and belt.constant_linear_velocity.z< -5.59,"activated naturally"):return
	if "revisit" in args and not await revisit():return
	route="boarding"
	if not await run_route(SETUP.slice(1),false):return
	if "stop" in args or "middle" in args or "recover" in args:
		await ride()
		return
	if "west" in args or "east" in args:
		route="physical miss"
		if not await run_route(MISS,false):return
		var start:=Engine.get_physics_frames()
		if "east" in args:
			route="red bins"
			if not await run_route(EAST_BOX.slice(1),false):return
		else:
			route="reboard"
			if not await run_route(LOWER.slice(1,-1),false):return
			if not await step_on():return
			if not await run_route(BOOST,false):return
		print("Postal retry ",route,": ",(Engine.get_physics_frames()-start)/60.," seconds")
	else:
		route="momentum"
		if not await run_route(BOOST,false):return
	route="climb to wing"
	if not await run_route(CROSS.slice(1),false):return
	route="Upper East"
	if not await run_route(TO_RING.slice(1)+["optional2_b"],false):return
	check((int(s.marks[2][2])&7)==7,"northern platform lamps")
