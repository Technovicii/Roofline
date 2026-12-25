extends "res://tests/cinema_workshop.gd"
const K=preload("res://game/keybindings.gd")
func material_state(unit:Node3D)->Array:
	var result:=[]
	for part in unit.get_children():
		var col:=Color.WHITE
		if part.material_override is StandardMaterial3D:col=part.material_override.albedo_color
		result.append([part.transform,col])
	return result
func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-side-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(17)
	s=g.story
	var cfg:Array=K.DEFAULTS.duplicate()
	cfg[K.ACTIONS.find("grab")]=KEY_L
	K.install(cfg)
	var snapshot:={}
	for d in 3:
		await _menu(d)
		var desk=s.workshop
		for i in 2:
			var x:int=d*2+i
			var id:String=Bench.ID[x]
			var spot:=Vector3(desk.standing(x))
			g.player.respawn(spot+Vector3.UP*.14,-Bench.FACE[x])
			await _step(44)
			_check(s._nearest(g.player.global_position)==id and s.ui.tip.text.begins_with("L"),"mapped grab caption")
			var keyhash:=FileAccess.get_sha256(s.path) if FileAccess.file_exists(s.path) else ""
			var orig:Vector3=g.player.global_position
			# Temporarily switch to in-memory replay states; restore before advancing.
			s._replay_job=2
			_check(desk.offer(s,orig,-Bench.FACE[x])=="","replay blocked")
			s._replay_job=-1
			s.trials.active=1
			_check(desk.offer(s,orig,-Bench.FACE[x])=="","trial blocked")
			s.trials.active=-1
			Input.action_press("forward")
			_check(desk.offer(s,orig,-Bench.FACE[x])=="","movement blocked")
			Input.action_release("forward")
			await _tap(KEY_E)
			_check(s.flow=="play","E inactive after remap")
			await _tap(KEY_L)
			await _step(20)
			_check(s.flow=="workshop","L bound")
			if s.flow!="workshop":continue
			var panel=s.ui.screen
			for j:int in ANSWERS[x]:await click(panel.origin()+panel._socket(j).get_center())
			await _step(12)
			await _tap(KEY_ENTER)
			await _step(15)
			_check(desk.finished.has(x) and s.flow=="play","committed "+id)
			var after:=FileAccess.get_sha256(s.path) if FileAccess.file_exists(s.path) else ""
			_check(keyhash==after and not keyhash.is_empty(),"save exact hash unchanged")
			snapshot[x]=material_state(desk.mounts[x])
	K.install(K.DEFAULTS.duplicate())
	for d in 3:
		await _menu(d)
		for i in 2:
			var slot:int=d*2+i
			_check(snapshot.has(slot) and snapshot[slot]==material_state(s.workshop.mounts[slot]),"lamps and mechanisms survive travel "+str(slot))
	s.leave()
	await _step(24)
	_check(s.workshop.mounts.is_empty() and s.workshop.kit_mat==null and s.workshop.lamp_materials.is_empty(),"detached")
	g.queue_free()
	await _step(12)
	print("WORKSHOP_SAFETY %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
