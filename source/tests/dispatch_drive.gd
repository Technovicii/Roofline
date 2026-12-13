extends SceneTree
## Run the real main scene: F10 → five contracts → best scores → return.
## No warp, checkpoint mutation, action injection or disable-physics shortcuts.
## Headless Godot cannot capture a mouse, so the fixture sets just aim yaw.
## Non-headless runs send the same turn as a mouse-motion event instead.
const MANIFESTS := ["ABabCc","ABaCbcDd","ABabCDcd","AaCBcbDdEe","ABabCcDEdFef"]
var game
var d
var runner
var fails := 0
var jumps := 0
var legs := 0
var frames := 0
var issued := 0
var gallery := ""

# Optional native review: pass --disable-render-loop --fixed-fps 60 before
# --script and -- --dispatch-shots=/absolute/folder after the script path.
# Every image comes from a normal keyboard/mouse run and the actual HUD.
func _capture(label: String) -> void:
	if gallery.is_empty(): return
	RenderingServer.force_draw(false,1.0/60)
	RenderingServer.force_draw(false,1.0/60)
	var img := root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(gallery.path_join(label+".png"))!=OK:
		_check(false,"native capture: "+label)

func _initialize() -> void:
	call_deferred("_go")

func _key(k: Key,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func _tap(k: Key) -> void:
	_key(k,true)
	_key(k,false)

func _check(ok: bool,label: String) -> bool:
	if not ok:
		fails += 1
		printerr("FAIL ",label)
	return ok

func _go() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dispatch-shots=") and DisplayServer.get_name()!="headless":
			gallery = arg.trim_prefix("--dispatch-shots=")
			if not gallery.is_absolute_path() or DirAccess.make_dir_recursive_absolute(gallery)!=OK:
				quit(1)
				return
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://dispatch-drive-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	d = game.dispatch
	runner = game.player
	_tap(KEY_F10)
	await process_frame
	if not _check(game.phase=="dispatch_select" and d.active,"F10 opens dispatch menu"):
		quit(1)
		return
	_capture("dispatch-00-manifest")
	for i in MANIFESTS.size():
		if i:
			_tap(KEY_ESCAPE)
			await process_frame
			_tap(KEY_RIGHT)
		_tap(KEY_ENTER)
		await physics_frame
		if not _check(game.phase=="play" and d.index==i,"Start shift %d"%(i+1)): break
		if not await _route(MANIFESTS[i]): break
		print("DISPATCH %d %s | %.2f / %d s | %d deliveries | %d crossings | %d jumps | %d recoveries | %d pts / %s" %
			[i+1,d.run.plan.name,d.run.elapsed,d.run.plan.secs,d.run.delivered,legs,jumps,d.run.falls,d.result.points,d.result.rank])
		if not _check(d.run.falls==0 and d.result.rank=="S" and d.result.saved,"clean S and score saved"): break
		issued += d.run.delivered
		_capture("dispatch-%02d-score"%(i+1))
	if fails==0:
		_tap(KEY_ESCAPE)
		_tap(KEY_ESCAPE)
		await process_frame
		_check(not d.active and game.phase=="menu" and game.hud.visible,"route back to menu")
		_tap(KEY_F10)
		await process_frame
		for plan in d.plans:
			var rec: Dictionary = d.ledger.records[plan.id]
			_check(rec.rank=="S" and rec.points>0 and rec.sweep>0 and rec.clears==1,"read local sweep for "+plan.id)
		_capture("dispatch-99-ledger")
		_tap(KEY_ESCAPE)
	for path in DirAccess.get_files_at("user://"):
		if path.begins_with(game._save_file.get_basename().get_file()+"-") and path.begins_with("dispatch-drive-"):
			DirAccess.remove_absolute("user://"+path)
	print("Dispatch full-route failures: ",fails," | delivered: ",issued)
	quit(1 if fails else 0)

func _aim(dist: Vector3) -> void:
	var yaw := atan2(-dist.x,-dist.z)
	if DisplayServer.get_name()=="headless":
		runner.yaw = yaw
		return
	var turn := InputEventMouseMotion.new()
	turn.screen_relative = Vector2(angle_difference(yaw,float(runner.yaw))/float(runner.sensitivity),0.0)
	turn.relative = turn.screen_relative
	Input.parse_input_event(turn)
	Input.flush_buffered_events()

func _route(route: String) -> bool:
	for j in 4: await physics_frame
	frames = 0
	if d.index==0: _capture("dispatch-01-intro")
	legs = 0
	jumps = 0
	_tap(KEY_G)
	_key(KEY_SHIFT,true)
	_key(KEY_W,true)
	await physics_frame
	_key(KEY_SHIFT,false)
	await physics_frame
	if not _check(d.run.orders[0].state==1 and runner.sprint_enabled(),"first cargo and sprint"): return false
	for mark in route.substr(1):
		var n := mark.to_upper().unicode_at(0)-65
		var order: Dictionary = d.run.orders[n]
		var sender: bool = mark==mark.to_upper()
		if not sender and order.state==2: continue # already delivered en route
		var point: Vector3 = order.src if sender else order.dst
		if not await _walk(point): return false
		if sender: _tap(KEY_G)
		if not _check(order.state==(1 if sender else 2),"handoff "+mark+" at "+str(runner.global_position)): return false
	_key(KEY_W,false)
	_key(KEY_SPACE,false)
	await process_frame
	return _check(game.phase=="dispatch_done" and d.run.swept(),"all recipients reached via physical motion")

func _walk(goal: Vector3) -> bool:
	var from: Vector3 = runner.global_position
	var path: Array = d.ui.nav.path(from,goal)
	if path.size()==1:
		if from.distance_to(goal)<2.0: return true
		path.append(path[0])
	for j in range(1,path.size()):
		var a: Vector3 = game.city.roof_point(path[j-1].x,path[j-1].y)
		var b: Vector3 = game.city.roof_point(path[j].x,path[j].y)
		var axis := b-a
		axis.y = 0
		axis = axis.normalized()
		var triggered := false
		var done := false
		for k in 220:
			var pos: Vector3 = runner.global_position
			var dpos := b-pos
			dpos.y = 0.0
			if dpos.length()<=1.02 or game.phase=="dispatch_done":
				done = true
				legs += 1
				break
			_aim(dpos)
			_key(KEY_SPACE,false)
			if not triggered and (pos-a).dot(axis)>=7.82 and runner.is_on_floor():
				triggered = true
				jumps += 1
				_key(KEY_SPACE,true)
			await physics_frame
			frames += 1
			if not gallery.is_empty() and frames in [52,120,193,231,310]:
				_capture("dispatch-%02d-run-%03d"%[d.index+1,frames])
			if not _check(d.run.falls==0 and game.phase in ["play","dispatch_done"],
				"uninterrupted route from %s to %s at %s"%[a,b,pos]): return false
		if not _check(done,"failed to reach %s from %s, at %s after %d frames"%[b,a,runner.global_position,frames]): return false
	return true
