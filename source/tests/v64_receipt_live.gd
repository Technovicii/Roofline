extends "res://tests/v64_carry_play.gd"
## Original main scene and actual interaction key; stationary approach
## fixtures, not continuous district runs. 'draft' limits to two proof items.
const Desk = preload("res://game/openstory/handoff.gd")
var folder := OS.get_environment("YH_PHOTOS")
var options := OS.get_cmdline_user_args()

func _frame(tag:String) -> void:
	if DisplayServer.get_name()=="headless" or folder=="":return
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(tag+".jpg"),.95)==OK,"captured "+tag)

func _visible() -> String:
	var labels:=PackedStringArray()
	for node in s.ui.screen.find_children("*","Label",true,false):
		if node.is_visible_in_tree():labels.append(str(node.text))
	return "\n".join(labels)

func _inspect(d:int,j:int,done:bool,id:String) -> void:
	await _step(20)
	_check(s.flow=="dialog" and not s.ui.overlay.visible,"one original paused dialog")
	if s.flow!="dialog":return
	var fields:Dictionary=Desk.receipt(d,j,s.data(),done)
	_check(not fields.is_empty(),"item available")
	if fields.is_empty():return
	var icon=s.ui.screen.find_child("DeskPrint",true,false)
	if not is_instance_valid(icon):
		_check(false,"model proof")
		return
	var item:String=Case.FILES[d][j]
	var text:=_visible()
	var npc:String=s.data().npcs[["coordinator","optional_npc","optional_npc2"][j]].name
	_check(text.contains(npc) and text.contains(Case.LABELS[d][j]),"actual issuer and item")
	var task:Dictionary=s.data().tasks[j]
	_check(text.contains(task.done) if done else (text.contains(task.b_name) and text.contains(task.step_b)),"context and next step")
	_check(icon.proof.resource_path.ends_with(item+".png") and icon.closed==done,"identity "+item)
	var bounds:Rect2=s.ui.screen.get_child(0).get_global_rect()
	_check(bounds.encloses(icon.get_global_rect()) and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(bounds),"paper inside card")
	_check(s.ui._focus.has_focus() and "继续探索" in s.ui._focus.text,"continue default")
	var start:float=s.clocks[d][j]
	await _step(16)
	_check(start==s.clocks[d][j],"inspection freezes timer")
	if done: _check(icon._seal>.98,"signed seal ready")
	if "full" in options or item=="FoldedRed" or item=="DoctorBag":
		_frame(item+("-signed" if done else "-pickup"))
	if not done:_verify(d,j)
	await _tap(KEY_ENTER)
	await _step(9)
	_check(s.flow=="play" and s.ui.screen==null and not is_instance_valid(icon),"same action resumes")
	_check(s._nearest(g.player.global_position)!=id,"no repeated pressure at completed station")

func _visit(d:int,j:int,east_first:=false) -> void:
	var issuer:String=["coordinator","optional_npc","optional_npc2"][j]
	var expected:String=s.data().tasks[j].get("remind_b" if east_first else "remind_a","")
	var flags:int=s.marks[d][j]
	await _use(issuer)
	await _step(15)
	_check(s.flow=="dialog" and expected!="" and _visible().contains(expected),"issuer acknowledges actual pickup or repair")
	_check(s.marks[d][j]==flags and not s.ui.screen.find_child("DeskPrint",true,false),"no duplicated receipt or delivery")
	await _tap(KEY_ESCAPE)
	await _step(9)
	_check(s.flow=="play" and s.ui.screen==null,"resume after asking issuer")

func _run() -> void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-handoff-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(12)
	s=g.story
	for d in [0,2,1]:
		if "draft" in options and d==1:continue
		await _menu(d)
		for j in [2,1,0]:
			if Case.FILES[d][j]=="":continue
			if "draft" in options and j!=(2 if d==0 else 1):continue
			var ids:Array=s.TASK_POINTS[j]
			await _use(ids[0])
			await _inspect(d,j,false,ids[0])
			await _visit(d,j)
			if j==0:continue
			await _use(ids[1])
			await _inspect(d,j,true,ids[1])
			_check(int(s.marks[d][j])&4!=0 and s._payload==null,"parcel handed off")
		if d==2 and "draft" not in options:
			await _use("task_a")
			_check(s.flow=="dialog" and not s.ui.screen.find_child("DeskPrint",true,false),"no invented cargo where none exists")
			await _tap(KEY_ENTER)
			await _visit(d,0)
			await _use("optional2_b")
			await _step(15)
			_check(s.flow=="dialog" and int(s.marks[d][2])&s.B!=0,"repair B first accepted")
			await _tap(KEY_ENTER)
			await _visit(d,2,true)
	s.leave()
	await _step(6)
	g.queue_free()
	await _step(6)
	print("V64_RECEIPT_LIVE %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
