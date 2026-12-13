extends SceneTree
## Edge cases for the delivery mode. Unlike dispatch_drive.gd, this suite
## isolates rules and simulates near-expiry and falls without traversing runs.
const Session = preload("res://game/dispatch/session.gd")
const Keys = preload("res://game/keybindings.gd")
var game
var d
var checked := 0
var fails := 0
var profile := ""

func _initialize() -> void:
	_go.call_deferred()

func check(ok: bool, why: String) -> bool:
	checked += 1
	if not ok:
		fails += 1
		printerr("FAIL ",why)
	else:
		print("PASS ",why)
	return ok

func event(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	event(k,true)
	event(k,false)

func click(id: String) -> void:
	if not d.ui.hit.has(id):
		check(false,"button visible: "+id)
		return
	var center: Vector2 = d.ui.hit[id].get_center()
	var p: Vector2 = d.ui.s.get_global_transform_with_canvas()*center
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position=p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func frames(n: int) -> void:
	for i in n: await physics_frame

func _go() -> void:
	game = load("res://main.tscn").instantiate()
	profile = "user://dispatch-test-%d"%Time.get_ticks_usec()
	game._save_file = profile+".cfg"
	root.add_child(game)
	await frames(4)
	d = game.dispatch
	tap(KEY_F10)
	await frames(3)
	if not check(d.active and game.phase=="dispatch_select" and paused,"board is independent and frozen"):
		quit(1)
		return
	_rules()
	_graph()
	await _controls()
	await _finish_cases()
	await _protect()
	game._show_menu()
	await frames(3)
	check(not d.active and game.hud.is_processing_input() and game.hud.visible and game.city.is_inside_tree(),"return restores city inputs, camera and HUD")
	check(not FileAccess.file_exists(game._save_file),"no writes to legacy competition record")
	tap(KEY_B)
	await frames(2)
	check(game.campaign.active and not d.active,"chapter select still opens after repeated shifts")
	tap(KEY_ESCAPE)
	root.remove_child(game)
	game.free()
	for path in DirAccess.get_files_at("user://"):
		if path.begins_with(profile.get_file()+"-"): DirAccess.remove_absolute("user://"+path)
	print("Dispatch tests: %d checks, %d failures"%[checked,fails])
	quit(1 if fails else 0)

func _session(n: int) -> Session:
	var r := Session.new()
	r.begin(d.plans[n])
	return r

func _rules() -> void:
	var r := _session(0)
	r.tick(35.0)
	check(not r.started and r.elapsed==0,"no countdown while reading the opening prompt")
	check(r.pickup(1) and r.pickup(0) and not r.pickup(2) and not r.pickup(0),"take B before A, no duplicates or third parcel")
	check(r.drop(2)==0 and r.drop(0)==210 and r.drop(0)==0,"only deliver the parcel held; no duplicate income")
	r.tick(12.0)
	check(r.drop(1)==300 and r.chain==2 and r.pair_total==60 and r.chain_total==50,"two carried bonuses and exact 12-second chain")
	check(r.quota_met() and not r.swept() and r.payout(false).points==633,"voluntary early bank includes remaining whole seconds")
	r.tick(100.0)
	check(r.chain==0 and r.payout(true).points==382,"expiry after quota banks 75 percent rounded down")
	r = _session(1)
	r.pickup(0)
	r.tick(14.9)
	check(r.drop(0)==320 and r.cold_total==100,"cold shipment arrives just inside its window")
	r = _session(1)
	r.pickup(0)
	r.tick(15.1)
	check(r.drop(0)==220 and r.cold_total==0 and r.delivered==1,"warmed cargo still counts without its bonus")
	r = _session(2)
	r.pickup(0)
	var mask := r.fragile_mask()
	r.pickup(2)
	r.hard_landing(mask)
	check(r.orders[0].guard==1 and r.orders[2].guard==2,"landing damage targets only cargo held at impact")
	check(r.drop(0)==310 and r.glass_total==60,"each intact protection cell pays 60")
	r.recover(true)
	check(r.chain==0 and r.falls==1 and r.orders[2].guard==1 and r.occupied==1 and r.elapsed==3.0,"recovery preserves cargo, breaks streak and charges three seconds")
	r = _session(3)
	r.pickup(0)
	check(r.occupied==2 and not r.valid(1) and not r.pickup(1),"heavy cargo blocks other orders until delivered")
	r.drop(0)
	r.pickup(2)
	check(not r.pickup(3) and r.valid(1),"heavy item cannot be squeezed into a single spare slot")
	r = _session(0)
	for i in 3:
		r.pickup(i)
		r.tick(5.0)
		r.drop(i)
	var full := r.payout(false)
	check(full.points==1134 and full.rank=="S" and full.full==250 and full.clock==114,"complete sweep payout, clock, chain, rank")
	check(_session(0).orders[0].state==0 and _session(0).occupied==0,"new runs read an immutable manifest")

func _graph() -> void:
	var unique := true
	var valid := true
	var paths := 0
	for plan in d.plans:
		var cells := []
		for order in plan.cargo:
			if order.src in cells or order.dst in cells or order.src==order.dst: unique=false
			cells.append(order.src)
			cells.append(order.dst)
		for a in cells:
			for b in cells:
				if a==b: continue
				var path: Array = d.ui.nav.path(a,b)
				if path.size()<2 or path[0]!=d.ui.nav.cell(a) or path[-1]!=d.ui.nav.cell(b):
					valid=false
					continue
				for j in range(1,path.size()):
					var x: Vector2i=path[j-1]
					var y: Vector2i=path[j]
					if x.distance_squared_to(y)!=1 or d.ui.nav._blocked.has(Vector4i(x.x,x.y,y.x,y.y)): valid=false
				paths += 1
	check(unique,"no overlapping exchange stations")
	check(valid and paths==364,"all %d ordered station pairs connected without a diagonal or obstructed approach"%paths)

func _controls() -> void:
	click("pick:1")
	await frames(3)
	click("go")
	await frames(9)
	if not check(game.phase=="play" and d.index==1 and d.nearby==0,"mouse selection and start place courier at A"):
		game._show_menu()
		tap(KEY_F10)
		d.start(1)
	var map: Array = Keys.DEFAULTS.duplicate()
	map[17] = KEY_Y
	map[9] = KEY_H
	Keys.install(map)
	tap(KEY_G)
	check(d.run.occupied==0,"old gear key ignored after rebind")
	tap(KEY_Y)
	await frames(4)
	check(d.run.occupied==1 and d.run.started,"new gear key accepts parcel")
	tap(KEY_TAB)
	check(d.run.track==1,"Tab changes tracking without changing order or capacity")
	tap(KEY_ENTER)
	check(game.phase=="play" and not paused,"cash-out blocked before minimum")
	tap(KEY_F2)
	check(not d.ui.visible,"instrument toggle only hides courier HUD")
	tap(KEY_ESCAPE)
	await frames(5)
	var t: float = d.run.elapsed
	check(paused and d.ui.visible and game.phase=="pause","Esc pause overrides clean view")
	click("track:0")
	await frames(5)
	check(d.run.track==0 and d.run.elapsed==t,"click to track on pause; countdown frozen")
	tap(KEY_F4)
	await frames(6)
	check(game.settings_open() and d.run.elapsed==t,"settings on pause do not advance cold chain")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(not paused and not d.ui.visible and game.phase=="play","return restores previous clean HUD state")
	tap(KEY_F2)
	tap(KEY_F1)
	tap(KEY_H)
	tap(KEY_G)
	tap(KEY_ENTER)
	await frames(5)
	check(game.phase=="guide" and d.run.elapsed==t and d.run.falls==0,"handbook retains input priority, contract and cargo")
	tap(KEY_ESCAPE)
	await frames(3)
	check(game.phase=="play" and d.active and d.run.occupied==1,"handbook closes back to same delivery")
	root.focus_exited.emit()
	await frames(4)
	check(game.phase=="pause" and paused,"focus loss pauses run")
	tap(KEY_ESCAPE)
	tap(KEY_R)
	check(d.run.falls==0,"old recovery key ignored")
	t = d.run.elapsed
	tap(KEY_H)
	check(d.run.falls==1 and is_equal_approx(d.run.elapsed,t+3.0) and d.run.occupied==1,"remapped recovery safely restores loaded cargo once")
	Keys.install(Keys.DEFAULTS.duplicate())
	game.player.global_position=Vector3(0,-21,0)
	await frames(4)
	check(d.run.falls==2 and game.player.global_position.distance_to(d.run.checkpoint)<.4 and d.run.occupied==1,"fall returns to last actual handoff point and keeps cargo")

func _finish_cases() -> void:
	d.run.elapsed = d.run.plan.secs-.01
	await frames(4)
	check(game.phase=="dispatch_done" and d.result.points==0 and not d.result.success and not FileAccess.file_exists(d.ledger.path),"failure cannot overwrite scorebook")
	tap(KEY_R)
	await frames(3)
	check(game.phase=="play" and d.run.elapsed==0 and d.run.occupied==0 and d.run.falls==0,"retry completely resets inventory, clock and failures")
	d.start(0)
	d.run.pickup(1)
	d.run.drop(1)
	d.run.pickup(2)
	d.run.drop(2)
	tap(KEY_ENTER)
	check(game.phase=="pause" and d.options()[d._focus]=="bank","first Enter reveals bank confirmation")
	tap(KEY_ESCAPE)
	check(game.phase=="play" and d.run.delivered==2,"cancel cash-out resumes shift")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	var best: int = d.result.points
	check(game.phase=="dispatch_done" and d.result.success and d.result.best and d.result.saved and best>0,"confirmed early bank writes an independent best")
	tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	d.run.pickup(1)
	d.run.drop(1)
	d.run.pickup(2)
	d.run.drop(2)
	d.run.elapsed = d.run.plan.secs-.01
	await frames(4)
	check(d.result.success and d.result.lost>0 and not d.result.best,"timeout after quota applies penalty rather than total loss")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	tap(KEY_F10)
	await frames(2)
	check(d.ledger.records.loop.clears==2 and d.ledger.records.loop.points==best,"reopening reads highest score, not most recent")

func _jump(protect: bool, late := false) -> void:
	event(KEY_SPACE,true)
	await frames(2)
	event(KEY_SPACE,false)
	if late:
		for i in 75:
			if d._guard_frames>0: break
			await physics_frame
		check(d._guard_frames>0,"detected actual unprotected landing")
		event(KEY_CTRL,true)
		await frames(4)
		event(KEY_CTRL,false)
	else:
		await frames(32)
		if protect: event(KEY_CTRL,true)
		await frames(20)
		if protect: event(KEY_CTRL,false)
	await frames(42)

func _protect() -> void:
	d.start(2)
	await frames(8)
	tap(KEY_G)
	await _jump(true)
	check(d.run.orders[0].guard==2 and d.run.falls==0,"real jump and buffered landing roll preserve both cells")
	await _jump(true,true)
	check(d.run.orders[0].guard==2,"just-late corrective roll does not get charged prematurely")
	await _jump(false)
	check(d.run.orders[0].guard==1 and d.run.falls==0,"unprotected jump takes exactly one cell")
	tap(KEY_R)
	check(d.run.orders[0].guard==0 and d.run.occupied==1,"reset cannot refresh a damaged item")
