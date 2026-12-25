extends "res://tests/v64_harbor_case.gd"
## New F5 game. No script-side respawn, quest edit, position or velocity writes.
## Default follows the working quay, the optional "high" route ascends
## three staggered calibration stands. Add "back" to reverse the ramps.
## "slip" misses a stand, "salt" walks off the seawall, "free" uses both
## side doors and never talks to anyone. "lens" returns to North Parade.
## "lit" revisits after a real signal run with no district reloads.
## "main" checks that the lamp in the yard receives the tower's signal.
func _shoot(a:Vector3,b:Vector3)->Dictionary:
	var ray=PhysicsRayQueryParameters3D.create(a,b,1)
	return w.get_world_3d().direct_space_state.intersect_ray(ray)
func _check_yard():
	var head=_shoot(Vector3(-146.5,.7,-101.93),Vector3(-146.5,13.,-101.93))
	var top=_shoot(Vector3(-150.55,16.,-101.93),Vector3(-150.55,0.,-101.93))
	_test(not head.is_empty() and absf(head.position.y-8.3)<.01,"Optical aisle is open under upper walk")
	_test(not top.is_empty() and absf(top.position.y-11.32)<.01,"Optical control case has a copper lid")
	_test(_shoot(Vector3(-146.5,8.6,-87.),Vector3(-146.5,1.,-87.)).is_empty(),"No false bridge to the warehouse roof")
	_test(_shoot(Vector3(-146.5,11.,-118.7),Vector3(-146.5,-2.,-118.7)).is_empty(),"Open water beyond the north edge")
func _salt():
	if stopped:return
	await _f(42)
	var origin:Vector3=p.position
	var safe:Vector3=s._stable
	var state_before=s.marks[1].duplicate()
	var last:=origin
	var fell:=false
	var home:=false
	_aim(Vector3.FORWARD)
	await _f(2)
	_key(KEY_W,true)
	for i in 210:
		await physics_frame
		var pos:Vector3=p.position
		if pos.distance_to(last)>2.:
			home=fell and pos.distance_to(safe)<1.68
			break
		meters+=pos.distance_to(last)
		if not fell and pos.y<-.5:
			fell=pos.z< -118.1
			safe=s._stable
			_release()
		last=pos
	_release()
	await _f(37)
	var okay:bool=home and p.is_on_floor() and p.position.distance_to(origin)<3.1 and s.marks[1]==state_before
	_test(okay,"Actual drop off the seawall; return to this quay and keep the assignment "+str(p.position))
	stopped=not okay
func _run():
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://harbor-lens-%d.cfg"%Time.get_ticks_usec()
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
		quit(4)
		return
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	_check_yard()
	var response=w.find_child("Power0_LightReturns",true,false)
	_test(is_instance_valid(response) and not response.visible,"New journey: optical bench awaiting the signal")
	if not is_instance_valid(response):quit(2);return
	if "lit" in flags:
		await _walk([[-1.,11.],[-27.,11.],[-28.35,7.35],[-33.6,-.35],[-42.7,-9.45],[-52.,-11.],[-107.,-11.],[-132.,-14.],[-132.,-68.44],[-146.5,-68.44],[-146.5,-78.94]])
		await _walk([[-146.5,-101.93]])
		await _walk([[-146.5,-115.71]])
		await _walk([[-159.21,-115.61]])
		await _west()
		await _leg(Vector3(-146.52,8.64,-109.99))
		await _leg(Vector3(-146.54,8.64,-101.05))
		await _leg(Vector3(-146.3,8.64,-91.85))
		await _leg(Vector3(-146.39,10.,-77.22),[13.49],true)
		await _leg(Vector3(-146.5,8.64,-92.56),[11.13])
		await _leg(Vector3(-146.5,8.64,-111.6))
		await _leg(Vector3(-154.5,8.64,-111.6))
		await _down()
		await _walk([[-132.,-88.27],[-139.295,-88.27]])
		await _rooftop()
		if stopped:quit(1);return
		await _walk([[-132.,-93.],[-132.,-14.],[-107.,-11.],[-52.,-11.],[-42.7,-9.45],[-33.6,-.35],[-28.35,7.35],[-27.,11.],[-1.,11.]])
		if stopped:quit(1);return
		await _main_case()
		_test(s.marks[1][0]==15 and response.visible,"Tower response reaches the lens workshop")
		await _leg(Vector3(92.,0.,-93.),[57.63],false,true,9.63)
		await _walk([[62.,-92.26],[18.,-91.85],[-59.,-91.12],[-64.,-82.],[-75.,-82.]])
		await _leg(Vector3(-75.,10.8,-109.),[11.3,9.1,6.77],true)
		await _leg(Vector3(-132.3,0.,-109.),[52.6],false,true,8.7)
		await _walk([[-132.,-97.97],[-146.5,-97.97],[-146.5,-101.93]])
		_test(not stopped and s.marks[1][0]==15 and response.visible,"Return to lamp through side door")
		if stopped:quit(1);return
		await _walk([[-146.5,-98.31]])
	elif "main" in flags:
		await _main_case()
		_test(s.marks[1][0]==15 and response.visible,"Tower response reaches the lens workshop")
	elif "lens" in flags:
		await _walk([[-1.,11.],[-27.,11.],[-28.35,7.35],[-33.6,-.35],[-42.7,-9.45],[-52.,-11.],[-107.,-11.],[-132.,-14.],[-132.,-88.27],[-139.295,-88.27]])
		await _rooftop()
	elif "free" in flags:
		await _walk([[-1.,11.],[-27.,11.],[-28.35,7.35],[-33.6,-.35],[-42.7,-9.45],[-52.,-11.],[-107.,-11.],[-132.,-14.],[-132.,-97.97],[-146.5,-97.97],[-146.5,-105.13],[-132.,-105.11]])
		_test(not stopped and actions.is_empty(),"Both east doors cut through the glass workshop")
		await _walk([[-132.,-115.6],[-159.21,-115.65]])
		await _west()
		await _leg(Vector3(-146.56,8.64,-110.15))
		await _leg(Vector3(-146.46,8.64,-91.82))
		await _leg(Vector3(-146.39,10.,-77.22),[13.49],true)
		await _leg(Vector3(-146.5,8.64,-92.56),[11.13])
		await _leg(Vector3(-146.5,8.64,-111.6))
		await _leg(Vector3(-154.5,8.64,-111.6))
		await _down()
		_test(not stopped and s.marks[1]==[0,0,0],"No conversation required to enter and leave from either direction")
	elif "residents" in flags:await _residents()
	else:
		await _walk([[-1,11],[-27.,11],[-28.35,7.35],[-33.6,-.35],[-37.51,-4.91],[-39.24,-13.]])
		await _leg("optional_npc")
		if stopped:quit(1);return
		_aim(w.anchors.optional_npc-p.position)
		await _f(21)
		_test(s._near=="optional_npc","Find the lifesaver")
		await _tap(KEY_ENTER,24)
		await _tap(KEY_ENTER,24)
		_test(s.nav.current()=="optional_a","Accepted missing ring")
		await _walk([[-39.24,-13.],[-42.7,-9.45],[-52.,-11.],[-107.,-11.],[-132.,-14.],[-132.,-68.44],[-146.5,-68.44],[-146.5,-78.94],[-146.5,-88.31]])
		if "slip" in flags:
			await _walk([[-139.295,-88.27]])
			await _leg(Vector3(-139.295,1.43,-95.33))
			await _leg(Vector3(-141.35,0.,-98.23),[],false,false,-100.,[],true)
			_test(s.nav.current()=="optional_a" and p.position.y<.05,"Missed the east stool: solid floor, assignment remains")
			await _walk([[-146.5,-97.66]])
			await _low()
		elif "high" in flags:
			await _walk([[-139.295,-88.27]])
			await _high()
		else:await _low()
		if not stopped:
			await _leg(Vector3(-146.52,8.64,-109.99))
			await _leg(Vector3(-146.54,8.64,-101.05))
			await _leg(Vector3(-146.3,8.64,-91.85))
			await _leg("optional_a",[13.3],true)
			await _talk("optional_a")
			_test(not stopped and (int(s.marks[1][1])&1)!=0,"Lamp yard back to warehouse roof, actual collection")
		if "back" in flags and not stopped:
			await _leg(Vector3(-146.5,8.64,-92.56),[11.13])
			await _leg(Vector3(-146.5,8.64,-111.6))
			await _leg(Vector3(-154.5,8.64,-111.6))
			await _down()
	if "main" not in flags and "lit" not in flags:
		_test(not response.visible,"The yard does not confirm an unsent signal")
	print("RESULT ",checks-errors,"/",checks,"  %.1f m  "%meters,actions)
	quit(1 if errors or stopped else 0)

func _low():
	await _walk([[-146.5,-101.62],[-146.5,-115.71]])
	if "salt" in flags:await _salt()
	await _walk([[-159.21,-115.61]])
	await _west()
func _west():
	var jumped:=int(actions.get("起跳",0))
	await _leg(Vector3(-159.21,4.31,-92.56),[],false,false,-100.,[],true)
	await _leg(Vector3(-154.5,4.31,-92.56),[],false,false,-100.,[],true)
	await _leg(Vector3(-154.5,8.64,-111.6),[],false,false,-100.,[],true)
	_test(not stopped and int(actions.get("起跳",0))==jumped and p.position.y>8.62,"No-jump observation ramp")
func _high():
	await _leg(Vector3(-139.295,1.43,-95.33))
	await _leg(Vector3(-140.88,3.87,-101.74),[6.17],true)
	await _leg(Vector3(-138.1,6.49,-109.38),[6.5],true)
	await _leg(Vector3(-145.31,8.64,-110.7),[6.57],true)
	_test(not stopped and int(actions.get("起跳",0))>=3 and int(actions.get("攀上屋顶",0))>=3,"Cart, calibration stand and finial to north gallery")

func _down():
	await _leg(Vector3(-154.5,4.31,-92.56),[],false,false,-100.,[],true)
	await _leg(Vector3(-159.21,4.31,-92.56),[],false,false,-100.,[],true)
	await _leg(Vector3(-159.21,0.,-113.97),[],false,false,-100.,[],true)
	await _walk([[-146.5,-114.67],[-146.5,-78.12],[-146.5,-68.48],[-132.,-68.48]])

func _rooftop():
	await _high()
	await _leg(Vector3(-146.5,8.64,-110.16))
	await _leg(Vector3(-146.5,8.64,-101.931))
	await _leg(Vector3(-150.555,11.32,-101.93),[4.03],true,false,-100.,[],true)
	await _leg(Vector3(-108.,6.1,-93.),[42.19],true,true,5.88)
	_test(not stopped and int(actions.get("开翼",0))>0 and float(p.glide.last_landing.get("metres",0.))>30.,"High optic to the north parade via open air")
