extends SceneTree
## UI pass: F5, letter and practice tabs, controller-free mouse submission,
## pointer zoom, panning, keyboard close and real scaled windows.
var g
var s
var checks := 0
var failed := 0
var folder := ""
var dimensions := 0
var seen := {}

func _initialize() -> void: _run.call_deferred()

func _check(condition: bool, note: String) -> void:
	checks += 1
	if not condition: failed += 1
	print("OK " if condition else "FAIL ",note)

func _step(n := 4) -> void:
	for _i in n: await process_frame

func _tap(code: Key, count := 1) -> void:
	for _i in count:
		for down in [true,false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = down
			root.push_input(e,true)
		await _step(2)

func _move(q: Vector2, delta := Vector2.ZERO, mask := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = q
	e.global_position = q
	e.relative = delta
	e.button_mask = mask
	root.push_input(e,true)
	
func _click(q: Vector2, button := MOUSE_BUTTON_LEFT, drag := Vector2.ZERO) -> void:
	_move(q)
	for down in [true,false]:
		if not down and drag!=Vector2.ZERO: _move(q+drag,drag,MOUSE_BUTTON_MASK_LEFT)
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = q if down else q+drag
		e.global_position = e.position
		root.push_input(e,true)
	await _step(4)

func _button(prefix: String) -> void:
	for gui in s.ui.screen.find_children("*","Button",true,false):
		if not gui.visible or not gui.text.begins_with(prefix): continue
		var pos: Vector2 = gui.get_global_transform_with_canvas()*(gui.size*.5)
		await _click(pos)
		_check(true,"pressed "+prefix)
		return
	_check(false,"no button for "+prefix)

func _bounds(note: String) -> void:
	var space := Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(2.)
	var over := []
	var buttons := []
	for item in s.ui.screen.find_children("*","Control",true,false):
		if not item.is_visible_in_tree(): continue
		if not item is Label and not item is Button: continue
		var box: Rect2 = item.get_global_rect()
		if not space.encloses(box): over.append([item.text,box])
		if not item is Button: continue
		for other in buttons:
			if other.intersects(box.grow(-1.)): over.append([item.text,"overlap",box,other])
		buttons.append(box)
	if over.size(): print("OVERFLOW ",note,": ",over)
	_check(over.is_empty(),"%d %s clear text, no spill"%[dimensions,note])

func _frame(name: String, keep := false) -> void:
	await _step(17)
	if s.flow!="play": _bounds(name)
	if folder.is_empty() or DisplayServer.get_name()=="headless": return
	if dimensions!=1366 and not keep: return
	for _i in 2: RenderingServer.force_draw(false,1./60.)
	var snap := root.get_texture().get_image()
	_check(snap.save_jpg(folder.path_join("%d_%s.jpg"%[dimensions,name]),.93)==OK,name+" snap "+str(snap.get_size()))

func _modal_wheels(d: int) -> void:
	s._tuning[d] = {}
	s._field_operation(1)
	await _step()
	var panel = s.console
	var origin: Vector2 = panel.origin()
	var confirm: Vector2 = origin+panel.CONFIRM.get_center()
	await _click(confirm)
	_check(s.flow=="console" and panel.errors==1,"click invalid leaves console intact")
	await _frame("console_%d_wrong"%d,true)
	match d:
		0: await _click(origin+Vector2(207,222),MOUSE_BUTTON_LEFT,Vector2(192,0))
		1: await _click(origin+Vector2(172,226),MOUSE_BUTTON_LEFT,Vector2(63,-63))
		2:
			for i in [0,1,1,2]:
				await _click(origin+Vector2(142+205*i,196))
	_check(panel.ready_now(),"mouse solved console "+str(d))
	await _frame("console_%d_ready"%d,true)
	await _click(origin+panel.CLOSE.get_center())
	_check(s.flow=="play","release mouse cancel without losing state")

func _tour(d: int) -> void:
	if s.flow!="shelf": s.show_shelf()
	s.travel(d)
	await _step(32)
	var heading := "district_%d"%d
	_check(s.flow=="play",heading+" active")
	if s.flow!="play": return
	# In this test the world camera stays at the authored spawn.
	if d==0:
		await _tap(KEY_F2)
		await _step(8)
		var hidden := true
		for item in s.ui.overlay.get_children():
			if item is Control and item.is_visible_in_tree(): hidden = false
		_check(hidden,"clean view contains no residual panel")
		await _frame("clean",true)
		await _tap(KEY_F2)
		await _step(8)
		await _frame("spawn")
	await _tap(KEY_TAB)
	await _frame(heading+"_jobs",true)
	if d==0:
		await _button("回执")
		_check(s.nav.panel==1,"mail tab selected")
		await _frame("mail")
		await _button("挑战")
		_check(s.nav.panel==2,"challenge tab selected")
		await _frame("trials")
		await _button("委托")
		_check(s.nav.panel==0,"returned to tasks")
		await _button("罗盘")
		_check(not s.nav.show_nav,"muting compass")
		await _button("罗盘")
		_check(s.nav.show_nav,"unmuting compass")
		var atlas = s.ui.paper_atlas
		var center: Vector2 = atlas.get_global_transform_with_canvas()*(atlas.size*.49)
		await _click(center,MOUSE_BUTTON_WHEEL_UP)
		_check(atlas.zoom>1.,"pointer zoom")
		var previous: Vector2 = atlas.pan
		await _click(center,MOUSE_BUTTON_LEFT,Vector2(-20,28))
		_check(atlas.pan.distance_to(previous)>5.,"drag pan")
		await _click(center,MOUSE_BUTTON_RIGHT)
		_check(atlas.zoom==1. and atlas.pan==Vector2.ZERO,"right click resets map")
		var open: Vector2 = atlas.get_global_transform_with_canvas()*atlas.project(Vector2(-104.,-96.))
		await _click(open)
		_check(s.nav.override!="","target selected on map")
		await _frame("pin")
		if s.nav.override!="": await _button("清除标记")
		_check(s.nav.override=="","pin dismissed")
		await _tap(KEY_TAB)
		await _tap(KEY_F1)
		await _frame("help")
		await _button("滑翔操作")
		await _frame("glide_help")
		var steer := false
		for each in s.ui.screen.find_children("*","Label",true,false):
			if each.text.contains("沿视线缓转"):
				steer = each.text.contains(s.Keys.caption("back")+" 减速时") and each.text.contains(s.Keys.caption("forward")+" 沿视线")
		_check(steer,"brake and steer manual follows actual binding")
		await _tap(KEY_ESCAPE)
	else: await _tap(KEY_TAB)
	if s.flow!="play": s.resume()
	for j in 3:
		var old: int = s.marks[d][j]
		for flag in [8,9,15]:
			s.marks[d][j] = flag
			s.track(j)
			await _step()
			_bounds("d%d j%d flag%d"%[d,j,flag])
			if j==0 and flag==9: await _frame(heading+"_landmark",true)
		s.marks[d][j] = old
	for j in s.trials.enabled():
		s.trials.show(s,j)
		await _step()
		_bounds("d%d trial%d"%[d,j])
	s.resume()
	await _modal_wheels(d)

func _run() -> void:
	folder = OS.get_environment("YH_PHOTOS")
	g = load("res://main.tscn").instantiate()
	var file := "user://qa-journal-%d.cfg"%Time.get_ticks_usec()
	g._save_file = file
	root.add_child(g)
	await _step(3)
	s = g.story
	await _tap(KEY_F5)
	_check(s.flow=="shelf","F5")
	if s.flow!="shelf":
		quit(1)
		return
	var sizes := [Vector2i(800,450),Vector2i(1366,768),Vector2i(1920,1080)]
	if DisplayServer.get_name()=="headless": sizes = [Vector2i(1280,720)]
	if OS.get_environment("ROOFLINE_SMALL_JOURNAL")=="1":
		sizes = [Vector2i(800,450),Vector2i(640,360)]
	for dims in sizes:
		dimensions = dims.x
		root.size = dims
		await _step(5)
		await _frame("shelf",true)
		for d in 3:
			await _tour(d)
		s.show_shelf()
	g._show_menu()
	await _step()
	print("V64_JOURNAL %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
