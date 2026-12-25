extends SceneTree
## 逆风之城 / 6.2 — continuous play under the real controller and Godot input queue.
## Requires a window-capable display (X11/Xvfb, Windows, etc.). A headless mouse
## cannot be captured. Example: godot --fixed-fps 60 --disable-render-loop
## --script tests/v62_expedition.gd -- --east --high --late-radio
## The other full route: --script tests/v62_expedition.gd -- --stress
## Use --early to queue interactions, --shots=DIR --documents to save the
## six evidence close-ups. --start=N replays an already unlocked chapter.
## Default route: west market first, north manifest and all available errands.
## --east    reverse witness circuit and archives; --high    high paths at speed.
## --walk    no Shift on ordinary routes; --minimal    decline optional errands.
## --stress  fall/recover, evidence mismatch, return through F5 and call a gangway.
## --late-radio    cross first and report at the far end; --statement=1|2|3.
## --until=1       finish only prologue and investigation. --shots=DIR on native GL.
## --trace enables verbose positioning. --profile=TOKEN permits a controlled
## second process with the same isolated test profile; never use a player profile.
## The main scene is used as shipped. No progress is manufactured, no player
## transform or clock writes and no direct dialogue/mission command calls.
var g
var d
var p
var keys := {}
var log_actions := {}
var checks := 0
var failures := 0
var evidence := []
var text_log := ""
var sample_pos := Vector3.INF
var meters := 0.0
var total_falls := 0
var ui_count := 0
var route_count := 0
var voice_counts := [0,0]
var chase_record := 0.
var scene_order := []
var images := {}
var fast := false
var east := false
var walk := false
var minimal := false
var stress := false
var trace := false
var late_radio := false
var shot_dir := ""
var gallery := false
var papers := []
var statement := 0
var stop_at := 9
var profile := ""
var start_at := -1
var cold := false
var do_early := false
var release_grab := 0
var release_crouch := 0
var release_jump := 0
var arc := []
var cursor := 0
var loss := ""
var moving_secs := 0
var cap_presses := 0
var glide_used := false
var hook_used := false
var margin := 0.
var lane_bias := 0.
var expected_falls := 0
var clicked := false

func _initialize() -> void:
	_execute.call_deferred()

func _opts() -> void:
	var args := OS.get_cmdline_user_args()
	fast = "--high" in args
	east = "--east" in args
	walk = "--walk" in args
	stress = "--stress" in args
	minimal = "--minimal" in args
	trace = "--trace" in args
	late_radio = "--late-radio" in args
	do_early = "--early" in args
	gallery = "--documents" in args
	cold = "--resume" in args
	statement = 2 if east else 0
	for arg in args:
		if arg.begins_with("--until="): stop_at = clampi(arg.get_slice("=",1).to_int(),0,9)
		if arg.begins_with("--statement="): statement = clampi(arg.get_slice("=",1).to_int()-1,0,2)
		if arg.begins_with("--shots="): shot_dir = arg.substr(8)
		if arg.begins_with("--profile="): profile = arg.substr(10).validate_filename()
		if arg.begins_with("--start="): start_at = clampi(arg.get_slice("=",1).to_int(),0,10)
		if arg.begins_with("--bias="): lane_bias = arg.get_slice("=",1).to_float()
		if arg.begins_with("--margin="): margin = arg.get_slice("=",1).to_float()
	if profile.is_empty(): profile = str(Time.get_unix_time_from_system()).replace(".","_")
	if not shot_dir.is_empty(): DirAccess.make_dir_recursive_absolute(shot_dir)
	print("EXPEDITION flags=",args," profile=",profile," display=",DisplayServer.get_name())

func _note(what: String) -> void:
	print(what," ",d.chapter,".",d.part," ",d.flow," post=",d.post," done=",d.done,
		" tasks=",d.get("tasks")," available=",d.available," goal=",d.target_text,
		" xyz=",p.position," v=",p.velocity," yaw=",snappedf(p.yaw,.01)," state=",p.state," falls=",d.faults)

func _check(test: bool, message: String) -> bool:
	checks += 1
	if not test:
		failures += 1
		printerr("FAIL ",message)
		if is_instance_valid(d) and is_instance_valid(p): _note("FAULT")
		if loss.is_empty(): loss = message
	else: print("PASS ",message)
	return test

func _shot(id: String) -> void:
	if shot_dir.is_empty() or images.has(id): return
	if gallery and not id.begins_with("paper-"): return
	images[id] = true
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_jpg(shot_dir.path_join(id+".jpg"),.95)!=OK:
		_check(false,"Could not save screenshot "+id)
	else: print("FRAME ",id," ",image.get_size()," ",p.position," ",p.state," ",d.flow)

func _hold(k: Key, down := true) -> void:
	if keys.get(k,false)==down: return
	keys[k] = down
	var event := InputEventKey.new()
	event.keycode = k
	event.physical_keycode = k
	event.pressed = down
	event.shift_pressed = down and k==KEY_SHIFT
	event.ctrl_pressed = down and k==KEY_CTRL
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _pulse(k: Key) -> void:
	_hold(k)
	_hold(k,false)

func _release() -> void:
	for k in keys.keys():
		if keys[k]: _hold(k,false)
	release_grab = 0
	release_crouch = 0
	release_jump = 0

func _gaze(yaw: float, pitch: float = -.16) -> void:
	var dx: float = angle_difference(yaw,p.yaw)/p.sensitivity
	var dy: float = (p.pitch-pitch)/p.sensitivity
	if absf(dx)<.01 and absf(dy)<.01: return
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(dx,dy)
	m.screen_relative = m.relative
	Input.parse_input_event(m)
	Input.flush_buffered_events()

func _tick(n := 3) -> void:
	for i in n: await physics_frame

func _key(k: Key, n := 3) -> void:
	_hold(k)
	await _tick(1)
	_hold(k,false)
	await _tick(n-1)

func _turn(yaw: float, pitch: float = -.16) -> void:
	for j in 16:
		var delta: float = angle_difference(p.yaw,yaw)
		if absf(delta)<.018: break
		_gaze(float(p.yaw)+clampf(delta,-.25,.25),pitch)
		await physics_frame
	_gaze(yaw,pitch)
	await physics_frame
	if absf(angle_difference(yaw,p.yaw))>.08:
		_check(false,"Mouse look did not turn. Require a real captured display.")

func _observe(what: String) -> void:
	log_actions[what] = log_actions.get(what,0)+1
	if trace: print("ACTION ",what," ",p.position," ",p.state)

func _sample() -> void:
	if sample_pos.is_finite():
		var step: float = p.position.distance_to(sample_pos)
		if step<=.82: meters += step
	sample_pos = p.position
	moving_secs += 1
	if d.stage.soaring: glide_used = true
	if d.stage.tug>0.: hook_used = true
	if trace and Engine.get_physics_frames()%24==0: _note("TRAVEL")
	if not shot_dir.is_empty():
		if p.state in ["slide","wallrun","climb","vault","hang"]: _shot("action-"+p.state)
		if p.state=="jump" and p.velocity.y>0. and p.velocity.y<3.: _shot("zone-%02d-%d-jump"%[d.chapter,d.part])
		if d.stage.soaring: _shot("zone-%02d-%d-flight"%[d.chapter,d.part])

func _option(id: String) -> void:
	var idx: int = d.options().find(id)
	if not _check(idx>=0,"menu "+d.flow+" -> "+id): return
	for j in d.options().size():
		if d.focus==idx: break
		await _key(KEY_DOWN,5)
	if not _check(d.focus==idx,"keyboard focus "+id): return
	await _key(KEY_ENTER,5)

func _click(id: String) -> void:
	if not d.ui.area.has(id):
		_check(false,"No visible mouse target for "+id)
		return
	var rect: Rect2 = d.ui.area[id]
	var pos: Vector2 = d.ui.sheet.get_global_transform_with_canvas()*rect.get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion,true)
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = pos
		e.global_position = pos
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e,true)
		await _tick(2)

func _choices() -> void:
	_release()
	while d.flow in ["talk","fork","hearing","inquest"] and failures==0:
		if d.flow=="talk":
			ui_count += 1
			if ui_count>300:
				_check(false,"Too many uncommitted dialogue confirmations")
				return
			var text: String = d.lines[d.line_no]
			text_log += text+"\n"
			if trace or d.line_no==0: print("STORY ",d.chapter,".",d.part," ",d.after," ",d.label,"  ",text)
			if d.line_no==0:
				var k: String = "scene-%02d-%d-%s-%s"%[d.chapter,d.part,d.after,str(d.awaiting)]
				_shot(k)
			if d.chapter==0 and d.after=="go": cap_presses+=1
			if d.chapter in [1,4] and d.after=="beat" and d.awaiting in [0,1,2] and d.line_no==mini(1,d.lines.size()-1):
				var idx: int = d.awaiting+(0 if d.chapter==1 else 3)
				var label: String=["MarketReceipt","NightLog","RoadClosure","PublicBulletin","FieldCall","RouteDecision"][idx]
				var desk = d.stage.props.get(d.awaiting)
				if _check(desk!=null and desk.has_node(label) and desk.get_node(label).is_visible_in_tree(),"Blender evidence in scene: "+label):
					papers.append(label)
				_shot("paper-"+str(idx)+"-"+label)
			await _key(KEY_ENTER)
		elif d.flow=="inquest":
			await _case()
		elif d.flow=="fork":
			_shot("07-choice")
			await _key(KEY_2 if east else KEY_1)
			_check(d.branch==int(east) and d.flow=="talk","rescue route accepted")
		elif d.flow=="hearing":
			_shot("08-hearing")
			await _key([KEY_1,KEY_2,KEY_3][statement])
			_check(d.plea==statement and d.flow=="talk","hearing statement accepted")
	if d.flow=="play":
		await _tick(4)
		sample_pos = p.position
	elif d.flow=="missing":
		_check(false,"missing district data: "+d.feedback)

func _case() -> void:
	var index: int = d.casebook.index
	var done: int = d.done
	if not _check(index>=0 and index<3 and done==((1<<index)-1),"case file met in physical order: "+str(index)): return
	var answer: int = [0,2,1][index]
	var wrong := (answer+1)%3
	var buttons := [KEY_1,KEY_2,KEY_3]
	if stress:
		await _key(buttons[wrong])
		_check(d.flow=="inquest" and d.casebook.last_mismatch==wrong and d.done==done,
			"wrong evidence explained without advancing")
		_shot("04-mismatch-"+str(index))
		await _key(KEY_ESCAPE)
		_check(d.flow=="play" and d.done==done,"withdraw from review without losing or skipping evidence")
		await _key(KEY_ENTER)
		_check(d.flow=="inquest" and d.casebook.index==index,"reopen the same archive drawer")
	_shot("04-inquest-"+str(index))
	if not shot_dir.is_empty() and not gallery and index==1:
		await _click("field"+str(answer))
	else: await _key(buttons[answer])
	_check(d.flow=="talk" and d.awaiting==index,"matched the statement to its original, via user input")
	evidence.append(index)

func _journal(id: String) -> void:
	_release()
	var done: int = d.done
	await _key(KEY_TAB,4)
	if not _check(d.flow=="journal" and paused,id+" Tab opens map"): return
	_shot(id+"-map")
	if not shot_dir.is_empty() and not gallery and not clicked:
		await _click("notes")
		clicked=true
	else: await _option("notes")
	_check(d.flow=="notes" and paused,id+" evidence book opens")
	_shot(id+"-notes")
	await _key(KEY_ESCAPE)
	_check(d.flow=="journal",id+" close evidence book to map")
	await _key(KEY_TAB)
	_check(d.flow=="play" and d.done==done and not paused,id+" resume from map")

func _reload(id: String, expected_post := -1) -> void:
	_release()
	var key := [d.chapter,d.part,d.done,d.tasks,d.cargo,d.branch,d.plea]
	var previous_post: int = d.post if expected_post<0 else expected_post
	var chapter: int = d.chapter
	await _key(KEY_ESCAPE)
	if not _check(d.flow=="pause",id+" pause"): return
	await _option("menu")
	if not _check(g.phase=="menu" and not d.active,id+" main menu"): return
	await _key(KEY_F5,5)
	_check(d.flow=="shelf" and d.chosen==chapter and d.can_continue(chapter),id+" saved shelf")
	await _key(KEY_ENTER,8)
	_check(d.flow=="play" and [d.chapter,d.part,d.done,d.tasks,d.cargo,d.branch,d.plea]==key and d.post==previous_post,
		id+" resumed with same task bits, cargo and decision")
	_check(p.is_on_floor() and not paused and p.camera.current,id+" resumed in control on solid ground")
	sample_pos = p.position
	_shot(id+"-resume")

func _start() -> void:
	g = load("res://main.tscn").instantiate()
	g._save_file = "user://expedition-v62-test-"+profile+".cfg"
	root.add_child(g)
	p = g.player
	d = g.story
	p.action_performed.connect(_observe)
	await _tick(8)
	_shot("00-main")
	await _key(KEY_F5,6)
	if not _check(d.active and d.flow=="shelf","F5 opens 04 剧情模式"): return
	_shot("00-shelf")
	if start_at>=0:
		if not _check(d.unlocked>=start_at,"requested replay chapter already unlocked on test profile"): return
		for i in 12:
			if d.chosen==start_at: break
			await _key(KEY_RIGHT)
	else:
		if not _check(d.unlocked==0 and d.chosen==0 and not d.can_continue(0),"clean profile begins in prologue"): return
	await _key(KEY_ENTER)
	if start_at>=0 and not cold and d.flow=="play" and d.can_continue(start_at):
		await _key(KEY_ESCAPE)
		await _option("retry")
		await _option("confirm")
		_check(d.done==0 and d.tasks==0 and d.post==0,"chapter replay truly reset")
	if start_at<0 and not _check(d.flow=="talk" and d.chapter==0,"Enter on shelf begins opening dialogue"): return
	if stress and d.flow=="talk":
		var at_line: int = d.line_no
		await _key(KEY_ESCAPE)
		_check(d.flow=="pause" and paused,"pause dialogue")
		await _key(KEY_ESCAPE)
		_check(d.flow=="talk" and d.line_no==at_line,"resume same line")
	await _choices()
	_check(d.flow=="play" and p.camera.current and not paused,"runner has control after opening")
	_shot("00-deck")
	if start_at<0:
		_check(cap_presses<=2 and "林渡" in text_log and ("七号楼" in text_log or "空房" in text_log or "送信" in text_log or "阿栖" in text_log),
			"who and what before first input; no more than two confirms")
		await _journal("00-start")
	if stress:
		await _key(KEY_F1)
		_check(g.phase=="guide" and paused,"F1 suspends gameplay")
		await _key(KEY_ESCAPE)
		await _key(KEY_F2)
		_check(d.flow=="play" and not d.ui.visible,"hide HUD after guide")
		await _key(KEY_F2)
		await _key(KEY_V)
		_check(p.first_person and d.ui.visible,"restore HUD and toggle first person")
		_shot("00-camera")
		await _key(KEY_V)
		_check(not p.first_person,"restore third person")

func _sprint(can_run := true) -> void:
	var desired := can_run and not walk
	_hold(KEY_SHIFT,p.sprint_enabled()!=desired and not keys.get(KEY_SHIFT,false))

func _probe(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from,to,1,[p.get_rid()])
	ray.collide_with_areas = false
	return p.get_world_3d().direct_space_state.intersect_ray(ray)

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x,0.,v.z)

func _release_motion() -> void:
	var current := Engine.get_physics_frames()
	if release_jump>0 and current>=release_jump:
		_hold(KEY_SPACE,false)
		release_jump = 0
	if release_grab>0 and current>=release_grab:
		_hold(KEY_E,false)
		release_grab = 0
	if release_crouch>0 and current>=release_crouch:
		_hold(KEY_C,false)
		release_crouch = 0

func _read_next_surface(forward: Vector3, remaining: float) -> void:
	# A geometry-driven player for the new street graph. Use short real-time
	# rays only, not the designer's jump timings or prerendered trajectories.
	_release_motion()
	var current := Engine.get_physics_frames()
	if p.state=="hang":
		_hold(KEY_E,false)
		if p._hang_time>.12 and not keys.get(KEY_SPACE,false):
			_hold(KEY_SPACE)
			release_jump = current+5
		return
	if p.state in ["climb","vault"]:
		_hold(KEY_E,false)
		if p.state=="vault" and not (d.chapter==6 and d.post==2) and not keys.get(KEY_SPACE,false) and p._recovery_time>.56*p._recovery_length:
			var ahead: Vector3 = p._top_target+forward*(2.21 if walk else 3.27)
			if _probe(ahead+Vector3.UP*.35,ahead-Vector3.UP*1.40).is_empty():
				_hold(KEY_SPACE)
				release_jump = current+12
				if trace: _note("READ short vault landing; link jump")
		return
	if not p.is_on_floor() or p.state=="fall" or remaining<1.1: return
	var speed: float = p.get_speed()
	var here: Vector3 = p.position
	var h := here+Vector3.UP*.38
	var ear := here+Vector3.UP*1.55
	var cast_len := clampf(speed*.165,.94,1.58)
	var wall := _probe(h,h+forward*cast_len)
	var bar := _probe(ear,ear+forward*(cast_len+.28))
	if not wall.is_empty():
		if release_grab<=current and release_crouch<=current:
			_hold(KEY_C,false)
			_hold(KEY_E)
			release_grab = current+17
			if trace: _note("READ ledge")
		return
	if not bar.is_empty() and release_grab<=current:
		_hold(KEY_C)
		release_crouch = current+int(ceil(145./maxf(3.,speed)))
		if trace and p.state not in ["slide","crouch"]: _note("READ bar")
		return
	var watch := here+forward*(clampf(speed*.162,.84,1.68)+margin)
	if _probe(watch+Vector3.UP*.28,watch-Vector3.UP*.70).is_empty() and release_jump<=current and speed>2.9:
		var landing := _probe(watch-Vector3.UP*.70,watch-Vector3.UP*2.42)
		if not landing.is_empty() and remaining<8.5: return
		_hold(KEY_C,false)
		_hold(KEY_SPACE)
		release_jump = current+10
		if trace: _note("READ gap")

func _walk_to(target: Vector3, label: String, speedup := true, blind := false, catch_id := -1) -> bool:
	if failures>0: return false
	_release()
	var original: Vector3 = p.position
	var ray := _flat(target-original)
	var direction := ray.normalized()
	var normal := direction.cross(Vector3.UP)
	var look := atan2(-direction.x,-direction.z)
	var stop := 1.05 if blind else (.39 if not speedup or walk else 1.08)
	var last: Vector3 = p.position
	var stuck := 0
	var did_send := false
	var old_falls: int = d.faults
	if ray.length()>.8: await _turn(look,-.21 if target.y<original.y-1. else -.12)
	if failures>0: return false
	if trace: print("WAY ",label," start=",original," target=",target," yaw=",look)
	for step in 1250:
		if d.flow!="play" and not did_send:
			_check(false,"unexpected interruption during "+label)
			return false
		if d.faults!=old_falls:
			_check(false,"fell on "+label)
			return false
		_sample()
		var goal := target+normal*lane_bias
		var left: Vector3 = _flat(goal-p.position)
		var forward := left.dot(direction)
		var lateral := left.dot(normal)
		if catch_id>=0 and do_early and not did_send and forward<3.66 and d.available<0 and p.is_on_floor():
			did_send = true
			print("EARLY_ENTER ",label," remaining ",forward," v=",p.get_speed())
			_pulse(KEY_ENTER)
		if did_send and d.flow!="play":
			_release()
			return true
		if forward<=stop and absf(lateral)<1.3 and absf(p.position.y-target.y)<.78 and p.is_on_floor():
			_release()
			await _tick(17)
			if did_send and not _check(d.flow!="play","buffered Enter before contact at "+label): return false
			if not did_send and _flat(p.position-target).dot(direction)>1.2:
				for i in 36:
					if _flat(p.position-target).dot(direction)<.55: break
					_hold(KEY_S)
					_sprint(false)
					_sample()
					await physics_frame
				_release()
				await _tick(13)
			return _check(_flat(p.position-target).length()<1.92 and absf(p.position.y-target.y)<.87,
				"parkour to "+label+" "+str(p.position))
		var v: float = p.velocity.dot(normal)
		var steering := clampf(lateral*.31-v*.060,-.36,.36)
		if forward<1. and absf(lateral)>1.1: steering = signf(lateral)*1.0
		_gaze(look-steering,-.21 if target.y<p.position.y-1. else -.12)
		_hold(KEY_W,forward>.20)
		_sprint(speedup)
		if not blind: _read_next_surface(direction,forward)
		if trace and step%45==0: print("NAV ",label," ",forward," lateral=",lateral," yaw=",p.yaw)
		if last.distance_to(p.position)<.002: stuck+=1
		else: stuck=0
		if stuck>75:
			_check(false,"stuck on "+label+" goal="+str(target))
			return false
		last = p.position
		await physics_frame
	_check(false,"route timeout "+label+" target="+str(target))
	return false

func _urban_move(to: int, use_early := -1) -> bool:
	if failures>0: return false
	var u = d.stage.urban
	var goal: Vector3 = u.pos(to)
	var caption := "%d.%s"%[d.chapter,str(u.title(to))]
	var success := await _walk_to(goal,caption,_flat(goal-p.position).length()>6.,false,use_early)
	if success:
		route_count+=1
		if to<=6 and d.flow=="play":
			_check(d.post==to,"grounded post "+caption)
		if d.chapter==0 or to>5:
			_shot("street-%02d-%d"%[d.chapter,to])
		if trace: _note("ARRIVAL "+caption)
	return success

func _press_local(id: int, reason: String) -> void:
	if failures>0: return
	if d.flow=="play":
		if not _check(d.available==id and not d.prompt.is_empty(),reason+" actionable at destination"): return
		_shot("prompt-%02d-%d-%d"%[d.chapter,d.part,id])
		await _key(KEY_ENTER)
	elif not _check(do_early and d.flow=="talk" and d.awaiting==id,reason+" pending interaction acknowledged"): return
	await _choices()

func _urban_beat(to: int, index: int, early := false) -> void:
	if not await _urban_move(to,index if early else -1): return
	var old: int = d.done
	await _press_local(index,"speak to "+str(d.stage.urban.title(to)))
	_check(d.done==(old|(1<<index)),"only chosen interview committed")

func _presence(name_fragment: String, expected: bool, geometry := false) -> bool:
	var number := 0
	var matches := 0
	for node in d.stage.place.find_children("*"+name_fragment+"*","CollisionShape3D" if geometry else "MeshInstance3D",true,false):
		number+=1
		if node is CollisionShape3D and node.disabled!=expected: matches+=1
		if node is MeshInstance3D and node.visible==expected: matches+=1
	return _check(number>0 and number==matches, ("solid " if geometry else "visible ")+name_fragment+" = "+str(expected)+" "+str(matches)+"/"+str(number))

func _deliberate_fall() -> void:
	var faults: int = d.faults
	var prev: int = d.post
	var done: int = d.done
	var home: Vector3 = g.checkpoint
	_release()
	await _turn(PI*.5,-.18)
	_hold(KEY_W)
	for j in 330:
		if d.faults>faults: break
		await physics_frame
	_release()
	await _tick(10)
	if not _check(d.faults==faults+1 and d.done==done and d.post==prev and p.position.distance_to(home)<.65,"deliberate missed landing returns without free progress"): return
	expected_falls+=1
	total_falls+=int(d.faults)-faults
	await _key(KEY_R)
	_check(d.faults==faults+1 and d.done==done and d.post==prev,"manual return does not count a fall")
	sample_pos = p.position

func _prologue() -> void:
	if not _check(d.mission_is_urban(),"new 3D prologue in place"): return
	if not await _urban_move(1): return
	await _urban_beat(2,0,true)
	if failures>0: return
	if not await _urban_move(3): return
	await _urban_beat(4,1,true)
	if failures>0: return
	_check(d.done==3 and d.tasks==0,"letter accepted; no free proof or delivery")
	if stress:
		await _deliberate_fall()
		await _reload("00-letter")
	if not await _urban_move(5): return
	if not await _urban_move(6): return
	await _press_local(d.ACT_DROP_LETTER,"deliver letter at real window")
	if not _check(d.flow=="play" and d.done==3 and d.tasks&1,"window and dossier are distinct actions"): return
	_presence("Cue_Posted",true)
	if stress: await _reload("00-posted")
	if not await _urban_move(7): return
	await _press_local(d.ACT_READ_LEDGER,"read board after posting")
	_check(d.flow=="finish" and d.unlocked>=1 and "林苒" in text_log,"found sister's name and unlocked investigation")

func _investigation() -> void:
	if not _check(d.mission_is_urban(),"open investigation in place"): return
	var first := 5 if east else 1
	var last := 1 if east else 5
	var a := 2 if east else 0
	var b := 0 if east else 2
	if stress:
		if not await _urban_move(6): return
		_check(d.done==0 and d.available!=82,"repair shop cannot skip testimony")
		if not await _urban_move(0): return
	await _key(KEY_TAB)
	await _option("pin"+str(a))
	if not _check(d.flow=="play" and d.pinned==a and d.mission_target().distance_to(d.stage.urban.pos(first))<.7,"map pin chooses the other side of town"): return
	var shortcut: Array = [first,6]
	var cue := "Cue_EastWay" if east else "Cue_WestWay"
	_check(not d.mission_edges().has(shortcut),"shortcut is not active before helping the witness")
	_presence(cue,false)
	_presence(cue,false,true)
	await _urban_beat(first,a,true)
	if failures>0: return
	_check(d.mission_edges().has(shortcut),"map gains the actual shortcut")
	_presence(cue,true)
	_presence(cue,true,true)
	if stress: await _reload("01-testimony")
	if not await _urban_move(4 if east else 2): return
	await _urban_beat(3,1)
	if failures>0: return
	if not await _urban_move(2 if east else 4): return
	await _urban_beat(last,b)
	if failures>0: return
	_check(d.done==7 and d.mission_edges().has([last,6]),"three interviews and return path ready")
	await _journal("01-before-return")
	if not await _urban_move(6): return
	await _press_local(82,"return to Xu Yao")
	_check(d.flow=="finish" and d.unlocked>=2,"testimony delivered by physical shortcut")

func _favors() -> void:
	if not _check(d.mission_is_urban(),"open favors in north bank"): return
	await _journal("06-tasks")
	if not minimal:
		if not await _urban_move(2): return
		_check(d.available!=1,"cannot hand over a sign before retrieval")
		if not await _urban_move(7): return
		await _press_local(d.ACT_RETRIEVE_SIGN,"take old sign")
		_check(d.tasks&1 and d.done==0,"pickup does not finish delivery")
		_presence("Cue_Sign",false)
		if stress: await _reload("06-sign")
		await _urban_beat(2,1)
		if not await _urban_move(5): return
		if not await _urban_move(8): return
		await _press_local(d.ACT_RETRIEVE_KITE,"recover kite")
		_presence("Cue_Kite",false)
		await _urban_beat(5,4)
		if failures>0: return
		await _urban_beat(3,2)
		if not await _urban_move(0): return
		await _urban_beat(1,0)
		if failures>0: return
		await _urban_beat(4,3)
		_check(d.done==31 and d.meal==d.Meal.HOT,"all five errands, soup still hot")
		if stress:
			await _key(KEY_R)
			_check(d.meal==d.Meal.COOL,"recovery cools lunch, not a mission dead end")
	else:
		if not await _urban_move(3): return
	if not await _urban_move(6): return
	if not minimal:
		_check(d.meal==(d.Meal.REHEATED if stress else d.Meal.FRESH),"lunch arrival has the intended consequence")
	await _press_local(82,"leave the market")
	_check(d.flow=="finish" and d.favors==(0 if minimal else 31),"optional requests can be completed or declined")

func _rescue() -> void:
	if not _check(d.mission_is_urban(),"shipyard rescue in place"): return
	await _journal("07-before")
	if minimal:
		if not await _urban_move(5): return
	else:
		if not await _urban_move(1): return
		_check(d.available!=0,"dark landing needs power before escort")
		if not await _urban_move(2): return
		await _press_local(d.ACT_WEST_POWER,"light the west stairs")
		_check(d.tasks&1 and d.done==0,"power alone does not rescue anyone")
		_presence("Cue_Lit",true)
		_presence("Cue_Dark",false)
		await _urban_beat(1,0)
		if not await _urban_move(2): return
		_check(not d.stage.cast[92].visible and d.stage.cast[94].visible,"father not yet with daughter")
		if not await _urban_move(7): return
		await _press_local(d.ACT_LOOKOUT,"find father from high lookout")
		_check(d.tasks==3 and d.stage.cast[92].visible and not d.stage.cast[94].visible,"pair has been located")
		if stress: await _reload("07-lookout")
		await _urban_beat(5,2)
		if failures>0: return
		if not await _urban_move(4): return
		await _urban_beat(3,1)
		if failures>0: return
		if not await _urban_move(4): return
		_check(d.done==7,"all households reached")
	if not await _urban_move(6): return
	await _press_local(82,"radio from shipyard")
	_check(d.part==1 and d.flow=="play" and d.branch==int(east) and not d.cargo,"rescue choice changes next handoff")

func _plan_road(upper: bool) -> void:
	var use_setpieces: bool = (d.chapter in [2,5] or (d.chapter==3 and d.part==0)) and not d.wander
	arc = d.setpieces.route_path(upper) if use_setpieces else d.stage.route_path(upper)
	cursor = 0
	var progress: float = -p.position.z
	while cursor<arc.size() and float(arc[cursor][0])<progress-.2: cursor+=1
	if trace: print("ROAD ",d.chapter,".",d.part," upper=",upper," start=",progress," marks=",arc)

func _travel_x(progress: float) -> float:
	var j := 1
	while j<arc.size()-1 and arc[j][0]<progress: j+=1
	var a: Array = arc[j-1]
	var b: Array = arc[j]
	var frac := clampf((progress-float(a[0]))/maxf(.01,float(b[0])-float(a[0])),0.,1.)
	return lerpf(a[1],b[1],frac)+lane_bias

func _marker(note: String, progress: float, skip_jump := false) -> void:
	if trace and not note.is_empty(): _note("LINE "+note)
	var now := Engine.get_physics_frames()
	match note:
		"jump":
			_hold(KEY_C,false)
			_hold(KEY_SPACE,false)
			if not skip_jump:
				_hold(KEY_SPACE)
				release_jump=now+6
		"glide","fly":
			_hold(KEY_C,false)
			if not skip_jump:
				_hold(KEY_SPACE)
				release_jump=0
		"release":
			_hold(KEY_SPACE,false)
			release_jump=0
		"climb","vault","grab":
			_hold(KEY_C,false)
			_hold(KEY_E)
			release_grab=now+(34 if walk else 22)
		"slide","roll","crouch":
			_hold(KEY_C)
			release_crouch=now+(44 if walk else 28)
		"hook","pull","gear":
			if d.stage.bridge_down and not skip_jump:
				_pulse(KEY_G)
				_hold(KEY_SPACE)
				release_jump=0
				hook_used=hook_used or d.stage.reel>0.
		"", "run": pass
		_: _check(false,"unexpected movement marker '%s' at %.1fm"%[note,progress])

func _line_step(z: float, skip_jump := false) -> void:
	_release_motion()
	_hold(KEY_W)
	_sprint()
	var dx: float = _travel_x(z+maxf(0.,-p.velocity.z)*.089)-p.position.x-p.velocity.x*.086
	_hold(KEY_A,dx<-.165)
	_hold(KEY_D,dx>.165)
	while cursor<arc.size() and z>=float(arc[cursor][0])+margin-.02:
		var record: Array=arc[cursor]
		cursor+=1
		_marker(str(record[3]),z,skip_jump)
	if p.state=="hang" and p._hang_time>.115:
		_hold(KEY_E,false)
		if not keys.get(KEY_SPACE,false):
			_hold(KEY_SPACE)
			release_jump=Engine.get_physics_frames()+5
	if p.state in ["climb","vault"]: _hold(KEY_E,false)

func _line_to(limit: float, upper: bool, force_miss := false, cancel_race := false) -> bool:
	_release()
	if failures>0: return false
	await _turn(0.)
	_plan_road(upper)
	if arc.size()<2: return _check(false,"missing physical line data")
	var stop := .45 if walk else 1.01
	var last_z: float = -p.position.z
	var blocked := 0
	var initial_falls: int = d.faults
	var start := Engine.get_physics_frames()
	var last_counter := -1
	for i in 5400:
		if failures>0: break
		if d.faults!=initial_falls:
			_release()
			await _tick(15)
			if force_miss:
				expected_falls+=1
				total_falls+=int(d.faults)-initial_falls
				return _check(d.post==5 and d.cargo and d.faults==initial_falls+1,
					"falling at the bridge retains the package and radio pier")
			return _check(false,"unexpected fall on main route before %.1fm"%limit)
		if d.flow!="play":
			_release()
			if trace: _note("LINE DIALOGUE")
			return true
		var z: float = -p.position.z
		if cancel_race and d.race_live and z>108.:
			_release()
			await _key(KEY_R,6)
			return _check(d.race==0. and d.post==2 and not d.race_live and d.done==3,
				"R aborts only the current race; no new best")
		if z>=limit-stop and p.is_on_floor():
			_release()
			await _tick(17)
			return _check(not force_miss and p.position.y>-.5 and d.faults==initial_falls,"physical stop near %.1fm at "%limit+str(p.position))
		_sample()
		if d.chapter in [2,3] and d.part==0:
			var count: int = d.setpieces.count_now()
			if count!=last_counter:
				print("SETPIECE chapter=",d.chapter," count=",count," z=",z," lifts=",d.setpieces.lifts)
				last_counter=count
				voice_counts[d.chapter-2]=maxi(voice_counts[d.chapter-2],count)
				if count>0: _shot("bonus-%02d-%d"%[d.chapter,count])
		if d.chapter==2 and d.race_live and z>92. and z<111. and p.state=="jump": _shot("02-race")
		if d.chapter==5 and d.done==3 and z>=129.: _shot("05-platform")
		if d.chapter==7 and z>214. and d.stage.reel>0.: _shot("07-cable")
		if (absf(z-last_z)<.002 and p.state not in ["hang","climb","vault"]): blocked+=1
		else: blocked=0
		if blocked>92 or z>248.:
			print("MARKS ",arc.slice(maxi(0,cursor-3),cursor+3))
			_check(false,"no progress on course before "+str(limit))
			break
		last_z=z
		_line_step(z,force_miss and z>204.)
		await physics_frame
	_release()
	if failures==0: _check(false,"line guard "+str(Engine.get_physics_frames()-start))
	return false

func _local_at(point: Vector3, id: int, what: String) -> void:
	if failures>0: return
	if not await _walk_to(point,what,false,true): return
	await _press_local(id,what)

func _mission_line() -> void:
	var ch: int=d.chapter
	var tried_retry := false
	var retaped := false
	var rain_reload := false

	var part: int=d.part
	if ch in [4,5,8]: await _journal("chapter-%02d"%ch)
	for op in 26:
		if failures>0 or d.flow=="finish": break
		if d.flow!="play":
			await _choices()
			continue
		if d.part!=part:
			part = d.part
			_note("NEW LEG")
		if ch==2 and d.done==3 and stress and not tried_retry:
			if not await _line_to(242.,fast,false,true):return
			tried_retry=true
			continue
		if ch==4 and d.done in [0,1,3]:
			var gate: int = d.target_slot
			if not await _line_to(40.*gate,fast): return
			if d.flow!="play": _check(false,"drawer unexpectedly opened itself");return
			var target: Vector3 = d.mission_target()
			await _local_at(target,d.ACT_ARCHIVE,"archive drawer "+str(gate))
			if failures>0: return
			if stress and d.done==3: await _reload("04-two-files")
			continue
		if ch==4 and d.done==15:
			if stress and not rain_reload:
				await _reload("04-after-office")
				rain_reload=true
			var phone: Vector3 = d.SHELTERS[int(east)]
			if not await _line_to(240. if east else 200.,fast): return
			await _local_at(phone,d.ACT_SHELTER,"call from rain shelter")
			continue
		if ch==5 and d.done==3 and not retaped:
			_check(-p.position.z<138.,"a playable platform remains after the tape")
			if stress: await _reload("05-platform")
			retaped=true
		if ch==8 and d.done==1:
			if not await _line_to(240.,fast): return
			await _local_at(d.mission_target(),d.ACT_DAWN_LETTER,"write letter to sister")
			continue
		if not await _line_to(246.,fast): return
		if d.flow=="play":
			_check(false,"no chapter event at end of district")
			break
		if ch==2 and d.awaiting==2:
			chase_record=d.race_last
			_check(chase_record>0. and d.race_best>0.,"clock recorded a real race")
		if ch==3 and d.part==0 and d.flow=="talk": _shot("03-sea")
		await _choices()
	if failures==0:
		_check(d.flow=="finish","chapter "+str(ch)+" reaches complete screen")
		if ch==4: _check(evidence==[0,1,2],"three archives matched by hand")
		if ch==5: _check(retaped,"station walk was not skipped")
		if ch==8: _check(d.plea==statement,"statement persisted until end of hearing")

func _storm() -> void:
	if failures>0: return
	hook_used=false
	glide_used=false
	var side := 1. if east else -1.
	var slot := 3 if east else 2
	var dist := slot*40.
	if stress:
		if not await _line_to(dist+8.9,not east):return
		_check(not d.cargo,"cannot collect alternate package")
		_release()
		await _key(KEY_TAB,4)
		await _option("visit"+str(slot))
		if not _check(d.flow=="play" and d.post==slot and not d.cargo,"return to a physically visited, missed handoff"): return
	else:
		if not await _line_to(dist,east):return
	if not await _walk_to(Vector3(side*3.12,0.,-dist),"handoff",false,true):return
	if not d.cargo:
		await _press_local(84,"collect selected cargo")
	if not _check(d.cargo,"picked up the chosen package"): return
	if stress: await _reload("07-cargo")
	if not late_radio:
		if not await _line_to(200.,east): return
		await _local_at(d.STORM_REPEATER,d.ACT_STORM_REPORT,"report at east radio")
		if not _check(d._via_storm_radio and d.cargo and d.stage.bridge_down,"report does not solve the crossing"):return
		if stress:
			await _reload("07-reported")
			_check(d._via_storm_radio and not d.assisted,"radio report survives reload")
			if not await _line_to(235.,east,true): return
			await _local_at(d.STORM_FALLBACK,83,"request gangway on the west side")
			if not _check(d.assisted and not d.stage.bridge_down,"visible and physical rescue gangway"): return
			await _reload("07-gangway")
			_check(d.assisted and not d.stage.bridge_down,"gangway persists across restart")
	if not await _line_to(240.,east): return
	if late_radio:
		await _local_at(d.STORM_LOBBY,d.ACT_STORM_REPORT,"report after crossing")
		_check(d._via_storm_radio and d.flow=="play" and d.cargo,"late report remains available")
	await _local_at(d.STORM_LOBBY,d.ACT_STORM_DELIVER,"handoff to the shelter")
	_check(d.flow=="finish" and d.branch==int(east) and d.saved_residents==(0 if minimal else 7),"rescue consequences retained")
	if not stress: _check(hook_used and glide_used,"crossing used physical cable and glider")

func _safe_exit() -> void:
	_release()
	for i in 10:
		if not d.active: break
		if d.flow=="pause": await _option("menu")
		else: await _key(KEY_ESCAPE)
	await _tick(14)
	_check(g.phase=="menu" and not d.active,"keyboard exits to original menu")

func _verify() -> void:
	if failures>0: return
	_check(total_falls==expected_falls,"only planned failures occurred")
	if stop_at>=4 and start_at<0: _check(papers.size()==6,"all six tangible records presented")
	if stop_at>=3 and start_at<0 and fast: _check(voice_counts==[3,3],"all three wind crests and salt recordings collected")
	if stop_at>=1 and start_at<0: _check("林苒" in text_log and "许遥" in text_log,"people named in played story")
	if stop_at>=7 and start_at<0:
		_check(d.saved_residents==(0 if minimal else 7) and d.favors==(0 if minimal else 31),"optional choices persisted")
		_check(d.branch==int(east),"north/east handoff retained")
	if stop_at>=8: _check(d.plea==statement,"hearing decision retained")
	if stop_at>=9 and start_at<0:
		_check("馆藏" in text_log and d.AMENDMENTS[statement] in text_log,"epilogue reflects both decisions")
		_check(log_actions.get("起跳",0)>15 and log_actions.get("攀上屋顶",0)>0 and log_actions.get("撑跃",0)>0,"real jumps, climbs and vaults, not scene skipping")
		_check(d.unlocked==10,"post-game travel open")
		_shot("09-closure")
		await _key(KEY_ENTER)
		await _choices()
		_check(d.wander and d.flow=="play","post-game is playable")
		await _journal("10-free")
		_shot("10-autumn")

func _execute() -> void:
	_opts()
	if not _check(DisplayServer.get_name()!="headless","windowed native display required for real mouse turning"): quit(2);return
	await _start()
	if failures==0:
		for chapter in range(d.chapter,stop_at+1):
			if chapter!=d.chapter or d.flow=="finish":
				await _key(KEY_ENTER,5)
				await _choices()
			if not _check(d.flow=="play" and d.chapter==chapter,"chapter "+str(chapter)+" begins in control"): break
			var before := Engine.get_physics_frames()
			var prior_move := meters
			var prior_falls := total_falls
			scene_order.append(chapter)
			match chapter:
				0: await _prologue()
				1: await _investigation()
				6: await _favors()
				7:
					await _rescue()
					await _storm()
				_: await _mission_line()
			if failures>0: break
			_check(d.flow=="finish" and d.unlocked>=chapter+1,"completed chapter "+str(chapter))
			print("CHAPTER ",chapter," move_m=",snappedf(meters-prior_move,.1)," ticks=",Engine.get_physics_frames()-before," branch=",d.branch," checkpoints=",route_count," mistakes=",total_falls-prior_falls)
			_shot("end-%02d"%chapter)
			if failures>0: break
	if failures>0: _shot("error")
	else: await _verify()
	await _safe_exit()
	if failures==0 and stop_at>=7:
		await _key(KEY_F5,4)
		_check(d.unlocked>=stop_at+1 and d.branch==int(east),"re-enter after final save")
		if stop_at>=8: _check(d.plea==statement,"statement survived F5 reload")
		await _key(KEY_ESCAPE)
		await _tick(10)
	print("EXPEDITION ok=",failures==0," tests=",checks," failures=",failures," meters=",snappedf(meters,.1)," chapters=",scene_order," tasks=",route_count," controlled_ticks=",moving_secs," fall_total=",total_falls," planned_falls=",expected_falls," vents_and_signals=",voice_counts," best_race=",d.race_best," lunch=",d.meal_best," actions=",log_actions)
	g.queue_free()
	# Let the asynchronous dummy audio mixer retire the last footstep voices
	# even when the simulation is running much faster than the sound device.
	for i in 8:
		await process_frame
		OS.delay_msec(14)
	quit(1 if failures>0 else 0)
