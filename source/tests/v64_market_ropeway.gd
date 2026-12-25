extends "res://tests/v64_market_story.gd"
## Exercise the actual AnimatableBody deck. No velocity, parenting, or player
## teleport changes while travelling. Start points limit fixture overhead to two roofs.
var line
var footprint:=0.
var floor_ticks:=0
var trip_ticks:=0

func arrive(place:Vector3,heading:=Vector3.RIGHT)->void:
	await start(place,heading)
	await tick(36)

func track(count:int)->void:
	for i in count:
		await physics_frame
		var d:Vector3=p.global_position-line.global_position
		footprint=maxf(footprint,Vector2(d.x,d.z).length())
		if p.is_on_floor():floor_ticks+=1
		trip_ticks+=1
		if trace and i%20==0:print("RIDE ",i," ",line.position," ",d," ",p.state," ",p.velocity)

func actual()->void:
	if not await start_story():return
	if shoot:
		if not await run_legs([THROUGH_MARKET[0]],"To coordinator"):return
		if not await visit("coordinator"):return
		await tick(22)
		await photo("020-brief")
		await tap(KEY_ESCAPE)
		await tick(24)
	line=w.get_meta("v64_ropeway")
	check(is_instance_valid(line) and line is AnimatableBody3D,"Rope car is physical")
	check(s.market_cable==0,"Fresh file has neither roof")
	await arrive(line.LAND[0],Vector3.LEFT)
	check(s.market_cable==1,"First roof marked")
	await photo("200-terminal")
	await tap(KEY_E)
	check(line.car_stop==line.target and line._blocked()!="","No skipped story")
	s.marks[0][0]=15
	await tap(KEY_E)
	check(line.car_stop==line.target and line._blocked()!="","Must also discover the bookbinders")
	await arrive(line.LAND[1])
	check(s.market_cable==3 and line._blocked()=="","Both visits unlock return")
	var c:=ConfigFile.new()
	check(c.load(s.path)==OK and c.get_value("story","market_cable",0)==3,"Visit mask reaches save")
	await tap(KEY_E)
	check(line.target==1 and line.car_stop==0,"Ring for empty car")
	await tick(401)
	check(line.car_stop==1 and p.global_position.distance_to(line.LAND[1])<.19,"No passenger auto-pickup")
	check(await go([25.65,170,10.4]),"Step on the book market basket")
	await tick(34)
	check(line._boarded(p.position) and line.car_stop==line.target,"Standstill never sends the car")
	if not line._boarded(p.position):return
	for mode in 3:
		s.marks[0][1]=9 if mode==0 else 0
		s._replay_job=1 if mode==1 else -1
		s.trials.active=0 if mode==2 else -1
		line.use("market_cable_1")
		check(line.target==1 and not line._blocked().is_empty(),"Action guard "+str(mode))
	s.trials.active=-1
	s._replay_job=-1
	s.marks[0][1]=0
	await tap(KEY_E)
	check(line.target==0 and line.car_stop==1,"Player explicitly sends car east")
	await track(114)
	await photo("210-rider")
	await tap(KEY_TAB)
	var paused:Vector3=line.position
	var paused_player:Vector3=p.position
	await tick(63)
	await photo("211-paused")
	check(s.flow=="journal" and line.position.is_equal_approx(paused) and p.position.distance_to(paused_player)<.04,"Tab safely pauses both")
	await tap(KEY_TAB)
	check(s.flow=="play","Resume input")
	await track(285)
	check(footprint<1.36 and line.car_stop==0 and (p.position as Vector3).distance_to(line.RIDGE[0])<1.472,"Accompany full 44m transit")
	check(floor_ticks>=trip_ticks-4,"Deck carries pilot without airborne oscillation")
	await photo("220-tower")
	await tick(30)
	await tap(KEY_E)
	check(line.target==1 and line.car_stop==0,"Explicit return")
	await tick(134)
	var before:Vector3=p.position
	p.yaw=0.
	p.aim.rotation.y=0.
	key(KEY_W,true)
	key(KEY_SPACE,true)
	await tick(5)
	key(KEY_SPACE,false)
	await tick(13)
	check(not p.is_on_floor() and p.position.y-before.y>.64,"Early jump leaves basket")
	await tick(45)
	key(KEY_W,false)
	await tick(70)
	check(p.is_on_floor() and p.position.distance_to(line.global_position)>4. and p.position.y>=0.,"Landed independently on a public surface")
	await photo("230-release")
	print("FLOOR ",floor_ticks,"/",trip_ticks," max drift from center ",footprint," early release ",p.position)
func _test()->void:
	await actual()
	print("MARKET_ROPEWAY ",total-failures,"/",total)
	quit(1 if failures else 0)
