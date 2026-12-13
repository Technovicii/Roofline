extends SceneTree
## Run from the repo: godot --headless --path . --script tests/player_validation.gd
## All checks simulate fixed physics steps using actual StaticBody3D geometry.
var p
var stage: Node3D
var events: Array[String] = []
var checks := 0
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(b: bool, desc: String) -> void:
	checks += 1
	if not b:
		fails += 1
		printerr("FAIL: ", desc, "; position=", p.global_position, " state=", p.state, " events=", events)
	else:
		print("OK ", desc)

func block(pos: Vector3, size: Vector3) -> void:
	var s := StaticBody3D.new()
	s.position = pos
	stage.add_child(s)
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	c.shape = box
	s.add_child(c)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func press(s: String) -> void:
	Input.action_press(s)

func rel(s: String) -> void:
	Input.action_release(s)

func run() -> void:
	for a in ["left","right","forward","back","jump","sprint","crouch","grab","view","restart"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
	stage = Node3D.new()
	root.add_child(stage)
	block(Vector3(0,-0.5,0),Vector3(110,1,110))
	block(Vector3(3,0.43,-2.4),Vector3(2,0.86,2))
	block(Vector3(7,0.94,-2.4),Vector3(2,1.88,2))
	block(Vector3(-7,0.43,-2.4),Vector3(2,0.86,2))
	block(Vector3(-7,2.18,-2.4),Vector3(3,0.3,2))
	block(Vector3(22,0.375,-1.55),Vector3(2.4,0.75,0.52))
	block(Vector3(26,0.76,-1.55),Vector3(2.2,1.52,0.52))
	block(Vector3(16,1.25,0),Vector3(2,2.5,5))
	p = load("res://game/player.gd").new()
	stage.add_child(p)
	p.set_comfort({"toggle_sprint": false}) # V3 route fixture
	p.action_performed.connect(func(s:String): events.append(s))
	p.respawn(Vector3(0,0.1,13))
	await ticks(12)
	check(p.is_on_floor(),"settles on authored floor")
	press("forward"); press("sprint")
	await ticks(43)
	check(p.get_speed()>8.9 and p.global_position.z<9.0,"sprint acceleration & forward direction")
	press("crouch"); await ticks(3)
	check(p.state=="slide" and p.capsule.height<1.0,"crouch at sprint enters slide with lower capsule")
	rel("crouch"); await ticks(2)
	press("jump"); await ticks(2); rel("jump")
	check(p.state=="jump" and p.velocity.y>6,"jump lifts body")
	await ticks(29)
	check(p.global_position.y>1.1,"airborne apex above 1 m")
	await ticks(9)
	press("crouch"); await ticks(2); rel("crouch")
	await ticks(14)
	check(events.has("落地翻滚"),"timed crouch before contact produces landing roll")
	rel("sprint");rel("forward")
	await ticks(42)
	press("view");await ticks(2);rel("view")
	check(p.is_first_person() and p.boom.spring_length==0 and not p.avatar_pivot.visible,"view switch hides only avatar and shortens camera")
	p.respawn(Vector3(3,0.04,-0.68))
	await ticks(15)
	check(not p._find_ledge().is_empty(),"low vault detects real top")
	press("grab");await ticks(2);rel("grab")
	check(p.state=="vault","low obstacle enters vault")
	await ticks(52)
	check(p.global_position.y>0.82 and p.global_position.z < -1.5 and p.is_on_floor(),"capsule stands on vault surface")
	p.respawn(Vector3(7,0.04,-0.68))
	await ticks(15)
	press("grab");await ticks(5);rel("grab");await ticks(11)
	check(p.state=="hang","taller edge enters stable hang")
	press("jump");await ticks(2);rel("jump")
	check(p.state=="climb","jump from hang engages mantle")
	await ticks(79)
	check(p.global_position.y>1.82 and p.global_position.z< -1.5 and p.is_on_floor(),"full climb physically clears ledge")
	p.respawn(Vector3(-7,0.04,-0.68));await ticks(15)
	check(p._find_ledge().is_empty(),"roof clearance rejects blocked finish")
	p.respawn(Vector3(12,0.04,-0.68));await ticks(15);press("grab");await ticks(2);rel("grab")
	check(p.state=="idle","open air never creates grab target")
	p.respawn(Vector3(16,2.55,0.8));await ticks(14)
	press("forward");press("sprint")
	var left_edge := false
	for i in 78:
		await ticks(1)
		if not p.is_on_floor():
			left_edge = true
			break
	check(left_edge and p.global_position.y > 2.1,"walks off elevated test roof")
	await ticks(1)
	press("jump"); await ticks(2); rel("jump")
	check(p.velocity.y > 6.0,"coyote jump accepted after leaving roof")
	rel("sprint");rel("forward")
	p.respawn(Vector3(12, 1.78, 2));await ticks(3)
	for i in 90:
		await ticks(1)
		if p.global_position.y < 0.39 and p.velocity.y < -5.0:
			break
	press("jump");await ticks(1);rel("jump")
	await ticks(7)
	check(p.velocity.y>4.0 and p.state=="jump","late airborne press buffered and fired upon landing")
	p.respawn(Vector3(9,0.08,0),Vector3.RIGHT);await ticks(4)
	check(p._forward().dot(Vector3.RIGHT)>.999,"respawn can face next course leg")
	p.respawn(Vector3(22,0.06,-0.47));await ticks(15)
	press("grab");await ticks(2);rel("grab")
	check(p.state=="vault","0.52 m deep tutorial hurdle can be vaulted")
	await ticks(75)
	check(p.global_position.y<0.05 and p.global_position.z< -1.87 and p.is_on_floor(),"thin hurdle clears to verified far landing")
	p.respawn(Vector3(26,0.06,-0.47));await ticks(15)
	press("grab");await ticks(4);rel("grab");await ticks(10)
	check(p.state=="hang","tall 0.52 m deep training wall accepts grab")
	press("jump");await ticks(2);rel("jump");await ticks(49)
	check(p.global_position.z< -1.45 and p.global_position.y>1.42,"mantle rises onto thin training wall")
	print("PASS_COUNT=",checks-fails,"/",checks)
	quit(1 if fails else 0)
