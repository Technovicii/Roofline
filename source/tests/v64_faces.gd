extends "res://tests/v64_workwear.gd"
## Same profile, two visits per street. Controlled body placements at
## actual standable sites; routed traversal is tested separately.
func _opening(a:Node3D) -> bool:
	var f:Vector3=-a.global_basis.z
	var actor_at:=a.global_position
	var space:=a.get_world_3d().direct_space_state
	for dist:float in [1.,2.3,3.7]:
		var pt:=actor_at+f*dist
		var q:=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*2.,pt-Vector3.UP*.25,1,[g.player.get_rid()])
		var floor_hit:=space.intersect_ray(q)
		if floor_hit.is_empty() or absf(floor_hit.position.y-pt.y)>.22:return false
		for dx:float in [-.24,.24,0.]:
			for h:float in [.4,1.22,1.78]:
				q.from=pt+a.global_basis.x*dx+Vector3.UP*h
				q.to=q.from-f*dist
				if not space.intersect_ray(q).is_empty():return false
	return true

func _look(id:String,side:float)->void:
	var actor:Node3D=s.stage.residents[id]
	var person:String=s.data().npcs[id].name
	var home:Vector3=actor.global_position
	var face:Vector3=-actor.global_basis.z
	var ok:=false
	for delta:float in [1.52,1.20,1.94,2.45,.94,.65]:
		var spot:=face.rotated(Vector3.UP,delta*side)
		g.player.respawn(home+spot*.99+Vector3.UP*.13,-spot)
		await _step(18)
		if g.player.is_on_floor() and (g.player.global_position-home).distance_to(spot*.99)<.12 and s._nearest(g.player.global_position)==id:
			ok=true
			break
	_check(ok,person+" reachable from side "+str(side))
	if not ok:return
	var toward:Vector3=g.player.global_position-home
	toward.y=0.
	toward=toward.normalized()
	await _tap(KEY_ENTER)
	await _step(13)
	_check(s.flow=="dialog" and s._talk_cam.current,"live dialog for "+person)
	if s.flow!="dialog":return
	_check((-actor.global_basis.z).dot(toward)>.999,"turns to runner "+person)
	await _close()
	_check((-actor.global_basis.z).dot(toward)>.999,"no snap on close")
	g.player.respawn(home+face*3.7+Vector3.UP*.14,-face)
	await _step(64)
	_check(g.player.is_on_floor() and g.player.global_position.distance_to(home+face*3.7)<.21,"visible approach "+person)
	_check((-actor.global_basis.z).dot(face)>.9999 and s.stage._return_to_work.is_empty(),"resumes on duty "+person)
	_check(actor.global_position.is_equal_approx(home),"stationary feet")

func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-facing-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	await _tap(KEY_F5)
	await _step(19)
	for pass_id in 2:
		for d in 3:
			await _menu(d)
			g.player.set_first_person(true)
			var st=s.stage
			var arrival:Vector3=(st.anchors.spawn-st.anchors.coordinator).normalized()
			_check((-st.residents.coordinator.global_basis.z).dot(arrival)>.98,"arrival "+str(d))
			for id in st.NPC_IDS:
				var actor:Node3D=st.residents[id]
				_check(_opening(actor),"free approach "+s.data().npcs[id].name)
				_check(actor.global_position.is_equal_approx(st.anchors[id]),"unchanged anchor "+str(id))
				await _look(id,1. if pass_id==0 else -1.)
			_check(st.residents.size()==[8,9,9][d] and s.marks[d]==[0,0,0],"no duplicate people or unintended tasks")
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(6)
	print("V64_FACES %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
