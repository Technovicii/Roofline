extends SceneTree
## Captures actual OpenGL frames at the window's native resolution.
## Inputs open screens through the same UI as a player; gallery viewpoints
## are explicit warm starts to make screenshot angles repeatable.
var game
var story
var p
var dest := "/tmp/open-district-gallery"
var mode := ""
var failed := 0

func _initialize() -> void: _run.call_deferred()
func _step(n := 3) -> void:
	for i in n: await physics_frame

func _tap(code: Key) -> void:
	for down in [true,false]:
		var evt := InputEventKey.new()
		evt.keycode = code
		evt.physical_keycode = code
		evt.pressed = down
		root.push_input(evt)
	await _step()

func shot(name_value: String) -> void:
	await _step(24)
	for i in 2: RenderingServer.force_draw(false,1./60.)
	var pic := root.get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_jpg(dest.path_join(name_value+".jpg"),.94)!=OK:
		failed += 1
		push_error("No native image for "+name_value)
	else:
		print("CAPTURE ",name_value, " ",pic.get_size())

func _stand(id: String, offset: Vector3, toward: Vector3) -> void:
	if story.stage.anchors.has(id):
		p.respawn(story.stage.anchors[id]+offset+Vector3.UP*.10,toward)
		await _step(20)

func _run() -> void:
	if DisplayServer.get_name()=="headless": quit(2);return
	var args := OS.get_cmdline_user_args()
	if args.size()>0: dest = args[0]
	if args.size()>1: mode = args[1]
	DirAccess.make_dir_recursive_absolute(dest)
	root.size = Vector2i(960,540) if mode.contains("compact") else Vector2i(1280,720)
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v63-gallery-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _step(9)
	story = game.story
	p = game.player
	await shot("01-ROOFLINE")
	await _tap(KEY_F5)
	await shot("02-OPEN-DISTRICTS")
	for i in range(3):
		if mode.contains("market") and i!=0: continue
		if mode.contains("station") and i!=2: continue
		if mode.contains("harbor") and i!=1: continue
		story.travel(i)
		await _step(18)
		if not is_instance_valid(story.stage):
			failed += 1
			break
		if "--main-floor" not in args:
			await shot("03%d-SPAWN" % i)
		await _tap(KEY_TAB)
		await shot("04%d-ATLAS" % i)
		await _tap(KEY_TAB)
		await _stand("coordinator",Vector3.BACK*1.25,Vector3.FORWARD)
		await _tap(KEY_ENTER)
		if story.flow=="dialog": await shot("05%d-NEIGHBOR" % i)
		if story.flow=="dialog": await _tap(KEY_ESCAPE)
		await _stand("task_a",Vector3(0,0,.70),Vector3(-.2,-.14,-1.))
		await shot("06%d-VIEW" % i)
		if story.stage.anchors.has("lookout"):
			var offset := Vector3(0,0,1.62) if i==0 else Vector3.ZERO
			await _stand("lookout",offset,story.stage.view_heading)
			p.pitch = -.255
			await shot("07%d-LOOKOUT" % i)
		story.show_shelf()
	game._show_menu()
	await _step(3)
	quit(1 if failed else 0)
