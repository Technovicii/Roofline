extends SceneTree
## Review final scene art from actual gameplay cameras with the production HUD.
## Run on an isolated profile, then pass output directory and optional indices after --.
var game
var out: String

func _initialize() -> void:
	call_deferred("_run")

func _save(name: String, frames := 6) -> void:
	for i in range(frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty() or img.save_png(out.path_join(name+".png")) != OK:
		push_error("Image capture failed: "+name)
	print("CAPTURE ",name," draw=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if args.size() else "/tmp/roofline-v42-gallery"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1024,576)
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://gallery-review.cfg"
	root.add_child(game)
	await _save("00-title")
	game._start_free()
	for i in 5: await physics_frame
	await _save("00-city")
	game._show_menu()
	game.campaign.open()
	var choices: Array[int] = []
	for n in args.slice(1):
		if n.is_valid_int() and int(n) > 0 and int(n) <= 9:
			choices.append(int(n)-1)
	if choices.is_empty(): choices.assign(range(9))
	for idx in choices:
		game.campaign.archive.entries[idx].unlocked = true
		game.campaign.start_fresh(idx)
		for i in 5: await physics_frame
		game.player.set_first_person(idx in [1,3,5,7,8])
		await _save("chapter-%02d" % (idx+1))
		game.player.set_first_person(false)
		game.campaign.pause_game()
		game.campaign.back()
	game.campaign.leave()
	quit()
