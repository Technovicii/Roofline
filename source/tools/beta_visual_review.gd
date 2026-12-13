extends SceneTree
## Screens from the native game scene; no simulated Windows EXE claims.
var game
var out: String
var failures := 0

func _initialize() -> void: call_deferred("_run")

func _step(count: int) -> void:
	for i in count: await physics_frame

func _tap(code: Key) -> void:
	for pressed in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=pressed
		root.push_input(e)
	await _step(2)

func _capture(name: String) -> void:
	await _step(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if not img or img.is_empty() or img.save_jpg(out.path_join(name+".jpg"),.92)!=OK:
		failures+=1
		printerr("CAPTURE FAILED ",name)
		return
	print("BETA CAPTURE ",name," ",img.get_size()," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func _test(ok: bool, description: String) -> void:
	if ok: return
	failures+=1
	printerr("INTERACTION FAILED ",description)

func _run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else "/tmp/roofline-v5-beta-visual"
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-beta-shots-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _capture("01-主菜单")
	if "--menu-only" in args:
		quit(1 if failures else 0)
		return
	await _tap(KEY_F1)
	await _tap(KEY_PAGEDOWN)
	await _capture("01b-连招手册")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_B)
	await _tap(KEY_END)
	_test(game.campaign.active and game.campaign.ui.index==12,"B → End opens Chapter 13")
	await _capture("02-回声接力")
	for i in [12,15,18,21]:
		game.campaign.archive.entries[i].unlocked=true
		game.campaign.start_fresh(i)
		_test(game.campaign.index==i and game.phase=="play","chapter "+str(i+1))
		await _step(16)
		await _capture("chapter-%02d"%(i+1))
	game._show_menu()
	await _tap(KEY_F9)
	_test(game.escape.active,"F9 opens pursuit")
	await _capture("07-天际逃亡")
	if game.phase!="play": await _tap(KEY_ENTER)
	_test(game.escape.active and game.phase=="play","start pursuit")
	await _step(48)
	await _capture("08-屋顶追逐")
	await _tap(KEY_ESCAPE)
	_test(game.phase=="pause" and paused,"escape pause")
	await _capture("09-逃亡暂停")
	game._show_menu()
	await _tap(KEY_F4)
	await _tap(KEY_P)
	_test(game.settings.is_open() and game.settings._display_page,"F4 then P opens display")
	await _capture("10-显示与帧节奏")
	quit(1 if failures else 0)
