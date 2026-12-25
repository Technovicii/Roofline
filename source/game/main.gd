extends Node3D
## Scene wiring, challenge state, checkpoint logic and lighting.

const RelayDirector = preload("res://game/campaign/director.gd")
var campaign := RelayDirector.new()
const Dispatch = preload("res://game/dispatch/director.gd")
var dispatch := Dispatch.new()
const Escape = preload("res://game/escape/director.gd")
var escape := Escape.new()
var story: Node
var wardrobe: Node
const STORY_ENTRY := "res://game/openstory/director.gd"
const WARDROBE_ENTRY := "res://game/v6_wardrobe.gd"

const Player = preload("res://game/player.gd")
const City = preload("res://game/city.gd")
const HUD = preload("res://game/hud.gd")
const SOUND = preload("res://game/sound.gd")
const WAYFINDER = preload("res://game/wayfinder.gd")

const Echo = preload("res://game/pace_echo.gd")
const FirstSteps = preload("res://game/first_steps.gd")
var lessons := FirstSteps.new()
var settings: CanvasLayer
var _practice_seen := false
var _practice_finished := false
var _was_clean := false
const Windmarks = preload("res://game/windmarks.gd")

var courses: Array = []
var course_index := 0
var route: Dictionary = {}
var splits := PackedFloat32Array()
var previous_splits := PackedFloat32Array()
var medals := PackedFloat32Array()
var found := {}
var windmarks: Node3D
var echo: Node3D
var _atlas_open := false
var _clean_view := false
var _mode_guide := false
var _echo_profile := ""
var _map_timer := 0.0
var _run_labels_timer := 0.0
var _run_last_state := ""
var _pan_time := 0.0
var _checkpoint_look := Vector3.FORWARD
var _show_ghost := true
var _save_ok := true
var city: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var sound: Node
var wayfinder: CanvasLayer
var world: WorldEnvironment
var menu_camera: Camera3D
var phase: String = "menu"
var elapsed: float = 0.0
var best: float = 0.0
var current_gate: int = 0
var checkpoint: Vector3 = Vector3.ZERO
var gates: Array[Vector3] = []
var names: Array[String] = []
var free_run: bool = false
var last_action: String = ""
var _gate_nodes: Array[Node3D] = []
var _gate_lights: Array[OmniLight3D] = []
var _gate_labels: Array[Label3D] = []
var _gate_meshes: Array[MeshInstance3D] = []
var _gate_ring_resource := TorusMesh.new()
var _gate_pole_resource := BoxMesh.new()
var _pulse_mat: StandardMaterial3D
var _dim_mat: StandardMaterial3D
var _passed_mat: StandardMaterial3D
var _total_falls: int = 0
var _ready_for_ticks: bool = false
var _graphics_economy := false
var _reset_guard: float = 0.0
var _save_file := "user://roofline-record.cfg"
var _exit_requested := false

func _ready() -> void:
	get_window().title = "越脊 V6.4 | ROOFLINE"
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(_request_exit)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "--qa-shot" in OS.get_cmdline_user_args():
		_save_file = "user://roofline-qa-record.cfg"
	_setup_inputs()
	_make_environment()
	_gate_ring_resource.inner_radius = 1.90
	_gate_ring_resource.outer_radius = 1.98
	_gate_ring_resource.rings = 36
	_gate_ring_resource.ring_segments = 8
	_gate_pole_resource.size = Vector3(0.048,1.62,0.048)
	_pulse_mat = _emissive(Color("#ffb766"), 2.2)
	_dim_mat = _emissive(Color("#5b8e98"), 0.25)
	_passed_mat = _emissive(Color("#66bdae"), 0.5)
	city = City.new()
	city.name = "RooftopDistrict"
	city.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(city)
	if city.has_method("build"):
		city.call("build")
	if city.get("courses") is Array:
		courses = city.get("courses").duplicate()
	if courses.is_empty():
		var path := [city.get("spawn_point")]
		path.append_array(city.get("route_points"))
		courses = [{"id": "core", "title": "北环原线", "spawn": city.get("spawn_point"), "path": path, "gates": city.get("checkpoint_positions"), "names": city.get("checkpoint_names"), "length": city.get("route_length")}]
	windmarks = Windmarks.new()
	windmarks.name = "Windmarks"
	add_child(windmarks)
	if city.get("pickups") is Array:
		windmarks.call("build", city.get("pickups"))
	echo = Echo.new()
	echo.name = "PaceEcho"
	add_child(echo)
	player = Player.new()
	player.name = "Runner"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.call("respawn", courses[0].spawn)
	menu_camera = Camera3D.new()
	menu_camera.name = "MenuVista"
	menu_camera.fov = 60.0
	menu_camera.near = 0.10
	menu_camera.far = 1000.0
	add_child(menu_camera)

	if player.has_signal("action_performed"):
		player.connect("action_performed", _on_action)
	sound = SOUND.new()
	sound.name = "Soundscape"
	add_child(sound)
	hud = HUD.new()
	hud.name = "Interface"
	add_child(hud)
	hud.connect("start_requested", _start_challenge)
	hud.connect("resume_requested", _resume)
	hud.connect("restart_requested", _restart)
	hud.connect("quit_requested", _request_exit)
	if hud.has_signal("free_requested"):
		hud.connect("free_requested", _start_free)
	if hud.has_signal("menu_requested"):
		hud.connect("menu_requested", _show_menu)
	wayfinder = WAYFINDER.new()
	add_child(wayfinder)
	hud.connect("cycle_requested", _cycle)
	hud.connect("atlas_requested", _toggle_atlas)
	hud.connect("guide_toggled", _toggle_guide)
	hud.connect("mode_guide_closed", _close_mode_guide)
	hud.connect("story_requested", _open_story)
	hud.connect("wardrobe_requested", _open_wardrobe)
	hud.connect("instruments_requested", _toggle_instruments)
	hud.connect("pin_requested", _pin)
	hud.connect("training_requested", _start_training)
	hud.connect("next_lesson_requested", _next_lesson)
	hud.connect("retry_lesson_requested", _retry_lesson)
	hud.connect("skip_lesson_requested", _skip_lesson)
	hud.connect("settings_requested", _open_settings)
	add_child(campaign)
	campaign.setup(self)
	add_child(dispatch)
	dispatch.setup(self)
	add_child(escape)
	escape.setup(self)
	_ready_for_ticks = true
	get_window().focus_exited.connect(_on_focus_lost)
	_show_menu()
	if ResourceLoader.exists("res://game/settings.gd"):
		settings = load("res://game/settings.gd").new()
		settings.name = "Comfort"
		add_child(settings)
		settings.call("setup", self)
	if ResourceLoader.exists(STORY_ENTRY):
		var entry: Script = load(STORY_ENTRY)
		if entry and entry.can_instantiate():
			story = entry.new()
			add_child(story)
			story.call("setup",self)
	if ResourceLoader.exists(WARDROBE_ENTRY):
		var entry: Script = load(WARDROBE_ENTRY)
		if entry and entry.can_instantiate():
			wardrobe = entry.new()
			add_child(wardrobe)
			wardrobe.call("setup",self)

func _exit_tree() -> void:
	# The independent story temporarily detaches the original city. Windows
	# may be closed while it is detached, so release that ownership explicitly.
	if is_instance_valid(city) and city.get_parent()==null: city.free()

func story_active() -> bool:
	return is_instance_valid(story) and bool(story.get("active"))

func wardrobe_active() -> bool:
	return is_instance_valid(wardrobe) and bool(wardrobe.get("active"))

func story_outlook_caption() -> String:
	return ""

func _open_story() -> void:
	if phase!="menu" or _atlas_open or settings_open() or wardrobe_active(): return
	if is_instance_valid(story): story.call("open")

func _open_wardrobe() -> void:
	if phase!="menu" or _atlas_open or settings_open() or story_active(): return
	if is_instance_valid(wardrobe):
		wardrobe.call("open")

func settings_open() -> bool:
	return is_instance_valid(settings) and bool(settings.call("is_open"))

func escape_active() -> bool:
	return is_instance_valid(escape) and escape.active

func dispatch_active() -> bool:
	return is_instance_valid(dispatch) and dispatch.active

func _open_settings() -> void:
	if phase in ["menu", "pause"] and not _atlas_open and is_instance_valid(settings):
		settings.call("open_panel")

func _cycle(delta: int) -> void:
	if phase != "menu" or _atlas_open: return
	_select_course(posmod(course_index + delta, courses.size()))

func _select_course(index: int) -> void:
	course_index = index
	route = courses[course_index]
	gates.assign(route.gates)
	names.assign(route.names)
	current_gate = 0
	free_run = false
	checkpoint = route.spawn
	_checkpoint_look = gates[0] - checkpoint
	# Gold is faster than a steady jog but allows short detours. Silver
	# and bronze leave room for safer bridge choices and checkpoint resets.
	var t := ceilf(float(route.length) / 7.15 + float(gates.size()) * 0.36)
	medals = PackedFloat32Array([t, ceilf(t * 1.30), ceilf(t * 1.72)])
	_load_record()
	# Keep existing gate instances when cycling races or returning from a
	# mode. Only the difference between route sizes needs allocation.
	while _gate_nodes.size() > gates.size():
		var retired := _gate_nodes.pop_back() as Node3D
		retired.hide()
		retired.queue_free()
		_gate_lights.pop_back()
		_gate_meshes.pop_back()
		_gate_labels.pop_back()
	for i in gates.size():
		if i >= _gate_nodes.size():
			_make_gate(gates[i],i)
		else:
			_place_gate(gates[i],i)
	_update_gate_visuals()
	windmarks.hide()
	echo.hide()
	# The paused cover has no gravity. The gameplay spawn's ten-centimetre
	# safety offset is removed here so both shoes rest on the roof.
	player.call("respawn", checkpoint - Vector3.UP * 0.10, _checkpoint_look)
	var pivot: Node3D = player.get("avatar_pivot")
	pivot.show()
	_pan_time = 0.0
	_compose_cover()
	_sync_cover()

func _sync_cover() -> void:
	hud.call("set_course", city, route, course_index, courses.size(), best, medals, found.size(), windmarks.get("points").size())

## Low graphics does not change physics or checkpoint rules.
func apply_graphics_profile(level: int) -> void:
	_graphics_economy = level == 3
	RenderingServer.global_shader_parameter_set(&"roofline_low_spec", _graphics_economy)
	apply_scene_detail_profile()
	if is_instance_valid(city) and city.has_method("set_low_spec"):
		city.call("set_low_spec", _graphics_economy)
	if _graphics_economy and phase == "menu" and is_instance_valid(menu_camera) and not route.is_empty():
		_pan_time = 0.0
		_compose_cover()

func apply_scene_detail_profile() -> void:
	get_tree().call_group(&"roofline_detail_profile", &"set_low_spec", _graphics_economy)

func _compose_cover() -> void:
	# Keep the runner clear of the left text column and put the selected
	# district itself in view, rather than displaying a pre-rendered menu.
	var drift := sin(_pan_time * 0.17)
	var p: Vector3 = route.spawn
	menu_camera.global_position = p + Vector3(-0.87 + 0.22 * drift, 2.02 + 0.13 * drift, 4.57)
	menu_camera.look_at(p + Vector3(-2.50 + 0.40 * drift, 0.89, -17.5))

func _process(delta: float) -> void:
	if campaign.active or dispatch.active or escape.active or story_active() or wardrobe_active(): return
	if _ready_for_ticks and phase == "menu" and not _atlas_open and not _graphics_economy:
		# Modal settings and the reduced-motion setting both hold the cover still.
		if settings_open() or (is_instance_valid(settings) and bool(settings.options.get("reduced_motion", false))):
			return
		_pan_time += delta
		var runner: Node3D = player.get("visual")
		if is_instance_valid(runner):
			runner.call("set_pose", "idle", 0.0, Vector3.ZERO, delta)
		_compose_cover()
	elif _ready_for_ticks and phase == "play":
		if free_run:
			windmarks.call("animate", delta)
		elif current_gate < _gate_meshes.size():
			var t := Time.get_ticks_msec() * 0.004
			_gate_meshes[current_gate].scale = Vector3.ONE * (1.0 + 0.04 * sin(t))
			_gate_labels[current_gate].position.y = 2.60 + 0.08 * sin(t * 0.67)


func _make_environment() -> void:
	world = preload("res://game/visual_atmosphere.gd").install(self)

func _setup_inputs() -> void:
	_bind("forward", [KEY_W, KEY_UP])
	_bind("back", [KEY_S, KEY_DOWN])
	_bind("left", [KEY_A, KEY_LEFT])
	_bind("right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE])
	_bind("sprint", [KEY_SHIFT])
	_bind("crouch", [KEY_CTRL, KEY_C])
	_bind("grab", [KEY_E])
	_bind("view", [KEY_V])
	_bind("restart", [KEY_R])
	_bind("gear", [KEY_G])
	_bind("precision", [KEY_Q])
	_bind("dive", [KEY_F])
	_bind("pause_run", [KEY_ESCAPE])
	_bind("quick-start", [KEY_ENTER, KEY_KP_ENTER])
	_bind("fullscreen", [KEY_F11])
	_bind("mute", [KEY_M])

func _bind(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)

func _request_exit() -> void:
	if _exit_requested: return
	_exit_requested = true
	if is_instance_valid(story): story.call("before_exit")
	get_tree().quit()

func _show_menu() -> void:
	if _mode_guide:
		_mode_guide = false
		hud.call("close_mode_guide")
	if story_active(): story.call("leave")
	if wardrobe_active(): wardrobe.call("close")
	if campaign.active: campaign.leave()
	if dispatch.active: dispatch.leave()
	if escape.active: escape.leave()
	_end_training()
	phase = "menu"
	_atlas_open = false
	menu_camera.make_current()
	_set_paused(true)
	_select_course(course_index)
	hud.call("show_menu")
	hud.call("recommend_training", not _practice_seen, _practice_finished)

func _save_practice(complete: bool) -> void:
	if _practice_seen and (not complete or _practice_finished): return
	var cfg := ConfigFile.new()
	cfg.load(_save_file)
	_practice_seen = true
	_practice_finished = _practice_finished or complete
	cfg.set_value("practice", "seen", true)
	cfg.set_value("practice", "completed", _practice_finished)
	cfg.save(_save_file)

func _start_training() -> void:
	if phase != "menu" or _atlas_open or settings_open(): return
	_save_practice(false)
	lessons.setup(city, course_index)
	_was_clean = _clean_view
	_clean_view = false
	wayfinder.visible = true
	_select_course(0)
	elapsed = 0.0
	_total_falls = 0
	_retry_lesson()

func _end_training() -> void:
	if not lessons.active: return
	lessons.active = false
	_clean_view = _was_clean
	wayfinder.visible = not _clean_view
	course_index = lessons.return_course
	hud.call("set_training", false)

func _retry_lesson() -> void:
	if not lessons.active: return
	lessons.reset_attempt()
	current_gate = mini(lessons.step, 1)
	checkpoint = lessons.stations[lessons.step]
	_checkpoint_look = Vector3.FORWARD
	player.call("respawn", checkpoint, _checkpoint_look)
	_resume()

func _skip_lesson() -> void:
	if not lessons.active or phase != "play": return
	if lessons.step == FirstSteps.TITLES.size() - 1:
		_show_menu()
		return
	_next_lesson()

func _next_lesson() -> void:
	if not lessons.active: return
	if lessons.step == FirstSteps.TITLES.size() - 1:
		_end_training()
		_select_course(course_index)
		_start_challenge()
		return
	lessons.step += 1
	lessons.retry_count = 0
	_retry_lesson()

func _training_tick(dt: float) -> void:
	var result := lessons.update(player, dt)
	if result == "retry":
		_respawn(true)
		return
	if result == "pass":
		var final := lessons.step == FirstSteps.TITLES.size() - 1
		lessons.mastered |= 1 << lessons.step
		lessons.next_pending = true
		var done := 0
		for i in range(FirstSteps.TITLES.size()):
			if lessons.mastered & (1 << i): done += 1
		if final: _save_practice(done == FirstSteps.TITLES.size())
		sound.call("play_event", "checkpoint")
		phase = "lesson_done"
		_set_paused(true)
		hud.call("show_lesson_done", lessons.step, FirstSteps.TITLES.size(), FirstSteps.TITLES[lessons.step], FirstSteps.NOTES[lessons.step], done)
		return
	var speed: float = player.call("get_speed")
	var posture: String = player.call("get_state_label")
	sound.call("update_motion", speed, player.is_on_floor(), posture, dt)
	var target := lessons.aims[lessons.step]
	wayfinder.call("update_target", true, target + Vector3.UP * (2.5 if lessons.step < 2 else 0.32))
	hud.call("update_training", lessons.step, FirstSteps.TITLES.size(), FirstSteps.TITLES[lessons.step], lessons.current_hint(player), speed, posture, player.call("is_first_person"))

func _start_challenge() -> void:
	_save_practice(false)
	free_run = false
	phase = "ready"
	_reset_course()
	_resume()

func _start_free() -> void:
	_save_practice(false)
	free_run = true
	phase = "ready"
	_reset_course()
	_resume()

func _restart() -> void:
	if lessons.active:
		_retry_lesson()
		return
	if phase == "finish":
		_start_challenge()
		return
	_reset_course()
	_resume()

func _reset_course() -> void:
	_run_labels_timer = 0.0
	_run_last_state = ""
	current_gate = 0
	elapsed = 0.0
	_total_falls = 0
	last_action = ""
	_reset_guard = 0.0
	splits = PackedFloat32Array()
	checkpoint = route.spawn
	_checkpoint_look = gates[0] - checkpoint
	player.call("respawn", checkpoint, _checkpoint_look)
	if _echo_profile != _save_file:
		_load_record()
	echo.call("begin", player)
	windmarks.call("reset", found, checkpoint)
	_update_gate_visuals()

func _resume() -> void:
	var was_finish := phase == "finish"
	phase = "play"
	_atlas_open = false
	var run_camera = player.get("camera")
	if run_camera is Camera3D:
		run_camera.make_current()
	var pivot: Node3D = player.get("avatar_pivot")
	pivot.visible = not bool(player.call("is_first_person"))
	if was_finish:
		free_run = true
		windmarks.call("reset", found, checkpoint)
		echo.hide()
	_update_gate_visuals()
	windmarks.visible = free_run
	_set_paused(false)
	hud.call("set_free_mode", free_run)
	hud.call("show_play")
	hud.call("set_training", lessons.active)
	hud.get("hud").visible = not _clean_view
	_sync_map()

func _pin(index: int) -> void:
	if not _atlas_open or not free_run or found.has(index): return
	if index < 0 or index >= windmarks.get("points").size(): return
	windmarks.set("selected", index)
	_sync_map()
	_toggle_atlas()
	hud.call("notify", "已标记风标 %02d" % (index + 1))

func _open_mode_guide() -> void:
	_mode_guide = true
	phase = "guide"
	_set_paused(true)
	hud.call("show_mode_guide")

func _close_mode_guide() -> void:
	if not _mode_guide: return
	_mode_guide = false
	hud.call("close_mode_guide")
	phase = "play"
	_set_paused(false)

func _toggle_guide(opened: bool) -> void:
	if opened and phase == "play":
		phase = "guide"
		_set_paused(true)
	elif not opened and phase == "guide":
		phase = "play"
		_set_paused(false)

func _toggle_instruments() -> void:
	if phase != "play" or lessons.active: return
	_clean_view = not _clean_view
	hud.get("hud").visible = not _clean_view
	wayfinder.visible = not _clean_view
	_update_gate_visuals()

func _toggle_atlas() -> void:
	if lessons.active or not _ready_for_ticks or not phase in ["play", "menu", "atlas"]: return
	_atlas_open = not _atlas_open
	if _atlas_open:
		if phase == "play":
			phase = "atlas"
			_set_paused(true)
		_sync_map()
		hud.call("set_atlas", true)
	else:
		hud.call("set_atlas", false)
		if phase == "atlas":
			phase = "play"
			_set_paused(false)

func _sync_map() -> void:
	var pos := player.global_position
	var district := str(city.call("district_name", pos)) if city.has_method("district_name") else "中央街区"
	var pin := int(windmarks.get("selected")) if free_run else -1
	hud.call("sync_map", pos, float(player.get("yaw")), current_gate, free_run, found, pin, district, _atlas_open)


func _on_focus_lost() -> void:
	# A tab switch should not spend contract time or leave the runner
	# walking off a ledge while the window isn't receiving input.
	if not _ready_for_ticks: return
	if story_active() and story.has_method("focus_lost_on_journey") and story.call("focus_lost_on_journey"): return
	if phase != "play": return
	if story_active():
		story.call("pause_game")
	elif campaign.active:
		campaign.pause_game()
	elif escape.active:
		escape.pause_game()
	elif dispatch.active and dispatch.has_method("pause_game"):
		dispatch.call("pause_game")
	elif not dispatch.active:
		_pause_city()

func _pause_city() -> void:
	phase = "pause"
	_set_paused(true)
	var delta := NAN
	var checked_count := current_gate
	var checked_total := gates.size()
	if free_run:
		checked_count = found.size()
		checked_total = windmarks.get("points").size()
	elif current_gate > 0 and previous_splits.size() >= current_gate and splits.size() >= current_gate:
		delta = splits[current_gate-1] - previous_splits[current_gate-1]
	hud.call("show_pause", checked_count, checked_total, elapsed, _total_falls, delta)

func _set_paused(value: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = value
	if value and is_instance_valid(wayfinder):
		wayfinder.call("update_target", false, Vector3.ZERO)
	if is_instance_valid(sound) and sound.has_method("set_playing"):
		sound.call("set_playing", not value)

func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_ticks or settings_open() or phase == "lesson_done":
		return
	if _mode_guide:
		return
	if (dispatch.active or campaign.active or escape.active) and phase == "play":
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_F1 or event.physical_keycode == KEY_F1):
			_open_mode_guide()
			get_viewport().set_input_as_handled()
			return
	if story_active():
		story.call("key",event)
		return
	if wardrobe_active(): return
	if escape.active:
		escape.key(event)
		return
	if dispatch.active:
		dispatch.key(event)
		return
	if campaign.active:
		campaign.key(event)
		return
	if _atlas_open and event.is_action_pressed("pause_run", false):
		_toggle_atlas()
		get_viewport().set_input_as_handled()
	elif _atlas_open or phase == "guide":
		return
	elif event.is_action_pressed("gear", false) and phase == "play" and not free_run and not lessons.active:
		var has_record: bool = echo.get("best_samples").size() > 1
		if has_record:
			_show_ghost = not _show_ghost
			echo.set("enabled", _show_ghost)
		hud.call("notify", ("最佳残影已开启" if _show_ghost else "最佳残影已关闭") if has_record else "完成一次计时，留下自己的最佳残影")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("fullscreen", false):
		if DisplayServer.get_name() != "headless":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("mute", false):
		var bus := AudioServer.get_bus_index("Master")
		var muted := not AudioServer.is_bus_mute(bus)
		AudioServer.set_bus_mute(bus, muted)
		hud.call("notify", "静音" if muted else "声音已开启")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_run", false):
		if phase == "play":
			_pause_city()
		elif phase == "pause" or phase == "finish":
			_resume()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick-start", false) and phase == "menu":
		_start_challenge()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart", false) and phase == "play":
		_respawn(false)
		get_viewport().set_input_as_handled()

func _physics_process(dt: float) -> void:
	if not _ready_for_ticks or phase != "play": return
	if story_active():
		story.call("tick",dt)
		return
	if escape.active:
		escape.tick(dt)
		return
	if dispatch.active:
		dispatch.tick(dt)
		return
	if campaign.active:
		campaign.tick(dt)
		return
	if lessons.active:
		_training_tick(dt)
		return
	_reset_guard = maxf(0.0, _reset_guard - dt)
	if not free_run:
		elapsed += dt
		echo.call("advance", elapsed, dt, player)
	if player.global_position.y < -18.0 and _reset_guard <= 0.0:
		_respawn(true)
	if free_run:
		var taken := int(windmarks.call("collect", player.global_position, found))
		if taken >= 0:
			checkpoint = windmarks.get("points")[taken] + Vector3.UP * 0.12
			_checkpoint_look = _target_position() - checkpoint
			_save_record()
			sound.call("play_event", "collect")
			var message := "全部风标已收集" if found.size() == windmarks.get("points").size() else "收集风标 %02d   /   %02d" % [found.size(), windmarks.get("points").size()]
			hud.call("notify", message if _save_ok else "风标已收集，未能写入本机")
	elif current_gate < gates.size():
		var disp := player.global_position - gates[current_gate]
		if absf(disp.y) <= 2.5 and Vector2(disp.x, disp.z).length() < 2.5:
			_reach_gate()
			if phase == "finish": return
	var speed: float = float(player.call("get_speed"))
	var player_state: String = str(player.call("get_state_label"))
	sound.call("update_motion", speed, player.is_on_floor(), player_state, dt)
	var pos := _target_position()
	var pin := int(windmarks.get("selected")) if free_run else -1
	# Keep mechanics and action hints at full physics cadence. Clock glyphs
	# and fixed-format labels don't need 60 layout changes a second.
	_run_labels_timer -= dt
	if _run_labels_timer <= 0.000001 or _run_last_state != player_state:
		_run_labels_timer = 1.0 / 30.0
		_run_last_state = player_state
		var distance := player.global_position.distance_to(pos)
		var dest := ("风标 %02d" % (pin + 1) if pin >= 0 else "探遍全城") if free_run else _gate_name(current_gate)
		var total := int(windmarks.get("points").size()) if free_run else gates.size()
		var score := found.size() if free_run else current_gate
		hud.call("update_run", elapsed, best, score, total, dest, distance, speed, player_state, bool(player.call("is_first_person")))
	var beacon := (pin >= 0) if free_run else current_gate < gates.size()
	wayfinder.call("update_target", beacon, pos + Vector3.UP * (1.8 if free_run else 2.6), free_run)
	if not free_run and current_gate < _gate_lights.size():
		_gate_lights[current_gate].light_energy = 1.28 + 0.32 * sin(Time.get_ticks_msec() * 0.005)
	_map_timer -= dt
	if _map_timer <= 0.0:
		_map_timer = 0.06
		_sync_map()

func _target_position() -> Vector3:
	if not free_run and current_gate < gates.size(): return gates[current_gate]
	var pin := int(windmarks.get("selected"))
	if free_run and pin >= 0: return windmarks.get("points")[pin]
	return player.global_position

func _respawn(fell: bool) -> void:
	if story_active() and story.has_method("recover"):
		story.call("recover",fell)
		return
	if escape.active:
		escape.recover(fell)
		return
	if dispatch.active:
		dispatch.recover(fell)
		return
	if campaign.active:
		campaign.recover(fell)
		return
	_reset_guard = 0.45
	player.call("respawn", checkpoint, _checkpoint_look)
	if lessons.active:
		lessons.reset_attempt()
		lessons.retry_count += 1
		_total_falls += 1
		_guidance()
		hud.call("notify", "重新试一次。起点已经对准练习目标。")
		sound.call("play_event", "respawn")
		return
	if fell:
		_total_falls += 1
		_guidance()
		hud.call("notify", "坠落 · 已返回检查点")
	else:
		hud.call("notify", "已返回检查点")
	sound.call("play_event","respawn")

func _reach_gate() -> void:
	if current_gate >= gates.size() or free_run: return
	checkpoint = gates[current_gate]
	splits.append(elapsed)
	var difference := ""
	if previous_splits.size() > current_gate:
		var delta := elapsed - previous_splits[current_gate]
		difference = ("   /   快 %.2f s" % absf(delta)) if delta < 0.0 else "   /   慢 %.2f s" % delta
	current_gate += 1
	_update_gate_visuals()
	sound.call("play_event", "checkpoint")
	if current_gate >= gates.size():
		var pb := best <= 0.0 or elapsed < best
		if pb:
			best = elapsed
			previous_splits = splits.duplicate()
			_save_record()
			echo.call("save_best", elapsed)
		echo.hide()
		phase = "finish"
		_set_paused(true)
		_sync_cover()
		hud.call("show_finish", elapsed, best, _total_falls, pb, _save_ok)
	else:
		_checkpoint_look = gates[current_gate] - checkpoint
		hud.call("notify", "检查点 %02d / %02d" % [current_gate, gates.size()] + difference)


func _on_action(label: String) -> void:
	last_action = label
	if is_instance_valid(sound) and sound.has_method("play_event"):
		sound.call("play_event", label)

func _gate_name(index: int) -> String:
	if index < names.size():
		return names[index]
	return "检查点 %02d" % (index + 1)

func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.42
	return m

func _make_gate(point: Vector3, index: int) -> void:
	var node := Node3D.new()
	node.name = "Gate%02d" % (index + 1)
	add_child(node)
	var ring := MeshInstance3D.new()
	ring.mesh = _gate_ring_resource
	ring.position.y = 0.010
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ring)
	for side in [-1.0, 1.0]:
		var pole := MeshInstance3D.new()
		pole.mesh = _gate_pole_resource
		pole.position = Vector3(float(side) * 1.90, 0.81, 0.0)
		pole.material_override = _dim_mat
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(pole)
	var light := OmniLight3D.new()
	light.position.y = 1.45
	light.light_color = Color("#ffc580")
	light.omni_range = 6.2
	light.light_energy = 0.0
	node.add_child(light)
	var label := Label3D.new()
	var font = load("res://assets/ui-font.otf")
	if font is Font:
		label.font = font
	label.modulate = Color("#ffe8c1")
	label.outline_size = 7
	label.font_size = 42
	label.pixel_size = 0.0062
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.double_sided = true
	label.position = Vector3(0.0, 2.6, 0.0)
	node.add_child(label)
	_gate_nodes.append(node)
	_gate_meshes.append(ring)
	_gate_lights.append(light)
	_gate_labels.append(label)
	_place_gate(point,index)

func _place_gate(point: Vector3,index: int) -> void:
	var node := _gate_nodes[index]
	node.position=point
	var prior: Vector3=gates[index-1] if index>0 else route.spawn
	var aim := point-prior
	node.rotation.y=atan2(-aim.x,-aim.z)
	_gate_meshes[index].scale=Vector3.ONE
	_gate_labels[index].position.y=2.6
	_gate_labels[index].text="%02d    %s" % [index+1,_gate_name(index)]

func _update_gate_visuals() -> void:
	for i in range(_gate_nodes.size()):
		var active := i == current_gate
		_gate_nodes[i].visible = phase != "menu" and not free_run and i >= current_gate and i < current_gate + 2
		if lessons.active:
			_gate_nodes[i].visible = lessons.step < 2 and active
		for j in [1, 2]:
			var pole := _gate_nodes[i].get_child(j) as MeshInstance3D
			pole.material_override = _pulse_mat if active else _dim_mat
		_gate_labels[i].visible = active and not _clean_view
		_gate_lights[i].light_energy = 1.45 if active else 0.0
		_gate_meshes[i].material_override = _pulse_mat if active else (_passed_mat if i < current_gate else _dim_mat)

	_guidance()

func _guidance() -> void:
	if city.has_method("set_guidance"):
		var active := phase != "menu" and not free_run and not _clean_view and (not lessons.active or lessons.step < 2)
		var leg := {"spawn":route.spawn, "gates":route.gates.slice(0,2)} if lessons.active else route
		var retries := maxi(_total_falls, lessons.retry_count) if lessons.active else _total_falls
		city.call("set_guidance", leg, current_gate, active, retries)

func _record_section() -> String:
	return "time_trial" if course_index == 0 else "trial_" + str(route.id)

func _load_record() -> void:
	var cfg := ConfigFile.new()
	var section := _record_section()
	best = 0.0
	previous_splits = PackedFloat32Array()
	found.clear()
	_practice_seen = false
	_practice_finished = false
	if cfg.load(_save_file) == OK:
		_practice_seen = bool(cfg.get_value("practice", "seen", false))
		_practice_finished = bool(cfg.get_value("practice", "completed", false))
		best = maxf(0.0, float(cfg.get_value(section, "best_seconds", 0.0)))
		var saved: Variant = cfg.get_value(section, "gate_times", PackedFloat32Array())
		if saved is PackedFloat32Array and saved.size() == gates.size():
			previous_splits = saved
		for i in range(windmarks.get("points").size()):
			if cfg.get_value("exploration", "windmark_%02d" % i, false):
				found[i] = true
	_echo_profile = _save_file
	echo.call("prepare", _save_file.get_basename() + "-" + str(route.id) + ".echo", best)

func _save_record() -> void:
	var cfg := ConfigFile.new()
	cfg.load(_save_file)
	cfg.set_value(_record_section(), "best_seconds", best)
	cfg.set_value(_record_section(), "gate_times", previous_splits)
	for i in found:
		cfg.set_value("exploration", "windmark_%02d" % i, true)
	_save_ok = cfg.save(_save_file) == OK
