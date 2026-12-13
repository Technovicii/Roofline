extends SceneTree
## Physical acceptance test. Only the starting teleport and explicit checkpoint
## retries use respawn. No velocity/transform overrides on the continuous run.
const Map = preload("res://game/campaign/summit.gd")
var stage:Node3D
var runner:CharacterBody3D
var info:Dictionary
var failures:=0
var observed:={}
var duration:=0
var coords:=Vector3.ZERO

func _initialize()->void:
	call_deferred("_start")

func _start()->void:
	for a in ["left","right","forward","back","jump","sprint","crouch","grab","view","restart"]:
		if not InputMap.has_action(a):InputMap.add_action(a)
	stage=Node3D.new()
	root.add_child(stage)
	info=Map.build(stage)
	runner=preload("res://game/player.gd").new()
	root.add_child(runner)
	runner.set_comfort({"toggle_sprint": false}) # V3 route fixture
	runner.connect("action_performed",func(t): observed[t]=observed.get(t,0)+1)
	for i in 3: await physics_frame
	var points:Array=info.route+info.secrets
	for p in points:
		var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.84,p-Vector3.UP*.25,1))
		if hit.is_empty() or absf(hit.position.y-p.y+.10)>.04:
			printerr("Unsafe standing pocket at ",p," hit ",hit.get("position",Vector3.ZERO))
			failures+=1
	runner.call("respawn",info.spawn,info.look)
	for i in 12: await physics_frame
	var hits:=0
	var length:=0.
	for i in info.route.size()-1:
		var a:Vector3=info.route[i]
		var b:Vector3=info.route[i+1]
		length+=a.distance_to(b)
		var success:bool=await _drive(i,a,b)
		if not success:break
		if b in info.gates:
			hits+=1
	_stop()
	if hits!=info.gates.size() or not observed.has("滑铲") or not observed.has("攀上屋顶"): failures+=1
	print("Summit: ",hits," gates, %.1f m on continuous line in %d physics frames. "%[length,duration],observed)
	for i in info.secrets.size():
		var index:int=[1,12,19][i]
		var a:Vector3=info.route[index]
		var b:Vector3=info.secrets[i]
		runner.call("respawn",a,b-a)
		for k in 9: await physics_frame
		var go:bool=await _drive(-1,a,b,Map.EXTENTS[index].x)
		if not go:continue
		var gap:float=absf(b.x-a.x)-Map.EXTENTS[index].x-3.75
		var ext:float=3.75+(gap-4.1 if gap>4.8 else 0.)
		await _drive(-1,b,a,ext)
	await _ferry_check()
	print("Summit failures: ",failures)
	quit(1 if failures else 0)

func _stop()->void:
	for action in ["jump","forward","sprint","grab","crouch"]:Input.action_release(action)

func _drive(i:int,a:Vector3,b:Vector3,custom_span:=0.)->bool:
	_stop()
	var direct:Vector3=(b-a)*Vector3(1,0,1)
	var d:=direct.normalized()
	var length:=direct.length()
	var edge:=custom_span
	if i>=0:
		var e:Vector2=Map.EXTENTS[i]
		edge=minf(e.x/maxf(.001,absf(d.x)),e.y/maxf(.001,absf(d.z)))
	var action:=false
	var mantle:=false
	var jumping:=not Map.STEPS.has(i)
	var braking:=false
	Input.action_press("forward")
	Input.action_press("sprint")
	for j in 340:
		var p:Vector3=runner.global_position
		var pos:=(p-a).dot(d)
		var delta:=(b-p)*Vector3(1,0,1)
		runner.set("yaw",atan2(-delta.x,-delta.z))
		Input.action_release("jump")
		if jumping and pos>=edge-.66 and not action and runner.is_on_floor():
			Input.action_press("jump")
			action=true
		if i==8 and pos>6.0 and pos<11.0: Input.action_press("crouch")
		else: Input.action_release("crouch")
		if i==9 and pos>8.0 and not mantle:
			Input.action_press("grab")
			if runner.get("state")=="hang":
				Input.action_press("jump")
				mantle=true
		if runner.is_on_floor() and delta.length()<1.38 and absf(p.y-b.y)<.36:
			braking=true
			_stop()
		if braking and runner.get("velocity").length()<.2:
			if delta.length()<1.6: return true
			break
		if p.y<minf(a.y,b.y)-2.0: break
		await physics_frame
		duration+=1
	printerr("Summit leg ",i," failed at ",runner.global_position," aiming for ",b, " state=",runner.get("state")," action=",action)
	failures+=1
	_stop()
	return false

func _ferry_check()->void:
	_stop()
	var car:=stage.get_node("WindRailShortcut") as AnimatableBody3D
	var approach:=Vector3(-33.60,18.75,-61.55)
	runner.call("respawn",approach,Vector3.BACK)
	for i in 8: await physics_frame
	# Start a short hop while the deck is still inbound. Release the stick only
	# after moving off the lip, so the approach is a normal walking jump.
	var boarded:=false
	var departed:=false
	var launched:=false
	for frame in 720:
		await physics_frame
		Input.action_release("jump")
		var p:=runner.global_position
		var rel:=p-car.position
		if not launched and car.position.z<=-51.86 and car.get_constant_linear_velocity().z<=0.0:
			if sin(car.get("time")*1.27)>0.0:continue
			launched=true
			Input.action_press("forward")
		if launched and not boarded and p.z>=-58.70 and p.z<=-58.33 and runner.is_on_floor():
			Input.action_press("jump")
		if not boarded and launched and p.z>-57.4 and absf(rel.z)<1.65 and runner.is_on_floor():
			boarded=true
			_stop()
		if boarded and not departed and car.position.z>-43.76:
			Input.action_press("forward")
			Input.action_press("jump")
			departed=true
		if departed and p.z>=-35.52 and runner.is_on_floor():
			print("Summit express: boarded, rode, disembarked at ",p)
			_stop()
			return
		if p.y<15:break
	printerr("Shuttle shortcut failed at ",runner.global_position," car ",car.position," boarded ",boarded," departed ",departed)
	failures+=1
