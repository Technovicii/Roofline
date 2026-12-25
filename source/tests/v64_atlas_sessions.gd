extends "res://tests/v64_atlas_keyboard.gd"
## Confirm the route planner does not lose the view every time the player
## looks up from the map. No gameplay or save progress should change.
func side(d: int) -> void:
	if s.flow!="shelf": s.show_shelf()
	s.travel(d)
	for _i in 420:
		if s.flow=="play": break
		await _step(1)
	_check(s.flow=="play" and s.current==d,"district loaded: "+str(d))

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-atlas-sessions-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(10)
	await _tap(KEY_F5)
	s = g.story
	await side(0)
	var mounted_id := int(s.stage.get_instance_id())
	s.show_shelf()
	await _step(7)
	var cta: Button
	for button in s.ui.screen.find_children("*","Button",true,false):
		if button.text.begins_with("继续探索"): cta = button
	_check(is_instance_valid(cta) and cta.has_focus() and cta.accessibility_name.ends_with(str(s.data().name)),"current district has a focused, named resume action")
	if is_instance_valid(cta): cta.pressed.emit()
	await _step(7)
	_check(s.flow=="play" and s.stage.get_instance_id()==mounted_id,"resume card does not reload the area")
	await _tap(KEY_TAB)
	var atlas = s.ui.paper_atlas
	var market_index := int(atlas.spatial.get_instance_id())
	_check(atlas.zoom==1.0 and atlas.pan==Vector2.ZERO and atlas.floor_view==0,"first market view is unmodified")
	var at_street := ""
	var at_high := ""
	for id in s.stage.anchors:
		var feet: Vector3 = s.stage.anchors[id]
		if feet.y<4.6 and at_street.is_empty(): at_street = id
		if feet.y>=4.6 and at_high.is_empty(): at_high = id
	_check(not at_street.is_empty() and not at_high.is_empty(),"real market has goal anchors at two distinct elevations")
	s.nav.override = at_street
	s.ui.select_layer(1)
	_check(s.ui._layer_key.text.begins_with("▲"),"street layer never claims a street goal is above it")
	s.ui.select_layer(2)
	_check(s.ui._layer_key.text.begins_with("↓"),"a street goal remains clear when high geometry is shown")
	s.nav.override = at_high
	s.ui.select_layer(1)
	_check(s.ui._layer_key.text.begins_with("↑"),"high goal points precisely to high layer")
	s.ui.select_layer(2)
	_check(s.ui._layer_key.text.begins_with("▲"),"high layer never claims a high goal is below it")
	s.nav.override = "@pin"
	s.ui.select_layer(1)
	_check(s.ui._layer_key.text.begins_with("▲"),"manual free pin does not imply an invented height")
	s.nav.clear_mark()
	s.ui.select_layer(0)
	await press(KEY_ENTER,true)
	await press(KEY_EQUAL)
	await press(KEY_EQUAL)
	for _i in 12: await press(KEY_RIGHT,false,true)
	s.ui.select_layer(2)
	var first := Vector2(atlas.key_position)
	var first_pan := Vector2(atlas.pan)
	var first_zoom := float(atlas.zoom)
	var marks: Array = s.marks.duplicate(true)
	_check(first_pan.length()>2. and first_zoom>1.1 and atlas.floor_view==2,"pan, zoom and high level set through real input")
	await _tap(KEY_TAB)
	await _tap(KEY_TAB)
	atlas = s.ui.paper_atlas
	_check(s.flow=="journal" and atlas.pan==first_pan and atlas.zoom==first_zoom and atlas.floor_view==2,"Tab round-trip preserves survey")
	_check(atlas.spatial.get_instance_id()==market_index,"same mounted district shares its static map index")
	_check(atlas.terrain.size()==s.stage.atlas.size(),"shared index includes every staged footprint")
	_check(not atlas.has_focus() and atlas.key_position==first,"keyboard cursor remembered without stealing focus")
	await press(KEY_ENTER,true)
	_check(atlas.has_focus() and atlas.key_position==first,"keyboard shortcut resumes last map point")
	await side(1)
	await _tap(KEY_TAB)
	atlas = s.ui.paper_atlas
	_check(atlas.zoom==1. and atlas.pan==Vector2.ZERO and atlas.floor_view==0,"harbor starts with its own survey")
	_check(atlas.spatial.get_instance_id()!=market_index,"a different mounted district has its own footprint index")
	s.ui.select_layer(1)
	var far: Vector2 = atlas.get_global_rect().position+atlas.size*Vector2(.23,.33)
	await _click(far,MOUSE_BUTTON_WHEEL_UP)
	var harbor_pan := Vector2(atlas.pan)
	var harbor_zoom := float(atlas.zoom)
	_check(harbor_zoom>1.,"setup a different harbor view")
	await side(0)
	await _tap(KEY_TAB)
	atlas = s.ui.paper_atlas
	_check(atlas.pan==first_pan and atlas.zoom==first_zoom and atlas.floor_view==2 and atlas.key_position==first,"market view survives leaving the district")
	await side(1)
	await _tap(KEY_TAB)
	atlas = s.ui.paper_atlas
	_check(atlas.pan==harbor_pan and atlas.zoom==harbor_zoom and atlas.floor_view==1,"harbor does not inherit the market view")
	_check(s.marks==marks,"view changes did not edit any quests")
	g.call("_show_menu")
	await _step(6)
	await _tap(KEY_F5)
	await side(0)
	await _tap(KEY_TAB)
	atlas = s.ui.paper_atlas
	_check(atlas.zoom==1. and atlas.pan==Vector2.ZERO and atlas.floor_view==0 and not atlas.key_position.is_finite(),"new story session starts with a fresh view")
	g.call("_show_menu")
	g.queue_free()
	await _step(12)
	print("V64_ATLAS_SESSIONS checks=",checks," failures=",failed)
	quit(int(failed>0))
