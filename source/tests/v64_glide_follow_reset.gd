extends "res://tests/v64_glide_follow.gd"
func release_view()->void:
	release()
	await ticks(180)
	keep("idle")
	for delta_angle in [PI*.50,-PI*.50,-PI*.50,PI*.50]:
		var look:float=p.yaw+delta_angle
		for frame in 26:
			if turn(look,5.):break
			await physics_frame
	await ticks(75)
	note()
	check(p._follow_clamp==INF and p._follow_roof==INF and p._follow_span==0. and p._flank_limit>4.29 and p._wing_shoulder==0., "free look recovered; no stale low clamp")
	await tap(KEY_V)
	check(p.first_person and p._arm_distance==0. and p._follow_clamp==INF and not p.avatar_pivot.is_visible_in_tree(),"switch to first person clears the follow correction")
	await tap(KEY_V)
	await ticks(16)
	check(not p.first_person and p._arm_distance>.92 and p.avatar_pivot.is_visible_in_tree(),"return to a clean shoulder")
func run()->void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	physics_frame.connect(tick)
	still="still" in args
	if await visit(0):
		await press(127.20,13,77,.29)
		await release_view()
	if await visit(1):
		await traverse("chute",Vector3(9.61,0.,-7.81),Vector3(9.61,1.445,-26.95),[11.1],true,999.,[5.81,10.32])
		await release_view()
	physics_frame.disconnect(tick)
	head.queue_free()
	await report("COVER_RESET")
