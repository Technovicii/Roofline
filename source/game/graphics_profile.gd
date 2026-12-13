extends RefCounted
## V4.1: scale only the 3D target in Godot's GL Compatibility renderer.
## The Window, canvas stretch, mouse coordinates, physics tick and camera stay
## unchanged. All settings and command line decisions live in settings.gd.
const IGPU := 3 # Append, never renumber V4's saved 0 / 1 / 2.
const SIZES := [Vector2i(960, 540), Vector2i(800, 450), Vector2i(704, 396)]
const CAP := 60
const SAMPLE_SECONDS := 1.5
const SCALE := [1.0, .90, .80, .75, 2.0/3.0, .50]
const LIMITS := [0, -1, 60, 72, 90, 100, 120, 144, 165, 180, 200, 240, 360]
const MODES := [Window.MODE_WINDOWED, Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

## Wall-clock intervals between Godot frame_post_draw callbacks. These are
## rendered frames, NOT display-present events. No allocation on the hot path.
class FrameMeter:
	const COUNT := 4096
	const SPAN_US := 2000000
	var stamps := PackedInt64Array()
	var cursor := 0
	var used := 0
	func _init() -> void:
		stamps.resize(COUNT)
	func clear() -> void:
		cursor = 0
		used = 0
	func sample(now: int) -> void:
		stamps[cursor] = now
		cursor = (cursor+1) % COUNT
		used = mini(used+1, COUNT)
	func read() -> Dictionary:
		if used < 2: return {}
		var latest := stamps[posmod(cursor-1, COUNT)]
		var end := latest
		var steps := PackedInt64Array()
		for i in range(2,used+1):
			var start := stamps[posmod(cursor-i, COUNT)]
			if start < end:
				steps.append(end - start)
				end = start
			if latest - start >= SPAN_US: break
		var n := steps.size()
		if n == 0: return {}
		steps.sort()
		return {"count":n, "fps":n*1000000.0/(latest-end), "average":(latest-end)*.001/n,
			"p95":steps[ceili(n*.95)-1]*.001, "worst":steps[n-1]*.001}


var level := -1
var tier := 0
var target := Vector2i.ZERO
var _original_fps := -1
var _original_sync := -1
var _manual_scale := 1.0
var _limit := 0
var _requested_sync := true
var _first_display := true
var _next_check := 0
var _original_msaa := Viewport.MSAA_2X
var _original_scale := 1.0
var _window: Window
var _warmup := 0.0
var _frames := 0
var _seconds := 0.0
var _trend := 0
var _last_tick := 0

static func integrated(name: String, device: int) -> bool:
	if device == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return true
	if device != RenderingDevice.DEVICE_TYPE_OTHER:
		return false
	# GL can return DEVICE_TYPE_OTHER for every card. Avoid matching generic
	# "Intel" or "AMD": Arc and Radeon discrete cards should keep full detail.
	var gpu := name.to_lower().replace("(r)", "").replace("(tm)", "").strip_edges()
	if "intel" in gpu and "arc" not in gpu and "max" not in gpu:
		return "uhd" in gpu or "iris" in gpu or "hd graphics" in gpu or "intel graphics" in gpu
	if "radeon" in gpu and "rx " not in gpu:
		for token in ["radeon graphics", "radeon vega", "radeon 610m", "radeon 660m",
				"radeon 680m", "radeon 740m", "radeon 760m", "radeon 780m", "radeon 820m",
				"radeon 840m", "radeon 860m", "radeon 880m", "radeon 890m"]:
			if token in gpu:
				return true
	return false

static func recommend_igpu() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return integrated(RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_type())

static func scale_for(output: Vector2i, step: int) -> float:
	if output.x < 1 or output.y < 1:
		return 1.0
	var limit: Vector2i = SIZES[clampi(step, 0, SIZES.size()-1)]
	# No supersampling in small windows. Keep the limit when F11 is used on
	# a 1080p, 1440p or UHD screen instead of spending four times the pixels.
	# Viewport.scaling_3d_scale has a hard floor at 0.1.
	return clampf(minf(float(limit.x) / output.x, float(limit.y) / output.y), 0.1, 1.0)

static func cap_for(limit: int, launch: int, low: bool, hz: float) -> int:
	var result := limit
	if limit < 0: result = roundi(hz) - 3 if hz >= 48.0 else 0
	if launch > 0: result = mini(launch, result) if result > 0 else launch
	if low: result = mini(CAP, result) if result > 0 else CAP
	return result

func monitor_hz() -> float:
	if DisplayServer.get_name() == "headless" or not is_instance_valid(_window): return 0.
	return maxf(0.0, DisplayServer.screen_get_refresh_rate(_window.current_screen))

func sync_state() -> int:
	if DisplayServer.get_name() == "headless": return -1
	return int(DisplayServer.window_get_vsync_mode())

func window_index() -> int:
	if not is_instance_valid(_window): return 0
	return maxi(0, MODES.find(_window.mode))

func window_mode(index: int) -> void:
	if DisplayServer.get_name() == "headless" or index == window_index(): return
	_window.mode = MODES[clampi(index,0,2)]

func check_screen() -> void:
	# VRR follows the active monitor after a move, without polling the OS at
	# render frequency. The default V-Sync profile needs no timer cap.
	if _limit < 0 and Time.get_ticks_msec() >= _next_check:
		_apply_cap()

func _apply_cap() -> void:
	_next_check = Time.get_ticks_msec()+1000
	var desired := cap_for(_limit, _original_fps, level == IGPU, monitor_hz() if _limit < 0 else 0.)
	if Engine.max_fps != desired: Engine.max_fps = desired

func update_display(options: Dictionary) -> void:
	var mode := int(options.get("window_mode",0))
	# Godot consumes engine flags such as --disable-vsync and --fullscreen
	# before script arguments become available. Do not undo those launch
	# settings by writing default values at startup or during scale changes.
	if _first_display and mode == 0 and window_index() != 0:
		options.window_mode = window_index()
	else:
		window_mode(mode)
	_first_display = false
	var sync := bool(options.get("vsync", true))
	if _original_sync >= 0 and _requested_sync != sync:
		var requested := DisplayServer.VSYNC_ENABLED if sync else DisplayServer.VSYNC_DISABLED
		if sync_state() != requested:
			DisplayServer.window_set_vsync_mode(requested)
	_requested_sync = sync
	_manual_scale = SCALE[int(options.get("res_scale",0))]
	_limit = LIMITS[int(options.get("frame_limit",0))]
	_apply_cap()
	resize()

func apply(window: Window, quality: int) -> void:
	_window = window
	if _original_fps == -1:
		_original_fps = Engine.max_fps
		_original_sync = sync_state()
		_original_msaa = _window.msaa_3d
		_original_scale = _window.scaling_3d_scale
	level = quality
	# Keep a lower explicit launch cap, if any. Never throttle other profiles.
	_apply_cap()
	resize()

func resize() -> void:
	if not is_instance_valid(_window):
		return
	# canvas_items: visible_rect is logical, actual target has stretch applied.
	# This excludes letterbox margins on wide or tall displays.
	var output := Vector2i((_window.get_visible_rect().size * _window.get_stretch_transform().get_scale()).round())
	var scale := scale_for(output, tier) if level == IGPU else _manual_scale
	var aa := Viewport.MSAA_2X if level in [1, 2] else Viewport.MSAA_DISABLED
	if _window.msaa_3d != aa: _window.msaa_3d = aa
	if not is_equal_approx(_window.scaling_3d_scale, scale):
		_window.scaling_3d_scale = scale
	target = Vector2i((Vector2(output) * scale).round())
	reset_sample()

func release() -> void:
	if _original_sync >= 0 and sync_state() != _original_sync:
		DisplayServer.window_set_vsync_mode(_original_sync as DisplayServer.VSyncMode)
	if _original_fps >= 0:
		Engine.max_fps = _original_fps
		_original_fps = -1
		_original_sync = -1
		_requested_sync = true
		_first_display = true
	if is_instance_valid(_window):
		_window.scaling_3d_scale = _original_scale
		_window.msaa_3d = _original_msaa

func reset_sample() -> void:
	_last_tick = 0
	_frames = 0
	_seconds = 0.0
	_trend = 0
	_warmup = 1.0

func suspend() -> void:
	if _last_tick > 0:
		reset_sample()

func sample_frame() -> void:
	# Real frame intervals, not physics catch-up ticks or a time-scaled delta.
	var now := Time.get_ticks_usec()
	if _last_tick > 0:
		var dt := float(now - _last_tick) / 1000000.0
		# Bound the effect of a shader compile without ignoring machines
		# consistently below 2 FPS. A single stutter cannot drop a tier.
		_sample(minf(dt, 0.25))
	_last_tick = now

func _sample(dt: float) -> void:
	if _warmup > 0:
		_warmup -= dt
		return
	_seconds += dt
	_frames += 1
	if _seconds < SAMPLE_SECONDS:
		return
	var fps := float(_frames) / _seconds
	_seconds = 0.0
	_frames = 0
	var cap := Engine.max_fps if Engine.max_fps > 0 else CAP
	if fps < minf(35.0, cap * 0.85):
		_trend = mini(_trend, 0) - 1
	elif fps > minf(53.0, cap * 0.93):
		_trend = maxi(_trend, 0) + 1
	else:
		_trend = 0
	# Two slow intervals to shed work, eight fast intervals to restore.
	# Resizing a render target has a cost; do not chase every frame.
	if _trend <= -2 and tier < SIZES.size()-1:
		tier += 1
		resize()
	elif _trend >= 8 and tier > 0:
		tier -= 1
		resize()
