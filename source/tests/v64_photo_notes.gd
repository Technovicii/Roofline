extends "res://tests/v64_atlas_keyboard.gd"
## Point-of-interest preview is opt-in. F5 and Tab are real inputs; the
## markers here are issued by the same chart_pin call as map interactions.
func _card():
	return s.ui.paper_atlas.get_node_or_null("StreetPhoto")

func _exercise(i:int,id:String) -> void:
	var a=s.ui.paper_atlas
	var card=_card()
	_check(is_instance_valid(card) and not card.visible,"opt in "+id)
	if not is_instance_valid(card):return
	var file:String=card.SITES[i][id][0]
	_check(card.path.ends_with("/"+file+".jpg") and card.image.texture==null,"one lazy photograph "+file)
	var before: Array=s.marks.duplicate(true)
	var goal:String=s.nav.current()
	var cursor:Vector2=a.size*.65
	a.zoom_at(cursor,2.5)
	var zoom:float=a.zoom
	var pan:Vector2=a.pan
	await _button("看入口照片")
	await _step(18)
	_check(card.visible and card.image.texture!=null,"real photo loaded "+file)
	var original:int=a.floor_view
	await _frame(file,true)
	var snapped:Vector2=a.get_global_rect().get_center()
	await _click(snapped,MOUSE_BUTTON_WHEEL_UP)
	_check(card.visible and zoom==a.zoom,"wheel cannot change hidden map")
	await _click(snapped)
	_check(not card.visible and a==s.ui.paper_atlas and s.nav.current()==goal and a.pan==pan and zoom==a.zoom and a.floor_view==original,"closing preserves survey and marker")
	await _button("看入口照片")
	await press(KEY_ENTER,true)
	_check(not card.visible and a.has_focus() and s.nav.current()==goal,"keyboard shortcut returns to actual map, no hidden keyboard")
	await press(KEY_ENTER,true)
	await _button("看入口照片")
	await _button("街面")
	_check(not card.visible and a.floor_view==1,"using a map layer returns to map")
	await _button("看入口照片")
	await _button("定位自己")
	_check(not card.visible and s.nav.current()==goal,"locate does not replace marker")
	var wanted:Vector3=s.nav.current_position(goal)
	await _button("看入口照片")
	_check(card.visible,"photo open before centering target")
	await _button("定位  ")
	_check(not card.visible and a.floor_view==1 and is_equal_approx(a.zoom,zoom) and s.nav.current()==goal,"target location dismisses photo, no reset")
	_check(a.key_position.distance_to(Vector2(wanted.x,wanted.z))<.01,"keyboard point matches selected landmark")
	_check(s.marks==before and s.flow=="journal","no progress or dialog side effects")
	
func _run() -> void:
	folder=OS.get_environment("YH_PHOTOS")
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-photos-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(5)
	s=g.story
	await _tap(KEY_F5)
	dimensions=int(root.size.x)
	for d in 3:
		if s.flow!="shelf":s.show_shelf()
		s.travel(d)
		for frame in 900:
			await process_frame
			if s.flow=="play":break
		await _step(16)
		await _tap(KEY_TAB)
		await _step(18)
		_check(s.flow=="journal" and _card()==null,"never show a photo for an unrelated actor")
		# Looking at unrelated tasks and free-roam points never shows
		# a leftover building address. Request pins for real locations.
		var ids:=["task_a","task_b"]
		if d==1:ids.append("harbor_winch")
		for id in ids:
			s.chart_pin(id,s.stage.anchors[id])
			await _step(8)
			await _exercise(d,id)
			s.nav.pin_access()
			s.open_journal()
			await _step(6)
			_check(s.nav.current()=="@via" and is_instance_valid(_card()),"entrance retains correct photo")
			s.chart_pin("@pin",Vector3(10.,1.,10.))
			await _step(6)
			_check(_card()==null,"no stale photo")
		s.track(0)
		await _step(6)
		g.settings.options.reduced_motion=true
		s.marks[d][0]=8
		s.open_journal()
		await _step(6)
		_check(_card()!=null,"accepted, unfinished task")
		if _card()!=null:
			await _button("看入口照片")
			_check(_card().motion==null and _card().visible,"reduced motion")
			await _tap(KEY_TAB)
			_check(s.flow=="play","one Tab to return to play")
			await _tap(KEY_TAB)
			await _step(6)
			_check(_card()!=null and not _card().visible,"no persistent overlay")
			await _button("回执")
			_check(_card()==null,"reading separate letters keeps the map clean")
		g.settings.options.reduced_motion=false
		await _tap(KEY_TAB)
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(8)
	print("V64_PHOTO_NOTES %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
