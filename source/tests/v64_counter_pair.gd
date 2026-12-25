extends "res://tests/v64_delivery_resume.gd"
## Props only. Arrival fixtures place the runner within reach; all pickups,
## deliveries, fall resets and saves use the real F5/Enter/R game handlers.
## v64_ward_case and district route suites separately cover traversal.
## To test an earlier V6.4 profile, set YH_COUNTER_PROBE to a fresh integer:
## run -- old-transit or -- old-signed there, then -- transit or -- signed here.
var area:int
var leg:int
var start_id:String
var end_id:String
var parcel_id:int
var shape_count:int

func _choose_area(index:int)->void:
	area=index
	leg=2 if index==0 else 1
	start_id="optional2_a" if leg==2 else "optional_a"
	end_id="optional2_b" if leg==2 else "optional_b"

func _check_pair(state:int,step:String)->void:
	var w=s.stage
	var pair=w.counter
	var tag:="%d/%d %s: "%[area,state,step]
	_check(pair.job==leg and is_instance_valid(pair.tray),tag+"one docked package in district")
	if not is_instance_valid(pair.tray):return
	var origin:Vector3=w.anchors[start_id]+w.get_meta("v64_device_offsets")[start_id]
	var goal:Vector3=w.anchors[end_id]+w.get_meta("v64_device_offsets")[end_id]
	_check(pair.cargo.get_instance_id()==parcel_id,tag+"same object, not a second parcel")
	_check(w._static.get_child_count()==shape_count,tag+"stage collider count unchanged")
	_check(pair.cargo.name.ends_with(["Parasol","Rescue","Pharmacy"][area]) and pair.dock.name.ends_with("Dock"),tag+"actual Blender cargo and receiving dock")
	_check(pair.tray.global_position.is_equal_approx(origin) and pair.dock.global_position.is_equal_approx(goal),tag+"feet of both stations never moved")
	var moved:=state==2 and area!=0
	if area==0:
		var canopy=w.find_child("Lit_2_RedParasol",true,false)
		_check(is_instance_valid(canopy) and canopy.visible==bool(s.marks[area][leg]&4),tag+"open canopy follows story alone")
	_check(pair.cargo.global_position.is_equal_approx(goal if moved else origin),tag+"only the parcel moved")
	_check(pair.cargo.visible==(state==0 or moved) and pair.dock.visible==(not moved) and pair.tray.visible==(state!=0),tag+"one parcel or two empty stands")
	_check(w.find_children("DispatchTray","Node3D",true,false).size()==1,tag+"no duplicate plate")
	for prop in [pair.tray,pair.dock,pair.cargo]:
		_check(prop.find_children("*","CollisionShape3D",true,false).is_empty() and prop.find_children("*","MeshInstance3D",true,false).size()>0,tag+"mesh and no physics "+str(prop.name))
	_check((s._payload_kind==leg)==(state==1),tag+"pack matches transfer")
	_check(w.equipment[start_id].global_position.is_equal_approx(origin+Vector3(0,.087,.203)) and w.equipment[end_id].global_position.is_equal_approx(goal+Vector3(0,.087,.203)),tag+"pilot lamps remain over both plates")

func _take()->void:
	await _use(start_id)
	_check(s.flow=="dialog" and s.marks[area][leg]==9,"first transaction accepted")
	await _tap(KEY_ESCAPE)

func _sign()->void:
	await _use(end_id)
	_check(s.flow=="dialog" and s.marks[area][leg]==15,"receipt signed")
	await _tap(KEY_ESCAPE)

func _remember()->void:
	var pair=s.stage.counter
	parcel_id=pair.cargo.get_instance_id() if is_instance_valid(pair.cargo) else 0
	shape_count=s.stage._static.get_child_count()

func _missing()->void:
	var w=s.stage
	var a=w.find_child("Post_"+start_id+"_*",true,false)
	var b=w.find_child("Post_"+end_id+"_*",true,false)
	var saved:Array=[a.transform,b.transform]
	_check(not is_instance_valid(w.counter.tray),"no extra geometry when unbound")
	await _take()
	_check(a.visible and b.visible and [a.transform,b.transform]==saved,"optional tray missing: pickup leaves original models intact")
	await _sign()
	_check(a.visible and b.visible and [a.transform,b.transform]==saved,"optional tray missing: receipt leaves original models intact")

func _cycle()->void:
	_check_pair(0,"new file")
	await _use(end_id)
	_check(s.flow=="dialog" and s.marks[area][leg]==0,"blocked delivery cannot move parcel")
	await _tap(KEY_ESCAPE)
	_check_pair(0,"no pickup yet")
	await _take()
	_check_pair(1,"carried")
	await _tap(KEY_R)
	_check_pair(1,"reset")
	await _sign()
	_check_pair(2,"signed")
	var sealed=s.marks[area].duplicate()
	s._start_replay(leg)
	_check_pair(0,"rehearse")
	s._finish_replay()
	_check_pair(2,"cancel before pickup")
	s._start_replay(leg)
	await _use(start_id)
	_check_pair(1,"trial carried")
	await _tap(KEY_R)
	_check_pair(1,"reset with practice item")
	s._finish_replay()
	_check_pair(2,"cancel in transit")
	s._start_replay(leg)
	await _use(start_id)
	await _use(end_id)
	_check(s.flow=="dialog" and s._replay_job==-1 and s.marks[area]==sealed,"rehearsal cannot alter receipt")
	_check_pair(2,"practice complete")
	await _tap(KEY_ESCAPE)
	s._start_replay(leg)
	await _use(start_id)
	_check_pair(1,"active at exit")
	g._show_menu()
	await _step(5)
	s._sync_payload()
	_check(not is_instance_valid(s.stage),"invalidated stage never accessed on exit")
	await _menu(area)
	_remember()
	_check_pair(2,"restart from rehearsal")
	if area==2:return
	var other:=1 if area==0 else 2
	var other_start:="optional_a" if area==0 else "optional2_a"
	var other_end:="optional_b" if area==0 else "optional2_b"
	await _use(other_start)
	await _tap(KEY_ESCAPE)
	_check_pair(2,"other task may be carried")
	await _use(other_end)
	await _tap(KEY_ESCAPE)
	s._start_replay(other)
	await _use(other_start)
	_check_pair(2,"other rehearsal leaves signed parcel alone")
	s._finish_replay()
	_check_pair(2,"cancel other rehearsal")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var mode:=args[0] if args.size() else "full"
	var token:=OS.get_environment("YH_COUNTER_PROBE")
	if mode not in ["full","missing"] and (not token.is_valid_int() or mode not in ["old-transit","old-signed","transit","signed"]):
		print("Unknown mode or missing numeric YH_COUNTER_PROBE")
		quit(2)
		return
	g=load("res://main.tscn").instantiate()
	g._save_file="user://v64-counter-%s.cfg"%(token if mode not in ["full","missing"] else "tmp-"+str(Time.get_ticks_usec()))
	root.add_child(g)
	await _step(12)
	s=g.story
	for d in [2,1,0]:
		if args.size()>1 and d!=int(args[1]):continue
		_choose_area(d)
		await _menu(d)
		if not mode.begins_with("old-"): _remember()
		match mode:
			"missing":await _missing()
			"full":await _cycle()
			"old-transit","old-signed":
				await _take()
				if mode=="old-signed":await _sign()
			"transit":
				_check_pair(1,"old mid-journey file")
				await _sign()
				_check_pair(2,"delivered after restart")
			"signed":
				_check_pair(2,"old signed file")
				_check(s.marks[d][leg]==15,"real signed state retained")
	g._show_menu()
	await _step(4)
	g.queue_free()
	await _step(6)
	print("V64_COUNTER ",mode," ",checks-failed,"/",checks)
	quit(1 if failed else 0)
