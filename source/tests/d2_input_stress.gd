extends SceneTree
## Reproducible rapid input/pause/reset stress. Separate from the authored
## input-driven finish tests: invalid button combinations are intentional.
var game
var rng := RandomNumberGenerator.new()
var keys: Array[Key] = [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_SHIFT,KEY_C,KEY_E,KEY_Q,KEY_F,KEY_V]
var risk := 0
var states := {}
var peak := 0.0
var start: String
var ticks_per_seed := 980

func _initialize() -> void:
	_run.call_deferred()

func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	e.shift_pressed = down and key == KEY_SHIFT
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(key: Key, ticks: int = 1) -> void:
	_key(key,true)
	for i in ticks: await physics_frame
	_key(key,false)

func _release() -> void:
	for k in keys: _key(k,false)

func _look(point: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = point
	e.screen_relative = point
	if DisplayServer.get_name() == "headless":
		# Headless Godot cannot capture a pointer; reorient the existing
		# controller instead. Physical key events still drive all movement.
		game.player.yaw -= point.x * game.player.sensitivity
		return
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--soak-ticks="):
			ticks_per_seed=clampi(int(argument.get_slice("=",1)),980,144000)
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://stress-d2-%d.cfg" % Time.get_ticks_usec()
	start = game._save_file.get_basename()
	root.add_child(game)
	game._start_free()
	var runner: CharacterBody3D = game.player
	for seed_value: int in [2443,5216,41098]:
		rng.seed = seed_value
		_release()
		game._reset_course()
		_key(KEY_W,true)
		_key(KEY_SHIFT,true)
		await physics_frame
		_key(KEY_SHIFT,false)
		var held := [true,false,false,false,false,false,false,false,false,false,false]
		for i in ticks_per_seed:
			await physics_frame
			if i > 21 and i % 8 == 0:
				var index := rng.randi_range(0,keys.size()-1)
				held[index] = not held[index]
				_key(keys[index],held[index])
			if i % 117 == 30:
				_look(Vector2(rng.randf_range(-140,140),rng.randf_range(-90,90)))
			if i % 129 == 101:
				await _tap(KEY_R)
			if i % 139 == 95:
				var before := runner.position
				await _tap(KEY_ESCAPE)
				for frame in 3: await physics_frame
				if not paused or runner.position != before: risk += 1
				await _tap(KEY_ESCAPE)
			var speed := Vector2(runner.velocity.x,runner.velocity.z).length()
			peak = maxf(speed,peak)
			states[runner.get("state")] = true
			if not runner.position.is_finite() or not runner.velocity.is_finite() or speed > 27.0:
				risk += 1
			if not is_instance_valid(runner.get("camera")) or not (runner.get("camera") as Camera3D).transform.is_finite():
				risk += 1
			if game.phase != "play" or paused: risk += 1
	_release()
	await _tap(KEY_R)
	for i in 35: await physics_frame
	if not runner.is_on_floor() or runner.velocity.length() > 0.08: risk += 1
	if peak < 7.0 or states.size() < 6: risk += 1  # A sterile drive must fail.
	for path in DirAccess.get_files_at("user://"):
		if path.begins_with(start.get_file()): DirAccess.remove_absolute("user://" + path)
	print("Input stress: ",ticks_per_seed*3," seeded play ticks, states=", states.keys(),
		", peak horizontal speed=", snappedf(peak,.01), ", invariant violations=", risk)
	quit(1 if risk else 0)
