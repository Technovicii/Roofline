extends Node
## Independent district state, persistent consequences, area scouting and
## short interaction beats. Physical reach is based on the live player body.
const Viewfinder = preload("res://game/openstory/viewfinder.gd")
const Home = preload("res://game/openstory/homecoming.gd")
const Trials = preload("res://game/openstory/harbor_trials.gd")
const Case = preload("res://game/openstory/courier_case.gd")
const DeskPrint = preload("res://game/openstory/handoff.gd")
const PaperRace = preload("res://game/openstory/paper_race.gd")
const Delivery = preload("res://game/openstory/delivery.gd")
const Relay = preload("res://game/openstory/relay_console.gd")
const Bearings = preload("res://game/openstory/bearings.gd")
const Letters = preload("res://game/openstory/letters.gd")
const Warm = preload("res://game/openstory/asset_warm.gd")
const Stage = preload("res://game/openstory/stage.gd")
const Cases = preload("res://game/openstory/cases.gd")
const Display = preload("res://game/openstory/display.gd")
const Keys = preload("res://game/keybindings.gd")
const A := 1
const B := 2
const DONE := 4
const OPEN := 8
const StreetFolk = preload("res://game/openstory/street_folk.gd")
const Potter = preload("res://game/openstory/market_potter.gd")
const NPCS := ["coordinator","contact","optional_npc","optional_npc2","local1","local2","visitor_0","visitor_1","visitor_2",StreetFolk.COOK]
const TASK_POINTS := [["task_a","task_b"],["optional_a","optional_b"],["optional2_a","optional2_b"]]
const FADES := [1,5,10]
const SURFACES := [0,5,6]
const JOBS := {"coordinator":0,"contact":0,"optional_npc":1,"optional_npc2":2,"local1":1,"local2":2}
const VISTAS := [
	["听风台","顺着脚下的水巷，就能找到旧钟亭。收完摊，陈叔还会留一盏灯，好让晚归的人认出回家的路。"],
	["旧港风向","近处的白塔报时，远处的红白灯塔引船。老船长看吊臂下的旗，知道哪一阵风足够把声音送去对岸。"],
	["北环天台","月光把北环天桥的影子落在站台上。灯灭了一晚，早晨第一批旅客是沿着窗边透出来的光找到站厅的。"]
]
const LANDMARKS := [
	{"task_b":"金钟塔","task_a":"茶楼账房","optional_b":"温室","optional2_b":"面馆"},
	{"task_a":"客运西楼","task_b":"红白灯塔","optional_a":"海事仓","optional2_b":"冷库","harbor_winch":"02 吊机"},
	{"task_a":"红炉厂","task_b":"青钟厅","optional2_b":"北天桥","optional_b":"医务室"}
]

const VERBS := {"read":"查看","repair":"修复","collect":"拿取","deliver":"交接","relay":"操作","rescue":"援助"}

const PublicWalks:=preload("res://game/openstory/public_walks.gd")
var _public_walks:Array[Rect2]=[]
var workshop := preload("res://game/openstory/workshop/field.gd").new()
var field_jobs := preload("res://game/openstory/workshop/job_objectives.gd").new()
var home := Home.new()
var trials := Trials.new()
var delivery := Delivery.new()
var pace := PaperRace.new()
var console: Control
var _tuning := [{},{},{}]
var nav := Bearings.new()
var letters := Letters.new()
var found_mail := [0,0,0]
var told_mail := [0,0,0]
var thanked_mail := [0,0,0]
var market_cable := 0
var observations := [0,0,0]
const STOPS := ["market_cable_0","market_cable_1"]
var game: Node
var p: CharacterBody3D
var ui: Display
var stage: Stage
var active := false
var flow := ""
var current := 0
var marks := [[0,0,0],[0,0,0],[0,0,0]]
var best := [[0,0,0],[0,0,0],[0,0,0]]
var clocks := [[0.,0.,0.],[0.,0.,0.],[0.,0.,0.]]
var selected := [0,0,0]
var vistas := [false,false,false]
var districts: Array
var path := ""
var _scouting := false
var _near := ""
var _grab_offer := ""
var _jump_edge := false
var _stable := Vector3.ZERO
var _stable_heading := Vector3.FORWARD
var _stable_time := 0.
var _fast_foot_time := 0.
var _guard := 0.
var _probe := 0.
var _local_spawns: Dictionary = {}
var _local_headings: Dictionary = {}
var _clean := false
var _ending_seen := false
var _face := ""
var _shelf_return := false
var _payload: Node3D
var _payload_kind := -1
var _replay_job := -1
var _replay_step := -1
var _replay_time := 0.
var _recover_save := false
var _talk_cam: Camera3D
var _talk_tween: Tween
var _portrait_actor_hidden := false
var _travel_serial := 0
var _focus_lost_during_load := false
var _travel_source: Stage
var _suspended_3d := false
var _warm = Warm.new()
var _shelf_warm_town := -1
var _shelf_warm_delay := 0.

func setup(host: Node) -> void:
	game = host
	p = game.get("player")
	name = "ThreeReplies"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_talk_cam = Camera3D.new()
	_talk_cam.name = "ShoulderPortrait"
	_talk_cam.near = .08
	_talk_cam.far = 1450.
	add_child(_talk_cam)
	ui = Display.new()
	add_child(ui)
	ui.setup(self)
	var script := load("res://game/openstory/cases.gd") as Script
	if script: districts = script.districts()

func _process(dt: float) -> void:
	if not _warm.pending.is_empty(): _warm.pump()
	if _shelf_warm_town>=0 and flow=="shelf":
		_shelf_warm_delay-=dt
		if _shelf_warm_delay<=0. and _warm.pending.is_empty():
			_warm.begin(_shelf_warm_town)
			_shelf_warm_town = -1

func open() -> void:
	if active or game.get("phase")!="menu" or districts.size()!=3: return
	active = true
	field_jobs.reset_session()
	flow = "shelf"
	_clean = false
	_cancel_replay()
	pace.clear_profile()
	nav.clear_surveys()
	_load_save()
	show_shelf()

func before_exit() -> void:
	if not active or not is_instance_valid(stage): return
	if flow=="loading":
		# Until the source is detached, Esc/native close can still arrive
		# during the two drawing frames of the curtain. Save only that source.
		if stage!=_travel_source or stage.location!=current: return
		_remember_foothold()
	_end_leg()
	_persist()

func leave() -> void:
	if not active: return
	_release_portrait()
	before_exit()
	_travel_serial+=1
	_shelf_warm_town = -1
	_warm.abandon()
	_restore_view()
	active = false
	if _talk_tween and _talk_tween.is_running(): _talk_tween.kill()
	_cancel_replay()
	clear_payload()
	flow = ""
	ui.close()
	var city: Node3D = game.get("city")
	if is_instance_valid(stage):
		_drop_stage()
	if city.get_parent()==null and game.is_inside_tree(): game.add_child(city)
	game.get("world").set_chapter_profile(-1)
	if game.get("sound").has_method("set_story_district"): game.get("sound").set_story_district(-1)
	game.get("sound").set_story_surface(-1)
	var hud: CanvasLayer = game.get("hud")
	hud.show()
	hud.set_process_input(true)
	game.get("echo").show()
	game.get("windmarks").show()
	game.get("wayfinder").visible = not game.get("_clean_view")

func reduce_motion() -> bool:
	var settings: CanvasLayer = game.get("settings")
	return is_instance_valid(settings) and bool(settings.get("options").get("reduced_motion",false))

func data() -> Dictionary:
	return districts[current] if districts.size()==3 else {}

func has_saved_foothold(index: int) -> bool:
	return _local_spawns.has(index)

func show_shelf() -> void:
	_shelf_return = is_instance_valid(stage)
	_modal("shelf")
	ui.shelf(districts,marks,_shelf_return)
	# Start at most one district while someone actually reads the shelf.
	# Rapid Enter before the dwell travels normally; economy avoids any
	# speculative memory with the legacy city still in the scene.
	if not _shelf_return and Warm.applies() and not bool(game.get("_graphics_economy")) and OS.get_environment("ROOFLINE_SHELF_WARM")!="0":
		_shelf_warm_town = current
		_shelf_warm_delay = .38

func travel(index: int) -> void:
	if not active or index<0 or index>=districts.size() or flow=="loading": return
	if is_instance_valid(stage) and stage.location==index:
		resume()
		return
	_travel_serial+=1
	_shelf_warm_town = -1
	var ticket:=_travel_serial
	_focus_lost_during_load = false
	var stagger:=Warm.applies()
	_travel_source=stage
	_modal("loading")
	ui.loading(str(districts[index].name))
	if stagger and not get_viewport().disable_3d:
		get_viewport().disable_3d=true
		_suspended_3d=true
	await get_tree().process_frame
	await get_tree().process_frame
	if not _still_traveling(ticket): return
	game.get("hud").hide()
	var city: Node3D = game.get("city")
	if not is_instance_valid(stage):
		for node in game.get("_gate_nodes"): node.hide()
		game.get("echo").hide()
		game.get("windmarks").hide()
		game.get("wayfinder").hide()
		if city.get_parent()==game: game.remove_child(city)
	else:
		_remember_foothold()
		_end_leg()
		_persist()
		_cancel_replay()
		_drop_stage()
	current = index
	if stagger:
		_warm.begin(index)
		while not _warm.ready():
			await get_tree().process_frame
			if not _still_traveling(ticket): return
		if not _still_traveling(ticket): return
	stage = Stage.new()
	add_child(stage)
	if not stage.build_geography(current):
		push_error("V6.4 district not available: "+str(current))
		game.call("_show_menu")
		return
	if stagger:
		await get_tree().process_frame
		if not _still_traveling(ticket): return
	_public_walks=PublicWalks.review(stage)
	stage.build_people(data())
	if stagger:
		await get_tree().process_frame
		if not _still_traveling(ticket): return
	stage.finish_build()
	stage.apply_results(marks[current])
	nav.bind(self)
	workshop.install(self)
	trials.build(self)
	StreetFolk.build(self)
	home.bind(self)
	letters.build(stage,int(found_mail[current]),int(thanked_mail[current]))
	game.get("world").set_chapter_profile(FADES[current])
	if game.get("sound").has_method("set_story_district"): game.get("sound").set_story_district(current)
	if is_instance_valid(stage.get("vista")):
		stage.get("vista").mount(stage,game.get("world"),current)
	p.call("configure_glide",true)
	if p.glide.has_method("clear_landing_ring_area"): p.glide.call("clear_landing_ring_area",stage.anchors.values())
	var start: Vector3 = stage.ground(stage.anchors.spawn)
	var initial_heading: Vector3 = stage.spawn_heading
	if initial_heading.is_zero_approx(): initial_heading = stage.anchors.coordinator-start
	if _local_spawns.has(current):
		# A fresh stage is built behind a paused loading veil. Give the
		# physics server one actual sync before trusting its new shapes.
		# The player stays disabled and the journey is still cancelable.
		var player_mode := p.process_mode
		p.process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().paused = false
		await get_tree().physics_frame
		await get_tree().physics_frame
		p.process_mode = player_mode
		if not _still_traveling(ticket): return
		var saved: Vector3 = _local_spawns[current]
		if _safe_footprint(saved):
			start = saved
			initial_heading = _local_headings.get(current,initial_heading)
		else:
			_local_spawns.erase(current)
			_local_headings.erase(current)
		get_tree().paused = true
	_stable = start
	_stable_heading = Vector3(initial_heading.x,0.,initial_heading.z).normalized()
	if _stable_heading.is_zero_approx(): _stable_heading = Vector3.FORWARD
	_stable_time = 0.
	_fast_foot_time = 0.
	_guard = .5
	_probe = .04
	_near = ""
	p.call("respawn",start,initial_heading)
	clear_payload()
	_sync_payload()
	var camera: Camera3D = p.get("camera")
	camera.make_current()
	_restore_view()
	if _focus_lost_during_load:
		# Never capture the mouse or tick movement between the loading
		# curtain and the user's explicit decision to resume.
		_modal("pause")
		ui.pause_panel()
	else:
		resume()
		ui.enter_fade()
	_persist()
	_warm.abandon()

func focus_lost_on_journey() -> bool:
	if not active or flow!="loading": return false
	_focus_lost_during_load = true
	return true

func _remember_foothold() -> void:
	if not is_instance_valid(stage) or not _stable.is_finite(): return
	var town: int = stage.location
	var at := _stable
	if not _safe_footprint(at): return
	_local_spawns[town] = at
	var gap := p.global_position-at
	_local_headings[town] = _runner_heading() if p.is_on_floor() and absf(gap.y)<.85 and Vector2(gap.x,gap.z).length_squared()<12.25 else _stable_heading

func _runner_heading() -> Vector3:
	var yaw := float(p.get("yaw"))
	return Vector3(-sin(yaw),0.,-cos(yaw))

func _still_traveling(ticket: int) -> bool:
	return active and flow=="loading" and _travel_serial==ticket

func _restore_view() -> void:
	if not _suspended_3d: return
	_suspended_3d=false
	get_viewport().disable_3d=false

func _drop_stage() -> void:
	field_jobs.detach()
	_public_walks.clear()
	workshop.unmount()
	_travel_source=null
	_release_portrait()
	trials.stop()
	letters.cards.clear()
	p.call("configure_glide",false)
	if is_instance_valid(stage.get("vista")): stage.get("vista").unmount()
	stage.mute_residents()
	remove_child(stage)
	stage.queue_free()
	stage = null

func _end_offer() -> void:
	# An interaction or a menu already used this press. A held key must
	# not start a second action on returning to an adjacent ledge.
	if _grab_offer!="" and Input.is_action_pressed("grab"): p.set("_release_grip",true)
	_grab_offer = ""

func _modal(to: String) -> void:
	_end_offer()
	_jump_edge = false
	if to!="dialog" and is_instance_valid(stage): stage.portrait_light.clear()
	_remember_journal()
	pace.conceal()
	flow = to
	game.set("phase","story_overlay")
	game.call("_set_paused",true)
	var hud: CanvasLayer = game.get("hud")
	hud.hide()
	hud.set_process_input(false)

func resume() -> void:
	_remember_journal()
	_release_portrait()
	if not is_instance_valid(stage):
		if flow=="shelf": return
		show_shelf()
		return
	stage.mute_residents()
	if _talk_tween and _talk_tween.is_running(): _talk_tween.kill()
	if _talk_cam.current:
		var player_camera: Camera3D = p.get("camera")
		player_camera.make_current()
	flow = "play"
	game.set("phase","play")
	game.call("_set_paused",false)
	ui.play()
	_probe = 0.
	_guard = maxf(_guard,.16)
	_face = ""

func _remember_journal() -> void:
	if flow=="journal" and is_instance_valid(ui.paper_atlas):
		nav.remember_atlas(ui.paper_atlas)

func open_journal(focus_task := false) -> void:
	if not is_instance_valid(stage): return
	_modal("journal")
	ui.journal(stage,data(),marks[current],selected[current],_map_pins(),focus_task)

func chart_pin(id: String, at: Vector3) -> void:
	if workshop.routes.is_current(self,workshop,id):
		workshop.routes.focus(self,workshop)
	elif id in workshop.ID and workshop.mounts.has(workshop.ID.find(id)):
		nav.override=id
		nav.via=""
		nav.custom=workshop.standing(workshop.ID.find(id))
		nav.show_nav=true
	else:nav.focus(id,at)
	open_journal()

func chart_via() -> void:
	nav.pin_access()
	resume()

func chart_toggle() -> void:
	nav.show_nav = not nav.show_nav
	_persist()
	open_journal()

func chart_back() -> void:
	nav.clear_mark()
	open_journal()

func chart_nearby() -> void:
	nav.resume_nearest()
	open_journal()

func chart_swap() -> void:
	nav.choose_other()
	nav.show_nav = true
	open_journal()

func chart_mail(i: int) -> void:
	nav.panel = 1
	nav.cur_page = clampi(i,0,2)
	nav.reset()
	open_journal()

func chart_jobs() -> void:
	nav.reset()
	nav.panel = 0
	open_journal()

func track(index: int) -> void:
	nav.reset()
	nav.panel = 0
	nav.show_nav = true
	selected[current] = clampi(index,0,2)
	_sync_payload()
	_persist()
	open_journal(true)

func pause_game() -> void:
	if flow!="play": return
	_modal("pause")
	ui.pause_panel()

func open_settings() -> void:
	if not is_instance_valid(stage): return
	if flow=="play": pause_game()
	if flow!="pause": return
	game.set("phase","pause")
	game.call("_open_settings")

func _key_event(e: InputEvent) -> int:
	if e is InputEventKey and e.pressed and not e.echo:
		return e.keycode if e.keycode!=0 else e.physical_keycode
	return 0

func sound_caption() -> String:
	var muted := AudioServer.is_bus_mute(AudioServer.get_bus_index("Master"))
	return "全局静音" if muted else "声音开启"

func _input(event: InputEvent) -> void:
	if active and event.is_action_pressed("mute",false) and not game.call("settings_open"):
		var master := AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(master,not AudioServer.is_bus_mute(master))
		ui.refresh_sound()
		get_viewport().set_input_as_handled()
		return
	# Tab always closes the journal. Use a distinct shortcut for keyboard
	# navigation rather than changing Tab's established exploration contract.
	if active and flow=="journal" and event is InputEventKey and event.ctrl_pressed and _key_event(event) in [KEY_ENTER,KEY_KP_ENTER] and is_instance_valid(ui.paper_atlas):
		ui.paper_atlas.toggle_keyboard()
		get_viewport().set_input_as_handled()
		return
	# GUI Tab otherwise cycles focus before main._unhandled_input receives it.
	if active and flow in ["pause","journal"] and _key_event(event)==KEY_TAB and not game.call("settings_open"):
		if flow=="pause": open_journal()
		else: resume()
		get_viewport().set_input_as_handled()

func key(event: InputEvent) -> void:
	if flow=="play" and event.is_action_pressed("jump",false): _jump_edge = true
	var code := _key_event(event)
	if code==0 and not event.is_action_pressed("grab",false): return
	if event.is_action_pressed("grab",false): code = KEY_E
	elif code==KEY_E: code = KEY_NONE
	if event.is_action_pressed("restart",false): code = KEY_R
	elif code==KEY_R: code = KEY_NONE
	var consumed := true
	if code==KEY_ESCAPE:
		match flow:
			"play": pause_game()
			"loading": game.call("_show_menu")
			"pause","journal","dialog","ending": resume()
			"shelf":
				if _shelf_return: resume()
				else: game.call("_show_menu")
			_: consumed = false
	elif code==KEY_TAB:
		if flow=="play" or flow=="pause": open_journal()
		elif flow=="journal": resume()
		else: consumed = false
	elif code==KEY_F4 and flow in ["play","pause"]:
		open_settings()
	elif flow=="play":
		match code:
			KEY_ENTER, KEY_KP_ENTER:
				_end_offer()
				interact()
			KEY_E:
				# Only a reachable offer waits for the rest of this input batch.
				# The motor still reads the actual grab at its usual time.
				_grab_offer = _nearest(p.global_position)
				consumed = not _grab_offer.is_empty()
			KEY_R: recover(false)
			KEY_H, KEY_F2:
				var bound := false
				if code==KEY_H:
					for act in Keys.ACTIONS:
						if event.is_action_pressed(act,false): bound = true
				if not bound:
					_clean = not _clean
					_probe = 0.
					if _clean:
						pace.conceal()
						stage.mark_near(p.global_position,true)
						ui.prompt("")
						ui.instruments("","",false)
				else: consumed = false
			KEY_F1: _controls()
			KEY_F11:
				if DisplayServer.get_name()!="headless":
					var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			_: consumed = false
	else: consumed = false
	if consumed: get_viewport().set_input_as_handled()

func _controls() -> void:
	_modal("dialog")
	var movement := "%s / %s / %s / %s" % [Keys.caption("forward"),Keys.caption("left"),Keys.caption("back"),Keys.caption("right")]
	var grab := Keys.caption("grab")
	var sprint := "按一下 %s 切换疾跑" if p.get_comfort().get("toggle_sprint",true) else "按住 %s 疾跑"
	var body := "%s 移动    鼠标观察    %s    %s 跳跃    %s 滑铲\n空中按 %s 抓边，站稳后按 %s 或 Enter 交谈、交接。\nTab 地图和委托    %s 回安全落点    F2 简洁视野    %s 静音" % [movement,sprint%Keys.caption("sprint"),Keys.caption("jump"),Keys.caption("crouch"),grab,grab,Keys.caption("restart"),Keys.caption("mute")]
	ui.dialog("屋顶手册","移动和交互",body,[{"label":"滑翔操作","action":_wing_help,"strong":true},{"label":"回到街区","action":resume}])

func _wing_help() -> void:
	_modal("dialog")
	var body := "冲跳按住 %s 展翼，松开收翼。%s / %s 转弯。\n按住 %s 减速时可环顾，再按住 %s 沿视线缓转。\n风柱里按住 %s 上升，误松即按回。%s 飞出，%s 抓边再跳。\n快落地时新按住 %s 可接滑铲。%s 俯冲翻滚，落地前不能再展翼。" % [Keys.caption("jump"),Keys.caption("left"),Keys.caption("right"),Keys.caption("back"),Keys.caption("forward"),Keys.caption("jump"),Keys.caption("forward"),Keys.caption("grab"),Keys.caption("crouch"),Keys.caption("dive")]
	ui.dialog("借风滑翔","三瓣预估落点  /  橙色 V：小心冲过边沿",body,[{"label":"移动操作","action":_controls},{"label":"回到街区","action":resume,"strong":true}])

func tick(dt: float) -> void:
	if not is_instance_valid(stage) or flow!="play": return
	# Parent runs before the motor. Both orders of jump + grab must win
	# over an old floor flag. Never transfer an offer to a different person.
	var jumping := _jump_edge
	_jump_edge = false
	if _grab_offer!="":
		var reaching: bool = Input.is_action_pressed("forward") and not p._find_ledge().is_empty()
		if not jumping and not Input.is_action_just_pressed("jump") and not reaching and _nearest(p.global_position)==_grab_offer:
			_end_offer()
			interact()
			if flow!="play": return
		_grab_offer = ""
	var at := p.global_position
	if "clean" in p.glide: p.glide.clean = _clean
	_guard = maxf(0.,_guard-dt)
	if PublicWalks.fell(at,stage.bounds,stage.fall_y,_public_walks) and _guard<=0.:
		recover(true)
		return
	game.get("sound").set_story_surface(SURFACES[current],at.y,p)
	if trials.active>=0: trials.tick(self,dt,at)
	if _replay_step==1:
		_replay_time += dt
		_sample_courier(_replay_job,true,_replay_time)
		pace.sample(self,_replay_time)
	var movement: String = p.call("get_state_label")
	game.get("sound").update_motion(p.call("get_speed"),p.is_on_floor(),movement,dt)
	for i in range(3):
		if _timed(i) and int(marks[current][i])&A and not (int(marks[current][i])&DONE):
			clocks[current][i] += dt
			_sample_courier(i,false,float(clocks[current][i]))
	stage.mark_near(at,_clean,dt)
	_probe -= dt
	if _probe>0.: return
	_probe = .075
	if feet_planted() and _guard<=0.:
		for id in ["task_a","task_b","harbor_winch","optional_a","optional_b","optional2_a","optional2_b","echo_0","echo_1","echo_2"]:
			var hint: Dictionary = nav.advise(id)
			var q: Vector3 = hint.get("launch",hint.get("via",stage.anchors.get(id,Vector3.INF) if id=="harbor_winch" else Vector3.INF))
			var gap := at-q
			if absf(gap.y)<.7 and Vector2(gap.x,gap.z).length_squared()<12.25:
				if not _safe_footprint(q): continue
				_stable = stage.ground(q)
				_stable_heading = _runner_heading()
				break
	_grounded_progress(at)
	_near = _nearest(at)
	ui.prompt("" if _clean else _action_caption(_near))
	nav.guide()
	var selected_job: int = selected[current]
	var topic := ""
	if int(marks[current][selected_job])&DONE:
		topic = "本区主线完成  /  Tab 换区或选支线" if selected_job==0 else "委托完成  /  Tab 查看其他任务"
	if _replay_job>=0:
		topic = delivery.caption(current,_replay_job,_replay_time,best) if _replay_step==1 else "重送练习  /  取货后开始计时"
	var wing: Object = p.get("glide")
	if wing.active:
		if wing.hovering: topic = movement
		else: topic = "%s  ·  %.0f m"%[movement,float(wing.distance)]
	if trials.active>=0: topic = trials.caption(self)
	elif not _clean and _replay_job<0 and current==0 and stage.has_meta("v64_loom"):
		var local: String = stage.get_meta("v64_loom").instrument()
		if local!="": topic = local
	ui.instruments(str(data().name),topic,not _clean)

func _grounded_progress(at: Vector3) -> void:
	if not feet_planted():
		_stable_time = 0.
		_fast_foot_time = 0.
		return
	var speed := Vector2(p.velocity.x,p.velocity.z).length()
	var slow := speed<4.8
	_stable_time = minf(.6,_stable_time+.075) if slow else 0.
	# While exploring a large district, a runner should not need to stop to
	# establish a return point. Fast travel must show sustained support on a
	# wider patch, and never changes the rules inside a formal timed course.
	var free_to_run := not slow and trials.active<0 and _replay_job<0
	if free_to_run:
		for i in [1,2]:
			if _timed(i) and (int(marks[current][i])&5)==1:
				free_to_run = false
				break
	_fast_foot_time = minf(1.15,_fast_foot_time+.075) if free_to_run else 0.
	var enough_movement := _stable.distance_squared_to(at)>(4. if slow else 30.25)
	if not enough_movement or _guard>0. or not ((_stable_time>.55) if slow else (_fast_foot_time>1.04)): return
	if not _safe_footprint(at,1. if slow else 1.45): return
	_stable = stage.ground(at)
	_stable_heading = _runner_heading()

func _safe_footprint(at: Vector3, spread := 1.) -> bool:
	# Reuse the original rays and capsule clearance. Only prevent an
	# extension fall during the recovery grace interval from saving a
	# foot outside the old play envelope and the accepted additions.
	if not _public_walks.is_empty() and PublicWalks.fell(at,stage.bounds,stage.fall_y,_public_walks):return false
	for offset in [Vector3.ZERO,Vector3(.72,0,.44),Vector3(-.72,0,.44),Vector3(0,0,-.75)]:
		var from: Vector3 = at+offset*spread+Vector3.UP*.40
		var ray := PhysicsRayQueryParameters3D.create(from,from-Vector3.UP*.91,1,[p.get_rid()])
		var hit := stage.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or (hit.normal as Vector3).y<.88 or hit.collider is AnimatableBody3D: return false
		var carrier := hit.collider as StaticBody3D
		if carrier and not carrier.constant_linear_velocity.is_zero_approx(): return false
	# Recovery rebuilds a standing capsule. A sliding player's foot probes
	# can all be valid even while the standing head would be inside a lintel.
	return p.can_respawn_standing(stage.ground(at))

func recover(fell := true) -> void:
	if not is_instance_valid(stage) or flow!="play": return
	_guard = .50
	_stable_time = 0.
	_fast_foot_time = 0.
	_near = ""
	ui.prompt("")
	var forward := _runner_heading()
	trials.reset_deck()
	if stage.has_meta("v64_loom"): stage.get_meta("v64_loom").cancel_on_recovery()
	trials.street.fall(self,trials.active)
	# An old foothold can lose support (or start carrying parcels) after
	# a switch. Prefer the natural district entry to a now-moving floor.
	if not _safe_footprint(_stable):
		var entry: Vector3 = stage.anchors.spawn
		if _safe_footprint(entry):
			_stable = stage.ground(entry)
	p.call("respawn",_stable,forward)
	# Respawn clears the motor latch. Discard any pre-reset offer here,
	# even when the safe foothold stays beside the very same resident.
	_end_offer()
	_jump_edge = false
	_sync_payload()
	var carrying := false
	if _replay_step==1:
		_replay_time += 5.
		delivery.lose(current,_replay_job,true)
		pace.cancel()
		carrying = true
	for i in range(3):
		if _timed(i) and (int(marks[current][i])&A) and not (int(marks[current][i])&DONE):
			clocks[current][i] += 5.
			delivery.lose(current,i,false)
			carrying = true
	if carrying: ui.toast("已复位  /  运送加 5 秒，物品保留")
	elif fell: ui.toast("已回到安全落脚处 · 任务进度保留")
	else: ui.toast("已回到上一处安全落脚点")
	if fell: game.get("sound").play_event("respawn")

func feet_planted() -> bool:
	# During a mantle is_on_floor can be stale for several ticks.
	return p.is_on_floor() and str(p.get("state")) not in ["grab","hang","mantle","vault","climb","shimmy","ledge","jump","fall","dive","wallrun","wallkick"]

func _nearest(at: Vector3) -> String:
	if not feet_planted() or _guard>0.: return ""
	if current==0 and stage.has_meta("v64_ropeway"):
		var stop: String = stage.get_meta("v64_ropeway").offer(at)
		if stop in STOPS: return stop
	var closest := ""
	var lowest := INF
	var front := Vector3(-sin(float(p.get("yaw"))),0.,-cos(float(p.get("yaw"))))
	for key in stage.anchors:
		var id := str(key)
		var observation := _is_observation(id)
		if observation and not can_watch(): continue
		if id=="spawn" or id.begins_with("_") or (not observation and id not in NPCS and id not in ["exit","lookout",Home.ID] and _task_index(id)==-1 and Letters.slot(id)<0 and not trials.street.may_use(trials.active,id)): continue
		if id in NPCS and not data().npcs.has(id): continue
		var task_no := _task_index(id)
		if task_no>=0 and job_step_complete(task_no,id): continue
		var target: Vector3 = stage.anchors[id]
		var shift := target-at
		var h := Vector3(shift.x,0.,shift.z)
		var range_m := 2.65 if id in NPCS or id=="exit" else 2.20
		if absf(shift.y)>.92 or h.length()>range_m: continue
		var dot := front.dot(h.normalized())
		if h.length()>.82 and dot<-.12: continue
		var from := at+Vector3.UP*1.34
		var to := target+Vector3.UP*.48
		var ray := PhysicsRayQueryParameters3D.create(from,to,1,[p.get_rid()])
		var hit := stage.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and (hit.position as Vector3).distance_to(to)>.33: continue
		var score := shift.length()-.30*dot
		if score<lowest:
			closest = id
			lowest = score
	# A volunteer challenge at the west pier is offered only after all
	# ordinary interactions have had first refusal. No extra story state.
	if closest=="" and current==0 and stage.has_meta("v64_loom") and stage.get_meta("v64_loom").offer(at)=="market_loom":
		return "market_loom"
	if closest=="" and current==0 and Potter.available(self,at,front): return Potter.ID
	if closest=="":
		var bell:String=field_jobs.bell_offer(self,at,front)
		if bell!="":return bell
		return workshop.offer(self,at,front)
	return closest

func _task_index(id: String) -> int:
	for i in range(3):
		if id in TASK_POINTS[i]: return i
	return -1

func job_step_complete(i: int, id: String) -> bool:
	if i<0 or i>=TASK_POINTS.size(): return false
	var step_idx := 0 if id==TASK_POINTS[i][0] else 1
	if _replay_job==i: return _replay_step!=step_idx
	return bool(int(marks[current][i])&(A if step_idx==0 else B))

func job_action(i: int, id: String) -> String:
	if i<0 or i>=TASK_POINTS.size(): return ""
	if job_step_complete(i,id): return "已处理"
	var task: Dictionary = data().tasks[i]
	var key := "a" if id==TASK_POINTS[i][0] else "b"
	if key=="b" and not int(marks[current][i])&A and not task.get("unordered",false):
		return "查看交接要求"
	if i!=_replay_job and not (i==0 and ((int(marks[current][i])|(A if key=="a" else B))&3)==3):
		var instrument:String=field_jobs.caption(current,i,0 if key=="a" else 1)
		if instrument!="":return "操作 · "+instrument
	return str(task.get(key+"_tag","查看"))

func _action_caption(id: String) -> String:
	if id.is_empty(): return ""
	if id in STOPS and stage.has_meta("v64_ropeway"): return stage.get_meta("v64_ropeway").caption(id)
	if id=="market_loom" and stage.has_meta("v64_loom"): return stage.get_meta("v64_loom").caption(id)
	if id in workshop.ID: return workshop.prompt(id)
	if id==field_jobs.BELL_ID: return "%s   敲响黄帆楼铜铃" % Keys.caption("grab")
	if id==Potter.ID: return "%s   和叶姐交谈" % Keys.caption("grab")
	var keycap := Keys.caption("grab")
	if Letters.slot(id)>=0:
		return "%s   %s回执  ·  %s" % [keycap,"重读" if int(found_mail[current])&(1<<Letters.slot(id)) else "取走",Letters.NAMES[current][Letters.slot(id)]]
	if trials.street.may_use(trials.active,id): return trials.street.prompt(trials.active,id)
	if id==Home.ID: return "%s   查看签收的物资" % keycap
	if id=="exit": return "%s   查看街区交通" % keycap
	if id=="lookout": return "%s   在这里看一会儿" % keycap
	if _is_observation(id): return "%s   远眺  ·  %s"%[keycap,views()[id][0]]
	if id in NPCS:
		var note:=Letters.RESIDENTS.find(id)
		if Letters.pending(self,note): return "%s   把回执交给%s" % [keycap,Letters.addressee(self,note)]
		return "%s   和 %s 交谈" % [keycap,data().npcs[id].name]
	var i := _task_index(id)
	if i<0 or job_step_complete(i,id): return ""
	return "%s   %s" % [keycap,job_action(i,id)]

func interact() -> void:
	if flow!="play" or not is_instance_valid(stage): return
	var id := _nearest(p.global_position)
	if id.is_empty(): return
	if id in STOPS and stage.has_meta("v64_ropeway"): stage.get_meta("v64_ropeway").use(id)
	elif id=="market_loom" and stage.has_meta("v64_loom"): stage.get_meta("v64_loom").use(id)
	elif id==Potter.ID: Potter.talk(self)
	elif id in workshop.ID: workshop.open(self,id)
	elif id==field_jobs.BELL_ID: field_jobs.open_bell(self)
	elif Letters.slot(id)>=0: _read_mail(Letters.slot(id))
	elif trials.street.may_use(trials.active,id): trials.street.use(self,trials,id)
	elif id==Home.ID: home.inspect(self)
	elif id=="lookout": view_vista()
	elif _is_observation(id): watch(id)
	elif id=="exit":
		show_shelf()
	elif id in NPCS:
		_talk(id)
	else:
		var i := _task_index(id)
		if i>=0:
			var step_no := 0 if TASK_POINTS[i][0]==id else 1
			if _replay_job==i: _replay_advance(step_no)
			else: _advance(i,step_no)

func views() -> Dictionary:
	if not is_instance_valid(stage): return {}
	return stage.get_meta("v64_viewpoints",{})

func _is_observation(id: String) -> bool:
	return id.contains("_vista_") and views().has(id)

func can_watch() -> bool:
	if _replay_job>=0 or trials.active>=0 or not feet_planted(): return false
	if Vector2(p.velocity.x,p.velocity.z).length_squared()>4.: return false
	for j in [1,2]:
		if _timed(j) and (int(marks[current][j])&5)==1: return false
	return true

func watch(id: String) -> void:
	if not is_instance_valid(stage) or not stage.anchors.has(id) or not can_watch(): return
	var spot: Vector3 = stage.anchors[id]
	if absf(spot.y-p.global_position.y)>.92 or Vector2(spot.x-p.global_position.x,spot.z-p.global_position.z).length()>2.26: return
	var panel := Viewfinder.new()
	if id=="lookout":
		panel.title = str(VISTAS[current][0])
		panel.note = str(VISTAS[current][1]).split("。")[0]+"。"
		panel.heading = stage.view_heading
		if current==0: panel.home_fov = 40.
	elif _is_observation(id):
		var words: Array = views()[id]
		if words.size()<3 or typeof(words[2])!=TYPE_VECTOR3:
			panel.free()
			return
		panel.title = str(words[0])
		panel.note = str(words[1])
		panel.heading = words[2]
		var bit := 1<<clampi(id.get_slice("_",2).to_int(),0,12)
		observations[current] = int(observations[current])|bit
		_persist()
	else:
		panel.free()
		return
	nav.reached(id)
	_modal("viewfinder")
	stage.mark_near(p.global_position,true)
	if p.visible:
		_portrait_actor_hidden = true
		p.visible = false
	if _talk_tween and _talk_tween.is_running(): _talk_tween.kill()
	_talk_cam.global_position = spot+Vector3.UP*1.65
	_talk_cam.make_current()
	panel.camera = _talk_cam
	panel.still = reduce_motion()
	panel.secrets = _clean
	panel.leaving.connect(resume)
	ui.instrument_panel(panel)

func remembered_views() -> PackedStringArray:
	var found := PackedStringArray()
	if vistas[current]: found.append(str(VISTAS[current][0]))
	for id in views():
		if int(observations[current])&(1<<clampi(str(id).get_slice("_",2).to_int(),0,12)):
			found.append(str(views()[id][0]))
	return found

func view_vista() -> void:
	nav.reached("lookout")
	var first: bool = not vistas[current]
	vistas[current] = true
	if first:
		_persist()
		game.get("sound").play_event("collect")
	_modal("dialog")
	var buttons := [{"label":"继续探索","action":resume,"strong":true}]
	if can_watch(): buttons.append({"label":"转动视角","action":func():watch("lookout")})
	ui.dialog(str(VISTAS[current][0]),"街景记忆  /  "+str(data().name),str(VISTAS[current][1]),buttons)

func _talk(id: String) -> void:
	if id==StreetFolk.COOK:
		StreetFolk.talk(self)
		return
	if id==Home.COORD and ending_available():
		home.visit(self)
		return
	if id in Trials.IDS:
		trials.talk(self,id)
		return
	nav.reached(id)
	var npc: Dictionary = data().npcs[id]
	var job: int = clampi(int(npc.get("job",JOBS[id])),0,2)
	var flag := int(marks[current][job])
	var text_value := str(npc.get("done" if flag&DONE else ("active" if flag&OPEN else "first"),""))
	# Revisiting the issuer after a pickup or one repair: say what's left,
	# not what they originally asked us to fetch. The two switch jobs allow B first.
	if id in ["coordinator","optional_npc","optional_npc2"] and not (flag&DONE) and (flag&(A|B)) in [A,B]:
		var task: Dictionary = data().tasks[job]
		text_value = str(task.get("remind_a" if flag&A else "remind_b",text_value))
	if current==1 and id=="contact" and flag&A and not flag&DONE:
		text_value = "想抄近路？西楼东侧的木架能搭上西堤风机。登上这边的晾帆台，顺三叶风纹借内港风机飞到东岸。认准 02 号吊机。"
	var letter := Letters.RESIDENTS.find(id)
	var has_reply := Letters.carried(self,letter)
	var just_handed := Letters.pending(self,letter)
	if just_handed:
		text_value = Letters.REACTIONS[current][letter]
		letters.pin(stage,letter)
		thanked_mail[current] = int(thanked_mail[current])|(1<<letter)
		_persist()
	_face = id
	stage.face_resident(id,p.global_position)
	_modal("dialog")
	_portrait(id)
	var actions := []
	if not (flag&OPEN) and id in ["coordinator","optional_npc","optional_npc2"]:
		actions.append({"label":"接下委托","action":func():_accept(job),"strong":true})
	elif not (flag&DONE) and flag&OPEN:
		actions.append({"label":"在手记关注","action":func():_follow(job),"strong":true})
	elif flag&DONE and id in ["optional_npc","optional_npc2"] and _timed(job):
		text_value += "\n"+delivery.stats(current,job,best)
		if _replay_job==job:
			actions.append({"label":"结束重送练习","action":_finish_replay})
		elif trials.active<0 and _replay_job<0:
			actions.append({"label":"再送一趟","action":func():_start_replay(job),"strong":true})
	if just_handed:
		# Let the first reply stand on its own, without a default button
		# which immediately repeats the text. Usual dialogue stays accessible.
		ui.dialog(str(npc.name),"回执已送达  /  "+str(Letters.NAMES[current][letter]),text_value,
			[{"label":"继续探索","action":resume,"strong":true},{"label":"问问近况","action":func():_talk(id)}])
		return
	if letter>=0:
		actions.push_front({"label":"再听回信" if has_reply else "问回执线索","action":func():_mail_tip(letter),"strong":true})
	actions.append({"label":"继续探索","action":resume})
	ui.dialog(str(npc.name),str(npc.get("role",data().name)),text_value,actions)

func _release_portrait() -> void:
	if not _portrait_actor_hidden: return
	if is_instance_valid(p): p.visible = true
	_portrait_actor_hidden = false

func _portrait(id: String) -> void:
	if not stage.residents.has(id): return
	var actor: Node3D = stage.residents[id]
	var camera: Camera3D = p.get("camera")
	var eye := actor.global_position + Vector3.UP * (float(actor.get("height_m"))*.91)
	var across := p.global_position-actor.global_position
	across.y = 0.
	# No resident collision is imposed during play. If the two body centres
	# coincide, the incoming camera direction is the only reliable heading.
	if across.length()<.55:
		across = camera.global_basis.z
		across.y = 0.
		if across.is_zero_approx(): across = Vector3.BACK
	across = across.normalized()
	actor.rotation.y = atan2(-across.x,-across.z)
	var right := Vector3.UP.cross(across).normalized()
	var best_pos := Vector3.INF
	for flip in [-1.,1.,0.]:
		var shoulder: Vector3 = eye + across*1.65 + right*(.51*flip) + Vector3.UP*.145
		var ray := PhysicsRayQueryParameters3D.create(eye,shoulder,1,[p.get_rid()])
		var hit := stage.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var free := eye.distance_to(hit.position)
			if free<1.22: continue
			shoulder = eye+(shoulder-eye).normalized()*(free-.16)
		best_pos = shoulder
		break
	if not best_pos.is_finite(): return
	# In a portrait the runner is fully out of frame. At an arbitrary free
	# approach angle an over-the-shoulder composition can put the runner's
	# scarf through the speaker's head; mask that rig until gameplay resumes.
	if p.visible:
		_portrait_actor_hidden = true
		p.visible = false
	var span := best_pos.distance_to(eye)
	var horizontal := Vector3.UP.cross(best_pos-eye).normalized()
	# Keep the enamel pin outside the dialogue panel when a resident
	# has actually received a letter. Preserve every ordinary camera.
	var drift:=.34
	if Letters.delivered(self,Letters.RESIDENTS.find(id)):
		var view:=get_viewport().get_visible_rect().size
		drift=clampf(view.x/maxf(view.y,1.)*.266,.32,.63)
	stage.portrait_light.open(stage,actor,eye,across)
	# Keep the umbrella pleats and the inspector's lamp in frame.
	var lower:=.127
	if id=="optional_npc2" and current in [0,2]:
		lower=.321 if current==0 else .235
		var frame_size:=get_viewport().get_visible_rect().size
		drift=clampf(frame_size.x/maxf(frame_size.y,1.)*.22,.31,.52)
	var center := eye + Vector3.DOWN*(span*lower) - horizontal*(span*drift)
	var target := Transform3D(Basis.looking_at(center-best_pos,Vector3.UP),best_pos)
	_talk_cam.fov = 56.
	_talk_cam.global_transform = Transform3D(target.basis,best_pos+Vector3.UP*.045+horizontal*.053)
	_talk_cam.make_current()
	if _talk_tween and _talk_tween.is_running(): _talk_tween.kill()
	if reduce_motion():
		_talk_cam.global_transform = target
		_talk_cam.fov = 52.
	else:
		_talk_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
		_talk_tween.tween_property(_talk_cam,"global_transform",target,.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_talk_tween.tween_property(_talk_cam,"fov",52.,.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func letters_known(i: int) -> bool:
	return bool((int(found_mail[current])|int(told_mail[current])) & (1<<i))

func _mail_tip(i: int) -> void:
	var recipient: String = Letters.RESIDENTS[i]
	var npc: Dictionary = data().npcs[recipient]
	var found := bool(int(found_mail[current])&(1<<i))
	var clue := nav.advise(Letters.key(i))
	var text := str(Letters.REACTIONS[current][i]) if found else "帮我找一封回执。%s\n%s" % [clue.get("landmark",Letters.NAMES[current][i]),clue.get("approach",Letters.HINT[current][i])]
	var actions := [{"label":"继续探索","action":resume}]
	if not found:
		told_mail[current] = int(told_mail[current])|(1<<i)
		_persist()
		actions.push_front({"label":"追踪回执","action":func():_follow_mail(i),"strong":true})
	ui.dialog(str(npc.name),str(Letters.NAMES[current][i]),text,actions)

func _follow_mail(i: int) -> void:
	nav.reset()
	nav.panel = 1
	nav.cur_page = i
	var id: String = Letters.key(i) if letters_known(i) and not int(found_mail[current])&(1<<i) else Letters.RESIDENTS[i]
	if stage.anchors.has(id): nav.focus(id,stage.anchors[id])
	resume()

func _read_mail(i: int) -> void:
	var fresh := not bool(int(found_mail[current])&(1<<i))
	found_mail[current] = int(found_mail[current])|(1<<i)
	letters.collect(i)
	nav.reached(Letters.key(i))
	_persist()
	if fresh: game.get("sound").play_event("collectible")
	_modal("dialog")
	var done := Letters.delivered(self,i)
	var who := Letters.addressee(self,i)
	var choices := [{"label":"继续探索","action":resume,"strong":done}]
	if not done:
		choices.push_front({"label":Letters.errand(self,i),"action":func():_follow_mail(i),"strong":true})
	var status := "已送达  /  "+who if done else "回执在手  /  给"+who
	ui.dialog(Letters.NAMES[current][i],status,Letters.NEWS[current][i],choices)

func _follow(i: int) -> void:
	nav.reset()
	nav.panel = 0
	nav.show_nav = true
	selected[current] = i
	_sync_payload()
	_persist()
	resume()
	ui.toast("已在手记关注：%s" % str(data().tasks[i].title))

func _accept(i: int) -> void:
	marks[current][i] = int(marks[current][i])|OPEN
	_follow(i)

func clear_payload() -> void:
	if is_instance_valid(_payload):
		_payload.hide()
		_payload.queue_free()
	_payload = null
	_payload_kind = -1

func _sync_payload() -> void:
	if is_instance_valid(stage): stage.counter.sync(marks[current],_replay_job,_replay_step)
	var leg := _replay_job if _replay_step==1 else -1
	var index := Case.choose(current,marks[current],selected[current],leg)
	if index==_payload_kind and (index<0 or is_instance_valid(_payload)): return
	clear_payload()
	if index<0: return
	_payload = Case.attach(p.get("visual"),current,index)
	if is_instance_valid(_payload): _payload_kind = index

func _end_leg() -> void:
	# The parcel survives a district change, but a return to spawn is not a
	# legitimate shortcut for a personal best. Pausing the map is harmless.
	for i in [1,2]:
		var status := int(marks[current][i])
		if _timed(i) and status&A and not status&DONE: delivery.interrupted[current][i] = true

func _sample_courier(i: int, trial: bool, elapsed: float) -> void:
	delivery.sample(current,i,trial,elapsed,p.global_position,stage.anchors[TASK_POINTS[i][0]],stage.anchors[TASK_POINTS[i][1]])

func _start_replay(job: int) -> void:
	if job not in [1,2] or not _timed(job) or not int(marks[current][job])&DONE or trials.active>=0 or _replay_job>=0: return
	nav.reset()
	nav.show_nav = true
	nav.panel = 0
	_replay_job = job
	_replay_step = 0
	_replay_time = 0.
	selected[current] = job
	_sync_payload()
	resume()
	ui.toast("取货开始计时 · 复位加 5 秒，换区结束练习")

func _finish_replay() -> void:
	_cancel_replay()
	_sync_payload()
	resume()

func _cancel_replay() -> void:
	# Completion and an early stop release only this leg's own pin or
	# entrance. A different landmark on the player's map is deliberate.
	if _replay_job>=0 and _replay_step in [0,1]:
		nav.reached(TASK_POINTS[_replay_job][_replay_step])
	pace.cancel()
	_replay_job = -1
	_replay_step = -1
	_replay_time = 0.

func _replay_advance(step: int) -> void:
	if _replay_job<0 or _replay_step!=step: return
	var job := _replay_job
	var task: Dictionary = data().tasks[job]
	if step==0:
		nav.reached(TASK_POINTS[job][0])
		_replay_step = 1
		delivery.begin(current,job,true)
		_replay_time = 0.
		pace.begin(self,job)
		_sync_payload()
		game.get("sound").play_event("checkpoint")
		ui.toast("已取货 · "+str(task.b_name))
		return
	var elapsed := roundi(_replay_time*1000.)
	var saved := pace.finish_run(elapsed,delivery.trial_faults)
	var report := delivery.result(current,job,true,elapsed,best)
	var comparison := delivery.verdict(current,job,elapsed)
	if delivery.trial_mid>0: comparison += "  半程 %.2f 秒" % (.001*delivery.trial_mid)
	_cancel_replay()
	_sync_payload()
	_persist()
	game.get("sound").play_event("collectible")
	_modal("dialog")
	ui.dialog(str(task.title),"重送结束  /  本机纸影已更新" if saved else "重送练习结束",report+"\n"+comparison+"\n"+delivery.stats(current,job,best),
		[{"label":"继续探索","action":resume,"strong":true},{"label":"再送一趟","action":func():_start_replay(job)}])

func _timed(i: int) -> bool:
	return i>0 and data().tasks[i].get("kind_a","")=="collect"

func _field_operation(step: int) -> void:
	_modal("console")
	console = Relay.new()
	console.area = current
	console.still = reduce_motion()
	var memory: Dictionary = _tuning[current]
	if not memory.is_empty():
		console.pulse = memory.pulse
		console.heading = memory.heading
		console.selector = memory.selector
		console.values = memory.values.duplicate()
	console.completed.connect(_finish_operation.bind(step))
	console.withdrawn.connect(_leave_operation)
	ui.instrument_panel(console)

func _leave_operation() -> void:
	if flow!="console" or not is_instance_valid(console): return
	_tuning[current] = {"pulse":console.pulse,"heading":console.heading,"selector":console.selector,"values":console.values.duplicate()}
	resume()

func _finish_operation(step: int) -> void:
	if flow=="console" and is_instance_valid(console) and console.ready_now(): _advance(0,step,true)

func _advance(i: int, step: int, confirmed := false) -> void:
	var task: Dictionary = data().tasks[i]
	var old := int(marks[current][i])
	var bit := A if step==0 else B
	var partial := (old&bit)!=0
	var blocked := step==1 and not (old&A) and not bool(task.get("unordered",false))
	var complete := false
	var timing_report := ""
	if not blocked and not partial and not confirmed:
		if i==0 and ((old|bit)&3)==3:
			# Keep the original final radio/lighthouse/transfer-console gate.
			_field_operation(step)
			return
		if not field_jobs.profile(current,i,step).is_empty():
			field_jobs.open(self,i,step)
			return

	if not blocked and not partial:
		var change := old|OPEN|bit
		if change & A and change & B: change |= DONE
		marks[current][i] = change
		stage.apply_results(marks[current])
		home.bind(self)
		nav.reset()
		nav.panel = 0
		selected[current] = i
		_sync_payload()
		if feet_planted() and _safe_footprint(p.global_position):
			_stable = stage.ground(p.global_position)
			_stable_heading = _runner_heading()
		if step==0 and _timed(i):
			clocks[current][i] = 0.
			delivery.begin(current,i,false)
		complete = bool(change&DONE)
		if complete and _timed(i):
			var total := roundi(clocks[current][i]*1000.)
			timing_report = delivery.result(current,i,false,total,best)

		_persist()
		if i==0 and complete:
			var sound:Node=game.get("sound")
			var spot:Vector3=stage.anchors.get("task_a" if step==0 else "task_b",p.global_position)+Vector3.UP
			var pilot := stage.get_node_or_null("PortPilot") if current==1 else null
			if not is_instance_valid(pilot) or not pilot.defer_reply(sound.play_district_response.bind(current,spot)):
				sound.play_district_response(current,spot)
		else:
			game.get("sound").play_event("collectible" if complete else "checkpoint")
	# Read/repair/deliver have their own descriptive beats; pause stops carry/clock.
	_modal("dialog")
	var receipt: Dictionary = {} if blocked or partial else DeskPrint.receipt(current,i,data(),complete)
	var msg: String
	if complete:
		msg = str(task.get("done","完成。"))
		if task.has("underway") and not reduce_motion(): msg = str(task.underway)
		if i==0: msg += "\n"+next_dispatch()
	elif blocked:
		msg = "这里是"+str(task.b_name)+"，还没法"+str(task.b_tag)+"。\n"+str(task.get("step_a",task.offer))
	elif partial:
		msg = "这个地方已经处理过了。\n"+objective_copy(i)
	else:
		var observation := str(task.get("after_a" if step==0 else "after_b","已处理。"))
		msg = observation+"\n"+objective_copy(i)
		if not old&OPEN and receipt.is_empty():
			var contact: String = data().npcs[["coordinator","optional_npc","optional_npc2"][i]].name
			msg = contact+"的委托\n"+msg
		if step==0 and _timed(i): msg += "\n不限时。复位不丢货，个人用时加 5 秒。"
	if timing_report!="": msg += "\n"+timing_report
	var actions := []
	if blocked:
		actions.append({"label":"追踪上一步","action":func():_accept(i),"strong":true})
	elif complete and i==0:
		if ending_available(): actions.append({"label":"听三地回信","action":ending,"strong":true})
		else: actions.append({"label":"查看其他街区","action":show_shelf})
	elif complete and not int(marks[current][0])&DONE:
		actions.append({"label":"回到主线","action":func():_follow(0)})
	elif not complete:
		actions.append({"label":"查看手记","action":open_journal})
	if blocked: actions.append({"label":"继续探索","action":resume})
	else: actions.push_front({"label":"继续探索","action":resume,"strong":true})

	if current==2 and i==1 and not receipt.is_empty() and is_instance_valid(stage):
		receipt["beside"] = stage.counter.cargo if complete else stage.counter.tray
	ui.dialog(str(task.title),"委托完成" if complete else ("这里还缺一步" if blocked else "现场"),msg,actions,receipt)

func _map_pins() -> Array[Dictionary]:
	return workshop.add_pins(self,nav.map_pins())

func _welcome_ready() -> void:
	home.bind(self)

func revisit(index: int) -> void:
	if not ending_available(): return
	if is_instance_valid(stage) and current==index: resume()
	else: await travel(index)
	if active and flow=="play" and current==index and is_instance_valid(stage):
		nav.focus(Home.COORD,stage.anchors[Home.COORD])
		nav.panel = 0
		ui.toast("回访  /  "+str(data().npcs[Home.COORD].name))

func posted() -> int:
	var count := 0
	for district in marks:
		if int(district[0])&DONE: count += 1
	return count

func next_dispatch() -> String:
	var waiting := Cases.outstanding(marks)
	if waiting.is_empty(): return "三处都收到。可以听回信，也可以回到街坊身边。"
	return "救援站还想知道："+"".join(waiting)

func objective_title(i: int) -> String:
	var task: Dictionary = data().tasks[i]
	var flag := int(marks[current][i])
	if i==_replay_job: return "重送练习  ·  %s" % task.title
	if flag&DONE: return "已完成  ·  %s" % task.title
	if not flag&OPEN: return "拜访委托人  ·  %s" % data().npcs[["coordinator","optional_npc","optional_npc2"][i]].name
	if not flag&A and not flag&B and bool(task.get("unordered",false)):
		return "%s / %s" % [task.a_name,task.b_name]
	var b := "b" if flag&A else "a"
	var at: Vector3 = stage.anchors.get(TASK_POINTS[i][1 if b=="b" else 0],Vector3.ZERO)
	return "%s  ·  %+.0f m" % [task.get(b+"_name",""),at.y]

func objective_copy(i: int) -> String:
	var task: Dictionary = data().tasks[i]
	var flag := int(marks[current][i])
	if i==_replay_job:
		var direction := str(task.step_a if _replay_step==0 else task.step_b)
		return direction+"\n"+delivery.targets(current,i,best)
	if flag&DONE:
		var result := str(task.get("done","已完成。"))
		if _timed(i): result += "\n"+delivery.stats(current,i,best)+"\n"+delivery.targets(current,i,best)
		return result
	if not flag&OPEN:
		var who: Dictionary = data().npcs[["coordinator","optional_npc","optional_npc2"][i]]
		return str(task.offer)+"\n先找"+str(who.role)+str(who.name)+"，或自己去现场。" 
	if flag&A:
		var next := str(task.get("step_b",task.offer))
		if _timed(i) and delivery.interrupted[current][i]: next += "\n续送中，物品保留，不计竞速成绩。"
		return next
	if flag&B: return str(task.get("step_a",task.offer))
	return str(task.offer if task.get("unordered",false) else task.get("step_a",task.offer))

func ending_available() -> bool:
	for district in marks:
		if not int(district[0])&DONE: return false
	return true

func ending() -> void:
	if not ending_available(): return
	_ending_seen = true
	_persist()
	_modal("ending")
	var neighbors := 0
	for district in marks:
		for i in [1,2]:
			if int(district[i])&DONE: neighbors += 1
	ui.epilogue(Cases.closing(home.checked_in,neighbors))

func _load_save() -> void:
	path = str(game.get("_save_file")).get_basename()+"-openstory-v64.cfg"
	_local_spawns.clear()
	_local_headings.clear()
	marks = [[0,0,0],[0,0,0],[0,0,0]]
	best = [[0,0,0],[0,0,0],[0,0,0]]
	clocks = [[0.,0.,0.],[0.,0.,0.],[0.,0.,0.]]
	selected = [0,0,0]
	_tuning = [{},{},{}]
	found_mail = [0,0,0]
	told_mail = [0,0,0]
	thanked_mail = [0,0,0]
	vistas = [false,false,false]
	observations = [0,0,0]
	var c := ConfigFile.new()
	_recover_save = false
	if c.load(path)!=OK or not _save_valid(c):
		c.clear()
		_recover_save = FileAccess.file_exists(path)
		# An interruption between moving the old profile aside and replacing
		# it leaves a missing primary, a complete staging file and a backup.
		# Restore that exact transaction only when the primary is missing;
		# never prefer a stale staging file to an existing valid profile.
		var ready := not _recover_save and c.load(path+".tmp")==OK and _save_valid(c)
		if ready:
			var absolute := ProjectSettings.globalize_path(path)
			DirAccess.rename_absolute(absolute+".tmp",absolute)
		else:
			c.clear()
			if c.load(path+".previous")!=OK or not _save_valid(c): c.clear()
	current = clampi(int(c.get_value("story","district",0)),0,2)
	_ending_seen = bool(c.get_value("story","ending",false))
	trials.load_state(c)
	home.load_state(c)
	var cable = c.get_value("story","market_cable",0)
	market_cable = int(cable)&3 if typeof(cable)==TYPE_INT else 0
	nav.show_nav = c.get_value("story","compass",true)!=false
	for d in range(3):
		var section := "district_%d" % d
		var feet = c.get_value(section,"foothold",false)
		var facing = c.get_value(section,"foothold_look",false)
		if feet is Vector3 and feet.is_finite() and absf(feet.x)<=250. and absf(feet.z)<=250. and feet.y>=-8. and feet.y<80.:
			_local_spawns[d] = feet
			if facing is Vector3 and facing.is_finite() and is_zero_approx(facing.y) and is_equal_approx(facing.length_squared(),1.):
				_local_headings[d] = facing
		delivery.load_district(c,section,d)
		for pair in [["letters",found_mail],["clues",told_mail],["thanks",thanked_mail]]:
			var bits = c.get_value(section,pair[0],0)
			if typeof(bits)==TYPE_INT: pair[1][d] = int(bits)&7
		# Ignore orphaned acknowledgement bits in an incomplete old profile.
		thanked_mail[d] = int(thanked_mail[d]) & int(found_mail[d])
		selected[d] = clampi(int(c.get_value(section,"tracked",0)),0,2)
		vistas[d] = c.get_value(section,"seen_vista",false)==true
		var observed = c.get_value(section,"observed",0)
		observations[d] = int(observed)&8191 if typeof(observed)==TYPE_INT else 0
		for i in range(3):
			var flag := int(c.get_value(section,"job_%d" % i,0)) & 15
			if flag&B and not flag&A and not bool(districts[d].tasks[i].get("unordered",false)): flag &= ~B
			if flag&A and flag&B: flag |= DONE|OPEN
			else: flag &= ~DONE
			if flag & 3: flag |= OPEN
			marks[d][i] = flag
			if i>0 and flag&A and not flag&DONE and districts[d].tasks[i].get("kind_a","")=="collect":
				delivery.interrupted[d][i] = true
			best[d][i] = clampi(int(c.get_value(section,"ms_%d" % i,0)),0,86400000)
			clocks[d][i] = clampf(float(c.get_value(section,"carry_%d" % i,0.)),0.,86400.)

func _save_valid(c: ConfigFile) -> bool:
	if typeof(c.get_value("story","district",false))!=TYPE_INT: return false
	for d in range(3):
		var section := "district_%d" % d
		if typeof(c.get_value(section,"tracked",false))!=TYPE_INT: return false
		for i in range(3):
			if typeof(c.get_value(section,"job_%d" % i,false))!=TYPE_INT: return false
			if typeof(c.get_value(section,"ms_%d" % i,false))!=TYPE_INT: return false
			if typeof(c.get_value(section,"carry_%d" % i,false)) not in [TYPE_INT,TYPE_FLOAT]: return false
	return true

func _persist() -> void:
	if path.is_empty(): return
	# Ordinary mission saves are also enough to resume exploration after a
	# restart. Never replace a previous valid position with an airborne one.
	if is_instance_valid(stage) and stage.location==current and flow!="loading":
		_remember_foothold()
	var c := ConfigFile.new()
	c.set_value("story","district",current)
	c.set_value("story","ending",_ending_seen)
	trials.save_state(c)
	home.save_state(c)
	c.set_value("story","market_cable",market_cable)
	c.set_value("story","compass",nav.show_nav)
	for d in range(3):
		var section := "district_%d" % d
		delivery.save_district(c,section,d)
		c.set_value(section,"letters",found_mail[d])
		c.set_value(section,"clues",told_mail[d])
		c.set_value(section,"thanks",thanked_mail[d])
		c.set_value(section,"tracked",selected[d])
		c.set_value(section,"seen_vista",vistas[d])
		c.set_value(section,"observed",observations[d])
		if _local_spawns.has(d):
			c.set_value(section,"foothold",_local_spawns[d])
			if _local_headings.has(d): c.set_value(section,"foothold_look",_local_headings[d])
		for i in range(3):
			c.set_value(section,"job_%d" % i,marks[d][i])
			c.set_value(section,"ms_%d" % i,best[d][i])
			c.set_value(section,"carry_%d" % i,clocks[d][i])
	var save_ok := c.save(path+".tmp")==OK
	var at := ProjectSettings.globalize_path(path)
	if save_ok and FileAccess.file_exists(path):
		if _recover_save:
			save_ok = DirAccess.remove_absolute(at)==OK
		else:
			if FileAccess.file_exists(path+".previous"):
				save_ok = DirAccess.remove_absolute(at+".previous")==OK
			if save_ok: save_ok = DirAccess.rename_absolute(at,at+".previous")==OK
	if save_ok:
		save_ok = DirAccess.rename_absolute(at+".tmp",at)==OK
	if save_ok: _recover_save = false
	if not save_ok: ui.toast("无法写入存档 · 本次进度暂保留")
