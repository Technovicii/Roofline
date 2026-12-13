extends SceneTree
## Verify postgame aggregate timing and isolation from regular chapter records.
## A completed profile is staged here deliberately. campaign_drive.gd verifies
## that ordinary play can actually reach and finish each of these routes.
var game
var bad := 0
var count := 0

func _initialize() -> void: call_deferred("_run")

func tap(k: Key) -> void:
	for pressed in [true,false]:
		var e := InputEventKey.new()
		e.pressed = pressed
		e.physical_keycode = k
		e.keycode = k
		root.push_input(e)

func check(ok: bool, label: String) -> void:
	count += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok: bad += 1

func step(n: int) -> void:
	for i in n: await physics_frame

func _run() -> void:
	var path := "user://qa-postgame-%d.cfg" % Time.get_ticks_usec()
	game = load("res://main.tscn").instantiate()
	game._save_file = path
	root.add_child(game)
	await step(6)
	var relay: Node = game.campaign
	tap(KEY_B)
	tap(KEY_F5)
	check(game.phase=="chapter_select" and not relay.relay_active,"F5 locked until classic chapter five")
	tap(KEY_ESCAPE)
	for e in relay.archive.entries:
		e.completed=true
		e.unlocked=true
		e.stars=1
		e.best=110.0
		e.saved_gate=2
		e.seconds=35.0
	relay.archive.write()
	tap(KEY_B)
	check(relay.ui.catalog[0].relay_available,"F5 available on completion")
	tap(KEY_F5)
	await step(6)
	check(game.phase=="play" and relay.relay_active and relay.index==0 and game.current_gate==0,"full launch starts at the quay, ignoring old chapter checkpoints")
	if not relay.relay_active:
		quit(1)
		return
	var start: float = relay.relay_time
	tap(KEY_R)
	check(is_equal_approx(relay.relay_time, start+5.0),"retry adds exactly five seconds")
	tap(KEY_ESCAPE)
	start=relay.relay_time
	await step(4)
	check(is_equal_approx(relay.relay_time,start),"pause excludes menu time")
	tap(KEY_X)
	await step(7)
	check(relay.index==0 and relay.relay_falls==0 and relay.relay_time<1,"X resets aggregate time and penalties")
	var sum := 0.0
	for i in 5:
		check(relay.relay_active and relay.index==i and game.phase=="play","correct relay segment "+str(i+1))
		check(relay.data.gear.is_empty() and relay.stock.is_empty(),"classic relay excludes V4 supplies")
		tap(KEY_G)
		check(game.player.gear_status().kind=="","classic relay cannot use a supply")
		if i==1 or i==3:
			tap(KEY_R)
		for g in relay.data.gates:
			game.player.respawn(g)
			await step(4)
		check(game.phase=="chapter_done" and relay.ui.info.relay_active,"segment finish retains relay state")
		sum+=game.elapsed
		if i==4:
			check(relay.relay_falls==2 and absf(relay.relay_time-sum-10.0)<.005,"all five splits plus two penalties counted")
			check(relay.ui.info.relay_pb and is_equal_approx(relay.archive.relay_best, relay.relay_time),"aggregate PB persisted independently")
		tap(KEY_ENTER)
		await step(7)
	check(game.phase=="chapter_select" and not relay.relay_active,"finish returns to selector")
	check(relay.ui.catalog[0].relay_best>10.0,"selector displays completed total")
	var disk = load("res://game/campaign/archive.gd").new()
	disk.load_profile(path)
	check(is_equal_approx(disk.relay_best, relay.relay_time),"aggregate survives profile reload")
	for e in disk.entries:
		check(e.saved_gate==2 and e.best==110.0 and e.stars==1,"ordinary replay checkpoint and chapter record untouched")
	tap(KEY_F5)
	await step(8)
	tap(KEY_ESCAPE)
	relay.back()
	check(not relay.relay_active and game.phase=="chapter_select","return from pause abandons relay only")
	tap(KEY_ESCAPE)
	check(game.phase=="menu" and game.city.is_inside_tree(),"V2 city restored intact")
	for file in [path,disk.path,disk.path+".prev",disk.path+".new"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("Postgame checks: ",count,"; failures: ",bad)
	quit(int(bad>0))
