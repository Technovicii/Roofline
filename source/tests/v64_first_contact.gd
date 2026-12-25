extends SceneTree
## Smoke real movement from the real spawn to each district coordinator.
var game: Node
var story: Node
var failures:=0
var checks:=0

func _initialize() -> void: test.call_deferred()
func ticks(n: int) -> void:
	for i in n: await physics_frame
func key(code: Key,down: bool) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code: Key) -> void:
	key(code,true)
	key(code,false)
	await ticks(4)
func expect(ok: bool,label: String) -> void:
	checks+=1
	if not ok: failures+=1
	print("OK " if ok else "FAIL ",label)
func test() -> void:
	game=load("res://main.tscn").instantiate()
	game.set("_save_file","user://v64-first-contact-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await ticks(9)
	story=game.get("story")
	await tap(KEY_F5)
	expect(story.get("flow")=="shelf","F5 opens the district shelf")
	for i in 3:
		story.call("travel",i)
		await ticks(22)
		var stage : Node3D=story.get("stage")
		if not is_instance_valid(stage) or story.get("flow")!="play":
			expect(false,"district did not start")
			continue
		var p:=game.get("player") as CharacterBody3D
		var title:=str(story.call("data").name)
		var start:=p.global_position
		var at:Vector3=stage.anchors.coordinator
		expect(p.is_on_floor(),title+" has grounded spawn")
		var to:=at-start
		p.set("yaw",atan2(-to.x,-to.z))
		key(KEY_W,true)
		for j in 140:
			await physics_frame
			var d:=p.global_position-at
			if Vector2(d.x,d.z).length()<1.38: break
		key(KEY_W,false)
		await ticks(7)
		expect(p.global_position.distance_to(start)>3.1 and p.global_position.distance_to(at)<2.4,title+" reaches resident using movement input")
		await tap(KEY_ENTER)
		expect(story.get("flow")=="dialog",title+" conversation opens within reach")
		if story.get("flow")=="dialog": await tap(KEY_ESCAPE)
		await tap(KEY_TAB)
		expect(story.get("flow")=="journal",title+" can open the map")
		if story.get("flow")=="journal": await tap(KEY_TAB)
	print("V64_FIRST_CONTACT %d/%d"%[checks-failures,checks])
	quit(1 if failures else 0)
