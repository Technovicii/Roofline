extends SceneTree
## Uses the actual city course/menu and public inputs. Targets small UX fixes
## independently of the Blender assets and the shared pursuit patches.
var game
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _tick(n := 3) -> void:
	for i in n:
		await physics_frame

func _tap(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)

func _check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ",msg)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-beta3-polish-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _tick()
	_check(game.phase == "menu", "Beta 3 loads to the real main menu")
	var pan: float = game._pan_time
	await _tick(10)
	_check(game._pan_time > pan, "unobstructed menu has a slow live cover drift")
	game.settings.options.reduced_motion = true
	await _tick(2)
	pan = game._pan_time
	await _tick(10)
	_check(is_equal_approx(game._pan_time,pan), "reduced motion also holds the cover still")
	game.settings.options.reduced_motion = false
	_tap(KEY_F4)
	await _tick(2)
	pan = game._pan_time
	await _tick(10)
	_check(game.settings.is_open() and is_equal_approx(game._pan_time,pan), "opening settings holds the menu camera")
	_tap(KEY_ESCAPE)
	await _tick()
	game.hud.start_requested.emit()
	await _tick(12)
	_tap(KEY_ESCAPE)
	await _tick()
	_check(game.phase=="pause" and game.hud.finish_data.text.contains("检查点 00 /"), "timed trial pause reports live progress")
	_check(game.hud.finish_data.text.contains("坠落 0"), "timed trial pause reports falls")
	var clock: float = game.elapsed
	await _tick(8)
	_check(is_equal_approx(game.elapsed,clock), "pause does not run the timer")
	_tap(KEY_ESCAPE)
	await _tick(3)
	_check(game.phase=="play" and game.elapsed > clock, "Esc resumes the same timed run")
	game.previous_splits = PackedFloat32Array([20.0])
	game.elapsed = 19.40
	game._reach_gate()
	_tap(KEY_ESCAPE)
	await _tick()
	_check(game.hud.result_stats.text.contains("快 0.60 秒"), "pause shows past checkpoint delta, not running stopwatch delta")
	game._show_menu()
	game.hud.free_requested.emit()
	await _tick()
	_tap(KEY_ESCAPE)
	await _tick()
	_check(game.hud.finish_data.text.contains("探索进度  00 / 20"), "free roam pause reports collectible progress")
	print("BETA3_POLISH %d/%d" % [checks-failures,checks])
	quit(1 if failures else 0)
