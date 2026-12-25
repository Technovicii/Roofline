extends "res://tests/v64_workwear.gd"
## Position fixtures for the journal. No state or inventory cheats. Verify
## a nearer non-photo entrance cannot inherit an accepted main route card.
func _photo():
	return s.ui.paper_atlas.get_node_or_null("StreetPhoto")

func _alternate(id:String) -> void:
	var note:Dictionary=s.nav.book[id]
	for spot in [note,note.alternate]:
		var entry:Vector3=spot.via
		var nameplate:String=spot.via_name
		g.player.respawn(entry+Vector3.UP*.13,Vector3.FORWARD)
		await _step(20)
		await _tap(KEY_TAB)
		await _step(14)
		_check(s.flow=="journal" and s.nav.current()=="task_a" and _photo()!=null,"actual main photo before marker "+nameplate)
		s.chart_pin(id,s.stage.anchors[id])
		await _step(8)
		_check(s.nav.current()==id and s.nav.advise(id).via==entry and _visible().contains(spot.approach),"uses closer alternate "+nameplate)
		_check(not is_instance_valid(_photo()) and _find("看入口照片")==null,"no stale main photo for "+nameplate)
		s.nav.pin_access()
		s.open_journal()
		await _step(7)
		_check(s.nav.current()=="@via" and s.nav.title("@via")==nameplate and _photo()==null,"selected entrance without mismatched photo "+nameplate)
		# Cross the bisector under a paused map. Explicitly chosen access
		# should be stable even when the player is now closer to the other.
		var other:Vector3=note.alternate.via if entry==note.via else note.via
		g.player.respawn(other+Vector3.UP*.13,Vector3.FORWARD)
		s.open_journal()
		await _step(7)
		_check(s.nav.advise(id).via==entry and s.nav.title("@via")==nameplate and _visible().contains(spot.approach) and _photo()==null,"locked entrance survives crossing "+nameplate)
		await _press("清除标记")
		_check(s.nav.current()=="task_a" and _photo()!=null and s.marks[s.current]==[8,0,0],"returns to original assignment "+nameplate)
		await _tap(KEY_TAB)
		await _step(8)

func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-trip-doors-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	await _tap(KEY_F5)
	for d in [1,0]:
		await _menu(d)
		await _use("coordinator")
		await _step(14)
		await _tap(KEY_ENTER)
		await _step(17)
		_check(s.flow=="play" and s.marks[d]==[8,0,0],"actual main accepted")
		for id in s.nav._other_access:await _alternate(id)
	s.leave()
	await _step(6)
	g.queue_free()
	await _step(8)
	print("V64_SIDEPHOTOS %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
