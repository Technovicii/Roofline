extends SceneTree
## Native OpenGL review using the actual release scene and UI. Staging a later
## chapter for a screenshot does not assert it is reachable. See drive tests.
var game
var dest := "/tmp/roofline-demo2-shots"
var failures := 0

func _initialize() -> void:
	_review.call_deferred()

func _assert(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("VISUAL FAIL: ", detail)

func _tap(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	root.push_input(e)
	await process_frame
	e = e.duplicate()
	e.pressed = false
	root.push_input(e)
	await process_frame

func _capture(file: String) -> void:
	for i in 5: await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_assert(false, "missing texture " + file)
		return
	var size := image.get_size()
	var error := image.save_jpg(dest.path_join(file+".jpg"), .91)
	_assert(error == OK, "save " + file)
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_assert(draws > 0 and primitives > 0, "real scene draw work " + file)
	print("%s   %s   %s draw calls   %s primitives" % [file, size, draws, primitives])

func _maps(last_chapter: int=12) -> void:
	for i in range(9,last_chapter):
		game.campaign.archive.entries[i].unlocked = true
		game.campaign.start_fresh(i)
		_assert(game.campaign.index == i and game.phase == "play","new map ready: %d" % i)
		for tick in 20: await physics_frame
		await _capture("%02d-chapter-%02d" % [i-4,i+1])

func _review() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("This review requires native OpenGL and a live display.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): dest = args[0]
	var ui_only := "--ui-only" in args
	DirAccess.make_dir_recursive_absolute(dest)
	root.size = Vector2i(1280,720)
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://demo2-visual-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	if "--maps-only" in args:
		await _tap(KEY_B)
		await _tap(KEY_0)
		await _maps(11 if "--through-11" in args else 12)
		quit(1 if failures else 0)
		return
	await _capture("01-home")
	root.size = Vector2i(960,720)
	await RenderingServer.frame_post_draw
	await _capture("02-small-window")
	root.size = Vector2i(1280,720)
	await _tap(KEY_F1)
	await _tap(KEY_PAGEDOWN)
	_assert(game.hud.help_visible and game.hud._guide_advanced,"advanced handbook reachable")
	await _capture("03-action-guide")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_B)
	await _tap(KEY_0)
	_assert(game.phase == "chapter_select","opening high chapter listing")
	await _capture("04-hard-campaign")
	if ui_only:
		quit(1 if failures else 0)
		return
	await _maps()
	game._show_menu()
	await _tap(KEY_F10)
	_assert(game.dispatch.active,"open courier board through F10")
	await _capture("08-courier-contracts")
	await _tap(KEY_ENTER)
	_assert(game.dispatch.active and game.phase == "play","courier launch")
	await _capture("09-courier-run")
	game._show_menu()
	await _tap(KEY_F8)
	_assert(game.settings_open() and game.city._low_spec,"low-spec visible option")
	await _capture("10-performance-mode")
	await _tap(KEY_ESCAPE)
	quit(1 if failures else 0)
