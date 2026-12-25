extends SceneTree
## Open interior fixtures stand in for roofs/walkways; production ray/capsule
## queries and R recovery run unchanged. Not a claim of a played quest route.
var g
var s
var tests := 0
var fails := 0
func _initialize() -> void: run.call_deferred()

func check(valid: bool, detail: String) -> void:
	tests += 1
	if not valid: fails += 1
	print("OK " if valid else "FAIL ",detail)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-recover-clearance-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	s=g.story
	s.open()
	s.travel(0)
	for i in 240:
		if s.flow=="play": break
		await process_frame
	check(s.flow=="play","market can be entered before placement")
	if s.flow!="play":
		quit(1);return
	var st: Node = s.stage
	var p: CharacterBody3D = g.player
	var street: Vector3 = st.anchors.spawn
	var at := Vector3(67.0,62.0,-30.0)
	var clear := at+Vector3(4.,0.,0.)
	var thin := at+Vector3(8.,0.,0.)
	st.collider(at+Vector3.DOWN*.2,Vector3(24.,.4,5.))
	st.collider(at+Vector3.UP*1.49,Vector3(3.,.4,3.))
	st.collider(thin+Vector3.UP*1.960,Vector3(3.,.2,3.))
	for i in 3: await physics_frame
	check(s._safe_footprint(street),"ordinary spawn still qualifies")
	check(s._safe_footprint(clear),"unobstructed raised deck is a valid anchor")
	check(s._safe_footprint(thin),"1.86 m ceiling still admits 1.78 m capsule plus sole clearance")
	check(not s._safe_footprint(at),"low structural lintel cannot be saved as standing anchor")
	check(not s._safe_footprint(at+Vector3(0.,0.,2.47)),"ledge fails multi-ray foot support")
	var moving := AnimatableBody3D.new()
	st.add_child(moving)
	moving.global_position=at+Vector3(0.,5.,0.)
	var piece := CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(2.,.4,2.)
	piece.position.y=-.2
	piece.shape=box
	moving.add_child(piece)
	for i in 3: await physics_frame
	check(not s._safe_footprint(moving.global_position),"moving tram or basket cannot become a static anchor")
	s._stable = st.ground(clear)
	p.respawn(st.ground(at),Vector3.FORWARD)
	p.call("_set_low",true)
	# Deliberately keep a crouched motor for the stationarity probe, independent
	# of controller remapping, while real physics establishes floor support.
	Input.action_press("crouch")
	for i in 58: await physics_frame
	Input.action_release("crouch")
	check(p.global_position.distance_to(at)<.2 and s.feet_planted(),"real physics stopped under lintel")
	check((s._stable as Vector3).distance_to(clear)<.1,"stable timer did not replace prior safe anchor")
	var e:=InputEventKey.new()
	e.keycode=KEY_R
	e.physical_keycode=KEY_R
	e.pressed=true
	root.push_input(e,true)
	await physics_frame
	check(p.global_position.distance_to(clear)<.15 and p.can_respawn_standing(p.global_position),"R recovers upright outside lintel")
	g.call("_show_menu")
	g.queue_free()
	for i in 8: await process_frame
	print("V64_RECOVERY_CLEARANCE checks=",tests," failures=",fails)
	quit(int(fails>0))
