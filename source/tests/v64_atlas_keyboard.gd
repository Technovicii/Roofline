extends "res://tests/v64_journal.gd"
## No cursor warping or mock callback: travel from F5, route actual GUI keys,
## prove the resulting pin in the director, then return directly with Tab.
func press(code: Key, ctrl := false, shift := false, repeat := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.ctrl_pressed = ctrl
	event.shift_pressed = shift
	event.pressed = true
	event.echo = repeat
	root.push_input(event,true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event,true)
	await _step(4)

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-atlas-key-profile-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(12)
	await _tap(KEY_F5)
	s = g.story
	_check(s.flow=="shelf","real F5 opens story shelf")
	s.travel(0)
	for i in 270:
		if s.flow=="play": break
		await _step(1)
	_check(s.flow=="play","market loaded")
	await _tap(KEY_TAB)
	_check(s.flow=="journal","Tab opens map and jobs")
	var a: Control = s.ui.paper_atlas
	await press(KEY_ENTER,true)
	_check(a.has_focus() and a.key_position.is_finite(),"keyboard shortcut focuses a valid world point")
	var home: Vector2 = a.key_position
	await press(KEY_RIGHT)
	_check(a.key_position.x>home.x and is_equal_approx(a.key_position.y,home.y),"arrow moves east only")
	var step: float = a.key_position.x-home.x
	await press(KEY_RIGHT,false,true)
	_check(a.key_position.x-home.x>step*3.,"Shift fast move")
	await press(KEY_EQUAL)
	_check(a.zoom>1.,"keyboard can zoom")
	for i in 8: await press(KEY_EQUAL)
	_check(a.zoom==5.5,"zoom stops at documented limit")
	for i in 48: await press(KEY_DOWN,false,true)
	var q: Vector2 = a.project(a.key_position)
	_check(Rect2(Vector2.ZERO,a.size).has_point(q),"zoomed panning keeps cursor visible")
	_check(a.key_position.y<=a.bounds.y and a.pan.y<=a.bounds.y,"keyboard never escapes district bounds")
	var zoomed: float = a.zoom
	var original_goal: String = s.nav.current()
	await press(KEY_END)
	_check(a.zoom==zoomed and a.key_position.distance_to(home)<.01 and s.nav.current()==original_goal,"End finds runner without losing zoom or changing the objective")
	for i in 8: await press(KEY_DOWN,false,true)
	var locate: Button
	for button in s.ui.screen.find_children("*","Button",true,false):
		if button.text=="定位自己": locate = button
	_check(is_instance_valid(locate),"visible map locate action")
	if is_instance_valid(locate): await _click(locate.get_global_rect().get_center())
	_check(a.zoom==zoomed and a.key_position.distance_to(home)<.01 and s.nav.current()==original_goal,"pointer locate resets only the view and cursor")
	if not a.has_focus(): await press(KEY_ENTER,true)
	await press(KEY_HOME)
	_check(a.zoom==1. and a.pan==Vector2.ZERO and a.key_position.distance_to(home)<.01,"Home returns to survey around player")
	for i in 4: await press(KEY_LEFT,false,true)
	for i in 3: await press(KEY_UP,false,true)
	var chosen: Vector2 = a.key_position
	var active: String = s.nav.current()
	await press(KEY_ENTER,false,false,true)
	_check(s.nav.current()==active and is_instance_valid(a),"holding Enter cannot repeatedly mark")
	await press(KEY_ENTER)
	var next: Control = s.ui.paper_atlas
	_check(s.nav.override!="" and s.nav.current()!="","Enter creates a real tracked target")
	_check(next!=a and next.has_focus() and next.key_position.distance_to(chosen)<.01,"map redraw preserves keyboard focus and location")
	var shot := OS.get_environment("ROOFLINE_ATLAS_PHOTO")
	if not shot.is_empty() and DisplayServer.get_name()!="headless":
		for i in 2: RenderingServer.force_draw(false,1./60.)
		var image := root.get_texture().get_image()
		_check(image.save_jpg(shot,.92)==OK,"keyboard map captured at %s"%image.get_size())
	await press(KEY_ENTER,true)
	_check(not next.has_focus(),"shortcut can exit map focus")
	await press(KEY_ENTER,true)
	_check(next.has_focus(),"map focus can be reentered after release")
	# Tab focus is independent of an interrupted mouse capture. The release
	# can be delivered to a different app, so exercise the root signal between.
	var pixel: Vector2 = next.get_global_rect().get_center()
	_move(pixel)
	var down := InputEventMouseButton.new()
	down.position = pixel
	down.global_position = pixel
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	root.push_input(down,true)
	await _step(2)
	_check(next._drag,"actual map press captures the pointer")
	var pan_before: Vector2 = next.pan
	var mark_before: String = s.nav.override
	root.focus_exited.emit()
	_move(pixel+Vector2(41,16),Vector2(41,16),MOUSE_BUTTON_MASK_LEFT)
	var up: InputEventMouseButton = down.duplicate()
	up.position += Vector2(41,16)
	up.global_position = up.position
	up.pressed = false
	root.push_input(up,true)
	await _step(2)
	_check(not next._drag and next.pan==pan_before and s.nav.override==mark_before,"focus loss followed by release cannot move the map or mark a point")
	await _button("罗盘")
	_check(not s.nav.show_nav and s.nav.override==mark_before,"turning compass off still keeps the marked point")
	await _button("清除标记")
	_check(not s.nav.show_nav and s.nav.override=="","clearing a marker does not turn compass back on")
	await _tap(KEY_TAB)
	_check(s.flow=="play" and not is_instance_valid(s.ui.paper_atlas),"Tab still returns directly to game")
	g.call("_show_menu")
	g.queue_free()
	await _step(12)
	print("V64_ATLAS_KEYBOARD checks=",checks," failures=",failed)
	quit(int(failed>0))
