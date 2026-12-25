extends SceneTree
const STAGE := preload("res://game/openstory/stage.gd")
const PLAYER := preload("res://game/player.gd")
const KEYS := preload("res://game/keybindings.gd")
var w
var p
var held := {}
var flags := []
var errors := 0
var checks := 0
var actions := {}
var meters := 0.
var mouse := false
var observed := {}
var game
func _initialize() -> void: _run.call_deferred()
func _key(code: Key, down: bool) -> void:
	if held.get(code,false)==down: return
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	held[code]=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func _release() -> void:
	for code in held: _key(code,false)
func _f(n: int) -> void:
	for k in n: await physics_frame
func _test(result: bool, label:String) -> void:
	print("PASS " if result else "FAIL ",label)
	checks+=1
	if not result: errors+=1
func _act(label: String) -> void:
	actions[label]=int(actions.get(label,0))+1
	if "trace" in flags:print("  EVENT ",label," @",p.position)
func _aim(dir:Vector3) -> void:
	var yaw:=atan2(-dir.x,-dir.z)
	if mouse:
		var event:=InputEventMouseMotion.new()
		event.screen_relative=Vector2(-angle_difference(p.yaw,yaw)/p.sensitivity,0)
		event.relative=event.screen_relative
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		# Headless builds have no pointer. Set only the aim angle.
		p.yaw=yaw
		p.aim.rotation.y=yaw
func _ray(a: Vector3,b: Vector3) -> Dictionary:
	var test := PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(test)
func _surface(v:Vector3)->float:
	var hit:=_ray(v+Vector3.UP*.35,v-Vector3.UP*.41)
	return hit.position.y if not hit.is_empty() else -20.
func _route(title:String,start:Vector3,goals:Array,fast:bool) -> void:
	_release()
	_test(p.position.distance_to(start)<.15,"Natural district spawn")
	await _f(15)
	var walked:=0.
	var prev:Vector3=p.position
	var got:=[]
	var success:=true
	for goal in goals:
		var aim:Vector3=goal if goal is Vector3 else w.anchors[goal]
		var needed:Vector3=aim-p.position
		var dist:=Vector2(needed.x,needed.z).length()
		var dir:=Vector3(needed.x,0,needed.z).normalized()
		var reached:=false
		var cooldown:=0
		var press:=0
		var hold:=0
		var sliding:=false
		var stagnant:=0
		var previous:Vector3=p.position
		var state: String=""
		var begin:Vector3=p.position
		_aim(dir)
		await _f(2)
		_key(KEY_W,true)
		_key(KEY_SHIFT,fast)
		for i in int(250+14.*dist):
			await physics_frame
			var pos:Vector3=p.position
			var delta:Vector3=aim-pos
			walked+=pos.distance_to(prev)
			prev=pos
			var left:float=delta.dot(dir)
			if "trace" in flags and (p.state!=state or i%36==0): print("STEP ",title," #",got.size()," ",i," pos=",pos," ->",aim," state=",p.state," remaining=%.2f"%left)
			state=p.state
			var busy:bool=p.state in ["hang","climb","vault"]
			if not busy and p.is_on_floor() and absf(pos.y-aim.y)<.16 and left<(.97 if fast else .49):
				_release()
				await _f(17)
				reached=p.position.distance_to(aim)<1.38 and p.is_on_floor()
				if reached:got.append(goal)
				if reached and goal is String:
					observed[goal]=true
					await _interact(goal)
				break
			if left< -1.5 or pos.y<minf(begin.y,aim.y)-2.3: break
			if previous.distance_to(pos)<.002:stagnant+=1
			else:stagnant=0
			if stagnant>65:break
			previous=pos
			cooldown=maxi(cooldown-1,0)
			press=maxi(press-1,0)
			hold=maxi(hold-1,0)
			if p.state=="hang" and cooldown==0:
				press=2;cooldown=11
			elif busy:
				hold=0
			elif p.is_on_floor():
				var head:=_ray(pos+Vector3.UP*1.48,pos+Vector3.UP*1.48+dir*2.)
				var chest:=_ray(pos+Vector3.UP*.5,pos+Vector3.UP*.5+dir*1.32)
				var above:=_ray(pos+Vector3.UP*.46,pos+Vector3.UP*1.76)
				sliding=(not head.is_empty() and chest.is_empty() and "shutter" in title) or not above.is_empty()
				var look:=1.04 if fast else .59
				if fast and title=="Marquee return" and goal is String and goal=="optional_a":look=4.26
				if not sliding and not chest.is_empty() and cooldown==0:
					hold=14
				elif not sliding and _surface(pos+dir*look)<pos.y-.6 and left>2.2 and cooldown==0 and hold==0:
					var landing:=_ray(pos+dir*(look+.21)+Vector3.UP*.19,pos+dir*(look+.21)-Vector3.UP*2.23)
					if landing.is_empty():
						press=2;cooldown=11
			_key(KEY_C,sliding)
			_key(KEY_SPACE,press>0)
			_key(KEY_E,hold>0)
		_release()
		if not reached:
			print("FAIL_STEP ",title," speed=","fast" if fast else "normal"," got=",got," start=",begin," goal=",goal," here=",p.position," state=",p.state)
			success=false
			break
	meters+=walked
	_test(success,title+" "+("Shift" if fast else "W")+" (%.1f m)"%walked)
	await _f(5)

func _interact(id: String) -> void:
	var diff:Vector3=w.anchors[id]-p.position
	if diff.length()>.25:_aim(diff.normalized())
	await _f(13)
	var nearby:String=game.story._near
	_test(nearby==id,"Found "+id+" with active story and LOS, actual="+nearby)
	if nearby!=id:return
	_key(KEY_ENTER,true)
	await _f(2)
	_key(KEY_ENTER,false)
	await _f(19)
	var active:=root.gui_get_focus_owner()
	var ok:bool=active is Button and game.story.flow=="dialog"
	_test(ok,"Enter to interact "+id+" focus "+(active.text if ok else "<none>"))
	if not ok:return
	_key(KEY_ENTER,true)
	await _f(2)
	_key(KEY_ENTER,false)
	await _f(20)
	_test(game.story.flow=="play","Returned from "+id)
	print("EVENT ",id," state=",game.story.marks[2]," position=",p.position)
func _run() -> void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=true
	game=load("res://main.tscn").instantiate()
	game._save_file="user://station-action-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	game._open_story()
	await _f(8)
	game.story.travel(2)
	await _f(70)
	p=game.player
	w=game.story.stage
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	var spawn:Vector3=w.anchors.spawn
	var approach:=["coordinator",Vector3(0,0,16)]
	var west:=[Vector3(-16,0,16),Vector3(-16,5,-10),Vector3(-52,5.6,-10),"task_a"]
	var east:=[Vector3(16,0,16),Vector3(16,5.15,-12),Vector3(35,5.15,-12),Vector3(35,6.75,-21),"task_b"]
	var north:=[Vector3(-52,5.6,-10),Vector3(-35.5,5,-10),Vector3(-35.5,5,-22),Vector3(-35.5,5.95,-35.5),Vector3(-22,5.95,-32.5),Vector3(16,5.95,-32.5)]
	var south:=[Vector3(35,7.05,-28),Vector3(35,6.75,-19),Vector3(35,5.15,-12),Vector3(16,5.15,-12),Vector3(16,0,16)]
	if "reverse" in flags:
		await _route("East then West via concourse",spawn,approach+east+south+west,true)
	else:
		await _route("West then East via shutter",spawn,approach+west+north+east.slice(1),true)
	_test(game.story.marks[2][0]==15 and w.outcomes[0][0].visible,"Both transmitters online")
	_test(checks==12,"All stations and choices accounted for")
	print("TOTAL ",checks-errors,"/",checks," aim_mouse=",mouse," distance=%.1f"%meters," m events=",actions," reached=",observed.keys())
	game._show_menu()
	await _f(45)
	for k in 70:
		OS.delay_msec(10)
		await process_frame
	game.queue_free()
	for k in 45:
		OS.delay_msec(10)
		await process_frame
	await _f(20)
	quit(int(errors>0))
