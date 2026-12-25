extends SceneTree
## Camera edge cases, UI transitions, input ownership and observation unlocks.
## Intentionally positions bodies at test fixtures, not a route demonstration.
var g
var s
var checks := 0
var failed := 0
var savefile := ""

func _initialize() -> void: _run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("OK " if ok else "FAIL ",label)

func _step(n := 4) -> void:
	for _i in n: await physics_frame

func _tap(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e,true)
	await _step()

func _near(id: String) -> bool:
	var at: Vector3 = s.stage.anchors[id]
	for sign_value in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		g.player.respawn(at+sign_value*.69+Vector3.UP*.14,-sign_value)
		await _step(34)
		if s._nearest(g.player.global_position)==id: return true
	return false

func _use(id: String) -> void:
	var found := await _near(id)
	_check(found,id+" can be approached")
	if found: await _tap(KEY_ENTER)

func _menu(index: int) -> void:
	if g.phase=="menu": await _tap(KEY_F5)
	if not s.flow=="shelf": s.show_shelf()
	s.travel(index)
	for frames in 600:
		await physics_frame
		if s.flow=="play": break
	await _step(36)
	_check(s.flow=="play" and s.current==index,"play district %d"%index)

var photos := ""
var bus := 0

func _snap(tag: String) -> void:
	if photos.is_empty() or DisplayServer.get_name()=="headless": return
	await _step(4)
	RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	_check(image.save_jpg(photos.path_join(tag+".jpg"),.94)==OK,tag+" screen capture")

func _role(i: int, dist: float, heading: Vector3, fps: bool) -> void:
	var id := "coordinator"
	var key := "portrait_%d"%i
	var actor: Node3D = s.stage.residents[id]
	g.player.set_first_person(fps)
	g.player.respawn(actor.global_position + heading*dist+Vector3.UP*.155,-heading)
	await _step(37)
	_check(s._nearest(g.player.global_position)==id,key+" interaction possible")
	var old_cam := root.get_camera_3d()
	var was_visible: bool = g.player.visible
	await _tap(KEY_ENTER)
	await _step(22)
	var eye := actor.global_position+Vector3.UP*(float(actor.get("height_m"))*.91)
	var camera := root.get_camera_3d()
	_check(s.flow=="dialog" and not g.player.visible and camera==s._talk_cam,key+" shifts from runner to resident")
	_check(not s.stage.marks[id].visible,key+" no overlapping label")
	var face := camera.unproject_position(eye)/root.get_visible_rect().size
	_check(face.x>.58 and face.x<.82 and face.y>.20 and face.y<.50 and not camera.is_position_behind(eye),key+" frame "+str(face))
	_check(not s._talk_tween or not s._talk_tween.is_running(),key+" tween settled or disabled")
	if i in [0,1,3]: await _snap(key)
	await _tap(KEY_ESCAPE)
	_check(s.flow=="play" and g.player.visible==was_visible and g.player.is_first_person()==fps and root.get_camera_3d()==old_cam,key+" original gameplay camera restored")
	await _step(14)

func _visit(id: String, back: Key, shoot: bool) -> void:
	var at: Vector3 = s.stage.anchors[id]
	g.player.respawn(at+Vector3.UP*.115,Vector3.FORWARD)
	await _step(35)
	var spot: Vector3 = g.player.global_position
	var initial: bool = g.player.visible
	var cam := root.get_camera_3d()
	var yaw: float = g.player.yaw
	var pitch: float = g.player.pitch
	var ready: bool = s._nearest(spot)==id and s.can_watch()
	_check(ready,id+" real support "+str(spot))
	if not ready: return
	await _tap(KEY_ENTER)
	if id=="lookout":
		_check(s.flow=="dialog" and s.vistas[s.current],"main lookout still has its note")
		s.watch(id)
		await _step()
	_check(s.flow=="viewfinder" and g.phase=="story_overlay" and not g.player.visible,id+" entered")
	if s.flow!="viewfinder": return
	var panel = s.ui.screen
	var view := root.get_camera_3d()
	var fixed := view.global_transform
	var initial_fov := view.fov
	_check(absf(initial_fov-(40. if id=="lookout" and s.current==0 else 58.))<.01,"district field of view")
	_check(view==s._talk_cam and fixed.origin.is_equal_approx(at+Vector3.UP*1.65),"lens at fixed vantage "+id)
	_check(panel.still==g.settings.options.get("reduced_motion",false),"respects reduced motion")
	if shoot: await _snap(id)
	if id=="lookout" and DisplayServer.get_name()!="headless" and "framing" in OS.get_cmdline_user_args():
		var mode: int = g.settings.graphics.window_index()
		await _tap(KEY_F11)
		await _step(10)
		_check(g.settings.graphics.window_index()!=mode and s.flow=="viewfinder" and view.global_transform==fixed,"F11 preserves the fixed viewpoint")
		if shoot: await _snap(id+"-fullscreen")
		await _tap(KEY_F11)
		await _step(10)
		_check(g.settings.graphics.window_index()==mode and s.flow=="viewfinder","F11 restores window without leaving observation")
		var size_before := root.size
		if size_before.x>680 and size_before.x<1100:
			root.size = Vector2i(640,360)
			for t in 60:
				await process_frame
				if root.size.x<=660: break
			await _step(8)
			var scale_to_pixels := root.get_stretch_transform().get_scale().x
			_check(root.size.x<=660 and panel._plate_layout.help.get_line_count()==2 and float(panel._plate_layout.body_px)*scale_to_pixels>=13.0,"Real window resize switches hints, not readability")
			if shoot: await _snap(id+"-small-window")
			root.size = size_before
			await _step(10)
	var turn := InputEventMouseMotion.new()
	turn.relative = Vector2(74,33)
	root.push_input(turn,true)
	var lens := InputEventMouseButton.new()
	lens.button_index = MOUSE_BUTTON_WHEEL_UP
	lens.pressed = true
	root.push_input(lens,true)
	await _step(10)
	_check(view.global_basis!=fixed.basis and view.fov<initial_fov-3. and view.global_position.is_equal_approx(fixed.origin),"look / zoom without movement")
	await _tap(KEY_R)
	await _step(32)
	_check(view.global_basis.z.distance_to(fixed.basis.z)<.0005 and absf(view.fov-initial_fov)<.005,"reset to authored heading")
	await _tap(KEY_F2)
	_check(panel.secrets and s.flow=="viewfinder","clean view remains open")
	if shoot and "framing" in OS.get_cmdline_user_args(): await _snap(id+"-clear")
	var old_mute := AudioServer.is_bus_mute(bus)
	await _tap(KEY_M)
	_check(AudioServer.is_bus_mute(bus)!=old_mute and s.flow=="viewfinder" and panel.secrets,"global mute works without exiting or prompting")
	await _tap(KEY_M)
	await _tap(back)
	_check(s.flow=="play" and root.get_camera_3d()==cam and g.player.visible==initial,"normal camera after "+str(back))
	_check(g.player.global_position.distance_to(spot)<.01 and absf(g.player.yaw-yaw)<.001 and absf(g.player.pitch-pitch)<.001,"same stance after "+id)

func _test_mute() -> void:
	AudioServer.set_bus_mute(bus,false)
	await _tap(KEY_M)
	_check(AudioServer.is_bus_mute(bus),"mute from an ordinary street")
	await _tap(KEY_TAB)
	_check(s.flow=="journal" and s.ui._speaker_tag.text.contains("静音"),"journal reflects Master")
	await _tap(KEY_M)
	_check(not AudioServer.is_bus_mute(bus) and s.ui._speaker_tag.text.contains("开启"),"journal unmutes")
	await _tap(KEY_TAB)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_M)
	_check(s.flow=="pause" and AudioServer.is_bus_mute(bus) and s.ui._speaker_tag.text.contains("静音"),"mute from pause")
	await _tap(KEY_M)
	await _tap(KEY_ESCAPE)

func _run() -> void:
	photos = OS.get_environment("YH_PHOTOS")
	bus = AudioServer.get_bus_index("Master")
	g = load("res://main.tscn").instantiate()
	savefile = "user://v64-view-%d.cfg"%Time.get_ticks_usec()
	g._save_file = savefile
	root.add_child(g)
	await _step(5)
	s = g.story
	if "framing" in OS.get_cmdline_user_args():
		await _menu(0)
		await _visit("lookout",KEY_TAB,true)
		await _visit("market_vista_0",KEY_ESCAPE,true)
		g._show_menu()
		await _step()
		_check(g.player.visible,"other game modes restore player")
		print("V64_VIEWFINDER_FRAMING %d/%d"%[checks-failed,checks])
		quit(1 if failed else 0)
		return
	if "station" not in OS.get_cmdline_user_args():
		await _menu(0)
		await _test_mute()
		g.settings.options["reduced_motion"] = false
		await _role(0,.0,Vector3.BACK,false)
		await _role(1,.15,Vector3.LEFT,false)
		g.settings.options["reduced_motion"] = true
		await _role(2,1.65,Vector3.RIGHT,true)
		await _role(3,1.65,Vector3.BACK,false)
		await _visit("lookout",KEY_TAB,true)
		s._replay_job = 1
		_check(not s.can_watch(),"cannot watch while replaying")
		s._replay_job = -1
		s.trials.active = 0
		_check(not s.can_watch(),"cannot watch during a side challenge")
		s.trials.active = -1
		s.marks[0][1] = 9
		_check(not s.can_watch(),"cannot watch with a timed parcel")
		s.marks[0][1] = 0
		s.p.velocity = Vector3(0.,1.,7.)
		_check(not s.can_watch(),"cannot watch on a sprint")
		s.p.velocity = Vector3.ZERO
		await _step(12)
		_check(s.can_watch(),"resting on both feet permits a view")
	if "market" not in OS.get_cmdline_user_args():
		await _menu(2)
		_check(s.views().size()>=3,"station has optional views")
		for i in 3:
			g.settings.options["reduced_motion"] = (i%2==1)
			var id := "station_vista_%d"%i
			if s.views().has(id):
				await _visit(id,[KEY_ESCAPE,KEY_E,KEY_ENTER][i],true)
				await _step(16)
		_check(s.observations[2]&7==7 and s.remembered_views().size()>=3,"all views remembered")
		_check(s.marks[2]==[0,0,0] and s.selected[2]==0,"no compulsory story goals changed")
		g._show_menu()
		await _step()
		await _menu(2)
		_check(s.observations[2]&7==7 and s.remembered_views().size()>=3,"journal after re-entry")
	g._show_menu()
	await _step()
	_check(g.player.visible,"other game modes restore player")
	print("V64_PORTRAIT_PATH %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
