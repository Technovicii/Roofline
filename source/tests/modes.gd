extends SceneTree
## Additional V2 state, UI and persistence checks. Traverse physics separately.
var game
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: failures += 1

func step(n: int) -> void:
	for i in range(n): await physics_frame

func tap(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	root.push_input(ev)
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev)

func _run() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file = "user://qa-modes-%d.cfg" % Time.get_ticks_usec()
	root.add_child(game)
	await step(3)
	check(game.courses.size()==4, "four selectable courses")
	check(game.windmarks.points.size()==20, "twenty exploration points")
	check(game.hud.atlas_map.tiles.size()==441, "atlas covers all roof footprints")
	tap(KEY_E)
	await step(1)
	check(game.course_index==1 and game.hud.course_name.text==game.courses[1].title, "E selects second course")
	tap(KEY_LEFT)
	await step(1)
	check(game.course_index==0, "left arrow selects previous course")
	tap(KEY_TAB)
	await step(1)
	check(game._atlas_open and game.hud.atlas.visible and paused, "menu map preview")
	tap(KEY_ESCAPE)
	await step(1)
	check(not game._atlas_open and game.phase=="menu", "dismiss menu map")
	tap(KEY_F1)
	check(game.hud.handbook.visible, "open field guide")
	tap(KEY_ESCAPE)
	check(not game.hud.handbook.visible and game.phase=="menu", "close guide")
	var records := []
	for course in range(game.courses.size()):
		game._select_course(course)
		var route: Dictionary = game.route
		check(game.gates.size()==route.gates.size() and game.best==0.0, "independent fresh record: "+str(route.title))
		game._start_challenge()
		await step(15)
		check(game.player.is_on_floor() and game.player.global_position.distance_to(route.spawn)<1.2, "valid spawn: "+str(route.title))
		tap(KEY_F2)
		check(not game.hud.hud.visible and not game.wayfinder.visible, "F2 clean run")
		tap(KEY_F2)
		tap(KEY_F1)
		var guide_t: float = game.elapsed
		await step(4)
		check(game.phase=="guide" and is_equal_approx(guide_t,game.elapsed), "guide freezes timer")
		tap(KEY_ESCAPE)
		check(game.phase=="play" and game.hud.hud.visible and game.wayfinder.visible, "guide resumes cleanly")
		tap(KEY_TAB)
		var t: float = game.elapsed
		await step(8)
		check(game.phase=="atlas" and is_equal_approx(t,game.elapsed), "atlas freezes timer")
		tap(KEY_TAB)
		await step(2)
		check(game.phase=="play" and game.elapsed>t, "atlas resumes play")
		game.player.respawn(game.gates[2])
		await step(3)
		check(game.current_gate==0, "cannot skip first gates")
		for gate in game.gates:
			game.player.respawn(gate)
			await step(7)
		check(game.phase=="finish" and game.current_gate==game.gates.size(), "finish: "+str(route.title))
		records.append(game.best)
		check(game.hud._rank(game.medals[0])=="金牌" and game.hud._rank(game.medals[1])=="银牌" and game.hud._rank(game.medals[2])=="铜牌", "medal boundaries")
		game._show_menu()
		check(game.best>0.0 and game.previous_splits.size()==game.gates.size(), "reload splits")
		check(game.echo.best_samples.size()>2, "reload best replay")
		game._start_challenge()
		await step(28)
		check(game.echo._model != null, "best replay enters scene")
		tap(KEY_G)
		await step(2)
		check(not game.echo.visible and not game.echo.enabled, "G disables replay")
		tap(KEY_G)
		game._show_menu()
	for i in range(game.courses.size()):
		game._select_course(i)
		check(is_equal_approx(game.best,records[i]), "record survives switching: "+str(i))
	game._start_free()
	await step(10)
	check(not game._gate_nodes[0].visible and game.windmarks.visible and game.elapsed==0.0, "exploration not timed")
	tap(KEY_TAB)
	await step(2)
	var atlas = game.hud.atlas_map
	atlas._layout()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = atlas._pt(game.windmarks.points[4])
	atlas._gui_input(click)
	await step(3)
	check(game.windmarks.selected==4 and game.phase=="play", "map click pins a chosen discovery")
	game.player.respawn(game.windmarks.points[4]+Vector3.UP*0.1)
	await step(4)
	check(game.found.has(4) and game.windmarks.selected!=4, "collect marker and guide to next")
	game.player.global_position=Vector3(0,-21,0)
	await step(10)
	check(game.player.global_position.distance_to(game.windmarks.points[4])<1.0, "collected marker becomes safe point")
	game._show_menu()
	game._select_course(1)
	game._start_free()
	await step(3)
	check(game.found.has(4) and not game.windmarks.chips[4].get_parent().visible, "collected progress persists across routes")
	var grounded := true
	for point in game.windmarks.points:
		game.player.respawn(point+Vector3.UP*0.1)
		await step(13)
		grounded = grounded and game.player.is_on_floor()
	check(grounded, "every windmark has real roof collision")
	check(game.found.size()==20 and game.windmarks.selected==-1, "all discoveries complete cleanly")
	tap(KEY_TAB)
	await step(2)
	check(game.hud.atlas_detail.text=="全城风标已集齐", "atlas acknowledges collection")
	for route in game.courses:
		var path: String = game._save_file.get_basename()+"-"+str(route.id)+".echo"
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game._save_file))
	print("Mode checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
