extends "res://tests/v64_pilot.gd"
## Full 3-marker bell race. From second table through two climbs, cresting the
## second marker, one running jump, a diagonal and the final crossing: no
## reposition, W held. Add '-- high' for a charge-jump departure.
const FIRST := [[53,66,0],[53,78,3],[53,81.3,5,0,4],[53,84.5,6.97,0,4],[59,81,8.98,6.63,5]]
const APPROACH := [[59,92,10.45,9.62,6],[58,97.2,12.4,0,5],[55.2,101,14.45,0,4.8],[55.2,103,14.45]]
func _initialize() -> void: run.call_deferred()

func walk(m: Array) -> bool:
	var goal := Vector3(m[0],m[2],-m[1])
	var travel: Vector3 = (goal-p.position).slide(Vector3.UP).normalized()
	var yaw := atan2(-travel.x,-travel.z)
	for i in 80:
		if turn(yaw):break
		await physics_frame
	var jump: float = m[3] if m.size()>3 else 0.
	var grip: float = m[4] if m.size()>4 else 0.
	var hang := 0
	var press := 0
	var raised := false
	var go := false
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 320:
		var remain := (goal-Vector3(p.position)).dot(travel)
		var busy: bool = p.state in ["hang","climb","vault"]
		if p.is_on_floor() and not busy and absf(p.position.y-goal.y)<.21 and remain<1.12:
			go = true
			break
		press = maxi(press-1,0)
		hang = hang+1 if p.state=="hang" else 0
		if not raised and jump>0. and remain<=jump:
			raised = true
			press = 2
		if hang==12: press=2
		key(KEY_SPACE,press>0)
		key(KEY_E,grip>0. and remain<=grip and not busy)
		await physics_frame
	release()
	await ticks(22)
	return check(go and absf(p.position.y-goal.y)<.24,"approach "+str(m))

func chain(high: bool) -> void:
	var hang := 0
	var jumping := -1
	var launch := -1
	var flight := 0
	var on_board := false
	var crossed := false
	var muzzle := Vector3.ZERO
	var opened := Vector3.ZERO
	var finished := false
	var label := "high" if high else "fast"
	for i in 80:
		if turn(-PI*.5):break
		await physics_frame
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 570:
		hang = hang+1 if p.state=="hang" else 0
		var here: Vector3 = p.position
		var floor_ok: bool = p.is_on_floor() and p.state not in ["hang","climb","vault"]
		if here.x>=60.3:
			turn(deg_to_rad(-17. if here.x>66.25 else -64.),4.)
		key(KEY_E,here.x<60.3 and p.state not in ["hang","climb","vault"])
		if jumping<0 and here.x>=63.55 and floor_ok: jumping=i
		if not on_board and floor_ok and absf(here.y-20.)<.25 and here.x>65.6: on_board=true
		if on_board and launch<0 and here.z<=(-107.25 if high else -109.70):
			muzzle = here
			launch = i
		var ready := launch>=0 and (not high or i-launch>=38)
		key(KEY_SPACE,(hang>=10 and hang<=13) or (jumping>=0 and i-jumping<4) or ready)
		key(KEY_Q,high and launch>=0 and i-launch<34)
		if p.glide.active and launch>=0:
			flight+=1
			if flight==1: opened=here
			if flight==62: photo("bell-"+label)
			if here.z< -114.: crossed=true
		if crossed and floor_ok:
			finished = true
			break
		if here.y<9. or story.flow!="play":break
		await physics_frame
	release()
	var at: Vector3 = p.position
	await ticks(10)
	var residual := at.distance_to(story.stage.anchors.market_flight_2)
	print("LINE ",label," trigger ",muzzle," opened ",opened," landed ",at," residual ",residual," elapsed ",story.trials.street.rooftop_ms," inputs ",record)
	check(on_board and crossed and finished and residual<=3.,"one diagonal crossing on "+label)
	check(story.trials.active<0 and story.trials.street.rooftop_ms>0,"accepted by the actual trial")
	check(saved_result("race",story.trials.street.rooftop_ms),"saved race time reloads")

func race() -> void:
	if not await visit(0):return
	await ready_at(story.stage.anchors.visitor_1,Vector3.RIGHT)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	if not check(story.trials.active==1,"take the race from resident"):return
	for v in FIRST:
		if not await walk(v):return
	check(story.trials.street.step==1,"first swallow")
	for v in APPROACH:
		if not await walk(v):return
	await chain("high" in args)

func run() -> void:
	await launch_game()
	await race()
	await report("SWALLOW")
