extends SceneTree
var failures := 0
var checked := 0
func _check(ok: bool) -> void:
	checked += 1
	if not ok:
		failures += 1
		printerr("FAIL equipment check ",checked)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var actor := preload("res://game/runner.gd").new()
	root.add_child(actor)
	actor.set_skin("ferry")
	var wings := preload("res://game/v6_wings.gd").new()
	actor.spine.add_child(wings)
	wings.set_deployed(true)
	for i in 25:
		actor.set_pose("fall",9.,Vector3(0,-.9,-9.),1./60.)
		await process_frame
	print("GLIDE sleeve pitch=",actor.spine.rotation.x," wing pitch=",wings.global_rotation.x," extension=",wings.extension)
	_check(actor.spine.rotation.x<-.8 and absf(wings.global_rotation.x)<.2)
	_check(is_equal_approx(wings.extension,1.) and wings.visible)
	_check(wings._left != null and wings._right != null)
	_check(actor.set_memory_skin(true))
	_check(wings.get_parent() == actor.spine and actor.worn_skin == "school")
	_check(not wings.visible and not wings.deployed and is_zero_approx(wings.extension))
	_check(not actor._tether_active and not actor._flight_requested)
	wings.set_deployed(false)
	for i in 25:
		actor.set_pose("idle",0.,Vector3.ZERO,1./60.)
		await process_frame
	_check(not wings.visible and not wings.is_processing())
	_check(actor.set_memory_skin(false) and actor.worn_skin == "ferry")
	var target := Vector3(-.37,-.5,-9)
	actor.set_tether(target)
	for i in 16: actor.set_pose("jump",11.,Vector3(0,5.7,-11),1./60.)
	var fore: Vector3 = actor.wrists[0].global_position-actor.elbows[0].global_position
	var toward: Vector3 = target-actor.wrists[0].global_position
	print("TETHER dot = ",fore.normalized().dot(toward.normalized()))
	_check(fore.normalized().dot(toward.normalized())>.99)
	actor.set_tether(Vector3.ZERO)
	for i in 16: actor.set_pose("idle",0.,Vector3.ZERO,1./60.)
	_check(is_zero_approx(actor._draw_line) and is_zero_approx(actor._flight))
	var cord := preload("res://assets/v6/skins/cable.glb").instantiate()
	root.add_child(cord)
	var c: MeshInstance3D = cord.find_child("FlightCord",true,false)
	print("V6_FLIGHT / ", c.get_aabb())
	_check(absf(c.get_aabb().size.z-1.)<.006)
	print("V6_EQUIPMENT ",checked-failures,"/",checked)
	quit(1 if failures else 0)
