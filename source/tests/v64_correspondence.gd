extends "res://tests/v64_receipt_live.gd"
## Run consecutive stages 0, 1, 2 with the same isolated numeric
## YH_PROFILE_PROBE. Real F5 and interaction inputs; stationary fixtures
## are used for approaching nine sites. No main job or note flags granted.
var phase := -1

func _find(label: String) -> Button:
	if not is_instance_valid(s.ui.screen): return null
	for item: Button in s.ui.screen.find_children("*","Button",true,false):
		if item.is_visible_in_tree() and label in item.text: return item
	return null

func _press(label: String) -> bool:
	var button := _find(label)
	_check(is_instance_valid(button),"button: "+label)
	if not button: return false
	button.grab_focus()
	await _tap(KEY_ENTER)
	await _step(15)
	return true

func _confirm_panel(tag: String) -> void:
	await _step(16)
	var bounds := Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(1.)
	var legible := true
	var boxes: Array[Rect2] = []
	for item in s.ui.screen.find_children("*","Control",true,false):
		if not item.is_visible_in_tree() or not (item is Button or item is Label): continue
		var bb: Rect2 = item.get_global_rect()
		if not bounds.encloses(bb):
			print("OVER ",tag," ",item.text," ",bb)
			legible=false
		if item is Button:
			for q in boxes:
				if q.intersects(bb.grow(-1.)): legible=false
			boxes.append(bb)
	_check(legible,"within viewport "+tag)
	if folder!="" and s.current==0 and s.nav.cur_page==0: _frame(tag)

func _open_note(j: int, state: String) -> void:
	await _tap(KEY_TAB)
	await _step(16)
	if not _check_journal(): return
	if s.nav.panel!=1 and not await _press("回执送达"): return
	var name: String = s.Letters.NAMES[s.current][j]
	if not await _press(name): return
	var card := _find(name)
	_check(is_instance_valid(card) and state in card.text,name+" correct state "+state)
	var count: int = s.Letters.count(s.thanked_mail[s.current])
	_check(_find("回执送达  %d / 3"%count)!=null,"count follows handoff rather than pickup")
	_check(s.nav.panel==1 and s.nav.cur_page==j,"actual page")
	await _confirm_panel(str(phase)+"_"+state)

func _check_journal() -> bool:
	_check(s.flow=="journal","open atlas")
	return s.flow=="journal"

func _pickup(i: int) -> void:
	var resident: String = s.Letters.RESIDENTS[i]
	var who: String = s.Letters.addressee(s,i)
	if i==0:
		await _open_note(i,"问问")
		if not await _press("去找"+who+"问线索"):return
		_check(s.flow=="play" and s.nav.current()==resident,"mark an actual recipient")
		await _use(resident)
		if not await _press("问回执线索"): return
		_check(s.letters_known(i) and not s.Letters.carried(s,i),"learn about a note without inventing it")
		if not await _press("追踪回执"): return
		_check(s.nav.current()==s.Letters.key(i),"marker follows real mailbox")
	await _use(s.Letters.key(i))
	_check(s.flow=="dialog" and ("给"+who) in _visible() and s.Letters.pending(s,i),"independent pickup")
	_check(s.letters.cards[i].visible==false,"collected beacon no longer shines")
	await _tap(KEY_ESCAPE)
	await _open_note(i,"待送给"+who)
	_check(s.Letters.NEWS[s.current][i] in _visible() and not s.Letters.REACTIONS[s.current][i] in _visible(),"outgoing note only")
	await _tap(KEY_TAB)

func _handover(i: int) -> void:
	var who: String = s.Letters.addressee(s,i)
	var resident: String = s.Letters.RESIDENTS[i]
	await _open_note(i,"待送给"+who)
	if not await _press("去找"+who+"送信"): return
	_check(s.nav.current()==resident and s.flow=="play","bearing to the named person")
	if not await _near(resident):
		_check(false,"not reachable "+who)
		return
	_check(("把回执交给"+who) in s._action_caption(resident),"physical handoff prompt")
	var before:int = s.thanked_mail[s.current]
	await _tap(KEY_ENTER)
	await _confirm_panel("delivery")
	var line: String=s.Letters.REACTIONS[s.current][i]
	_check(_visible().count(line)==1 and "回执已送达" in _visible(),"single reply with delivery status")
	_check(s.thanked_mail[s.current]==(before|(1<<i)) and s.nav.override=="","only actual recipient; no stale marker")
	_check(not _find("听回信") and s.ui._focus.text=="继续探索","continue without echoing the same answer")
	if i==0:
		if not await _press("问问近况"): return
		_check(s.flow=="dialog" and not line in _visible() and _find("再听回信")!=null,"ordinary talk remains available")
		if not await _press("再听回信"):return
		_check(line in _visible(),"reread only on request")
		await _tap(KEY_ESCAPE)
	else: await _tap(KEY_ENTER)
	await _step(16)
	_check(s.flow=="play" and not "把回执交给" in s._action_caption(resident),"no duplicate task")
	await _open_note(i,"已送达")
	_check(line in _visible() and _find("回访"+who)!=null,"reply archived; optional return")
	await _tap(KEY_TAB)

func _revisit(i:int) -> void:
	await _use(s.Letters.key(i))
	_check("已送达" in _visible() and _find("送信")==null,"reread not treated as a new pickup")
	await _tap(KEY_ENTER)
	await _open_note(i,"已送达")
	_check(s.Letters.REACTIONS[s.current][i] in _visible(),"unchanged archived answer")
	await _tap(KEY_TAB)

func _inspect_pin(i: int, expected: bool) -> void:
	var resident:Node3D=s.stage.residents[s.Letters.RESIDENTS[i]]
	var chest:=resident.get("_body") as Node3D
	var item:=chest.get_node_or_null("ReceiptPin") as MeshInstance3D
	if not expected:
		_check(not item,"no pin for unreturned note")
		return
	_check(item!=null,"resident wearing delivered keepsake")
	if item==null:return
	var symbol:String=s.Letters.PIN_MESHES[s.current][i]
	_check(item.get_meta("symbol")==symbol and item.mesh!=null,"right enamel: "+symbol)
	_check(item.basis.determinant()>.99 and item.position.z<-.08 and item.visibility_range_end==9.,"chest fitting "+symbol)
	s.letters.pin(s.stage,i)
	_check(item==chest.get_node_or_null("ReceiptPin") and chest.find_children("ReceiptPin*","MeshInstance3D",true,false).size()==1,"idempotent "+symbol)

func _run() -> void:
	var token:=OS.get_environment("YH_PROFILE_PROBE")
	if not token.is_valid_int() or options.size()!=1 or options[0] not in ["0","1","2"]:
		print("Use the same isolated YH_PROFILE_PROBE with -- 0, -- 1, -- 2")
		quit(2)
		return
	phase=int(options[0])
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-correspondence-%s.cfg"%token
	root.add_child(g)
	await _step(10)
	s=g.story
	await _tap(KEY_F5)
	await _step(10)
	_check(s.flow=="shelf","actual main launch")
	for d in [0,2,1]:
		await _menu(d)
		_check(s.found_mail[d]==(0 if phase==0 else 7),"pickup persistence")
		_check(s.thanked_mail[d]==(7 if phase==2 else 0),"delivery persistence")
		for i in ([2,1,0] if phase==1 else [0,1,2]):
			_inspect_pin(i,phase==2)
			if phase==0: await _pickup(i)
			elif phase==1: await _handover(i)
			else: await _revisit(i)
			_inspect_pin(i,phase!=0)
			_check(s.flow=="play" and s.marks[d]==[0,0,0] and not s.ending_available(),"free exploration only")
		_check(s.found_mail[d]==7 and s.thanked_mail[d]==(0 if phase==0 else 7),"district complete")
	s.leave()
	await _step(6)
	g.queue_free()
	await _step(6)
	print("V64_CORRESPONDENCE stage=%d %d/%d"%[phase,checks-failed,checks])
	quit(1 if failed else 0)
