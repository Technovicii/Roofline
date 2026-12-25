extends "res://tests/v64_glide.gd"
## A flat, wide test deck isolates the conveyor's moving frame of reference
## from the hall's sign and access ramp. No writes to the player motor.
const DRIVE := preload("res://game/openstory/station_belt.gd").METRES_PER_SECOND
const ELEVATION := 85.
var deck: StaticBody3D
var replay := false

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	replay = "trace" in OS.get_cmdline_user_args()
	for axis: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
		for move in ["fast","drift","slow","roll","reverse","left","right","brake","quiet","swap","stop","turn","half","opposed","cold","over","idleto"]:
			await run_deck(axis,move)
	release()
	p.configure_glide(false)
	platform.queue_free()
	await ticks(6)
	print("V64_GLIDE_CARRIER %d/%d"%[checks-errors,checks])
	quit(1 if errors else 0)

func spawn_deck(motion: Vector3) -> void:
	box(Vector3(0,ELEVATION-.5,0),Vector3(144.,1.,144.))
	deck = platform.get_child(-1) as StaticBody3D
	deck.constant_linear_velocity = motion

func run_deck(axis: Vector3, move: String) -> void:
	release()
	var start := axis*DRIVE
	var across := axis.cross(Vector3.UP)
	var facing := axis
	match move:
		"left": facing = -across
		"right": facing = across
		"reverse","turn": facing = -axis
		"cold": start = Vector3.ZERO
	spawn_deck(start)
	p.respawn(Vector3.UP*(ELEVATION+.055),facing)
	p.set_comfort({"toggle_sprint":false,"reduced_motion":move=="quiet"})
	await ticks(10)
	var id := "%s / %s"%[axis,move]
	var coast := move in ["drift","idleto"]
	var slow := move in ["slow","roll"]
	if not coast:
		key(KEY_W)
		if not slow:key(KEY_SHIFT)
	await ticks(25)
	logbook.clear()
	var run_speed := 0. if coast else (Player.WALK_SPEED if slow else Player.SPRINT_SPEED)
	var first: Vector3 = facing*run_speed+start
	check(p.is_on_floor() and p.get_platform_velocity().distance_to(start)<.001 and p.velocity.distance_to(facing*run_speed)<.002 and p.get_real_velocity().distance_to(first)<.004,id+" initial step")
	var held := move in ["brake","quiet"]
	key(KEY_SPACE)
	await ticks(2)
	if not held:key(KEY_SPACE,false)
	var air: Vector3 = p.velocity.slide(Vector3.UP)
	check(not p.is_on_floor() and air.distance_to(first)<.002,id+" takeoff drift counted once")
	var count := 0
	var contact := false
	var roll := false
	var landing := Vector3.ZERO
	var deck_at := start
	var walkoff := Vector3.ZERO
	var last: Vector3 = p.position
	var max_error := 0.
	var sample := 0
	for t in 89:
		if t==6:
			match move:
				"turn","opposed": deck_at = -start
				"half": deck_at = start*.5
				"stop": deck_at = Vector3.ZERO
				"cold": deck_at = axis*DRIVE
				"over": deck_at = across*DRIVE
				"swap":
					deck.queue_free()
					spawn_deck(start)
			deck.constant_linear_velocity = deck_at
		if move=="brake":key(KEY_S,t>=24 and t<39)
		if move=="roll":key(KEY_C,t>=38)
		if move=="idleto" and t==38:key(KEY_W,true)
		if held and t==32:key(KEY_SPACE,false)
		if held and t==34:key(KEY_SPACE,true)
		if t==44 and move not in ["roll","brake","quiet"]:
			key(KEY_SPACE)
		if t==47 and not held:key(KEY_SPACE,false)
		await physics_frame
		var displacement:Vector3 = (p.position-last)*60.
		last = p.position
		max_error=maxf(max_error,displacement.distance_to(p.get_real_velocity()))
		sample+=1
		if replay:print("L|",axis,"|",move,"|",t,"|",p.position,"|",p.velocity,"|",p.get_platform_velocity(),"|",p.get_real_velocity(),"|",p.state,"|",p.glide.active)
		if p.is_on_floor():
			if not contact:
				landing=p.velocity
				contact=true
				roll=p.state=="roll"
				if held:check(not p.glide.active and p.glide.touch_window>0. and logbook.count("开翼")==1 and ("展翼减速" in logbook)==(move=="brake"),id+" held touch after reopen")
			count+=1
			if count>=5:break
		elif contact:
			walkoff=p.velocity.slide(Vector3.UP)
			break
	check(contact and max_error<.003 and sample>=39,id+" position ledger")
	if move=="roll":
		check(roll and absf(landing.dot(axis)-(Player.WALK_SPEED+.8))<.01,id+" roll uses corrected approach")
	elif held:
		check(count==5 and p.state not in ["jump","fall"] and landing.dot(axis)>=-.0001 and landing.dot(axis)<6.,id+" one press does not hop")
	elif move=="idleto":
		check(count==1 and walkoff.dot(axis)<=Player.SPRINT_SPEED+.01 and walkoff.dot(axis)>DRIVE,id+" push forward while still in air")
	else:
		var expected:Vector3 = first
		if move in ["fast","drift","slow","left","right"]:expected-=start
		# Air control competes with reverse/sideward drift; the first
		# touchdown step must still retain the full tangential component.
		var normal := landing.dot(axis)
		if move in ["fast","drift","slow"]:
			check(landing.distance_to(expected)<.005 and walkoff.distance_to(first)<.003,id+" no drift multiplication")
		elif move in ["left","right"]:
			check(absf(normal)<.005 and landing.dot(facing)>9.1 and count==1,id+" retain sideways control")
		elif move=="reverse":
			check(absf(normal+Player.SPRINT_SPEED)<.01 and walkoff.distance_to(first)<.005,id+" no deduction on reversal")
		elif move=="turn":
			check(absf(normal+Player.SPRINT_SPEED)<.01,id+" never subtract an unearned reversed belt")
		else:
			check(landing.distance_to(expected)<.005,id+" distinct motion or deck is not debited")
	print("DRIFT ",id," lift ",first," deck ",deck_at," touchdown ",landing," exit ",walkoff," n ",sample," residual ",max_error)
	release()
	deck.queue_free()
	await ticks(2)

