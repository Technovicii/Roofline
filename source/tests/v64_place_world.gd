extends "res://tests/v64_atlas_sessions.gd"
## Every authored new local sound must be reachable in released geography,
## not just the acoustic box fixture. Gather supported positions next to it.
const Ears=preload("res://game/openstory/place_ears.gd")

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-place-world-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(15)
	await _tap(KEY_F5)
	s = g.story
	var sound = g.get("sound")
	if DisplayServer.get_name()=="headless":
		# Native mode normally constructs this in Sound._ready(). Use the
		# identical speaker and sampler in the Dummy-backed test.
		sound._place=Ears.new()
		sound.add_child(sound._place)
		sound._real_audio=true
	var speaker: Node = sound.get("_place")
	_check(is_instance_valid(speaker),"story audio uses the shared local speaker")
	if not is_instance_valid(speaker): quit(1); return
	for town in range(3):
		await side(town)
		await _step(30)
		var cue: Array=Ears.DETAILS[town]
		var sound_at: Vector3=cue[1]
		var access:=Vector3.INF
		var direct:=false
		var ground: int=0
		var positions: Array[Vector3] = []
		for ix in range(-5,6):
			for iz in range(-5,6):
				var probe:=Vector3(sound_at.x+ix*1.6,sound_at.y+4.5,sound_at.z+iz*1.6)
				var ray:=PhysicsRayQueryParameters3D.create(probe,probe-Vector3.UP*10.,1,[s.p.get_rid()])
				var hit: Dictionary=s.p.get_world_3d().direct_space_state.intersect_ray(ray)
				if hit.is_empty() or not s._safe_footprint(hit.position): continue
				positions.append(hit.position)
		for feet in positions:
			var ear:=feet+Vector3.UP*1.5
			var delta: Vector3=sound_at-ear
			if delta.length()>float(cue[2])-.9: continue
			var ray:=PhysicsRayQueryParameters3D.create(ear,sound_at-delta.normalized()*.65,1,[s.p.get_rid()])
			var hit: Dictionary=s.p.get_world_3d().direct_space_state.intersect_ray(ray)
			ground+=1
			if not hit.is_empty() or (access.is_finite() and ear.distance_squared_to(sound_at)>=access.distance_squared_to(sound_at)): continue
			direct=true
			access=feet
		print("PLACE_PREREQ ",cue[0]," supported=",ground," direct=",direct," feet=",access)
		_check(ground>=8 and direct,"A naturally accessible point can hear "+str(cue[0]))
		if not direct: continue
		s.p.respawn(s.stage.ground(access),Vector3.RIGHT)
		await _step(50)
		_check(s.p.is_on_floor() and speaker.slot==1 and speaker.nearby and speaker.playing,"Physical runner reaches the new streamed source")
		_check(speaker.global_position.distance_squared_to(sound_at)<.001 and speaker.max_polyphony==1,"Sound stays on authored geometry, only one voice")
	g.call("_show_menu")
	_check(speaker.area==-1 and not speaker.stream,"Legacy menu releases all local loops")
	g.queue_free()
	await _step(9)
	print("V64_PLACE_WORLD checks=",checks," failures=",failed)
	quit(int(failed>0))
