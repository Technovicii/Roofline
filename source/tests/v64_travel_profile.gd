extends SceneTree
## Optional real-time Linux/Windows exploratory profile, not an FPS acceptance gate.
var g: Node
var s: Node
func _initialize() -> void: run.call_deferred()
func frames(n: int) -> void:
	for i in n: await process_frame
func run() -> void:
	g=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-profile-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await frames(10)
	s=g.get("story")
	s.call("open")
	var condensed: bool="--short" in OS.get_cmdline_user_args()
	var order: Array[int]=[0,1,2] if condensed else [0,1,2,0,1,2]
	for index in order:
		var begin:=Time.get_ticks_usec()
		var prior:=begin
		var first_opaque: int=0
		var safe_wait:=0
		var samples: Array[float]=[]
		var building_samples: Array[float]=[]
		s.call("travel",index)
		for i in 1200:
			await process_frame
			var now:=Time.get_ticks_usec()
			var ms:=float(now-prior)*.001
			samples.append(ms)
			if root.disable_3d:
				if first_opaque==0: first_opaque=now
				safe_wait+=1
			if is_instance_valid(s.get("stage")) and s.get("stage").location==index:
				building_samples.append(ms)
			prior=now
			if s.get("flow")!="loading": break
		if s.get("flow")!="play" or s.get("current")!=index:
			push_error("Profile could not enter %d"%index)
			quit(1)
			return
		var ready:=Time.get_ticks_usec()
		var after: Array[float]=[]
		for i in (9 if condensed else 28):
			await process_frame
			var now:=Time.get_ticks_usec()
			if i>1: after.append(float(now-prior)*.001)
			prior=now
		samples.sort()
		building_samples.sort()
		after.sort()
		print("TRAVEL ",index," total_ms=",float(ready-begin)*.001,
			" first_opaque_ms=",float(first_opaque-begin)*.001 if first_opaque>0 else -1.,
			" frames_opaque=",safe_wait," load_max_ms=",samples.back(),
			" assembly_max_ms=",building_samples.back() if not building_samples.is_empty() else 0.,
			" loaded_p95_ms=",after[floori((after.size()-1)*.95)]," video_mib=",
			float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))/1048576.,
			" objects=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	g.call("_show_menu")
	g.queue_free()
	await frames(15)
	print("V64_TRAVEL_PROFILE_DONE")
	quit()
