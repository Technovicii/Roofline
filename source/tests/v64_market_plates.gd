extends "res://tests/v64_market_story.gd"
## Native spot-check route; the camera is the shipped follow camera.
func aim_at(x:float,n:float)->void:
	var gap:=Vector3(x,0,-n)-Vector3(p.position)
	p.yaw=atan2(-gap.x,-gap.z)
	p.aim.rotation.y=p.yaw
	await tick(22)
func _test()->void:
	if not await start_story():
		quit(1)
		return
	await run_legs([THROUGH_MARKET[0]],"To coordinator")
	if not await visit("coordinator"):
		quit(1)
		return
	await tick(22)
	await photo("020-brief")
	await tap(KEY_ENTER)
	await tick(15)
	await run_legs(THROUGH_MARKET.slice(1,4),"Morning")
	await aim_at(80,11)
	await photo("025-east")
	await run_legs(THROUGH_MARKET.slice(4,7),"To indigo")
	await aim_at(80,20)
	await photo("030-plaza")
	await run_legs([[75,6,0],[68.74,12,0],[68.74,18.3,0]],"Lane")
	await aim_at(64,19.684)
	await photo("040-shop")
	await run_legs([[75,20,0],[75.5,15,0],[80,15,0],[80,40,7.4]],"Arcade")
	await photo("050-roof")
	await run_legs(BLUE_HALL.slice(4),"Ledger")
	await photo("060-ledger")
	await run_legs(BELL.slice(0,4),"Launch")
	await aim_at(80,146)
	await photo("070-wings")
	await run_legs(BELL.slice(4),"Touch")
	await photo("080-terminal")
	print("MARKET_PLATES ",total-failures,"/",total)
	quit(1 if failures else 0)
