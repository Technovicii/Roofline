extends SceneTree
## Drive both chapters by steering and pressing the controller's real inputs.
## Each full run uses one spawn only. Separate local runs test optional paths.
var player
var failed := 0
var inputs := ["forward","back","left","right","sprint","jump","grab","view","crouch","restart","precision","dive","gear"]
var seen:Dictionary={}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for k in inputs:
		if not InputMap.has_action(k): InputMap.add_action(k)
	player=preload("res://game/player.gd").new()
	root.add_child(player)
	player.action_performed.connect(func(action):seen[action]=true)
	for code in ["station","foundry"]:
		var stage:=Node3D.new()
		root.add_child(stage)
		var data:Dictionary=load("res://game/campaign/"+code+".gd").build(stage)
		seen.clear()
		for key in inputs: Input.action_release(key)
		player.respawn(data.spawn,data.look)
		for i in 12: await physics_frame
		print(code,": ",data.length,"m, ",data.segments," instances, ",data.colliders," solids.")
		var pads:Array=data.gates+data.secrets
		for item in data.gear: pads.append(item.point)
		for p in pads:
			var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.80,p-Vector3.UP*.26,1)
			var hit:=root.world_3d.direct_space_state.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y-p.y+.1)>.052:
				printerr("Missing floor ",p)
				failed+=1
		await _drive(data)
		print("Observed moves ",seen.keys())
		if code=="station":
			await _extras(data,3,5.9,[7],[2,9,15])
		else:
			await _extras(data,11,6.1,[4,15],[3,9,16])
		stage.queue_free()
		await physics_frame
	print("Industrial route failures: ",failed)
	quit(int(failed>0))

func _extras(data:Dictionary,start:int,gap:float,wall_starts:Array,clue_turns:Array) -> void:
	# A local run starts on the common route and re-enters it on the far side.
	# No warp or velocity edits are used between these points.
	print("Diagonal shortcut")
	await _local([data.route[start],data.route[start+2]],0,gap)
	for i in wall_starts:
		print("Maintenance bypass ",i)
		var a:Vector3=data.route[i]
		var b:Vector3=data.route[i+1]
		var side:Vector3=(b-a).normalized().cross(Vector3.UP)*5.86
		await _local([a,a+side,b+side,b],1,4.1)
	for i in 3:
		print("Echo spur ",i+1)
		await _local([data.route[clue_turns[i]],data.secrets[i]],-1,0)

func _local(points:Array,jump_leg:int,gap:float) -> void:
	for key in inputs: Input.action_release(key)
	player.respawn(points[0],(points[1]-points[0]).normalized())
	for j in 12: await physics_frame
	var moves:Array=[]
	for i in range(points.size()-1):
		var at:float=(points[i].distance_to(points[i+1])-gap)*.50-.61
		moves.append({"kind":"jump" if i==jump_leg else "run","from":points[i],"to":points[i+1],"at":at})
	await _drive({"route":points,"gates":points.slice(1),"moves":moves,"death_y":-5.0})

func _drive(data:Dictionary) -> void:
	var index:=0
	var next_gate:=0
	var jumped:=false
	var climbing:=false
	var hidden_wall:=false
	Input.action_press("forward")
	Input.action_press("sprint")
	for frame in 7200:
		if frame==2: Input.action_release("sprint")
		await physics_frame
		var pos:Vector3=player.global_position
		for key in ["jump","crouch","grab"]:Input.action_release(key)
		if next_gate<data.gates.size() and pos.distance_to(data.gates[next_gate])<1.80:
			next_gate+=1
		var target:Vector3=data.route[index+1]
		var aim:=target-pos
		aim.y=0
		if aim.length()<1.06:
			index+=1
			jumped=false
			climbing=false
			hidden_wall=false
			if index+1==data.route.size():
				print("Passed ",next_gate,"/",data.gates.size()," gates on foot; time %.1fs."%(frame/60.0))
				if next_gate!=data.gates.size():failed+=1
				return
			aim=data.route[index+1]-pos
			aim.y=0
		var move:Dictionary=data.moves[index]
		var axis:Vector3=move.to-move.from
		axis.y=0
		axis=axis.normalized()
		var progress:float=(pos-move.from).dot(axis)
		if move.kind=="wall" and progress>4:
			aim=axis
			hidden_wall=true
		player.yaw=atan2(-aim.x,-aim.z)
		if progress>move.at:
			match move.kind:
				"jump","wall":
					if not jumped and player.is_on_floor():
						Input.action_press("jump")
						jumped=true
				"slide":
					if progress<move.at+4.3: Input.action_press("crouch")
				"vault","climb":
					if progress<move.at+1.81 and not climbing:
						Input.action_press("grab")
					if player.state=="hang":
						Input.action_press("jump")
						climbing=true
				"drop":
					if player.velocity.y < -4.5: Input.action_press("crouch")
		if pos.y<data.death_y or frame>=7199:
			printerr("Failed leg ",index," ",move.kind," at ",pos," state ",player.state," progress ",progress," wallAim ",hidden_wall)
			failed+=1
			return
