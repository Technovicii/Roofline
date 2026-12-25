extends "res://tests/v64_harbor_winch.gd"
## F5 → Harbor. Default: miss the final lighthouse jump. No grab or glide on this fall.
## Use -- reload starboard to test the saved caisson and right edge of its exit.
## -- sprint port approaches the other side at speed. Exit itself is always on foot.
## -- catch exercises the old upper lip instead. -- clean goes to the beacon
## and back; -- tower runs the same course and misses only the last jump.
## -- east can accompany either path: pass the outer resident first.
## -- stroll keeps Shift up and feet on the ground all the way to the high pier.
func _drop(release:int) -> void:
	var before:Vector3=p.position
	_aim(Vector3.RIGHT)
	await _f(3)
	_key(KEY_W,true)
	_key(KEY_SHIFT,"sprint" in flags)
	var lowest:=INF
	var last:Vector3=p.position
	var ground:=false
	var off:=false
	var revived:=false
	var count:=0
	for i in 260:
		await physics_frame
		var here:Vector3=p.position
		if here.distance_to(last)>1.66:revived=true;break
		meters+=here.distance_to(last)
		lowest=minf(lowest,here.y)
		if not p.is_on_floor() and here.y<before.y-.03:off=true
		if off:
			count+=1
			_key(KEY_W,count<release)
			_key(KEY_E,"catch" in flags)
			if "catch" in flags and p.state=="hang":
				# Entry frame starts interpolating; wait for the hands to settle.
				_release()
				await _f(9)
				var contact:Vector3=p.position
				_test(p.state=="hang" and absf(contact.y-6.9)<.04 and absf(contact.x-155.615)<.04,"Original grip on upper ramp "+str(contact))
				await _tap(KEY_SPACE,54)
				_test(p.is_on_floor() and absf(p.position.y-8.38)<.1,"Climbed using original lip")
				return
			if p.is_on_floor():
				ground=true
				break
		last=here
	_release()
	print("DROP ",before," low ",lowest," ground ",ground," rescue ",revived," place ",str(p.position)," recovery ",s._stable)
	await _f(63)
	print("STILL ",str(p.position)," stable ",s._stable," can ",s._safe_footprint(p.position))
	_test("catch" not in flags and ground and not revived and absf(p.position.y+.869)<.086,"Actual missed jump landed on caisson, no recovery warp")
	if not ground or revived or absf(p.position.y+.869)>.09:
		stopped=true;return
	await _leg(Vector3(160.,-.869,-148.),[],false,false,-100.,[],true)
	await _f(96)
	print("TRAP ",p.position," stable ",s._stable," can ",s._safe_footprint(p.position))
	var place:Vector3=p.position
	_test(s._stable.distance_to(place)<.16 and s._safe_footprint(place),"Real safe point recorded on caisson")
	await _tap(KEY_R,52)
	_test(p.position.distance_to(place)<.14 and p.is_on_floor(),"R stays here: walk off instead")
	print("RESET ",p.position," stable ",s._stable)
	if "reload" in flags:
		var src:Vector3=p.position
		var original:String=game._save_file
		var record:String=s.path
		game._show_menu()
		await _f(9)
		game.queue_free()
		await process_frame
		await process_frame
		var c:=ConfigFile.new()
		var wrote:=c.load(record)==OK
		var last_at:Vector3=c.get_value("district_1","foothold",Vector3.INF)
		_test(wrote and last_at.distance_to(src)<.15,"Saved caisson position "+str(last_at))
		game=load("res://main.tscn").instantiate()
		game._save_file=original
		root.add_child(game)
		await _f(20)
		await _tap(KEY_F5)
		s=game.story
		await _tap(KEY_ENTER,5)
		for k in 260:
			if s.flow=="play":break
			await physics_frame
		await _f(52)
		w=s.stage
		p=game.player
		_test(s.flow=="play" and is_instance_valid(w) and is_instance_valid(p) and w.location==1 and p.position.distance_to(src)<.18,"Caisson saved position loaded via F5 + Enter, without moving player")
		if s.flow!="play" or not is_instance_valid(w) or not is_instance_valid(p) or p.position.distance_to(src)>.26:
			stopped=true;return
		p.set_comfort({"toggle_sprint":false})
		p.action_performed.connect(_act)
	await _escape()

func _point(x:float,h:float,z:float):
	await _leg(Vector3(x,h,z),[],false,false,-100.,[],true)

func _escape():
	_test(is_instance_valid(w.find_child("PileFoot",true,false)),"Working rescue boards present")
	var base=actions.duplicate()
	var side:=.467 if "port" in flags else (-.436 if "starboard" in flags else 0.)
	var x:=160.+side
	var z:=-135.15+side
	var last:=164.86+side
	await _point(x,-.869,-139.8)
	await _point(x,-.869,z)
	await _point(last,-.869,z)
	await _point(last,0.,-119.4)
	_test(not stopped and p.position.y>-.1 and actions==base and s.marks[1]==[0,0,0] and w.get_node("Sounding").phase==0,"Return to bank at walking speed")
	await _point(last,-.869,z)
	await _point(x,-.869,z)
	await _point(x,-.869,-148.)
	_test(not stopped and absf(p.position.y+.869)<.096 and actions==base,"Return to pile at walking speed")

func _approach(points:Array):
	for xy in points:
		await _leg(Vector3(xy[0],0.,xy[1]),[],false,false,-100.,[],"stroll" in flags)

func _east():
	await _approach([[.43,11.78],[14.91,11.94],[36.,14.],[45.78,16.32],[74.,16.38],[76.3,-6.3],[94.5,-2.21],[95.55,-.7]])
	if "east" in flags:
		await _approach([[104.,-45.],[158.,-45.],[158.,-23.]])
		await _leg("visitor_2",[],false,false,-100.,[],"stroll" in flags)
		await _approach([[158.,-23.],[168.55,-45.],[168.55,-119.61],[160.,-119.6]])
	else:
		await _approach([[104.,-45.],[104.,-93.],[126.,-103.95],[140.,-114.45],[145.6,-117.95],[148.05,-119.7],[160.,-120.]])
	await _leg(Vector3(160.,8.38,-148.),[],false,false,-100.,[],"stroll" in flags)
	_test(not stopped and actions.is_empty() and s.marks[1]==[0,0,0] and w.get_node("Sounding").phase==0,"Street and first ramp without jumping or starting a challenge")

func _run():
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-drift-%d.cfg"%Time.get_ticks_usec()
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
		await _finish(4);return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	await _east()
	if stopped:await _finish(1);return
	await _f(53)
	print("ON DECK ",p.position," stable ",s._stable)
	if "clean" in flags or "tower" in flags:
		await _leg("harbor_vista_2",[19.02,8.01],true)
		await _f(57)
		await _watch("harbor_vista_2")
		await _leg(Vector3(129.16,13.55,-148.),[6.12],true)
		await _leg(Vector3(121.,14.20,-148.),[7.08],true)
		await _leg("task_b")
		await _leg(Vector3(120.6,14.2,-148.))
		await _leg(Vector3(129.16,13.55,-148.),[4.89],true,false,-100.,[],true)
		await _leg("harbor_vista_2",[6.91],true,false,-100.,[],true)
		await _leg(Vector3(148.18,9.89,-148.),[9.59])
		if "tower" in flags and not stopped:
			await _leg(Vector3(148.76,9.89,-146.79),[],false,false,-100.,[],true)
			await _drop(59 if "sprint" in flags else 66)
		else:
			await _leg(Vector3(160.,8.38,-148.),[9.17])
			await _leg(Vector3(160.,0.,-120.))
	else:
		await _leg("harbor_vista_2",[19.02,8.01],true)
		await _leg(Vector3(148.18,9.89,-148.),[9.59])
		if "catch" not in flags:
			await _leg(Vector3(148.76,9.89,-146.79),[],false,false,-100.,[],true)
		if not stopped:await _drop(60 if "sprint" in flags else 66)
	await _finish()
