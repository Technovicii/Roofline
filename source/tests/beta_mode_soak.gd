extends SceneTree
## Follow the normal menu shortcuts and pause controls through repeated mode
## switches. Warm the scene and compare live nodes only after deferred frees.
var game
var faults: Array[String] = []

func _initialize() -> void:
	_start.call_deferred()

func _expect(ok: bool, hint: String) -> void:
	if not ok:
		faults.append(hint)
		printerr("FAIL ", hint)

func _tap(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event)

func _ticks(n := 3) -> void:
	for i in n: await physics_frame

func _cycle(cycle: int) -> void:
	_tap(KEY_B)
	await _ticks()
	_expect(game.campaign.active and game.phase == "chapter_select", "B selector cycle %d" % cycle)
	var beta_chapter := cycle%2 == 1
	_tap(KEY_END if beta_chapter else KEY_0)
	_tap(KEY_ENTER)
	await _ticks(13)
	_expect(game.campaign.active and game.campaign.index == (12 if beta_chapter else 9) and game.phase == "play", "fresh accessible advanced chapter")
	_expect(not game.city.is_inside_tree(), "campaign unmounts city, not just hides it")
	var old_elapsed: float = game.elapsed
	_tap(KEY_F1)
	await _ticks()
	_expect(game.phase == "guide" and paused and game.hud.handbook.is_visible_in_tree()
		and not game.hud.menu.is_visible_in_tree() and is_equal_approx(old_elapsed,game.elapsed),
		"advanced handbook opens without consuming campaign time")
	_tap(KEY_ESCAPE)
	await _ticks()
	_expect(game.phase == "play" and not paused and not game.hud.visible, "closing handbook returns to campaign HUD")
	root.focus_exited.emit()
	await _ticks()
	_expect(game.phase == "pause" and paused, "campaign safe on Alt-Tab")
	game._show_menu()
	await _ticks()
	_expect(game.city.is_inside_tree() and game.world.chapter_profile == -1 and game.phase == "menu", "menu restores original city / sky")

	_tap(KEY_F10)
	await _ticks()
	_tap(KEY_ENTER)
	await _ticks(13)
	_expect(game.dispatch.active and game.phase == "play" and game.city.is_inside_tree(), "courier starts on original city")
	_tap(KEY_F1)
	await _ticks()
	_expect(game.phase == "guide" and paused, "handbook can pause dispatch session")
	_tap(KEY_F1)
	await _ticks()
	_expect(game.phase == "play" and not paused, "F1 dismisses guide during dispatch")
	root.focus_exited.emit()
	await _ticks()
	_expect(game.phase == "pause" and paused, "dispatch safe on Alt-Tab")
	_tap(KEY_F4)
	await _ticks()
	_expect(game.settings_open() and paused, "settings can overlay a paused courier run")
	_tap(KEY_ESCAPE)
	await _ticks()
	_expect(game.phase == "pause" and paused, "closing settings does not resume courier time")
	game._show_menu()
	await _ticks()

	_tap(KEY_F9)
	await _ticks()
	_tap(KEY_ENTER)
	await _ticks(29)
	_expect(game.escape.active and game.phase=="play" and not paused and game.player._escape_run,
		"escape enters an actual auto-run after dispatch")
	_expect(not game.city.is_inside_tree(),"escape unmounts unrelated city shapes")
	root.focus_exited.emit()
	await _ticks()
	_expect(game.phase=="pause" and paused,"escape pauses on loss of focus")
	_tap(KEY_F4)
	await _ticks()
	_expect(game.settings_open() and paused,"display settings can overlay pursuit pause")
	_tap(KEY_ESCAPE)
	await _ticks()
	_expect(game.phase=="pause" and paused,"closing settings preserves pursuit pause")
	game._show_menu()
	await _ticks()
	_expect(not game.escape.active and not game.player._escape_run
		and game.sound._pressure<0.0 and game.city.is_inside_tree(),"escape restores normal controller, audio and city")

	var residual := 0
	for n in game.find_children("*","Node",true,false):
		if is_instance_valid(n) and n.has_meta("dispatch_marker"):
			residual += 1
	_expect(residual == 0, "no courier pad left on the front page")
	_expect(game.phase == "menu" and not game.campaign.active and not game.dispatch.active, "all modes leave cleanly")

func _start() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://soak-beta-%d.cfg" % Time.get_ticks_usec()
	var profile: String = game._save_file.get_basename().get_file()
	root.add_child(game)
	await _ticks(3)
	var nodes: Array[int] = []
	for i in 12:
		await _cycle(i)
		await _ticks(7)
		nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	var endpoint := nodes[-1]
	_expect(endpoint <= nodes[2] + 4, "live node count does not grow over nine warmed cycles: %s" % str(nodes))
	for filename in DirAccess.get_files_at("user://"):
		if filename.begins_with(profile): DirAccess.remove_absolute("user://" + filename)
	print("Mode soak: ", nodes.size(), " three-mode cycles; node samples ", nodes, "; failures ", faults.size())
	quit(1 if not faults.is_empty() else 0)
