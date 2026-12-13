extends SceneTree
## Gameshot gallery: normal keyboard entry first; separate QA warm starts
## choose later authored districts to inspect how each one renders.
var game
var out: String
var failures:=0
func _initialize(): _run.call_deferred()
func _step(n:=3):
	for i in n: await physics_frame
func _tap(k: Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k;e.physical_keycode=k;e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _step(3)
func _test(ok: bool,text: String):
	if not ok:
		failures+=1
		printerr("INTERACTION FAILED ",text)
func _cap(name: String):
	await _step(9)
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty() or image.save_jpg(out.path_join(name+".jpg"),.93)!=OK:
		failures+=1
		printerr("CAPTURE FAILED ",name)
	else:
		print("NATIVE ",name," ",image.get_size())
func _skip_intro():
	for i in 20:
		if game.story.flow!="talk": break
		await _tap(KEY_ENTER)
func _run():
	if DisplayServer.get_name()=="headless":
		quit(2);return
	var args:=OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else "/tmp/roofline-v6-gallery"
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	var scene=load("res://main.tscn") as PackedScene
	if not scene: quit(2);return
	game=scene.instantiate()
	if not game.has_method("story_active"): quit(2);return
	game._save_file="user://qa-v6-visual-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _cap("01-越脊主界面")
	await _tap(KEY_F7)
	_test(game.wardrobe_active(),"F7 opens the shipped wardrobe")
	if game.wardrobe_active():
		await _cap("02-衣柜")
		await _tap(KEY_RIGHT)
		await _cap("03-衣柜预览")
		await _tap(KEY_ESCAPE)
	_test(not game.wardrobe_active(),"Esc closes wardrobe")
	await _tap(KEY_F5)
	_test(game.story_active() and game.story.flow=="shelf","04/F5 starts independent chapter shelf")
	if not game.story_active(): quit(1);return
	await _cap("04-逆风之城章节")
	await _tap(KEY_ENTER)
	_test(game.story.chapter==0 and game.story.flow=="talk","F5/Enter starts prologue")
	await _cap("05-齿轮塔序章")
	await _skip_intro()
	_test(game.story.flow=="play","prologue enters normal playable movement")
	await _cap("06-回湾旧城开跑")
	await _tap(KEY_ESCAPE)
	if game.story.flow=="pause": await _cap("07-剧情暂停")
	game.story.unlocked=10
	for item in [[2,"08-银线商区"],[3,"09-玻璃海"],[4,"10-中央联络站"],[7,"11-钢铁森林"],[9,"12-北岸秋日"]]:
		game.story.start(int(item[0]),true)
		_test(game.story.flow!="missing","district asset "+str(item[1]))
		await _skip_intro()
		await _cap(str(item[1]))
		if int(item[0])==3:
			# Native QA camera for the chapter's second district, otherwise
			# the first full playthrough validates all foot travel.
			game.story.part=1
			game.story.done=1
			_test(game.story._load_place(),"Chapter 3 second district asset")
			game.story._resume()
			await _cap("09b-白岭天文台")
	game._show_menu()
	await _tap(KEY_F9)
	_test(game.escape.active,"F9 remains separately playable")
	await _cap("13-高速逃亡入口")
	quit(1 if failures else 0)
