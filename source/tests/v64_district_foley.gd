extends "res://tests/v64_atlas_sessions.gd"
## Check real surfaces and the actual sample chosen by update_motion. Dummy
## audio can check routing, not the sound heard on a player's device.
const Sound = preload("res://game/sound.gd")

func underfoot(at: Vector3, material: int, label: String) -> void:
	s.p.respawn(at+Vector3.UP*.04,Vector3.FORWARD)
	await _step(12)
	var sound = g.sound
	var selected: int = sound._surface_at_step()
	_check(s.p.is_on_floor() and selected==material,label+" actual ground material "+str(selected))
	# Only the test drives the audio entry with a fixed walking cadence.
	var old: bool = sound._real_audio
	sound._real_audio = true
	sound.step_timer = 0.
	sound._ground_ticks = 1
	sound.update_motion(3.8,true,"walk",.02)
	sound._real_audio = old
	_check(sound.feet.stream==Sound.STORY_STEP[material][sound._step_index],label+" selects the correct step sample")
	sound.feet.stop()
	sound.feet.stream = null

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-foley-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(10)
	await _tap(KEY_F5)
	s = g.story
	await side(0)
	var basket: Node3D = s.stage.get_meta("v64_ropeway")
	await underfoot(basket.global_position,3,"moving capable market basket")
	# The same pooled shape resource can appear under two differently
	# finished boards. Verify the tag is read from that specific contact.
	var a: CollisionShape3D = s.stage.collider(Vector3(10,40,10),Vector3(4,.40,4))
	var b: CollisionShape3D = s.stage.collider(Vector3(15,40,10),Vector3(4,.40,4))
	a.set_meta(&"v64_footstep",0)
	b.set_meta(&"v64_footstep",3)
	_check(a.shape==b.shape,"fixture shares the unchanged geometric resource")
	await _step(4)
	await underfoot(Vector3(10,40.2,10),0,"tile shape with shared resource")
	await underfoot(Vector3(15,40.2,10),3,"timber shape with shared resource")
	await side(1)
	s.flow = "loading"
	s.stage.apply_results([15,0,0])
	s.flow = "play"
	await _step(7)
	await underfoot(Vector3(18.,.969,-131.27),3,"moored seven-number timber deck")
	await underfoot(Vector3(18.,.790,-127.25),1,"steel gangway")
	await side(2)
	var hoist := s.stage.find_child("EastPassenger",true,false) as Node3D
	_check(is_instance_valid(hoist),"station passenger lift mounted")
	if is_instance_valid(hoist): await underfoot(hoist.global_position,1,"lift steel grating")
	g.call("_show_menu")
	_check(g.sound._surface_at_step()==-1,"exiting story returns to untouched legacy footsteps")
	# Fixed-fps simulation can finish in less than one real Dummy mix block.
	# Let the last stop command be consumed before releasing its stream.
	OS.delay_msec(80)
	g.queue_free()
	await _step(12)
	print("V64_DISTRICT_FOLEY checks=",checks," failures=",failed)
	quit(int(failed>0))
