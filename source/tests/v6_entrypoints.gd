extends SceneTree
## End-to-end title ownership; all actual progression checks live in
## v6_story tests, this file checks input interactions across game families.
var g
var checks:=0
var failed:=0
func _initialize(): _run.call_deferred()
func _step(n:=3):
	for i in n: await physics_frame
func _tap(k: Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k;e.physical_keycode=k;e.pressed=down
		root.push_input(e)
	await _step(3)
func _click(b: Button):
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		e.position=b.get_global_transform_with_canvas()*(b.size*.5)
		root.push_input(e,true)
	await _step(3)
func _ok(ok: bool,m: String):
	checks+=1
	if not ok: failed+=1
	print("PASS " if ok else "FAIL ",m)
func _run():
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-v6-entries-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step()
	_ok(g.phase=="menu" and g.hud.story_button.is_visible_in_tree() and g.hud.wardrobe_button.is_visible_in_tree(),"purpose-built title entries are visible")
	await _tap(KEY_TAB)
	await _tap(KEY_F5)
	await _tap(KEY_F7)
	_ok(g._atlas_open and not g.story_active() and not g.wardrobe_active(),"map owns its own inputs")
	await _tap(KEY_ESCAPE)
	await _click(g.hud.story_button)
	_ok(g.story_active() and g.story.flow=="shelf" and g.story.unlocked==0,"mouse click opens fresh story shelf")
	if g.story_active():
		await _tap(KEY_F9)
		_ok(not g.escape.active and g.story_active(),"story does not leak into F9")
		await _tap(KEY_ESCAPE)
	_ok(g.phase=="menu" and not g.story_active(),"shelf Esc restores original city menu")
	await _tap(KEY_F7)
	_ok(g.wardrobe_active() and not g.story_active(),"F7 opens wardrobe")
	if g.wardrobe_active():
		await _tap(KEY_F5)
		_ok(g.wardrobe_active() and not g.story_active(),"wardrobe masks F5")
		await _tap(KEY_ESCAPE)
	_ok(g.phase=="menu" and not g.wardrobe_active(),"wardrobe Esc does not leave title stranded")
	await _tap(KEY_F5)
	if g.story_active():
		await _tap(KEY_ENTER)
		_ok(g.story.chapter==0 and g.story.flow=="talk","Enter leads from F5 to opening dialogue")
		for i in 15:
			if g.story.flow!="talk": break
			await _tap(KEY_ENTER)
		_ok(g.story.flow=="play" and g.player.camera.current,"opening dialogue leads to normal parkour control")
		await _tap(KEY_F1)
		_ok(g.phase=="guide" and paused and g.hud.handbook.visible,"on-demand guide pauses story without leaving chapter")
		_ok(g.hud.handbook_values[9].text.contains("机械护腕") and g.hud.handbook_values[11].text.contains("手记"),"on-demand help adapts to story controls")
		await _tap(KEY_ESCAPE)
		_ok(g.phase=="play" and not paused,"exiting guide resumes story")
		root.focus_exited.emit()
		await _step()
		_ok(g.phase=="pause" and g.story.flow=="pause","focus exit visibly pauses story")
	g._show_menu()
	_ok(g.city.is_inside_tree() and g.phase=="menu" and not g.story_active(),"exit restores legacy city")
	await _tap(KEY_B)
	_ok(g.campaign.active and not g.story_active(),"B still maps to the original 22-chapter relay")
	g._show_menu()
	await _tap(KEY_F9)
	_ok(g.escape.active and not g.story_active(),"F9 remains separate")
	g._show_menu()
	print("V6_ENTRY %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
