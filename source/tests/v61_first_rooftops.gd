extends SceneTree
## First rooftop acceptance: actual F5 and InputEventKey/MouseMotion.
## Nothing teleports, writes progress, edits collision or changes player values.
var game
var p
var d
var sw := {}
var actions: Array[String] = []
var failures := 0
var out := ""
var stage_images := false
var scenery_count:=0
var turned:=false
var walking:=false

func _initialize(): call_deferred("_run")
func _key(k: Key, state: bool):
	if sw.get(k,false)==state:return
	sw[k]=state
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=state
	ev.shift_pressed=state and k==KEY_SHIFT
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
func _step(n:=1):
	for i in n:await physics_frame
func _tap(k:Key):
	_key(k,true)
	await physics_frame
	_key(k,false)
	await physics_frame
func _release():
	for k in sw.keys():_key(k,false)
func _assert(ok: bool, message: String):
	if not ok:
		failures+=1
		printerr("FAIL ",message," pos=",p.position if is_instance_valid(p) else Vector3.INF)
	else:print("PASS ",message)
func _enter():
	await _tap(KEY_F5)
	await _tap(KEY_ENTER)
	for i in 30:
		if d.flow!="talk":break
		await _tap(KEY_ENTER)
	await _step(6)
	return d.flow=="play" and d.chapter==0
func _shot(name: String):
	if not stage_images:return
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img:=root.get_texture().get_image()
	if img.is_empty() or img.save_jpg(out.path_join(name+".jpg"),.93)!=OK:
		failures+=1
		printerr("FAIL cannot capture ",name)
	else:
		scenery_count+=1
		print("NATIVE ",name," ",img.get_size())
func _face_back():
	var mouse:=InputEventMouseMotion.new()
	mouse.screen_relative=Vector2(-PI/p.sensitivity,0.)
	mouse.relative=mouse.screen_relative
	Input.parse_input_event(mouse)
	Input.flush_buffered_events()
	await _step(2)
	turned=absf(absf(p.yaw)-PI)<.05

func _walk_route(fast: bool, backwards:=false):
	var lane := -2.34 if fast else 2.19
	var jumps: Array
	if backwards:
		jumps = [31.0,23.5,15.68] if fast else [30.92,23.30,15.62]
	else:
		jumps = [4.85,10.65,18.65,26.55] if fast else [11.45,19.17,26.79]
	var idx:=0
	var hold_until:=-1.
	var max_y:=0.
	var faults:int=d.faults
	var photo_at:=[4.0,10.2,24.7] if fast else [4.0,9.0]
	var shot_i:=0
	for frame in 750:
		var x:float=p.position.x
		var dist:float=-p.position.z
		var lead:float=(lane-x-p.velocity.x*.091)*(-1. if backwards and turned else 1.)
		var signed_d:float=-dist if backwards else dist
		max_y=maxf(max_y,p.position.y)
		_key(KEY_A,lead<-.17)
		_key(KEY_D,lead>.17)
		_key(KEY_S if backwards and not turned else KEY_W,dist>1. or absf(lead)<.50)
		if not walking and not p.sprint_enabled() and not sw.get(KEY_SHIFT,false):_key(KEY_SHIFT,true)
		elif sw.get(KEY_SHIFT,false):_key(KEY_SHIFT,false)
		if idx<jumps.size() and (signed_d>(-jumps[idx] if backwards else jumps[idx])) and p.is_on_floor():
			_key(KEY_SPACE,true)
			hold_until=signed_d+1.84
			idx+=1
		elif sw.get(KEY_SPACE,false) and signed_d>hold_until:_key(KEY_SPACE,false)
		if stage_images and not backwards and shot_i<photo_at.size() and dist>photo_at[shot_i]:
			_shot("01%d-齿轮塔%s-%d"%[1+int(fast),"高线" if fast else "低线",shot_i+1])
			shot_i+=1
		if (dist<7.5 if backwards else dist>35.40) or d.faults>faults:break
		await physics_frame
	_release()
	await _step(16)
	print("ROOFTOP path=",("high" if fast else "low")," reversed=",backwards," max_y=",max_y," end=",p.position," faults=",d.faults," actions=",actions)
	return (-p.position.z<7.9 if backwards else -p.position.z>35.1) and idx==jumps.size() and d.faults==faults

func _run():
	var args:=OS.get_cmdline_user_args()
	walking="--walk" in args
	if not args.is_empty() and not args[0].begins_with("-") and DisplayServer.get_name()!="headless":
		out=args[0]
		stage_images=true
		root.size=Vector2i(1280,720)
		DirAccess.make_dir_recursive_absolute(out)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-v61-first-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _step(4)
	p=game.player
	d=game.story
	p.action_performed.connect(func(s):actions.append(s))
	_assert(await _enter(),"F5 and Enter reach playable opening")
	if d.flow!="play":quit(2);return
	if not walking:await _tap(KEY_SHIFT)
	_key(KEY_D,true)
	await _step(23)
	_key(KEY_D,false)
	_key(KEY_W,true)
	for i in 450:
		if d.faults>0:break
		await physics_frame
	_release()
	_assert(d.faults>0 and -p.position.z<9.,"holding forward without jumping fails and safely resets")
	game._show_menu()
	await _step(5)
	_assert(await _enter(),"opening can be continued after deliberate fall")
	actions.clear()
	_assert(await _walk_route(false),"gold lower roofs require three physical jumps")
	_assert(actions.count("起跳")>=3,"lower route's action log confirms three takeoffs")
	actions.clear()
	if DisplayServer.get_name()!="headless":
		await _face_back()
		_assert(turned,"mouse can turn to backtrack")
	_assert(await _walk_route(false,true),"lower line can be backtracked with real jumps")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	for i in 30:
		if d.flow!="talk": break
		await _tap(KEY_ENTER)
	await _step(6)
	_assert(d.flow=="play" and d.post==0 and -p.position.z<.25,"pause retry starts chapter at initial pad")
	actions.clear()
	_assert(await _walk_route(true),"cyan upper rooftops playable without resets")
	_assert(actions.count("起跳")+actions.count("撑跃")>=4,"upper line combines vault and jumps")
	game._show_menu()
	await _step(7)
	print("V61_FIRST_ROOFTOPS failures=",failures," captures=",scenery_count)
	quit(0 if failures==0 else 1)
