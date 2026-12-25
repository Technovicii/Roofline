extends SceneTree
## V6.2 independent setpiece inputs. One chapter-unlocked book per test;
## no pose/physics overrides. The avatar is driven exclusively by normal keys.
## godot --headless --fixed-fps 60 --script res://tests/v62_currents.gd
##   -- --chapter=2|3|5 [--fast|--walk] [--mask=0..7] [--trace]
## 2: --retry = pause + restart after the first gate. 3: --fall = deliberately
## miss the second thermal; --reload-late = save/resume in part 2. 5: --halt
## = pause, then stop on the platform to verify the alternative reply.
## 2/3/5: --reload = return to menu, load last save. --first = head camera.
## Native only: --shots=/absolute-dir [--frames=d00350,d01470,train,departure]
var record: String
var g
var d
var p
var fx
var held:={}
var plan:=[]
var trace:=false
var fast:=false
var retry:=false
var speedrun:=true
var chapter:=2
var shots:=""
var photos:={}
var frames:=PackedStringArray()
var motion:={}
var high:=0.
var speed:=0.
var cursor:=0
var duck_end:=-1.
var fly_end:=-1.
var grip_end:=-1.
var check_count:=0
var errors:=0
var bells:=0
var vents:=0
var lamps:=0
var did_retry:=false
var p_after_tape:=0.
var lead:=0.
var first:=false
var preserve:=false
var halt:=false
var halted:=false
var old_lifts:=0
var choose:=-1
var requested:=0
var fault_test:=false
var missed:=false
var caught_falls:=0
var late_save:=false
var recovered_after_load:=false
func _initialize() -> void:
	_begin.call_deferred()
func _check(ok:bool,msg:String) -> void:
	check_count+=1
	if not ok:errors+=1
	print("OK " if ok else "FAIL ",msg)
func _hold(k: Key,b := true) -> void:
	if held.get(k,false)==b:return
	held[k]=b
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=b
	ev.shift_pressed=k==KEY_SHIFT and b
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func _tap(k: Key) -> void:
	_hold(k)
	_hold(k,false)
func _release() -> void:
	for k in held.keys():
		if held[k]:_hold(k,false)
	fly_end=-1.;grip_end=-1.;duck_end=-1.
func _ticks(n:=3) -> void:
	for i in n: await physics_frame
func _say(line:String) -> void:
	print(line," CH",chapter,".",d.part," ",d.flow," done=",d.done," post=",d.post," mode=",p.state," at=",p.position," v=",p.velocity," total=",d.faults)
func _open() -> void:
	_tap(KEY_F5)
	await _ticks(4)
	_check(d.active and d.flow=="shelf" and d.chosen==chapter,"F5 opens the indexed book")
	if errors>0:return
	_tap(KEY_ENTER)
	await _ticks(4)
	fx=d.setpieces
	_check(d.chapter==chapter and d.flow in ["play","talk"],"playable scene loaded")
	if chapter in [2,3] and d.part==0:_check(fx._vents.size()==3 and fx._beacons.size()==3,"three linked physical devices")
	if chapter==5:
		_check(fx._lamps.size()==7 and absf(d.stage.train_origin.z+160.)<.2,"seven relays, measured train origin")
		_check(d.stage.train.name=="LastLocal" and not d.stage.train.visible and d.stage.train.find_child("LastGlass",true,false)!=null,"the hollow train is hidden before the memory")
func _flight_bit(at: float) -> int:
	if at<(120. if chapter==2 else 80.):return 1
	if at<160.:return 2
	return 4
func _plan() -> void:
	var z: float=-p.position.z
	plan=fx.route_path(fast)
	if choose>=0 and chapter in [2,3] and d.part==0:
		var stitched:=[]
		for mark in fx.route_path(true):
			if choose&_flight_bit(mark[0]):stitched.append(mark)
		for mark in fx.route_path(false):
			if not (choose&_flight_bit(mark[0])):stitched.append(mark)
		stitched.sort_custom(func(left,right):return left[0]<right[0])
		plan=stitched
	cursor=0
	while cursor<plan.size() and plan[cursor][0]<z-.1:cursor+=1
	print("ROUTE chapter=",d.chapter," part=",d.part," fast=",fast," initial=",z," marks=",plan.size()," at=",cursor)
func _aim(z: float) -> float:
	var i:=0
	while i+1<plan.size() and float(plan[i+1][0])<=z:i+=1
	if i+1>=plan.size():return float(plan[-1][1])
	var a:Array=plan[i];var b:Array=plan[i+1]
	return lerpf(a[1],b[1],clampf((z-a[0])/maxf(.001,b[0]-a[0]),0.,1.))
func _drive(z: float) -> void:
	_hold(KEY_W)
	var run:bool=speedrun and not (chapter==5 and d.done==3)
	_hold(KEY_SHIFT,p.sprint_enabled()!=run and not held.get(KEY_SHIFT,false))
	var dx: float=_aim(z+maxf(0.,-p.velocity.z)*.082)-p.position.x-p.velocity.x*.085
	_hold(KEY_A,dx<-.19)
	_hold(KEY_D,dx>.19)
	if z>fly_end:_hold(KEY_SPACE,false)
	if z>duck_end:_hold(KEY_C,false)
	if z>grip_end:_hold(KEY_E,false)
	while cursor<plan.size():
		var m: Array=plan[cursor]
		var action:=str(m[3])
		var mark_at:float=m[0]+(lead if action in ["jump","glide"] else 0.)
		if z<mark_at-.02:break
		cursor+=1
		if trace and not action.is_empty():_say("KEY "+action)
		match action:
			"jump":
				_hold(KEY_C,false)
				_hold(KEY_SPACE,false)
				_tap(KEY_SPACE)
			"glide":
				if fault_test and mark_at>120. and not missed:
					missed=true
					continue
				_hold(KEY_C,false)
				_hold(KEY_SPACE)
				fly_end=256.
			"release":
				fly_end=-1.
				_hold(KEY_SPACE,false)
			"slide":
				_hold(KEY_SPACE,false)
				_hold(KEY_C)
				duck_end=mark_at+4.25
			"vault","climb","grab":
				_hold(KEY_E)
				grip_end=mark_at+2.92
			"","run": pass
			_:_check(false,"unknown key "+action)
	if p.state=="hang" and p._hang_time>.105:
		_hold(KEY_E,false)
		_hold(KEY_SPACE)
		fly_end=z+.1
	if p.state in ["climb","vault"]:_hold(KEY_E,false)
func _event(a:String) -> void:
	motion[a]=motion.get(a,0)+1
	if trace:_say("ACTION "+a)
func _capture(key: String) -> void:
	if shots.is_empty() or photos.has(key) or DisplayServer.get_name()=="headless":return
	if not frames.is_empty() and key not in frames:return
	photos[key]=true
	var label:="ch%d_%s_%s"%[chapter,"high" if fast else "low",key]
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	print("NATIVE ",label," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prims=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var img:=root.get_texture().get_image()
	var ok:=img!=null and not img.is_empty() and img.save_jpg(shots.path_join(label+".jpg"),.96)==OK
	_check(ok,"native screenshot "+label)
func _photograph(z:float) -> void:
	if shots.is_empty():return
	var target: Array
	match chapter:
		2:target=[80.,85.,88.6,94.,97.8,102.,125.,132.,141.,173.,182.1,206.]
		3:target=[0.,11.1,31.,43.3,47.41,49.3,53.,56.,59.2,64.,82.,101.3,128.,137.,141.,156.,181.,212.,219.,237.]
		5:target=[.1,11.,24.,35.,41.,56.,79.,89.,99.,111.,116.,119.,122.6,127.,134.,140.,147.,152.,154.]
	if d.part==0:
		for at in target:
			if absf(z-at)<.17:
				_capture("d%05d"%roundi(at*10.))
func _modal() -> void:
	_release()
	if d.flow!="talk": _check(false,"unexpected screen "+d.flow);return
	if trace:print("LINES ",d.awaiting," ",d.after," ",d.lines)
	if chapter==5 and d.awaiting==2 and d.after=="beat":
		_check(d.done==3 and -p.position.z>=154. and p_after_tape<124. and p_after_tape>110.,"returned to real control after tape, not a second automatic cut")
		_check(d.stage.train.visible and d.stage.cast[2].visible,"approach shot: arriving train and Lin Ran")
		_check(fx.lingered==halt and str(d.lines[1]).contains("多看" if halt else "书包"),"last scene responds to the way the platform was crossed")
		await _ticks(178)
		_capture("train")
	if chapter==3 and d.part==1 and d.awaiting==2 and d.after=="beat":
		var phrase:=str(d.lines[0])
		_check(phrase.contains(["录音机","折纸","两声","地图"][requested]),"night talk reflects this flight's actual recording")
		if not fx._silent and requested==2:
			var pair:=fx._sounds.get("pair") as AudioStreamPlaylist
			var order:=[]
			for i in 3:
				if fx.voices&(1<<i):order.append(fx._sounds["salt_crack_"+str(i)])
			_check(pair!=null and pair.get_list_stream(0)==order[0] and pair.get_list_stream(1)==order[1],"replay contains just the two chosen samples, in order")
		_capture("reply")
	if chapter==2 and d.awaiting==2 and d.after=="beat":
		_check(str(d.lines[1]).contains(["林渡","一声","两声","三面"][requested]),"race response follows the run")
	for k in 16:
		if d.flow!="talk": break
		if chapter==5 and d.awaiting==1 and d.line_no==1 and d.after=="beat":_capture("tape")
		if chapter==5 and d.awaiting==2 and d.line_no==d.lines.size()-1 and d.after=="beat":
			await _ticks(235)
			_check(not d.stage.cast[2].visible and d.stage.train.position.z< -220.,"departure leaves an empty platform")
			_capture("departure")
		_tap(KEY_ENTER)
		await _ticks()
	if d.flow=="play" and chapter==5 and d.done==3:
		p_after_tape=-p.position.z
		_check(p.camera.current and not paused and d.stage.cast[2].visible,"free walk begins by the radio door")
	if d.flow=="play" and first and not p.first_person:
		_tap(KEY_V)
		await _ticks()
	if d.flow=="play": _plan()
func _persist_test() -> void:
	_release()
	var prior: int=fx.count_now()
	if chapter==3 and d.part==0: old_lifts=fx.lifts
	var segment:int=d.part
	var spot: int=d.post
	_tap(KEY_ESCAPE)
	await _ticks()
	for i in 10:
		if d.options()[d.focus]=="menu":break
		_tap(KEY_DOWN)
		await _ticks(2)
	_tap(KEY_ENTER)
	await _ticks()
	_check(g.phase=="menu","return to title")
	await _open()
	if chapter==2:_check(fx.count_now()==0 and d.post==2,"race resumes as a new run")
	if chapter==3:_check(fx.count_now()==prior and d.post==spot and d.part==segment,"sample reel survives quit & load")
	if chapter==5:_check(d.done==3 and d.post==3 and d.stage.cast[2].visible,"post-tape save returns to the lit platform")
	_plan()
	recovered_after_load=true
func _begin() -> void:
	for a in OS.get_cmdline_user_args():
		if a=="--fast":fast=true
		if a=="--walk":speedrun=false
		if a=="--retry":retry=true
		if a=="--trace":trace=true
		if a=="--first":first=true
		if a=="--halt":halt=true
		if a=="--fall":fault_test=true
		if a=="--reload-late":late_save=true
		if a=="--reload":preserve=true
		if a.begins_with("--chapter="):chapter=a.substr(10).to_int()
		if a.begins_with("--mask="):choose=clampi(a.substr(7).to_int(),0,7)
		if a.begins_with("--offset="):lead=a.substr(9).to_float()
		if a.begins_with("--shots="):shots=a.substr(8)
		if a.begins_with("--frames="):frames=a.substr(9).split(",")
	if chapter not in [2,3,5]:push_error("Expected --chapter=2, 3 or 5");quit(2);return
	var pieces:=choose if choose>=0 else 7 if fast else 0
	for i in 3:
		if pieces&(1<<i):requested+=1
	if fault_test and (chapter!=3 or not (pieces&2)):push_error("Use --fall with --chapter=3 --fast");quit(2);return
	if not shots.is_empty():DirAccess.make_dir_recursive_absolute(shots);root.size=Vector2i(1360,765)
	record="user://currents-%s-%s.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var seed:=ConfigFile.new()
	seed.set_value("book","open",9)
	seed.set_value("book","last",chapter)
	if seed.save(record.get_basename()+"-windstory-v62.cfg")!=OK: quit(2);return
	g=load("res://main.tscn").instantiate()
	g._save_file=record
	root.add_child(g)
	await _ticks(6)
	d=g.story
	p=g.player
	p.action_performed.connect(_event)
	await _open()
	var blocked:=0
	var was:=Vector3.ZERO
	var mode:=""
	for i in 9300:
		if errors>0 or d.flow=="finish":break
		if d.flow!="play":
			await _modal()
			continue
		var z:float=-p.position.z
		if plan.is_empty():_plan()
		if not p.camera.current or paused:_check(false,"play camera did not resume");break
		if d.faults>caught_falls:
			if fault_test and missed and caught_falls==0:
				_release()
				caught_falls=d.faults
				_check(caught_falls==1 and d.post==3 and absf(z-120.)<.4 and fx.voices==(pieces&1),"missed thermal: back to the last island, no false sample and earlier sound retained")
				_plan()
				continue
			_say("FALL")
			_check(false,"unplanned recovery")
			break
		if trace and (i%22==0 or mode!=p.state):_say("STEP")
		mode=p.state
		high=maxf(high,p.position.y)
		speed=maxf(speed,p.get_speed())
		if fx.count_now()>bells: bells=fx.count_now();_say("RECORD "+str(bells))
		if fx.lifts+old_lifts>vents:vents=fx.lifts+old_lifts;_say("VENT "+str(vents))
		if fx.lit>lamps:lamps=fx.lit;_say("LAMP "+str(lamps))
		if retry and chapter==2 and d.race_live and z>104. and not did_retry:
			_release()
			var racetime:float=d.race
			_tap(KEY_ESCAPE)
			await _ticks(18)
			_check(d.flow=="pause" and absf(d.race-racetime)<.001,"pause freezes active race clock")
			_tap(KEY_ESCAPE)
			await _ticks(3)
			_tap(KEY_R)
			await _ticks(5)
			_check(d.post==2 and d.race==0. and fx.count_now()==0 and fx.lifts==0,"R returns start and clears previous wind flag")
			_plan()
			did_retry=true
			continue
		if preserve and not did_retry and ((chapter==2 and z>105.) or (chapter==3 and d.part==0 and z>80.) or (chapter==5 and d.done==3 and z>128.)):
			await _persist_test()
			did_retry=true
			continue
		if late_save and not recovered_after_load and chapter==3 and d.part==1 and z>57.:
			await _persist_test()
			continue
		if chapter==5 and d.done==3 and halt and not halted and z>139.:
			_release()
			_tap(KEY_ESCAPE)
			await _ticks(75)
			_check(d.flow=="pause" and not fx.lingered,"clock and gaze freeze on pause")
			_tap(KEY_ESCAPE)
			await _ticks(74)
			_check(d.flow=="play" and fx.lingered and fx._shown_wave,"a quiet stop acknowledges the apparition")
			_capture("stop")
			halted=true
			continue
		_photograph(z)
		_drive(z)
		if p.position.distance_squared_to(was)<.00009:blocked+=1
		else:blocked=0
		if blocked>85:
			_say("BLOCKED")
			_check(false,"stuck over 85 physics ticks");break
		was=p.position
		await physics_frame
	_release()
	_check(d.flow=="finish","chapter completion")
	if chapter in [2,3]:
		_check(bells==requested and fx.count_now()==requested,"expected collection "+str(requested))
		_check((fx.winds if chapter==2 else fx.voices)==pieces,"collected exactly the requested subset")
		if fault_test:_check(missed and caught_falls==1,"a real fall and recovery occurred")
		var key_name:="airflags_best" if chapter==2 else "salt_best"
		_check(d._read("book",key_name,0,0,3)==requested,"best count persisted in book")
		if requested:_check(vents==requested and speed>13.3,"boosted flight")
		if chapter==2 and fast and speedrun:_check(d.race_best>0. and d.race_best<d.RUN_TIME,"high line actually beats Xiao Zhou")
	if preserve or late_save:_check(recovered_after_load,"resume route checked")
	if chapter==5:
		_check(lamps==7,"walk lights all seven relays")
		if halt:_check(halted and fx.lingered,"stop recognized")
	print("CURRENTS ",chapter," fast=",fast," finished=",d.flow," elapsed=",g.elapsed," motion=",motion," collected=",bells," gusts=",vents," lit=",lamps," y=",high," top_speed=",speed," race=",d.race_best," assertions=",check_count," failed=",errors)
	g._show_menu()
	await _ticks(4)
	g.queue_free()
	await _ticks(12)
	# With --fixed-fps and real graphics the dummy mixer still uses wall
	# time. Drain the stopped ambience before tearing down the test process.
	if DisplayServer.get_name()!="headless":
		var until:=Time.get_ticks_msec()+160
		while Time.get_ticks_msec()<until:await process_frame
	var book:=record.get_basename()+"-windstory-v62.cfg"
	for file: String in [record,record.get_basename()+"-comfort.cfg",book,book+".previous",book+".tmp"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	quit(0 if errors==0 else 1)
