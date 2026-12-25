extends SceneTree
## OpenGL screenshots from the shipped game presentation. This is a scenic
## gallery, not a pathfinding benchmark; later locations are warm starts.
var game
var d
var p
var folder: String
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func step(n := 5) -> void:
	for i in n: await physics_frame

func key(code: Key) -> void:
	for on in [true,false]:
		var input := InputEventKey.new()
		input.keycode = code
		input.physical_keycode = code
		input.pressed = on
		Input.parse_input_event(input)
		Input.flush_buffered_events()
		await step(2)

func check(value: bool, title: String) -> void:
	if value: print("PASS ",title)
	else:
		failed += 1
		push_error("Native interaction failed: "+title)

func mouse(at: Vector2, kind: int) -> void:
	var where: Vector2 = d.ui.sheet.get_global_transform_with_canvas()*at
	if kind<0:
		var move := InputEventMouseMotion.new()
		move.position = where
		move.global_position = where
		root.push_input(move,true)
	else:
		var item := InputEventMouseButton.new()
		item.position = where
		item.global_position = where
		item.button_index = MOUSE_BUTTON_LEFT
		item.pressed = kind==1
		root.push_input(item,true)
	await step(2)

func interact(id: String, release := Vector2.INF) -> void:
	if not d.ui.area.has(id):
		check(false,"visible hitbox "+id)
		return
	var center: Vector2 = d.ui.area[id].get_center()
	await mouse(center,-1)
	await mouse(center,1)
	if release.is_finite(): await mouse(release,-1)
	await mouse(release if release.is_finite() else center,0)

func advance_text() -> void:
	for i in 20:
		if d.flow!="talk": return
		await key(KEY_ENTER)

func image(id: String) -> void:
	await step(14)
	for i in 2: RenderingServer.force_draw(false,1./60.)
	var snap := root.get_texture().get_image()
	if not snap or snap.is_empty() or snap.save_jpg(folder.path_join(id+".jpg"),.94)!=OK:
		failed += 1
		push_error("No viewport capture "+id)
	else:
		print("Captured ",id," ",snap.get_size()," at ",p.position)

func start(ch: int) -> void:
	d.start(ch,true)
	await advance_text()
	await step(10)
	if d.flow!="play":
		failed += 1
		push_error("Chapter fails playable entry: %d"%ch)

func stand(pos: Vector3, dir := Vector3.FORWARD) -> void:
	p.respawn(pos+Vector3.UP*.04,dir)
	await step(10)

func _run() -> void:
	if DisplayServer.get_name()=="headless": quit(2); return
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(960,540) if "--compact" in args else Vector2i(1280,720)
	folder = args[0] if not args.is_empty() else "/tmp/roofline-v62-gallery"
	DirAccess.make_dir_recursive_absolute(folder)
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v62-gallery-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await step(10)
	d = game.story
	p = game.player
	await image("01-越脊主界面")
	await key(KEY_F5)
	await image("02-故事章节")
	await key(KEY_ENTER)
	await image("03-序章第一句话")
	await advance_text()
	await image("04-齿轮塔出发")
	if d.mission_is_urban():
		d.done = 1
		await stand(d.stage.urban.pos(4),Vector3.LEFT)
		await image("05-阿栖的信")
		d.done = 3
		await stand(d.stage.urban.pos(5),Vector3.FORWARD)
		await image("06-七号楼外廊")
	d.unlocked=9
	await start(1)
	await image("07-回湾街心")
	await key(KEY_TAB)
	await image("08-调查街区图")
	await interact("map5")
	check(d.flow=="play" and d.pinned==2,"true map marker pins eastern witness without moving the player")
	await key(KEY_TAB)
	RenderingServer.force_draw(false,1./60.)
	await interact("notes")
	check(d.flow=="notes","mouse opens the in-play case notes, at same window size")
	if d.flow=="notes":
		RenderingServer.force_draw(false,1./60.)
		await interact("timeline")
		check(d.flow=="timeline","only visited events in the recap opened from notes")
		if d.flow=="timeline":
			await image("08b-来时的路")
			await key(KEY_ESCAPE)
			check(d.flow=="notes","Esc closes the recap, not the current mission")
		await key(KEY_TAB)
	if d.flow=="journal": await key(KEY_TAB)
	await start(2)
	d.done = 3
	await stand(Vector3(0.,0.,-80.))
	await image("09-银线连廊")
	await start(3)
	await image("10-玻璃海起步")
	await start(4)
	await stand(Vector3(1.86,0.,-40.))
	await key(KEY_ENTER)
	if d.flow=="inquest":
		await image("11-档案核验")
		await interact("field0",Vector2(915,627))
		check(d.flow=="inquest" and d.casebook.last_mismatch<0 and d.done==0,"dropping a slip outside the original cancels")
		await interact("field1",Vector2(246,268))
		check(d.flow=="inquest" and d.casebook.last_mismatch==1 and d.done==0,"wrong document mouse drag gives feedback")
		await image("11b-疑点反馈")
		await key(KEY_ESCAPE)
		check(d.flow=="play","Escape puts player back next to the archive")
		await key(KEY_ENTER)
		RenderingServer.force_draw(false,1./60.)
		await interact("field0",Vector2(246,268))
		check(d.flow=="talk" and d.after=="beat","correct evidence dragged onto original")
		await advance_text()
	else:
		check(false,"chapter starts local inquest")
	await start(5)
	await image("12-旧月台")
	await start(6)
	await image("13-北岸晨市")
	await start(7)
	await image("14-风暴救援")
	d.branch=1
	d.part=1
	d.post=5
	d.cargo=true
	d._load_place()
	d._resume()
	await stand(Vector3(2.34,0.,-199.7),Vector3(1.,0.,-.72))
	await image("15-桥头电台")
	game._show_menu()
	await key(KEY_F9)
	await image("16-天际逃亡仍独立")
	game._show_menu()
	await step(21)
	quit(int(failed>0))
