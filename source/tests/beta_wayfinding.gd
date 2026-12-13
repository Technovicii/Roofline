extends SceneTree
const Wayfinder = preload("res://game/wayfinder.gd")
var failures := 0

func _initialize() -> void: _run.call_deferred()

func _check(ok: bool,name: String) -> void:
	print("PASS " if ok else "FAIL ",name)
	if not ok: failures+=1

func _frames() -> void:
	for i in 3: await process_frame

func _run() -> void:
	root.size=Vector2i(1280,720)
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	var compass:=Wayfinder.new()
	root.add_child(compass)
	await _frames()
	_check(not compass.marker.is_processing(),"inactive waypoint performs no projection")
	compass.update_target(true,Vector3(0,0,-12))
	await _frames()
	var marker=compass.marker
	var arrow=marker.get_child(0)
	var diamond=marker.get_child(1)
	var before: Vector2=diamond.position
	_check(marker.is_processing() and diamond.visible and not arrow.visible,"forward target uses retained diamond")
	camera.position.x=1.25
	await _frames()
	_check(diamond.visible and diamond.position.distance_to(before)>9.0,"diamond follows render-camera translation")
	compass.update_target(true,Vector3(8,0,12),true)
	await _frames()
	_check(not diamond.visible and arrow.visible and is_finite(arrow.rotation),"behind target switches to retained edge arrow")
	_check(marker.world_target==Vector3(8,0,12) and arrow.modulate==Color("7cf7df"),"exploration accent remains distinct")
	compass.update_target(false,Vector3.ZERO)
	_check(not marker.is_processing() and not diamond.visible and not arrow.visible,"disabling stops all per-frame marker work")
	quit(1 if failures else 0)
