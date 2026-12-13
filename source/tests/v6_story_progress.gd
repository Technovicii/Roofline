extends SceneTree
## Interaction/save tests. Test-only placement isolates authored triggers;
## v6_story_run.gd is the separate end-to-end keyboard traversal.
var game
var d
var p
var errors := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _ticks(n:=3) -> void:
	for i in n: await physics_frame

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _ok(check: bool, desc: String) -> void:
	cases += 1
	if not check: errors += 1
	print("PASS " if check else "FAIL ",desc)

func _dialog() -> void:
	for i in 28:
		if d.flow!="talk": return
		_tap(KEY_ENTER)
		await _ticks(2)
	_ok(false,"stuck dialogue")

func _reach(slot: int,x:=0.) -> void:
	p.respawn(Vector3(x,.07,-40.*slot))
	await _ticks(12)
	if d.flow=="play" and d.available>=0:
		_tap(KEY_ENTER)
		await _ticks(2)
	await _dialog()

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v6-story-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _ticks()
	p = game.player
	d = game.story
	_tap(KEY_F5)
	await _ticks()
	_ok(d.active and d.flow=="shelf" and d.unlocked==0,"F5, clean archive")
	_tap(KEY_ENTER)
	await _ticks()
	_ok(d.flow=="talk","prologue card")
	_tap(KEY_ESCAPE)
	await _ticks()
	_ok(d.flow=="pause","dialogue can pause")
	_tap(KEY_ESCAPE)
	await _ticks()
	await _dialog()
	_ok(d.flow=="play" and d.chapter==0 and not paused,"play after subtitle")
	_tap(KEY_F1)
	await _ticks()
	_ok(game.phase=="guide" and paused,"handbook")
	_tap(KEY_ESCAPE)
	await _ticks()
	_ok(game.phase=="play" and not paused,"closed handbook")
	_key(KEY_W,true)
	await _ticks(15)
	_tap(KEY_G)
	await _ticks(7)
	_ok(p.velocity.y>1.0 and d.stage.reel>0.0,"physical wrist tug")
	_key(KEY_SPACE,true)
	await _ticks(26)
	_ok(d.stage.soaring,"wings slowed descent")
	_key(KEY_SPACE,false)
	_key(KEY_W,false)
	_tap(KEY_R)
	await _ticks(9)
	_ok(p.position.y<.1 and absf(p.position.z)<.4,"restart key")
	await _reach(2)
	_ok(d.done==1 and d.post==2,"heard first NPC")
	game._show_menu()
	await _ticks()
	_ok(game.phase=="menu" and game.city.get_parent()==game and not d.active,"city restored")
	_tap(KEY_F5)
	await _ticks()
	_tap(KEY_ENTER)
	await _ticks(12)
	_ok(d.flow=="play" and d.done==1 and absf(p.position.z+80.)<.5,"re-open reads checkpoint + story state")
	await _reach(4)
	await _reach(6)
	_ok(d.flow=="finish" and d.unlocked==1,"completed prologue")
	for id in range(1,10):
		_tap(KEY_ENTER)
		await _ticks(5)
		await _dialog()
		_ok(d.flow=="play" and d.chapter==id,"started %d"%id)
		match id:
			1:
				await _reach(5)
				await _reach(6)
				_ok(d.done==4 and d.flow=="play","can't skip evidence")
				await _reach(1)
				await _reach(3)
				_ok(d.done==7,"three witnesses in 3,1,2 order")
				await _reach(6)
			2:
				await _reach(1)
				await _reach(2)
				_ok(d.race>=0.,"race running")
				await _ticks(9)
				await _reach(6)
				_ok(d.race_best>0.,"race time saved")
			3:
				await _reach(6)
				_ok(d.stage.location==3 and d.part==1,"memory loads a different district")
				_ok(p.visual.worn_skin=="school","distinct memory model")
				await _reach(3)
				_ok(p.visual.worn_skin==p.visual.skin_id,"costume restored after memory")
				await _reach(6)
			4:
				for slot in [1,2,3,4]: await _reach(slot)
				_ok(d.done==15,"three papers and confrontation")
				# Only the physical traverse test measures this full run.
				d.run_dist = 61.98
				_key(KEY_W,true)
				await _ticks(9)
				_key(KEY_W,false)
				await _dialog()
			5:
				await _reach(1)
				await _reach(3)
			6:
				for slot in [5,3,1,6]: await _reach(slot)
				_ok(d.favors==21,"skipped voluntary requests")
			7:
				for slot in [5,3,6]: await _reach(slot)
				_ok(d.flow=="fork","storm choice")
				_tap(KEY_2)
				await _ticks()
				await _dialog()
				_ok(d.part==1 and d.stage.location==4 and d.branch==1,"second playable storm route")
				await _reach(3,-3.1)
				_ok(not d.cargo,"incorrect side cannot collect archive")
				await _reach(3,3.1)
				_ok(d.cargo,"east archive collected")
				await _reach(5)
				_ok(d.stage.bridge_down and d.stage.retract_shapes.size()>0,"final bridge physically open")
				d.recover(true)
				await _ticks(6)
				_tap(KEY_ENTER)
				await _ticks()
				_ok(not d.stage.bridge_down and d.assisted,"optional emergency bridge after fall")
				await _reach(6)
				_ok(d.saved_residents==6,"rescue team covered one task")
			8:
				await _reach(1)
				_ok(d.flow=="hearing","hearing")
				_tap(KEY_3)
				await _ticks()
				await _dialog()
				_ok(d.plea==2,"third statement stored")
				_ok(d.stage.dawn_shapes.size()==4 and not d.stage.dawn_shapes[0].disabled and d.stage.dawn_art.size()>0,"walkable dawn bridges")
				await _reach(6)
			9:
				for slot in [1,3,6]: await _reach(slot)
		_ok(d.flow=="finish" and d.unlocked==id+1,"completed chapter %d"%id)
		if errors>4: break
	_tap(KEY_ENTER)
	await _ticks()
	await _dialog()
	_ok(d.wander and d.unlocked==10,"epilogue unlocks return travel")
	if d.wander:
		for map in 7:
			_tap(KEY_TAB)
			await _ticks()
			d.command("route%d"%map)
			await _ticks(7)
			p.respawn(d.CACHE_POINTS[map]+Vector3.UP*.11)
			await _ticks(11)
			_ok(p.is_on_floor(),"cache %d has physical support"%map)
			_tap(KEY_ENTER)
			await _ticks(2)
			await _dialog()
			_ok(d.recorder.stream!=null and d.recorder.stream.get_length()>6.,"field recording %d"%map)
		_ok(d.heard==127 and d.saved,"seven cassettes")
		game._show_menu()
		await _ticks()
		_tap(KEY_F5)
		await _ticks()
		_ok(d.unlocked==10 and d.plea==2 and d.branch==1 and d.heard==127,"completion, choices and tapes persisted")
		d.command("archive")
		d.command("listen")
		await _ticks()
		_tap(KEY_LEFT)
		await _ticks()
		_ok(d.flow=="cache" and d.note_found==6,"cassette archive replays collected tapes")
		_tap(KEY_ESCAPE)
		await _ticks()
		_ok(d.flow=="archive","return from tape")
		d.start(7,true)
		await _ticks()
		await _dialog()
		await _reach(6)
		_tap(KEY_1)
		await _ticks()
		await _dialog()
		await _reach(2,-3.1)
		await _reach(6)
		_ok(d.branch==0 and d.saved_residents==0 and d.flow=="finish","north route and full professional fallback")
		for i in 2:
			d.start(8,true)
			await _ticks()
			await _dialog()
			await _reach(1)
			_tap(KEY_1 if i==0 else KEY_2)
			await _ticks()
			await _dialog()
			await _reach(6)
			_ok(d.plea==i and d.flow=="finish","alternate hearing %d"%i)
	game._show_menu()
	await _ticks(6)
	print("STORY_PROGRESS cases=%d failures=%d"%[cases,errors])
	quit(1 if errors else 0)
