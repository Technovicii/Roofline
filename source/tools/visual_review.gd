extends SceneTree
## Native screenshot smoke. Use --script tools/visual_review.gd -- [destination].
## These are review compositions; every course is tested separately with real movement.
var game: Node
var out: String
var bad := 0

func _initialize() -> void:
	call_deferred("_run")

func _frame_capture(name: String) -> void:
	for i in 8:
		await physics_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img == null or img.is_empty():
		push_error("Screenshot unavailable " + name)
		bad += 1
		return
	var e := img.save_png(out.path_join(name + ".png"))
	if e != OK:
		bad += 1
	print(name, ": ", img.get_size(), " — ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draw calls")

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

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0] if not args.is_empty() else "/tmp/roofline-review"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280,720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await _frame_capture("01-menu")
	game.call("_select_course", 3)
	game.call("_start_challenge")
	await _frame_capture("02-rooftops")
	game.call("_toggle_atlas")
	await _frame_capture("03-map")
	game.call("_toggle_atlas")
	game.player.call("set_first_person", true)
	await _key(KEY_F6)
	await _key(KEY_F6)
	await _frame_capture("04-first-person-rain")
	game.call("_show_menu")
	await _key(KEY_F4)
	await _frame_capture("05-settings")
	quit(1 if bad else 0)
