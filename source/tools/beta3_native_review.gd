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
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _step(3)

func _capture(name: String) -> void:
	await _step(8)
	# Render the real native viewport on demand. Software-rendering all
	# intermediate simulation frames is unnecessary for these stills.
	RenderingServer.force_draw(false,1.0/60.0)
	RenderingServer.force_draw(false,1.0/60.0)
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
	var scene := load("res://main.tscn") as PackedScene
	if not scene:
		printerr("INTERACTION FAILED cannot load main scene")
		quit(1)
		return
	game=scene.instantiate()
	if not game.has_method("_show_menu"):
		printerr("INTERACTION FAILED cannot compile main scene")
		quit(1)
		return
	game._save_file="user://qa-beta-shots-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _capture("01-主菜单")
	if "--menu-only" in args:
		quit(1 if failures else 0)
		return
	# Enter the original race using its ordinary UI and capture each camera.
	game.hud.start_requested.emit()
	await _step(9)
	_test(game.phase=="play","correctly enter city trial")
	await _capture("02-城区跑道")
	await _tap(KEY_V)
	_test(game.player.is_first_person(),"V selects first person through real keyboard input")
	await _capture("03-第一人称")
	await _tap(KEY_V)
	_test(not game.player.is_first_person(),"V returns to third person")
	await _tap(KEY_F6)
	await _capture("04-城区晴空")
	await _tap(KEY_ESCAPE)
	_test(game.phase=="pause","pause real city trial")
	await _capture("05-检查点暂停")
	game._show_menu()
	await _tap(KEY_B)
	await _tap(KEY_END)
	_test(game.campaign.active and game.campaign.ui.index==12,"select Chapter 13")
	await _tap(KEY_ENTER)
	_test(game.phase=="play","enter Chapter 13")
	await _capture("06-回声接力海角引灯")
	game.campaign.archive.entries[18].unlocked=true
	game.campaign.start_fresh(18)
	_test(game.phase=="play" and game.campaign.index==18,"Chapter 19 loads its coastal set")
	await _capture("06b-逐浪船坞")
	game._show_menu()
	await _tap(KEY_F9)
	_test(game.escape.active,"F9 opens pursuit")
	await _capture("07-天际逃亡")
	await _tap(KEY_ENTER)
	_test(game.escape.active and game.phase=="play","start pursuit")
	await _step(20)
	await _capture("08-逃亡屋顶")
	quit(1 if failures else 0)
