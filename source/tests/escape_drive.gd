extends SceneTree
## Real-axis continuous endurance test. Does not write the position, yaw,
## velocity, input actions, delta, drone cost, inventory or scoring state.
const Route = preload("res://game/escape/route.gd")
var game
var d
var p
var failed := 0
var held := {}
var goal := 1800.
var route := 428710
var gale := false
var premium := false
var gallery := ""
var late_gallery := ""
var early_window := 0.
var delay_action := ""
var delay_ticks := 0
var marker_tick := -1
var marker_metres := 0.
var press_metres := 0.
var physical_peak := 0.
var instantaneous_peak := 0.
var sprint_trace := []
var first_person := false
var eye_previous := 0.
var eye_step := 0.
var readout_peak := 0.
var capped_time := 0.
var first_arm := 9.
var next_landmark := 1000
var max_run := 0.
var traces := []
var shields := 0
var warning := 0.
var had_shield := false
var misses := ""
var missed_at := -1.
var lane_delay := 0.
var km := 1000.
var km_clear := 0
var km_time := 0.
var km_bins := []
var captures := {}
var actions := {}
var seen := {}
var last := -1
var verbose := false

func _initialize() -> void:
	call_deferred("_test")

func _key(k: Key,on: bool) -> void:
	if held.get(k,false)==on: return
	held[k] = on
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _check(ok: bool,label: String) -> bool:
	if not ok:
		failed += 1
		printerr("FAIL ",label)
	return ok

func _shot(label: String,late := false) -> void:
	var path := late_gallery if late else gallery
	if path=="" or captures.has(label): return
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img := root.get_texture().get_image()
	_check(img!=null and not img.is_empty() and img.save_png(path.path_join(label+".png"))==OK,"save "+label)
	captures[label] = true

func _test() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--escape-shots=") and DisplayServer.get_name()!="headless":
			gallery = arg.get_slice("=",1)
			if not gallery.is_absolute_path() or DirAccess.make_dir_recursive_absolute(gallery)!=OK:
				quit(1)
				return
		elif arg.begins_with("--late-shots=") and DisplayServer.get_name()!="headless":
			late_gallery = arg.get_slice("=",1)
			if not late_gallery.is_absolute_path() or DirAccess.make_dir_recursive_absolute(late_gallery)!=OK:
				quit(1)
				return
		elif arg.begins_with("--early="): early_window = clampf(float(arg.get_slice("=",1)),-.6,.6)
		elif arg.begins_with("--late-action="): delay_action = arg.get_slice("=",1)
		elif arg.begins_with("--delay-ms="): delay_ticks = clampi(roundi(float(arg.get_slice("=",1))*.06),0,24)
		elif arg.begins_with("--miss="): misses = arg.get_slice("=",1)
		elif arg.begins_with("--turn-delay="): lane_delay = clampf(float(arg.get_slice("=",1)),0.,.4)
		elif arg.begins_with("--goal="): goal = float(arg.get_slice("=",1))
		elif arg.begins_with("--route="): route = int(arg.get_slice("=",1))
		elif arg=="--gale": gale = true
		elif arg=="--first-person": first_person = true
		elif arg=="--premium": premium = true
		elif arg=="--verbose-test": verbose = true
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://escape-drive-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	d = game.escape
	p = game.player
	_tap(KEY_F9)
	await process_frame
	if not _check(d.active and game.phase=="escape_select","F9 opens escape"):
		quit(1)
		return
	if gale: _tap(KEY_RIGHT)
	if route:
		d.code = route # deterministic fixture, before start only
		d.ui.refresh()
	await process_frame
	_shot("escape-00-brief")
	p.action_performed.connect(func(label): actions[label]=actions.get(label,0)+1)
	_tap(KEY_ENTER)
	await physics_frame
	_check(d.hard==gale and game.phase=="play","start")
	if p.first_person!=first_person:
		_key(KEY_V,true)
		await physics_frame
		await physics_frame
		_key(KEY_V,false)
	_check(p.first_person==first_person,"active camera")
	var count: int = d.stream.get_child_count()
	var dist := 0.
	var frames := 0
	var low := 50.
	var max_speed := 0.
	var aid := false
	while dist<goal and frames<goal*10+200 and game.phase=="play":
		dist = d.stream.base-p.global_position.z
		var n := floori(dist/32)
		var roof = d.stream.current(n)
		if not _check(roof!=null,"runway under runner"): break
		var plan: Dictionary = roof.plan
		if n!=last:
			seen[plan.kind] = true
			last = n
			if verbose: print("Segment ",n," ",plan.kind," ",plan.a," to ",plan.b," x=",p.global_position.x," shield=",d.shield," gap=",d.hunter.gap)
		var local := dist-n*32
		var x: float = plan.a
		var jump := false
		var low_gate := false
		var vault := false
		var kind: String = plan.kind
		if plan.a!=plan.b:
			if local>7+lane_delay*d.pace: x = plan.b
		elif kind.begins_with("fork"):
			if local>=.4 and local<22.95: x = plan.a+plan.side*(3.2 if premium else -3.2)
			if premium: jump = local>12.55-early_window and local<13.25
			else: low_gate = local>=12.5-early_window and local<17.4
		elif kind.begins_with("high"):
			if local>2 and local<18.9: x = plan.a+plan.side*(2.15 if premium else -2.15)
			if premium:
				vault = local>=13.15-early_window and p.state not in ["hang","climb"] and local<14.1
				jump = p.state=="hang"
				if p.state=="hang": _shot("escape-11-hold")
			else: low_gate = local>=13.0-early_window and local<17.8
		elif kind.begins_with("beam"):
			if local<21.26: x = plan.events[0].x
		else:
			for e in plan.events:
				if e.kind=="pass" and local<e.end+.35:
					x = e.x
					break
		for e in plan.events:
			# One late input at speed, timed from the actual painted arrow or
			# shutter foreline. Never adjust a live position, timing or item.
			if marker_tick<0 and e.kind==delay_action and dist>2250. and d.pace>=(23.95 if gale else 19.95):
				var cue: float = e.z-(Route.JUMP_MARK if e.kind=="gap" else 1.81)
				if e.kind=="gap" and kind.begins_with("fork"): cue = 21.45
				if local>=cue and local<cue+.45:
					marker_tick = frames
					marker_metres = dist
			match e.kind:
				"gap": jump = jump or local>=e.z-1.38-early_window and local<e.z-.45
				"vault": vault = vault or local>=e.z-1.85-early_window and local<e.z+.2
				"slide": low_gate = low_gate or local>=e.z-1.92-early_window and local<e.end+.64
		if marker_tick>=0 and frames<=marker_tick+delay_ticks+1:
			var deliver := frames>=marker_tick+delay_ticks
			if delay_action=="gap": jump = deliver
			if delay_action=="slide": low_gate = deliver
			if frames==marker_tick+delay_ticks: press_metres = dist
		if verbose and marker_tick>=0 and frames<marker_tick+20:
			print("CUE +",frames-marker_tick," ",dist," ",p.state," ",p.velocity," wall=",p.is_on_wall()," floor=",p.is_on_floor()," t=",p._escape_scrape," impact=",p._escape_impact," low=",low_gate)
		# Negative controls skip a real keypress, never a physics write.
		# A late shutter hit can spend a shield, but the same low barrier
		# must still stop a runner who never crouches.
		if misses=="shutter" and dist>2100. and (missed_at>=0. or low_gate):
			if missed_at<0.: missed_at = dist
			low_gate = false
		if misses=="drop" and (n==0 or (n==2 and gale)) and jump:
			if missed_at<0.: missed_at = dist
			jump = false
		var offset: float = x-p.global_position.x-p.velocity.x*.058
		_key(KEY_A,offset<-.23)
		_key(KEY_D,offset>.23)
		_key(KEY_SPACE,jump)
		_key(KEY_E,vault)
		_key(KEY_C,low_gate)
		if dist>=44. and dist<=56. and not p.first_person and misses=="":
			first_arm = minf(first_arm,p._arm_distance)
			if eye_previous>0.: eye_step = maxf(eye_step,absf(eye_previous-p.camera.global_position.y))
			eye_previous = p.camera.global_position.y
		if gallery!="":
			if dist>1.7: _shot("escape-01-open")
			if dist>9.: _shot("escape-02-gap")
			if dist>14.7: _shot("escape-03-jump")
			if dist>26 and dist<32:
				_key(KEY_TAB,dist<29.)
				if dist>26.8: _shot("escape-04-behind")
			if dist>39: _shot("escape-05-gate")
			if dist>46.8: _shot("escape-05b-approach")
			if dist>48.8: _shot("escape-05c-tunnel")
			if dist>51.0: _shot("escape-05d-exit")
			if dist>53.6: _shot("escape-05e-recovery")
			if dist>70: _shot("escape-06-vault")
			if dist>102: _shot("escape-07-turn")
			if dist>132: _shot("escape-08-fork")
			if dist>169: _shot("escape-09-beam")
			if dist>280: _shot("escape-10-radio")
		if late_gallery!="":
			if dist>next_landmark+1.1:
				_shot("escape-%04dm"%next_landmark,true)
				next_landmark+=1000
			if dist>1400. and local>1.1 and local<1.8 and kind in ["chicane","weave_gap","beam_vault_slide","fork_gap","pass_gap_slide","under_shift_gap","thread_shift_slide","thread_shift_gap","pass_vault_pass_gap","pass_slide_pass_vault","fork_under_gap","high_under_vault","weave_slide"]:
				_shot("escape-"+kind,true)
		# Burn the first air step only on a spacious landing. Using it before
		# a late triple should punish poor resource timing, not be a test hack.
		if n==7 and not aid and d.step and p.state=="jump" and p.velocity.y<2.0:
			_tap(KEY_G)
			aid = true
		if d.hunter.alert: warning += 1./60.
		if had_shield and not d.shield: shields += 1
		had_shield = d.shield
		if dist>=km:
			km_bins.append("%d / %.2fs"%[d.clears-km_clear,d.time-km_time])
			km_clear = d.clears
			km_time = d.time
			km += 1000.
		if p.state=="sprint": max_run = maxf(max_run,-p.velocity.z)
		if verbose:
			traces.append("%.2f x=%.2f y=%.3f vx=%.2f vz=%.2f mark=%.2f j=%s c=%s e=%s %s lead=%.2f"%[dist,p.global_position.x,p.global_position.y,p.velocity.x,-p.velocity.z,x,jump,low_gate,vault,p.state,d.hunter.gap])
			if traces.size()>64: traces.pop_front()
		low = minf(low,d.hunter.gap)
		max_speed = maxf(max_speed,d.hunter.speed)
		if misses!="drop" and (d.retries or p.global_position.y<-.9):
			_check(false,"unexpected fall %.3f m at x %.2f/%f state %s tile %s seed %d"%[dist,p.global_position.x,x,p.state,plan.kind,d.code])
			break
		frames += 1
		await physics_frame
		var after: float = d.stream.base-p.global_position.z
		if p.state=="sprint" and misses!="drop":
			var v := (after-dist)*60.
			instantaneous_peak = maxf(instantaneous_peak,v)
			# A sweep may correct about 1 mm on a single contact. Measure
			# forward displacement in complete 100 ms sprint windows as well.
			sprint_trace.append(after)
			if sprint_trace.size()>=7:
				var first: float = sprint_trace.pop_front()
				physical_peak = maxf(physical_peak,(after-first)*10.)
			readout_peak = maxf(readout_peak,d.forward_speed)
			if v>(23.95 if gale else 19.95): capped_time += 1./60.
		else: sprint_trace.clear()
		if misses!="drop" and not _check(absf(after-dist)<.435,"teleport %.2f -> %.2f"%[dist,after]): break
	for k in held.keys(): _key(k,false)
	if misses!="":
		var expect := "坠入楼隙" if misses=="drop" else "巡隼追上了你"
		_check(game.phase=="escape_done" and missed_at>=0. and d.result==expect,"genuine dropped input "+misses)
		if misses=="drop": _check(d.retries==1 and not d.hook,"belay spent only once")
		if misses=="shutter": _check(d.retries==0 and dist>2100. and warning>0.,"late stoppage")
		print("MISSED ",misses," at %.2fm → %.2fm, reason=%s, shield breaks=%d, rescues=%d, failures=%d"%[missed_at,dist,d.result,shields,d.retries,failed])
		if FileAccess.file_exists(d.path): DirAccess.remove_absolute(d.path)
		quit(1 if failed else 0)
		return
	if delay_action!="":
		_check(marker_tick>=0 and press_metres>0.,"late key test actually ran")
		print("LATE %s %d ticks from %.2fm → %.2fm"%[delay_action,delay_ticks,marker_metres,press_metres])
	if goal>=3800.:
		var cap := 24. if gale else 20.
		_check(absf(physical_peak-cap)<.025 and absf(readout_peak-cap)<.05 and absf(max_run-cap)<.01 and instantaneous_peak<cap+.15 and capped_time>6.,"real top speed, sustained motion and live readout")
	print("METRES peak 100ms %.3f m/s, tick %.3f m/s, HUD %.3f m/s, %.2f s at speed"%[physical_peak,instantaneous_peak,readout_peak,capped_time])
	if goal>=55. and first_arm<8.:
		_check(first_arm>3.0,"opening shutter keeps third-person boom, min %.2f m"%first_arm)
		print("CAMERA minimum opening shutter boom %.2f m, max vertical step %.3f m"%[first_arm,eye_step])
	_check(dist>=goal and d.retries==0 and game.phase=="play","goal; d=%.2f / %s, state=%s reason=%s"%[dist,str(goal),game.phase,d.result])
	_check(d.stream.get_child_count()==count and d.stream.pool.size()==12,"bounded roof count")
	_check(d.stream.shifts>=floori((goal-4.)/384.),"origin shift")
	_check(d.clears>goal/38.0-1.,"obstacle credit")
	print("ESCAPE %d %s %.2fm | %.2fs / %d ticks | %d clear / %d rescues | %d pts | min lead %.2fm, max chase %.2fm/s | cells=%d, rebase=%d, max build %dus | %d motifs | %s"%
		[d.code,("storm" if gale else "classic"),dist,d.time,frames,d.clears,d.retries,d.score(),low,max_speed,count,d.stream.shifts,d.stream.max_fill_us,seen.size(),str(actions)])
	if verbose and failed: print("\n".join(traces))
	print("PLAYER peak sprint %.2f m/s | input offset %.2f m | dogleg reaction %.2f s | %d action types | shield breaks %d | warning %.2fs | km splits %s"%[max_run,early_window,lane_delay,actions.size(),shields,warning,str(km_bins)])
	if game.phase=="play":
		_tap(KEY_ESCAPE)
		await process_frame
		_shot("escape-20-pause")
		_tap(KEY_DOWN)
		_tap(KEY_DOWN)
		_tap(KEY_ENTER)
		await process_frame
		_check(game.phase=="escape_done" and d.saved and d.best,"bank")
		_shot("escape-21-result")
		_tap(KEY_ESCAPE)
		_tap(KEY_ESCAPE)
		await process_frame
		_check(not d.active and game.phase=="menu" and game.city.is_inside_tree() and not p._escape_run,"return to menu")
	if FileAccess.file_exists(d.path): DirAccess.remove_absolute(d.path)
	quit(1 if failed else 0)
