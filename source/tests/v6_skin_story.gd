extends SceneTree
## The narrative memory outfit is temporary: verify clothes survive an
## actual title-menu selection, entry into the story, flashback and return.
var g
var fail:=0
var count:=0
func _initialize(): _run.call_deferred()
func _step(n:=4):
	for i in n: await physics_frame
func _tap(k: Key):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k; e.physical_keycode=k; e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events()
		await _step(3)
func _check(ok: bool,re: String):
	count+=1
	if not ok: fail+=1
	print("PASS " if ok else "FAIL ",re)
func _run():
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-v6-memory-skins-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step()
	var p: CharacterBody3D=g.player
	var costume=p.visual
	var torso: Node3D=costume.spine
	var stored_shape: Shape3D=p.get_node("MovementCapsule").shape
	_check(costume.worn_skin=="ferry","fresh profile uses Lin Du Ferry")
	await _tap(KEY_F7)
	_check(g.wardrobe_active(),"title F7 enters wardrobe")
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	_check(not g.wardrobe_active() and costume.worn_skin=="foundry" and costume.skin_id=="foundry","choosing foundry commits a real modeled outfit")
	_check(p.get_node("MovementCapsule").shape==stored_shape and costume.spine==torso,"skin swap preserves movement, capsule and joint tree")
	await _tap(KEY_F5);await _tap(KEY_ENTER)
	if not g.story_active():
		_check(false,"production story controller available");quit(1);return
	for i in 15:
		if g.story.flow!="talk": break
		await _tap(KEY_ENTER)
	_check(g.story.flow=="play" and costume.worn_skin=="foundry","player outfit reaches the authored game scene")
	# Chapter seek is an explicit QA-only setup. Reload/memory skin switching
	# uses the production route path, not a test override of worn mesh data.
	g.story.unlocked=3
	g.story.start(3,true)
	g.story.part=1
	g.story.done=1
	_check(g.story._load_place() and costume.worn_skin=="school" and costume.skin_id=="foundry",
		"memory switches to the separately modeled school outfit without overwriting player selection")
	g._show_menu();await _step()
	_check(costume.worn_skin=="foundry" and not costume.memory_skin,"exiting memory restores chosen adult outfit")
	await _tap(KEY_F9)
	_check(g.escape.active and costume.worn_skin=="foundry","choice follows player into independent endless pursuit")
	g._show_menu()
	print("V6_SKIN_SCENES ",count-fail,"/",count)
	quit(1 if fail else 0)
