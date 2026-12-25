extends "res://tests/v64_harbor_case.gd"
## F5 → fish stall from the street. Each independent grip/timing probe
## thereafter starts once at a real contact, never writes velocity or flags.
## -- remap uses F4 J/L; -- idle starts chords between physics steps.
const FISH := Vector3(12.86,0.,-7.225)
const ANGLE := .75*PI
const ALT := {KEY_SPACE:KEY_J,KEY_E:KEY_L}
var trained := false

func _key(code:Key,down:bool):
	super._key(ALT.get(code,code) if trained else code,down)

func click(page,at:Vector2):
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=page._panel.get_global_transform_with_canvas()*at
		root.push_input(event,true)

func rebind():
	var page=game.settings
	await _tap(KEY_F4)
	click(page,page.KEY_TAB_RECT.get_center())
	for code in ALT:
		click(page,page._key_rect(KEYS.DEFAULTS.find(code)).get_center())
		await _tap(ALT[code])
	click(page,page._footer(2).get_center())
	var cfg:=ConfigFile.new()
	_test(not page.is_open() and cfg.load(page._path)==OK and cfg.get_value("controls","positions",[])==page.keys,"F4 saved")
	KEYS.install(KEYS.DEFAULTS)
	page._load_options()
	trained=true
	_test(KEYS.caption("jump")=="J" and KEYS.caption("grab")=="L","F4 jump and grab reloaded")

func travel(city:int):
	s.travel(city)
	for k in 530:
		if s.flow!="loading":break
		await process_frame
	await _f(52)
	w=s.stage
	p.set_comfort({"toggle_sprint":false})
	_test(s.flow=="play" and s.current==city and p.is_on_floor(),"district "+str(city))

func stand(at:=FISH,angle:=ANGLE):
	_release()
	if s.flow!="play":await _tap(KEY_ESCAPE,18)
	p.respawn(at+Vector3.UP*.04,Vector3.FORWARD.rotated(Vector3.UP,angle))
	await _f(20)
	_aim(Vector3.FORWARD.rotated(Vector3.UP,angle))
	await _f(2)

func move_first(id:String,order:String,want:String):
	if "idle" in flags and not p.is_on_wall():await process_frame
	var nearby:String=s._nearest(p.position)
	var start:Vector3=p.position
	var frame:=Engine.get_physics_frames()
	if order!="EJ-still":_key(KEY_W,true)
	# J is jump down, j jump up, E grab, + one physics signal.
	for command in order:
		match command:
			"J":_key(KEY_SPACE,true)
			"j":_key(KEY_SPACE,false)
			"E":_key(KEY_E,true)
			"e":_key(KEY_E,false)
			"+":await physics_frame
	var elapsed:=Engine.get_physics_frames()-frame
	var instant:String=s.flow
	var poses:=[]
	for i in 9:
		await physics_frame
		if p.state not in poses:poses.append(p.state)
		if i==3:_release()
	_release()
	var ok:bool=nearby==id and instant=="play" and s.flow=="play" and want in poses
	if not "+" in order:ok=ok and elapsed==0
	print("CHORD ",order," ",nearby," ",start," +",elapsed," ",instant," ",poses," → ",p.position)
	_test(ok,id+" "+order+" → "+want)

func corner(at:Vector3,angle:float,id:String,want:String):
	for order in ["JE","EJ","J+E","E","Ee","EJ-still"]:
		await stand(at,angle)
		await move_first(id,order,want)

func interrupt(mode:String):
	await stand()
	var before:Vector3=p.position
	_key(KEY_E,true)
	var target:="pause"
	match mode:
		"talk":
			target="dialog"
			await _f(26)
		"enter":
			target="dialog"
			_key(KEY_ENTER,true)
			_test(s.flow=="dialog","Enter bypasses pending grab immediately")
			_key(KEY_ENTER,false)
			await _f(16)
		"map":
			target="journal"
			await _tap(KEY_TAB,14)
		"esc":
			await _tap(KEY_ESCAPE,14)
		"focus":
			root.focus_exited.emit()
			await _f(301)
	_test(s.flow==target,"pending grab / "+mode+" → "+str(s.flow))
	await _tap(KEY_ESCAPE,19)
	_test(Input.is_action_pressed("grab") and s.flow=="play" and p.state=="idle" and p.position.distance_to(before)<.05,"no second action after "+mode)
	_release()
	await _f(2)
	_key(KEY_W,true)
	_key(KEY_E,true)
	await _f(6)
	_test(p.state=="hang" and s.flow=="play","fresh grip after "+mode)
	_release()

func reset_offer():
	await stand()
	await _f(61)
	_test(s._stable.distance_to(FISH)<.18 and s._nearest(p.position)=="local1","stable contact beside the fish stall")
	_key(KEY_E,true)
	_key(KEY_R,true)
	_key(KEY_R,false)
	await _f(67)
	print("RESET ",p.position," ",p.state," ",s.flow," ",s._stable," ",s._nearest(p.position))
	_test(Input.is_action_pressed("grab") and s.flow=="play" and p.state=="idle" and s._nearest(p.position)=="local1","no stale dialogue or grip after R")
	_release()
	await _f(3)
	await _tap(KEY_E,13)
	_test(s.flow=="dialog" and s._face=="local1","new grip press talks after reset")

func bounce():
	await stand(Vector3(11.14,0,-7.69),PI+deg_to_rad(29))
	_key(KEY_W,true)
	for i in 40:
		await physics_frame
		if p.is_on_wall():break
	_test(p.is_on_wall() and s._nearest(p.position)=="local1","real wall beside fishmonger")
	await move_first("local1","E","hang")
	_key(KEY_E,true)
	await _f(8)
	_key(KEY_E,false)
	_test(p.state=="climb" and s.flow=="play","second grip climbs")
	for i in 62:
		if p.state!="climb":break
		if p._recovery_time>.62*p._recovery_length:_key(KEY_SPACE,true)
		await physics_frame
	_release()
	_test(actions.has("借力接跳") and p.state=="jump" and p.velocity.y>5.9,"spring from the lip")

func pump():
	var at:Vector3=w.anchors.optional2_a
	for order in ["JE","EJ","JjE","EJj","J+E","EJ-still"]:
		await stand(at,0.)
		await move_first("optional2_a",order,"jump")
		_test(int(s.marks[1][2])==0,"no accidental fuse pickup")
		if int(s.marks[1][2])!=0:return
	await stand(at,0.)
	_key(KEY_SPACE,true)
	await _f(98)
	_test(p.is_on_floor() and Input.is_action_pressed("jump"),"land with the old jump held")
	await _tap(KEY_E,16)
	_test(s.flow=="dialog" and int(s.marks[1][2])==9,"intentional E still picks up the fuse")
	_release()

func _run():
	flags=Array(OS.get_cmdline_user_args())
	game=load("res://main.tscn").instantiate()
	game._save_file="user://grip-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(18)
	if "remap" in flags:await rebind()
	await _tap(KEY_F5)
	s=game.story
	p=game.player
	p.action_performed.connect(_act)
	_test(s.flow=="shelf","F5 opens the story shelf")
	await travel(1)
	await _walk([[.76,-4.54],[9.61,-7.81]])
	await _leg(FISH,[],false,false,-100.,[],true)
	_aim(Vector3.FORWARD.rotated(Vector3.UP,ANGLE))
	await move_first("local1","EJ","hang")
	await corner(FISH,ANGLE,"local1","hang")
	for mode in ["talk","map","enter","esc","focus"]:await interrupt(mode)
	await reset_offer()
	await bounce()
	await stand()
	_key(KEY_SPACE,true)
	_key(KEY_ENTER,true)
	_test(s.flow=="dialog" and s._face=="local1","Enter remains explicit even with a jump")
	_release()
	await pump()
	await stand()
	_key(KEY_E,true)
	await travel(0)
	_release()
	_test(s.flow=="play" and p.position.distance_to(w.anchors.spawn)<.15,"no carried interaction across districts")
	await corner(Vector3(50.4,0,-66),-.25*PI,"visitor_1","vault")
	await travel(2)
	await corner(Vector3(-128.6,0,-135.3),0.,"station_cook","vault")
	await corner(Vector3(38.55621,10.25,-123.3452),PI/12.,"visitor_1","vault")
	await stand(w.anchors.optional_npc2,0.)
	await _tap(KEY_E,14)
	_test(s.flow=="dialog" and s._face=="optional_npc2","ordinary E prompt")
	await _tap(KEY_ENTER,16)
	_test(s.flow=="play" and int(s.marks[2][2])==8,"accepted the postal order once")
	print("GRAB_PRIORITY ",checks-errors,"/",checks)
	quit(1 if errors else 0)
