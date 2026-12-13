extends Node
## Independent city mode. No route gates, ghosts, campaign saves or editors.
## Only this director handles dispatch input; the player keeps the usual map.
const Catalog = preload("res://game/dispatch/catalog.gd")
const Session = preload("res://game/dispatch/session.gd")
const Ledger = preload("res://game/dispatch/ledger.gd")
const Pads = preload("res://game/dispatch/pads.gd")
const Display = preload("res://game/dispatch/display.gd")
const Keys = preload("res://game/keybindings.gd")
const REACH_SQ := 2.55*2.55
const INPUT_WINDOW := 0.47
var game
var ui
var active := false
var index := 0
var plans := []
var ledger := Ledger.new()
var run: Session
var result := {}
var pads: Node3D
var nearby := -1
var clean := false
var _prior_clean := false
var _pickup_window := 0.0
var _pending_guard := 0
var _guard_frames := 0
var _focus := 0

func setup(host: Node) -> void:
	game = host
	name = "Dispatch"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if game.hud.has_signal("dispatch_requested"):
		game.hud.connect("dispatch_requested",open)
	game.player.action_performed.connect(_action)

func open() -> void:
	if active or game.phase!="menu" or game._atlas_open or game.settings_open() or game.campaign.active: return
	if not is_instance_valid(ui):
		ui = Display.new()
		add_child(ui)
		ui.setup(self)
	plans = Catalog.plans(game.city)
	ledger.load_records(game._save_file,plans)
	active = true
	_prior_clean = game._clean_view
	game.hud.hide()
	game.hud.set_process_input(false)
	for g in game._gate_nodes: g.hide()
	game.echo.hide()
	game.windmarks.hide()
	game.city.call("set_guidance",{},0,false)
	game.wayfinder.hide()
	select_board()

func _reset_pads() -> void:
	if is_instance_valid(pads):
		pads.hide()
		pads.queue_free()
	pads = null

func leave() -> void:
	if not active: return
	active = false
	_reset_pads()
	run = null
	ui.close()
	game._clean_view = _prior_clean
	game.hud.show()
	game.hud.set_process_input(true)
	game.wayfinder.visible = not _prior_clean

func select_board() -> void:
	_reset_pads()
	run = null
	_focus = 0
	game.phase = "dispatch_select"
	game._set_paused(true)
	game.menu_camera.make_current()
	ui.swap("select")

func start(n: int) -> void:
	if not active or game.settings_open() or n<0 or n>=plans.size(): return
	index = n
	_reset_pads()
	result = {}
	run = Session.new()
	var first: Dictionary = plans[n].cargo[0]
	var route: Array = ui.nav.path(first.src,first.dst)
	var cell: Vector2i = route[1]-route[0] if route.size()>1 else Vector2i.UP
	run.begin(plans[n],Vector3(cell.x,0,cell.y))
	pads = Pads.new()
	add_child(pads)
	pads.setup(run.orders)
	_pending_guard = 0
	_guard_frames = 0
	_pickup_window = 0.0
	clean = false
	game.elapsed = 0.0
	game.free_run = false
	game._total_falls = 0
	game.checkpoint = run.checkpoint
	game.player.respawn(run.spawn,run.position(0)-run.spawn)
	nearby = _sender(run.spawn)
	pads.update(run,run.spawn,0.0,reduced(),false)
	resume()

func reduced() -> bool:
	return is_instance_valid(game.settings) and bool(game.settings.options.get("reduced_motion",false))

func resume() -> void:
	if not active or run==null or game.settings_open(): return
	game.phase = "play"
	game.player.camera.make_current()
	game.player.avatar_pivot.visible = not bool(game.player.is_first_person())
	game._set_paused(false)
	ui.swap("play")
	ui.visible = not clean

func pause_game(bank := false) -> void:
	if game.phase!="play": return
	game.phase = "pause"
	_pickup_window = 0.0
	_focus = 1 if bank and run.quota_met() else 0
	game._set_paused(true)
	ui.swap("pause")

func _finish(timeout: bool) -> void:
	if run==null or not result.is_empty(): return
	result = run.payout(timeout)
	ledger.submit(run,result)
	game.phase = "dispatch_done"
	game._set_paused(true)
	if not result.success: game.sound.play_event("dispatch_fail")
	elif not run.swept(): game.sound.play_event("dispatch_deliver")
	_focus = 0
	ui.swap("done")

func _action(label: String) -> void:
	if not active or game.phase!="play" or run==null: return
	# The controller accepts a just-late roll. Hold only the fragile items
	# carried at impact, and defer valuation across its correction window.
	if label=="落地":
		_pending_guard = run.fragile_mask()
		_guard_frames = 5
	elif label=="落地翻滚":
		_pending_guard = 0
		_guard_frames = 0

func recover(fell: bool) -> void:
	if not active or game.phase!="play" or run==null: return
	_pending_guard = 0
	_guard_frames = 0
	_pickup_window = 0.0
	run.recover(fell)
	game.elapsed = run.elapsed
	game._total_falls = run.falls
	if run.left()<=Session.CLOCK_EPS:
		_finish(true)
		return
	var d := run.position(run.track)-run.checkpoint
	# Face an axis with a safe takeoff lane, not a dead-end rooftop corner.
	var route: Array = ui.nav.path(run.checkpoint,run.position(run.track))
	if route.size()>1:
		var first: Vector2i = route[1]-route[0]
		d = Vector3(first.x,0,first.y)
	elif absf(d.x)>absf(d.z): d.z = 0.0
	else: d.x = 0.0
	game.player.respawn(run.checkpoint,d)
	game.sound.play_event("respawn")
	nearby = _sender(run.checkpoint)

func _within(p: Vector3, q: Vector3) -> bool:
	var d := p-q
	return absf(d.y)<=2.25 and d.x*d.x+d.z*d.z<=REACH_SQ

func _sender(pos: Vector3) -> int:
	for i in run.orders.size():
		if run.orders[i].state==Session.WAIT and _within(pos,run.orders[i].src): return i
	return -1

func _try_pickup() -> void:
	if _pickup_window<=0.0 or nearby<0: return
	_pickup_window = 0.0
	if run.pickup(nearby):
		game.checkpoint = run.checkpoint
		game.sound.play_event("dispatch_pickup")
		nearby = -1

func tick(dt: float) -> void:
	if not active or game.phase!="play" or run==null: return
	var pos: Vector3 = game.player.global_position
	if not run.started and (pos.distance_squared_to(run.spawn)>.25 or float(game.player.get_speed())>.5):
		run.started = true
	run.tick(dt)
	game.elapsed = run.elapsed
	if run.left()<=Session.CLOCK_EPS:
		_finish(true)
		return
	if pos.y < -13.0:
		recover(true)
		return
	if _guard_frames>0:
		_guard_frames -= 1
		if _guard_frames==0 and _pending_guard:
			run.hard_landing(_pending_guard)
			_pending_guard = 0
	for i in run.orders.size():
		var o: Dictionary = run.orders[i]
		if o.state!=Session.LOAD or not _within(pos,o.dst): continue
		if _pending_guard&(1<<i): continue
		run.drop(i)
		game.checkpoint = run.checkpoint
		game.sound.play_event("dispatch_deliver")
		if run.swept():
			_finish(false)
			return
	nearby = _sender(pos)
	_try_pickup()
	_pickup_window = maxf(0.0,_pickup_window-dt)
	pads.update(run,pos,dt,reduced(),clean)
	game.sound.update_motion(game.player.get_speed(),game.player.is_on_floor(),game.player.get_state_label(),dt)
	if not clean: ui.refresh()

func options() -> Array:
	if game.phase=="pause":
		return ["resume","bank","retry","board"] if run.quota_met() else ["resume","retry","board"]
	if game.phase=="dispatch_done":
		return ["retry","next","board"] if result.success else ["retry","board"]
	return ["go","menu"]

func command(id: String) -> void:
	if not active or game.settings_open() or game.phase=="guide": return
	if id.begins_with("pick:") and game.phase=="dispatch_select":
		index = clampi(int(id.get_slice(":",1)),0,plans.size()-1)
		_focus = 0
		ui.refresh()
	elif id.begins_with("track:") and game.phase=="pause":
		var i := int(id.get_slice(":",1))
		if run.valid(i):
			run.track = i
			ui.refresh()
	elif id in options():
		match id:
			"go", "retry": start(index)
			"next": start(posmod(index+1,plans.size()))
			"menu": game._show_menu()
			"resume": resume()
			"bank": _finish(false)
			"board": select_board()

func key(event: InputEvent) -> void:
	if game.phase=="guide": return
	if not active or not event is InputEventKey or not event.pressed or event.echo: return
	if game.settings_open(): return
	var k: int = event.keycode if event.keycode else event.physical_keycode
	var enter := k==KEY_ENTER or k==KEY_KP_ENTER
	if k==KEY_M:
		var m := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0,m)
		if run!=null: run.notify("已静音" if m else "已打开声音",1.25)
	elif k==KEY_F11:
		if DisplayServer.get_name()!="headless":
			var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif game.phase=="play":
		if k==KEY_ESCAPE: pause_game()
		elif event.is_action_pressed("restart",false): recover(false)
		elif event.is_action_pressed("gear",false):
			_pickup_window = INPUT_WINDOW
			nearby = _sender(game.player.global_position)
			_try_pickup()
		elif k==KEY_TAB: run.cycle()
		elif k==KEY_F2:
			clean = not clean
			ui.visible = not clean
		elif enter and run.quota_met(): pause_game(true)
		else: return
	elif k==KEY_ESCAPE:
		if game.phase=="pause": resume()
		elif game.phase=="dispatch_select": game._show_menu()
		else: select_board()
	elif enter: command(options()[_focus])
	elif game.phase=="dispatch_select" and k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		index = posmod(index + (-1 if k in [KEY_LEFT,KEY_UP] else 1),plans.size())
		_focus = 0
		ui.refresh()
	elif game.phase=="pause" and k==KEY_TAB:
		run.cycle()
		ui.refresh()
	elif game.phase=="dispatch_done" and event.is_action_pressed("restart",false): start(index)
	elif k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
		_focus = posmod(_focus+(-1 if k in [KEY_LEFT,KEY_UP] else 1),options().size())
		ui.refresh()
	else: return
	get_viewport().set_input_as_handled()
