extends SceneTree
## Render the actual V4 menu, binding sheet and four challenge chapters with the shipping scene.
var game
var out: String
var fails := 0
func _initialize() -> void:
	call_deferred("_run")

func _capture(label: String, pause_frames: int = 7) -> void:
	for frame in pause_frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image or image.is_empty() or image.save_png(out.path_join(label+".png")) != OK:
		fails += 1
	print(label, " • ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draw calls")

func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if not args.is_empty() else "/tmp/roofline-v4-review"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280,720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await _capture("01-cover")
	await _key(KEY_F4)
	await _key(KEY_K)
	await _capture("02-keybindings")
	await _key(KEY_ESCAPE)
	await _key(KEY_B)
	if game.phase != "chapter_select":
		printerr("B did not open selector")
		quit(1); return
	await _capture("03-campaign")
	game.campaign.selection(5)
	await _capture("04-challenge-page")
	for i in range(5,9):
		game.campaign.archive.entries[i].unlocked = true
		game.campaign.start_fresh(i)
		if not is_instance_valid(game.campaign.stage) or game.campaign.data.is_empty():
			printerr("Could not open chapter ", i+1)
			fails += 1
			continue
		for frame in 6:
			await physics_frame
		if i % 2 == 1:
			game.player.set_first_person(true)
		await _capture("chapter-%02d" % (i+1))
		game.player.set_first_person(false)
		game.campaign.pause_game()
		game.campaign.back()
	game.campaign.leave()
	game._start_free()
	await _capture("09-city-preserved")
	quit(1 if fails else 0)
