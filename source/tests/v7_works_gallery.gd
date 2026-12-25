extends SceneTree
## Matched renderer test: static inspection camera only where explicitly named.
## All captures use the actual production root, original sky and materials.
var game
var out:String
var cam:Camera3D
var checks:=0
var failures:=0
func _initialize()->void:
	_run.call_deferred()

func _step(count:int)->void:
	for i in count: await physics_frame

func _press(k:Key, down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k:Key)->void:
	_press(k,true)
	await _step(2)
	_press(k,false)
	await _step(2)

func _check(b:bool,msg:String)->void:
	checks+=1
	if not b:
		failures+=1
		printerr("FAIL ",msg)

func _shot(id:String)->void:
	await _step(2)
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var img:=root.get_texture().get_image()
	_check(not img.is_empty() and img.save_jpg(out.path_join(id+".jpg"),.955)==OK,id)
	var stamp:Dictionary={"name":id,"position":str(root.get_camera_3d().global_position),"fov":root.get_camera_3d().fov,"phase":game.phase,"player":str(game.player.position),"state":game.player.state,"draws":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}
	print("STAMP ",JSON.stringify(stamp))

func _eye(id:String,at:Vector3,toward:Vector3,fov:=58.)->void:
	cam.global_position=at
	cam.look_at(toward)
	cam.fov=fov
	cam.make_current()
	await _shot(id)

func _run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	game=load("res://main.tscn").instantiate()
	game._save_file="user://v7works-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	game.settings.options.quality=2
	game.settings._apply("quality")
	await _step(8)
	game.hud.start_requested.emit()
	await _step(12)
	_check(game.phase=="play","enter city")
	await _shot("01-challenge")
	_press(KEY_W,true)
	_press(KEY_SHIFT,true)
	for tick in 19:
		await _step(1)
		if "--sample" in OS.get_cmdline_user_args() and tick>=3:
			var start:=Time.get_ticks_usec()
			RenderingServer.force_draw(false,1./60.)
			var img:=root.get_texture().get_image()
			var ms:float=(Time.get_ticks_usec()-start)/1000.
			print("SAMPLE_CITY ",tick-3," ",ms," ",game.player.position," ",img.get_width())
	await _tap(KEY_V)
	_check(game.player.is_first_person(),"first person")
	await _shot("02-run")
	await _tap(KEY_V)
	_press(KEY_W,false)
	_press(KEY_SHIFT,false)
	cam=Camera3D.new()
	cam.near=.05
	cam.far=1000
	game.add_child(cam)
	game.hud.hide()
	game.player.hide()
	await _eye("03-vault-detail",Vector3(2.22,1.03,24.62),Vector3(4.,.752,21.8),51.)
	await _eye("04-wall-detail",Vector3(-1.28,1.8,24.655),Vector3(-6.5,2.4,19.84))
	await _eye("05-city-rooftops",Vector3(-3.07,7.65,29.23),Vector3(.7,2.26,-70.),47.)
	await _eye("06-plant-detail",Vector3(4.32,2.18,8.141),Vector3(6.,.86,6.),47.)
	await _eye("07-arcade-detail",Vector3(3.1,1.2,11.21),Vector3(4.3,-2.57,9.51),64.)
	await _eye("08-edge-detail",Vector3(-7.3,.86,27.1),Vector3(-9.,.04,31.),53.)
	await _eye("09-horizon",Vector3(-31.7,9.12,47.4),Vector3(25.,25.,-138.),44.)
	game.player.show()
	game.hud.show()
	game._show_menu()
	await _step(5)
	game.dispatch.open()
	game.dispatch.start(0)
	_check(game.dispatch.active and game.phase=="play","courier")
	await _step(6)
	await _shot("10-courier")
	game._show_menu()
	await _step(5)
	game.campaign.open()
	for k in [0,6,11,15]:
		game.campaign.archive.entries[k].unlocked=true
		game.campaign.start_fresh(k)
		_check(game.campaign.index==k and game.phase=="play","course %d"%k)
		await _step(6)
		await _shot("11-relay-%02d"%(k+1))
	game._show_menu()
	await _step(5)
	await _tap(KEY_F9)
	_check(game.escape.active and game.phase=="escape_select","F9")
	game.escape.code=387602
	await _tap(KEY_ENTER)
	await _step(34)
	_check(game.phase=="play","F9 start")
	await _shot("12-flight")
	await _step(63)
	await _shot("13-gate")
	await _step(36)
	await _shot("14-edge")
	game.settings.options.quality=3
	game.settings._apply("quality")
	await _shot("15-low")
	print("WORKS_GALLERY ",checks," failures=",failures)
	quit(1 if failures else 0)
