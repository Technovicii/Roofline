extends "res://tests/v64_atlas_sessions.gd"
## Safe return is independent of mission completion or a magic map coordinate.
## Seed real locations for this fixture, then let physics certify them.
func _run() -> void:
	g = load("res://main.tscn").instantiate()
	var native_probe := OS.get_environment("ROOFLINE_NATIVE_CLOSE_PROBE")
	var isolated := OS.get_environment("ROOFLINE_NATIVE_CLOSE_SAVE")
	g.set("_save_file",isolated if not native_probe.is_empty() and isolated.is_absolute_path() else "user://v64-footholds-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(10)
	await _tap(KEY_F5)
	s = g.story
	await side(0)
	await _step(38)
	var origin: Vector3 = s.stage.anchors.spawn
	var away := Vector3.INF
	for panel: Dictionary in s.stage.atlas:
		var corner: Vector2 = (panel.a+panel.b)*.5
		var at := Vector3(corner.x,float(panel.level),corner.y)
		if at.y>=4. and at.distance_to(origin)>25. and s._safe_footprint(at):
			away = at
			break
	_check(away.is_finite(),"choose a distant upper floor certified by staged collision")
	if not away.is_finite():
		quit(1)
		return
	s.p.respawn(s.stage.ground(away),Vector3.RIGHT)
	await _step(87)
	_check(s.p.is_on_floor() and s._stable.distance_to(away)<.3,"actual standing motor establishes upper foothold")
	var expected := Vector3(s._stable)
	var plot: Array = s.marks.duplicate(true)
	s._persist()
	var at_last_note := ConfigFile.new()
	var read := at_last_note.load(s.path)==OK
	var authored: Vector3 = at_last_note.get_value("district_0","foothold",Vector3.INF)
	_check(read and authored.distance_to(expected)<.1,"ordinary progress saves include the actual stable floor")
	await side(1)
	var noted: Vector3 = s._local_spawns.get(0,Vector3.INF)
	_check(noted.distance_to(expected)<.1,"switching away writes the certified foothold")
	await side(0)
	_check(s.p.global_position.distance_to(expected)<.5,"round-trip travel uses safe foothold, not district arrival")
	_check(absf(wrapf(float(s.p.yaw)+PI*.5,-PI,PI))<.08,"round-trip heading restored")
	g.call("_show_menu")
	await _tap(KEY_F5)
	await _step(7)
	var resume_button: Button
	for child in s.ui.screen.find_children("*","Button",true,false):
		var candidate := child as Button
		if candidate.text.begins_with("继续探索"): resume_button = candidate
	_check(is_instance_valid(resume_button) and resume_button.has_focus() and not resume_button.tooltip_text.is_empty(),"new F5 shelf explicitly focuses the saved foothold action")
	await _tap(KEY_ENTER)
	for _i in 420:
		if s.flow=="play": break
		await _step(1)
	_check(s.flow=="play" and s.current==0,"the focused action resumes via Enter, not a direct script call")
	_check(s.p.global_position.distance_to(expected)<.5 and s.marks==plot,"menu reopen restores on-disk foothold and doesn't touch story")
	# Put a validly typed, in-range but unsupported point in a different
	# district. A persisted value does not by itself certify a landing.
	s._local_spawns[1] = Vector3(0.,76.,0.)
	s._local_headings[1] = Vector3.RIGHT
	s._persist()
	await side(1)
	var entry: Vector3 = s.stage.anchors.spawn
	var corrected: Vector3 = s._local_spawns.get(1,entry)
	_check(s.p.global_position.distance_to(entry)<1.25 and corrected.distance_to(entry)<1.25,"unsupported saved point falls back to the actual entrance")
	await side(0)
	_check(s.p.global_position.distance_to(expected)<.5,"invalid point in another district cannot replace safe location")
	await side(1)
	s.show_shelf()
	s.travel(0)
	for _i in 420:
		if s.p.process_mode==Node.PROCESS_MODE_DISABLED: break
		await process_frame
	var cancellable: bool = s.flow=="loading" and s.p.process_mode==Node.PROCESS_MODE_DISABLED
	_check(cancellable,"foothold validation still owns the loading curtain")
	if cancellable:
		await _tap(KEY_ESCAPE)
		_check(not s.active and g.phase=="menu" and s.p.process_mode==Node.PROCESS_MODE_PAUSABLE,
			"Escape during collision sync restores title and original motor")
		await _tap(KEY_F5)
		await side(0)
		_check(s.p.global_position.distance_to(expected)<.5,"canceled return does not corrupt last foothold")
	# Cubes/turnstiles are not saved mid-air. Moving the fixture here is
	# deliberate: the next application's window close must use the stable
	# coordinates, not the airborne transform.
	s.p.respawn(expected+Vector3.UP*12.,Vector3.BACK)
	if not native_probe.is_empty() and isolated.is_absolute_path() and DisplayServer.get_name().to_lower()=="x11":
		# Clear the prior foothold in the on-disk primary first so the
		# launcher can prove the real OS event actually rewrote it.
		var prior := ConfigFile.new()
		var path: String = s.path
		var ready := prior.load(path)==OK
		if ready:
			prior.erase_section_key("district_0","foothold")
			prior.erase_section_key("district_0","foothold_look")
			ready = prior.save(path)==OK
		var reply := FileAccess.open(isolated+".expected.json",FileAccess.WRITE)
		if ready and is_instance_valid(reply) and not failed:
			reply.store_string(JSON.stringify({"profile":path,"feet":[expected.x,expected.y,expected.z],"look":[1.,0.,0.]}))
			reply.close()
			var outcome: Array = []
			var target := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
			if OS.get_environment("ROOFLINE_NATIVE_CURTAIN")=="1":
				# The system event is queued before yielding to the drawing
				# frames. It is not an injected Godot signal.
				s.travel(1)
				_check(s.flow=="loading" and s.stage.location==0,"system close occurs with the source still behind the curtain")
			var queued := OS.execute("python3",[native_probe,str(target)],outcome,true)
			_check(queued==0,"native X11 close dispatched to the isolated game window")
			if not outcome.is_empty(): print(outcome[0])
			print("V64_NATIVE_CLOSE_ARMED checks=",checks," failures=",failed)
			if queued==0:
				# Do not leave a suspended GDScript function or SceneTreeTimer
				# behind when the actual system close tears the tree down.
				var fallback := Timer.new()
				fallback.process_mode = Node.PROCESS_MODE_ALWAYS
				fallback.one_shot = true
				fallback.timeout.connect(quit.bind(1))
				root.add_child(fallback)
				fallback.start(1.5) # Real close should have exited first.
				return
	root.close_requested.emit()
	var record := ConfigFile.new()
	var stored := record.load(s.path)==OK
	var restart: Vector3 = record.get_value("district_0","foothold",Vector3.INF)
	var look: Vector3 = record.get_value("district_0","foothold_look",Vector3.INF)
	_check(stored and restart.distance_to(expected)<.5,"window-close persists last safe floor, not the current airborne pose")
	_check(look.distance_to(Vector3.RIGHT)<.08,"airborne view cannot overwrite last safe heading")
	print("V64_DISTRICT_FOOTHOLDS checks=",checks," failures=",failed)
	quit(int(failed>0))
