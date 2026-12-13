extends SceneTree
## Long-form real-clock run across the executable's game pack. Do not pass
## --fixed-fps here. The short deterministic suites are separate.
## --script tools/demo2_endurance.gd -- --minutes=75
var game
var peak_speed := 0.0
var seen := {}
var faults: Array[String] = []
var began := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	if value: return
	faults.append(label)
	printerr("ENDURANCE FAIL ",label)

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	e.shift_pressed=down and code == KEY_SHIFT
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _quick(code: Key) -> void:
	_key(code,true)
	_key(code,false)

func _ticks(n: int) -> void:
	for i in n: await physics_frame

func _integrity() -> void:
	var actor: CharacterBody3D = game.player
	var speed := Vector2(actor.velocity.x,actor.velocity.z).length()
	if not is_finite(speed) or speed>27.0 or not actor.position.is_finite():
		_check(false,"invalid physics pose or speed")
		return
	if not (actor.get("camera") as Camera3D).transform.is_finite():
		_check(false,"invalid camera pose")
	peak_speed=maxf(peak_speed,speed)
	seen[actor.get("state")]=true

func _drive(length: int) -> void:
	_key(KEY_W,true)
	_key(KEY_SHIFT,true)
	await _ticks(3)
	_key(KEY_SHIFT,false)
	for i in length:
		await physics_frame
		if i%120==52: _key(KEY_SPACE,true)
		if i%120==55: _key(KEY_SPACE,false)
		if i%191==31: _key(KEY_E,true)
		if i%191==38: _key(KEY_E,false)
		if i%163==155: _key(KEY_C,true)
		if i%163==3: _key(KEY_C,false)
		if i%201==42: _key(KEY_V,true)
		if i%201==45: _key(KEY_V,false)
		if i%200==135: _quick(KEY_R)
		if i%120==47:
			# A predictable shallow look change, headless driver can't
			# capture real mouse motion. Movement uses InputEventKey.
			game.player.yaw += -.19 if int(i/120)%2==0 else .19
		_integrity()
		if not faults.is_empty(): break
	for key: Key in [KEY_W,KEY_SPACE,KEY_E,KEY_C,KEY_V]: _key(key,false)

func _guide() -> void:
	_quick(KEY_F1)
	await _ticks(10)
	_check(game.phase=="guide" and paused,"guide did not hold the game")
	_quick(KEY_PAGEUP)
	_quick(KEY_ESCAPE)
	await _ticks(4)
	_check(game.phase=="play" and not paused,"guide did not hand input back")

func _settings() -> void:
	root.focus_exited.emit()
	await _ticks(4)
	_check(game.phase=="pause" and paused,"lost focus did not freeze the mode")
	_quick(KEY_F4)
	await _ticks(4)
	_check(game.settings_open() and paused,"settings did not preserve modal pause")
	_quick(KEY_ESCAPE)
	await _ticks(4)
	_check(game.phase=="pause" and paused,"closing settings unexpectedly resumed play")

func _cycle(count: int, drive: int) -> void:
	# This QA profile has earned access to all three chapters. Ordinary
	# playthrough tests separately cover the genuine unlock chain.
	for stage in [10,11]:
		game.campaign.archive.entries[stage].unlocked=true
	_quick(KEY_B)
	await _ticks(4)
	_check(game.campaign.active,"campaign not active")
	_quick(KEY_0)
	for advance in range(count%3): _quick(KEY_E)
	_quick(KEY_ENTER)
	await _ticks(12)
	_check(game.phase=="play" and game.campaign.index==9+count%3,"wrong campaign chapter launched")
	if not faults.is_empty(): return
	await _guide()
	await _drive(drive)
	await _settings()
	game._show_menu()
	await _ticks(10)
	_check(game.city.is_inside_tree() and game.world.chapter_profile==-1,"city and sky were not restored")
	if not faults.is_empty(): return
	_quick(KEY_F10)
	await _ticks(5)
	for shift in count%5: _quick(KEY_DOWN)
	_quick(KEY_ENTER)
	await _ticks(12)
	_check(game.dispatch.active and game.phase=="play","courier did not launch")
	if not faults.is_empty(): return
	_quick(KEY_G)
	_quick(KEY_TAB)
	await _guide()
	await _drive(drive)
	await _settings()
	game._show_menu()
	await _ticks(14)
	_check(game.phase=="menu" and not game.dispatch.active and not game.campaign.active,
		"mode survived after returning to main menu")

func _run() -> void:
	var minutes := 2.0
	var drive := 636
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--minutes="):
			minutes = clampf(float(option.get_slice("=",1)),.10,115.0)
		if option == "--quick": drive=170
	game=load("res://main.tscn").instantiate()
	game._save_file="user://d2-endurance-%d.cfg" % Time.get_ticks_usec()
	var profile: String = game._save_file.get_basename().get_file()
	root.add_child(game)
	await _ticks(8)
	began=Time.get_ticks_msec()
	var warm_nodes := 0
	var cycles := 0
	# A suspended host may jump the monotonic clock. Do not count sleep
	# as active exercise: require enough physics cycles independently.
	var min_pairs := maxi(4,floori(minutes*60.0/(float(drive)*2.0/60.0+2.9)*.86))
	while Time.get_ticks_msec()-began < int(minutes*60000.0) or cycles < min_pairs:
		await _cycle(cycles,drive)
		cycles+=1
		var count:=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if cycles==3: warm_nodes=count
		if cycles>3 and count>warm_nodes+8:
			_check(false,"resident scene count drifted from %d to %d" % [warm_nodes,count])
		if cycles<=4 or cycles%5==0:
			print("ENDURANCE PROGRESS seconds=", (Time.get_ticks_msec()-began)/1000.0, 
				" mode_pairs=",cycles," resident_nodes=",count)
		if not faults.is_empty(): break
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(profile): DirAccess.remove_absolute("user://"+name)
	_check(peak_speed>=4.0 and seen.size()>=5,"insufficient movement coverage")
	print("ENDURANCE ", "PASS" if faults.is_empty() else "FAIL", " duration_s=",
		(Time.get_ticks_msec()-began)/1000.0," mode_pairs=",cycles," states=",seen.keys(),
		" peak_m_s=",snappedf(peak_speed,.01)," failures=",faults.size())
	quit(1 if not faults.is_empty() else 0)
