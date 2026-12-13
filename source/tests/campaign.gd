extends SceneTree
## Real GUI flow and persistent progression. Each map's physical traversal is
## tested separately. This test intentionally moves the runner between gates
## to isolate checkpoint, profile recovery, chapter and city transitions.
var game
var failures := 0
var checks := 0
var base: String
var first_checkpoint: Vector3

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func step(n: int) -> void:
	for i in range(n): await physics_frame

func tap(k: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = pressed
		root.push_input(ev)

func spawn_game() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = base
	root.add_child(game)
	await step(5)

func _run() -> void:
	base = "user://qa-campaign-%d.cfg" % Time.get_ticks_usec()
	var cfg := ConfigFile.new()
	cfg.set_value("time_trial", "best_seconds", 123.5)
	cfg.set_value("exploration","windmark_04",true)
	cfg.save(base)
	await spawn_game()
	check(game.best == 123.5 and game.found.has(4), "V2 records read before campaign")
	tap(KEY_B)
	await step(2)
	check(game.phase == "chapter_select" and game.campaign.ui.mode == "select", "B opens the 22-chapter selector")
	check(game.campaign.ui.catalog.size()==22 and game.city.is_inside_tree(), "menu preview does not instantiate unused maps")
	tap(KEY_PAGEDOWN)
	check(game.campaign.ui.index==5 and game.campaign.ui._under(game.campaign.ui._card(5).get_center())=="card5", "page 2 mouse hits chapter 6")
	tap(KEY_PAGEUP)
	check(game.campaign.ui.index==0,"page 1 keyboard navigation")
	tap(KEY_9)
	check(game.campaign.ui.index==8,"direct shortcut 9 selects finale")
	tap(KEY_J)
	check(game.campaign.ui._journal, "archive available even before chapter is unlocked")
	tap(KEY_J)
	tap(KEY_ENTER)
	check(game.phase=="chapter_select" and not is_instance_valid(game.campaign.stage), "locked finale cannot be launched")
	tap(KEY_ESCAPE)
	check(game.phase=="menu" and not game.campaign.active and game.hud.visible, "selector returns to original menu")
	tap(KEY_B)
	tap(KEY_ENTER)
	await step(10)
	check(game.phase=="play" and game.campaign.ui.mode=="play", "keyboard deploy opens quay gameplay")
	if not game.campaign.active or not is_instance_valid(game.campaign.stage):
		quit(1)
		return
	check(not game.city.is_inside_tree() and game.player.is_on_floor(), "city collision fully detached, stage spawn grounded")
	tap(KEY_F2)
	check(not game.campaign.ui.visible and not game.wayfinder.visible, "F2 hides chapter HUD")
	tap(KEY_F2)
	tap(KEY_ESCAPE)
	var before: float=game.elapsed
	await step(6)
	check(game.phase=="pause" and paused and is_equal_approx(game.elapsed,before), "Esc pauses chapter clock")
	tap(KEY_F4)
	await step(2)
	check(game.settings_open(), "comfort screen available in a chapter")
	tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	await step(2)
	check(game.phase=="play" and not paused and not game.settings_open(), "settings, pause and game unwind independently")
	Input.action_press("forward")
	Input.action_press("sprint")
	await step(48)
	Input.action_release("forward")
	Input.action_release("sprint")
	check(game.player.global_position.z < -3, "live movement on first platform")
	var q: Dictionary = game.campaign.data
	game.player.respawn(q.gates[-1])
	await step(4)
	check(game.current_gate==0, "last gate is ignored until previous gates are reached")
	first_checkpoint=q.gates[0]
	game.player.respawn(first_checkpoint)
	await step(4)
	check(game.current_gate==1, "first gate records checkpoint")
	var gate_time: float = game.elapsed
	game.player.global_position = Vector3(0,-150,0)
	await step(5)
	check(game.player.global_position.distance_to(first_checkpoint)<0.4 and game._total_falls==1, "fall restores verified checkpoint")
	tap(KEY_R)
	await step(2)
	check(game.player.global_position.distance_to(first_checkpoint)<0.4 and game._total_falls==2, "R retries current chapter rather than original course")
	game.player.respawn(q.secrets[0])
	await step(5)
	check(game.campaign.archive.count(0)==1 and not game.campaign.beacons.clues[0].visible, "optional clue saved once")
	var profile: String = game.campaign.archive.path
	game.queue_free()
	await step(3)
	await spawn_game()
	tap(KEY_B)
	await step(2)
	check(game.campaign.ui.catalog[0].saved_gate==1 and game.campaign.ui.catalog[0].notes[0]!="未找回", "clean restart retains checkpoint and archive")
	tap(KEY_ENTER)
	await step(6)
	check(game.current_gate==1 and game.elapsed>=gate_time and game.player.global_position.distance_to(first_checkpoint)<0.5, "resume restores location and elapsed clock")
	tap(KEY_ESCAPE)
	tap(KEY_X)
	await step(6)
	check(game.current_gate==0 and game._total_falls==0 and game.campaign.archive.count(0)==1, "chapter restart clears attempt but keeps clues")
	for i in range(9):
		if game.campaign.index != i or not game.phase=="play":
			check(false,"chapter did not launch %d" % (i+1))
			break
		var data: Dictionary = game.campaign.data
		check(game.player.is_on_floor(), "stable start for chapter %d" % (i+1))
		check(data.secrets.size()==3, "three clues for chapter %d" % (i+1))
		check(data.gear.size()>=2 and game.campaign.stock=="", "fresh supplies available")
		check(data.gates.size()==game.campaign.ui.catalog[i].total, "gate count matches selector")
		for clue in data.secrets:
			game.player.respawn(clue)
			await step(6)
			check(game.player.is_on_floor(),"clue has walkable ground")
		check(game.campaign.archive.count(i)==3, "all unique clues collected")
		for j in range(data.gates.size()):
			game.player.respawn(data.gates[j])
			await step(8)
			check(game.current_gate==j+1, "chapter %d, gate %d advances" % [i+1,j+1])
			if j<data.gates.size()-1:
				check(game.player.is_on_floor(), "checkpoint on solid geometry")
		check(game.phase=="chapter_done" and game.campaign.ui.mode=="finish" and paused, "story progress pauses cleanly")
		var entry: Dictionary = game.campaign.archive.entries[i]
		check(entry.best>0.0 and entry.completed and entry.saved_gate==0 and entry.stars>0, "chapter medals and best saved")
		if i<8:
			check(game.campaign.archive.entries[i+1].unlocked,"next chapter is now open")
		if i==4:
			check(game.campaign.ui.info.outro.contains("十五") and game.campaign.archive.total_clues()==15,"fifteen clues unlock original alternate epilogue")
		if i==8:
			check(game.campaign.ui.info.outro.contains("二十七") and game.campaign.archive.total_clues()==27,"twenty-seven clues unlock V4 alternate ending")
		tap(KEY_ENTER)
		await step(12)
	check(game.phase=="chapter_select" and game.campaign.ui.index==8 and game.campaign.ui.catalog[8].completed,"ninth finish back to selector")
	if game.phase=="chapter_select":
		tap(KEY_ESCAPE)
	else:
		game._show_menu()
	await step(5)
	check(game.phase=="menu" and game.city.is_inside_tree() and game.hud.visible and not game.campaign.active, "original city restored")
	check(game.best==123.5 and game.found.has(4), "campaign did not overwrite V2 records")
	game._start_free()
	await step(10)
	check(game.player.is_on_floor() and game.windmarks.visible, "free roam still usable")
	game._show_menu()
	tap(KEY_B)
	check(game.campaign.ui.catalog[4].completed and game.campaign.ui.catalog[0].stars>0, "replay selector keeps complete records")
	tap(KEY_1)
	tap(KEY_X)
	await step(8)
	check(game.campaign.index==0 and game.campaign.archive.count(0)==3, "fresh replay retains all prior clues")
	game._show_menu()
	game.queue_free()
	await step(3)
	for path in [base,profile,profile+".prev",profile+".new"]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	print("Campaign checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
