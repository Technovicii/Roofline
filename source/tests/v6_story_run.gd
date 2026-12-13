extends SceneTree
## Traverse the ten chapters with default keyboard controls. No edits to
## avatar position, velocity, checkpoints, journal flags or the clock.
## Deterministic 60 Hz. The offline pilot reads the Blender collision marks
## once per stage to plan jumps, then uses the normal input dispatcher.
var game
var d
var p
var pressed := {}
var plan := []
var tag := ""
var crossed := 0
var lifted := 0
var low := 0
var drops := 0
var started := 0
var elapsed := 0.
var meters := 0.
var interactions := 0
var east := false
var hooked := false
var deployed := false
var hold_until := -1.

func _initialize() -> void:
	_run.call_deferred()

func _key(k: Key, down: bool) -> void:
	if pressed.get(k,false)==down: return
	pressed[k] = down
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.shift_pressed = down and k==KEY_SHIFT
	e.ctrl_pressed = down and k==KEY_CTRL
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _lane() -> float:
	return (3.41 if d.chapter==7 and east else -3.26) if d.stage.location==4 and d.chapter!=8 else 0.

func _plan() -> void:
	plan.clear()
	var spans := []
	var lane := _lane()
	for b in d.stage.bodies:
		if b.position.x>lane or b.end.x<lane: continue
		if b.end.y<.44 and b.end.y>-.4 and b.size.z>1.:
			spans.append([-b.end.z,-b.position.z])
		elif b.end.y>.51 and b.size.z<4. and b.position.y<1.69:
			plan.append([-b.get_center().z,b.position.y>.97])
	spans.sort_custom(func(a,b): return a[0]<b[0])
	for i in range(1,spans.size()):
		if spans[i][0]-spans[i-1][1]>1.:
			plan.append([.5*(spans[i][0]+spans[i-1][1]),false])
	plan.sort_custom(func(a,b):return a[0]<b[0])
	print("RUN ",tag," location=",d.stage.location," lane=",lane," steps=",plan.size()," colliders=",d.stage.bodies.size())

func _drive() -> void:
	var spot: String = "%d.%d"%[d.chapter,d.part]
	if tag!=spot:
		tag = spot
		started = Engine.get_physics_frames()
		_plan()
	_key(KEY_W,true)
	_key(KEY_SHIFT,not p.sprint_enabled())
	var dx: float = _lane()-p.position.x-p.velocity.x*.092
	_key(KEY_A,dx<-.25)
	_key(KEY_D,dx>.25)
	var z: float = -p.position.z
	if d.stage.bridge_down and z>209.15 and z<225.5:
		if not hooked:
			_tap(KEY_G)
			hooked = d.stage.reel>0.
		_key(KEY_SPACE,true)
		if d.stage.soaring: deployed = true
	elif pressed.get(KEY_SPACE,false): _key(KEY_SPACE,false)
	if not plan.is_empty():
		var delta: float = plan[0][0]-z
		var leap := clampf(-p.velocity.z*.365,2.65,4.2)
		if delta<(2.75 if plan[0][1] else leap) and p.is_on_floor():
			var step: Array = plan.pop_front()
			_key(KEY_C,false)
			if step[1]:
				_key(KEY_C,true)
				hold_until = step[0]+1.38
				low += 1
			else:
				_tap(KEY_SPACE)
				lifted += 1
			crossed += 1
		elif p.state=="slide" and p._slide_left<.38:
			_key(KEY_C,false)
	if pressed.get(KEY_C,false) and z>hold_until:
		_key(KEY_C,false)
	if d.available>=0:
		interactions += 1
		_tap(KEY_ENTER)
	if Engine.get_physics_frames()%500==0:
		print("  @",roundi(z)," / ",p.state," x=",snappedf(p.position.x,.1)," pending=",plan.front() if not plan.is_empty() else [])

func _run() -> void:
	east = "--east" in OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v6-parkour-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	for i in 4: await physics_frame
	p = game.player
	d = game.story
	_tap(KEY_F5)
	for i in 4: await physics_frame
	if not d.active or d.flow!="shelf":
		quit(2)
		return
	var last := Vector3.ZERO
	for frame in 30000:
		if d.flow!="play":
			for k in [KEY_W,KEY_A,KEY_D,KEY_C,KEY_SHIFT]: _key(k,false)
			if d.flow=="finish":
				print("FINISH ",d.chapter," falls=",d.faults," journal=",d.done," personal=",d.race_best)
				drops += d.faults
				if d.chapter==9: break
			_tap(KEY_2 if east and d.flow=="fork" else KEY_ENTER)
			for i in 2: await physics_frame
			last = p.position
			continue
		if d.faults>0 or Engine.get_physics_frames()-started>3500:
			print("STOP ",tag," pos=",p.position," state=",p.state," slot=",d.near_slot," remaining=",plan," falls=",d.faults)
			break
		var moved: float = last.distance_to(p.position)
		if moved<.6: meters+=moved
		last=p.position
		elapsed+=1./60.
		_drive()
		await physics_frame
	var ok: bool = hooked and deployed and d.unlocked==10 and d.flow=="finish" and d.saved_residents==7 and d.favors==31 and drops==0 and d.branch==int(east)
	print("STORY_RUN result=",ok," hook=",hooked," wings=",deployed," branch=",d.branch," elapsed=",elapsed," meters=",meters," jumps=",lifted," ducks=",low," stops=",interactions," unlock=",d.unlocked)
	for k in [KEY_W,KEY_A,KEY_D,KEY_C,KEY_SHIFT]: _key(k,false)
	game._show_menu()
	for i in 4: await physics_frame
	quit(0 if ok else 1)
