extends SceneTree
## Real keyboard events rather than Input.action_press: stale physical bindings,
## incorrect alternate slots or action leakage should make this suite fail.
const Keys = preload("res://game/keybindings.gd")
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

func send_key(key: Key, pressed: bool, printed: Key = KEY_NONE, repeat: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = printed if printed != KEY_NONE else key
	e.physical_keycode = key
	e.pressed = pressed
	e.echo = repeat
	e.shift_pressed = pressed and key == KEY_SHIFT
	e.ctrl_pressed = pressed and key == KEY_CTRL
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(key: Key) -> void:
	send_key(key, true)
	send_key(key, false)

func click(at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = page._panel.get_global_transform_with_canvas() * at
		ev.pressed = pressed
		root.push_input(ev, true)

func ticks(count: int = 3) -> void:
	for i in range(count):
		await physics_frame

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-bindings-%s.cfg" % Time.get_ticks_usec()
	var path: String = game._save_file.get_basename() + "-comfort.cfg"
	var old := ConfigFile.new()
	old.set_value("comfort", "toggle_sprint", false)
	old.set_value("comfort", "volume", 70)
	old.save(path)
	root.add_child(game)
	await ticks(5)
	page = game.settings
	if page == null or page._path != path:
		push_error("Cannot use isolated bindings profile")
		quit(1)
		return
	expect(page.options.toggle_sprint and game.player.get_comfort().toggle_sprint and page.options.volume == 70, "V3 profile defaults to tap while preserving audio")
	expect(Keys.caption("crouch", 1) == "C" and Keys.caption("gear") == "G" and Keys.caption("sprint") == "Shift", "primary and alternate captions")
	tap(KEY_F4)
	tap(KEY_K)
	expect(page.is_open() and page._key_page and game.phase == "settings", "keyboard opens controls page")
	if "--bindings-shot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await ticks(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/roofline-bindings.png")
	tap(KEY_SPACE)
	tap(KEY_S)
	expect(page.keys[0] == KEY_S and page.keys[1] == KEY_W and Keys.caption("forward") == "W", "occupied key swaps without applying draft")
	tap(KEY_RIGHT)
	tap(KEY_SPACE)
	tap(KEY_F4)
	tap(KEY_ENTER)
	tap(KEY_M)
	expect(page.is_open() and page._listen and page._key_index == 6 and page.keys[6] == KEY_E, "reserved shortcuts cannot close settings or steal bindings")
	tap(KEY_ESCAPE)
	expect(not page._listen and page._key_page and page.is_open(), "Escape only cancels active capture")
	tap(KEY_ESCAPE)
	expect(page.keys == Keys.DEFAULTS and game.phase == "menu", "Escape discards the entire draft")
	tap(KEY_F4)
	click(page.KEY_TAB_RECT.get_center())
	click(page._key_rect(4).get_center())
	expect(page._key_page and page._key_index == 4 and page._listen, "mouse opens tab and selects sprint")
	send_key(KEY_Z, true, KEY_Y)
	send_key(KEY_Z, false, KEY_Y)
	expect(page.keys[4] == KEY_Z and not page._listen, "computer layout does not override physical position")
	var changes := {5: KEY_P, 9: KEY_U, 10: KEY_T, 11: KEY_I, 17: KEY_H, 16: KEY_J}
	for slot in changes:
		click(page._key_rect(slot).get_center())
		tap(changes[slot])
	click(page._footer(2).get_center())
	var cfg := ConfigFile.new()
	expect(not page.is_open() and cfg.load(path) == OK and cfg.get_value("controls", "revision", 0) == 4 and cfg.get_value("controls", "positions", []) == page.keys, "mouse save writes full V4 profile")
	expect(game.hud.menu_shortcuts.text.contains("P") and game.hud.handbook_keys[1].text == "Z", "menu and handbook captions update immediately")
	Keys.install(Keys.DEFAULTS)
	page._load_options()
	expect(Keys.caption("jump") == "P" and Keys.caption("gear") == "H" and Keys.caption("crouch", 1) == "J", "new captions persist on reload")
	# Hold the modal open to isolate game bindings from menu shortcuts.
	tap(KEY_F4)
	for i in range(Keys.ACTIONS.size()):
		var action: String = Keys.ACTIONS[i]
		send_key(page.keys[i], true)
		var active := Input.is_action_pressed(action)
		send_key(page.keys[i], false)
		expect(active and not Input.is_action_pressed(action), "physical press/release %s: %s" % [Keys.label(page.keys[i]), action])
	send_key(KEY_SHIFT, true)
	expect(not Input.is_action_pressed("sprint"), "old shift no longer bound")
	send_key(KEY_SHIFT, false)
	await ticks()
	tap(KEY_ESCAPE)
	game._start_challenge()
	await ticks(5)
	send_key(KEY_Z, true)
	await ticks()
	send_key(KEY_Z, true, KEY_NONE, true)
	await ticks()
	send_key(KEY_Z, false)
	await ticks()
	expect(game.player.sprint_enabled(), "sprint stays on after release and ignores autorepeat")
	send_key(KEY_Z, true)
	await ticks()
	send_key(KEY_Z, false)
	await ticks()
	expect(not game.player.sprint_enabled(), "second tap returns to normal movement")
	game._show_menu()
	game.campaign.open()
	game.campaign.start(0)
	await ticks(6)
	if not game.campaign.active or not is_instance_valid(game.campaign.stage):
		push_error("Could not start chapter for controls test")
		quit(1)
		return
	# Separate the question of which key activates a supply from its location.
	game.campaign._pickup_gear(game.campaign.data.gear[0].point)
	tap(KEY_G)
	tap(KEY_R)
	expect(not game.campaign.stock.is_empty() and game._total_falls == 0, "old item and checkpoint keys no longer fire in a chapter")
	tap(KEY_H)
	expect(game.campaign.stock.is_empty(), "rebound gear key consumes a real supply")
	tap(KEY_U)
	expect(game._total_falls == 1, "rebound checkpoint key retries the chapter")
	tap(KEY_F4)
	tap(KEY_K)
	var paused_at: float = game.elapsed
	await ticks()
	expect(game.settings_open() and page._key_page and is_equal_approx(game.elapsed, paused_at), "opening bindings during a chapter freezes its clock")
	tap(KEY_HOME)
	tap(KEY_ENTER)
	await ticks()
	expect(Keys.caption("sprint") == "Shift" and Keys.caption("gear") == "G" and page.options.volume == 70, "Home restores this tab only")
	send_key(KEY_SHIFT, true)
	await ticks()
	send_key(KEY_SHIFT, false)
	await ticks()
	expect(game.player.sprint_enabled(), "physical Shift toggles by default")
	tap(KEY_F4)
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	page._load_options()
	expect(not page.options.toggle_sprint and not game.player.sprint_enabled(), "V4 explicit hold preference survives reload")
	send_key(KEY_SHIFT, true)
	await ticks()
	var held: bool = game.player.sprint_enabled()
	send_key(KEY_SHIFT, false)
	await ticks()
	expect(held and not game.player.sprint_enabled(), "hold option only sprints while down")
	var invalid := Keys.DEFAULTS.duplicate()
	invalid[4] = KEY_W
	cfg.set_value("controls", "positions", invalid)
	cfg.save(path)
	page._load_options()
	expect(page.keys == Keys.DEFAULTS and Keys.caption("sprint") == "Shift" and Keys.from_profile([KEY_F4]) == Keys.DEFAULTS, "reject duplicate and incomplete profiles")
	game._show_menu()
	for f in [path, game._save_file, game.campaign.archive.path]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("Key binding checks: ", checks, "; failures: ", failures)
	quit(1 if failures else 0)
