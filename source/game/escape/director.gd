extends Node
## Independent survival mode. Timing, cleanup and records do not use the
## city or chapter checkpoint logic. Only the normal character does traversal.
const Route = preload("res://game/escape/route.gd")
const Stream = preload("res://game/escape/stream.gd")
const Roof = preload("res://game/escape/roof.gd")
const Hunter = preload("res://game/escape/pursuer.gd")
const Display = preload("res://game/escape/display.gd")
const Keys = preload("res://game/keybindings.gd")
const SIZE := Route.LENGTH
const STYLES := ["滑铲接跳","滚身接跳","借力接跳","空踏跳","蹬墙跳","换墙跳","蓄力远跳","落地翻滚","俯冲翻滚","撑跃","攀上"]
var game
var ui: Display
var stream: Stream
var hunter: Hunter
var rear: Camera3D
var active := false
var hard := false
var code := 0
var focus := 0
var clean := false
var back_view := false
var records := []
var result := ""
var best := false
var saved := true
var path := ""
var distance := 0.0
var furthest := 0.0
var time := 0.0
var chips := 0
var clears := 0
var streak := 0
var best_streak := 0
var bonus := 0
var retries := 0
var style_count := 0
var magnet := 0.0
var calm := 0.0
var blaze := 0.0
var assist := false
var hot_chips := 0
var pace := Hunter.CLASSIC_START
var tier := 1
var max_pace := 0.0
var forward_speed := 0.0
var _calm_factor := 0.0
var hook := false
var shield := false
var step := false
var message := ""
var until := 0.0
var _seen := 0
var _last_style := ""
var _style_time := 0.0
var _refresh := 0.0
var _hit := false
var _prior_clean := false
var _rear_prev := Transform3D.IDENTITY
var _rear_next := Transform3D.IDENTITY
var _rng := RandomNumberGenerator.new()

func setup(host: Node) -> void:
	game = host
	name = "Escape"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if game.hud.has_signal("escape_requested"): game.hud.connect("escape_requested",open)
	game.player.action_performed.connect(_action)
	_rng.randomize()

func open() -> void:
	if active or game.phase!="menu" or game._atlas_open or game.settings_open() or game.campaign.active or game.dispatch.active: return
	active = true
	_prior_clean = game._clean_view
	game.hud.hide()
	game.hud.set_process_input(false)
	for g in game._gate_nodes: g.hide()
	game.windmarks.hide()
	game.echo.hide()
	game.wayfinder.hide()
	if game.city.get_parent(): game.remove_child(game.city)
	game.world.set_chapter_profile(9)
	if not is_instance_valid(ui):
		ui = Display.new()
		add_child(ui)
		ui.setup(self)
	stream = Stream.new()
	add_child(stream)
	stream.setup(game.city,game._graphics_economy)
	hunter = Hunter.new()
	add_child(hunter)
	rear = Camera3D.new()
	add_child(rear)
	rear.fov = 76
	rear.near = .07
	rear.far = 530
	_load()
	_shuffle()
	select()

func _shuffle() -> void:
	var before := code
	while before==code: code = _rng.randi_range(100000,999999)

func _load() -> void:
	path = game._save_file.get_basename()+"-escape-v51.cfg"
	var cfg := ConfigFile.new()
	var ok := cfg.load(path)==OK
	records.clear()
	for section in ["sky","storm"]:
		var row := {"distance":0,"score":0,"chain":0,"code":0,"runs":0}
		if ok:
			for k in row:
				var v: Variant = cfg.get_value(section,k,0)
				if v is int and v>=0 and v<1000000000000:
					if k!="code" or (v>=100000 and v<=999999): row[k] = v
		records.append(row)

func _save() -> void:
	var row: Dictionary = records[int(hard)]
	best = score()>row.score
	if best:
		row.score = score()
		row.code = code
	row.distance = maxi(row.distance,floori(furthest))
	row.chain = maxi(row.chain,best_streak)
	row.runs += 1
	var cfg := ConfigFile.new()
	for i in 2:
		for k in records[i]: cfg.set_value("storm" if i else "sky",k,records[i][k])
	saved = cfg.save(path)==OK

func leave() -> void:
	if not active: return
	active = false
	_rear(false)
	game.sound.set_escape_pressure(-1.0)
	game.player.set_escape_run(false)
	game.menu_camera.make_current()
	for n in [stream,hunter,rear]:
		if is_instance_valid(n):
			if n.get_parent(): n.get_parent().remove_child(n)
			n.queue_free()
	stream = null
	hunter = null
	rear = null
	if not game.city.get_parent(): game.add_child(game.city)
	game.world.set_chapter_profile(-1)
	game._clean_view = _prior_clean
	game.hud.show()
	game.hud.set_process_input(true)
	game.wayfinder.visible = not _prior_clean
	ui.close()

func select() -> void:
	game.phase = "escape_select"
	game._set_paused(true)
	game.sound.set_escape_pressure(-1.0)
	game.player.set_escape_run(false)
	_rear(false)
	focus = 0
	stream.start(code,hard)
	hunter.reset(hard)
	game.player.respawn(Vector3.ZERO)
	game.player.avatar_pivot.visible = true
	rear.fov = 53.
	rear.position = Vector3(-2.04,1.53,-3.96)
	rear.look_at(Vector3(-2.61,-.45,3.8))
	rear.make_current()
	ui.swap("select")

func start() -> void:
	if not active or game.settings_open(): return
	game._set_paused(true)
	if stream.code!=code or stream.hard!=hard or game.phase!="escape_select":
		stream.start(code,hard)
	hunter.reset(hard)
	distance = 0.0
	furthest = 0.0
	time = 0.0
	chips = 0
	clears = 0
	streak = 0
	best_streak = 0
	bonus = 0
	retries = 0
	style_count = 0
	magnet = 0.0
	calm = 0.
	blaze = 0.
	assist = false
	hot_chips = 0
	tier = 1
	pace = Hunter.pace(0.,hard)
	max_pace = 0.
	forward_speed = 0.
	_calm_factor = 0.
	hook = false
	shield = false
	step = false
	message = ""
	until = 0.0
	result = ""
	saved = true
	best = false
	_seen = 0
	_last_style = ""
	_style_time = 0.0
	_refresh = 0.0
	_hit = false
	clean = false
	back_view = false
	focus = 0
	game.elapsed = 0.0
	game.free_run = false
	game._total_falls = 0
	game.checkpoint = Vector3.UP*.06
	game.player.respawn(game.checkpoint)
	game.player.set_escape_run(true)
	game.player.set_escape_pace(pace,assist)
	_resume()

func _resume() -> void:
	game.phase = "play"
	game.player.camera.make_current()
	game.player.avatar_pivot.visible = not game.player.is_first_person()
	game._set_paused(false)
	game.sound.set_escape_pressure(hunter.pressure)
	ui.swap("play")
	ui.visible = not clean

func pause_game() -> void:
	if not active or game.phase!="play": return
	_rear(false)
	game.phase = "pause"
	game._set_paused(true)
	focus = 0
	ui.swap("pause")

func _finish(reason: String) -> void:
	if result!="": return
	_rear(false)
	result = reason
	game.phase = "escape_done"
	game._set_paused(true)
	game.sound.set_escape_pressure(-1.0)
	game.sound.play_event("checkpoint" if reason=="主动收手" else ("escape_caught" if reason=="巡隼追上了你" else "dispatch_fail"))
	_save()
	focus = 0
	ui.swap("done")

func reduced() -> bool:
	return is_instance_valid(game.settings) and bool(game.settings.options.get("reduced_motion",false))

func score() -> int:
	return floori(furthest)*2+(chips+hot_chips)*15+bonus

func notify(txt: String,duration := 1.54) -> void:
	message = txt
	until = time+duration
	_refresh = 0.0

func _rear(on: bool) -> void:
	if on==back_view: return
	back_view = on
	if on:
		rear.fov = 73.
		_update_rear()
		_rear_prev = _rear_next
		rear.make_current()
	else:
		game.player.camera.make_current()
	ui.refresh()

func _update_rear() -> void:
	# A glance cannot change the motor's facing or interrupt a combo.
	var pos: Vector3 = game.player.global_position
	rear.position = Vector3(pos.x,4.35,pos.z-1.1)
	rear.look_at(hunter.position-Vector3.UP*minf(2.3,maxf(0.,hunter.gap)*.16))
	_rear_prev = _rear_next
	_rear_next = rear.transform
	if _rear_prev.origin.distance_squared_to(_rear_next.origin)>4.: _rear_prev = _rear_next

func _process(_dt: float) -> void:
	if not active or not back_view or game.phase!="play": return
	rear.transform = _rear_prev.interpolate_with(_rear_next,clampf(Engine.get_physics_interpolation_fraction(),0.,1.))

func _action(label: String) -> void:
	if not active or game.phase!="play": return
	if label=="抓钩助跃":
		assist = false
		# Assistance does not earn a technique bonus.
		_last_style = ""
		game.sound.play_event("escape_pickup")
	elif label in STYLES or label.contains("攀上"):
		_last_style = label
		_style_time = time+1.72
	elif label=="滑铲":
		_last_style = label
		_style_time = time+1.38

func _award(roof: Roof,event: Dictionary,local: float) -> void:
	if event.done or local<event.end+.34: return
	event.done = true
	clears += 1
	streak += 1
	best_streak = maxi(best_streak,streak)
	var pts := 40+5*mini(10,streak)
	if _last_style!="" and _style_time>=time:
		pts += 45
		style_count += 1
		_last_style = ""
	if event.kind=="fork" and (game.player.global_position.x-roof.plan.a)*event.side>1.1:
		pts += 55
	if event.kind=="high" and (game.player.global_position.x-roof.plan.a)*event.side>.5:
		pts += 95
	if blaze>0.: pts *= 2
	bonus += pts

func _collect(roof: Roof,pos: Vector3) -> void:
	var feet := pos-roof.position
	for item in roof.plan.items:
		if item.taken: continue
		var p: Vector3 = item.p
		var dy := p.y-feet.y
		var field: bool = item.id==Route.SHARD and magnet>0.0
		var reach := 5.8 if field else (1.28 if item.id==Route.SHARD else 1.55)
		if absf(feet.z-p.z)>reach or absf(feet.x-p.x)>reach: continue
		if not field and (dy<-.52 or dy>2.07): continue
		if field and absf(dy)>3.1: continue
		roof.consume(item)
		if item.id==Route.SHARD:
			chips += 1
			if blaze>0.: hot_chips += 1
			if chips%10==0: game.sound.play_event("collect")
			continue
		game.sound.play_event("escape_pickup")
		var extra := false
		match item.id:
			Route.HOOK:
				extra = hook
				hook = true
			Route.STEP:
				extra = step
				step = true
			Route.PULSE:
				extra = not hunter.jam(Hunter.PULSE_TIME)
			Route.MAGNET:
				magnet = 9.
			Route.SHIELD:
				extra = shield
				shield = true
			Route.FOCUS:
				calm = 3.6
			Route.BOOST:
				blaze = 10.
			Route.GRIP:
				extra = assist
				assist = true
		if extra:
			bonus += 80
			notify(Route.ITEMS[item.id]+"  +80",.85)

# A cell has at least a short clear apron before the next seam. Every
# obstacle in a linked sequence must be considered, including the second
# half of an offset bridge and a final gap after a fork. Never respawn in
# empty space at a magic fixed z inherited from the single-beat templates.
static func belay_target(plan: Dictionary,local: float) -> Vector2:
	var z := clampf(local+1.25,.5,SIZE-.51)
	for event in plan.events:
		if event.z>z+5.2: break
		z = maxf(z,event.end+1.11)
		if event.kind=="beam": z = maxf(z,22.4)
		elif event.kind=="fork": z = maxf(z,24.1)
	z = minf(z,SIZE-.51)
	var x: float = plan.b if z>=7 and plan.a!=plan.b else plan.a
	return Vector2(x,z)

func recover(fell := true) -> void:
	if not active or game.phase!="play": return
	if not fell:
		pause_game()
		focus = 1
		ui.refresh()
		return
	if not hook:
		_finish("坠入楼隙")
		return
	# A single-use belay places the runner on the next safe lip, no extra
	# points for the missed hurdle. Do not respawn inside another obstacle.
	hook = false
	streak = 0
	retries += 1
	game._total_falls += 1
	_last_style = ""
	var n := floori(distance/SIZE)
	var d: Dictionary = stream.current(n).plan
	var local := distance-n*SIZE
	var target := belay_target(d,local)
	for e in d.events:
		if e.z<target.y: e.done = true
	var landing := Vector3(target.x,.09,stream.base-n*SIZE-target.y)
	# A caught fall cannot buy a 20 m lead by skipping a linked sequence.
	# The grace window still allows for the new launch from a standstill.
	hunter.travelled += maxf(0.,target.y-local)
	_rear(false)
	game.player.respawn(landing)
	game.player.set_escape_run(true)
	game.player.set_escape_pace(pace,assist)
	hunter.grace = 1.15
	notify("索扣已消耗")
	game.sound.play_event("respawn")

func tick(dt: float) -> void:
	if not active or game.phase!="play": return
	time += dt
	game.elapsed = time
	var now: float = stream.base-game.player.global_position.z
	# Report actual course progress, not the configured top speed. Ignore
	# belay displacements and smooth only this display, never the motor.
	var step_speed := (now-distance)/maxf(.0001,dt)
	if step_speed<Hunter.STORM_CAP+3.:
		forward_speed = lerpf(forward_speed,maxf(0.,step_speed),1.-exp(-17.*dt))
	else: forward_speed = 0.
	distance = now
	furthest = maxf(furthest,distance)
	stream.advance(game.player,distance)
	var pos: Vector3 = game.player.global_position
	if pos.y < -3.8:
		recover(true)
		return
	if time>until: message = ""
	magnet = maxf(magnet-dt,0.)
	blaze = maxf(blaze-dt,0.)
	calm = maxf(calm-dt,0.)
	# Local tempo, never the global simulation rate. Both sides ease
	# into/out of the same envelope, not a sudden jump at the pickup.
	_calm_factor = move_toward(_calm_factor,1. if calm>.5 else 0.,dt*2.2)
	var nominal := Hunter.pace(furthest,hard)
	tier = Hunter.stage(furthest,hard)
	pace = nominal*(1.-.095*_calm_factor)
	if game.player.state=="sprint":
		max_pace = maxf(max_pace,-game.player.velocity.z)
	var n := floori(distance/SIZE)
	var roof := stream.current(n)
	if not is_instance_valid(roof):
		_finish("离开赛道")
		return
	if n>>3>_seen:
		_seen = n>>3
		game.sound.play_event("checkpoint")
	var local := distance-n*SIZE
	if pos.y>-.48:
		_collect(roof,pos)
		if local<6.: _collect(stream.current(n-1),pos)
		elif local>SIZE-6.: _collect(stream.current(n+1),pos)
		for e in roof.plan.events: _award(roof,e,local)
	game.player.set_escape_pace(pace,assist)
	var was_alert := hunter.alert
	var caught := hunter.advance(dt,distance,pos.x,stream.base,reduced(),pace)
	if caught:
		if shield:
			shield = false
			streak = 0
			hunter.jam(Hunter.PULSE_TIME)
			hunter.grace = Hunter.SHIELD_TIME
			notify("护盾已消耗")
			game.sound.play_event("escape_threat")
		else:
			_finish("巡隼追上了你")
			return
	elif not was_alert and hunter.alert:
		game.sound.play_event("escape_threat")
	if game.player.is_on_wall() and game.player.get_speed()<1.7 and game.player.state not in ["vault","hang","climb"]:
		if not _hit:
			streak = 0
			_last_style = ""
		_hit = true
	else: _hit = false
	game.sound.set_escape_pressure(hunter.pressure)
	game.sound.update_motion(game.player.get_speed(),game.player.is_on_floor(),game.player.get_state_label(),dt)
	if back_view:
		if not Input.is_key_pressed(KEY_TAB): _rear(false)
		else: _update_rear()
	_refresh -= dt
	if not clean and _refresh<=0.0:
		_refresh = .05
		ui.refresh()

func options() -> Array:
	match game.phase:
		"escape_select": return ["start","shuffle","best","menu"] if records[int(hard)].code>0 else ["start","shuffle","menu"]
		"pause": return ["resume","retry","end","menu"]
		"escape_done": return ["retry","new","board","menu"]
	return []

func command(id: String) -> void:
	if not active or game.settings_open() or game.phase=="guide": return
	if id in ["classic","storm"] and game.phase=="escape_select":
		hard = id=="storm"
		focus = 0
		ui.refresh()
		return
	if not id in options(): return
	match id:
		"start","retry": start()
		"shuffle":
			_shuffle()
			focus = 0
			ui.refresh()
		"best":
			code = records[int(hard)].code
			focus = 0
			ui.refresh()
		"new":
			_shuffle()
			start()
		"resume": _resume()
		"end": _finish("主动收手")
		"board": select()
		"menu": game._show_menu()

func key(event: InputEvent) -> void:
	if not active or game.phase=="guide" or game.settings_open() or not event is InputEventKey or event.echo: return
	var k: int = event.keycode if event.keycode else event.physical_keycode
	if not event.pressed:
		if k==KEY_TAB and back_view: _rear(false)
		return
	if k==KEY_M:
		var muted := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0,muted)
		notify("已静音" if muted else "声音已开启",1.2)
	elif k==KEY_F11:
		if DisplayServer.get_name()!="headless":
			var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif game.phase=="play":
		if k==KEY_ESCAPE: pause_game()
		elif k==KEY_TAB: _rear(true)
		elif k==KEY_F2:
			clean = not clean
			ui.visible = not clean
			ui.refresh()
		elif event.is_action_pressed("gear",false):
			if not step: notify("无空踏",1.1)
			elif game.player.use_air_step():
				step = false
			else: notify("空踏暂不可用",1.)
		elif event.is_action_pressed("restart",false): recover(false)
		else: return
	elif k==KEY_ESCAPE:
		if game.phase=="pause": _resume()
		elif game.phase=="escape_done": select()
		else: game._show_menu()
	elif k in [KEY_ENTER,KEY_KP_ENTER]: command(options()[focus])
	elif game.phase=="escape_select" and k in [KEY_LEFT,KEY_RIGHT]: command("storm" if not hard else "classic")
	elif game.phase=="escape_done" and event.is_action_pressed("restart",false): start()
	elif k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB]:
		focus = posmod(focus+(-1 if k in [KEY_UP,KEY_LEFT] else 1),options().size())
		ui.refresh()
	else: return
	get_viewport().set_input_as_handled()
