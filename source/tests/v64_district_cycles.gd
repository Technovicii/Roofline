extends SceneTree
## Repeated map swaps must not accumulate physics, vistas, or flight.
var g: Node
var s: Node
var failures:=0
var counters: Array[Dictionary] = []
func _initialize() -> void: run.call_deferred()
func want(ok: bool,label: String) -> void:
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)
func frames(n: int) -> void:
	for i in n: await process_frame
func travel(index: int) -> void:
	s.call("travel",index)
	for i in 600:
		if s.get("flow")!="loading": return
		await process_frame
func usage() -> Dictionary:
	return {
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"unowned": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"static_bytes": OS.get_static_memory_usage()
	}
func run() -> void:
	g=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-cycle-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await frames(10)
	s=g.get("story")
	s.call("open")
	var prior: WeakRef
	var player: Node3D=g.get("player")
	var loops := 5 if "soak" in OS.get_cmdline_user_args() else 1
	for round in loops:
		if round>0: s.call("open")
		for index: int in [0,1,2,1,0,2]:
			await travel(index)
			await frames(4)
			var stage: Node=s.get("stage")
			want(s.get("flow")=="play" and is_instance_valid(stage) and stage.location==index,"one playable district %d"%index)
			if not is_instance_valid(stage): break
			want(prior==null or not is_instance_valid(prior.get_ref()),"previous district freed")
			want(is_instance_valid(stage.get("vista")) and stage.get("vista").is_inside_tree(),"resident vista mounted")
			want(is_finite(player.global_position.x) and player.global_position.distance_to(stage.anchors.spawn)<30.,"player within correct arrival area")
			want(g.get("sound").get("_district_air")==index,"district audio selected")
			prior=weakref(stage)
		if loops>1:
			var before := usage()
			g.call("_show_menu")
			await frames(16)
			var after := usage()
			counters.append(after)
			print("SOAK round=",round+1," active=",before," menu=",after)
			if round>=2:
				var warm: Dictionary = counters[1]
				want(after.nodes<=warm.nodes, "menu does not accumulate scene nodes")
				want(after.unowned<=warm.unowned, "menu does not accumulate orphan nodes")
				want(after.resources<=warm.resources+12, "menu gives back district resources after repeated swaps")
				if after.static_bytes>0 and warm.static_bytes>0:
					want(after.static_bytes<=warm.static_bytes+(16<<20),"tracked allocation steady after warm-up")
	g.call("_show_menu")
	await frames(14)
	want(s.get("stage")==null and (prior==null or not is_instance_valid(prior.get_ref())),"main menu removes last district")
	want(g.get("sound").get("_district_air")==-1 and not root.disable_3d,"main menu restores audio and viewport")
	g.queue_free()
	await frames(12)
	print("V64_DISTRICT_CYCLES_FAILURES=",failures)
	quit(int(failures>0))
