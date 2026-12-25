extends "res://tests/v64_harbor_case.gd"
## New game, F5, ordinary player actions on a single continuous save.
## -- slow   Unchanged road to the suspension bridge, no input tricks.
## -- air    Two roof jumps, glide to second drum, fold and catch.
## -- air catch  Fly without folding, hang, release and jump again.
## -- air early  Fold too early, use the lower apron to rejoin the first drum.
## -- slip   Intentionally miss the second step. Recover on foot.
## -- side   Enter under the sign from the east and return along the west.
## -- flow   W and Shift held for all four jumps, including two mid-course turns.
func _sample(x:float,z:float)->float:
	var ray=PhysicsRayQueryParameters3D.create(Vector3(x,13.,z),Vector3(x,-.7,z),1)
	var datum=w.get_world_3d().direct_space_state.intersect_ray(ray)
	return datum.position.y if not datum.is_empty() else -99.
func _check():
	_test(is_instance_valid(w.find_child("WindingQuay",true,false)),"Working quay loaded")
	for site in [[108.21,130.18,2.44],[104.715,137.,4.94],[101.075,143.81,7.52],[105.82,133.74,0.],[101.,147.,0.],[103.89,153.,9.2]]:
		_test(absf(_sample(site[0],site[1])-site[2])<.022,"Real surface "+str(site))
	_test(_sample(96.51,138.)< -98. and _sample(112.62,137.)< -98.,"Both outside edges stay open water")
func _unbroken():
	if stopped:return
	var pads:=[Vector3(108.21,2.44,130.18),Vector3(104.415,4.94,137.61),Vector3(100.87,7.52,143.81),Vector3(104.78,9.2,153.)]
	var onsets:=[124.01,130.94,137.64,144.98]
	var stage:=0
	var jumping:=-20
	var seen:=false
	var previous:Vector3=p.position
	var previous_state:=""
	var west:=INF
	var east:=-INF
	_aim(Vector3.BACK)
	await _f(3)
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	for i in 520:
		await physics_frame
		var v:Vector3=p.position
		var dist:=previous.distance_to(v)
		if dist>1.7 or v.y< -.1:break
		if v.z>=147.799 and v.z<=148.93:
			west=minf(west,v.x)
			east=maxf(east,v.x)
		meters+=dist
		previous=v
		if "trace" in flags and (previous_state!=p.state or i%32==0):print("FLOW ",i," ",p.state," ",v," to ",stage)
		previous_state=p.state
		var ref:Vector3=pads[stage]
		if seen and absf(ref.y-v.y)<.18 and p.is_on_floor() and p.state not in ["hang","climb"]:
			print("DRUM ",i," ",stage," ",str(v))
			stage+=1
			seen=false
			if stage==4:break
			ref=pads[stage]
			_aim((ref-v)*Vector3(1,0,1))
		if not seen and v.z>onsets[stage]:
			jumping=i
			seen=true
		_key(KEY_E,seen)
		_key(KEY_SPACE,i-jumping<2 or (p.state=="hang" and i%11<2))
		if v.z>155.5:break
	_release()
	await _f(22)
	_test(stage==4 and p.is_on_floor() and absf(p.position.y-9.2)<.1,"W continuously held through four changes of level: "+str(p.position))
	if stage!=4:stopped=true;return
	_test(west<=east and west>=102.192 and east<=105.596,"Cross between cables, through the visible landing strip")
	await _leg(Vector3(104.78,9.2,153.))
func _flight_error(too_early:bool):
	if stopped:return
	var goal:=Vector3(104.715,4.94,137.)
	var at:Vector3=p.position
	var d:=(goal-at)*Vector3(1,0,1)
	d=d.normalized()
	_aim(d)
	await _f(2)
	var launched:=false
	var caught:=0
	var flew:=false
	var dropped:=false
	var climbed:=false
	var last:=at
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	for i in 340:
		await physics_frame
		var current:Vector3=p.position
		var moved:=current.distance_to(last)
		if moved>1.7:break
		meters+=moved
		last=current
		var advance:float=(current-at).dot(d)
		if not launched and advance>.14:
			_key(KEY_SPACE,true)
			_key(KEY_E,true)
			launched=true
		if p.glide.active:flew=true
		if too_early and advance>23.97:_key(KEY_SPACE,false)
		if p.state=="hang":
			caught+=1
			if caught==15:_key(KEY_SPACE,false)
			if caught==27:_key(KEY_SPACE,true)
		if flew and p.is_on_floor() and advance>20.:
			if current.y<.12:dropped=true;break
			if absf(current.y-4.94)<.1:climbed=true;break
	_release()
	await _f(23)
	print("CRADLE early=",too_early," hang_frames=",caught," climbed=",climbed," lower=",dropped," at=",p.position)
	if too_early:
		_test(flew and dropped and not climbed and not stopped and caught==0 and s.marks[1]==[0,0,0],"Fold too soon: low pier, no auto-catch")
		if not dropped:stopped=true;return
		await _walk([[102.4,133.78],[102.4,126.09],[108.21,125.79]])
		await _leg(Vector3(108.21,2.44,130.18),[4.03],true)
		await _leg(Vector3(104.715,4.94,137.),[6.32],true)
	else:
		_test(flew and not dropped and climbed and not stopped and caught>=26,"Release and press again to climb from deliberate hang")
		if not climbed:stopped=true;return
		await _leg(Vector3(104.715,4.94,137.),[],false,false,-100.,[],true)
func _run():
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-twine-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	await _tap(KEY_F5)
	s=game.story
	_test(s.flow=="shelf","F5 opened the district list")
	s.travel(1)
	await _f(68)
	p=game.player
	w=s.stage
	if not is_instance_valid(w) or s.flow!="play":
		print("LOADING FAILED")
		await _finish(4)
		return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	_check()
	await _walk([[.43,11.78],[14.91,11.94],[36.,14.],[45.78,16.32],[74.,16.38],[76.3,-6.3],[94.5,-2.21],[95.55,-.7],[112.35,43.75],[111.02,48.1]])
	if stopped:
		await _finish(1)
		return
	var prior:=meters
	var start:=Engine.get_physics_frames()
	if "air" not in flags:
		await _walk([[111.02,90.81]])
	if "side" in flags:
		await _walk([[114.,96.],[113.94,110.14],[115.4,111.53],[119.94,112.34],[119.,122.12],[110.85,124.07],[110.91,133.74],[108.11,141.12],[108.18,147.12],[98.12,147.17],[98.1,123.54],[108.31,123.24]])
		_test(not stopped and actions.is_empty() and s.marks[1]==[0,0,0],"Both pier entrances open. No climb, mission or fall")
		await _finish()
		return
	if "slow" in flags:
		await _walk([[114.,96.],[113.94,110.14],[115.4,111.53],[126.7,119.],[130.,122.]])
		await _leg(Vector3(130.,9.2,153.))
	elif "flow" in flags:
		await _walk([[108.21,110.41],[108.21,118.3]])
		await _unbroken()
	else:
		if "air" in flags:
			await _walk([[104.19,55.4]])
			await _leg(Vector3(104.19,8.816,80.61))
			await _leg(Vector3(104.19,9.627,94.66),[7.44],true)
			await _leg(Vector3(104.19,8.203,104.75),[9.23])
			if "catch" in flags or "early" in flags:
				await _flight_error("early" in flags)
			else:
				await _leg(Vector3(104.715,4.94,137.),[31.31],true,true,5.57)
		else:
			await _walk([[108.21,110.41],[108.21,121.9]])
			await _leg(Vector3(108.21,2.44,130.18),[6.08],true)
			if "slip" in flags and not stopped:
				var ticks:=Engine.get_physics_frames()
				await _leg(Vector3(105.82,0.,133.74),[],false,false,-100.,[],true)
				_test(not stopped and p.position.y<.13 and s.marks[1]==[0,0,0],"Gap caught by lower boardwalk")
				await _walk([[103.22,133.57],[103.22,126.29],[108.21,125.8]])
				await _leg(Vector3(108.21,2.44,130.18),[4.03],true)
				print("LOWER ",(Engine.get_physics_frames()-ticks)/60.)
			await _leg(Vector3(104.715,4.94,137.),[6.32],true)
		await _leg(Vector3(101.075,7.52,143.81),[6.43],true)
		await _leg(Vector3(104.78,9.2,153.),[8.13],true)
	await _leg(Vector3(84.,9.2,153.))
	print("COMPARE ",meters-prior," time ",(Engine.get_physics_frames()-start)/60.," ",actions)
	if "slow" in flags:
		_test(actions.is_empty(),"Can still use the old ramp without jumping")
	elif "air" in flags:
		_test(int(actions.get("开翼",0))==1 and int(actions.get("抓住屋檐",0))>=1,"Floor recovery or direct approach uses the drives")
	else:
		_test(int(actions.get("起跳",0))>=4 and int(actions.get("攀上屋顶",0))>=3,"Three offset drives and across the gap")
	_test(not stopped and w.get_node("Sounding").phase==0 and s.marks[1]==[0,0,0],"Red ring stays dormant, no story progress")
	await _leg("echo_1",[57.9,20.4,8.54],true)
	await _talk("echo_1")
	await _leg(Vector3(0.,2.85,115.),[35.84],false,true,15.79)
	await _f(22)
	_test(w.get_node("Sounding").phase==4,"Real red ring trial activated")
	await _finish()

# This fixture owns the game scene. Do not bypass its teardown with a raw
# SceneTree.quit while footsteps, landing and district ambience are playing.
# Native tests run many simulation seconds per real second; a fixed number
# of frames alone does not give the asynchronous mixer time to release them.
func _finish(code:int=0) -> void:
	if code!=0 or stopped:
		_test(false,"Route aborted before completion (%d)" % code)
	_release()
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
		await process_frame
	_test(not is_instance_valid(game) and not is_instance_valid(p) and not is_instance_valid(w),"Fixture released game, player and harbor")
	if mouse:
		var until:=Time.get_ticks_msec()+190
		while Time.get_ticks_msec()<until:
			OS.delay_msec(5)
			await process_frame
	print("RESULT ",checks-errors,"/",checks,"  %.1f m  "%meters,actions)
	quit(code if code!=0 else (1 if errors or stopped else 0))
