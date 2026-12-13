extends SceneTree
## Native renderer: --fixed-fps 60 --disable-render-loop --script tests/v6_skin_capture.gd -- /dest [--quick]
var game
var p
var cam: Camera3D
var out: String
var failures := 0

func _initialize() -> void: call_deferred("_capture")

func _frames(n: int) -> void:
	for i in n: await process_frame
func _shot(label: String) -> void:
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	if image.is_empty() or image.save_jpg(out.path_join(label+".jpg"),.97)!=OK:
		failures+=1
		printerr("FAIL ",label)
	print("SNAP ",label," ",p.state," ",p.visual.worn_skin)

func _pose(label: String, offset: Vector3, height := .92, fov := 36.0) -> void:
	cam.fov=fov
	cam.global_position=p.global_position+p.avatar_pivot.global_basis*offset
	cam.look_at(p.global_position+Vector3.UP*height)
	cam.force_update_transform()
	await process_frame
	_shot(label)

func _key(k: Key,pressed:bool) -> void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _capture() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("Native renderer required")
		quit(1)
		return
	var args:=OS.get_cmdline_user_args()
	out=args[0] if args.size()>0 else "/tmp/LinDu"
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1600,900) if "--publish" in args or "--gallery" in args else Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://wardrobe-preview-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	p=game.player
	await _frames(3)
	var c=game.wardrobe
	c.save_path="user://preview-%d.cfg"%Time.get_ticks_usec()
	if "--publish" in args or "--gallery" in args:
		await _release_capture("--gallery" in args)
		return
	if "--game" not in args:
		_tap(KEY_F7)
		c._select(0)
		await _frames(28)
		_shot("wardrobe")
		_tap(KEY_3)
		await _frames(32)
		_shot("portrait")
		_tap(KEY_4)
		await _frames(32)
		_shot("cuff")
		_tap(KEY_2)
		_tap(KEY_RIGHT)
		await _frames(32)
		_shot("tools")
		_tap(KEY_1)
		await _frames(34)
		_shot("foundry")
		_tap(KEY_RIGHT)
		await _frames(11)
		_shot("summit")
		_tap(KEY_2)
		await _frames(30)
		_shot("summit-back")
		_tap(KEY_RIGHT)
		_tap(KEY_SPACE)
		await _frames(18)
		_shot("kite")
		_tap(KEY_RIGHT)
		await _frames(8)
		_shot("run")
		c.close()
		if "--quick" in args:
			quit(1 if failures else 0)
			return
	p.visual.set_skin("ferry")
	game._start_free()
	await _frames(8)
	game.hud.hide()
	game.wayfinder.hide()
	cam=Camera3D.new()
	game.add_child(cam)
	cam.current=true
	await _pose("wind-front",Vector3(-1.5,1.19,-2.91),.89,34.)
	await _pose("wind-back",Vector3(.99,1.12,3.1),.89,34.)
	await _pose("wind-head",Vector3(.64,1.64,-1.1),1.467,29.)
	await _pose("wind-pack",Vector3(-.44,1.5,1.18),1.38,36.)
	p.visual.set_memory_skin(true)
	await _pose("wind-school",Vector3(-1.3,1.19,-2.91),.89,34.)
	await _pose("wind-school-back",Vector3(1.3,1.19,2.91),.89,34.)
	p.visual.set_memory_skin(false)
	_key(KEY_W,true)
	_tap(KEY_SHIFT)
	await _frames(30)
	await _pose("wind-sprint",Vector3(2.29,.75,-2.1),.89,39.)
	_tap(KEY_SPACE)
	await _frames(19)
	await _pose("wind-jump",Vector3(-2.3,.88,2.1),.94,39.)
	_key(KEY_W,false)
	var rig := preload("res://game/v6_wings.gd").new()
	p.visual.spine.add_child(rig)
	rig.set_deployed(true)
	await _frames(21)
	await _pose("wind-wings",Vector3(-.95,3.22,2.56),1.11,45.)
	rig.queue_free()
	p.camera.current=true
	game.hud.show()
	game._show_menu()
	await _frames(3)
	_tap(KEY_F9)
	await _frames(4)
	_tap(KEY_ENTER)
	await _frames(24)
	_shot("wind-chase")
	_key(KEY_C,true)
	await _frames(10)
	_shot("wind-slide")
	_key(KEY_C,false)
	_tap(KEY_V)
	await _frames(12)
	_shot("wind-hands")
	quit(1 if failures>0 else 0)
# F7 -> F9 -> F5. The wardrobe inputs, chase, tether and glide use gameplay
# events. In this isolated capture only, load the glass sea chapter directly.
func _release_capture(gallery: bool) -> void:
	if not gallery:
		var c = game.wardrobe
		_tap(KEY_F7)
		await _frames(2)
		c._select(0)
		await _frames(18)
		_shot("01-wind-wardrobe")
		_tap(KEY_3)
		await _frames(32)
		_shot("02-wind-face")
		_tap(KEY_4)
		await _frames(32)
		_shot("03-wind-cuff")
		_tap(KEY_1)
		_tap(KEY_RIGHT)
		await _frames(32)
		_shot("04-wind-foundry")
		_tap(KEY_RIGHT)
		await _frames(15)
		_shot("05-wind-summit")
		_tap(KEY_2)
		await _frames(30)
		_shot("06-wind-summit-back")
		_tap(KEY_RIGHT)
		_tap(KEY_SPACE)
		await _frames(28)
		_shot("07-wind-kite")
		_tap(KEY_RIGHT)
		await _frames(7)
		_shot("08-wind-run")
		_tap(KEY_ENTER)
		await _frames(3)
		_tap(KEY_F9)
		await _frames(4)
		_tap(KEY_ENTER)
		await _frames(47)
		_shot("09-wind-chase")
		game._show_menu()
		await _frames(5)
	else:
		p.visual.set_skin("ferry")
	_tap(KEY_F5)
	await _frames(3)
	var d = game.story
	if not d or not d.active:
		printerr("Story unavailable")
		quit(1)
		return
	d.unlocked = 9
	d.start(3,true)
	if d.flow=="missing":
		printerr("Glass sea not imported")
		quit(1)
		return
	d._resume()
	await _frames(8)
	_key(KEY_W,true)
	await _frames(23)
	_tap(KEY_G)
	await _frames(12)
	print("TETHER | ", d.hooks," ",p.visual._draw_line," ",d.stage.cable.visible)
	if gallery:
		_tap(KEY_F2)
		cam=Camera3D.new()
		game.add_child(cam)
		cam.current=true
		await _pose("15-cable-side",Vector3(-2.64,1.26,-.78),1.03,36.)
		await _pose("16-cable-front",Vector3(-1.9,1.34,-1.14),1.19,31.)
		cam.queue_free()
		p.camera.make_current()
		await _frames(10)
	else:
		_shot("10-wind-tether")
		await _frames(12)
	_key(KEY_SPACE,true)
	await _frames(26)
	print("GLIDE | ", d.glides," ",p.visual._flight," ",d.stage.wings.extension)
	if gallery: _shot("17-glide-clean")
	else: _shot("11-wind-glide")
	game.hud.hide()
	d.ui.hide()
	cam=Camera3D.new()
	game.add_child(cam)
	cam.current=true
	if gallery:
		await _pose("18-foil-clean",Vector3(-1.6,2.44,-2.66),1.07,40.)
		await _pose("19-foil-aurora",Vector3(-1.2,1.27,-3.11),1.19,39.)
		await _pose("20-foil-banking",Vector3(-2.7,2.19,1.96),1.14,42.)
	else:
		await _pose("12-wind-foil",Vector3(-1.89,2.85,-2.73),1.12,42.)
		await _pose("13-wind-foil-back",Vector3(-1.06,3.09,2.63),1.07,42.)
	_key(KEY_SPACE,false)
	_key(KEY_W,false)
	cam.queue_free()
	p.camera.make_current()
	d.ui.show()
	d._beat(0)
	d._beat_done()
	d._resume()
	await _frames(9)
	print("MEMORY | ",p.visual.worn_skin," WING VISIBLE ",d.stage.wings.visible)
	if p.visual.worn_skin!="school" or d.stage.wings.visible: failures+=1
	if d.clean: _tap(KEY_F2)
	await _frames(2)
	_shot("14-wind-memory")
	if gallery:
		_tap(KEY_F2)
		cam=Camera3D.new()
		game.add_child(cam)
		cam.current=true
		await _pose("21-school",Vector3(-1.48,1.33,-2.9),.93,34.)
		await _pose("22-school-nostalgia",Vector3(.93,1.32,2.71),1.01,37.)
		cam.queue_free()
	game._show_menu()
	await _frames(3)
	print("RESTORE | ",p.visual.worn_skin)
	quit(1 if failures>0 else 0)
