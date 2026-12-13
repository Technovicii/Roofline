extends SceneTree
## Run normally AND with -- --low-spec. Use a private save + existing V4 prefs.
const Profile = preload("res://game/graphics_profile.gd")
const Keys = preload("res://game/keybindings.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _expect(ok: bool, detail: String) -> void:
	if not ok: failures += 1
	checks += 1
	print("PASS " if ok else "FAIL ", detail)

func _tap(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)

func _run() -> void:
	_expect(Profile.integrated("Intel(R) UHD Graphics 620", RenderingDevice.DEVICE_TYPE_OTHER), "Intel UHD GL identification")
	_expect(Profile.integrated("AMD Radeon(TM) Graphics", RenderingDevice.DEVICE_TYPE_OTHER), "AMD Radeon integrated GL identification")
	for gpu in ["NVIDIA GeForce RTX 5060", "AMD Radeon RX 6700 XT", "Intel(R) Arc(TM) B580 Graphics", "Unknown"]:
		_expect(not Profile.integrated(gpu, RenderingDevice.DEVICE_TYPE_OTHER), "avoid false detection: " + gpu)
	_expect(is_equal_approx(Profile.scale_for(Vector2i(3840, 2160), 0), 0.25), "UHD target capped")
	_expect(is_equal_approx(Profile.scale_for(Vector2i(640, 360), 2), 1.0), "small window never supersampled")

	var initial_fps := Engine.max_fps
	var game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-gpu-%s.cfg" % Time.get_ticks_usec()
	var save_path: String = game._save_file
	var path: String = save_path.get_basename() + "-comfort.cfg"
	var cfg := ConfigFile.new()
	var binds: Array = Keys.DEFAULTS.duplicate()
	binds[0] = KEY_I
	cfg.set_value("comfort", "quality", 1)
	cfg.set_value("comfort", "birds", false)
	cfg.set_value("controls", "revision", 4)
	cfg.set_value("controls", "positions", binds)
	cfg.save(path)
	root.add_child(game)
	await process_frame
	var page = game.settings
	var forced := "--low-spec" in OS.get_cmdline_user_args()
	var low := Profile.IGPU
	_expect(page.options.quality == (low if forced else 1) and page.keys == binds, "load V4 profile and preserve bindings")
	game.world.apply_preset(2)
	cfg.load(path)
	_expect(cfg.get_value("comfort","quality") == 1 and cfg.get_value("comfort","preset") == 2, "F6 weather save preserves pre-launch quality")
	var focus := root.gui_get_focus_owner()
	var original_size := root.get_visible_rect()
	_tap(KEY_F3)
	_expect(page._stats.visible and page._stats_line.is_visible_in_tree() and "FPS" in page._stats_line.text and root.gui_get_focus_owner() == focus, "F3 performance strip is visible without stealing focus")
	_tap(KEY_F3)
	_expect(not page._stats.visible, "F3 hides on demand")
	_tap(KEY_F8)
	_expect(page.visible and page._index == 5 and page.options.quality == low, "F8 opens and previews iGPU")
	_expect(root.gui_get_focus_owner() == page._panel and root.get_visible_rect() == original_size, "UI focus and logical size")
	var fx: Dictionary = game.world.get_effects()
	_expect(not fx.shadows and not fx.rain_particles and not fx.birds and not game.world.environment.glow_enabled, "no shadow, bird, rain or glow work")
	_expect(game.city._low_spec, "preview selects economical city rendering")
	_expect(page.options.shadows and page.options.rain_particles and not page.options.birds, "independent original toggles retained")
	_expect(root.msaa_3d == Viewport.MSAA_DISABLED and root.scaling_3d_scale <= 1.0 and Engine.max_fps in range(1,61), "3D budget active")
	var gfx = page.graphics
	if DisplayServer.get_name() == "headless":
		# Exercise the same Window.size_changed path used by the F11 toggle
		# without taking over a developer's actual desktop.
		var original_window := root.size
		for size in [Vector2i(1280,720), Vector2i(1920,1080), Vector2i(2560,1440),
				Vector2i(3440,1440), Vector2i(3840,2160), Vector2i(800,450)]:
			root.size = size
			await process_frame
			var expected := Vector2i(960,540) if size.x >= 960 else Vector2i(800,450)
			var scale := minf(1.0,540.0/size.y)
			_expect(gfx.target == expected and is_equal_approx(root.scaling_3d_scale,scale)
					and root.get_visible_rect() == original_size and root.gui_get_focus_owner() == page._panel,
					"resize preserves canvas and focus: %s at %s" % [size,scale])
		root.size = original_window
		await process_frame
	for i in 55: gfx._sample(1.0/20.0)
	_expect(gfx.tier == 0, "short hitch does not resize")
	for i in 80: gfx._sample(1.0/20.0)
	_expect(gfx.tier == 1, "sustained pressure steps down")
	for i in 120: gfx._sample(1.0/20.0)
	_expect(gfx.tier == 2, "lowest budget reached")
	for i in 1200: gfx._sample(1.0/42.0)
	_expect(gfx.tier == 2, "midrange frame times hold steady")
	for i in 900: gfx._sample(1.0/60.0)
	_expect(gfx.tier == 1, "sustained fast frames restore detail")
	_tap(KEY_DOWN)
	_tap(KEY_DOWN)
	_tap(KEY_LEFT)
	_expect(page.options.shadows and not game.world.get_effects().shadows, "locked effects cannot change hidden preferences")
	_tap(KEY_F8)
	_expect(page.options.quality == 1 and root.scaling_3d_scale == 1 and Engine.max_fps == initial_fps, "F8 restores V4 profile, native scale and frame limit")
	_expect(not game.city._low_spec, "full city rendering restored")
	_tap(KEY_ESCAPE)
	_expect(game.phase == "menu" and root.gui_get_focus_owner() == focus and page.options.quality == (low if forced else 1), "cancel restores focus and starting graphics")
	_tap(KEY_F4)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = page._panel.get_global_transform_with_canvas() * page.QUICK_RECT.get_center()
	for down in [true, false]:
		click.pressed = down
		root.push_input(click.duplicate(), true)
	_expect(page.options.quality == (1 if forced else low), "quick graphics mouse target")
	if forced: _tap(KEY_F8)
	_tap(KEY_ENTER)
	cfg.load(path)
	_expect(cfg.get_value("comfort","quality") == low and cfg.get_value("controls","positions") == binds, "manual save commits low-spec without affecting remaps")
	page._load_options()
	_expect(page.options.quality == low and not page._temporary_quality, "persistent fourth profile")
	game._start_challenge()
	await physics_frame
	_tap(KEY_F8)
	_expect(page.visible and paused and page.options.quality == low, "F8 during play cannot silently switch to high")
	_tap(KEY_ESCAPE)
	_expect(game.phase == "play" and not paused, "resume existing run")
	game.free()
	_expect(Engine.max_fps == initial_fps, "clean exit restores limits")
	for file in [path, save_path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Graphics profile checks: ", checks, "; failures: ", failures)
	quit(1 if failures else 0)
