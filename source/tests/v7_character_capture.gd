extends SceneTree
## Native renderer: --fixed-fps 60 --disable-render-loop --script tests/v7_character_capture.gd -- /dest [--quick]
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
	root.size=Vector2i(960,540)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://wardrobe-preview-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	p=game.player
	await _frames(3)
	var c=game.wardrobe
	c.save_path="user://preview-%d.cfg"%Time.get_ticks_usec()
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
