extends "res://tests/v64_journal.gd"
## Viewpoints are optional. This fixture probes landmark, roof and manual
## navigation without moving any progress bits except in isolated test state.

func _lines() -> String:
	var out := PackedStringArray()
	for element in s.ui.screen.find_children("*","Label",true,false):
		if element.is_visible_in_tree(): out.append(element.text)
	return "\n".join(out)

func _target(d: int) -> void:
	var state: Array = s.marks[d].duplicate()
	s.marks[d][0] = 8
	s.selected[d] = 0
	s.nav.reset()
	s.nav.panel = 0
	s.nav.show_nav = true
	var spot: Vector3 = s.stage.anchors.task_a
	var initial: Vector3 = s.p.global_position
	var ui = s.ui.compass
	for pair in [[5.,-8.,true],[12.,-8.,true],[13.5,-8.,false],[5.,8.,true],[12.,8.,true],[13.5,8.,false],[4.,-2.,false],[4.,2.,false],[3.,-6.,true]]:
		s.p.global_position = spot+Vector3(pair[0],pair[1],0.)
		s.nav.guide()
		_check(ui._at_wall==pair[2],"d%d wall band x %.1f y %.1f"%[d,pair[0],pair[1]])
		if pair[2]:
			var vertical := "上方" if pair[1]<0. else "下方"
			_check(ui._secondary_line().begins_with(vertical),"The compass preserves the correct vertical direction")
	s.nav.focus("optional_npc",s.stage.anchors.optional_npc)
	s.nav.guide()
	_check(ui.handle=="optional_npc" and not ui._at_wall,"pinned resident discards entrance")
	# A 2D manual pin releases at 3.1 metres horizontally, regardless of
	# elevation. At 4m it should stay a pin without offering a false route.
	s.p.global_position = spot + Vector3(4.,-6.,0.)
	s.nav.focus("@pin",spot)
	s.nav.guide()
	_check(ui.handle=="@pin" and not ui._at_wall,"manual horizontal pin is not an entrance")
	s.p.global_position = spot + Vector3(2.,-6.,0.)
	s.nav.guide()
	_check(s.nav.override=="","2D point releases near footprint")
	_check(ui._at_wall and ui.handle=="task_a","restored real target")
	s._clean = true
	s.nav.guide()
	_check(not ui.visible,"clean view is clean")
	s._clean = false
	s.p.global_position = initial
	s.marks[d] = state
	s.nav.reset()

func _layer_buttons() -> void:
	var atlas = s.ui.paper_atlas
	var center: Vector2 = atlas.get_global_transform_with_canvas()*(atlas.size*.53)
	await _click(center,MOUSE_BUTTON_WHEEL_UP)
	await _click(center,MOUSE_BUTTON_LEFT,Vector2(-22.,20.))
	var zoom: float = atlas.zoom
	var pan: Vector2 = atlas.pan
	for i in [1,2,0]:
		await _button(["综合","街面","高处"][i])
		_check(s.ui.paper_atlas==atlas and s.nav.atlas_layer==i and atlas.floor_view==i,"same atlas instance and layer")
		_check(atlas.zoom==zoom and atlas.pan==pan,"view scale and origin unchanged")
	await _click(center,MOUSE_BUTTON_RIGHT)

func _probe_pins(d: int) -> void:
	var initial: Array = s.marks[d].duplicate()
	await _tap(KEY_TAB)
	_check(s.flow=="journal","journal d%d"%d)
	await _step(18)
	_bounds("default")
	if d==0: await _layer_buttons()
	for id in ["task_a","task_b","optional_a","optional_b","optional2_a","optional2_b","visitor_0","visitor_1","optional_npc","lookout","exit"]:
		if not s.stage.anchors.has(id): continue
		s.chart_pin(id,s.stage.anchors[id])
		await _step(4)
		_check(_lines().contains("地图标记") and _lines().contains(s.nav.title(id)),"pin note "+id)
		var hint: Dictionary = s.nav.advise(id)
		if hint.has("approach"):
			_check(_lines().contains(str(hint.approach)),"right foothold "+id)
		_bounds("pin "+id)
		if hint.has("via"):
			s.nav.pin_access()
			s.open_journal()
			await _step(4)
			_check(_lines().contains("入口参考") and _lines().contains(str(hint.via_name)),"via "+id)
			_bounds("via "+id)
	await _button("挑战")
	_check(s.nav.override=="" and s.nav.panel==2,"changing to trial shows actual instructions")
	s.chart_pin("@pin",Vector3(15.,26.,16.))
	await _step(4)
	_check(_lines().contains("自由标记"),"manual pin does not claim an entrance")
	await _button("委托")
	_check(s.nav.override=="" and s.nav.panel==0,"task tab follows the selected job")
	await _button("回执")
	for id in s.views():
		var found := false
		for record in s.ui.paper_atlas.pins:
			if record.id==id: found = true
		_check(found,"optional vista listed "+id)
		s.chart_pin(id,s.stage.anchors[id])
		await _step(4)
		_check(_lines().contains("观景") and _lines().contains(str(s.nav.advise(id).approach)),"vista guide "+id)
		_bounds("vista "+id)
	s.chart_back()
	await _step(4)
	_check(s.marks[d]==initial and s.nav.override=="","markers never advance jobs")
	await _tap(KEY_TAB)

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g._save_file = "user://qa-pins-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(5)
	s = g.story
	await _tap(KEY_F5)
	dimensions = int(root.get_visible_rect().size.x)
	await _step(20)
	_bounds("entry")
	for d in 3:
		if s.flow!="shelf": s.show_shelf()
		s.travel(d)
		await _step(45)
		_check(s.flow=="play","district "+str(d))
		await _target(d)
		await _probe_pins(d)
	g._show_menu()
	await _step()
	print("V64_STREET_NOTES %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
