extends "res://tests/v64_journal.gd"
## Exercise actual viewport resizes and the single global F11 handler with a
## live map, then the application's focus-loss signal during a timed delivery.
## Native X11 is required for the window mode/resize checks.
func _run() -> void:
	if DisplayServer.get_name()=="headless":
		print("V64_WINDOW_JOURNAL requires a windowed renderer")
		quit(2)
		return
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-window-journal-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(12)
	await _tap(KEY_F5)
	s = g.story
	_check(s.flow=="shelf","F5 opens district shelf")
	s.travel(0)
	for _i in 480:
		if s.flow=="play": break
		await _step(1)
	_check(s.flow=="play","physical district started")
	if s.flow!="play":
		quit(1)
		return
	await _tap(KEY_TAB)
	var map: Control = s.ui.paper_atlas
	_check(is_instance_valid(map),"actual journal opens")
	if not is_instance_valid(map):
		quit(1)
		return
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_ENTER
	ctrl.physical_keycode = KEY_ENTER
	ctrl.ctrl_pressed = true
	ctrl.pressed = true
	root.push_input(ctrl,true)
	ctrl = ctrl.duplicate()
	ctrl.pressed = false
	root.push_input(ctrl,true)
	await _step(3)
	_check(map.has_focus(),"map keeps keyboard input")
	var cursor: Vector2 = map.key_position
	var settings_open_before: bool = g.settings_open()
	# Keep the map, canvas compositor and X11 resize native. Machines running
	# concurrent QA can avoid allocating a series of 3D buffers in this
	# particular UI fixture without changing anything in production.
	var ui_only := OS.get_environment("ROOFLINE_WINDOW_UI_ONLY")=="1"
	if ui_only: root.disable_3d = true
	for target in [Vector2i(960,540),Vector2i(800,600),Vector2i(1180,460),Vector2i(720,405)]:
		root.size = target
		await _step(14)
		dimensions = root.size.x
		_check(root.size==target,"window actually resized to "+str(target))
		_bounds("resized journal "+str(target))
		_check(s.flow=="journal" and paused and map==s.ui.paper_atlas,"resize does not replace journal")
		_check(map.has_focus() and map.key_position==cursor and map.unproject(map.project(cursor)).distance_to(cursor)<.01,"resize preserves the focused world point")
	_check(g.settings_open()==settings_open_before,"no settings modal unexpectedly opened")
	var scene_at: Vector3 = s.p.global_position
	await _tap(KEY_F11)
	await _step(16)
	_check(g.settings.graphics.window_index()==1,"F11 enters borderless only once from the map")
	_check(s.flow=="journal" and map.has_focus() and map.key_position==cursor and s.p.global_position==scene_at,"F11 preserves paused world, focus and pin")
	await _tap(KEY_F11)
	await _step(16)
	_check(g.settings.graphics.window_index()==0,"F11 returns to windowed only once")
	_bounds("map after fullscreen round-trip")
	if ui_only: root.disable_3d = false
	await _tap(KEY_TAB)
	_check(s.flow=="play" and not paused,"Tab resumes directly after window changes")
	# Put the runner next to a real parcel and submit E; all task and timer
	# transitions after this positioning are production code.
	var at: Vector3 = s.stage.anchors.optional_a
	var found := false
	for direction in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		s.p.respawn(at+direction*.69+Vector3.UP*.14,-direction)
		for _i in 10: await physics_frame
		if s._nearest(s.p.global_position)=="optional_a":
			found = true
			break
	_check(found,"feet near a physical parcel")
	if found: await _tap(KEY_E)
	_check(s.flow=="dialog" and s.marks[0][1]==9,"real E input accepts the parcel")
	if s.flow=="dialog": await _tap(KEY_ESCAPE)
	for _i in 14: await physics_frame
	_check(s.clocks[0][1]>.15,"parcel timer was running before losing focus")
	var probe := OS.get_environment("ROOFLINE_X11_FOCUS_PROBE")
	if probe.is_empty():
		root.focus_exited.emit()
	else:
		var id := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		var focus_count := [0]
		root.focus_exited.connect(func(): focus_count[0] += 1,CONNECT_ONE_SHOT)
		var py := OS.get_environment("ROOFLINE_FOCUS_PYTHON")
		var process := OS.create_process("python3" if py.is_empty() else py,[probe,str(id)])
		_check(process>0,"started isolated X11 focus transfer")
		var until := Time.get_ticks_msec()+5500
		while s.flow=="play" and Time.get_ticks_msec()<until: await process_frame
		_check(focus_count[0]==1 and s.flow=="pause","the OS focus transfer emitted Window.focus_exited")
	await _step(10)
	_check(s.flow=="pause" and paused and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"focus-loss signal pauses play and releases mouse")
	var before: Vector3 = s.p.global_position
	var before_clock: Array = s.clocks[0].duplicate()
	for _i in 16: await physics_frame
	_check(s.p.global_position==before and s.clocks[0]==before_clock,"no world movement or elapsed-time delta when unfocused")
	await _tap(KEY_TAB)
	_check(s.flow=="journal" and paused,"map can still be opened from focus-loss pause")
	await _tap(KEY_TAB)
	_check(s.flow=="play" and not paused,"explicit input resumes after focus loss")
	g.call("_show_menu")
	await RenderingServer.frame_post_draw
	g.queue_free()
	await _step(5)
	print("V64_WINDOW_JOURNAL %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
