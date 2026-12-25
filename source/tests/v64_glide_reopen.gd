extends "res://tests/v64_glide.gd"
## Crossing and hovering: active wind, cap, deliberate release, interruption,
## and a real slide over an unsupported edge. Only physical keys drive motion.
var jump := KEY_SPACE
var run_key := KEY_W
var brake := KEY_S
var low := KEY_C
var custom := 0

func clear_keys() -> void:
	release()
	for k in [KEY_I,KEY_J,KEY_K,KEY_L]:key(k,false)

func use_layout(index: int) -> void:
	clear_keys()
	custom=index
	var bindings := Keys.DEFAULTS.duplicate()
	if index==1:
		bindings[0]=KEY_I
		bindings[5]=KEY_J
		bindings[1]=KEY_K
		bindings[16]=KEY_L
	Keys.install(bindings)
	run_key=bindings[0]
	jump=bindings[5]
	brake=bindings[1]
	low=bindings[16]

func takeoff(x: int) -> void:
	clear_keys()
	await reset_landing(x)
	key(run_key)
	key(KEY_SHIFT)
	for i in 105:
		if p.position.z<.18:break
		await physics_frame
	key(jump)
	await ticks(17)

func across(mode: String, gap: int) -> void:
	var name := "%d %s %d"%[custom,mode,gap]
	vent.position=Vector3(-16,15,-17)
	vent.show()
	await takeoff(-16)
	check(p.velocity.y>1. and not p.glide.active,name+" no early launch")
	var target := 21.86 if mode=="off" else 17.
	for i in 130:
		if -p.position.z>target:break
		await physics_frame
	var start: Vector3 = p.position
	var rise: float = p.velocity.y
	var wind: int = p.glide.wind_rides
	var speed: float = p.get_speed()
	check(p.glide.lifting and rise>2.,name+" actual updraft")
	if gap>0:
		key(jump,false)
		await ticks(gap)
		check(not p.glide.active and p.velocity.y<rise,name+" gravity while packed")
	match mode:
		"hide":vent.hide()
		"brake":key(brake)
		"dive":key(KEY_F)
		"pause":
			paused=true
			await ticks(455)
			paused=false
		"focus":p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if gap>0 and mode!="hold":key(jump)
	await physics_frame
	if mode=="dive":await physics_frame
	if mode in ["hold","off","hide","pause","focus","long","dive"]:
		check(not p.glide.active and logbook.count("开翼")==1,name+" not re-opened")
		if mode=="dive":check(p.state=="dive",name+" dive owns the arc")
		elif mode=="hold":
			await ticks(18)
			check(not p.glide.active and p.velocity.y<0.,name+" does not auto-open")
		clear_keys()
		vent.show()
		return
	check(p.glide.active and p.glide.lifting and p.velocity.y<=rise+.001,name+" return on first tick, no impulse")
	if mode=="brake":
		check(p.glide.braking and p.get_speed()<speed-.15,name+" brake acts on return")
		key(brake,false)
	for i in 165:
		if p.position.z< -28.:break
		await physics_frame
	var exit: Vector3 = p.position
	key(jump,false)
	for i in 180:
		if p.is_on_floor() or p.position.y<14.:break
		await physics_frame
	check(p.is_on_floor() and absf(p.position.z+33.28)<.39 and exit.y>23.1 and exit.y<23.45,name+" flight envelope and actual roof")
	check(logbook.count("开翼")==1 and logbook.count("借风")==1 and p.glide.wind_rides==wind,name+" one wind, one flight")
	print("REOPEN ",name," at ",start," exit ",exit," plant ",p.position)
	clear_keys()

func tower(peak: bool, gap: int) -> void:
	var name := "%d %s %d"%[custom,"cap" if peak else "tower",gap]
	vent.position=Vector3(-32,20.,0.)
	clear_keys()
	await reset_landing(-32)
	key(jump)
	await ticks(230 if peak else 113)
	check(p.glide.hovering and logbook.count("风满")==int(peak),name+" lifted")
	for j in 2:
		key(jump,false)
		await ticks(gap)
		key(jump)
		await physics_frame
		check(p.glide.active and p.glide.hovering and absf(p.get_speed())<.001,name+" immediate, stationary")
		await ticks(9)
	await ticks(165)
	check(absf(p.velocity.y)<.03 and absf(p.position.y-31.33)<.03 and logbook.count("风满")==1 and logbook.count("借风")==1,name+" one cap and one wind sound")
	key(run_key)
	await ticks(31)
	check(not p.glide.hovering and p.position.z<-.7,name+" heading still controllable")
	clear_keys()

func sill(delay: int, held: bool) -> void:
	var name := "edge %d %d %s"%[custom,delay,held]
	clear_keys()
	await reset_landing(96)
	key(run_key)
	key(KEY_SHIFT)
	var slip := false
	for i in 128:
		if not slip and p.position.z<2.:
			key(low)
			slip=true
		if not p.is_on_floor():break
		await physics_frame
	check(slip and logbook.count("滑铲")==1 and not p.is_on_floor(),name+" slid across a real rim")
	await ticks(delay)
	key(jump)
	if not held:key(low,false)
	await ticks(42)
	check(p.glide.active and logbook.count("开翼")==1 and logbook.count("滑铲接跳")==int(delay<=4),name+" footing window unchanged")
	check(logbook.count("滑铲")==1 and not p._low and p._wing_slide==0. and p.glide.touch_window==0.,name+" no ghost slide")
	clear_keys()

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	box(Vector3(96,19.5,8.),Vector3(9.,1.,16.))
	p.configure_glide(true)
	for i in 2:
		use_layout(i)
		for gap in [0,1,3,6]:await across("live",gap)
		for mode in ["brake","hold","hide","dive","pause","focus"]:await across(mode,2)
		await across("off",6)
		await across("long",8)
		for peak in [false,true]:
			for gap in [1,6]:await tower(peak,gap)
		for held in [true,false]:
			for delay in [1,4,8,12]:await sill(delay,held)
	clear_keys()
	Keys.install(Keys.DEFAULTS)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(6)
	print("V64_GLIDE_REOPEN ",checks-errors,"/",checks)
	quit(1 if errors else 0)
