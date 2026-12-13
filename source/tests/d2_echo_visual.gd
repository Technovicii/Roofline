extends SceneTree
## Rollback removes sharing, not visual quality or the local PB save.
const Ghost = preload("res://game/pace_echo.gd")
const Actor = preload("res://game/player.gd")
var errors := 0

func _initialize() -> void:
	_start.call_deferred()

func _ok(value: bool, text: String) -> void:
	if not value: errors += 1
	print("PASS " if value else "FAIL ",text)

func _write(path: String, value: Dictionary) -> void:
	var fp := FileAccess.open(path,FileAccess.WRITE)
	fp.store_var(value)
	fp.close()

func _start() -> void:
	var p := "user://d2-private-pb-%d.echo" % Time.get_ticks_usec()
	var ghost := Ghost.new()
	var actor := Actor.new()
	root.add_child(ghost)
	root.add_child(actor)
	actor.set_physics_process(false)
	var samples := PackedVector3Array([Vector3(2,3,-5),Vector3(2,3,-6),
		Vector3(2,3,-7),Vector3(2,3,-8)])
	var data := {"format":2,"time":1.0,"path":samples,
		"facing":PackedFloat32Array([0,0,0,0]),"actions":PackedByteArray([4,4,4,4])}
	_write(p,data)
	ghost.prepare(p,1.0)
	ghost.advance(.071,.0167,actor)
	_ok(ghost.best_samples.size()==4 and ghost.visible and is_instance_valid(ghost._model),
		"V4 no-hint personal best still animates")
	var hints := PackedByteArray()
	hints.resize(40)
	hints[0]=100
	hints[10]=116
	data["hints"] = hints
	_write(p,data)
	ghost.prepare(p,1.0)
	ghost.advance(.035,.0167,actor)
	_ok(ghost._best_hints == hints and ghost._model != null,
		"V5 reads the local phase and contact hints")
	ghost.begin(actor)
	ghost.advance(.10,.0167,actor)
	ghost.save_best(2.0)
	ghost.prepare(p,2.0)
	_ok(ghost.best_samples.size()==2 and ghost._best_hints.size()==20, "Demo 2 writes two genuine pose samples")
	data.actions[1]=255
	_write(p,data)
	ghost.prepare(p,1.0)
	_ok(ghost.best_samples.is_empty() and not ghost.visible,"malformed local action record ignored")
	DirAccess.remove_absolute(p)
	quit(1 if errors else 0)
