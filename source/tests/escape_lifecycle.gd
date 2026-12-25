extends SceneTree
## Input-only failure paths and memory checks. No manual warp or item grants.
var game
var d
var errors := 0

func _initialize() -> void: call_deferred("_test")

func _key(code: Key,pressed := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_key(code)
	_key(code,false)

func _assert(ok: bool,label: String) -> void:
	if not ok:
		errors += 1
		printerr("ESCAPE FAIL ",label)

func _settle(count := 3) -> void:
	for j in count: await process_frame

func _metrics() -> Vector3i:
	return Vector3i(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),int(Performance.get_monitor(Performance.OBJECT_COUNT)),int(Performance.get_monitor(Performance.MEMORY_STATIC)))

func _test() -> void:
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://escape-check-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _settle()
	d = game.escape
	var player = game.player
	_tap(KEY_F9)
	await _settle()
	if not d.active:
		_assert(false,"F9 entry")
		quit(1)
		return
	_assert(game.phase=="escape_select" and not game.city.is_inside_tree() and d.ui.visible,"isolate city")
	var code: int = d.code
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_assert(d.code!=code and d.focus==0,"shuffle")
	code = d.code
	_tap(KEY_ENTER)
	await _settle(15)
	_assert(player._escape_run and player.camera.current and d.time>0.,"automatic launch")
	_key(KEY_TAB)
	await _settle()
	_assert(d.back_view and d.rear.current,"rear glance")
	_key(KEY_TAB,false)
	_assert(not d.back_view and player.camera.current,"release rear glance")
	_tap(KEY_F1)
	var stamp: float = d.time
	var z: float = d.hunter.position.z
	await _settle(10)
	_assert(game.phase=="guide" and stamp==d.time and z==d.hunter.position.z,"F1 freezes both")
	_tap(KEY_F1)
	await _settle()
	_assert(game.phase=="play" and d.ui.visible and d.time>stamp,"resume guide")
	_tap(KEY_F2)
	await _settle()
	_assert(not d.ui.visible,"hide HUD")
	_tap(KEY_F2)
	game._on_focus_lost()
	await _settle()
	_assert(game.phase=="pause" and d.ui.visible and paused,"focus loss")
	_tap(KEY_F4)
	_assert(game.settings_open(),"settings from pause")
	_tap(KEY_ESCAPE)
	_assert(not game.settings_open() and game.phase=="pause","return from settings")
	_tap(KEY_ESCAPE)
	_assert(not paused and game.phase=="play","resume")
	var threat := 0.
	var recovered := false
	for i in 1000:
		if d.hunter.alert: threat+=1./60.
		if d.retries==1 and not d.hook and player.is_on_floor() and d.distance>22: recovered=true
		if game.phase=="escape_done": break
		await physics_frame
	_assert(d.result=="巡隼追上了你" and d.time>6.0 and d.time<12.0,"genuine capture after blocking low shutter")
	_assert(recovered and d.retries==1 and d.step and d.clears==0,"single automatic rescue, no missed hurdle score")
	_assert(threat>.55,"danger warning before capture")
	_assert(d.saved and d.best and FileAccess.file_exists(d.path),"capture saved independent record")
	var blocked: float = d.time
	var score: int = d.score()
	_tap(KEY_R)
	await _settle()
	_assert(d.code==code and d.time<.2 and d.retries==0 and not d.step and not d.hook,"retry clears inventory")
	_key(KEY_D)
	for j in 180:
		if game.phase=="escape_done": break
		await physics_frame
	_key(KEY_D,false)
	_assert(d.result=="坠入楼隙" and d.retries==0 and d.score()<score,"side fall without hook")
	_tap(KEY_ESCAPE)
	await _settle()
	_assert(game.phase=="escape_select" and d.records[0].score==score and d.records[1].score==0,"separate difficulty book")
	_tap(KEY_ESCAPE)
	await _settle()
	_assert(game.phase=="menu" and game.city.is_inside_tree() and game.hud.visible and not player._escape_run,"return to city")
	_tap(KEY_F9)
	await _settle()
	_assert(d.records[0].score==score and d.records[0].code==code,"read back records")
	_tap(KEY_DOWN)
	_tap(KEY_DOWN)
	_tap(KEY_ENTER)
	_assert(d.code==code,"personal best seed replay")
	_tap(KEY_ENTER)
	await _settle()
	_tap(KEY_V)
	await _settle()
	_assert(player.is_first_person(),"first person")
	_tap(KEY_V)
	await _settle()
	var low := _metrics()
	var high := low
	for j in 40:
		_tap(KEY_R)
		_assert(game.phase=="pause" and d.focus==1,"R confirms before restart")
		_tap(KEY_ENTER)
		await _settle()
		_assert(game.phase=="play" and d.stream.pool.size()==12 and d.code==code,"pooled replay")
		var now := _metrics()
		high.x = maxi(now.x,high.x)
		high.y = maxi(now.y,high.y)
		high.z = maxi(now.z,high.z)
	_assert(high.x==low.x and high.y-low.y<=20 and high.z-low.z<512000,"restart growth "+str(high-low))
	var after := _metrics()
	_tap(KEY_ESCAPE)
	_tap(KEY_UP)
	_tap(KEY_ENTER)
	await _settle()
	var base := _metrics()
	for j in 8:
		_tap(KEY_F9)
		await _settle()
		_tap(KEY_ESCAPE)
		await _settle()
	var back := _metrics()
	_assert(game.phase=="menu" and back.x==base.x and back.y-base.y<20,"menu cycling "+str(back-base))
	# Current menu restores focus to the tile just exited; select the city
	# course explicitly instead of assuming Enter means timed city.
	_tap(KEY_Q)
	await _settle()
	_tap(KEY_ENTER)
	await _settle(8)
	_assert(game.phase=="play" and not d.active and not player._escape_run and player.get_speed()<.1,"city has no auto-run")
	_assert(game.world.chapter_profile==-1 and game.sound._pressure<0,"restore sky, release audio")
	print("ESCAPE lifecycle | catch %.2fs / warning %.2fs | 40x retry (nodes,objects,static bytes) %s -> %s peak %s | 8x entry delta %s | failures %d"%[blocked,threat,str(low),str(after),str(high),str(back-base),errors])
	if FileAccess.file_exists(d.path): DirAccess.remove_absolute(d.path)
	quit(1 if errors else 0)
