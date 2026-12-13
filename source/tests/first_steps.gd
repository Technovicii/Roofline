extends SceneTree
## No warps, no fake completions: drive the full onboarding with mouse events,
## keyboard events and the player's normal action inputs. Use private QA saves.
var game
var failures := 0
var checks := 0
var file := ""

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS ",label)
	else:
		failures += 1
		printerr("FAIL ",label,"  ",game.phase,"  ",game.lessons.step,"  ",game.player.state,"  ",game.player.global_position)

func frames(n: int) -> void:
	for tick in n: await physics_frame

func key(k: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func click(button: Button) -> void:
	var pos := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position=pos
	motion.global_position=pos
	root.push_input(motion,true)
	for pressed in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.position=pos
		ev.global_position=pos
		ev.pressed=pressed
		root.push_input(ev,true)

func release() -> void:
	for k in [KEY_W,KEY_SHIFT,KEY_SPACE,KEY_C,KEY_E]:
		key(k,false)

func _boot() -> void:
	game=load("res://main.tscn").instantiate()
	game._save_file=file
	root.add_child(game)
	await frames(8)

func _drive(index: int) -> void:
	await frames(15)
	check(game.lessons.step==index and game.phase=="play" and game.player.is_on_floor(),"station %d spawns safely" % (index+1))
	key(KEY_W,true)
	if index in [1,4,5]: key(KEY_SHIFT,true)
	if index in [2,3]: key(KEY_E,true)
	var jumped := false
	var mounted := false
	var hang_frames := 0
	for i in range(360):
		await physics_frame
		if game.phase=="lesson_done": break
		if index==1 and game.player.global_position.z < -7.7 and not jumped:
			key(KEY_SPACE,true)
			jumped=true
		if index==3 and game.player.state=="hang":
			hang_frames+=1
			if hang_frames>10 and not mounted:
				key(KEY_SPACE,true)
				mounted=true
		if index==4 and i==16: key(KEY_C,true)
		if index==5 and i==18: key(KEY_SPACE,true)
	release()
	await frames(3)
	check(game.phase=="lesson_done" and game.lessons.mastered & (1<<index) != 0, "practice action recognised: "+str(index+1))
	check(is_zero_approx(game.elapsed) and is_zero_approx(game.best), "untimed lesson never replaces score")
	if game.phase!="lesson_done": return
	if index==0:
		click(game.hud.continue_button)
	else:
		tap(KEY_ENTER)
	await frames(3)

func _run() -> void:
	file="user://qa-beginner-%d.cfg" % Time.get_ticks_usec()
	await _boot()
	check(game.hud.practice_button.has_focus(), "first launch recommends practice without blocking menu")
	click(game.hud.comfort_button)
	await frames(2)
	check(game.settings_open(), "settings button opens via mouse")
	tap(KEY_ESCAPE)
	await frames(3)
	click(game.hud.practice_button)
	await frames(8)
	check(game.lessons.active and not paused and game.hud.lesson_card.visible, "practice button opens lesson")
	tap(KEY_N)
	await frames(3)
	check(game.lessons.step==1, "N skips lesson without credit")
	tap(KEY_R)
	await frames(3)
	check(game.lessons.retry_count==1 and game.lessons.mastered==0, "retry preserves no-credit state")
	tap(KEY_ESCAPE)
	await frames(2)
	click(game.hud.home_button)
	await frames(3)
	check(game.phase=="menu" and not game.lessons.active and game._practice_seen, "pause exits practice and remembers dismissal")
	tap(KEY_E)
	await frames(2)
	tap(KEY_T)
	await frames(4)
	check(game.lessons.active and game.lessons.return_course==1 and game.course_index==0, "keyboard shortcut keeps selected route")
	for i in 6:
		await _drive(i)
		if failures: break
	check(game.course_index==1 and game.phase=="play" and not game.lessons.active, "training returns to selected timed route")
	tap(KEY_ESCAPE)
	await frames(3)
	click(game.hud.home_button)
	await frames(3)
	check(game._practice_finished and not game.hud.practice_button.has_focus(), "completed status stored")
	game.queue_free()
	await process_frame
	await process_frame
	await _boot()
	check(game._practice_finished and game.hud.play_button.has_focus(), "reload restores completion and default race focus")
	click(game.hud.play_button)
	await frames(4)
	check(game.phase=="play" and not game.free_run and not game.lessons.active,"time-trial button remains playable")
	if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Beginner checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
