extends "res://tests/v64_market_story.gd"
## Each optional challenge starts independently at the real resident.
## Inside the challenge only ordinary events are fed to the game.
func meet(trial:int)->bool:
	var id:="visitor_"+str(trial)
	if s.flow=="dialog":await tap(KEY_ESCAPE)
	await start(w.anchors[id],Vector3.FORWARD)
	await tick(42)
	if not await visit(id):return false
	await tap(KEY_ENTER)
	await tick(15)
	check(s.trials.active==trial and s.flow=="play","Resident activates "+id)
	return s.trials.active==trial

func run_dye()->void:
	if not await meet(0):return
	for i in range(3):
		if not await run_legs(LAUNDRY.slice(i*3,(i+1)*3),"Wash "+str(i)):return
		var id:="market_line_"+str(i)
		check(s._nearest(p.position)==id,"Reach empty bar "+id)
		await tap(KEY_E)
		await tick(12)
		if s.flow=="dialog":await tap(KEY_ESCAPE)
		check(bool(s.trials.street.laundry&(1<<i)),"Bolt attached "+id)
		await photo("130-rack-%s"%i)
	check(s.trials.active==-1 and s.trials.street.laundry==7,"All three lines working")

func run_gull()->void:
	if not await meet(1):return
	if not await run_legs(SWALLOW.slice(0,5),"Book market"):return
	check(s.trials.street.step==1,"First medallion")
	await photo("140-ink")
	if not await run_legs(SWALLOW.slice(5,11),"Double climb"):return
	check(s.trials.street.step==2,"Second medallion")
	await photo("150-double")
	if not await run_legs(SWALLOW.slice(11),"Springboard + glide"):return
	await tick(12)
	await photo("160-gold")
	check(s.trials.active==-1 and s.trials.street.rooftop_ms>0,"Final medallion records a gliding time")

func _test()->void:
	if not await start_story():
		quit(1)
		return
	await run_dye()
	await run_gull()
	print("MARKET_TRIALS ",total-failures,"/",total," cloth=",s.trials.street.laundry," time=",s.trials.street.rooftop_ms)
	quit(1 if failures>0 or s.trials.street.laundry!=7 or s.trials.street.rooftop_ms<=0 else 0)
