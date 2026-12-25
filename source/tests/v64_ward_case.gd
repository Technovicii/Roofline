extends "res://tests/v64_last_post.gd"
## F5 and normal camera, with the train climbed before meeting either
## issuer. The -- east option accepts both, redelivers the box, and
## restores power in the opposite order. No quest flags/warps written.
const Clinic=preload("res://tests/v64_courier_marks.gd")
const EAST_ROAD:=[[22,-16,0],[22,3.9,0],[49,3.9,0],[49,7.66,0],[68,7.66,0],[85,3.9,0],[107,3.9,0],[113,-1,0]]
func _heard(need:Array,exclude:=[]) -> void:
	if stopped:return
	var words:=_words()
	for part in need:_test(words.contains(part),"visible "+part)
	for part in exclude:_test(not words.contains(part),"not misleading: "+part)
	var fits:=true
	for field:Label in s.ui.screen.find_children("*","Label",true,false):
		if field.is_visible_in_tree():
			fits=fits and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(field.get_global_rect()) and field.get_visible_line_count()>=field.get_line_count()
	_test(fits,"visible text inside viewport")
func _words() -> String:
	var lines:=PackedStringArray()
	for item in s.ui.screen.find_children("*","Control",true,false):
		if (item is Button or item is Label) and item.is_visible_in_tree():lines.append(item.text)
	return " / ".join(lines).replace("\n","→")
func _tap(k:Key,n:=7):
	var before:String=s.flow
	await super._tap(k,n)
	if s.flow!=before and s.flow in ["dialog","shelf","ending","journal"]:
		var label:String=str(s.current)+"/"+str(s.marks[s.current])+"/"+str(s.flow)
		print("HEARD ",label,"  ",_words())
	if s.flow=="play" and before=="dialog":
		_test(p.camera.current,"normal follow camera restored")
		print("BEARING ",s.nav.current()," ",s.ui.compass.caption if s.ui.compass.visible else "none"," progress ",s.posted(),"/3")
func _assign(id:String):
	if s.current==2 and id in ["task_a","task_b"]:
		await _f(18)
		if not _ok(s._near==id,"actual switch "+id):return
		var first:bool=(int(s.marks[2][0])&3)==0
		var direct:bool=int(s.marks[2][0])==0
		await _tap(KEY_ENTER,20)
		if first:
			if direct:
				_test(_words().contains("顾伯的委托") and _words().count("药车等两盏绿灯")==1,"unannounced arrival gives the issuer but not a duplicate title")
			_heard(["候车厅","整车药","青钟厅" if id=="task_a" else "红炉厂"],["发药了","收到！"])
		else:
			if not _ok(s.flow=="console","either switch opens terminal when second"):return
			for key in [KEY_UP,KEY_RIGHT,KEY_UP,KEY_UP,KEY_RIGHT,KEY_UP]:await _tap(key,3)
			if not _ok(s.console.ready_now(),"aligned"):return
			await _tap(KEY_ENTER,18)
			_heard(["顾伯","电梯把整车药送到候车厅了","收到！"],["纱布"])
		var expected:=Color("#ffc78c") if first else Color("#65d7ac")
		for strip in ["task_a","task_b"]:
			var lamp:StandardMaterial3D=w.equipment[strip].material_override
			_test(lamp.albedo_color.is_equal_approx(expected) and lamp.emission.is_equal_approx(expected),"both power lamps green only on completed connection")
		await _tap(KEY_ENTER,18)
		_ok(s.flow=="play","resume after switch")
		return
	if not id.begins_with("optional"):
		await super._assign(id)
		return
	await _leg(id)
	if stopped:return
	_aim(w.anchors[id]-p.position)
	await _f(18)
	if not _ok(s._near==id,"real "+id):return
	var replay:bool=s._replay_job==1
	await _tap(KEY_ENTER,22)
	if id=="optional_a" and replay:
		if not _ok(s.flow=="play" and s._replay_step==1,"replay pickup"):return
		await _tap(KEY_TAB,18)
		_heard(["重送","给孩子的纱布","备用纱布","药箱","雨棚"],["拿药后","药箱到了"])
		await _tap(KEY_TAB,18)
		return
	if id=="optional_npc":_heard(["方护士","药箱","备用纱布","医务室"])
	if id=="optional_a":_heard(["方护士","备用纱布","药箱","医务室露台"],["药箱到了","已送达"])
	if id=="optional_b" and not replay:_heard(["方护士","药箱","备用纱布","孩子","已送达"],["整车药","药箱到了"])
	if id=="optional_b" and replay:_heard(["重送","给孩子的纱布"])
	if not _ok(s.flow=="dialog","medicine stop"):return
	await _tap(KEY_ENTER,21)
	_ok(s.flow=="play","resume from "+id)
func _finish()->void:
	physics_frame.disconnect(_watch_step)
	_release()
	s.leave()
	await _f(6)
	game.queue_free()
	await _f(8)
	print("V64_WARD_CASE %d/%d  %.2fm "%[checks-errors,checks,travelled],actions)
	quit(1 if errors or stopped else 0)
func _run()->void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://ward-fresh-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(24)
	p=game.player
	s=game.story
	p.action_performed.connect(_act)
	physics_frame.connect(_watch_step)
	await _travel_via_journal(2,true)
	var east:= "east" in flags
	if east:
		await _roofs(["coordinator",[0,-16,0],[-22,-16,0],[-22,-1.8,0]]+Rail.MED,true)
	else:
		await _roofs([[0,-16,0]]+Rail.MED.slice(3),true)
	if not stopped:
		_test(s.marks[2]==[8 if east else 0,15,0] and s.posted()==0,"side job earns no station dispatch")
		await _tap(KEY_TAB,18)
		_heard(["药车等两盏绿灯","给孩子的纱布","备用纱布","三地通报  0 / 3"],["药箱到了"])
		if east:
			if not await _choose("再送一趟"):
				await _finish()
				return
			await _tap(KEY_TAB,18)
			_heard(["重送","备用纱布","药箱"])
			await _tap(KEY_TAB,18)
			await _roofs(Clinic.RETURN_TO_NURSE+Rail.MED.slice(1),true)
			await _roofs(Clinic.RETURN_TO_NURSE+[[-22,-16,0],[0,-16,0]]+EAST_ROAD+Rail.EAST+Rail.RETURN.slice(0,10)+Rail.START.slice(1)+Rail.WEST,true)
		else:
			await _tap(KEY_TAB,18)
			await _roofs(Clinic.RETURN_TO_NURSE+Rail.START.slice(3)+Rail.WEST+Rail.INTERCHANGE+Rail.EAST,true)
	if not stopped:
		_test(s.marks[2]==[15,15,0] and s.posted()==1,"earned the separate dispatch")
	if east:
		await _finish()
		return
	if not stopped:
		await _travel_via_journal(1,false)
		await _main_case()
	if not stopped:
		await _travel_via_journal(0,false)
		await _roofs(Town.THROUGH_MARKET+Town.BLUE_HALL+["task_a"]+Town.BELL+["task_b"],false)
	if not stopped:
		await _tap(KEY_TAB,18)
		if await _choose("听取回信"):
			_ok(s.flow=="ending" and not s.home.checked_in and s.posted()==3,"three answers accessible")
			_heard(["雁回救援站","三十七份已签收","七号船靠岸了","整车药","楼上的候车厅","说声平安"],["备用纱布","药箱到了"])
			if await _choose("许遥"):
				await _f(52)
				_ok(s.flow=="play" and s.current==0 and s.nav.current()=="coordinator","optional contact")
	await _finish()
