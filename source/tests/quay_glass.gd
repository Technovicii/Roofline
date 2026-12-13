extends SceneTree
## Drive both early episodes with ordinary input and physics at 60 Hz.
## Each run starts once, with no warps or edits to speed/vertical impulses.
var player
var failures:=0
var stage:Node3D

func _initialize()->void:
	call_deferred("go")

func go()->void:
	for a in ["left","right","forward","back","jump","sprint","crouch","grab","view","restart"]:
		if not InputMap.has_action(a): InputMap.add_action(a)
	player=load("res://game/player.gd").new()
	root.add_child(player)
	player.set_comfort({"toggle_sprint": false}) # V3 route fixture
	for key in ["quay","glass"]:
		var path:="res://game/campaign/%s.gd"%key
		if not ResourceLoader.exists(path):
			failures+=1
			continue
		stage=Node3D.new()
		root.add_child(stage)
		var info:Dictionary=load(path).build(stage)
		await physics_frame
		await physics_frame
		var space:=root.world_3d.direct_space_state
		for p in info.gates+info.secrets+[info.spawn]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.9,p-Vector3.UP*.35,1))
			if hit.is_empty() or absf(hit.position.y-p.y+.1)>.04:
				printerr("Bad checkpoint ",p," contact ",hit.get("position"))
				failures+=1
		await drive(key,info)
		await secrets(key,info)
		stage.queue_free()
		await process_frame
		await physics_frame
	print("Quay and Glass physical checks: ",failures," failures")
	quit(1 if failures else 0)

func drive(key:String,data:Dictionary)->void:
	for a in ["jump","sprint","forward","grab","crouch"]: Input.action_release(a)
	player.respawn(data.spawn,data.look)
	await physics_frame
	for i in 6: await physics_frame
	Input.action_press("sprint")
	Input.action_press("forward")
	var n:=0
	var hit:=0
	var last_jump:=-1
	var dist:=0.0
	var waiting:=0
	var route:Array=data.route
	var side_actions:Dictionary=data.obstacles
	var previous:=Vector3.ZERO
	for frame in range(route.size()*270):
		await physics_frame
		var pos:Vector3=player.global_position
		Input.action_release("jump")
		Input.action_release("grab")
		Input.action_release("crouch")
		if hit<data.gates.size() and pos.distance_to(data.gates[hit])<1.7: hit+=1
		if pos.y<data.death_y:
			printerr(key," fell before ",n," at ",pos)
			failures+=1
			return
		var move:Vector3=route[n]-pos
		move.y=0
		if move.length()<.97:
			n+=1
			if n==route.size():
				if hit!=data.gates.size(): failures+=1
				print(key," ",snappedf(dist,.1)," m, ",hit," gates, ",snappedf(frame/60.,.1)," s; no resets")
				return
			dist+=route[n-1].distance_to(route[n])
			move=route[n]-pos
			move.y=0
		player.yaw=atan2(-move.x,-move.z)
		if n>0:
			var d:Vector3=(route[n]-route[n-1])
			d.y=0.
			d=d.normalized()
			var progress:float=(pos-route[n-1]).dot(d)
			var lip:float=data.lip_distances[n-1]
			if player.is_on_floor() and data.gap_lengths[n-1]>.01 and progress>lip-1.35 and last_jump!=n:
				last_jump=n
				Input.action_press("jump")
			if side_actions.has(n) and move.length()<2.65:
				if side_actions[n]=="vault":
					if move.length()<1.6: Input.action_press("grab")
				if side_actions[n]=="slide":
					Input.action_press("crouch")
					waiting=28
			if waiting>0:
				waiting-=1
				Input.action_press("crouch")
		if frame%600==599 and pos.distance_to(previous)<.1:
			break
		if frame%600==599: previous=pos
	printerr(key," timeout on route ",n," at ",player.global_position," state ",player.state," next ",route[n])
	failures+=1

# The lighthouse notes are real side branches. In a separate independent
# scenario, prove the two-way jump from each of the six nearest deck centers.
func secrets(key:String,data:Dictionary)->void:
	var count:=0
	var indices:=[2,7,12] if key=="quay" else [2,10,18]
	for j in 3:
		var a:Vector3=data.route[indices[j]]
		var b:Vector3=data.secrets[j]
		if await detour(a,b):
			count+=1
		if await detour(b,a):
			count+=1
	if count!=6: failures+=1
	print(key," side jumps completed: ",count,"/6")

func detour(source:Vector3,destination:Vector3)->bool:
	for a in ["jump","sprint","forward","grab","crouch"]: Input.action_release(a)
	var d:=destination-source
	d.y=0.
	d=d.normalized()
	player.respawn(source-d*1.3,d)
	for i in 6: await physics_frame
	Input.action_press("sprint")
	Input.action_press("forward")
	var jumped:=false
	for frame in 145:
		await physics_frame
		var pos:Vector3=player.global_position
		var left:float=(destination-pos).dot(d)
		Input.action_release("jump")
		if not jumped and (pos-source).dot(d)>1.60:
			Input.action_press("jump")
			jumped=true
		if left<1.45: Input.action_release("forward")
		if absf(left)<1.6 and absf(pos.y-destination.y)<.22 and player.is_on_floor(): return true
	printerr("Bridge failed ",source," to ",destination," / ",player.global_position)
	return false
