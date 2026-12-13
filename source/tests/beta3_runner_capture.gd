extends SceneTree
## Native GPU/GL inspection tool. The preview is the real game runner lit by
## the city environment. A detached camera is used for the close-ups only.
## godot --path . --disable-render-loop --fixed-fps 60 --script tests/beta3_runner_capture.gd -- /absolute/output
var game
var p
var cam: Camera3D
var out: String
var failures := 0

func _initialize() -> void: call_deferred("_capture")

func _frames(n: int) -> void:
	for i in n: await physics_frame

func _shot(label: String) -> void:
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	if image.is_empty() or image.save_jpg(out.path_join(label+".jpg"),.97)!=OK:
		failures+=1
		printerr("FAIL ",label)
	print("SNAP ",label," ",p.state," ",p.visual.last_state)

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
	out=args[0] if args.size()>0 else "/tmp/Tideglass"
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1440,810)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://wardrobe-preview-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	p=game.player
	await _frames(3)
	game._start_free()
	await _frames(8)
	game.hud.hide()
	game.wayfinder.hide()
	cam=Camera3D.new()
	game.add_child(cam)
	cam.current=true
	await _pose("01-front",Vector3(-1.5,1.19,-2.91),.89,34.)
	await _pose("02-back",Vector3(.99,1.12,3.1),.89,34.)
	await _pose("03-side",Vector3(3.32,1.08,-.52),.89,34.)
	await _pose("04-head",Vector3(.64,1.64,-1.1),1.467,29.)
	await _pose("05-pack",Vector3(-.44,1.5,1.18),1.38,36.)
	await _pose("06-ankle",Vector3(.89,.22,-.52),.20,29.)
	if "--close" not in args:
		_key(KEY_W,true)
		_tap(KEY_SHIFT)
		await _frames(30)
		await _pose("07-sprint",Vector3(2.29,.75,-2.1),.89,39.)
		_tap(KEY_SPACE)
		await _frames(19)
		await _pose("08-jump",Vector3(-2.3,.88,2.1),.94,39.)
		_key(KEY_W,false)
		p.camera.current=true
		game.hud.show()
		game._show_menu()
		await _frames(3)
		_tap(KEY_F9)
		await _frames(4)
		_shot("09-brief")
		_tap(KEY_ENTER)
		await _frames(17)
		_shot("10-chase")
		_key(KEY_C,true)
		await _frames(11)
		_shot("11-slide")
		_key(KEY_C,false)
		_tap(KEY_V)
		await _frames(12)
		_shot("12-hands")
	quit(1 if failures>0 else 0)
