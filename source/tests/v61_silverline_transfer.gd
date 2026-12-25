extends SceneTree
## Starts from a legitimate race-resume save, using normal F5/Enter.
## Every move after load is a key event. No teleport or collision override.
var g
var d
var p
var keys:={}
var steps:Array[String]=[]
var record:=""
func _initialize():_run.call_deferred()
func _key(k:Key,on:bool):
	if keys.get(k,false)==on:return
	keys[k]=on
	var e:=InputEventKey.new()
	e.pressed=on
	e.keycode=k
	e.physical_keycode=k
	e.shift_pressed=on and k==KEY_SHIFT
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _step(n:=1):
	for i in n:await physics_frame
func _tap(k:Key):
	_key(k,true)
	await physics_frame
	_key(k,false)
	await physics_frame
func _snapshot(label: String):
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or DisplayServer.get_name()=="headless":return
	var out:=args[1]
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	root.get_texture().get_image().save_jpg(out.path_join(label+".jpg"),.93)
func _run():
	var fast:= "--fast" in OS.get_cmdline_user_args()
	var seed:=ConfigFile.new()
	record="user://qa-v61-transfer-%d.cfg"%Time.get_ticks_usec()
	seed.set_value("book","open",2)
	seed.set_value("book","last",2)
	for pair in [["part",0],["done",3],["post",2],["started",1]]:
		seed.set_value("route_2",pair[0],pair[1])
	if seed.save(record.get_basename()+"-windstory-v6.cfg")!=OK:
		quit(2);return
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=load("res://main.tscn").instantiate()
	g._save_file=record
	root.add_child(g)
	await _step(5)
	d=g.story
	p=g.player
	p.action_performed.connect(func(s):steps.append(s))
	await _tap(KEY_F5)
	await _tap(KEY_ENTER)
	await _step(5)
	if d.flow!="play" or d.chapter!=2 or d.stage.location!=1 or absf(80.+p.position.z)>.2:
		printerr("FAIL race fixture resume. flow=",d.flow," chapter=",d.chapter," pos=",p.position)
		quit(2);return
	var queue: Array=[85.,90.58,99.1,106.57] if fast else [91.52,102.11]
	var idx:=0
	var armed_at:=-1.
	var hold_until:=-1.
	var started:=false
	var peak:=0.
	var reached_x:Array[float]=[]
	var snapped:=0
	for frame in 700:
		var z:float=-p.position.z
		var x:float=p.position.x
		var lane:float
		if fast:
			lane=-3.33 if z<93.7 else (-3.77 if z<100.5 else -3.45)
		else:
			lane=1.43 if idx==0 or idx==2 else -.68
		if not started and absf(lane-x)<.54:started=true
		var dx:float=lane-x-p.velocity.x*.093
		_key(KEY_A,dx<-.23)
		_key(KEY_D,dx>.23)
		_key(KEY_W,started)
		if not p.sprint_enabled() and not keys.get(KEY_SHIFT,false):_key(KEY_SHIFT,true)
		elif keys.get(KEY_SHIFT,false):_key(KEY_SHIFT,false)
		peak=maxf(peak,p.position.y)
		if idx<queue.size() and z>=queue[idx] and p.is_on_floor():
			print("TAKEOFF ",z," pos=",p.position)
			armed_at=z
			idx+=1
			hold_until=z+1.38
			_key(KEY_SPACE,true)
		elif keys.get(KEY_SPACE,false) and z>=hold_until:_key(KEY_SPACE,false)
		if p.is_on_floor() and armed_at>=0. and z>armed_at+2.:
			print("LAND ",z," pos=",p.position)
			reached_x.append(x)
			armed_at=-1.
		if z>=89. and snapped==0:
			_snapshot("201-银线"+("高线" if fast else "错位低线"))
			snapped+=1
		if z>=97.5 and snapped==1:
			_snapshot("202-银线"+("高空折路" if fast else "金色换乘"))
			snapped+=1
		if d.faults>0 or z>115.5:break
		await physics_frame
	var ok:bool=d.faults==0 and -p.position.z>115. and idx==queue.size() and (peak>2.8 if fast else reached_x.size()>=2 and reached_x[0]<.39 and reached_x[1]>.6)
	print("V61_SILVER_TRANSFER ok=",ok," high=",fast," pos=",p.position," faults=",d.faults," peak=",peak," contacts=",reached_x," actions=",steps," timer=",d.race)
	for k in keys.keys():_key(k,false)
	g._show_menu()
	await _step(5)
	DirAccess.remove_absolute(record.get_basename()+"-windstory-v6.cfg")
	quit(0 if ok else 1)
