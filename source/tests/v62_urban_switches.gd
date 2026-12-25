extends SceneTree
## Live switch/floor contracts for the four Wind-Carved neighbourhoods.
## F5 enters; checkpoints and the approach to each fixture are staged.
## Triggered interactions use the real on-foot interaction key, not writes to the
## mission mask. Outside the fixture paths below, do not infer speedrun times.
var g
var d
var p
var a
var checks := 0
var fails := 0

func _initialize() -> void:
	_test.call_deferred()

func tick(n:=4) -> void:
	for i in n: await physics_frame

func event(k:Key,down:bool) -> void:
	var key:=InputEventKey.new()
	key.physical_keycode=k
	key.keycode=k
	key.pressed=down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func press(k:=KEY_ENTER) -> void:
	event(k,true)
	event(k,false)
	await tick(3)

func advance() -> void:
	for i in range(32):
		if d.flow!="talk":break
		await press()
	await tick()

func ck(ok:bool,what:String) -> void:
	checks+=1
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",what)
	if not ok:print("  state ",d.chapter,"/",d.part," task ",d.tasks," done ",d.done," post ",d.post," ",d.flow," action ",d.available," pos ",p.position)

func fresh(c:int) -> void:
	d.start(c,true)
	await advance()
	ck(d.flow=="play" and a.active() and a.chapter==c and a.nodes().size()>=7,"chapter %d district at street level"%c)

func visible(tag:String,value:bool) -> bool:
	var meshes:Array=d.stage.place.find_children("*Cue_"+tag+"*","MeshInstance3D",true,false)
	var collision:Array=d.stage.place.find_children("*Cue_"+tag+"*","CollisionShape3D",true,false)
	if meshes.is_empty():return false
	for mesh in meshes:
		if mesh.visible!=value:return false
	for shape in collision:
		if shape.disabled==value:return false
	return true

func support(pt:Vector3) -> bool:
	var ray:=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*.303,pt-Vector3.UP*.303,1,[p.get_rid()])
	var hit:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.normal.y>.84 and absf(hit.position.y-pt.y)<.108

func staging(i:int) -> void:
	p.respawn(a.spawn(i),Vector3.FORWARD)
	await tick(10)

func touch(i:int) -> void:
	await staging(i)
	await press()
	await advance()

func straight_run(from:Vector3,to:Vector3,sprint:bool,what:String) -> void:
	# Not a navigation trace: this is a physical walk/sprint over the
	# middle of the new bridge, detecting void, wall and respawn.
	var dir:=Vector3(to.x-from.x,0,to.z-from.z).normalized()
	p.respawn(from+Vector3.UP*.046,dir)
	d.before=p.position
	await tick(8)
	var falls:int=d.faults
	if sprint: await press(KEY_SHIFT)
	event(KEY_W,true)
	var grounded:=0
	var total:=0
	var reached:=false
	for i in range(611):
		await physics_frame
		total+=1
		if p.is_on_floor():grounded+=1
		if d.faults!=falls or d.flow!="play" or p.position.y<minf(from.y,to.y)-1.:break
		if (to-p.position).dot(dir)<.18:
			reached=p.is_on_floor() and absf(p.position.y-to.y)<.14
			break
	event(KEY_W,false)
	ck(reached and float(grounded)/total>.96,what+(" sprint" if sprint else " run")+" %d/%d grounded"%[grounded,total])
	await tick(4)

func _test() -> void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-roofline-cues-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await tick(8)
	await press(KEY_F5)
	if not g.story_active():
		push_error("Failed F5")
		quit(1)
		return
	d=g.story
	p=g.player
	d.unlocked=9
	a=d.stage.urban
	await fresh(0)
	ck(visible("Posted",false) and visible("Archive",true),"empty sill and archived letter first")
	var carried=d.stage.cast[1].find_child("aqi_Envelope",true,false) as MeshInstance3D
	ck(is_instance_valid(carried) and carried.visible,"the letter is a hand layer, not the palm")
	await touch(2)
	await touch(4)
	ck(d.done==3 and not carried.visible and not d.stage.props[1].get_node("Letter").visible and d.stage.props[1].get_node("Table").visible,"hand-over removes the two presentations of one letter only")
	await staging(6)
	await press()
	await tick(6)
	ck(d.tasks==1 and d.done==3 and visible("Posted",true) and visible("Archive",true),"enter at the sill does not consume the bulletin")
	await press()
	ck(d.done==3 and d.flow=="play" and visible("Archive",true),"repeated action on same pad cannot skip the next objective")
	await staging(7)
	await press()
	ck(d.flow=="talk" and d.awaiting==2 and visible("Archive",true),"the next scene starts at the paper bag, not on the sill")
	await advance()
	ck(d.done==7 and visible("Archive",false) and visible("Posted",true),"archive now taken, letter remains")
	await fresh(1)
	var west:=Vector3(-19.77,.44,10.32)
	var east:=Vector3(19.77,.145,10.32)
	var station:=Vector3(3.631,0.,-14.87)
	ck(visible("WestWay",false) and visible("EastWay",false) and visible("StationWay",false),"three interview passages retracted")
	ck(not support(west) and not support(east) and not support(station),"unseen spans really are absent from physics")
	await touch(3)
	ck(d.done==2 and visible("StationWay",true) and support(station) and not support(east) and not support(west),"station first: side catwalk deployed, others still absent")
	for sprint in [false,true]:
		await straight_run(Vector3(3.631,0.,-32.),Vector3(3.631,0.,-2.),sprint,"station to plaza")
	await touch(5)
	ck(d.done==6 and visible("EastWay",true) and support(east) and not support(west),"worker opens east span only")
	await touch(1)
	ck(d.done==7 and visible("WestWay",true) and support(west) and support(east) and a.edges().size()==10,"market adds west approach, all interviews retained")
	await fresh(1)
	ck(not support(west) and not support(east) and not support(station),"same map replay drops every unlocked collider")
	await fresh(6)
	ck(visible("Sign",true) and visible("RestoredSign",false) and visible("Kite",true) and visible("Aloft",false),"chores start with sign and swallow at original sites")
	await touch(2)
	await touch(5)
	ck(d.tasks==0 and d.done==0,"uncollected tasks cannot be delivered")
	await touch(7)
	ck(d.tasks==1 and visible("Sign",false) and visible("RestoredSign",false),"remove station sign with its collider")
	d.start(6,false)
	await tick(9)
	ck(d.tasks==1 and visible("Sign",false) and not d.stage.props[1].get_node("StationSign").visible,"resume while carrying leaves the old hook empty")
	await touch(2)
	ck(bool(d.done&2) and visible("RestoredSign",true) and d.stage.props[1].get_node("StationSign").visible,"family receives the old station sign")
	await touch(8)
	ck(d.tasks==3 and visible("Kite",false) and visible("Aloft",false),"kite removed from mast but not yet delivered")
	await touch(5)
	ck(bool(d.done&16) and visible("Aloft",true),"kite takes flight again on delivery")
	await fresh(7)
	var start:=Vector3(-38.626,5.2,-41.48)
	var finish:=Vector3(-38.626,2.,-11.816)
	var middle:=Vector3(-38.626,3.6,-26.625)
	ck(visible("Dark",true) and visible("Lit",false) and not support(middle),"power off: no invisible ramp")
	ck(visible("Search",true) and visible("Found",false) and visible("Listen",true),"father still on the eastern radio deck; station calling")
	await touch(1)
	ck(d.tasks==0 and d.done==0,"reaching the mother is not enough before switching power")
	await touch(2)
	ck(d.tasks==1 and visible("Dark",false) and visible("Lit",true) and support(middle),"breaker enables lights and a real sloping return deck")
	for sprint in [false,true]:
		await straight_run(start,finish,sprint,"breaker down to western steps")
		await straight_run(finish,start,sprint,"stairs back to power")
	d.start(7,false)
	await tick(9)
	ck(d.tasks==1 and support(middle) and visible("Lit",true),"powered return route survives resume")
	await touch(1)
	ck(bool(d.done&1),"the illuminated stairs admit the family")
	await touch(3)
	ck(bool(d.done&2) and visible("Reply",true) and visible("Listen",false),"radio state changes after talking to Gu")
	await touch(7)
	ck(d.tasks==3 and visible("Found",true) and visible("Search",false) and d.stage.cast[92].visible,"contact at binoculars moves the father to reunion")
	await fresh(7)
	ck(not support(middle) and visible("Dark",true),"restarting the storm retracts the ramp")
	await touch(4)
	ck(d.tasks==2 and not support(middle) and visible("Found",true),"alternate direct radio meeting is independent of breaker")
	g._show_menu()
	await tick()
	print("URBAN_SWITCHES ",checks-fails,"/",checks)
	quit(int(fails!=0))
