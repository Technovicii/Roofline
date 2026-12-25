extends "res://tests/v64_last_post.gd"
## Reached via actual F5, keyboard, guided free jumps and the in-game
## district shelf. No preset positions, flags, or scene callbacks.
## F5 -> harbour -> market -> harbour. Add -- marketfirst to reverse.
## -- stationfirst visits both indoor circuits, market and harbour, then
## returns to station to verify the physical changes as well as the map.
## Mouse yaw only is assigned when DisplayServer is headless.
const WAYS:=[["染布廊南坡","双旗起飞台"],["西楼北坡","02 号起飞台"],["红炉厂南门","青钟厅南门"]]
var gate:=Vector3.INF
var signal_foot:=Vector3.INF
var original_tint:={}
func _watch_step() -> void:
	super._watch_step()
	if not s or s.flow!="play":return
	if gate.is_finite() and gate.distance_to(p.global_position)<3.1:gate=Vector3.INF
	if signal_foot.is_finite() and signal_foot.distance_to(p.global_position)<3.1:signal_foot=Vector3.INF
func _words()->String:
	var lines:=PackedStringArray()
	for panel:Label in s.ui.screen.find_children("*","Label",true,false):
		if panel.is_visible_in_tree():lines.append(panel.text)
	return " / ".join(lines).replace("\n","→")
func _legends() -> void:
	if stopped:return
	var d:int=s.current
	var f:int=s.marks[d][0]
	var id:String=s.nav.current()
	var words:=_words()
	print("LIVE ",s.data().name," flag ",f," default ",id," => ",words)
	var card=s.ui.paper_atlas.get_node_or_null("StreetPhoto")
	if f==8 or f==9:
		var k:=f-8
		if k==0:
			var text:String=s.objective_copy(0)
			_test(text.contains(s.data().npcs.coordinator.name) and text.contains(["染布廊","西楼登记","红炉厂"][d]) and words.contains(text),"resident and posted entry in single live sentence")
			var fits:=false
			for field:Label in s.ui.screen.find_children("*","Label",true,false):
				if field.is_visible_in_tree() and field.text==text:
					fits=Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(field.get_global_rect()) and field.get_visible_line_count()>=field.get_line_count()
			_test(fits,"full objective fits in journal")
		var via:Dictionary=s.nav.advise(id)
		var front:String=WAYS[d][k]
		_test(via.via_name==front and card!=null and card.path.ends_with(["market-","harbor-","station-"][d]+("a" if k==0 else "b")+".jpg"),"photo corresponds to "+front)
		_test(words.contains(via.approach),"visible entrance instructions")
		if k==0:gate=via.via
		else:signal_foot=via.via
		if await _choose("看入口照片"):
			_test(card.visible and _words().contains(front) and card.image.texture!=null,"photo heading matches plotted location "+front)
			await _choose("回到地图")
	else:
		_test(card==null,"no photo for new or completed district")
	if f==0:
		_test(id=="coordinator" and words.contains(s.data().npcs[id].name),"coordinator is visible on fresh visit")
	if f==15:
		_test(words.contains(s.data().tasks[0].done) and not words.contains(s.data().tasks[0].step_a),"finished handoff is remembered")
func _journal() -> void:
	if stopped:return
	await super._tap(KEY_TAB,17)
	if not _ok(s.flow=="journal","actual Tab on street"):return
	await _legends()
	await super._tap(KEY_TAB,17)
	_ok(s.flow=="play","returns to same street")
func _tap(code:Key,n:=7):
	var before:String=s.flow
	await super._tap(code,n)
	if s.flow=="shelf":print("SHELF ",_words())
	if s.flow=="dialog" and before!="dialog":
		print("TALK ",s.data().name," => ",_words())
	if before=="dialog" and s.flow=="play" and not stopped:
		await _journal()
func _changed(done:bool)->void:
	var d:int=s.current
	var tint:Color=s.stage.equipment.task_b.material_override.albedo_color
	if not done:original_tint[d]=tint
	var physical:=true
	for piece in s.stage.outcomes[0]:
		if piece is CollisionShape3D:physical=physical and piece.disabled!=done
		else:physical=physical and piece.visible==done
	_test(physical and (tint!=original_tint[d])==done,"change in actual street devices, scenery and collision gates "+str(d)+" "+str(done)+" count "+str(s.stage.outcomes[0].size()))
func _run()->void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://postcard-run-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(24)
	p=game.player
	s=game.story
	p.action_performed.connect(_act)
	physics_frame.connect(_watch_step)
	var order:=[0,1] if "marketfirst" in flags else [1,0]
	if "stationfirst" in flags:order=[2,0,1]
	for j in order.size():
		if stopped:break
		var d:int=order[j]
		await _travel_via_journal(d,j==0)
		if stopped:break
		await _journal()
		_changed(false)
		if d==0:await _town_case()
		elif d==1:await _main_case()
		else:await _roofs(Rail.START+Rail.WEST+Rail.INTERCHANGE+Rail.EAST,true)
		if stopped:break
		_test(not gate.is_finite() and not signal_foot.is_finite(),"both photographed takeoffs used")
		_test(s.marks[d]==[15,0,0] and s.posted()==j+1,"main task only")
		_changed(true)
	if not stopped:
		await _tap(KEY_TAB,14)
		await _choose("三个街区")
		await _choose(str(s.districts[order[0]].name),true,12)
		for _i in 900:
			if s.flow=="play":break
			await physics_frame
		await _f(37)
		_test(s.current==order[0] and s.flow=="play","revisit via district ticket")
		_changed(true)
		await _journal()
	physics_frame.disconnect(_watch_step)
	_release()
	s.leave()
	await _f(6)
	game.queue_free()
	await _f(8)
	print("V64_POSTCARDS %d/%d  %.2fm "%[checks-errors,checks,travelled],actions)
	quit(1 if errors or stopped else 0)
