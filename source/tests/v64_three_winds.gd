extends "res://tests/v64_pilot.gd"
## Optional physical crossing fixtures; no position writes once the input starts.
## -- market / harbor / station / photos   (default: all districts).
func _initialize() -> void: run.call_deferred()

func quiet_instrument(label: String) -> void:
	var readout: String = story.ui.status.text
	check(not readout.contains("按住") and not readout.contains("松开") and
		not readout.contains("飞出") and not readout.contains("F1"),label+" stays an instrument rather than an instruction banner")

func leave(at: Vector3, dir: Vector3, runup: float) -> void:
	await ready_at(at,dir)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 130:
		if (p.position-at).dot(dir)>=runup:break
		await physics_frame
	key(KEY_SPACE)

func pull_up() -> bool:
	for i in 180:
		if p.state=="hang":break
		await physics_frame
	if not check(p.state=="hang" and not p.glide.active,"catch the lip and stow"):return false
	release()
	await ticks(7)
	key(KEY_SPACE)
	await ticks(3)
	key(KEY_SPACE,false)
	await ticks(60)
	return true

func market() -> void:
	if not await visit(0):return
	await ready_at(Vector3(68,0,-146),Vector3.RIGHT)
	key(KEY_SPACE)
	await ticks(186)
	check(p.glide.hovering and p.position.y>12.1,"lift from the rescue vent")
	quiet_instrument("market updraft")
	photo("market-well")
	key(KEY_W)
	for i in 100:
		if p.position.x>=69.7:break
		await physics_frame
	key(KEY_E)
	if await pull_up(): check(p.is_on_floor() and absf(p.position.y-13.6)<.15,"return from the wind well")
	for precision in [21.4,23.,23.8]:
		await leave(Vector3(71,20,-104.55),Vector3(9,0,-40).normalized(),4.35)
		var flared := false
		for i in 300:
			if not flared and p.glide.distance>=precision:
				flared = true
				key(KEY_W,false)
				key(KEY_S)
			if p.position.z< -137.8:break
			await physics_frame
		check(flared and p.glide.braking,"short final %.1f m"%precision)
		quiet_instrument("market final approach")
		if precision==23.: photo("market-brake")
		key(KEY_E)
		if await pull_up(): check(p.is_on_floor() and absf(p.position.y-13.6)<.15,"flare to grab instead of missing low")

func harbor() -> void:
	if not await visit(1):return
	var departure := Vector3(-162,11.4,4)
	var echo := Vector3(-196.5,11.4,4)
	for degrees in [0.,-4.,4.,-8.,8.]:
		var heading := Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(degrees))
		await leave(departure,heading,7.1)
		var count: int = p.glide.last_landing.get("count",0)
		var expected: bool = absf(degrees)<5.
		var released := false
		for i in 290:
			if i==68 and degrees==0.: photo("harbor-column")
			if not released and p.position.x<= -191.15:
				released = true
				key(KEY_SPACE,false)
			if i>50 and (p.is_on_floor() or p.position.x> -167.):break
			await physics_frame
		var at: Vector3 = p.position
		release()
		await ticks(15)
		var earned: bool = p.glide.last_landing.get("count",0)>count
		var inside: bool = absf(at.x-echo.x)<4. and absf(at.z-echo.z)<3. and absf(at.y-echo.y)<.2
		print("cliff run ",degrees," touchdown ",at," earned ",earned)
		check(expected==inside and earned==expected,"islet %.1f degrees"%degrees)
		if not expected: check(p.position.distance_to(departure)<1.,"failed flight returns to launch")
	await ready_at(story.stage.anchors.visitor_0,Vector3.RIGHT)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	check(story.trials.active==0,"kite maker accepts the attempt")
	await long_jump(echo,Vector3.RIGHT.rotated(Vector3.UP,deg_to_rad(-4.)),3.3,58.)
	check(story.trials.active<0 and story.trials.record_cm>=6000,"60 m gold recorded on touchdown")
	check(saved_result("flight",story.trials.record_cm),"personal best saved in centimetres")
	await long_jump(Vector3(117,19,-116),Vector3.BACK,4.8,60.)
	release()

func long_jump(origin: Vector3, dir: Vector3, runup: float, brake: float) -> void:
	await leave(origin,dir,runup)
	var total: int = p.glide.last_landing.get("count",0)
	for i in 580:
		if i>20 and p.is_on_floor():break
		if p.glide.distance>=brake:
			key(KEY_W,false)
			key(KEY_S)
		if i==124: photo("harbor-distance-%d"%int(brake))
		await physics_frame
	release()
	await ticks(12)
	var result: Dictionary = p.glide.last_landing
	print("flight result ",result)
	check(result.get("count",0)==total+1 and result.get("metres",0.)>=60.,"flight can stop safely after 60m")

func station() -> void:
	if not await visit(2):return
	var origin := Vector3(-6,23.6,-149)
	var tower := Vector3(2,23.6,-184)
	var direction := (tower-origin).normalized()
	await ready_at(origin,direction)
	await ticks(18)
	check(p.is_on_floor(),"station marked launch has safe support")
	quiet_instrument("station launch while standing on the wing mark")
	await leave(origin,direction,4.35)
	for i in 250:
		if (p.position-origin).dot(direction)>=29.:break
		if i==70: photo("station-ring")
		await physics_frame
	key(KEY_SPACE,false)
	for i in 150:
		if p.is_on_floor():break
		await physics_frame
	release()
	check(p.is_on_floor() and p.position.distance_to(tower)<4. and record.has("借风"),"ride the current across 30 m of open air")
	var vents := [Vector3(-8.2,0,29),Vector3(8.2,0,29),Vector3(0,0,166)]
	await ready_at(vents[0],Vector3.FORWARD)
	key(KEY_SPACE)
	await ticks(54)
	check(not p.glide.active and p.position.y<2.3,"no vent service before power")
	story.stage.apply_results([4,0,0])
	for at in vents:
		await ready_at(at,Vector3.FORWARD)
		key(KEY_SPACE)
		await ticks(240)
		check(p.glide.hovering and absf(p.position.y-(16.43 if at.z>100. else 12.64))<.23,"restored powered lift at "+str(at))

func run() -> void:
	await launch_game()
	var all := not ("market" in args or "harbor" in args or "station" in args)
	if all or "market" in args: await market()
	if all or "harbor" in args: await harbor()
	if all or "station" in args: await station()
	await report("THREE_WINDS")
