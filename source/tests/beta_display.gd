extends SceneTree
## Game entry point, real menu actions, isolated config. Run native too with
## "-- --capture-settings /your/output/folder" for two review images.
const Profile = preload("res://game/graphics_profile.gd")
var game
var page
var failed := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, title: String) -> void:
	checks += 1
	if ok:
		print("PASS ",title)
	else:
		failed += 1
		printerr("FAIL ",title)

func _tap(key: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = pressed
		root.push_input(e)

func _click(pos: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = page._panel.get_global_transform_with_canvas() * pos
		root.push_input(event, true)

func _meter() -> void:
	var stats := Profile.FrameMeter.new()
	stats.sample(0)
	_check(stats.read().is_empty(), "no invented initial framerate")
	for i in 20: stats.sample(5000*(i+1))
	stats.sample(150000)
	var result := stats.read()
	_check(result.count==21 and is_equal_approx(result.fps,140.0),"FPS reflects elapsed time, including one long frame")
	_check(is_equal_approx(result.p95,5.0) and is_equal_approx(result.worst,50.0),"long frame visible beside normal P95")
	for i in 7000: stats.sample(150000+(i+1)*4000)
	result = stats.read()
	_check(result.count==500 and result.worst==4.0 and result.fps==250.0,"two-second window retains no expired hitch after ring wrap")
	stats.clear()
	_check(stats.read().is_empty(), "disabling then reopening clears stale frames")
	_check(Profile.cap_for(-1,0,false,239.95)==237 and Profile.cap_for(-1,0,false,144.)==141,"VRR cap follows the observed monitor")
	_check(Profile.cap_for(-1,0,false,0.)==0 and Profile.cap_for(-1,72,false,0.)==72,"unknown refresh rates are not guessed")
	_check(Profile.cap_for(240,0,true,144.)==60 and Profile.cap_for(240,45,true,60.)==45 and Profile.cap_for(120,144,false,240.)==120,"lower of explicit, launch, and iGPU limits wins")
	_check(Profile.cap_for(0,0,false,144.)==0,"no fixed cap for high refresh ordinary profile")

func _capture(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var args := OS.get_cmdline_user_args()
	var index := args.find("--capture-settings")
	if index < 0 or args.size() <= index+1: return
	await RenderingServer.frame_post_draw
	var file := args[index+1].path_join(name+".png")
	_check(root.get_texture().get_image().save_png(file)==OK, "captured "+name)

func _run() -> void:
	_meter()
	var launch := Engine.max_fps
	var scale := root.scaling_3d_scale
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-display-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	for i in 3: await process_frame
	page = game.settings
	_check(page.OPTIONS.frame_limit.size()==Profile.LIMITS.size() and page.OPTIONS.res_scale.size()==Profile.SCALE.size(), "display controls and numeric options agree")
	_tap(KEY_F4)
	_tap(KEY_P)
	_check(page._display_page and page._index==10 and game.phase=="settings","F4 then P opens display options")
	_tap(KEY_DOWN)
	_tap(KEY_RIGHT)
	_check(not page.options.vsync,"sync toggle previews")
	_tap(KEY_TAB)
	for i in 7: _tap(KEY_RIGHT)
	var cap := mini(launch,144) if launch>0 else 144
	_check(Engine.max_fps==cap,"preview 144 FPS cap, respecting launch override")
	_tap(KEY_DOWN)
	_tap(KEY_RIGHT)
	_tap(KEY_RIGHT)
	_check(is_equal_approx(root.scaling_3d_scale,.8),"preview 80% 3D without touching the canvas")
	_check(not game.world.cinema.lens.visible and not game.world.cinema.veil.visible, "scaled target skips depth consumers on GL")
	_tap(KEY_F3)
	_check(page._stats.visible and root.gui_get_focus_owner()==page._panel, "F3 does not steal keyboard focus")
	if DisplayServer.get_name() != "headless":
		for i in 6: await RenderingServer.frame_post_draw
		page._update_stats()
		_check("P95" in page._stats_line.text and "ms" in page._stats_line.text and "Hz" in page._stats_line.text, "actual frame_post_draw samples and separate display rate")
		print("NATIVE METER: ",page._stats_line.text)
	await _capture("beta-display")
	_tap(KEY_F3)
	_check(not RenderingServer.frame_post_draw.is_connected(page._record_frame),"F3 hidden has no callback")
	_tap(KEY_ESCAPE)
	_check(page.options.vsync and Engine.max_fps==launch and is_equal_approx(root.scaling_3d_scale,scale),"Escape rolls back pacing and scale")
	_check(game.world.cinema.lens.visible==(page.options.quality==2),"native target restores configured depth pass")
	_tap(KEY_F4)
	_click(page.DISPLAY_TAB_RECT.get_center())
	_check(page._display_page,"mouse opens display panel")
	_click(page._row(12).get_center())
	_click(page._row(12).get_center())
	_click(page._row(13).get_center())
	_tap(KEY_ENTER)
	page._load_options()
	_check(page.options.frame_limit==2 and page.options.res_scale==1 and is_equal_approx(root.scaling_3d_scale,.90), "mouse changes survive save and reload")
	_tap(KEY_F8)
	_tap(KEY_P)
	_click(page._row(13).get_center())
	_check(page.options.res_scale==1 and page._locked("res_scale"), "iGPU locks manual scale without losing preference")
	_tap(KEY_ESCAPE)
	_tap(KEY_F4)
	_tap(KEY_HOME)
	_tap(KEY_ENTER)
	_check(Engine.max_fps==launch and is_equal_approx(root.scaling_3d_scale,scale),"Home removes custom limits")
	if DisplayServer.get_name() != "headless":
		game._start_challenge()
		_tap(KEY_F3)
		for i in 8: await RenderingServer.frame_post_draw
		page._update_stats()
		await _capture("beta-overlay")
		_tap(KEY_F3)
	for file in [page._path,game._save_file]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	game.free()
	print("BETA_DISPLAY=",checks-failed,"/",checks)
	quit(1 if failed else 0)
