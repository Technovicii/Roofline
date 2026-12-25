extends "res://tests/v64_pilot.gd"
## South lanterns. Run with --headless --fixed-fps 60 or the X11/Windows
## renderer. Add -- stress for three delays and a walk back via the street.
## Only the initial footing is selected. No subsequent pose/velocity writes
## or checkpoints. In a graphical run all steering uses real mouse events.
var step_idx:=0
var point:Vector3
var scene:=""
var held:={}
var note:=""
var ticker:=0
var start_phase:=0
var pitch_target:=-8.
var azimuth:=-90.
var turn_limit:=2.7
var auto_log:=false
var gap:=0
var reset_at:=-500
var watch:=false
var assist:=false
var weakest:=10.
var wing_min:=10.
var first_floor:=Vector3.ZERO
var next_floor:=Vector3.ZERO
var sweep:=0.
var stiff:=0.
var last_arm:=3.50
var clipped:=0
var red:=0
var peak:=0.
var last_pitch:=0.
var last_yaw:=0.
var last_landed:=false
var views:=0
var hidden:=0
var max_hidden:=0
var observed:=0
var folded_moment:=0
var still_open:=false

func _initialize() -> void:run.call_deferred()

func press(code:Key,value:=true) -> void:
	if held.get(code,false)!=value:
		key(code,value)
		held[code]=value

func face() -> void:
	turn(deg_to_rad(azimuth),turn_limit)
	var vertical:=clampf(deg_to_rad(pitch_target)-p.pitch,-.05,.05)
	if absf(vertical)<.0001:return
	if opengl:
		var ev:=InputEventMouseMotion.new()
		ev.screen_relative=Vector2(0.,-vertical/p.sensitivity)
		ev.relative=ev.screen_relative
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
	else:p.pitch=clampf(p.pitch+vertical,-1.31,1.24)

func goto(k:int) -> void:
	step_idx=k
	start_phase=ticker

# 17.5 m lamps -> 12.9 m long house -> 10.8 m short house -> 7.0 m arcade.
func outer() -> void:
	match step_idx:
		0:
			press(KEY_W)
			press(KEY_SHIFT)
			azimuth=-90.
			if point.x>75.8:goto(1)
		1:
			azimuth=0.
			if point.z<191.:goto(2)
		2:
			azimuth=-8.
			if point.z<181. and gap>0 and reset_at<0:
				reset_at=ticker
			if watch and point.z<187.3 and point.z>178.5:pitch_target=41.
			else:pitch_target=-10.
			press(KEY_SPACE,ticker-reset_at>=gap or reset_at<0)
			if point.z<174.8 and assist and point.y<13.8 and point.z>172.7:
				press(KEY_E)
			if p.state=="hang":goto(15)
			elif point.y<8.:goto(16)
			elif point.z<168.4:goto(3)
		3:
			azimuth=90.
			press(KEY_E,false)
			if point.z<165.:press(KEY_SPACE,false)
			if p.is_on_floor() and point.y<15.:goto(4)
		4:
			azimuth=90.
			if point.x<77.1:
				press(KEY_SPACE)
				goto(5)
		5:
			if ticker-start_phase>3:press(KEY_SPACE,false)
			if p.is_on_floor() and point.y<11.1:goto(6)
		6:
			if point.x<54.:
				press(KEY_SPACE)
				goto(7)
		7:
			if point.x<46.8:press(KEY_SPACE,false)
			if p.is_on_floor() and point.y<8.:goto(8)
		8:
			if point.x<31.:
				press(KEY_W,false)
				goto(9)

		15:
			press(KEY_E,false)
			press(KEY_SPACE,ticker-start_phase>6)
			if p.state=="climb":
				press(KEY_SPACE,false)
				goto(17)
		16:
			press(KEY_SPACE,false)
			press(KEY_E,false)
			press(KEY_W,false)
			if p.is_on_floor():goto(18)
		17:
			if point.z<166.:goto(3)
		18:
			# The missed lip has a street rather than a checkpoint. Circle
			# outside the stair stringer first; the steps face the other way.
			pitch_target=-7.
			var elapsed=ticker-start_phase
			if elapsed<19:
				press(KEY_S)
				azimuth=-8.
			else:
				press(KEY_S,false)
				azimuth=116.
				if elapsed>45:press(KEY_W)
			if point.x<59.55:goto(19)
		19:
			azimuth=166.
			if point.z>188.45:goto(23)
		23:
			azimuth=90.
			if point.x<56.15:
				press(KEY_W,false)
				goto(20)
		20:
			azimuth=0.
			if ticker-start_phase>33:
				press(KEY_W)
				goto(21)
		21:
			if point.y>10.64 and point.z<166.5:goto(22)
		22:
			azimuth=90.
			if point.x<53.3:
				press(KEY_SPACE)
				goto(7)

# Mantle the 19.9 m service room and cut diagonally to the short house.
func inner() -> void:
	match step_idx:
		0:
			press(KEY_W)
			press(KEY_SHIFT)
			azimuth=0.
			if point.z<200.15:
				press(KEY_SPACE)
				goto(1)
		1:
			if ticker-start_phase>2:press(KEY_SPACE,false)
			if point.z<199.0:press(KEY_E)
			if p.state=="hang" or point.y>19.91:goto(2)
		2:
			press(KEY_E,false)
			press(KEY_SPACE,p.state=="hang" and ticker-start_phase>5)
			if point.z<196. and p.is_on_floor():goto(3)
		3:
			azimuth=24.
			if point.z<192.:
				press(KEY_SPACE)
				goto(4)
		4:
			azimuth=17.
			if point.z<170.:goto(5)
		5:
			azimuth=90.
			press(KEY_SPACE,false)
			if p.is_on_floor() and point.y<11.1:goto(6)
		_:
			if step_idx>5:outer()

func print_step() -> void:
	var tag:="%s %s %s %s"%[step_idx,p.state,"ground" if p.is_on_floor() else "air","wing" if p.glide.active else ""]
	if auto_log and (tag!=note or ticker%10==0):
		print(scene," ",ticker," ",tag," %.2f %.2f %.2f yaw %.0f v %.2f %.2f %.2f arm %.2f"%[point.x,point.y,point.z,rad_to_deg(p.yaw),p.velocity.x,p.velocity.y,p.velocity.z,p._arm_distance])
	note=tag

func sample() -> void:
	var arm:float=p._arm_distance
	weakest=minf(weakest,arm)
	var current_eye: float = p.boom.rotation.x
	var at_yaw: float = p.yaw
	var facing := rad_to_deg(absf(angle_difference(last_yaw,at_yaw)))
	var pitch_change := rad_to_deg(absf(current_eye-last_pitch))
	if ticker>2:
		peak=maxf(peak,pitch_change)
		sweep=maxf(sweep,facing)
		stiff=maxf(stiff,absf(last_arm-arm))
	last_arm=arm
	last_pitch=current_eye
	last_yaw=at_yaw
	if p.glide.active:
		still_open=true
		observed+=1
		# Track center-line visibility, not complete screen coverage.
		var lens: Camera3D=p.camera
		var ray:Dictionary=p._ray(lens.global_position,point+Vector3.UP*1.1)
		if not ray.is_empty():
			views+=1
			hidden+=1
			max_hidden=maxi(max_hidden,hidden)
		else:hidden=0
		wing_min=minf(wing_min,arm)
		if arm<1.:red+=1
		if not p.avatar_pivot.visible:clipped+=1
	elif still_open and step_idx==2 and gap==0 and not p.is_on_floor():
		folded_moment+=1
	var landed: bool=p.is_on_floor()
	if landed and not last_landed and point.y<15.:
		if first_floor==Vector3.ZERO:first_floor=point
		elif next_floor==Vector3.ZERO:next_floor=point
	last_landed=landed

var clean_touch := Vector3.ZERO
func loop(name_:String,late:=0,look:=false,grip:=false) -> void:
	gap=late
	watch=look
	assist=grip
	scene=name_
	reset_at=-500
	weakest=10.
	wing_min=10.
	first_floor=Vector3.ZERO
	next_floor=Vector3.ZERO
	sweep=0.
	stiff=0.
	clipped=0
	red=0
	peak=0.
	last_landed=false
	views=0
	hidden=0
	max_hidden=0
	observed=0
	folded_moment=0
	still_open=false
	held.clear()
	azimuth=-90. if scene=="outer" else 0.
	pitch_target=-8.
	await ready_at(Vector3(70.,17.5,201.5),Vector3.RIGHT if scene=="outer" else Vector3.FORWARD)
	goto(0)
	for i in 1030:
		ticker=i
		point=p.position
		print_step()
		sample()
		if "photos" in args and ticker in [44,216,261,304,372]:photo("sill-%s-%d-%03d"%[scene,gap,ticker])
		if step_idx==9 and ticker-start_phase>20:break
		if scene=="outer":outer()
		else:inner()
		face()
		await physics_frame
	release()
	var desc := "%s / release %d / look %s"%[scene,gap,watch]
	check(step_idx==9 and point.distance_to(Vector3(30.,7.,163.))<1.9 and p.is_on_floor(),desc+" reached the arcade without reset")
	check(observed>30 and max_hidden==0 and clipped==0 and red==0,desc+" continuous silhouette")
	check(folded_moment==0 and record.count("开翼")==2,desc+" no accidental fold or restart bonus")
	if scene=="inner":
		check(record.has("攀上屋顶") and absf(first_floor.y-10.8)<.1 and record.count("落地")==2,"upper diagonal bypasses one roof")
	elif gap>=100:
		check(first_floor.y<.05 and not record.has("攀上屋顶") and next_floor.y>=6.9,"walk back via the foot of the 10.8 m stairs")
	else:
		check(absf(first_floor.y-12.9)<.1 and absf(next_floor.y-10.8)<.1,"two distinct rooftop landings")
		if assist:check(record.has("抓住屋檐") and record.has("攀上屋顶"),"manual rescue at the lower edge")
		if gap==0:
			if not watch:clean_touch=first_floor
			else:check(clean_touch.distance_to(first_floor)<.05,"free look leaves flight intact")
	print("SILL ",desc," %d ticks "%ticker,first_floor," ",next_floor," arm %.2f / %.2f, delta %.2f, pitch %.2f yaw %.2f, occlusion %d/%d"%[weakest,wing_min,stiff,peak,sweep,views,observed])

func run() -> void:
	auto_log="trace" in args
	await launch_game()
	if await visit(2):
		await loop("outer")
		await loop("inner")
		if "stress" in args:
			await loop("outer",0,true)
			await loop("outer",22,true)
			await loop("outer",32,true,true)
			await loop("outer",120,true)
	if opengl:
		await tap(KEY_ESCAPE)
		game.call("_show_menu")
		await ticks(6)
		RenderingServer.render_loop_enabled=true
		await RenderingServer.frame_post_draw
	await report("SILL")
