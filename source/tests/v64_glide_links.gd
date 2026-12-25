extends "res://tests/v64_glide.gd"
## Real key edges around a landing. No touch-window injection or manual velocity.
var rebound := false
var sprint: Key = KEY_SHIFT
var jump: Key = KEY_SPACE
var back: Key = KEY_S
var grip: Key = KEY_E

func map_inputs(custom: bool) -> void:
	release_custom()
	var layout: Array = Keys.DEFAULTS.duplicate()
	if custom:
		layout[1] = KEY_K
		layout[4] = KEY_H
		layout[5] = KEY_J
		layout[6] = KEY_L
	jump = layout[5]
	sprint = layout[4]
	back = layout[1]
	grip = layout[6]
	rebound = custom
	Keys.install(layout)

func release_custom() -> void:
	release()
	for k in [KEY_H,KEY_K,KEY_J,KEY_L]:key(k,false)

func run_up(x: int) -> void:
	release_custom()
	await reset_landing(x)
	key(KEY_W)
	key(sprint)
	for i in 100:
		if p.position.z<.18:break
		await physics_frame
	key(jump)

func jump_count() -> int:
	var total := 0
	for s in logbook:
		if s in ["滑铲接跳","翼降接跳","起跳","滚身接跳","蓄力远跳"]:total+=1
	return total

func carry(slow: bool, release_height: float, gap: int, late := 0) -> void:
	var label := "%s %s h=%.2f gap=%d late=%d"%["map" if rebound else "key","brake" if slow else "run",release_height,gap,late]
	await run_up(16)
	for i in 160:
		if slow and p.position.z < -10.:key(back)
		if p.position.y-18.<release_height:break
		await physics_frame
	var before: float = p.get_speed()
	var count: int = p.glide.last_landing.get("count",0)
	if not p.glide.active:
		check(false,"fixture did not enter flight "+label)
		return
	logbook.clear()
	key(jump,false)
	if slow:key(back,false)
	var foot := false
	var upper := false
	var rise := 0.
	var exit_speed := 0.
	var floor_speed := 0.
	var landed_at := -1
	var jumped_at := -1
	for i in 65:
		if gap>=0 and ((late==0 and i==gap) or (late>0 and landed_at>=0 and i==landed_at+late)):key(jump)
		await physics_frame
		if not foot and p.is_on_floor():
			foot=true
			landed_at=i
			floor_speed=p.get_speed()
		if not upper and p.velocity.y>3.:
			upper=true
			jumped_at=i
			exit_speed=p.get_speed()
			rise=p.velocity.y
			check(foot,label+" no phantom jump")
	print("CARRY ",label," floor ",landed_at," vx %.3f / %.3f / %.3f vy %.3f "%[before,floor_speed,exit_speed,rise],logbook)
	check(foot and p.glide.last_landing.get("count",0)==count+1,label+" real landing")
	check(not logbook.has("蓄力远跳") and jump_count()==(0 if gap<0 else 1),label+" only one edge")
	if gap<0:
		check(not upper,label+" release alone does not jump")
		return
	check(upper and rise<=8.01 and rise>7.4,label+" uncharged height")
	check(logbook.has("翼降接跳"),label+" linked step")
	if not slow:
		check(exit_speed>=floor_speed-.08*maxi(1,jumped_at-landed_at)-.04 and exit_speed<=before+.015,label+" carry, never stack")
	else: check(exit_speed<=floor_speed+.54*maxi(1,jumped_at-landed_at) and exit_speed<9.2,label+" no free boost from braking")

func negative(x: int) -> void:
	var label := "%s %s"%["map" if rebound else "key","lip" if x==96 else "void"]
	await run_up(x)
	for i in 180:
		if p.position.z< -16.:break
		await physics_frame
	var count: int = p.glide.last_landing.get("count",0)
	logbook.clear()
	key(jump,false)
	if x==96:key(grip)
	await ticks(2)
	if x==112:key(jump)
	await ticks(27)
	var caught: bool = p.state=="hang" if x==96 else p.glide.active and not p.is_on_floor()
	check(caught and jump_count()==0 and p.glide.touch_window==0.,label+" no reusable impulse")
	check(p.glide.last_landing.get("count",0)==count,label+" no distance credit")
	release_custom()

func edge_burst(slow: bool) -> void:
	var label := "%s %s"%["map" if rebound else "key","flare burst" if slow else "run burst"]
	await run_up(16)
	for i in 190:
		if slow and p.position.z< -10.:key(back)
		if p.position.y-18.<.50:break
		await physics_frame
	var count: int = p.glide.last_landing.get("count",0)
	logbook.clear()
	key(back,false)
	var foot := false
	var early := false
	for i in 45:
		if i in [0,2,4,6]:
			key(jump,false)
			key(jump)
		await physics_frame
		if p.is_on_floor():foot=true
		if p.velocity.y>1. and not foot:early=true
	check(foot and not early,label+" rise follows support")
	check(jump_count()==1 and logbook.count("翼降接跳")==1,label+" four taps, one jump")
	check(p.glide.last_landing.get("count",0)==count+1,label+" one record")

func refuse() -> void:
	var label := "map " if rebound else "key "
	await run_up(128)
	for i in 190:
		if p.position.y-18.<.45:break
		await physics_frame
	logbook.clear()
	key(jump,false)
	key(jump)
	var bumped := false
	var credit := false
	var xfer := 0.
	for i in 30:
		await physics_frame
		if p.is_on_wall():bumped=true
		if bumped:
			if p.glide.touch_window>0. or p._carry_window>0.:credit=true
			xfer=maxf(xfer,p.get_speed())
	check(bumped and not credit and not logbook.has("翼降接跳"),label+" wall removes carry")
	check(xfer<.3 and jump_count()<=1,label+" no wall multiplication")
	await run_up(16)
	for i in 190:
		if p.position.y-18.<1.48:break
		await physics_frame
	logbook.clear()
	key(jump,false)
	for i in 40:
		if p.is_on_floor():break
		await physics_frame
	check(p.is_on_floor() and p.glide.touch_window==0.,label+" early stow does not bank energy")
	key(jump)
	await ticks(8)
	check(jump_count()==1 and logbook.has("起跳"),label+" normal jump after ordinary fall")

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	for x in [96,112,128]:box(Vector3(x,19.5,8),Vector3(9,1,16))
	box(Vector3(96,17.8,-23.3),Vector3(9,4.4,9))
	box(Vector3(128,17.5,-55),Vector3(9,1,94))
	box(Vector3(128,20.,-19.7),Vector3(11,5,2))
	p.configure_glide(true)
	for custom in [false,true]:
		map_inputs(custom)
		for slow in [false,true]:
			await carry(slow,.42,0)
			await carry(slow,.42,2)
			await carry(slow,.29,3)
			await carry(slow,.34,1,3)
			await carry(slow,.36,-1)
			await edge_burst(slow)
		await refuse()
		await negative(96)
		await negative(112)
	release_custom()
	Keys.install(Keys.DEFAULTS)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(5)
	print("V64_CARRY ",checks-errors,"/",checks)
	quit(1 if errors else 0)
