extends SceneTree
## Reproducible native draw-work probe, not an FPS benchmark. Run from
## an imported checkout on a machine with a display and OpenGL:
## godot --path . --audio-driver Dummy --rendering-method gl_compatibility --fixed-fps 60 --script tools/render_bench.gd
## This intentionally isolates city + atmosphere, without HUD, runner or menus.
## Append "-- --no-effects" for a V4-compatible no-shadows control, or
## "-- --low-spec" for the V4.1 reduced city and sky. To isolate the city
## change while keeping V4's sky, append "-- --terrain-only" instead.
## Window and native 3D resolution stay fixed in all modes. No dynamic scaling.
## Optional "--capture" writes one image per viewpoint under user://.

const VIEWS := [
	[Vector3(0, 2.3, 29.33), Vector3(-7, 0, 0)],
	[Vector3(-100, 14, 66), Vector3(-15, -47, 0)],
	[Vector3(174, 5, -151), Vector3(-10, 138, 0)]
]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("render_bench needs a rendered viewport. Omit --headless.")
		quit(1)
		return
	var host := Node3D.new()
	root.add_child(host)
	var sky = preload("res://game/visual_atmosphere.gd").install(host)
	var city=preload("res://game/city.gd").new()
	host.add_child(city)
	var args:=OS.get_cmdline_user_args()
	var lite_sky:="--low-spec" in args
	var economy:=lite_sky or "--terrain-only" in args
	var effects:=not economy and "--no-effects" not in args
	if economy:
		if not city.has_method("set_low_spec"):
			printerr("Low-spec city requires V4.1 or later.")
			quit(1)
			return
		city.call("set_low_spec",true)
	if not effects:
		sky.set_effects(3 if lite_sky else 0,false,false,false)
		root.msaa_3d=Viewport.MSAA_DISABLED
	print("City renderer: ",RenderingServer.get_video_adapter_name()," effects=",effects," economy=",economy," lite_sky=",lite_sky)
	var camera := Camera3D.new()
	camera.fov = 74
	camera.far = 1550
	host.add_child(camera)
	camera.current = true
	root.size = Vector2i(1024, 576)
	var draws := 0
	var primitives := 0
	for i in VIEWS.size():
		camera.position = VIEWS[i][0]
		camera.rotation_degrees = VIEWS[i][1]
		sky.set_chapter_profile(-1)
		for tick in 6:
			await RenderingServer.frame_post_draw
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("City %d  draws=%d  primitives=%d" % [i, calls, prims])
		if "--capture" in args:
			var mode:="economy" if economy else ("full" if effects else "control")
			if economy and not lite_sky: mode="terrain"
			var path:="user://city-%s-%d.png"%[mode,i]
			var result:=root.get_texture().get_image().save_png(path)
			if result!=OK:
				printerr("Capture failed: ",result)
				quit(1)
				return
			print(ProjectSettings.globalize_path(path))
		draws += calls
		primitives += prims
	print("City total: draws=%d  primitives=%d" % [draws, primitives])
	quit(0 if draws > 0 and primitives > 0 else 1)
