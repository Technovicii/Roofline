extends SceneTree
## Drive both chapters by steering and pressing the controller's real inputs.
## One respawn at each start; no mid-run teleports or velocity writes. The second
## pass follows the accessible routes and collects every clue and pickup.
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
	player.set_comfort({"toggle_sprint": true})
	player.action_performed.connect(func(action):seen[action]=true)
	for code in ["harborwind","nightarray"]:
		var stage:=Node3D.new()
		root.add_child(stage)
		var data:Dictionary=load("res://game/campaign/"+code+".gd").build(stage)
		seen.clear()
		for key in inputs: Input.action_release(key)
		player.respawn(data.spawn,data.look)
		for i in 12: await physics_frame
		print(code,": ",data.length,"m, ",data.segments," instances, ",data.colliders," solids.")
		var feet:Array[Vector3] = data.gates+data.secrets
		for pickup:Dictionary in data.gear: feet.append(pickup.point)
		for p in feet:
			var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.80,p-Vector3.UP*.26,1)
			var hit:=root.world_3d.direct_space_state.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y-p.y+.1)>.052:
				printerr("Missing floor ",p)
				failed+=1
		await _drive(data,false)
		print("Observed moves ",seen.keys())
		for key in inputs: Input.action_release(key)
		player.respawn(data.spawn,data.look)
		for i in 12: await physics_frame
		await _drive(_tour(data),true)
		stage.queue_free()
		await physics_frame
	print("Expedition route failures: ",failed)
	quit(int(failed>0))

func _detour(track:Dictionary,b:Vector3) -> void:
	var a:Vector3=track.route[-1]
	track.moves.append({"kind":"detour","at":0.0,"from":a,"to":b})
	track.route.append(b)

func _tour(data:Dictionary) -> Dictionary:
	var track:=data.duplicate(true)
	track.route.clear()
	track.moves.clear()
	track.route.append(data.spawn)
	for i in data.moves.size():
		var a:Vector3=data.route[i]
		var b:Vector3=data.route[i+1]
		var step:Dictionary=data.moves[i]
		for clue:Vector3 in data.secrets:
			if a.distance_to(clue)<10.:
				_detour(track,clue)
				_detour(track,a)
		if step.kind=="wall":
			var side:Vector3=(b-a).normalized().cross(Vector3.UP)*6.05
			_detour(track,a+side)
			_detour(track,b+side)
			_detour(track,b)
		else:
			track.moves.append(step)
			track.route.append(b)
	return track

func _drive(data:Dictionary,explore:bool) -> void:
	var began:=Engine.get_physics_frames()
	var picked:Dictionary={}
	var clues:Dictionary={}
	var index:=0
	var next_gate:=0
	var jumped:=false
	var climbing:=false
	var hidden_wall:=false
	Input.action_press("forward")
	Input.action_press("sprint")
	for frame in 7200:
		await physics_frame
		var pos:Vector3=player.global_position
		for key in ["jump","crouch","grab","sprint"]:Input.action_release(key)
		if explore:
			for clue:Vector3 in data.secrets:
				if pos.distance_to(clue)<1.46: clues[clue]=true
			for pickup:Dictionary in data.gear:
				if not picked.has(pickup.point) and pos.distance_to(pickup.point)<1.55 and player.use_gear(pickup.kind):
					picked[pickup.point]=true
		if next_gate<data.gates.size() and pos.distance_to(data.gates[next_gate])<1.80:
			next_gate+=1
		var target:Vector3=data.route[index+1]
		var aim:=target-pos
		aim.y=0
		if aim.length()<1.06:
			if explore and index+1<data.moves.size() and (data.moves[index].kind=="detour" or data.moves[index+1].kind=="detour" or data.moves[index].to-data.moves[index].from!=data.moves[index+1].to-data.moves[index+1].from):
				Input.action_release("forward")
				for j in 24: await physics_frame
				pos=player.global_position
				Input.action_press("forward")
			index+=1
			jumped=false
			climbing=false
			hidden_wall=false
			if index+1==data.route.size():
				print("Passed ",next_gate,"/",data.gates.size()," gates on foot; time %.1fs."%((Engine.get_physics_frames()-began)/60.0))
				if next_gate!=data.gates.size():failed+=1
				if explore:
					print("Accessible line pickups used: ",picked.size(),"; clues touched: ",clues.size())
					if picked.size()!=3 or clues.size()!=3:failed+=1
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
