extends "res://tests/cinema_workshop.gd"
## These are rapid direct placements only. For no-relocation tests use the
## three cinema_roof_<district> pilots, which start at the actual F5 entrance.
const MOUSE_STEPS:=[[0,2,4],[2,2,1,2,2,2,2,2,1],[0,3,4,1,2,5]]
func stand(r,k:int)->void:
	g.player.respawn(r.STAND[k]+Vector3.UP*.125,-r.FRONT[k%3])
	await _step(46)
	print("STAND ",k," ",g.player.global_position," ",s._nearest(g.player.global_position))
	_check(s._nearest(g.player.global_position)==Bench.ID[6+k],"in reach")
func menu_chip(r,index:int)->void:
	await _tap(KEY_TAB)
	await _step(18)
	var found:Button
	for b in s.ui.screen.find_children("*","Button",true,false):
		if b.text==r.Puzzle.TITLES[r.d]:found=b
	_check(found!=null,"wall chip")
	if found:
		_check(root.get_visible_rect().encloses(found.get_global_rect()),"button in bounds")
		await click(found.get_global_rect().get_center())
		await _step(20)
		_check(s.nav.current()==Bench.ID[6+index] and s.nav.current_position(s.nav.current())==r.STAND[index],"exact destination")
		if index<3:shot("wall-map%d"%index)
	await _tap(KEY_TAB)
	await _step(16)
func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-street-code-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(16)
	s=g.story
	for d in 3:
		await _menu(d)
		var r=s.workshop.routes
		var id:String=Bench.ID[6+d]
		var top:String=Bench.ID[9+d]
		var marks:Array=s.marks.duplicate(true)
		var start:=FileAccess.get_sha256(s.path)
		_check(not s.stage.anchors.has(id) and not s.stage.anchors.has(top),"no legacy anchors")
		_check(r.receiver.find_children("*","CollisionShape3D",true,false).is_empty() and r.front.find_children("*","CollisionShape3D",true,false).is_empty(),"art is visual only")
		await stand(r,d+3)
		await _tap(KEY_E)
		_check(s.flow=="play" and s.nav.current()==id and not r.heard.has(d),"top cannot bypass code")
		await menu_chip(r,d)
		await stand(r,d)
		await _tap(KEY_E)
		await _step(12)
		_check(r.heard.has(d) and s.nav.current()==top and s.flow=="play","receiver marked after reading")
		await menu_chip(r,d+3)
		await stand(r,d+3)
		await _tap(KEY_ENTER)
		await _step(12)
		if not s.flow=="workshop":
			_check(false,"open")
			continue
		var panel=s.ui.screen
		await click(panel.origin()+panel.RESET.get_center())
		var first:int=MOUSE_STEPS[d][0]
		await click(panel.origin()+panel.socket_box(first).get_center())
		var before:Array=panel.unit.values.duplicate()
		var hand:int=panel.unit.hand
		await click(panel.origin()+panel.BACK.get_center())
		await _step(22)
		await _tap(KEY_E)
		await _step(20)
		panel=s.ui.screen
		_check(panel.unit.values==before and panel.unit.hand==hand,"pause and return")
		if d==1:
			await click(panel.origin()+panel.socket_box(2).get_center())
			await click(panel.origin()+panel.socket_box(1).get_center())
		await click(panel.origin()+panel.UNDO.get_center())
		_check(panel.unit.values==panel.unit.INIT[d],"undo")
		await click(panel.origin()+panel.SEND.get_center())
		_check(s.flow=="workshop" and panel.unit.message!="","wrong attempt")
		await click(panel.origin()+panel.RESET.get_center())
		_check(panel.unit.hand==0 and panel.unit.values==panel.unit.INIT[d],"mechanical reset")
		for j in MOUSE_STEPS[d]:await click(panel.origin()+panel.socket_box(j).get_center())
		await _step(6)
		_check(panel.unit.valid(),"mouse solution")
		await click(panel.origin()+panel.SEND.get_center())
		await _step(27)
		_check(s.flow=="play" and r.done.has(d),"commit")
		_check(s.marks==marks and start!="" and start==FileAccess.get_sha256(s.path),"old save untouched")
		await _tap(KEY_E)
		await _step(15)
		_check(not s.ui.screen.unit.valid(),"fresh practice")
		await _tap(KEY_ESCAPE)
		await _step(14)
		_check(r.done.has(d) and r.plans[d].valid(),"cancel practice retains certification")
	if s.active:s.leave()
	await _step(24)
	g.queue_free()
	await _step(5)
	print("ROOF_MOUSE %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
