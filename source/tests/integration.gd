extends SceneTree
## Run using Godot 4.5.1: godot --headless --path . --script tests/integration.gd
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func frames(n: int) -> void:
	for _i in range(n):
		await physics_frame

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	check(game.phase == "menu" and paused, "main scene boots into pause-safe menu")
	check(game.gates.size() >= 4, "challenge exposes four or more ordered gates")
	game._save_file = "user://qa-integration.cfg"
	game.best = 0.0
	game._start_challenge()
	await frames(20)
	var p: CharacterBody3D = game.player
	check(p.is_on_floor(), "actual city start lands on rooftop collision")
	var initial := p.global_position
	Input.action_press("sprint")
	Input.action_press("forward")
	await frames(21)
	Input.action_release("forward")
	Input.action_release("sprint")
	check(initial.distance_to(p.global_position) > 0.5, "player moves with live city geometry")
	var first := bool(p.call("is_first_person"))
	Input.action_press("view")
	await frames(2)
	Input.action_release("view")
	check(bool(p.call("is_first_person")) != first, "V changes active camera")
	for i in range(game.gates.size()):
		var gate:Vector3 = game.gates[i]
		var ray := PhysicsRayQueryParameters3D.create(gate + Vector3(0,1.0,0), gate-Vector3(0,2.5,0), 1)
		var hits := p.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hits.is_empty(), "checkpoint %d has real ground collision" % (i+1))
		p.call("respawn", gate)
		await frames(3)
		check(game.current_gate == i+1, "gate %d advances only in order" % (i+1))
	check(game.phase == "finish" and game.best > 0.0, "finish overlay and local best record")
	game._restart()
	await frames(3)
	var start:Vector3 = game.checkpoint
	p.global_position = Vector3(0,-22,0)
	await frames(14)
	check(p.global_position.distance_to(start) < 1.5 and game._total_falls == 1, "fall respawns to current safe point")
	game._start_free()
	await frames(5)
	check(game.phase == "play" and game.free_run and is_zero_approx(game.elapsed), "free run does not start challenge timer")
	print("Integration failures: ", failures)
	quit(1 if failures else 0)
