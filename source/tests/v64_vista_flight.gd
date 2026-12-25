extends SceneTree
## Integration smoke for the production stage, track and follow camera.
## One warm-start per launch deck, then standard sprint, jump and steer.
## No velocity, pose, position, camera or scene edits after the warm start.
## Optional VISTA_SHOTS captures takeoff, open wing and first touchdown.
const CORRIDORS := [
	[Vector3(71.,20.,-106.7),Vector3(80.,13.6,-146.),19,.046],
	[Vector3(117.,19.,-116.),Vector3(117.,14.2,-151.),18,.056],
	[Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),24,.008]
]
var g
var s
var p
var failures := 0
func _initialize() -> void: _run.call_deferred()
func _ticks(n:=4)->void:
	for _i in n: await physics_frame
func _key(code: Key) -> void:
	for held in [true,false]:
		var e := InputEventKey.new()
		e.physical_keycode=code
		e.keycode=code
		e.pressed=held
		root.push_input(e)
	await _ticks()
func _capture(i: int,tag: String) -> void:
	if DisplayServer.get_name()=="headless":return
	var path := OS.get_environment("VISTA_SHOTS")
	if path.is_empty():return
	DirAccess.make_dir_recursive_absolute(path)
	RenderingServer.force_draw(false)
	RenderingServer.force_draw(false)
	var im := root.get_texture().get_image()
	var label := str(i)+"-"+tag+".jpg"
	if im.is_empty() or im.save_jpg(path.path_join(label),.96)!=OK:
		failures+=1
		push_error("Empty capture "+label)
func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g._save_file = "user://v64-vista-flight-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _ticks(12)
	await _key(KEY_F5)
	s = g.story
	p = g.player
	if not is_instance_valid(s) or not s.active:
		push_error("Story unavailable")
		quit(1)
		return
	g.settings.options.quality = 2
	g.settings._apply("quality")
	for i in 3:
		s.travel(i)
		for k in 600:
			await physics_frame
			if s.flow=="play" and is_instance_valid(s.stage) and s.stage.location==i:break
		if not is_instance_valid(s.stage) or s.stage.location!=i or not is_instance_valid(s.stage.vista) or not s.stage.vista._active:
			push_error("Vista unavailable in area "+str(i))
			failures+=1
			continue
		var area: Array = CORRIDORS[i]
		var launch: Vector3 = area[0]
		var landing: Vector3 = area[1]
		var jump_at := int(area[2])
		p.respawn(launch+Vector3.UP*.065,landing-launch)
		p.pitch = area[3]
		await _ticks(42)
		var ready: bool = p.is_on_floor() and p.camera.current and p.position.distance_to(launch)<.25
		var got_air := false
		var saw_wings := false
		var reached := false
		var lift := false
		var smallest := 100.
		var previous: Vector3 = p.position
		var max_shift := 0.
		var braked := false
		_capture(i,"launch")
		Input.action_press("forward")
		Input.action_press("sprint")
		for tick in 348:
			if tick==jump_at:Input.action_press("jump")
			if i==2 and not braked and p.position.z<=-177.:
				# The updraft overshoots the roof without a deliberate flare.
				Input.action_release("forward")
				Input.action_press("back")
				braked=true
			await physics_frame
			var here: Vector3 = p.position
			max_shift=maxf(max_shift,previous.distance_to(here))
			previous=here
			smallest=minf(here.distance_to(landing),smallest)
			if not p.is_on_floor(): got_air=true
			if p.glide.lifting: lift=true
			if p.glide.active and p.glide.weight>.92:saw_wings=true
			if tick==jump_at+82:_capture(i,"air")
			if tick%36==0 and OS.has_environment("VISTA_TRACE"):print("TRANSIT ",i," ",tick," ",here," wings=",p.glide.active," lift=",p.glide.lifting)
			if got_air and p.is_on_floor() and tick>jump_at+4:
				reached=here.distance_to(landing)<7. and absf(landing.y-here.y)<.32
				break
			if here.y<landing.y-5.5:break
		Input.action_release("jump")
		Input.action_release("sprint")
		Input.action_release("back")
		Input.action_release("forward")
		await _ticks(4)
		_capture(i,"touch")
		var success := ready and saw_wings and reached and max_shift<.66 and (i!=2 or lift)
		if not success: failures+=1
		print("VISTA_TRANSIT ",i," ready=",ready," wings=",saw_wings," lift=",lift," landed=",reached," minDistance=",smallest," maxShift=",max_shift," p=",p.position)
	s.leave()
	g.queue_free()
	var end:=Time.get_ticks_msec()+465
	while Time.get_ticks_msec()<end:
		await process_frame
		OS.delay_msec(6)
	print("VISTA_FLIGHT failures=",failures)
	quit(0 if failures==0 else 1)
