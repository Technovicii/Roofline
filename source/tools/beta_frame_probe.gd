extends SceneTree
## Render callback spacing, never physical display presents. Run on native
## OpenGL without --fixed-fps. Same roof, camera, and duration A/B.
var game
var out := {"render_us": [], "process_us": []}
var first_us := 0
var until_us := 0
var last_render := 0
var last_process := 0
var sample_secs := 10.0
var warm_frames := 0
var prepared_us := 0
var first_draw_us := 0
var run := false
var chase := false

func _initialize() -> void:
	call_deferred("_run")

func _record(frame_type: String, now: int, last: int) -> void:
	if last>=first_us and now<=until_us and now>last:
		out[frame_type].append(now-last)

func _drawn() -> void:
	var now := Time.get_ticks_usec()
	if first_draw_us==0: first_draw_us=now-prepared_us
	if first_us<=0:
		warm_frames+=1
		if warm_frames>=15:
			first_us=now
			until_us=first_us+roundi(sample_secs*1000000.0)
	else:
		_record("render_us",now,last_render)
	last_render=now

func _process(_dt: float) -> bool:
	if first_us<=0: return false
	var now := Time.get_ticks_usec()
	_record("process_us",now,last_process)
	last_process=now
	if now<until_us: return false
	RenderingServer.frame_post_draw.disconnect(_drawn)
	_summary()
	quit(0 if out.render_us.size()>=10 else 1)
	return false

func _percentile(a: Array, q: float) -> float:
	return float(a[clampi(ceili(q*a.size())-1,0,a.size()-1)])*.001

func _display_rate() -> Variant:
	var rate := DisplayServer.screen_get_refresh_rate()
	return rate if is_finite(rate) and rate>0.0 else null

func _summary() -> void:
	var data := {"resolution": str(root.size), "scenario": "escape" if chase else ("city_run" if run else "menu"),
		"refresh_hz_reported": _display_rate(), "engine_max_fps": Engine.max_fps, "first_draw_ms": float(first_draw_us)*.001,
		"device": RenderingServer.get_video_adapter_name(), "version": ProjectSettings.get_setting("application/config/version")}
	for key in out:
		var a: Array=out[key]
		if a.is_empty(): continue
		a.sort()
		var sum := 0.0
		var long := 0
		for x: int in a:
			sum+=float(x)
			if x>33333: long+=1
		data[key]={"samples": a.size(), "mean_ms":sum/1000.0/a.size(), "p50_ms":_percentile(a,.50),
			"p95_ms":_percentile(a,.95),"p99_ms":_percentile(a,.99),"over_33_ms_pct":float(long)*100.0/a.size()}
	print("FRAME_PACING ",JSON.stringify(data))

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var width := 1024
	for a in args:
		if a.begins_with("--width="): width=clampi(int(a.get_slice("=",1)),640,1280)
		if a.begins_with("--duration="): sample_secs=clampf(float(a.get_slice("=",1)),5.0,60.0)
	run="--city-run" in args
	chase="--escape-run" in args
	root.size=Vector2i(width,roundi(float(width)*9.0/16.0))
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-pacing-temporary.cfg"
	root.add_child(game)
	game.set("_graphics_economy",true) # hold the panoramic camera still for A/B; no render-quality change
	if chase and "escape" in game:
		game.escape.open()
	elif run:
		game._start_challenge()
	prepared_us=Time.get_ticks_usec()
	RenderingServer.frame_post_draw.connect(_drawn)
