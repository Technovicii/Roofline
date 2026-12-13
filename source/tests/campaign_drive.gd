extends SceneTree
## End-to-end V4 acceptance. B, Enter, physical traversal, Enter ... until the
## final archive. No writes to runner position or velocity and no forced gates.
## The driver sets yaw like the mouse and issues regular movement inputs.
const LastMap = preload("res://game/campaign/summit.gd")
var game
var actor
var failures := 0
const CONTROLS := ["jump","grab","crouch","sprint","forward"]

func _initialize() -> void:
	call_deferred("_run")

func tap(k: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = pressed
		root.push_input(ev)

func _stop() -> void:
	for action in CONTROLS: Input.action_release(action)

func _run() -> void:
	var path := "user://relay-drive-%d.cfg" % Time.get_ticks_usec()
	game = load("res://main.tscn").instantiate()
	game._save_file = path
	root.add_child(game)
	actor = game.player
	for i in 3: await physics_frame
	tap(KEY_B)
	var gates := 0
	for chapter in 9:
		tap(KEY_ENTER)
		for i in 12: await physics_frame
		if game.phase != "play" or game.campaign.index != chapter:
			printerr("Chapter deployment failed: ", chapter+1)
			failures += 1
			break
		var data: Dictionary = game.campaign.data
		if chapter < 2: await _coast(data)
		elif chapter == 4: await _summit(data)
		else: await _rift(data)
		_stop()
		if game.phase != "chapter_done" or game.current_gate != data.gates.size() or game._total_falls != 0:
			printerr("Failed chapter ", chapter+1, " at gate ", game.current_gate, " / ", data.gates.size(), " pos ", actor.global_position, " phase ", game.phase, " retries ", game._total_falls)
			failures += 1
			break
		gates += game.current_gate
		print("Ch. %02d   %s   %d checkpoints   %.1f m    %.2f s   %d retries" % [chapter+1,game.campaign.ui.info.title,game.current_gate,game.campaign._distance,game.elapsed,game._total_falls])
	if failures == 0:
		tap(KEY_ENTER)
		tap(KEY_ESCAPE)
		if not game.city.is_inside_tree() or game.phase!="menu": failures += 1
		print("Campaign end-to-end: ",gates," checkpoints; city restored=",game.city.is_inside_tree())
	var save: String = game.campaign.archive.path
	for file in [path,save,save+".prev",save+".new"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("Campaign drive failures: ",failures)
	quit(int(failures > 0))

func _continue() -> bool:
	return game.phase == "play" and game._total_falls == 0

func _coast(d: Dictionary) -> void:
	Input.action_press("sprint")
	Input.action_press("forward")
	var target := 1
	var last_jump := -1
	var low := 0
	for step in range(d.route.size()*280):
		await physics_frame
		if actor.sprint_enabled(): Input.action_release("sprint")
		if not _continue(): return
		var pos: Vector3 = actor.global_position
		for key in ["jump","grab","crouch"]: Input.action_release(key)
		var diff: Vector3 = (d.route[target] - pos) * Vector3(1,0,1)
		if diff.length() < .97:
			target += 1
			if target >= d.route.size(): return
			diff = (d.route[target]-pos) * Vector3(1,0,1)
		actor.yaw = atan2(-diff.x,-diff.z)
		var line: Vector3 = (d.route[target] - d.route[target-1])*Vector3(1,0,1)
		var progress: float = (pos-d.route[target-1]).dot(line.normalized())
		if actor.is_on_floor() and d.gap_lengths[target-1] > .01 and progress > d.lip_distances[target-1]-1.35 and last_jump != target:
			last_jump = target
			Input.action_press("jump")
		if d.obstacles.has(target) and diff.length()<2.65:
			if d.obstacles[target]=="vault" and diff.length()<1.6: Input.action_press("grab")
			elif d.obstacles[target]=="slide": low=28
		if low>0:
			low-=1
			Input.action_press("crouch")

func _rift(d: Dictionary) -> void:
	var segment := 0
	var jumped := false
	var climbed := false
	Input.action_press("forward")
	Input.action_press("sprint")
	for step in 7200:
		await physics_frame
		if actor.sprint_enabled(): Input.action_release("sprint")
		if not _continue(): return
		var pos: Vector3 = actor.global_position
		for key in ["jump","grab","crouch"]: Input.action_release(key)
		var aim: Vector3 = (d.route[segment+1] - pos) * Vector3(1,0,1)
		if aim.length() < 1.06:
			segment += 1
			jumped = false
			climbed = false
			if segment+1 == d.route.size(): return
			aim = (d.route[segment+1]-pos) * Vector3(1,0,1)
		var move: Dictionary = d.moves[segment]
		var line: Vector3 = (move.to - move.from) * Vector3(1,0,1)
		var progress: float = (pos-move.from).dot(line.normalized())
		if move.kind=="wall" and progress>4: aim=line.normalized()
		actor.yaw = atan2(-aim.x,-aim.z)
		if progress>move.at:
			match move.kind:
				"jump","wall":
					if not jumped and actor.is_on_floor():
						Input.action_press("jump")
						jumped=true
				"slide":
					if progress<move.at+4.3: Input.action_press("crouch")
				"vault","climb":
					if progress<move.at+1.81 and not climbed: Input.action_press("grab")
					if actor.state=="hang":
						Input.action_press("jump")
						climbed=true
				"drop":
					if actor.velocity.y < -4.5: Input.action_press("crouch")

func _summit(d: Dictionary) -> void:
	for i in d.route.size()-1:
		_stop()
		if not _continue(): return
		var a: Vector3 = d.route[i]
		var b: Vector3 = d.route[i+1]
		var axis := ((b-a) * Vector3(1,0,1)).normalized()
		var e: Vector2 = LastMap.EXTENTS[i]
		var edge := minf(e.x / maxf(.001,absf(axis.x)),e.y / maxf(.001,absf(axis.z)))
		var jumped := false
		var climbed := false
		var brake := false
		Input.action_press("forward")
		if not actor.sprint_enabled(): Input.action_press("sprint")
		for frame in 340:
			if actor.sprint_enabled(): Input.action_release("sprint")
			if not _continue(): return
			var p: Vector3 = actor.global_position
			var progress := (p-a).dot(axis)
			var diff := (b-p)*Vector3(1,0,1)
			actor.yaw = atan2(-diff.x,-diff.z)
			Input.action_release("jump")
			if not LastMap.STEPS.has(i) and not jumped and progress>=edge-.66 and actor.is_on_floor():
				Input.action_press("jump")
				jumped=true
			if i==8 and progress>6.0 and progress<11.0: Input.action_press("crouch")
			else: Input.action_release("crouch")
			if i==9 and progress > 8.0 and not climbed:
				Input.action_press("grab")
				if actor.state=="hang":
					Input.action_press("jump")
					climbed=true
			if actor.is_on_floor() and diff.length() < 1.38 and absf(p.y-b.y)<.36:
				brake = true
				_stop()
			if brake and actor.velocity.length()<.20: break
			await physics_frame
