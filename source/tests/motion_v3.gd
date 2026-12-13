extends SceneTree
## Run at 60 physics ticks/second. Only input events move the real controller.
## An isolated, flat test lane and timing probes do not require a particular map.
const ACTIONS := ["forward","back","left","right","jump","sprint","view","crouch","grab"]
var player
var arena: Node3D
var events := []
var errors := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_test")

func _ok(verified: bool, caption: String) -> void:
	checks += 1
	if verified:
		print("PASS ",caption)
	else:
		printerr("FAIL ",caption," at ",player.position,", ",player.state,", ",events)
		errors += 1

func _frames(count: int) -> void:
	for i in count: await physics_frame

func _solid(center: Vector3, size: Vector3) -> void:
	var block := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	block.add_child(collision)
	block.position = center
	arena.add_child(block)

func _place(start: Vector3, facing := Vector3.FORWARD) -> void:
	for action in ACTIONS: Input.action_release(action)
	player.respawn(start, facing)
	await _frames(20)
	events.clear()

func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func _test() -> void:
	for key in ACTIONS:
		if not InputMap.has_action(key): InputMap.add_action(key)
	arena = Node3D.new()
	root.add_child(arena)
	_solid(Vector3(0,-1.5,6),Vector3(12,3,12))
	_solid(Vector3(10,-.5,6),Vector3(6,1,12))
	_solid(Vector3(10,-1,-2),Vector3(6,1,4))
	_solid(Vector3(20,-1.5,6),Vector3(6,3,12))
	_solid(Vector3(20,.33,.01),Vector3(6,.66,.18))
	_solid(Vector3(40,-1.0,0),Vector3(24,2,340))
	_solid(Vector3(40,.48,2),Vector3(4,.96,.56))
	_solid(Vector3(48,.93,0),Vector3(4,1.86,3.0))
	player = preload("res://game/player.gd").new()
	arena.add_child(player)
	player.set_comfort({"toggle_sprint": false}) # V3 route fixture
	player.action_performed.connect(func(action: String): events.append(action))
	await _place(Vector3(0,.06,.44))
	Input.action_press("crouch")
	await _frames(8)
	_ok(player.get_hint().contains("反身挂边"),"actionable ledge hint appears while crouched")
	await _tap("grab")
	await _frames(34)
	_ok(player.state=="hang" and player.position.y < -1.39 and player.position.y > -1.55 and player.position.z < -.33,"turn over a load-bearing edge")
	_ok(player._forward().dot(Vector3.BACK)>.996 and player.get_hint().contains("横移"),"turn finishes facing the climb")
	Input.action_release("crouch")
	Input.action_press("left")
	await _frames(13)
	Input.action_release("left")
	_ok(player.state=="hang" and player.position.x>.16,"reverse grip uses normal shimmy controls")
	await _tap("jump")
	await _frames(63)
	_ok(player.is_on_floor() and player.position.z>.23 and absf(player.position.y)<.06,"normal climb after a reverse grip")
	_ok(not events.has("借力接跳"),"first Space for a climb cannot trigger another jump")
	await _place(Vector3(0,.06,.5))
	Input.action_press("grab")
	await _frames(3)
	Input.action_press("crouch")
	await _frames(36)
	_ok(player.state=="hang" and events.count("抓住屋檐")==1,"second key order works without duplicate catches")
	Input.action_release("crouch")
	await _frames(3)
	await _tap("crouch")
	await _frames(12)
	_ok(player.state=="fall" and player.position.y < -1.64,"release on the outside of the slab")
	_ok(player._anticipate < .01,"no artificial landing preparation over a void")
	for lane in [10,20]:
		await _place(Vector3(lane,.05,.53))
		Input.action_press("crouch")
		await _frames(4)
		await _tap("grab")
		await _frames(36)
		_ok(not events.has("抓住屋檐") and player.position.z>.2,"reject blocked or shallow reverse grip %s" % lane)
	await _place(Vector3(40,.05,9.0))
	Input.action_press("forward")
	Input.action_press("sprint")
	Input.action_press("grab")
	for tick in 100:
		await physics_frame
		if player.state=="vault" and player._action_phase()>.63: break
	_ok(player.state=="vault","enter sprint vault")
	await _tap("jump")
	await _frames(8)
	_ok(events.count("借力接跳")==1 and player.state=="jump" and player.velocity.y>4.0 and player.position.y>1.3,"late Space chains from supported vault")
	_ok(player.get_speed()>7.8,"chain does not discard sprint momentum")
	await _tap("jump")
	await _frames(3)
	_ok(events.count("借力接跳")==1 and not events.has("起跳"),"no second impulse in free air")
	await _place(Vector3(48,.05,2.05))
	await _tap("grab")
	await _frames(14)
	await _tap("jump")
	for tick in 80:
		await physics_frame
		if player.state=="climb" and player._action_phase()>.69: break
	_ok(player.state=="climb","enter mantle")
	await _tap("jump")
	await _frames(7)
	_ok(events.count("借力接跳")==1 and player.velocity.y>3.0 and player.position.y>2.2,"mantle can feed into next jump")
	await _place(Vector3(40,.1,-10))
	await _sprint()
	print("Motion V3 checks: ", checks,"; failures: ",errors)
	quit(1 if errors else 0)

func _sprint() -> void:
	var v: Node3D = player.visual
	Input.action_press("forward")
	Input.action_press("sprint")
	var drift := 0.
	var count := 0
	var prev := Vector3.INF
	var planted := false
	for tick in 260:
		await physics_frame
		if tick<60: continue
		var sole: Vector3 = v.ankles[0].to_global(Vector3(0,-.078,-.065))
		var q: float = v.phase
		var in_stance := q > .022 and q < .18495
		if in_stance and planted:
			drift += absf(sole.z - prev.z)
			count += 1
		planted = in_stance
		prev = sole
	print("Sprint mean sole slip per sampled stance tick (m): ",drift/maxi(count,1)," / samples: ",count)
	_ok(count>18 and drift/maxi(count,1)<.015,"stance anchors hold the contact patch")
	await _tap("jump")
	var max_anticipation := 0.0
	for tick in 64:
		await physics_frame
		max_anticipation = maxf(max_anticipation,player._anticipate)
	_ok(max_anticipation>.60 and player.is_on_floor(),"prepare for a real landing before touching down")
	Input.action_press("crouch")
	await _frames(14)
	_ok(v.last_state=="slide" and v.pelvis.position.y<.4,"test starts in a deep slide")
	player.respawn(Vector3(0,.05,3))
	_ok(v.last_state=="idle" and v.pelvis.position.y>.82 and player._anticipate==0.0,"first post-respawn frame is upright with no stale pose")
