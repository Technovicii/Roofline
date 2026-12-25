extends "res://tests/v64_glide.gd"
## Braked steering and free look use the same bindings as ordinary flight.
## Includes a full-charge launch, key handoffs, remap and ground transitions.
var fwd:Key = KEY_W
var brake:Key = KEY_S
var jump:Key = KEY_SPACE

func layout(index:int) -> void:
	release()
	var keys := Keys.DEFAULTS.duplicate()
	if index==1:
		keys[0]=KEY_I
		keys[1]=KEY_K
		keys[5]=KEY_J
	Keys.install(keys)
	fwd=keys[12 if index==2 else 0]
	brake=keys[13 if index==2 else 1]
	jump=keys[5]

func lift(charged:=false, column:=64) -> void:
	await reset_landing(column)
	key(fwd)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z<=(1.55 if charged else .30):break
		await physics_frame
	if charged:
		key(KEY_Q)
		await ticks(36)
		key(KEY_Q,false)
		await ticks(4)
	key(jump)
	await ticks(56)

func clear_keys() -> void:
	key(fwd,false)
	key(brake,false)
	key(jump,false)
	release()

func gaze(angle:float) -> void:
	p.yaw=wrapf(angle,-PI,PI)
	p.aim.rotation.y=p.yaw

func arc(deg:float, steer:bool, scheme:int) -> void:
	var charged := scheme==1
	await lift(charged)
	var label:="%d° %s/%d"%[deg,"turn" if steer else "free",scheme]
	var normal:=Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(deg))
	var start:Vector3=p.glide._heading
	var last:=start
	var peak:=0.
	var high_speed:=0.
	var sustained:=true
	if not steer:key(fwd,false)
	key(brake)
	for i in 108:
		var delta:=clampf(angle_difference(p.yaw,deg_to_rad(deg)),-.066,.066)
		gaze(p.yaw+delta)
		p.pitch=deg_to_rad(43.)*sin(PI*float(i)/108.)
		await physics_frame
		var facing:Vector3=p.glide._heading
		var slip:=absf(rad_to_deg(last.signed_angle_to(facing,Vector3.UP)))
		if i>=30:high_speed=maxf(high_speed,p.get_speed())
		peak=maxf(peak,slip)
		sustained=sustained and p.glide.active and p.glide.braking
		last=facing
	check(sustained and peak<3.02 and absf(high_speed-3.55)<.02,label+" capped turn, no speed gain")
	check(last.dot(normal if steer else start)>.99998,label+" heading")
	check(logbook.count("展翼减速")==1 and logbook.count("蓄力远跳")==int(charged),label+" single cue")
	clear_keys()

func handoff(at:int) -> void:
	await lift()
	var straight:Vector3=p.glide._heading
	gaze(PI*.45)
	key(brake)
	await ticks(at)
	var after:Vector3=p.glide._heading
	key(fwd,false)
	await physics_frame
	var paused:Vector3=p.glide._heading
	gaze(-PI*.65)
	await ticks(18)
	check(after.dot(paused)>.99999 and paused.dot(p.glide._heading)>.99999,"release free on tick %d"%at)
	check((after.dot(straight)>.99999)==(at<=6),"handoff overlap %d"%at)
	key(fwd)
	await ticks(4)
	check(paused.dot(p.glide._heading)>.99999,"timer re-arms after free look")
	clear_keys()

func lateral(side:int) -> void:
	await lift()
	var strafe:=KEY_A if side<0 else KEY_D
	key(brake)
	key(strafe)
	await ticks(36)
	var three:Vector3=p.glide._heading
	key(fwd,false)
	await ticks(23)
	var two:Vector3=p.glide._heading
	var span:=side*.86
	var pair:=Vector3.FORWARD.rotated(Vector3.UP,-span/sqrt(2.))
	var triple:=Vector3.FORWARD.rotated(Vector3.UP,-span)
	check(three.dot(triple)>.99995 and two.dot(pair)>.99995,"lateral priorities %d"%side)
	key(strafe,false)
	gaze(PI*.7)
	await ticks(19)
	check(two.dot(p.glide._heading)>.99995 and p.glide.braking,"brake/free after side input")
	clear_keys()

func hover() -> void:
	vent.position=Vector3(-32,20.,0.)
	await reset_landing(-32)
	key(jump)
	await ticks(210)
	var here:Vector3=p.position
	key(brake)
	key(fwd)
	gaze(1.4)
	await ticks(36)
	check(p.glide.hovering and p.position.distance_to(here)<.025 and not p.glide.braking,"no accidental launch at neutral height")
	key(brake,false)
	await ticks(20)
	var straight:=Vector3.FORWARD.rotated(Vector3.UP,1.4)
	check(not p.glide.hovering and p.glide._heading.dot(straight)>.9999,"release to fly from the vent")
	clear_keys()

func run_out(charged:bool) -> void:
	await lift(charged,48)
	key(brake)
	await ticks(7)
	gaze(.26)
	await ticks(25)
	gaze(0.)
	await ticks(24)
	key(brake,false)
	for i in 250:
		if p.is_on_floor():break
		await physics_frame
	check(p.is_on_floor() and p.get_speed()>10. and not p.glide.braking and p.velocity.z< -10.,"released brake carries velocity")
	key(jump,false)
	await ticks(35)
	check(p.is_on_floor() and p.get_speed()>9. and logbook.count("开翼")==1 and p.glide._trim_hold==0.,"continuous ground sprint")
	clear_keys()

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	for scheme in 3:
		layout(scheme)
		for deg in [-180.,-143.,-92.,-30.,0.,45.,83.,121.,179.]:
			await arc(deg,true,scheme)
		for deg in [-179.,83.,134.]:
			await arc(deg,false,scheme)
		for at in [1,4,6,7,17]:await handoff(at)
		for side in [-1,1]:await lateral(side)
		await hover()
		await run_out(false)
		await run_out(true)
	layout(0)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(6)
	print("V64_GLIDE_TRIM ",checks-errors,"/",checks)
	quit(1 if errors else 0)
