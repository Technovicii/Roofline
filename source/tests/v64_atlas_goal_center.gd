extends "res://tests/v64_atlas_sessions.gd"
## Recenter out-of-view goals from the footer with the exact user input.
## Keep the pins, selected level, zoom, passage and story data untouched.
func _find_center() -> Button:
	for n in s.ui.screen.find_children("*","Button",true,false):
		if n.is_visible_in_tree() and n.accessibility_name.begins_with("在地图定位 "): return n
	return null

func _run() -> void:
	g=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-atlas-goal-center-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(8)
	await _tap(KEY_F5)
	s=g.story
	await side(0)
	# Begin at the ordinary advisory goal, not an invented debug objective.
	await _tap(KEY_TAB)
	var goal: String=s.nav.current()
	var target: Vector3=s.nav.current_position(goal)
	var atlas=s.ui.paper_atlas
	var q:=Vector2(target.x,target.z)
	_check(not goal.is_empty() and q.is_finite(),"ordinary first contact has a known world location")
	if goal.is_empty(): quit(1);return
	atlas.zoom=3.4
	atlas.pan=Vector2(signf(-q.x+.01)*atlas.bounds.x,-atlas.bounds.y)
	atlas.constrain()
	s.ui.select_layer(2)
	var button:=_find_center()
	_check(is_instance_valid(button) and not button.tooltip_text.is_empty(),"footer is a visible, described target locator")
	if not is_instance_valid(button): quit(2);return
	var flags: Array=s.marks.duplicate(true)
	var prev: Vector2=atlas.pan
	var size: Vector2=atlas.size
	await _click(button.get_global_transform_with_canvas()*(button.size*.5))
	var on_map: Vector2=atlas.project(q)
	_check(atlas.pan!=prev and Rect2(Vector2.ZERO,size).grow(-15).has_point(on_map),"primary click exposes a previously off-screen goal")
	_check(atlas.zoom==3.4 and atlas.floor_view==2 and s.nav.current()==goal and s.marks==flags,"centering goal respects survey mode and story")
	var photo := OS.get_environment("ROOFLINE_ATLAS_CENTER_PHOTO")
	if not photo.is_empty() and DisplayServer.get_name()!="headless":
		for _j in 2: RenderingServer.force_draw(false,1./60.)
		_check(root.get_texture().get_image().save_jpg(photo,.93)==OK,"native map image after centering the active goal")
	# Manually chosen location remains a floor-neutral pin. Exercise
	# keyboard activation as a separate path because this works from Tab.
	var custom:=Vector3(96.,s.p.position.y,38.)
	s.chart_pin("@pin",custom)
	await _step(10)
	atlas=s.ui.paper_atlas
	atlas.pan=Vector2(-atlas.bounds.x,-atlas.bounds.y)
	atlas.constrain()
	button=_find_center()
	_check(is_instance_valid(button) and button.accessibility_name.contains("自由标记"),"manual pin has its own explicit locate action")
	if is_instance_valid(button):
		button.grab_focus()
		await _tap(KEY_ENTER)
		q=Vector2(custom.x,custom.z)
		_check(Rect2(Vector2.ZERO,atlas.size).grow(-15).has_point(atlas.project(q)),"Enter centers the manually placed pin")
		_check(s.nav.current()=="@pin" and s.nav.custom==custom and s.marks==flags,"manual pin and its progress are neither altered nor cleared")
	var survey_pan: Vector2=atlas.pan
	var survey_level: int=atlas.floor_view
	await _tap(KEY_TAB)
	await _tap(KEY_TAB)
	_check(s.ui.paper_atlas.pan==survey_pan and s.ui.paper_atlas.floor_view==survey_level and s.ui.paper_atlas.zoom==3.4,"reopening preserves map survey and layer")
	g.call("_show_menu")
	g.queue_free()
	await _step(12)
	print("V64_ATLAS_GOAL_CENTER checks=",checks," failures=",failed)
	quit(int(failed>0))
