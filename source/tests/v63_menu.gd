extends SceneTree
## Godot 4.5.1 --headless --fixed-fps 60 --script tests/v63_menu.gd
## Optional: use a window instead of --headless and append
## -- --menu-gallery <empty directory> to capture the six-size visual matrix.
## Only public input events drive actions. No travel, NPC or path assertions.
const STAMP := preload("res://game/v63menu/postmark.gd")
const SIZES := [
	Vector2i(960,540), Vector2i(800,450), Vector2i(960,720),
	Vector2i(1280,540), Vector2i(1920,1080), Vector2i(1280,720)
]
var game
var ui
var folder := ""
var passed := 0
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, title: String) -> void:
	if value:
		passed += 1
		print("PASS ",title)
	else:
		failed += 1
		printerr("FAIL ",title)

func _step(n:=4) -> void:
	for i in n: await process_frame

func _key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e,true)

func _joy(k: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.button_index = k
		e.pressed = down
		root.push_input(e,true)

func _move(b: Control) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = b.get_global_transform_with_canvas() * (b.size / 2.0)
	motion.global_position = motion.position
	root.push_input(motion,true)

func _click(b: Control, landing: Control=null) -> void:
	_move(b)
	for down in [true,false]:
		var s: Control = b if down or not landing else landing
		if not down: _move(s)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = s.get_global_transform_with_canvas() * (s.size / 2.0)
		e.global_position = e.position
		root.push_input(e,true)

func _frame(id: String) -> void:
	if folder.is_empty(): return
	for i in 2: RenderingServer.force_draw(false,1.0/60.0)
	var snap := root.get_texture().get_image()
	var path := folder.path_join(id+".png")
	if FileAccess.file_exists(path) or snap.save_png(path) != OK:
		_check(false,"could not write a new preview: "+path)
	else:
		print("Captured ",id," ",snap.get_size())

func _bounds() -> void:
	var previous: Array[Rect2] = []
	var fits := true
	for button in ui._navigation:
		var b: Rect2 = button.get_global_rect()
		if not button.is_visible_in_tree() or not root.get_visible_rect().encloses(b): fits = false
		for other in previous:
			if b.intersects(other): fits = false
		previous.append(b)
	_check(previous.size()==14 and fits,"14 independent menu targets in bounds "+str(root.size))

func _shelf() -> void:
	_check(game.story_active() and game.story.flow=="shelf","04 opens the district selector")
	if not game.story_active(): return
	var count := 0
	var fits := true
	for b in game.story.ui.screen.find_children("*","Control",true,false):
		if b.get_script()==STAMP:
			count += 1
			var title: Control = b.get_parent().get_child(0)
			if b.get_global_rect().intersects(title.get_global_rect()) or b.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
				fits = false
		if b.is_visible_in_tree() and not root.get_visible_rect().grow(1.0).encloses(b.get_global_rect()):
			fits = false
	_check(count==3 and fits,"district stamps nonblocking, all controls fit "+str(root.size))

func _gallery() -> void:
	for res in SIZES:
		root.size = res
		await _step(15)
		_check(root.size == res,"resolution "+str(res))
		_frame("07-%dx%d"%[res.x,res.y])
		_bounds()
		_click(ui.story_button)
		await _step(15)
		_shelf()
		_frame("08-%dx%d"%[res.x,res.y])
		_key(KEY_ESCAPE)
		await _step(20)
		_check(not game.story_active() and ui.story_button.has_focus(),"restore 04 focus on Esc "+str(res))

func _landing() -> void:
	var point: Rect2 = ui.story_button.get_global_rect()
	_frame("00-entry-t6")
	await _step(24)
	_check(point.is_equal_approx(ui.story_button.get_global_rect()),"intro does not move hit target")
	_bounds()
	_check(ui.practice_button.has_focus(),"first launch practice focus")
	_frame("01-cover")
	if not folder.is_empty(): await _gallery()
	ui.practice_button.grab_focus()
	_joy(JOY_BUTTON_DPAD_DOWN)
	await _step()
	_check(ui.wardrobe_button.has_focus(),"D-pad forward")
	_joy(JOY_BUTTON_DPAD_UP)
	await _step()
	_check(ui.practice_button.has_focus(),"D-pad reverse")
	_move(ui.story_button)
	await _step(16)
	_frame("02-hover")
	_key(KEY_E)
	await _step(16)
	_check(game.course_index==1,"advance course")
	_frame("03-cycle")
	_click(ui.chart_button)
	await _step(14)
	_frame("04-atlas")
	_check(game._atlas_open and ui._atlas_close.has_focus(),"map focus")
	_key(KEY_ESCAPE)
	await _step()
	_check(ui.chart_button.has_focus(),"map Esc restores focus")
	_key(KEY_TAB)
	await _step()
	for k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		_key(k)
		await _step(2)
		_check(ui._atlas_close.has_focus(),"map traps navigation "+str(k))
	_key(KEY_ENTER)
	await _step()
	_check(not game._atlas_open and ui.chart_button.has_focus(),"map Enter restores focus")
	_click(ui.handbook_button)
	await _step(12)
	_frame("05-handbook")
	for k in [KEY_ENTER,KEY_E,KEY_DOWN]: _key(k)
	_joy(JOY_BUTTON_DPAD_DOWN)
	_joy(JOY_BUTTON_A)
	await _step()
	_check(ui.help_visible and game.phase=="menu" and game.course_index==1,"guide protects actions below")
	_click(ui.campaign_button)
	await _step()
	_check(not ui.help_visible and game.phase=="menu","outside click dismisses without selecting")
	ui.practice_button.grab_focus()
	var seen := {}
	for i in ui._navigation.size():
		_key(KEY_DOWN)
		await _step(1)
		seen[root.gui_get_focus_owner()] = true
	_check(ui.practice_button.has_focus() and seen.size()==14 and not seen.has(null),"full 14-target focus loop")
	_key(KEY_Q)
	await _step(18)
	_check(game.course_index==0,"previous course")

func _city() -> void:
	_click(ui.play_button)
	await _step(15)
	_check(game.phase=="play" and not game.free_run and not game.lessons.active,"city timer")
	_key(KEY_ESCAPE)
	await _step(15)
	_check(game.phase=="pause","city pause")
	_frame("06-pause")
	_key(KEY_F1)
	await _step()
	_key(KEY_ENTER)
	await _step()
	_check(game.phase=="pause" and ui.help_visible,"pause guide blocks Enter")
	_key(KEY_ESCAPE)
	await _step()
	_key(KEY_ENTER)
	await _step()
	_check(game.phase=="play" and not ui.help_visible,"pause guide Esc then resume")
	_key(KEY_ESCAPE)
	await _step()
	_click(ui.home_button)
	await _step(24)
	_check(game.phase=="menu" and ui.play_button.has_focus(),"return to city timer")
	ui.secondary.grab_focus()
	_key(KEY_ENTER)
	await _step()
	_check(game.phase=="play" and game.free_run,"free run Enter")
	_key(KEY_ESCAPE)
	await _step()
	_click(ui.home_button)
	await _step(24)

func _modes() -> void:
	_click(ui.story_button,ui.escape_button)
	await _step()
	_check(game.phase=="menu" and not game.story_active() and not game.escape_active(),"release off target cancels drag")
	_click(ui.story_button)
	await _step(15)
	_shelf()
	_key(KEY_ESCAPE)
	await _step(8)
	_check(ui.story_button.has_focus() and game.phase=="menu","restore 04 after click")
	_joy(JOY_BUTTON_A)
	await _step(6)
	_check(game.story_active(),"pad A selects 04")
	_key(KEY_ESCAPE)
	await _step()
	for k in [KEY_ENTER,KEY_KP_ENTER,KEY_F5]:
		_key(k)
		await _step(8)
		_check(game.story_active() and game.story.flow=="shelf","04 not city timer "+str(k))
		_key(KEY_ESCAPE)
		await _step(8)
		_check(ui.story_button.has_focus() and game.phase=="menu","restore 04 "+str(k))
	for item in [[ui.campaign_button,KEY_B,"chapter_select"],[ui.dispatch_button,KEY_F10,"dispatch_select"],[ui.escape_button,KEY_F9,"escape_select"]]:
		_click(item[0])
		await _step(7)
		_check(game.phase==item[2],"click "+str(item[2]))
		_key(KEY_ESCAPE)
		await _step(8)
		_check(item[0].has_focus() and game.phase=="menu","return "+str(item[2]))
		_key(item[1])
		await _step(7)
		_check(game.phase==item[2],"key "+str(item[2]))
		_key(KEY_ESCAPE)
		await _step(8)
		_check(item[0].has_focus() and game.phase=="menu","keyboard return "+str(item[2]))

func _utilities() -> void:
	_click(ui.wardrobe_button)
	await _step(5)
	_check(game.wardrobe_active(),"wardrobe opens")
	_key(KEY_ESCAPE)
	await _step(5)
	_check(ui.wardrobe_button.has_focus() and game.phase=="menu","wardrobe restores focus")
	_click(ui.comfort_button)
	await _step(5)
	_check(game.settings_open(),"settings opens")
	_key(KEY_ESCAPE)
	await _step(5)
	_check(ui.comfort_button.has_focus() and game.phase=="menu","settings restores focus")
	game.settings.options.reduced_motion = true
	game._show_menu()
	await _step(3)
	_check(not ui.panel_tween or not ui.panel_tween.is_running(),"reduced motion skips intro")
	_move(ui.dispatch_button)
	await _step(1)
	_check(not ui.dispatch_button._motion or not ui.dispatch_button._motion.is_running(),"reduced motion skips hover")
	game.settings.options.reduced_motion = false
	game._show_menu()
	await _step(25)
	if not folder.is_empty():
		game.world.apply_preset(1)
		await _step(120)
		_frame("09-noon")
		game.world.apply_preset(2)
		await _step(120)
		_frame("10-night")
	ui.practice_button.grab_focus()
	_key(KEY_ENTER)
	await _step()
	_check(game.phase=="play" and game.lessons.active and not game.free_run,"practice Enter")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--menu-gallery")
	if at >= 0:
		if at+1 >= args.size() or DisplayServer.get_name()=="headless":
			printerr("Gallery requires a window and a new directory")
			quit(2)
			return
		folder = args[at+1]
		if not folder.is_empty() and not folder.is_absolute_path():
			folder = ProjectSettings.globalize_path("res://").path_join(folder).simplify_path()
		if folder.is_empty() or DirAccess.make_dir_recursive_absolute(folder)!=OK or not DirAccess.get_files_at(folder).is_empty():
			printerr("Choose an empty output directory")
			quit(2)
			return
	if args.has("--qa-shot"):
		printerr("--qa-shot would override this test's isolated save")
		quit(2)
		return
	var prefix := "qa-v63-menu-%s-%s-" % [OS.get_process_id(),Time.get_ticks_usec()]
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://"+prefix+"record.cfg"
	root.add_child(game)
	ui = game.hud
	await _step(6)
	await _landing()
	await _city()
	await _modes()
	await _utilities()
	game.queue_free()
	await _step()
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(prefix):
			DirAccess.remove_absolute("user://"+name)
	print("MENU PASS ",passed," FAIL ",failed)
	quit(1 if failed>0 else 0)
