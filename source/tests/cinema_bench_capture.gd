extends "res://tests/cinema_workshop.gd"
## Original first-person camera. In a native window, pass -- 0 [1 ... 5]
## and set YH_PHOTOS to a writable folder. Placement fixtures, not routes.
func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-tools-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(12)
	s=g.story
	for slot in 6:
		if not options.is_empty() and not str(slot) in options:continue
		var d:=slot>>1
		if s.flow!="play" or s.current!=d:await _menu(d)
		g.player.set_first_person(true)
		var p:Vector3=Bench.MOUNT[slot]+Bench.FACE[slot]*(1.1 if slot==0 else 1.26)
		p.y=Bench.FLOOR[slot]+.15
		g.player.respawn(p,-Bench.FACE[slot])
		g.player.pitch=[-.295,-.38,-.294,-.28,-.28,-.32][slot]
		await _step(48)
		_check(s._nearest(g.player.global_position)==Bench.ID[slot],"reachable "+str(slot))
		await _tap(KEY_E)
		await _step(18)
		_check(s.flow=="workshop","opened")
		if s.flow=="workshop":
			var panel=s.ui.screen
			shot("bench%d-start"%slot)
			for j:int in ANSWERS[slot]:
				await click(panel.origin()+panel._socket(j).get_center())
			await _step(20)
			_check(panel.model.valid(),"correct")
			shot("bench%d-service"%slot)
			await _tap(KEY_ENTER)
			await _step(18)
			_check(s.flow=="play" and s.workshop.finished.has(slot),"committed")
			shot("bench%d-finish"%slot)
		await _step(80)
	s.leave()
	await _step(5)
	g.queue_free()
	await _step(4)
	print("STREET_CAPTURE %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
