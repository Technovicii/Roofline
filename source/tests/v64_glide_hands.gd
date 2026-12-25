extends "res://tests/v64_glide.gd"
## Sample as a person at the display, not always on fixed motor boundaries.
## --fixed-fps varies the presented-frame clock. Physics intentionally stays 60 Hz.
var fwd: Key
var back: Key
var wing: Key
var low: Key
var profile := 0
func clear_bindings() -> void:
	release()
	for code in [KEY_I,KEY_J,KEY_K,KEY_L]:key(code,false)

func bind_controls(scheme:int) -> void:
	profile=scheme
	clear_bindings()
	var keys:=Keys.DEFAULTS.duplicate()
	if scheme:
		keys[0]=KEY_I
		keys[1]=KEY_K
		keys[5]=KEY_J
		keys[7]=KEY_L
	Keys.install(keys)
	fwd=keys[0]
	back=keys[1]
	wing=keys[5]
	low=keys[7]

func start_from_deck() -> void:
	clear_bindings()
	await reset_landing(16)
	key(fwd)
	key(KEY_SHIFT)
	for i in 160:
		if p.position.z<.18:break
		await physics_frame
	key(wing)
	await ticks(49)

func approach(mode:String, lead:float) -> void:
	await start_from_deck()
	var id := "%d %s %.3f"%[profile,mode,lead]
	var pressed := false
	var armed := false
	var edge_frame := 0
	var contact_frame := -1
	var step := 0
	var initial := Engine.get_physics_frames()
	var velocity_at := 0.
	var start_count:int=p.glide.last_landing.get("count",0)
	var seen_brake := false
	var moved_back := false
	var closest := 999.
	var at := 0.
	for k in 1200:
		step=Engine.get_physics_frames()-initial
		if step>161:break
		var height:float=p.position.y-18.
		var f:bool=p.is_on_floor()
		# At 30 Hz both sole contact and the next jump can occur between
		# presentations. Use the motor's confirmed record for that pair.
		var settled:bool=p.glide.last_landing.get("count",0)==start_count+1
		if (f or settled) and contact_frame<0:
			contact_frame=step
			velocity_at=p.get_speed()
			at=p.position.z
			key(wing,false)
			if mode=="back":key(fwd,false)
			elif mode=="both":key(back,false)
		if mode=="release" and pressed and step-edge_frame>=2 and Input.is_action_pressed("crouch"):key(low,false)
		if contact_frame>=0:
			if p.velocity.z>1.:moved_back=true
			if step-contact_frame>=24:break
		elif not pressed and p.glide.active and height<lead:
			edge_frame=step
			pressed=true
			match mode:
				"slide","release","early":key(low)
				"back","both":
					key(back)
					if mode=="back":key(fwd,false)
				"fold":key(wing,false)
				"dive":key(KEY_F)
				"pulse":
					key(wing,false)
					key(wing)
		if pressed and not f:
			seen_brake=seen_brake or p.glide.braking
			armed=armed or p._wing_slide>0.
			closest=minf(closest,height)
		await process_frame
	var got:int=p.glide.last_landing.get("count",0)
	print("HANDS ",id," edge: ",edge_frame," contact: ",contact_frame," z: ",at," approach ",closest," speed ",velocity_at," armed ",armed," ",logbook)
	check(pressed and contact_frame>=edge_frame and got==start_count+1,id+" one contact")
	match mode:
		"slide":check(logbook.count("滑铲")==1 and p.state=="slide" and velocity_at>10.,id+" carried to slide")
		"early","release":check(not logbook.has("滑铲") and p.state!="slide",id+" not armed on contact")
		"back":check(seen_brake and moved_back and logbook.count("展翼减速")==1,id+" ordinary reverse after contact")
		"both":check(seen_brake and not moved_back and p.velocity.z< -8.5 and logbook.count("展翼减速")==1,id+" sprint out")
		"dive":check(logbook.has("俯冲翻滚") and logbook.has("落地翻滚"),id+" committed dive")
		"fold":check(logbook.count("开翼")==1 and not p.glide.active and not logbook.has("翼降接跳"),id+" no free leap")
		"pulse":check(logbook.count("翼降接跳")==1 and p.velocity.y> -1.6,id+" edge retained")
	check(not p.glide.active and not p.glide.braking and not p.glide.hovering and p._wing_slide==0.,id+" no stale input")
	clear_bindings()

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	for i in 2:
		bind_controls(i)
		for height in [.215,.300]:
			for mode in ["slide","fold","pulse","dive","both","back"]:await approach(mode,height)
		for height in [.722,.88]:await approach("early",height)
		for height in [.24,.28]:await approach("release",height)
	Keys.install(Keys.DEFAULTS)
	p.configure_glide(false)
	platform.queue_free()
	await ticks(6)
	print("V64_GLIDE_HANDS ",checks-errors,"/",checks)
	quit(1 if errors else 0)
