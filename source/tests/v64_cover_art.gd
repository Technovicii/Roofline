extends "res://tests/v63_menu.gd"
## V6.4 hero ticket: real run still, native hit area and scale stay independent.
func _run() -> void:
	var wanted := OS.get_environment("ROOFLINE_COVER_PHOTOS")
	if not wanted.is_empty() and DirAccess.make_dir_recursive_absolute(wanted)!=OK:
		quit(2);return
	folder=wanted if DisplayServer.get_name()!="headless" else ""
	game=load("res://main.tscn").instantiate()
	game.set("_save_file","user://v64-cover-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await _step(10)
	ui=game.hud
	var hero: Button=ui.story_button
	var still: Texture2D=hero.get("_postcard")
	_check(still!=null and still.get_size()==Vector2(656,200),"uses packaged play capture")
	_check(hero.accessibility_name=="剧情模式 · 三声收到","accessible header keeps original action")
	var version:=false
	for node in ui._landing.find_children("*","Label",true,false):
		if node.text=="V 6 . 4": version=true
	_check(version,"title shows the correct version on the cover")
	var sizes := [Vector2i(800,450),Vector2i(1366,768)]
	if DisplayServer.get_name()=="headless": sizes = [Vector2i(1366,768)]
	for dimensions in sizes:
		root.size=dimensions
		await _step(25)
		_bounds()
		var frame:=hero.get_global_rect()
		_frame("cover-%dx%d"%[dimensions.x,dimensions.y])
		_move(hero)
		await _step(12)
		_check(frame.is_equal_approx(hero.get_global_rect()),"hover art never shifts clickable bounds")
		_click(hero)
		await _step(16)
		_shelf()
		var photos: Array[String] = []
		var crop_ok := true
		for photo in game.story.ui.screen.find_children("*","TextureRect",true,false):
			if not is_instance_valid(photo.texture) or not photo.texture.resource_path.contains("/v64/portraits/"): continue
			photos.append(photo.texture.resource_path.get_file())
			crop_ok = crop_ok and photo.stretch_mode==TextureRect.STRETCH_KEEP_ASPECT_COVERED and photo.mouse_filter==Control.MOUSE_FILTER_IGNORE
			crop_ok = crop_ok and photo.texture.get_width()>=900 and photo.texture.get_height()>=300
		_check(crop_ok and photos==["market.jpg","harbor.jpg","station.jpg"],"all three live-district photographs cover without blocking")
		_frame("shelf-%dx%d"%[dimensions.x,dimensions.y])
		_key(KEY_ESCAPE)
		await _step(12)
		_check(not game.story_active() and hero.has_focus(),"access back from district shelf")
	game.queue_free()
	await _step(9)
	print("V64_COVER ",passed," checks; failures=",failed)
	quit(int(failed>0))
