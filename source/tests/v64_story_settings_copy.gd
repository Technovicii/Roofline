extends "res://tests/v64_pilot.gd"
## Real F4 input in free-roam menu and while a district is mounted.
## Intent: hints describe the mode without changing its options or route.
var screenshots:=""

func _initialize(): run.call_deferred()

func save_proof(label:String)->void:
	if screenshots.is_empty(): return
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	check(not image.is_empty() and image.save_png(screenshots.path_join(label+".png"))==OK,"settings screenshot "+label)

func quality_hint(prefs: Node, story_context: bool):
	await tap(KEY_F4)
	await tap(KEY_TAB)
	check(prefs._index==5,"Tab selects graphics")
	var quality: String = prefs._comfort_hint()
	check(("完整光影" in quality)==story_context,"context-specific graphics note")
	check(prefs.FONT.get_string_size(quality,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<906.,"graphics note fits the panel")
	save_proof("story-quality" if story_context else "city-quality")
	await tap(KEY_DOWN)
	check(prefs._index==6,"keyboard can still select weather")
	var weather: String = prefs._comfort_hint()
	check(("不会改变当前街区" in weather)==story_context and ("F6" in weather)!=story_context,"weather note describes the active mode")
	check(prefs.FONT.get_string_size(weather,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<906.,"weather note fits the panel")
	if story_context: save_proof("story-weather")

func run():
	await launch_game()
	if opengl:
		screenshots=OS.get_environment("ROOFLINE_SETTINGS_PROOF")
		if not screenshots.is_empty(): DirAccess.make_dir_recursive_absolute(screenshots)
	game._show_menu()
	await ticks(15)
	var prefs: Node = game.settings
	await quality_hint(prefs,false)
	await tap(KEY_ESCAPE)
	await tap(KEY_F5)
	if not await visit(1):
		await report("STORY_SETTINGS_COPY")
		return
	var original: Dictionary = prefs.options.duplicate(true)
	await quality_hint(prefs,true)
	await tap(KEY_UP)
	await tap(KEY_RIGHT)
	check(prefs._index==5 and prefs.options.quality==3,"real input sets integrated profile")
	check("绘制帧间隔" in prefs._comfort_hint() and "F3" in prefs._comfort_hint(),"F3 is described as render timing")
	await tap(KEY_ESCAPE)
	check(prefs.options==original and not prefs.is_open() and story.flow=="pause","cancel returns to the existing pause panel")
	await tap(KEY_ESCAPE)
	check(prefs.options==original and story.flow=="play","cancel restores actual settings and live district")
	await report("STORY_SETTINGS_COPY")
