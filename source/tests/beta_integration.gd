extends SceneTree
## Use the shipped scene and its normal keyboard/click entry points. No map
## or route data is mocked. The dispatch run itself is covered in dispatch tests.
var game: Node3D
var fail := 0
var total := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, reason: String) -> void:
	total += 1
	if not value: fail += 1
	print("PASS " if value else "FAIL ", reason)

func _tap(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)

func _click(b: Button) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = b.get_global_transform_with_canvas() * (b.size * .5)
		e.pressed = down
		root.push_input(e, true)

func _step(n: int = 2) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var host = load("res://main.tscn").instantiate()
	game = host
	host._save_file = "user://qa-demo2-%d.cfg" % Time.get_ticks_usec()
	var profile: String = host._save_file.get_basename()
	root.add_child(host)
	await _step(4)

	_check(ProjectSettings.get_setting("application/config/version") == "7.0.0-cinema",
		"V7 Cinema version in packaged project")
	_check(host.phase == "menu" and host.courses.size() == 4 and host.windmarks.points.size() == 20,
		"main menu, four city races and twenty exploration finds")
	var old_resources := [
		"res://game/trial/director.gd","res://game/workshop/editor.gd",
		"res://game/echo_share.gd","res://game/photo_mode.gd","res://game/roof_flow.gd",
	]
	for path in old_resources:
		_check(not ResourceLoader.exists(path), "retired resource not loaded or shipped: " + path.get_file())
	_check(host.get_node_or_null("WorldEnvironment/Cinema") != null or is_instance_valid(host.world.cinema),
		"V5 visual-grade system preserved")
	_check(is_instance_valid(host.city.get_node_or_null("NorthBankSkylift")), "V5 visual district still present")
	_check(host.player.visual.get_node_or_null("Head") != null or ResourceLoader.exists("res://game/courier.gdshader"), "V5 runner art still present")
	var phase: String = host.phase
	var gate_node: Node3D = host._gate_nodes[0]
	_tap(KEY_RIGHT)
	await _step()
	_check(host.course_index == 1 and host._gate_nodes[0] == gate_node
		and gate_node.global_position == host.gates[0], "course switch reuses the original gate and updates its position")
	_tap(KEY_LEFT)
	await _step()
	for old in [KEY_F12]:
		_tap(old)
		await _step()
		_check(host.phase == phase and not host.dispatch.active and not host.campaign.active and not host.escape.active,
			"retired shortcut is inactive: " + OS.get_keycode_string(old))
	_tap(KEY_F1)
	_tap(KEY_PAGEDOWN)
	_check(host.hud.help_visible and host.hud._guide_advanced, "original handbook now has a separate advanced movement page")
	_tap(KEY_PAGEUP)
	_check(not host.hud._guide_advanced, "basic controls still available")
	_tap(KEY_ESCAPE)
	_tap(KEY_TAB)
	await _step()
	_tap(KEY_F10)
	_tap(KEY_F9)
	await _step()
	_check(host._atlas_open and not host.dispatch.active and not host.escape.active, "map modal retains ownership of its inputs")
	_tap(KEY_ESCAPE)
	_tap(KEY_F4)
	await _step()
	_tap(KEY_F10)
	_tap(KEY_F9)
	await _step()
	_check(host.settings_open() and not host.dispatch.active and not host.escape.active, "settings modal retains ownership of its inputs")
	_tap(KEY_ESCAPE)
	await _step()
	_tap(KEY_F10)
	await _step(4)
	_check(host.dispatch.active and not host.campaign.active and host.phase != "menu",
		"F10 opens independent courier mode")
	_tap(KEY_ESCAPE)
	await _step(4)
	_check(host.phase == "menu" and not host.dispatch.active and host.hud.visible,
		"Esc returns from courier board to the original menu")
	if host.phase != "menu": host._show_menu()  # Continue remaining diagnostics.
	await _step()
	_click(host.hud.dispatch_button)
	await _step(4)
	_check(host.dispatch.active and not host.campaign.active, "mouse opens courier board")
	_tap(KEY_ESCAPE)
	await _step(4)
	if host.phase != "menu": host._show_menu()
	_tap(KEY_B)
	await _step(4)
	_check(host.phase == "chapter_select" and host.campaign.active and not host.dispatch.active,
		"B opens authored campaign, not courier mode")
	_check(host.campaign.archive.entries.size() == 22, "twenty-two chapters exist in shipped campaign")
	_tap(KEY_ESCAPE)
	await _step(4)
	if host.phase != "menu": host._show_menu()
	_tap(KEY_F9)
	await _step(4)
	_check(host.escape.active and not host.campaign.active and not host.dispatch.active and host.phase != "menu",
		"F9 opens independent escape without disturbing the campaign or courier")
	_tap(KEY_ENTER)
	await _step(8)
	_check(host.escape.active and host.phase == "play" and not paused,"escape starts through its regular keyboard entry")
	_tap(KEY_F1)
	await _step()
	_check(host.escape.active and host.phase == "guide" and paused,"escape handbook freezes the chase")
	_tap(KEY_ESCAPE)
	await _step()
	_check(host.escape.active and host.phase == "play" and not paused,"leaving handbook resumes escape")
	root.focus_exited.emit()
	await _step()
	_check(host.escape.active and host.phase == "pause" and paused,"losing focus freezes the escape chase")
	host._show_menu()
	await _step(4)
	_check(not host.escape.active and host.phase == "menu" and host.city.is_inside_tree() and host.hud.visible,
		"leaving escape restores the city front menu")
	_click(host.hud.escape_button)
	await _step(4)
	_check(host.escape.active, "escape also opens by clicking the menu card")
	host._show_menu()
	await _step(4)
	_tap(KEY_F8)
	await _step(4)
	_check(host.settings_open() and host.city._low_spec and not host.world.cinema.lens.visible,
		"F8 still opens integrated-GPU profile, not a former mode")
	_tap(KEY_ESCAPE)
	await _step(4)
	_tap(KEY_T)
	await _step(4)
	_check(host.lessons.active and not host.dispatch.active and not host.campaign.active, "T enters original movement training")
	host._show_menu()
	await _step()
	_click(host.hud.secondary)
	await _step(12)
	_check(host.phase == "play" and host.free_run and host.windmarks.visible,
		"free roam retained with the original windmarks")
	_check(float(host.player.call("get_speed")) < .1,"escape auto-run does not leak into original free roam")
	_tap(KEY_F9)
	_tap(KEY_F12)
	await _step()
	_check(host.phase == "play" and host.free_run and not paused,
		"no combo or camera overlay takes over free roam")
	root.focus_exited.emit()
	await _step()
	_check(host.phase == "pause" and paused, "focus loss pauses traversal instead of leaving held input active")
	_tap(KEY_ESCAPE)
	await _step()
	_check(host.phase == "play" and not paused, "explicit resume after focus loss")
	host._show_menu()
	root.remove_child(host)
	host.free()
	for entry in DirAccess.get_files_at("user://"):
		if entry.begins_with(profile.get_file()):
			DirAccess.remove_absolute("user://" + entry)
	print("Beta integration: ", total, " checks; ", fail, " failures")
	quit(1 if fail else 0)
