extends SceneTree
## Verify the ordinary play screens remain clear; teaching is opt-in.
var game
var fail := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _step(n := 3) -> void:
	for i in n:
		await physics_frame

func _tap(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e)

func _check(value: bool, reason: String) -> void:
	count+=1
	if not value: fail+=1
	print("PASS " if value else "FAIL ",reason)

func _run() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-clearhud-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await _step()
	game.hud.start_requested.emit()
	await _step()
	_check(game.phase=="play" and not game.hud.coach_text.visible and not game.hud.traversal_hint.visible,"city starts without floating movement instructions")
	game.player.action_performed.emit("蹬墙跑")
	await _step()
	_check(not game.hud.action_panel.visible,"ordinary action emits no popup")
	_tap(KEY_F1)
	await _step()
	_check(game.hud.handbook.visible and paused,"player can explicitly open move guide")
	game._show_menu()
	game._start_training()
	await _step(9)
	_check(game.lessons.active and game.hud.training,"dedicated tutorial is still available")
	game._show_menu()
	_tap(KEY_B); await _step()
	_tap(KEY_END); await _step()
	_tap(KEY_ENTER); await _step()
	_check(game.campaign.active and game.phase=="play" and game.campaign._info().hint.is_empty(),"ordinary campaign goal has no autoplay coach")
	_tap(KEY_ESCAPE); await _step()
	_check(game.campaign.active and game.phase=="pause" and not game.campaign._info().briefing.is_empty(),"authored route advice stays available in pause")
	game._show_menu()
	_tap(KEY_F10); await _step()
	_tap(KEY_ENTER); await _step()
	_check(game.dispatch.active and game.phase=="play","courier controls still work through F10")
	game._show_menu()
	_tap(KEY_F9); await _step()
	_tap(KEY_ENTER); await _step()
	_check(game.escape.active and game.phase=="play","pursuit controls still work through F9")
	print("CLEARHUD %d/%d" % [count-fail,count])
	quit(1 if fail else 0)
