extends SceneTree
## Exercise the actual game and menu. Never load or change the player's profile.
var game
var page
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(value: bool, message: String) -> void:
	checks += 1
	print(("PASS " if value else "FAIL ") + message)
	if not value: failures += 1

func tap(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	root.push_input(e)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e)

func click(at: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = page._panel.get_global_transform_with_canvas() * at
	ev.pressed = true
	root.push_input(ev, true)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev, true)

func wait_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-settings-%s.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await wait_ticks(4)
	page = game.get("settings")
	if page == null:
		push_error("Missing in-game settings hook")
		quit(1)
		return
	expect(page._path.begins_with("user://qa-settings-"), "settings do not use real profile")
	var defaults: Dictionary = page.DEFAULTS.duplicate()
	if page.Graphics.recommend_igpu(): defaults.quality = page.Graphics.IGPU
	expect(page.options == defaults, "defaults on first run")
	tap(KEY_F4)
	expect(page.visible and page.is_open() and game.phase == "settings", "F4 opens above menu")
	if "--settings-shot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await wait_ticks(8)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/roofline-settings.png")
	var idx: int = game.course_index
	tap(KEY_Q)
	tap(KEY_E)
	tap(KEY_TAB)
	expect(page._index == 5 and not game._atlas_open and game.course_index == idx, "no map or course input leaks")
	tap(KEY_TAB)
	tap(KEY_RIGHT)
	expect(is_equal_approx(game.player.get_comfort().sensitivity, 1.05), "sensitivity preview")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	expect(is_equal_approx(game.player.get_comfort().fov, 78.0), "field of view preview")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	expect(not game.player.get_comfort().toggle_sprint and game.player.get_comfort().reduced_motion, "comfort options preview")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	expect(AudioServer.get_bus_volume_db(0) < 0, "audio preview")
	tap(KEY_DOWN)
	if page.options.quality == 2:
		tap(KEY_RIGHT)
	expect(page.options.quality == page.Graphics.IGPU and root.msaa_3d == Viewport.MSAA_DISABLED, "integrated GPU preset")
	tap(KEY_RIGHT)
	expect(game.world.get_effects().quality == 0 and root.msaa_3d == Viewport.MSAA_DISABLED, "performance preset")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	expect(game.world.preset == 2, "weather preview")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	var fx: Dictionary = game.world.get_effects()
	expect(not fx.shadows and not fx.rain_particles and not fx.birds, "independent effects")
	tap(KEY_ESCAPE)
	expect(not page.is_open() and game.phase == "menu" and paused, "Esc returns to menu")
	expect(page.options == defaults and game.world.preset == 0 and game.world.get_effects().shadows == (defaults.quality != page.Graphics.IGPU), "cancel rolls back rendering")
	expect(not FileAccess.file_exists(page._path), "cancel does not save preview")
	tap(KEY_F4)
	await wait_ticks(2)
	click(Vector2(32 + 176, 149 + 24))
	expect(is_equal_approx(game.player.get_comfort().sensitivity, 0.35), "mouse slider position")
	click(Vector2(32 + 300, 149 + 24 + 51*2))
	expect(not game.player.get_comfort().toggle_sprint, "mouse toggles switch")
	click(Vector2(813, 500))
	expect(not page.is_open() and game.phase=="menu" and FileAccess.file_exists(page._path), "mouse save and return")
	page._reset()
	page._load_options()
	expect(is_equal_approx(game.player.get_comfort().sensitivity, 0.35) and not page.options.toggle_sprint, "preferences survive reload")
	game.world.apply_preset(2)
	var read := ConfigFile.new()
	expect(read.load(page._path)==OK and read.get_value("comfort","preset") == 2, "sky shortcut is persisted")
	game._start_challenge()
	await wait_ticks(6)
	tap(KEY_F4)
	var started: float = game.elapsed
	await wait_ticks(8)
	expect(is_equal_approx(game.elapsed, started) and paused and page.is_open(), "clock and movement freeze")
	tap(KEY_HOME)
	tap(KEY_ENTER)
	expect(game.phase=="play" and not paused and page.options == defaults, "defaults and resume")
	await wait_ticks(4)
	expect(game.elapsed > started and game.current_gate == 0, "timer resumes without restart")
	tap(KEY_ESCAPE)
	tap(KEY_F4)
	tap(KEY_F4)
	expect(game.phase == "pause" and paused, "return to paused menu")
	game._show_menu()
	read.set_value("comfort", "sensitivity", 402.0)
	read.set_value("comfort", "fov", "bad")
	read.set_value("comfort", "toggle_sprint", -10)
	read.set_value("comfort", "quality", -3)
	read.save(page._path)
	page._load_options()
	expect(is_equal_approx(page.options.sensitivity, 2.0) and page.options.fov == 77 and page.options.toggle_sprint and page.options.quality == 0, "malformed settings recover safely")
	for path in [page._path, game._save_file]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Settings checks: ", checks, "; failures: ", failures)
	quit(1 if failures else 0)
