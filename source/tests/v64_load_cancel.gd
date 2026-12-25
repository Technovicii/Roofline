extends SceneTree
## Checks load cancellation both before and during world assembly.
var g: Node
var s: Node
var f:=0
func _initialize() -> void: test.call_deferred()
func frames(n: int) -> void:
	for i in n: await process_frame
func cancel() -> void:
	var e:=InputEventKey.new()
	e.keycode=KEY_ESCAPE
	e.physical_keycode=KEY_ESCAPE
	e.pressed=true
	s.call("key",e)
func expect(ok: bool,label: String) -> void:
	if not ok: f+=1
	print("OK " if ok else "FAIL ",label)
func wait_ready() -> void:
	for i in 480:
		if s.get("flow")!="loading": return
		await process_frame
func test() -> void:
	g=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-travel-cancel-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await frames(12)
	s=g.get("story")
	var ambience: WorldEnvironment=g.get("world")
	var entry_sky: Sky=ambience.environment.sky
	s.call("open")
	s.call("travel",0)
	cancel()
	expect(g.get("phase")=="menu" and not is_instance_valid(s.get("stage")) and not root.disable_3d,"Esc restores world and menu")
	s.call("open")
	s.call("travel",2)
	await wait_ready()
	expect(s.get("flow")=="play" and s.get("current")==2 and not root.disable_3d,"new district can mount after abort")
	if OS.get_environment("ROOFLINE_ASYNC_DISTRICT")=="1" and DisplayServer.get_name()!="headless":
		s.call("travel",0)
		for i in 180:
			if not s.get("_warm").pending.is_empty() or s.get("flow")!="loading": break
			await process_frame
		var active_requests: bool=not s.get("_warm").pending.is_empty()
		if active_requests:
			cancel()
			expect(s.get("_warm").wanted.is_empty() and not root.disable_3d,"Esc clears current request ownership before mount")
			s.call("open")
			s.call("travel",2)
			await wait_ready()
		else:
			# On a fast machine, hitting the smaller cold load is optional;
			# the independent queue test still exercises retired ownership.
			await wait_ready()
			s.call("travel",2)
			await wait_ready()
		expect(s.get("flow")=="play" and s.get("current")==2,"latest district wins after abandoned prewarm")
	s.call("travel",1)
	for i in 480:
		var stage: Node=s.get("stage")
		if s.get("flow")!="loading" or is_instance_valid(stage) and stage.location==1: break
		await process_frame
	var partial: bool=s.get("flow")=="loading"
	if partial: cancel()
	else: g.call("_show_menu")
	await frames(6)
	expect(not is_instance_valid(s.get("stage")) and get_nodes_in_group(&"v64_lift").is_empty(),"departure removes incomplete district")
	if partial:
		var c:=ConfigFile.new()
		expect(c.load(s.get("path"))==OK and int(c.get_value("story","district",-1))==2,"abort does not save unvisited destination")
	s.call("open")
	s.call("travel",0)
	await wait_ready()
	expect(s.get("flow")=="play" and s.get("current")==0 and s.get("stage").location==0,"stale request cannot replace latest choice")
	for i in 40: await physics_frame
	# Walking around after the last auto-save and quitting exactly when the
	# curtain rises must preserve the grounded source, not the new district.
	var feet := Vector3.INF
	for face: Dictionary in s.stage.atlas:
		var middle: Vector2 = (face.a+face.b)*.5
		var probe := Vector3(middle.x,float(face.level),middle.y)
		if probe.y>=4. and probe.distance_to(s.stage.anchors.spawn)>25. and s._safe_footprint(probe):
			feet=probe
			break
	expect(feet.is_finite(),"found a safe upper foothold for a real curtain save")
	if feet.is_finite():
		s.p.respawn(s.stage.ground(feet),Vector3.RIGHT)
		for i in 95: await physics_frame
		var stable: Vector3=s.get("_stable")
		expect(s.p.is_on_floor() and stable.distance_to(feet)<.3,"real standing motor records the new foothold")
		s.call("travel",1)
		cancel()
		var save:=ConfigFile.new()
		var read:=save.load(s.get("path"))==OK
		var saved_feet: Vector3=save.get_value("district_0","foothold",Vector3.INF)
		var saved_look: Vector3=save.get_value("district_0","foothold_look",Vector3.ZERO)
		expect(read and int(save.get_value("story","district",-1))==0 and saved_feet.distance_to(stable)<.1 and saved_look.dot(Vector3.RIGHT)>.98,"immediate curtain close saves departing district, feet and heading")
	g.call("_show_menu")
	expect(ambience.environment.sky==entry_sky,"story returns the same sky resource to the legacy menu")
	# Only for the native teardown A/B. Closing very quickly through this
	# SceneTree fixture is not the same as hours of ordinary district travel.
	if DisplayServer.get_name()!="headless" and OS.get_environment("ROOFLINE_DRAW_BEFORE_EXIT")=="1":
		await RenderingServer.frame_post_draw
	g.queue_free()
	await frames(12)
	print("V64_LOAD_CANCEL failures=",f)
	quit(1 if f else 0)
