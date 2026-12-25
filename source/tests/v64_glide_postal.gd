extends "res://tests/v64_station_belt.gd"
## One continuous F5 route through the real cabinet, sorting room, high
## transfer window and return approach. Only the independent timing cases
## after the round trip use restarts. Headless: heading set, no OS mouse.
## -- trace logs position | motor | carrier | displacement/s | state |
## wing | brake | input mask (W,S,Shift,Space,E,C from bit 5 to 0) | yaw.
## -- remap binds I,K,Z,J,L; -- revisit includes one real district handoff.
var notes: Array[String] = []
var samples := 0
var residual := 0.
var snap := Vector3.ZERO
var gain := 1.
var mapped := false
const ALTERNATE := {KEY_W:KEY_I,KEY_S:KEY_K,KEY_SHIFT:KEY_Z,KEY_SPACE:KEY_J,KEY_C:KEY_L}

func key(code:int,down:bool) -> void:
	super.key(ALTERNATE.get(code,code) if mapped else code,down)

func _run():
	args=OS.get_cmdline_user_args()
	native=true
	args.append("promenade")
	await _native()
	print("V64_GLIDE_POSTAL ",assertions-failures,"/",assertions," samples=",samples," residual=",residual)
	quit(1 if failures else 0)

func pace():
	key(KEY_SHIFT,not ("toggle" in args and p.sprint_enabled()))
	key(KEY_W,true)

func ledger(tag: String, t: int):
	var real: Vector3=p.get_real_velocity()
	var platform: Vector3=p.get_platform_velocity()
	var delta: Vector3=(p.position-snap)*60.
	snap=p.position
	samples+=1
	residual=maxf(residual,real.distance_to(delta))
	if "trace" in args:
		var keys := 0
		for action in ["forward","back","sprint","jump","grab","crouch"]:
			keys=(keys<<1)|int(Input.is_action_pressed(action))
		print("P|",tag,"|",t,"|",p.position,"|",p.velocity,"|",platform,"|",real,"|",p.state,"|",p.glide.active,"|",p.glide.braking,"|",keys,"|",p.yaw)

func _promenade():
	await flight_loop()
	# Test-only: service the returned menu once before destroying the tree
	# if X11 mouse tests started with --disable-render-loop.
	if DisplayServer.get_name()!="headless" and not RenderingServer.render_loop_enabled:
		game.call("_show_menu")
		await wait(6)
		RenderingServer.render_loop_enabled=true
		await RenderingServer.frame_post_draw

func flight_loop():
	game.settings.options.reduced_motion="still" in args
	p.set_comfort({"toggle_sprint":"toggle" in args,"reduced_motion":"still" in args})
	belt=w.get_node("PostalBelt")
	p.action_performed.connect(func(a):notes.append(a))
	await wait(3)
	route="town to counter"
	if not await run_route(CABINET+POST,false):return
	if not check(belt.powered and belt.motor_lamps.is_visible_in_tree(),"physical postal switch"):return
	if "revisit" in args and not await revisit():return
	route="sprint to high sill"
	if not await run_route(SETUP.slice(1)+BOOST,false):return
	route="return flight"
	notes.clear()
	aim(Vector3.BACK)
	pace()
	var hopped := false
	var wing := 0
	var on_deck := 0
	var mark := Vector3.ZERO
	snap=p.position
	for i in 426:
		if p.position.z>=21.95 and not hopped:
			key(KEY_SPACE,true)
			hopped=true
		if p.glide.active or wing>0:
			wing+=1
			if wing==4:key(KEY_S,true)
			if wing==14:
				check(p.glide.braking,"flare before folding")
				key(KEY_S,false)
				key(KEY_SPACE,false)
			if wing==16:
				check(not p.glide.active,"two-step pack")
				key(KEY_SPACE,true)
			if wing==18:check(p.glide.active and not p.glide.braking and notes.count("开翼")==1,"resume powered return once")
		await physics_frame
		ledger("return",i)
		if hopped and wing>0 and p.is_on_floor():
			on_deck+=1
			if on_deck==1:
				check(p.get_platform_velocity().z< -5.59 and p.velocity.z>10.9 and not p.glide.active,"wing reaches powered counterflow without losing reverse speed")
				print("RETURN ",p.position," ",p.velocity," ",p.get_platform_velocity()," ",notes)
			if on_deck==24:mark=p.position
			if on_deck==84:
				check(p.state=="sprint" and absf(p.velocity.z-9.2)<.01 and absf(p.position.z-mark.z-3.6)<.03,"one full second at 9.2−5.6; no held-key second jump")
				break
	check(on_deck>=84,"counterflow sustained")
	relax()
	await wait(16)
	if "return" in args:return
	if "remap" in args:
		var layout: Array = KEYS.DEFAULTS.duplicate()
		for code in ALTERNATE.keys():layout[KEYS.DEFAULTS.find(code)]=ALTERNATE[code]
		KEYS.install(layout)
		mapped=true
	for tag in ["hop","wing","idle","press"]:await circuit(tag)
	for multiplier in [.35,1.,2.]:
		gain=multiplier
		p.set_comfort({"sensitivity":gain})
		for tag in ["right","left","soft-","soft+"]:await circuit(tag)
	check(residual<.006,"60 Hz position ledger")
	if mapped:
		KEYS.install(KEYS.DEFAULTS)
		mapped=false

# Discrete, whole-pixel mouse input in a native window. The headless
# counterpart replays just the same rounded angle, not the OS event.
func look(angle:float):
	var start:float=p.yaw
	var units := roundi(-angle/p.sensitivity)
	var motion := InputEventMouseMotion.new()
	motion.screen_relative=Vector2(units,0)
	motion.relative=motion.screen_relative
	var window := DisplayServer.get_name()!="headless"
	if window:
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
	else:
		p.yaw=wrapf(p.yaw-units*p.sensitivity,-PI,PI)
		p.aim.rotation.y=p.yaw
	var error:=absf(angle_difference(start+angle,p.yaw))
	check((not window or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED) and error<.00001+p.sensitivity*.51,"mouse quantization")
	print("LOOK ",DisplayServer.get_name()," ",gain," px ",units," Δ ",p.yaw-start," err ",error)


func circuit(tag:String):
	route=tag
	relax()
	p.respawn(Vector3(96.,TOP+.03,79.54))
	await wait(12)
	notes.clear()
	var count := 3 if tag in ["hop","wing","idle"] else 1
	var coast := tag=="idle"
	var hold := tag in ["wing","press","right","left","soft-","soft+"]
	var side := tag in ["right","left","soft-","soft+"]
	var hard := tag in ["right","left"]
	var jumps := 0
	var landings := 0
	var air := false
	var first := false
	var since := 0
	var peak := 0.
	var speed: Array[float] = []
	var transit: Array[float] = []
	var flags := 0
	var start := 54.5 if coast else 70.
	aim(Vector3.FORWARD)
	pace()
	snap=p.position
	for i in 484:
		if coast and not first and p.position.z<74.:key(KEY_W,false)
		if not first and p.position.z<start:
			check(p.get_platform_velocity().z< -5.59 and absf(p.velocity.z+(0. if coast else 9.2))<.006,"clean boarding")
			key(KEY_SPACE,true)
			first=true
		if air:
			since+=1
			if side and since==1:
				var sign_dir:float=1. if tag in ["left","soft-"] else -1.
				look(sign_dir*deg_to_rad(90. if hard else 4.))
			var keep:bool=hold and (jumps==count or p.velocity.y>=-1. or p.position.y>8.67)
			var repeat:bool=jumps<count and p.velocity.y< -2. and p.position.y<8.43
			key(KEY_SPACE,keep or repeat)
		await physics_frame
		ledger(tag+str(gain) if side else tag,i)
		if not first:continue
		var here:bool=p.is_on_floor()
		if not here and not air:
			air=true
			since=0
			jumps+=1
			speed.append(-p.velocity.z)
		if air and here:
			air=false
			landings+=1
			transit.append(-p.velocity.z)
			if p.get_platform_velocity().z< -5.59:
				flags+=1
			if landings>=count:break
		if hard and since>=75:break
		if air:peak=maxf(peak,Vector2(p.velocity.x,p.velocity.z).length())
		if p.position.z<21.:break
	print("BELT ",tag," launch ",speed," touchdown ",transit," peak ",peak," ",p.position," ",notes)
	check(jumps==count and speed.size()==count and absf(speed.front()-(5.6 if coast else 14.8))<.01,"preserve first launch")
	check(peak<=(5.61 if coast else 14.81),"no stacked impulse")
	match tag:
		"idle","hop":
			check(flags==3 and absf(speed.min()-speed.max())<.003 and transit.max()<=(.005 if coast else 9.21),"three clean replants")
		"wing":
			check(flags>=2 and notes.count("开翼")==3 and notes.count("翼降接跳")==2 and speed[1]>11. and speed[2]>11.,"two real chained wing jumps")
		"press":
			await wait(10)
			check(flags==1 and notes.count("开翼")==1 and p.is_on_floor(),"holding jump lands with no rebound")
			check(absf(p.velocity.z+9.2)<.03,"back to natural sprint, no hidden speed spike")
		"soft-","soft+":
			check(flags==1 and p.velocity.x*(1. if tag=="soft+" else -1.)>.6,"retain lateral velocity")
			check(absf(p.velocity.z+5.6)<.2,"subtract only forward overlap")
		"left","right":
			check((p.position.x-96.)*(1. if tag=="right" else -1.)>5. and p.glide.active and p.get_platform_velocity().is_zero_approx(),"free side exit")
	relax()
	await wait(8)

