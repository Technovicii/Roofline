extends SceneTree
## Native MovieWriter fixture: one small real input run per take.
## For the later takes, loads a legitimate mid-chapter save fixture (no
## player teleport). Input uses exactly the production controller.
var g
var p
var d
var keys:={}
var notes:Array[String]=[]
var take: String
func _initialize():_run.call_deferred()
func _key(k:Key,on:bool):
	if keys.get(k,false)==on:return
	keys[k]=on
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=on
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
func _signed(value:float):
	_key(KEY_A,value<-.18)
	_key(KEY_D,value>.18)
func _run():
	var args:=OS.get_cmdline_user_args()
	take=args[0] if not args.is_empty() else "rook"
	var chapter:int=0 if take=="rook" else (2 if take=="switch" else 3)
	var post:int=0 if chapter==0 else (2 if chapter==2 else 1)
	root.size=Vector2i(1280,720)
	g=load("res://main.tscn").instantiate()
	g._save_file="user://v61-native-take-%d.cfg"%Time.get_ticks_usec()
	if chapter>0:
		var cfg:=ConfigFile.new()
		cfg.set_value("book","open",chapter)
		cfg.set_value("book","last",chapter)
		for r in [["part",0],["done",3 if chapter==2 else 0],["post",post],["started",1]]:
			cfg.set_value("route_%d"%chapter,r[0],r[1])
		if cfg.save(g._save_file.get_basename()+"-windstory-v6.cfg")!=OK:quit(3);return
	root.add_child(g)
	await _step(8)
	d=g.story
	p=g.player
	p.action_performed.connect(func(s):notes.append(s))
	await _tap(KEY_F5)
	await _tap(KEY_ENTER)
	for i in 22:
		if d.flow!="talk":break
		await _tap(KEY_ENTER)
	await _step(18)
	if d.flow!="play" or d.chapter!=chapter:quit(4);return
	print("TAKE START frames=",Engine.get_process_frames()," physics=",Engine.get_physics_frames()," name=",take)
	var jumps: Array
	if take=="rook": jumps=[4.85,10.65,18.65,26.55]
	elif take=="switch": jumps=[91.52,102.11]
	else: jumps=[53.69]
	var start:=false
	var idx:=0
	var hold_until:=-1.0
	var crest:=false
	var stop_at:=36.2 if chapter==0 else (115.4 if chapter==2 else 71.20)
	for i in 700:
		var dist:float=-p.position.z
		var x:float=p.position.x
		var lane:float
		if take=="rook":lane=-2.34
		elif take=="switch":lane=1.43 if idx==0 or idx==2 else -.68
		else:lane=-.79 if idx==0 else 1.09
		var lead:=lane-x-float(p.velocity.x)*.091
		if not start and absf(lead)<.54:start=true
		_signed(lead)
		_key(KEY_W,start)
		if not p.sprint_enabled() and not keys.get(KEY_SHIFT,false):_key(KEY_SHIFT,true)
		elif keys.get(KEY_SHIFT,false):_key(KEY_SHIFT,false)
		if idx<jumps.size() and dist>=jumps[idx] and p.is_on_floor():
			print("TAKE jump dist=",dist," frame=",Engine.get_process_frames())
			_key(KEY_SPACE,true)
			hold_until=dist+(10.45 if take=="glass" else 1.85)
			idx+=1
		elif keys.get(KEY_SPACE,false) and dist>=hold_until:_key(KEY_SPACE,false)
		crest=crest or d.stage.soaring
		if dist>stop_at or d.faults>0 or d.flow!="play":break
		await physics_frame
	for k in keys.keys():_key(k,false)
	var stop:float=-p.position.z
	var okay:bool=stop>stop_at-.1 and idx==jumps.size() and d.faults==0 and (take!="glass" or crest)
	print("TAKE END frames=",Engine.get_process_frames()," physics=",Engine.get_physics_frames()," name=",take," passed=",okay," actions=",notes," final_d=",stop)
	await _step(16)
	g._show_menu()
	await _step(4)
	quit(0 if okay else 6)
