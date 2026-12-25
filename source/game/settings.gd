extends CanvasLayer
## Modal, keyboard- and mouse-accessible preferences. A separate config file
## keeps best times and collectibles untouched when resetting or cancelling.
const Keys = preload("res://game/keybindings.gd")
const Graphics = preload("res://game/graphics_profile.gd")
const FONT = preload("res://assets/ui-font.otf")
const DEFAULTS := {
	"sensitivity": 1.0, "fov": 77, "toggle_sprint": true,
	"reduced_motion": false, "volume": 100,
	"quality": 2, "preset": 0, "shadows": true, "rain_particles": true, "birds": true,
	"window_mode": 0, "vsync": true, "frame_limit": 0, "res_scale": 0,
}
const FIELDS := ["sensitivity", "fov", "toggle_sprint", "reduced_motion", "volume",
	"quality", "preset", "shadows", "rain_particles", "birds",
	"window_mode", "vsync", "frame_limit", "res_scale"]
const DISPLAY_FIRST := 10
const TITLES := ["鼠标灵敏度", "第一人称视野", "冲刺方式", "减弱镜头晃动", "主音量",
	"画质", "天色", "动态阴影", "雨丝", "城市飞鸟", "显示模式", "垂直同步", "帧率上限", "3D 分辨率"]
const HELP := [
	"降低灵敏度可精细转向，调高后能更快环顾屋顶。",
	"视野越宽，看见的两侧越多；只影响第一人称。",
	"切换模式下，点按 %s 开启疾跑，再按一次恢复普通行走。",
	"减少跑动时的镜头起伏、侧倾与视野变化。",
	"主音量影响全部声音。M 键可随时静音或恢复。",
	"帧率不稳？按 F8 试用核显优先。仅对 3D 画面降分辨率，界面文字保持清晰。",
	"切换天空和光照。返回游戏后也可以用 F6 切换。",
	"关闭动态阴影可减轻显卡负担，不影响屋顶碰撞。",
	"仅在夜雨天色下显示雨丝，关闭后仍保留夜景。",
	"关闭天空中的鸟群以减少画面干扰。",
	"窗口下偶有卡顿可试用独占全屏。F11 快速切换，系统可能改用普通全屏。",
	"建议先开启同步。关闭后输入延迟可能更低，但画面可能撕裂。",
	"可变刷新率屏幕可选 VRR，限在屏幕刷新率下方 3 帧。普通屏幕建议开启同步、不额外限帧。",
	"缩放时精简镜头光晕和薄雾，不影响界面清晰度。帧时间偏高时，可以先试 80%。",
]
const OPTIONS := {
	"quality": ["流畅", "均衡", "精细", "核显优先"],
	"preset": ["暮金", "晴空", "夜雨"],
	"toggle_sprint": ["按住", "切换"],
	"window_mode": ["窗口", "无边框全屏", "独占全屏"],
	"frame_limit": ["不额外限帧", "VRR   /   屏幕 − 3", "60 FPS", "72 FPS", "90 FPS", "100 FPS", "120 FPS", "144 FPS", "165 FPS", "180 FPS", "200 FPS", "240 FPS", "360 FPS"],
	"res_scale": ["100%   /   原生", "90%", "80%", "75%", "67%", "50%"],
}
const RANGES := {"sensitivity": [0.35, 2.0, 0.05], "fov": [65, 95, 1], "volume": [0, 100, 5]}
const AMBER := Color("ffc276")
const PAPER := Color("f1eee2")
const MINT := Color("82e5d0")
const SILVER := Color("b0c7c6")
const INK := Color("0d1b20")
const LINE := Color("375053")
const PANEL_W := 988.0
const PANEL_H := 556.0
const ROW_W := 446.0
const ROW_H := 51.0
const BUTTONS := ["恢复默认", "取消   /   ESC", "保存并返回   /   ENTER"]

var options: Dictionary = DEFAULTS.duplicate()
var keys: Array = Keys.DEFAULTS.duplicate()
var _prior_keys: Array = []
var _disk_keys: Array = []
var _key_page := false
var _display_page := false
var _key_index := 0
var _listen := false
var _notice := ""
const KEY_TAB_RECT := Rect2(198, 44, 155, 40)
const DISPLAY_TAB_RECT := Rect2(363, 44, 155, 40)
const QUICK_RECT := Rect2(268, 477, 232, 49)
var graphics := Graphics.new()
var _temporary_quality := false
var _return_quality := 2
var _stats: CanvasLayer
var _stats_line: Label
var _stats_after := 0
var _meter: Graphics.FrameMeter
var _previous := {}
var _host: Node
var _capture := Control.new()
var _panel := Control.new()
var _index := 0
var _dragging := -1
var _old_phase := ""
var _old_focus: Control
var _path := "user://roofline-comfort.cfg"
var _applying := false
var _save_error := false
var _upgrade_pending := false
var _last_saved := {}
var _open := false

func _ready() -> void:
	layer = 48
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_capture.name = "ModalBackdrop"
	_capture.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_capture)
	_capture.draw.connect(_backdrop)
	_panel.name = "Preferences"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.focus_mode = Control.FOCUS_ALL
	_capture.add_child(_panel)
	_panel.draw.connect(_paint)
	_panel.gui_input.connect(_interact)
	get_viewport().size_changed.connect(_resize)
	get_window().focus_exited.connect(graphics.reset_sample)
	get_window().focus_entered.connect(graphics.reset_sample)
	get_window().focus_entered.connect(_clear_meter)
	get_window().focus_exited.connect(_clear_meter)
	_resize()
	hide()

func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_record_frame):
		RenderingServer.frame_post_draw.disconnect(_record_frame)
	graphics.release()

func _clear_meter() -> void:
	if _meter != null:
		_meter.clear()
		_stats_after = 0

func _record_frame() -> void:
	_meter.sample(Time.get_ticks_usec())

func _process(_delta: float) -> void:
	graphics.check_screen()
	if is_instance_valid(_stats) and _stats.visible and Time.get_ticks_msec() >= _stats_after:
		_update_stats()
	if graphics.level != Graphics.IGPU: return
	if get_tree().paused or _host.get("phase") != "play" or not get_window().has_focus():
		graphics.suspend()
		return
	graphics.sample_frame()

func _update_polling() -> void:
	var needed: bool = graphics.level == Graphics.IGPU or options.frame_limit == 1 or (is_instance_valid(_stats) and _stats.visible)
	set_process(needed and DisplayServer.get_name() != "headless")

func _toggle_stats() -> void:
	# No monitor nodes or sampling cost on discrete GPUs until requested.
	if not is_instance_valid(_stats):
		_meter = Graphics.FrameMeter.new()
		_stats = CanvasLayer.new()
		_stats.layer = 49
		_stats.name = "PerformanceStrip"
		_stats.hide()
		add_child(_stats)
		_stats_line = Label.new()
		_stats_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stats_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_stats_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_line.add_theme_font_override("font", FONT)
		_stats_line.add_theme_font_size_override("font_size", 13)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("0d1b20e8")
		bg.set_corner_radius_all(4)
		_stats_line.add_theme_stylebox_override("normal", bg)
		_stats.add_child(_stats_line)
		_stats_line.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_stats_line.size = Vector2(618,23)
		_stats_line.position = Vector2((get_viewport().get_visible_rect().size.x - 618) * 0.5, 2)
	_stats.visible = not _stats.visible
	if _stats.visible:
		_meter.clear()
		RenderingServer.frame_post_draw.connect(_record_frame)
		_update_stats()
	else:
		RenderingServer.frame_post_draw.disconnect(_record_frame)
	_update_polling()

func _hz_text() -> String:
	var hz := graphics.monitor_hz()
	return "%.1f Hz" % hz if hz > 0.0 else "Hz 未知"

func _update_stats() -> void:
	var sample := _meter.read()
	var timing := "绘制 FPS   /   采样中"
	var color := MINT
	if not sample.is_empty():
		timing = "绘制 %d FPS   /   均值 %.1f   P95 %.1f   峰值 %.1f ms" % [
			roundi(sample.fps), sample.average, sample.p95, sample.worst]
		if sample.p95 > sample.average*1.5 or sample.average > 28.: color = AMBER
	_stats_line.add_theme_color_override("font_color", color)
	_stats_line.text = "%s   /   屏幕 %s   /   3D %d×%d   /   F3" % [
		timing, _hz_text(), graphics.target.x, graphics.target.y]
	_stats_after = Time.get_ticks_msec() + 500

func _resize() -> void:
	graphics.resize()
	var viewport_size := get_viewport().get_visible_rect().size
	var f := minf(viewport_size.x / 1110.0, viewport_size.y / 651.0)
	_capture.size = viewport_size
	_panel.scale = Vector2.ONE * f
	_panel.size = Vector2(PANEL_W, PANEL_H)
	_panel.position = (viewport_size - _panel.size * f) * 0.5
	_capture.queue_redraw()
	_panel.queue_redraw()

func setup(host: Node) -> void:
	_host = host
	var profile := str(host.get("_save_file"))
	if profile.begins_with("user://") and profile != "user://roofline-record.cfg":
		_path = profile.get_basename() + "-comfort.cfg"
	var world: Node = _host.get("world")
	if world.has_signal("preset_changed"):
		world.connect("preset_changed", _weather_changed)
	_load_options()

func _load_options() -> void:
	var file := ConfigFile.new()
	options = DEFAULTS.duplicate()
	keys = Keys.DEFAULTS.duplicate()
	_upgrade_pending = false
	var loaded := file.load(_path) == OK
	if loaded:
		var modern: bool = file.get_value("controls", "revision", 0) == 4
		_upgrade_pending = not modern
		if modern:
			var raw: Variant = file.get_value("controls", "positions", [])
			keys = Keys.from_profile(raw)
			_upgrade_pending = not raw is Array or raw != keys
		for key in FIELDS:
			# V3 wrote "false" automatically even before a player had made a
			# choice. V4 starts in tap-to-run mode for these profiles too.
			if not modern and key == "toggle_sprint": continue
			var value: Variant = file.get_value("comfort", key, DEFAULTS[key])
			if DEFAULTS[key] is bool:
				if value is bool: options[key] = value
			elif (value is int or value is float) and is_finite(float(value)):
				if RANGES.has(key):
					var r: Array = RANGES[key]
					var clean := snappedf(clampf(float(value), r[0], r[1]), r[2])
					options[key] = clean if key == "sensitivity" else int(clean)
				else:
					options[key] = clampi(int(value), 0, OPTIONS[key].size() - 1)
	elif Graphics.recommend_igpu():
		# First run only. Never override a V4 player's profile by guessing.
		options.quality = Graphics.IGPU
	_last_saved = options.duplicate()
	_temporary_quality = "--low-spec" in OS.get_cmdline_user_args() and options.quality != Graphics.IGPU
	if _temporary_quality:
		options.quality = Graphics.IGPU
	_disk_keys = keys.duplicate()
	Keys.install(keys)
	_apply()
	_refresh_hints()

func _refresh_hints() -> void:
	# The cover is built before settings load. Also refresh it after edits
	# so the player does not need to start a run to see new key prompts.
	var ui: Node = _host.get("hud")
	if is_instance_valid(ui) and ui.has_method("refresh_key_help"):
		ui.call("refresh_key_help")
	var campaign: Node = _host.get("campaign")
	if is_instance_valid(campaign) and campaign.has_method("refresh_key_help"):
		campaign.call("refresh_key_help")

func _store(explicit := false) -> bool:
	# F6 also saves weather. It must not commit a temporary launch override.
	var to_disk := options.duplicate()
	if _temporary_quality and not explicit:
		to_disk.quality = _last_saved.quality
	if _last_saved == to_disk and _disk_keys == keys and not _save_error and not _upgrade_pending and (not explicit or FileAccess.file_exists(_path)):
		if explicit: _temporary_quality = false
		return true
	var file := ConfigFile.new()
	for key in FIELDS:
		file.set_value("comfort", key, to_disk[key])
	file.set_value("controls", "revision", 4)
	file.set_value("controls", "positions", keys)
	_save_error = file.save(_path) != OK
	if not _save_error:
		_upgrade_pending = false
		_disk_keys = keys.duplicate()
		_last_saved = to_disk
		if explicit: _temporary_quality = false
	return not _save_error

func _weather_changed(n: int) -> void:
	if _applying: return
	options.preset = clampi(n, 0, 2)
	if not _open:
		_store()
	_panel.queue_redraw()

func _apply(key: String = "") -> void:
	_applying = true
	if key in ["", "sensitivity", "fov", "toggle_sprint", "reduced_motion"]:
		var player: Node = _host.get("player")
		if player.has_method("set_comfort"):
			player.call("set_comfort", options)
		var lighting: Node = _host.get("world")
		if lighting and lighting.has_method("set_reduced_motion"): lighting.call("set_reduced_motion",bool(options.reduced_motion))
	if key in ["", "volume"]:
		var volume := float(options.volume) / 100.0
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(maxf(0.00001, volume)))
	if key in ["", "quality", "preset", "shadows", "rain_particles", "birds"]:
		var world: Node = _host.get("world")
		var low: bool = options.quality == Graphics.IGPU
		if int(world.get("preset")) != options.preset:
			world.call("apply_preset", int(options.preset))
		if world.has_method("set_effects"):
			world.call("set_effects", int(options.quality), not low and bool(options.rain_particles), not low and bool(options.birds), not low and bool(options.shadows))
			# Also honour the low-spec cap with V4-compatible sky extensions
			# that clamp any unknown quality to the highest level.
			if low and world is WorldEnvironment:
				world.environment.glow_enabled = false
		if key in ["", "quality"]:
			graphics.apply(get_window(), int(options.quality))
			_update_polling()
			if _host.has_method("apply_graphics_profile"):
				_host.call("apply_graphics_profile", int(options.quality))
			else:
				var city: Node = _host.get("city")
				if is_instance_valid(city) and city.has_method("set_low_spec"):
					city.call("set_low_spec", low)
	if key in ["", "window_mode", "vsync", "frame_limit", "res_scale"]:
		graphics.update_display(options)
		var cinema: Node = _host.get("world").get("cinema")
		if is_instance_valid(cinema) and cinema.has_method("set_scaled_target"):
			cinema.call("set_scaled_target", int(options.res_scale) != 0)
		_update_polling()
	_applying = false
	_panel.queue_redraw()

func is_open() -> bool:
	return _open

func open_panel() -> void:
	if _open or not is_instance_valid(_host): return
	var ui: Node = _host.get("hud")
	if bool(_host.get("_atlas_open")) or bool(ui.get("help_visible")): return
	_old_phase = str(_host.get("phase"))
	if _old_phase not in ["play", "menu", "pause", "finish"]: return
	_old_focus = get_viewport().gui_get_focus_owner()
	_previous = options.duplicate()
	_return_quality = int(_last_saved.quality) if _temporary_quality else 2
	_prior_keys = keys.duplicate()
	_key_page = false
	_display_page = false
	_key_index = 0
	_listen = false
	_notice = ""
	_dragging = -1
	_index = 0
	_open = true
	_host.set("phase", "settings")
	if _old_phase == "play":
		_host.call("_set_paused", true)
	_resize()
	show()
	_panel.grab_focus()

func close_panel(save: bool) -> void:
	if not _open: return
	_dragging = -1
	_listen = false
	if save:
		if keys != _prior_keys:
			Keys.install(keys)
		_store(true)
		_refresh_hints()
	else:
		keys = _prior_keys.duplicate()
		options = _previous.duplicate()
		_apply()
	_open = false
	hide()
	_panel.release_focus()
	_host.set("phase", _old_phase)
	if _old_phase == "play":
		_host.call("_set_paused", false)
	elif is_instance_valid(_old_focus) and _old_focus.is_visible_in_tree():
		_old_focus.grab_focus()
	if save and _save_error:
		_host.get("hud").call("notify", "设置已生效，本次无法写入本机")

func _reset() -> void:
	if _open and _key_page:
		_listen = false
		keys = Keys.DEFAULTS.duplicate()
		_notice = "已恢复默认键位，按 Enter 保存。"
		_panel.queue_redraw()
		return
	options = DEFAULTS.duplicate()
	if Graphics.recommend_igpu(): options.quality = Graphics.IGPU
	_apply()

func _quick_graphics(entering := false) -> void:
	_key_page = false
	_display_page = false
	_dragging = -1
	_index = 5
	if options.quality != Graphics.IGPU:
		_return_quality = int(options.quality)
		options.quality = Graphics.IGPU
	elif not entering:
		options.quality = _return_quality
	_apply("quality")

func _switch_page(display := false) -> void:
	_key_page = false if display else not _key_page
	_display_page = not _display_page if display else false
	_index = DISPLAY_FIRST if _display_page else 0
	_dragging = -1
	_listen = false
	_notice = ""
	_panel.queue_redraw()

func _bind_key(code: int) -> void:
	if code == KEY_ESCAPE:
		_listen = false
		_notice = "已取消本次改键。"
	elif not Keys.permitted(code):
		_notice = "该键已保留。请改用字母、数字、方向键、Shift、Ctrl 或空格。"
	else:
		var occupied := keys.find(code)
		var original: int = keys[_key_index]
		if occupied >= 0 and occupied != _key_index:
			keys[occupied] = original
			_notice = "已交换：%s  %s     /     %s  %s" % [
				Keys.LABELS[_key_index], Keys.label(code), Keys.LABELS[occupied], Keys.label(original)]
		else:
			_notice = "%s   →   %s" % [Keys.LABELS[_key_index], Keys.label(code)]
		keys[_key_index] = code
		_listen = false
	_panel.queue_redraw()

func _begin_binding(index: int) -> void:
	_key_index = index
	_notice = ""
	_listen = true
	_panel.queue_redraw()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey: return
	var k: Key = event.keycode if event.keycode else event.physical_keycode
	if _open and _key_page and _listen:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			var physical: int = event.physical_keycode if event.physical_keycode else k
			_bind_key(physical)
		return
	if k == KEY_F11 and not event.alt_pressed and event.pressed and not event.echo:
		# F11 has one owner in city, relay, courier and escape. Avoid entering
		# borderless mode again when the user wants to leave exclusive mode.
		if DisplayServer.get_name() != "headless":
			options.window_mode = 0 if graphics.window_index() != 0 else 1
			_apply("window_mode")
		get_viewport().set_input_as_handled()
		return
	if k == KEY_F4 and not event.alt_pressed and event.pressed and not event.echo:
		if _open: close_panel(true)
		elif is_instance_valid(_host) and _host.call("story_active"):
			var director: Node = _host.get("story")
			if is_instance_valid(director) and director.has_method("open_settings"): director.call("open_settings")
		else: open_panel()
		get_viewport().set_input_as_handled()
		return
	if k == KEY_F3 and event.pressed and not event.echo:
		_toggle_stats()
		get_viewport().set_input_as_handled()
		return
	if k == KEY_F8 and event.pressed and not event.echo:
		var entering := not _open
		if entering: open_panel()
		if _open:
			_quick_graphics(entering)
			get_viewport().set_input_as_handled()
		return
	if not _open: return
	get_viewport().set_input_as_handled()
	if not event.pressed: return
	if event.echo and k not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]: return
	if k == KEY_ESCAPE:
		close_panel(false)
	elif k in [KEY_ENTER, KEY_KP_ENTER]:
		close_panel(true)
	elif k == KEY_HOME:
		_reset()
	elif k in [KEY_K, KEY_P]:
		_switch_page(k == KEY_P)
	elif _key_page:
		match k:
			KEY_UP: _key_index = posmod(_key_index - 1, 18)
			KEY_DOWN: _key_index = posmod(_key_index + 1, 18)
			KEY_LEFT: _key_index = posmod(_key_index - 6, 18)
			KEY_RIGHT, KEY_TAB: _key_index = posmod(_key_index + 6, 18)
			KEY_SPACE: _begin_binding(_key_index)
	elif _display_page and k in [KEY_UP, KEY_DOWN, KEY_TAB]:
		_index = DISPLAY_FIRST + posmod(_index-DISPLAY_FIRST + (-1 if k == KEY_UP else 1), FIELDS.size()-DISPLAY_FIRST)
	elif k == KEY_TAB:
		_index = (_index + 5) % 10
	elif k in [KEY_UP, KEY_DOWN]:
		_index = posmod(_index + (1 if k == KEY_DOWN else -1), 10)
	elif k in [KEY_LEFT, KEY_RIGHT, KEY_SPACE]:
		if not event.echo or RANGES.has(FIELDS[_index]):
			_bump(1 if k != KEY_LEFT else -1)
	_panel.queue_redraw()

func _bump(direction: int) -> void:
	var key: String = FIELDS[_index]
	if _locked(key): return
	if RANGES.has(key):
		var r: Array = RANGES[key]
		var value := snappedf(clampf(float(options[key]) + direction * float(r[2]), r[0], r[1]), r[2])
		options[key] = value if key == "sensitivity" else int(value)
	elif DEFAULTS[key] is bool:
		options[key] = not options[key]
	else:
		options[key] = posmod(int(options[key]) + direction, OPTIONS[key].size())
	_apply(key)

func _row(i: int) -> Rect2:
	return Rect2(32.0 if i < 5 or i >= DISPLAY_FIRST else 510.0, 149 + (i % 5)*ROW_H, ROW_W, ROW_H-3.0)

func _footer(i: int) -> Rect2:
	return [Rect2(32, 477, 152, 49), Rect2(537, 477, 174, 49), Rect2(724, 477, 232, 49)][i]

func _track(i: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.position + Vector2(176, 14), Vector2(137, 20))

func _slide(position: Vector2) -> void:
	var key: String = FIELDS[_dragging]
	var r: Array = RANGES[key]
	var area := _track(_dragging)
	var t := clampf((position.x-area.position.x)/area.size.x, 0.0, 1.0)
	var v := snappedf(lerpf(float(r[0]), float(r[1]), t), float(r[2]))
	options[key] = v if key == "sensitivity" else int(v)
	_apply(key)

func _interact(event: InputEvent) -> void:
	if not _open: return
	if event is InputEventMouseMotion and _dragging >= 0:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_slide(event.position)
		else:
			_dragging = -1
		return
	if event is InputEventMouseButton and not event.pressed:
		_dragging = -1
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	var p: Vector2 = event.position
	_panel.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if KEY_TAB_RECT.has_point(p) or DISPLAY_TAB_RECT.has_point(p):
		_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_switch_page(DISPLAY_TAB_RECT.has_point(p))
		return
	if not _key_page and QUICK_RECT.has_point(p):
		_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_quick_graphics()
		return
	if _key_page:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
			_listen = false
			_notice = "已取消本次改键。"
			_panel.queue_redraw()
			return
		for i in range(Keys.ACTIONS.size()):
			if not _key_rect(i).has_point(p): continue
			_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				_begin_binding(i)
			elif not _listen and _key_index != i:
				_key_index = i
				_panel.queue_redraw()
			return
	for i in range(DISPLAY_FIRST if _display_page else 0, FIELDS.size() if _display_page else (0 if _key_page else DISPLAY_FIRST)):
		if not _row(i).has_point(p): continue
		if not _locked(FIELDS[i]): _panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if _index != i:
			_index = i
			_panel.queue_redraw()
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT and RANGES.has(FIELDS[i]) and _track(i).has_point(p):
				_dragging = i
				_slide(p)
			elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var previous: bool = event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN] or (event.button_index == MOUSE_BUTTON_LEFT and p.x < _row(i).position.x + 172)
				_bump(-1 if previous else 1)
		return
	for i in range(3):
		if _footer(i).has_point(p):
			_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				match i:
					0: _reset()
					1: close_panel(false)
					2: close_panel(true)
			break
	_panel.queue_redraw()

func _backdrop() -> void:
	_capture.draw_rect(Rect2(Vector2.ZERO, _capture.size), Color(0.02, 0.045, 0.052, 0.76))

func _text(value: String, x: float, baseline: float, px: int, color: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_panel.draw_string(FONT, Vector2(x, baseline), value, align, w, px, color)

func _locked(key: String) -> bool:
	return options.quality == Graphics.IGPU and key in ["shadows", "rain_particles", "birds", "res_scale"]

func _readout(key: String) -> String:
	if _locked(key): return "核显动态缩放" if key == "res_scale" else "暂时关闭"
	if key == "quality" and options.quality == Graphics.IGPU:
		return "核显优先   /   %d×%d" % [graphics.target.x, graphics.target.y]
	if key == "sensitivity": return "%.2f×" % float(options.sensitivity)
	if key == "volume": return "%d%%" % int(options.volume)
	if key == "fov": return "%d°" % int(options.fov)
	if OPTIONS.has(key):
		return OPTIONS[key][int(options[key])]
	return "开启" if options[key] else "关闭"

func _paint() -> void:
	_panel.draw_rect(Rect2(0,0,PANEL_W,PANEL_H),Color("101f24"))
	_panel.draw_rect(Rect2(0,0,PANEL_W,PANEL_H),LINE,false,1.0)
	_panel.draw_rect(Rect2(0,0,86,3),AMBER)
	_text("R O O F L I N E     /     P R E F E R E N C E S",32,34,12,AMBER)
	_text("键位设置" if _key_page else ("显示设置" if _display_page else "游戏设置"),31,78,31,PAPER)
	_panel.draw_rect(KEY_TAB_RECT, Color("26423f"))
	_panel.draw_rect(KEY_TAB_RECT, MINT, false, 1.0)
	_text("常规设置   /   K" if _key_page else "键位设置   /   K", KEY_TAB_RECT.position.x, 70, 15, MINT, KEY_TAB_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_panel.draw_rect(DISPLAY_TAB_RECT, Color("26423f"))
	_panel.draw_rect(DISPLAY_TAB_RECT, MINT, false, 1.0)
	_text("常规设置   /   P" if _display_page else "显示设置   /   P", DISPLAY_TAB_RECT.position.x, 70, 15, MINT, DISPLAY_TAB_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text("方向键选择   /   空格改键   /   ESC 取消" if _key_page else ("↑ ↓  选择     /     ← →  调节" if _display_page else "↑ ↓  选择     /     ← →  调节     /     TAB  换栏"),526,48,14,SILVER,430,HORIZONTAL_ALIGNMENT_RIGHT)
	var changed := _previous != options or _prior_keys != keys
	var status := "设置保存在本机"
	if _temporary_quality: status = "本次临时使用核显优先，按 ENTER 可保存"
	if changed: status = "已更改，按 ENTER 保存"
	_text(status, 490,75,13,MINT if changed or _temporary_quality else SILVER,466,HORIZONTAL_ALIGNMENT_RIGHT)
	_panel.draw_line(Vector2(32,100),Vector2(956,100),LINE)
	if _key_page:
		_paint_keys()
	else:
		_paint_comfort()
	_paint_footer()

func _key_rect(i: int) -> Rect2:
	return Rect2(32.0 + floorf(float(i)/6.0)*314.0, 144.0 + (i%6)*44.0, 296.0, 41.0)

func _paint_keys() -> void:
	_text("01    移动",32,130,15,AMBER)
	_text("02    动作与技能",346,130,15,AMBER)
	_text("03    备选与道具",660,130,15,AMBER)
	for i in range(Keys.ACTIONS.size()):
		var r := _key_rect(i)
		var active := i == _key_index
		var listening := active and _listen
		var x := r.position.x
		var y := r.position.y
		_panel.draw_rect(r, AMBER if listening else (Color("263f44") if active else Color("16292f")))
		if active: _panel.draw_rect(Rect2(x,y,3,41), AMBER)
		_text(Keys.LABELS[i], x+14, y+26, 15, INK if listening else PAPER)
		var bound := Keys.label(keys[i])
		var chip := Rect2(x+182,y+6,102,29)
		_panel.draw_rect(chip, Color("122126") if not listening else INK)
		var tint := AMBER if active else MINT
		if not listening and keys[i] != Keys.DEFAULTS[i]:
			_panel.draw_rect(chip, tint, false, 1.0)
		_text("按下新键" if listening else bound,x+182,y+26,15,tint,102,HORIZONTAL_ALIGNMENT_CENTER)
	var note := _notice
	if note.is_empty():
		note = "按下新键；若该键已使用，会与原动作交换。Esc 取消本次改键。" if _listen else "点击动作后按下新键。冲突自动交换；保存后生效。菜单快捷键不变。"
	_panel.draw_rect(Rect2(32,424,3,16), AMBER if _listen else MINT)
	_text(note,46,438,15,AMBER if _listen else SILVER,896)

func _paint_display() -> void:
	_text("01    画面输出",32,131,15,AMBER)
	_text("02    当前窗口",510,131,15,AMBER)
	_panel.draw_rect(Rect2(510,149,446,252), Color("16292f"))
	_text(_hz_text(),530,201,34,MINT)
	_text("屏幕刷新率",715,197,15,SILVER,219,HORIZONTAL_ALIGNMENT_RIGHT)
	var output := get_window().size
	var scale: Vector2i = graphics.target
	var sync := graphics.sync_state()
	var info := [
		["窗口像素", "%d × %d" % [output.x, output.y]],
		["3D 画面", "%d × %d" % [scale.x, scale.y]],
		["垂直同步", "未知" if sync < 0 else ("关闭" if sync == DisplayServer.VSYNC_DISABLED else "开启")],
		["引擎限帧", "%d FPS" % Engine.max_fps if Engine.max_fps > 0 else "不限"]]
	for i in info.size():
		var y := 222+i*42
		_panel.draw_line(Vector2(530,y),Vector2(934,y),LINE)
		_text(info[i][0],530,y+27,15,SILVER)
		_text(info[i][1],687,y+27,16,PAPER,247,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("F3",45,383,16,MINT)
	_text("查看近 2 秒的绘制帧间隔，并非屏幕实测帧数。",86,383,14,SILVER)

func _paint_comfort() -> void:
	if _display_page:
		_paint_display()
	else:
		_text("01    操作与声音",32,131,15,AMBER)
		_text("02    画面与环境",510,131,15,AMBER)
	for i in range(DISPLAY_FIRST if _display_page else 0, FIELDS.size() if _display_page else DISPLAY_FIRST):
		var r := _row(i)
		var x := r.position.x
		var y := r.position.y
		var key: String = FIELDS[i]
		var active := _index == i
		_panel.draw_rect(r, Color("263c41") if active else Color("16292f"))
		if active:
			_panel.draw_rect(Rect2(x,y,3,r.size.y),AMBER)
		_text(TITLES[i], x + 14, y + 30, 16, SILVER if _locked(key) else PAPER)
		if _locked(key):
			_text(_readout(key),x+173,y+30,15,SILVER,228,HORIZONTAL_ALIGNMENT_CENTER)
			continue
		for side in [-1,1]:
			var cx := x + (151.0 if side == -1 else 424.0)
			var cy := y + 24.0
			var c := AMBER if active else SILVER
			_panel.draw_polyline(PackedVector2Array([Vector2(cx-side*3,cy-5),Vector2(cx+side*2,cy),Vector2(cx-side*3,cy+5)]),c,1.6,true)
		if RANGES.has(key):
			var track := _track(i)
			var range_data: Array = RANGES[key]
			var ratio := inverse_lerp(float(range_data[0]), float(range_data[1]), float(options[key]))
			var line_y := y+24.0
			var knob_x := track.position.x + track.size.x*ratio
			_panel.draw_line(Vector2(track.position.x,line_y),Vector2(track.end.x,line_y),LINE,3.0)
			_panel.draw_line(Vector2(track.position.x,line_y),Vector2(knob_x,line_y),AMBER if active else MINT,3.0)
			_panel.draw_circle(Vector2(knob_x,line_y),4.6,PAPER,true,-1,true)
			_text(_readout(key),x+319,y+30,16,AMBER if active else PAPER,80,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			_text(_readout(key),x+173,y+30,16,AMBER if active else MINT,228,HORIZONTAL_ALIGNMENT_CENTER)
	_panel.draw_rect(Rect2(32,424,3,16),MINT)
	_text(_comfort_hint(),46,438,15,SILVER)

func _comfort_hint() -> String:
	var hint: String = HELP[_index]
	if _index == 2: hint = hint % Keys.label(keys[4])
	var story_stage: bool = is_instance_valid(_host) and _host.has_method("story_active") and _host.story_active()
	if _display_page and _locked(FIELDS[_index]):
		hint = "核显优先会自动调整 3D 画面大小。切回其他画质可恢复手动缩放。"
	elif _display_page and _index == 12 and options.frame_limit == 1 and graphics.monitor_hz() < 48.0:
		hint = "当前无法确认 48 Hz 以上的刷新率，暂不使用 VRR 限帧。也可选一个固定上限。"
	elif _locked(FIELDS[_index]):
		hint = "核显优先会暂时关闭动态阴影、雨丝和飞鸟。切换回其他画质可恢复原设置。"
	elif _index == 5 and options.quality == Graphics.IGPU:
		hint = "3D 画面自动缩放，档位上限 960×540。F3 查看绘制帧间隔，ENTER 保存。"
	elif story_stage and _index == 5:
		hint = "剧情的完整光影：选精细，关闭减弱镜头晃动。卡顿可按 F8 试用核显优先。"
	elif story_stage and _index == 6:
		hint = "剧情街区有自己的天色。此项可为自由跑酷设置天色，不会改变当前街区。"
	return hint

func _paint_footer() -> void:
	_panel.draw_line(Vector2(32,457),Vector2(956,457),LINE)
	for i in range(3):
		var r := _footer(i)
		var hover := r.has_point(_panel.get_local_mouse_position())
		var fill := Color("2c4549") if hover else Color("172b31")
		if i == 2: fill = Color("ffcf9b") if hover else AMBER
		_panel.draw_rect(r, fill)
		if i != 2: _panel.draw_rect(r,AMBER if hover else LINE,false,1.0)
		_text(BUTTONS[i],r.position.x,r.position.y + 30,15,INK if i == 2 else PAPER,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	_text("HOME",199,507,12,SILVER)
	if not _key_page:
		var low: bool = options.quality == Graphics.IGPU
		var caption: String = "切至%s   /   F8" % OPTIONS.quality[_return_quality] if low else "核显优先   /   F8"
		var hovered := QUICK_RECT.has_point(_panel.get_local_mouse_position())
		_panel.draw_rect(QUICK_RECT, Color("264b47") if hovered else Color("193333"))
		_panel.draw_rect(QUICK_RECT, MINT if hovered else LINE, false, 1.0)
		_text(caption,QUICK_RECT.position.x,507,15,MINT,QUICK_RECT.size.x,HORIZONTAL_ALIGNMENT_CENTER)
