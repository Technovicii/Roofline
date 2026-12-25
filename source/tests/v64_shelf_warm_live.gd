extends "res://tests/v64_atlas_sessions.gd"
## A native (not headless) acceptance test for actual shelf prewarming.
## Disable drawing if required on software GL: this checks the resource queue,
## the real F5 and Enter/escape flow, not the visible transition.
func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-shelf-warm-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await _step(14)
	if DisplayServer.get_name()=="headless":
		print("V64_SHELF_WARM_NATIVE skipped: requires a display")
		g.queue_free()
		await _step(5)
		quit(0)
		return
	g.set("_graphics_economy",false)
	await _tap(KEY_F5)
	s = g.story
	_check(s.flow=="shelf" and s._shelf_warm_town==0,"real F5 schedules the first district after a short dwell")
	var limit: int = Time.get_ticks_msec()+11000
	while not s._warm.retained.has(s._warm.ASSETS[0][0]) and Time.get_ticks_msec()<limit: await process_frame
	_check(s.flow=="shelf" and s._warm.retained.has(s._warm.ASSETS[0][0]),"read the shelf while the actual market scene arrives")
	# Wait for both intended resources rather than any unrelated pending item.
	while s._warm.retained.size()<2 and Time.get_ticks_msec()<limit: await process_frame
	var n: int = s._warm.retained.size()
	_check(n==2 and s._warm.pending.is_empty(),"only the intended district resources are warm")
	await _tap(KEY_ENTER)
	limit = Time.get_ticks_msec()+11000
	while s.flow=="loading" and Time.get_ticks_msec()<limit: await process_frame
	_check(s.flow=="play" and s.current==0 and s._warm.retained.is_empty(),"real Enter consumes the exact warmed district and releases the extra references")
	g.call("_show_menu")
	g.set("_graphics_economy",true)
	await _tap(KEY_F5)
	await _step(58)
	_check(s.flow=="shelf" and s._shelf_warm_town<0 and s._warm.wanted.is_empty() and s._warm.retained.is_empty(),"economy shelf performs no speculative loading")
	await _tap(KEY_ESCAPE)
	_check(not s.active and s._warm.wanted.is_empty(),"exit drops ownership without opening a district")
	g.queue_free()
	await _step(12)
	print("V64_SHELF_WARM_NATIVE checks=",checks," failures=",failed)
	quit(int(failed>0))
