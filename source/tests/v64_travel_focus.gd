extends SceneTree
## A focus-loss notification while a district loads must not be lost just
## because the play phase has not started. This also checks input and save
## continuity; the fixture emits Window's signal, not an OS message.
var g: Node
var s: Node
var checks := 0
var failed := 0
var physical_focus_pid := -1

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("OK " if ok else "FAIL ", label)

func _steps(n: int) -> void:
	for i in n: await process_frame

func _tap(code: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await _steps(3)

func _until_arrival() -> void:
	for i in 900:
		if s.flow != "loading": return
		await process_frame

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-travel-focus-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _steps(12)
	s = g.story
	await _tap(KEY_F5)
	_check(s.flow=="shelf", "F5 opens initial shelf")
	var probe := OS.get_environment("ROOFLINE_X11_FOCUS_PROBE")
	var focus_in_load := [false]
	if not probe.is_empty() and DisplayServer.get_name()!="headless":
		var win := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		var py := OS.get_environment("ROOFLINE_FOCUS_PYTHON")
		root.focus_exited.connect(func(): focus_in_load[0] = s.flow=="loading", CONNECT_ONE_SHOT)
		physical_focus_pid = OS.create_process("python3" if py.is_empty() else py,[probe,str(win)])
		_check(physical_focus_pid>0,"X11 independent focus transfer scheduled")
	s.travel(0)
	_check(s.flow=="loading" and paused, "real transition is under a paused curtain")
	if probe.is_empty(): root.focus_exited.emit()
	await _until_arrival()
	if physical_focus_pid>0:
		_check(focus_in_load[0], "OS focus transfer emitted during the loading phase")
		var until := Time.get_ticks_msec()+4000
		while OS.is_process_running(physical_focus_pid) and Time.get_ticks_msec()<until: await process_frame
	_check(s.flow=="pause" and paused and s.current==0, "focus loss lands at the new district paused")
	if DisplayServer.get_name()!="headless":
		_check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"No mouse capture before explicit resume")
	var last: Vector3 = s.p.global_position
	for _i in 16: await physics_frame
	_check(s.p.global_position==last, "No movement or gravity is processed in the parked scene")
	var c := ConfigFile.new()
	_check(c.load(s.path)==OK and int(c.get_value("story","district",-1))==0, "Completed arrival is saved normally")
	if s.flow=="pause": await _tap(KEY_ESCAPE)
	_check(s.flow=="play" and not paused, "Explicit Escape resumes the interrupted arrival")
	s.travel(1)
	root.focus_exited.emit()
	await _tap(KEY_ESCAPE)
	_check(g.phase=="menu" and not is_instance_valid(s.stage),"Cancel discards the interrupted arrival")
	await _tap(KEY_F5)
	s.travel(2)
	await _until_arrival()
	_check(s.flow=="play" and not paused and s.current==2, "A clean subsequent start does not inherit the pause")
	g.call("_show_menu")
	g.queue_free()
	await _steps(8)
	print("V64_TRAVEL_FOCUS %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
