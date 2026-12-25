extends Node
## Echo Relay: story and level lifecycle. City nodes are temporarily detached,
## not just hidden: an invisible city roof must never catch a chapter fall.
const Keys = preload("res://game/keybindings.gd")
const Story = preload("res://game/campaign/chronicle.gd")
const Profile = preload("res://game/campaign/archive.gd")
const Supplies = preload("res://game/campaign/supplies.gd")
const Markers = preload("res://game/campaign/markers.gd")

var game
var ui
var archive := Profile.new()
var active := false
var relay_active := false
var relay_time := 0.0
var relay_falls := 0
var relay_pb := false
var index := 0
var data: Dictionary = {}
var stage: Node3D
var beacons
var _gate_idx := 0
var _elapsed := 0.0
var _falls := 0
var _reset_until := 0.0
var _radio := ""
var _radio_until := 0.0
var _message := ""
var _message_until := 0.0
var _pb := false
var _stars := 0
var _clean := false
var _prior_clean := false
var _distance := 0.0
var _par := 0.0
var _gate_count := {}
var _cached_par := {}
var _stroke := 0
# A checkpoint snapshots *unused* gear and its pickup mask together. Respawning
# cannot duplicate a charge, and a failed jump never burns it permanently.
var stock := ""
var taken := 0
var _stock_at_gate := ""
var _taken_at_gate := 0
var _last_gear_notice := -20.0
var _catalog_cache := {}
var _pin := {}
const LENS_REACH := 12.0

func setup(host: Node) -> void:
	game = host
	name = "EchoRelay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	archive.load_profile(game._save_file)
	if ResourceLoader.exists("res://game/campaign/interface.gd"):
		ui = load("res://game/campaign/interface.gd").new()
		game.add_child(ui)
		ui.stage_requested.connect(start)
		ui.restart_requested.connect(start_fresh)
		ui.resume_requested.connect(resume)
		ui.back_requested.connect(back)
		ui.retry_requested.connect(retry)
		ui.next_requested.connect(advance)
		if ui.has_signal("relay_requested"): ui.connect("relay_requested", start_relay)
	if game.hud.has_signal("campaign_requested"):
		game.hud.connect("campaign_requested", open)

func _exit_tree() -> void:
	# A quit while a level is open otherwise orphans the detached city.
	if is_instance_valid(game) and is_instance_valid(game.city) and not game.city.get_parent():
		game.city.free()

func _profile() -> void:
	if archive.path != str(game._save_file).get_basename() + Profile.SUFFIX:
		archive.load_profile(game._save_file)

func open() -> void:
	if active or game.phase != "menu" or game._atlas_open or game.settings_open(): return
	if not is_instance_valid(ui):
		game.hud.call("notify", "章节界面载入失败，仍可进入开放城区")
		return
	_profile()
	active = true
	_prior_clean = game._clean_view
	_clean = false
	game.hud.hide()
	game.hud.set_process_input(false)
	for g in game._gate_nodes: g.hide()
	game.echo.hide()
	game.windmarks.hide()
	game.wayfinder.hide()
	selection(archive.selected)

func _catalog_info(i: int) -> Dictionary:
	var m: Dictionary = Story.BOOK[i]
	var e: Dictionary = archive.entries[i]
	var notes: Array[String] = []
	for j in range(3):
		notes.append(m.notes[j] if (int(e.mask) & (1 << j)) else "未找回")
	var ending: String = m.outro
	if i == Story.RELAY_LENGTH - 1 and archive.total_clues(Story.RELAY_LENGTH) == Story.RELAY_LENGTH * 3:
		ending = Story.EPILOGUE
	elif i == Story.MASTER_START - 1 and archive.total_clues(Story.MASTER_START) == Story.MASTER_START * 3:
		ending = Story.NIGHT_END
	elif i == Story.COAST_START - 1 and archive.total_clues(Story.COAST_START) - archive.total_clues(Story.MASTER_START) == 3 * (Story.COAST_START - Story.MASTER_START):
		ending = Story.DAWN_END
	elif i == Story.BOOK.size() - 1 and archive.total_clues() - archive.total_clues(Story.COAST_START) == 3 * (Story.BOOK.size() - Story.COAST_START):
		ending = Story.COAST_END
	return {
		"notes":notes,
		"relay_best":archive.relay_best, "relay_available":bool(archive.entries[Story.RELAY_LENGTH - 1].completed),
		"relay_active":relay_active, "relay_time":relay_time, "relay_pb":relay_pb, "relay_falls":relay_falls,
		"index":i, "title":m.title, "subtitle":m.subtitle, "intro":m.intro,
		"outro":ending,
		"objective":m.objective, "difficulty":i+1, "unlocked":e.unlocked, "unlock":e.unlocked,
		"completed":e.completed, "best":e.best, "saved_gate":e.saved_gate,
		"elapsed":e.seconds, "falls":e.falls, "gate":e.saved_gate,
		"total":_gate_count.get(i, m.count), "secrets":archive.count(i), "available":3,
		"hint":"", "radio":"", "message":"", "distance":0.0, "speed":0.0,
		"state":"", "first":false, "pb":false, "rank":"", "par":_cached_par.get(i, m.par),
		"saved":archive.saved, "stars":e.stars, "run_stars":0,
		"campaign_completed":bool(archive.entries[-1].completed)
	}

func selection(highlight: int) -> void:
	relay_active = false
	game.phase = "chapter_select"
	game._set_paused(true)
	game.wayfinder.hide()
	ui.show()
	var labels := []
	for i in range(Story.BOOK.size()): labels.append(_catalog_info(i))
	ui.show_select(labels, highlight)

func _release_stage() -> void:
	if is_instance_valid(stage):
		stage.hide()
		if stage.get_parent(): stage.get_parent().remove_child(stage)
		stage.queue_free()
	stage = null
	beacons = null
	_pin.clear()
	stock = ""
	taken = 0
	_catalog_cache.clear()
	data = {}

func leave() -> void:
	if not active: return
	if game.phase in ["play", "pause"]: _store_checkpoint()
	_release_stage()
	active = false
	relay_active = false
	if not game.city.get_parent(): game.add_child(game.city)
	if game.world.has_method("set_chapter_profile"): game.world.call("set_chapter_profile", -1)
	if game.sound.has_method("set_chapter"): game.sound.call("set_chapter", -1)
	ui.hide_all()
	game._clean_view = _prior_clean
	game.hud.show()
	game.hud.set_process_input(true)
	game.wayfinder.visible = not _prior_clean

func back() -> void:
	if not active or game.settings_open(): return
	if game.phase == "chapter_select":
		game._show_menu()
		return
	if game.phase in ["pause", "play"]: _store_checkpoint()
	selection(index)

func advance() -> void:
	if not active or game.phase != "chapter_done": return
	if index in [Story.MASTER_START - 1, Story.COAST_START - 1, Story.BOOK.size() - 1] or (relay_active and index == Story.RELAY_LENGTH - 1):
		selection(index)
		return
	_launch(index + 1, relay_active)

func start_relay() -> void:
	if not active or game.settings_open() or not archive.entries[Story.RELAY_LENGTH - 1].completed: return
	relay_active = true
	relay_time = 0.0
	relay_falls = 0
	relay_pb = false
	_launch(0, true)

func start_fresh(i: int) -> void:
	if relay_active:
		start_relay()
		return
	_launch(i, true)

func start(i: int) -> void:
	_launch(i, false)

func _launch(i: int, fresh: bool) -> void:
	if not active or game.settings_open() or i < 0 or i >= Story.BOOK.size(): return
	if not archive.entries[i].unlocked: return
	var script_path: String = "res://game/campaign/%s.gd" % Story.BOOK[i].id
	if not ResourceLoader.exists(script_path):
		push_error("Missing campaign map " + script_path)
		selection(i)
		return
	var source = load(script_path)
	if not source or not source.can_instantiate():
		push_error("Campaign map failed to load: " + script_path)
		selection(i)
		return
	game._set_paused(true)
	_release_stage()
	if game.city.get_parent(): game.remove_child(game.city)
	# Reuse the established exposure + sound banks. Gameplay, medals,
	# checkpoints and the chapter selector always use the actual index.
	var palette: int = Story.BOOK[i].get("palette", i)
	if game.world.has_method("set_chapter_profile"): game.world.call("set_chapter_profile", palette)
	if game.sound.has_method("set_chapter"): game.sound.call("set_chapter", palette)
	stage = Node3D.new()
	stage.name = "Relay_%02d" % (i+1)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	game.add_child(stage)
	data = source.build(stage)
	preload("res://game/v7_works/rivets.gd").new().chapter(stage,i)
	game.apply_scene_detail_profile()
	if not data.has("gates") or data.gates.is_empty() or not data.has("spawn"):
		push_error("Invalid chapter map: " + script_path)
		game._show_menu()
		return
	index = i
	if not relay_active: archive.selected = index
	var e := archive.entries[index]
	if not data.has("secrets"): data.secrets = []
	if not data.has("route") or data.route.is_empty(): data.route = [data.spawn] + Array(data.gates)
	_gate_count[index] = data.gates.size()
	_distance = 0.0
	var p: Vector3 = data.spawn
	for target in data.route:
		_distance += p.distance_to(target)
		p = target
	_par = float(data.get("par", Story.BOOK[index].par))
	_cached_par[index] = _par
	_gate_idx = int(e.saved_gate) if not fresh and int(e.saved_gate) < data.gates.size() else 0
	_elapsed = float(e.seconds) if _gate_idx > 0 else 0.0
	_falls = int(e.falls) if _gate_idx > 0 else 0
	_stars = 0
	_pb = false
	_stroke = -1
	_reset_until = 0.0
	_message = ""
	_message_until = 0.0
	_clean = false
	game.free_run = false
	game.elapsed = _elapsed
	game.current_gate = _gate_idx
	game._total_falls = _falls
	beacons = Markers.new()
	beacons.name = "RelayMarkers"
	stage.add_child(beacons)
	beacons.setup(data.secrets, int(e.mask))
	_prepare_supplies(e)
	_sync_goal()
	_store_checkpoint()
	game.player.call("respawn", game.checkpoint, game._checkpoint_look)
	_say("已恢复上次的检查点。继续沿着琥珀信标前进。" if _gate_idx else Story.BOOK[index].intro)
	resume()

func _facing() -> Vector3:
	if _gate_idx == 0: return data.get("look", Vector3.FORWARD)
	var origin: Vector3 = game.checkpoint
	var best_i := 0
	var near := INF
	for j in range(data.route.size()):
		var p: Vector3 = data.route[j]
		var d := p.distance_squared_to(origin)
		if d < near:
			near = d
			best_i = j
	if near < 4.0:
		for j in range(best_i+1, data.route.size()):
			var d: Vector3 = data.route[j] - origin
			if Vector2(d.x,d.z).length_squared() > 1.0: return d
	return data.gates[_gate_idx] - origin

func _sync_goal() -> void:
	game.checkpoint = data.spawn if _gate_idx == 0 else data.gates[_gate_idx-1]
	game._checkpoint_look = _facing()
	var p: Vector3 = data.gates[_gate_idx]
	var q: Vector3 = data.gates[mini(_gate_idx+1, data.gates.size()-1)]
	beacons.aim(p, game.checkpoint, q, _name_at(_gate_idx), _gate_idx)

func _name_at(i: int) -> String:
	if i >= data.gates.size(): return "接力完成"
	var labels: Array = data.get("gate_names", [])
	if labels.size()>i: return str(labels[i])
	return "终点信标" if i == data.gates.size()-1 else "信号站"

func _store_checkpoint() -> void:
	if data.is_empty() or relay_active: return
	var e := archive.entries[index]
	e.saved_gate = _gate_idx if _gate_idx < data.gates.size() else 0
	e.seconds = _elapsed if e.saved_gate > 0 else 0.0
	e.falls = _falls if e.saved_gate > 0 else 0
	e.supply = _stock_at_gate if e.saved_gate > 0 else ""
	e.taken = _taken_at_gate if e.saved_gate > 0 else 0
	archive.write()
	_catalog_cache.clear()

func _say(text: String) -> void:
	_radio = text
	_radio_until = _elapsed + 6.0

func notify(text: String, seconds: float = 2.25) -> void:
	_message = text
	_message_until = _elapsed + seconds

func _info() -> Dictionary:
	# Most metadata (including archive texts) is invariant between gates.
	if _catalog_cache.is_empty(): _catalog_cache = _catalog_info(index)
	var d := _catalog_cache.duplicate()
	d.relay_time = relay_time
	d.relay_falls = relay_falls
	d.stock = stock
	d.gear = data.gear
	d.taken = taken
	d.boost = game.player.gear_status()
	d.pin_active = not _pin.is_empty()
	if data.has("switch_path"): d.switch_path = data.switch_path
	if stock == "lens":
		d.clue_points = data.secrets
		d.clue_mask = int(archive.entries[index].mask)
		d.lens_reach = LENS_REACH
	d.elapsed = _elapsed
	d.falls = _falls
	d.gate = _gate_idx
	d.total = data.gates.size()
	d.route = data.route
	d.player_pos = game.player.global_position
	d.goal_pos = data.gates[mini(_gate_idx, data.gates.size()-1)]
	d.yaw = float(game.player.yaw)
	d.distance = d.player_pos.distance_to(d.goal_pos)
	d.speed = float(game.player.get_speed())
	d.sprint = game.player.sprint_enabled()
	d.state = str(game.player.get_state_label())
	# A spawn starts 10 cm above the deck for physics safety. Do not
	# advertise a failed jump during that fraction of a second.
	if _elapsed < .17 and d.speed < .08 and game.player.state in ["idle","fall"]:
		d.state = "准备"
	d.first = bool(game.player.is_first_person())
	d.run_stars = _stars
	d.rank = ["", "接力完成", "快速接力", "完美接力"][_stars]
	d.pb = _pb
	d.radio = _radio if _elapsed < _radio_until else ""
	d.message = _message if _elapsed < _message_until else ""
	d.available = data.secrets.size()
	d.objective = _name_at(_gate_idx)
	# Only a concrete hazard is shown at the edge during gameplay.
	d.hint = "红板即将脱落" if data.has("rig") and data.rig.warning > 0.0 else ""
	d.briefing = ""
	if game.phase != "play":
		var hints: Array = data.get("hints", [])
		if _gate_idx < hints.size():
			d.briefing = _map_hint(str(hints[_gate_idx]))
	return d

func resume() -> void:
	if not active or not is_instance_valid(stage) or game.settings_open(): return
	game.phase = "play"
	refresh_key_help()
	var camera: Camera3D = game.player.get("camera")
	camera.make_current()
	game.player.avatar_pivot.visible = not bool(game.player.is_first_person())
	game._set_paused(false)
	ui.show_stage(_info())
	_visibility()

func pause_game() -> void:
	if not active or game.phase != "play": return
	game.phase = "pause"
	game._set_paused(true)
	_store_checkpoint()
	ui.show_pause(_info())
	game.wayfinder.hide()

func _visibility() -> void:
	game.wayfinder.visible = not _clean
	ui.visible = not _clean
	beacons.set_captions(not _clean)

func retry() -> void:
	if game.phase == "chapter_done":
		start_fresh(index)
	elif game.phase in ["play", "pause"]:
		recover(false)
		if game.phase == "pause": resume()

func recover(fell: bool) -> void:
	if not active or not is_instance_valid(stage): return
	_resync_count()
	_reset_until = _elapsed + 0.42
	# A field anchor is deliberately not a permanent save. An ordinary R
	# always takes the player back to the last authored, verified checkpoint.
	var pinned := fell and not _pin.is_empty()
	stock = "" if pinned else _stock_at_gate
	taken = int(_pin.taken) if pinned else _taken_at_gate
	_retire_lenses()
	beacons.sync_stock(taken)
	if data.has("rig"): data.rig.reset_breaks()
	if pinned:
		game.player.call("respawn", _pin.feet, _pin.facing)
	else:
		game.player.call("respawn", game.checkpoint, game._checkpoint_look)
	_clear_pin()
	game.sound.call("play_event", "respawn")
	if relay_active:
		relay_falls += 1
		relay_time += 5.0
		notify("全程接力 · 重试加时 5 秒")
	elif pinned:
		notify("回溯钉生效  ·  临时落脚点已用完")
	else:
		notify("坠落 · 已回到最近的信标" if fell else "已回到最近的信标")
	_store_checkpoint()

func _resync_count() -> void:
	_falls += 1
	game._total_falls = _falls

func _reach() -> void:
	_clear_pin()
	_gate_idx += 1
	_stock_at_gate = stock
	_taken_at_gate = taken
	game.current_gate = _gate_idx
	game.sound.call("play_event","checkpoint")
	if _gate_idx >= data.gates.size():
		_finish()
		return
	_sync_goal()
	_store_checkpoint()
	var status := "已保存" if archive.saved else "未能写入存档"
	notify("信标 %02d / %02d  ·  %s" % [_gate_idx, data.gates.size(), "全程接力" if relay_active else status])
	var packet := clampi(int(3.0 * float(_gate_idx-1) / float(maxi(data.gates.size()-1,1))), 0, 2)
	if packet != _stroke:
		_stroke = packet
		_say(Story.BOOK[index].radio[packet])

func _finish() -> void:
	_catalog_cache.clear()
	game.phase = "chapter_done"
	game._set_paused(true)
	game.wayfinder.hide()
	beacons.hide()
	var e := archive.entries[index]
	if relay_active:
		# The continuous challenge never erases a suspended chapter attempt
		# and has its own aggregate record, independent of stage medals.
		_stars = 1 + int(_falls == 0) + int(_elapsed <= _par)
		if index == Story.RELAY_LENGTH - 1:
			relay_pb = archive.relay_best <= 0.0 or relay_time < archive.relay_best
			if relay_pb: archive.relay_best = relay_time
			archive.write()
		ui.show_finish(_info())
		return
	_pb = e.best <= 0.0 or _elapsed < e.best
	if _pb: e.best = _elapsed
	_stars = 1 + int(_falls == 0) + int(_elapsed <= _par)
	e.stars = maxi(int(e.stars), _stars)
	e.completed = true
	e.seconds = 0.0
	e.falls = 0
	e.saved_gate = 0
	e.supply = ""
	e.taken = 0
	if index+1 < Story.BOOK.size() and index+1 not in [Story.MASTER_START, Story.COAST_START]:
		archive.entries[index+1].unlocked = true
		archive.selected = index+1
	archive.write()
	ui.show_finish(_info())

func _pickup(point: Vector3, heard_index: int = -1) -> void:
	var e := archive.entries[index]
	for i in range(data.secrets.size()):
		var bit := 1 << i
		if int(e.mask)&bit: continue
		var v: Vector3 = data.secrets[i] - point
		if heard_index == -1:
			if absf(v.y) > 1.70 or Vector2(v.x,v.z).length_squared() > 1.9: continue
		elif heard_index != i:
			continue
		e.mask = int(e.mask)|bit
		beacons.clues[i].hide()
		_retire_lenses()
		_catalog_cache.clear()
		game.sound.call("play_event","collect")
		if relay_active: archive.write()
		else: _store_checkpoint()
		_say(Story.BOOK[index].notes[i])
		notify("找回回声 %02d / %02d" % [archive.total_clues(), Story.BOOK.size()*3])
		return

func tick(dt: float) -> void:
	if game.phase != "play" or data.is_empty(): return
	_elapsed += dt
	if relay_active: relay_time += dt
	game.elapsed = _elapsed
	var pos: Vector3 = game.player.global_position
	var floor_y: float = float(data.get("death_y",-8.0))
	if index == 4: floor_y = maxf(floor_y, game.checkpoint.y - 6.0)
	if index >= Story.MASTER_START:
		# Never drop to a previous switchback two storeys down. Actual drops
		# are under five metres. A per-section floor keeps retries short.
		var next_y: float = data.gates[_gate_idx].y
		floor_y = maxf(floor_y, minf(game.checkpoint.y, next_y) - 5.7)
		if data.has("rig"):
			data.rig.step_runner(game.player, dt)
	if pos.y < floor_y and _elapsed >= _reset_until:
		recover(true)
		return
	_pickup(pos)
	_pickup_gear(pos)
	var goal: Vector3 = data.gates[_gate_idx]
	var disp := pos - goal
	if absf(disp.y) <= 2.22 and Vector2(disp.x,disp.z).length_squared() < 4.0:
		_reach()
		if game.phase == "chapter_done": return
		goal = data.gates[_gate_idx]
	var d := _info()
	game.sound.call("update_motion", d.speed, game.player.is_on_floor(), d.state, dt)
	if not _clean:
		ui.update_stage(d)
		game.wayfinder.call("update_target", true, goal + Vector3.UP * 1.9)

func key(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var k: int = event.keycode if event.keycode else event.physical_keycode
	if game.phase == "play" and k == KEY_ESCAPE:
		pause_game()
	elif game.phase == "play" and event.is_action_pressed("gear", false):
		use_supply()
	elif game.phase == "play" and event.is_action_pressed("restart", false):
		recover(false)
	elif game.phase == "play" and k == KEY_F2:
		_clean = not _clean
		_visibility()
	elif k == KEY_M:
		var muted := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0,muted)
		notify("已静音" if muted else "已开启声音")
	elif k == KEY_F11:
		if DisplayServer.get_name() != "headless":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		return
	get_viewport().set_input_as_handled()

func _map_hint(text: String) -> String:
	# Replace all original key names only once, even if the player has swapped
	# two of them. Existing chapters also used Chinese labels for Space.
	var tokens := {"空格":"jump", "Space":"jump", "Shift":"sprint", "Ctrl":"crouch",
		"W":"forward", "E":"grab", "C":"crouch", "R":"restart", "Q":"precision", "F":"dive", "G":"gear"}
	var s := text.replace("按住 W、Shift", "向前疾跑").replace("按住 Shift", "疾跑")
	if is_instance_valid(game.settings) and not game.settings.options.get("toggle_sprint",true):
		s = s.replace("点按疾跑键","按住疾跑键")
	s = s.replace("疾跑键"," Shift ")
	for key in tokens:
		var name: String = tokens[key]
		s = s.replace(key, "{"+name+("2" if key == "C" else "")+"}")
	for action in tokens.values():
		s = s.replace("{"+action+"}",Keys.caption(action))
	return s.replace("{crouch2}",Keys.caption("crouch",1))

func _prepare_supplies(e: Dictionary) -> void:
	var items: Array = []
	if not relay_active:
		if data.has("gear"):
			for item in data.gear:
				if item.kind in Supplies.ALL and item.point is Vector3: items.append(item)
		else:
			# Legacy chapters have wide central landing pads. Pick two section
			# starts so no player has to detour to learn the supply system.
			var anchors := [0, floori(data.gates.size() * 0.5)]
			for j in anchors.size():
				var gate: int = anchors[j]
				var origin: Vector3 = data.spawn if gate == 0 else data.gates[gate-1]
				var nearest := 0
				for n in data.route.size():
					if origin.distance_squared_to(data.route[n]) < origin.distance_squared_to(data.route[nearest]):
						nearest = n
				var forward: Vector3 = data.route[mini(nearest+1, data.route.size()-1)] - origin
				forward.y = 0.0
				# Keep the box visible beside the third-person silhouette while
				# still within reach of a player holding straight ahead.
				forward = forward.normalized()
				var pickup := origin + forward*3.2 + forward.cross(Vector3.UP)*.85
				items.append({"point":pickup,"kind":"speed" if j==0 else "jump"})
	data.gear = items
	stock = e.supply if _gate_idx > 0 else ""
	taken = int(e.taken) & ((1 << items.size())-1) if _gate_idx > 0 else 0
	_stock_at_gate = stock
	_taken_at_gate = taken
	_last_gear_notice = -20.0
	beacons.setup_supplies(items, taken, false)
	_retire_lenses()

func _retire_lenses() -> void:
	# All three side stations have been heard. A spent sensor should never
	# occupy the one slot on a replay, and removing it must not shift bits in
	# the saved pickup mask. Real footsteps and lens collections share this.
	if index < Story.MASTER_START or archive.count(index) < data.secrets.size(): return
	for i in data.gear.size():
		if data.gear[i].kind != "lens": continue
		taken |= 1 << i
		_taken_at_gate |= 1 << i
	if stock == "lens": stock = ""
	if _stock_at_gate == "lens": _stock_at_gate = ""
	beacons.sync_stock(taken)

func _gear_name(kind: String) -> String:
	return Supplies.name_of(kind)

func _pickup_gear(point: Vector3) -> void:
	for i in data.gear.size():
		if taken & (1 << i): continue
		var item:Dictionary = data.gear[i]
		var offset:Vector3 = item.point - point
		if absf(offset.y)>1.7 or offset.x*offset.x + offset.z*offset.z > 2.4025: continue
		if not stock.is_empty():
			if _elapsed-_last_gear_notice > 5.0:
				notify("背包已满  ·  先按 %s 使用%s" % [Keys.caption("gear"),_gear_name(stock)])
				_last_gear_notice = _elapsed
			return
		taken |= 1 << i
		stock = item.kind
		beacons.supplies[i].hide()
		game.sound.call("play_event", "gear_pickup")
		notify("拾取%s  ·  按 %s 使用" % [_gear_name(stock),Keys.caption("gear")])
		return

func use_supply() -> void:
	if game.phase != "play" or not active: return
	if relay_active:
		notify("经典五章接力不提供补给")
	elif stock.is_empty():
		notify("背包空着  ·  靠近发光的补给盒")
	elif stock in ["pin", "step", "lens"]:
		if _use_master_supply():
			game.sound.call("play_event", "gear_used")
			stock = ""
	elif game.player.use_gear(stock):
		notify("疾速芯  ·  移速提升 8 秒" if stock=="speed" else "跃升芯  ·  跳跃增强 8 秒")
		game.sound.call("play_event", "gear_used")
		stock = ""
	else:
		notify("增益生效中  ·  道具已保留")

func _clear_pin() -> void:
	if _pin.is_empty(): return
	_pin.clear()
	if is_instance_valid(beacons): beacons.set_anchor(false)

func _stable_ground() -> bool:
	# No placement on the edge of a beam, a falling tile, a vault or under
	# a low lintel. Probe around the feet, not just under the capsule centre.
	var runner: CharacterBody3D = game.player
	if not runner.is_on_floor() or runner.get("state") not in ["idle", "run", "walk", "sprint"]:
		return false
	if data.has("rig"):
		# A totally open hatch can close later while the pin owner is away.
		# Never respawn inside its sweep, even when the sky probe is clear.
		for hatch in data.rig.shutters:
			var local:Vector3 = runner.global_position - hatch.at
			if absf(local.y)<3. and absf(local.dot(hatch.dir))<1.37 and absf(local.dot(hatch.dir.cross(Vector3.UP)))<hatch.w*.5+.48: return false
	var space := runner.get_world_3d().direct_space_state
	for off: Vector3 in [Vector3.ZERO, Vector3.RIGHT*.37, Vector3.LEFT*.37, Vector3.FORWARD*.37, Vector3.BACK*.37]:
		var p := runner.global_position + off
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.15, p-Vector3.UP*.19, 1))
		if hit.is_empty() or hit.normal.y < .98 or hit.collider.is_in_group("breakaway"): return false
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.12, p+Vector3.UP*1.95, 1)).is_empty(): return false
	return true

func _use_master_supply() -> bool:
	var pos: Vector3 = game.player.global_position
	match stock:
		"pin":
			if not _pin.is_empty():
				notify("本段已有回溯钉  ·  新道具已保留")
				return false
			if not _stable_ground():
				notify("请在平地中央放置  ·  回溯钉已保留")
				return false
			_pin = {"feet":pos+Vector3.UP*.05,"facing":Basis(Vector3.UP,game.player.yaw)*Vector3.FORWARD,"taken":taken}
			beacons.set_anchor(true, pos)
			notify("已放置回溯钉  ·  本段坠落时生效一次")
			return true
		"step":
			if game.player.use_air_step():
				notify("空踏  ·  接住下一段")
				return true
			if game.player.gear_status().remaining > 0.:
				notify("增益生效中  ·  空踏芯已保留")
			else:
				notify("接近最高点或下落时使用  ·  空踏芯已保留")
			return false
		"lens":
			# A single archive per charge, same altitude band. Never reach
			# through several floors of a stacked route.
			var nearest := -1
			var dist := LENS_REACH + .0001
			var remaining := false
			for i in data.secrets.size():
				if int(archive.entries[index].mask) & (1 << i): continue
				remaining = true
				var delta: Vector3 = data.secrets[i] - pos
				if absf(delta.y) <= 4.0 and delta.length() < dist:
					dist = delta.length()
					nearest = i
			if nearest < 0:
				if not remaining:
					notify("本章回声已集齐  ·  背包已腾空")
					return true
				notify("同层 12 米内暂无回声  ·  拾音镜已保留")
				return false
			_pickup(pos, nearest)
			notify("拾音镜  ·  已接收 %.1f 米外的回声" % dist)
			return true
	return false

func refresh_key_help() -> void:
	if is_instance_valid(game.settings):
		var reduced := bool(game.settings.options.get("reduced_motion",false))
		if is_instance_valid(beacons): beacons._small_motion = reduced
		if is_instance_valid(ui): ui._soft_motion = reduced
