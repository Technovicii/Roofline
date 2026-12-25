extends SceneTree
## A deterministic acoustic fixture, plus the exact packaged clips. Real
## positions belong to authored places; this wall isolates the shadow test.
const Ears = preload("res://game/openstory/place_ears.gd")
var checks := 0
var failed := 0

func _initialize() -> void: _run.call_deferred()

func _check(condition: bool, note: String) -> void:
	checks+=1
	if not condition:
		failed+=1
		push_error(note)

func _step(n: int) -> void:
	for _i in n: await physics_frame

func _run() -> void:
	var floor := Node3D.new()
	root.add_child(floor)
	var walker := CharacterBody3D.new()
	floor.add_child(walker)
	var ear := Camera3D.new()
	floor.add_child(ear)
	ear.current = true
	var local := Ears.new()
	floor.add_child(local)
	_check(local.bus==&"Master" and local.max_polyphony==1,"One positional voice on Master")
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.,5.,.4)
	var panel := CollisionShape3D.new()
	panel.shape = box
	wall.add_child(panel)
	floor.add_child(wall)
	wall.collision_layer = 0
	for i in 3:
		var spec: Array = Ears.NOTES[i]
		var resource := load("res://assets/v64/places/%s.ogg"%str(spec[0])) as AudioStreamOggVorbis
		_check(resource!=null and absf(resource.get_length()-14.)<.03,"Original continuous loop is actually exported %s"%spec[0])
		local.select_town(i)
		var source: Vector3 = spec[1]
		_check(local.global_position==source and local.max_distance==spec[2] and not local.playing,"Fixed scene position and no automatic playback")
		local.listen(walker,source+Vector3.BACK*45.)
		_check(not local.nearby and not local.stream,"Outside local area means no audio load")
		var on_foot := source+Vector3(0.,1.55,5.)
		walker.position = on_foot-Vector3.UP*1.55
		ear.position = on_foot
		local.listen(walker,on_foot)
		_check(local.nearby and not local.covered and local.playing and local.stream.loop,"Approach switches on the loop once")
		for f in 70: local.mix(1./60.,true)
		var unobstructed: float = local.volume_db
		wall.position = source+Vector3(0.,1.1,2.6)
		wall.collision_layer = 1
		await _step(3)
		local.listen(walker,on_foot)
		for f in 70: local.mix(1./60.,true)
		_check(local.covered and local.playing and local.volume_db<unobstructed-8.,"Solid wall softens weather without audible restart")
		local.listen(walker,source+Vector3.BACK*45.)
		for f in 125: local.mix(1./60.,true)
		_check(not local.playing and not local.nearby,"Departure fades the source then stops its voice")
		# Fixed-FPS headless resolves simulated fades faster than the Dummy
		# mixer consumes its pending stop. Flush one real audio buffer.
		OS.delay_msec(95)
		wall.collision_layer = 0
		await _step(3)
	for i in 3:
		local.select_town(i)
		var primary: Vector3 = Ears.NOTES[i][1]
		var corner: Array = Ears.DETAILS[i]
		var secondary: Vector3 = corner[1]
		var alternate := load("res://assets/v64/places/%s.ogg"%str(corner[0])) as AudioStreamOggVorbis
		_check(alternate!=null and absf(alternate.get_length()-14.)<.03,"New landmark loop shipped: "+str(corner[0]))
		if alternate==null: continue
		local.listen(walker,primary+Vector3.UP*1.5)
		for f in 75: local.mix(1./60.,true)
		var old: AudioStream = local.stream
		local.listen(walker,secondary+Vector3.UP*1.5)
		_check(local.slot==0 and local.global_position==primary and local.stream==old and not local.nearby,"The departure doesn't teleport an audible emitter")
		for f in 130: local.mix(1./60.,true)
		OS.delay_msec(95)
		await _step(3)
		local.listen(walker,secondary+Vector3.UP*1.5)
		_check(local.slot==1 and local.global_position==secondary and local.playing and local.stream!=old,"Second place begins from its own physical location")
		var gain: float = local.volume_db
		for f in 120: local.mix(1./60.,false)
		_check(local.nearby and local.volume_db>gain and local.volume_db<float(corner[3])-7.4,"Dialogue ducks the single local sound")
	local.select_town(-1)
	_check(local.area==-1 and not local.stream and not local.playing,"Legacy modes release this town's stream")
	floor.queue_free()
	await process_frame
	print("V64_PLACE_EARS checks=%d failures=%d"%[checks,failed])
	quit(1 if failed else 0)
