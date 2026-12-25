extends "res://tests/v64_glide.gd"
## Input edges at the rain-sill. Motion between resets is solely motor-driven.
## 1.09 m clearance on a full-height deck; a standing capsule cannot fit.
const SILL_X := 144
const PLAIN_X := 16
const DECK := 18.
const LIMIT := -26.05
var forward: Key
var back: Key
var jump: Key
var slide: Key
var custom := 0

func release_all() -> void:
	release()
	for c in [KEY_I,KEY_K,KEY_J,KEY_L]:key(c,false)

func inputs(i: int) -> void:
	custom=i
	release_all()
	var list := Keys.DEFAULTS.duplicate()
	if i==2:
		list[0]=KEY_I
		list[1]=KEY_K
		list[5]=KEY_J
		list[7]=KEY_L
	Keys.install(list)
	forward=list[12 if i==1 else 0]
	back=list[13 if i==1 else 1]
	slide=list[16 if i==1 else 7]
	jump=list[5]

func here(beam: bool) -> void:
	release_all()
	await reset_landing(SILL_X if beam else PLAIN_X)
	key(forward)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z<=.18:break
		await physics_frame
	key(jump)
	await ticks(50)

func exercise(trick: String, height: float) -> void:
	var beam := trick in ["queue","after","bar","link"]
	await here(beam)
	var tag := "%d %s %.2f"%[custom,trick,height]
	var floor_tick := -1
	var began := -1
	var recorded := -1
	var low := false
	var hit := false
	var v_entry := 0.
	var v_first := 0.
	var v_exit := 0.
	var distance := 0.
	var jam := false
	var early := false
	var respawned := false
	var start: int = p.glide.last_landing.get("count",0)
	for i in 176:
		if p.is_on_floor() and floor_tick<0:
			floor_tick=i
			v_entry=p.get_speed()
			distance=p.position.z
			if trick=="after":key(slide)
			if trick=="jump":
				key(jump,false)
				key(jump)
			if trick=="released":key(slide,false)
		if began<0 and p.position.y<DECK+height and p.glide.active:
			began=i
			if trick not in ["after","bar"]:key(slide)
			if trick=="brake":key(back)
			if trick in ["dive","late_dive"]:key(KEY_F)
			if trick=="swap":
				key(jump,false)
				key(jump)
		if began>=0 and i==began+1:
			match trick:
				"drop":key(slide,false)
				"pause":
					paused=true
					await process_frame
					await process_frame
					paused=false
				"respawn":
					p.respawn(Vector3(PLAIN_X,20.06,7.55))
					key(forward,false)
					key(jump,false)
					respawned=true
		if p.state=="slide" and recorded<0:
			recorded=i
			v_first=p.get_speed()
			if floor_tick<0:early=true
		if floor_tick>=0:
			if p.position.z< -22.8 and p.position.z> -25.4:low = low or (p._low and p.state=="slide")
			if p.position.z<LIMIT and not hit:
				hit = true
				v_exit=p.get_speed()
				if trick=="link":
					key(slide,false)
					key(jump,false)
					key(jump)
			if p.is_on_wall():jam=true
			if i>floor_tick+60:break
		await physics_frame
	var count: int=p.glide.last_landing.get("count",0)
	print("SILL ",tag," margin ",floor_tick-began," input ",began," landed ",floor_tick," slide ",recorded," entry ",distance," speed ",v_entry," / ",v_first," / ",v_exit," events ",logbook)
	check(began>=0 and floor_tick>=0 and not early,tag+" first step is physical")
	if trick in ["queue","after","link"]:
		check(recorded>=floor_tick+1 and recorded<=floor_tick+(2 if trick=="after" else 1) and logbook.count("滑铲")==1 and not logbook.has("落地翻滚"),tag+" one slide on plant")
		check(low and hit and not jam and v_first<=10.301 and v_exit>6.5,tag+" clear beam, no boost")
		if trick=="link":check(logbook.count("滑铲接跳")==1,tag+" jump after exit")
	elif trick=="bar":check(jam and not hit and recorded<0,tag+" beam is solid")
	elif trick=="dive":check(logbook.has("俯冲翻滚") and logbook.has("落地翻滚") and recorded<0,tag+" hard impact rolls")
	elif trick in ["jump","swap"]:check(logbook.has("翼降接跳") and recorded<0,tag+" jump takes priority")
	else:check(recorded<0 and not logbook.has("滑铲"),tag+" no queued slide")
	check(count==start+(0 if respawned else 1),tag+" contact credit exactly once")
	release_all()

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	box(Vector3(SILL_X,19.5,8.),Vector3(9.,1.,16.))
	box(Vector3(SILL_X,17.5,-55.),Vector3(9.,1.,94.))
	box(Vector3(SILL_X,19.59,-24.05),Vector3(7.,1.,3.30))
	p.configure_glide(true)
	for i in 3:
		inputs(i)
		for height in [.065,.18,.31]:await exercise("queue",height)
		for task in ["link","after","bar","drop","released","brake","jump","pause","dive","respawn"]:await exercise(task,.28)
		await exercise("early",.64)
		for task in ["jump","swap","released","brake","late_dive"]:await exercise(task,.065)
	release_all()
	Keys.install(Keys.DEFAULTS)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(5)
	print("V64_WING_SILL ",checks-errors,"/",checks)
	quit(1 if errors else 0)
