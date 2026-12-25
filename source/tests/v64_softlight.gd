extends "res://tests/v64_workwear.gd"
## Frame reference bodies, at the labelled resident's actual job site.
## Read reachability via the same Enter event as a usual conversation.
func _light(id:String)->void:
	var a:Node3D=s.stage.residents[id]
	var f=s.stage.portrait_light
	var who:String=s.data().npcs[id].name
	var meshes:=a.find_children("*","MeshInstance3D",true,false)
	var before:Array=[]
	for m in meshes:before.append(m.layers)
	var viewport:=root.get_visible_rect().size
	var eye:=a.global_position+Vector3.UP*(float(a.get("height_m"))*.91)
	var incoming:=Vector3.BACK
	var old:bool=s.stage.vista._economy
	s.stage.vista._economy=true
	f.open(s.stage,a,eye,incoming)
	_check(f.receiving.is_empty() and (not is_instance_valid(f.lamp) or not f.lamp.visible),"no lamp on economy "+who)
	s.stage.vista._economy=old
	var bare:=Node3D.new()
	f.open(s.stage,bare,eye,incoming)
	_check(f.receiving.is_empty() and (not is_instance_valid(f.lamp) or not f.lamp.visible),"no portrait model, no light")
	bare.free()
	await _use(id)
	await _step(24)
	_check(s.flow=="dialog" and not g.player.visible,"portrait "+who)
	if s.flow!="dialog":return
	var lens:Camera3D=s._talk_cam
	var screen:=lens.unproject_position(eye)/viewport
	var exposed:bool=is_instance_valid(f.lamp) and f.lamp.visible
	var tag:String=MODELS[s.current].get(id,who)
	var toe:=Vector2.ZERO
	if tag in ["Tao","Su"]:
		var down:float=.22 if tag=="Tao" else .48
		toe=lens.unproject_position(a.to_global(Vector3(-.23,down,-.063)))/viewport
		_check(toe.y<.98 and toe.x>.70 and toe.x<.94,"low hand-prop visible "+tag)
	print("KEY ",tag," bounce=",exposed," eye=",screen," toe=",toe," old_economy=",old)
	_check(screen.x>.53 and screen.x<.85 and screen.y>.165 and screen.y<.46,"face in shot "+tag)
	if exposed:
		var ok:bool=f.lamp.light_cull_mask==f.RECEIVER and not f.lamp.shadow_enabled and f.lamp.omni_range<2.6 and f.receiving.size()==meshes.size()
		for obj:MeshInstance3D in f.receiving:ok=ok and a.is_ancestor_of(obj)
		for k in s.stage.residents:
			if k==id:continue
			for part in s.stage.residents[k].find_children("*","MeshInstance3D",true,false):
				if part.layers & f.RECEIVER:ok=false
		_check(ok,"only this person receives bounce")
	if capture:
		_frame(tag+"-key")
		if exposed and tag in ["Tao","Su","Guo","Yi"]:
			f.lamp.light_energy=.72
			_frame(tag+"-dim")
			f.lamp.light_energy=1.18
			f.lamp.hide()
			_frame(tag+"-off")
			f.lamp.show()
	await _close()
	var after:Array=[]
	for m in meshes:after.append(m.layers)
	_check(before==after and f.receiving.is_empty() and (not is_instance_valid(f.lamp) or not f.lamp.visible),"untouched outside dialogue "+tag)

func _leave_in_place()->void:
	# Ending flags are a fixture; the dialogue and revisit buttons are live.
	_fake_jobs(63)
	await _menu(0)
	var f=s.stage.portrait_light
	for dest in ["journal","ending","desk","shelf"]:
		await _use("coordinator")
		await _step(18)
		_check(s.flow=="dialog" and (s.stage.vista._economy or not f.receiving.is_empty()),"actual lit meeting "+dest)
		match dest:
			"journal":s.open_journal()
			"ending":await _press("三地回访")
			"desk":await _press("我也平安")
			"shelf":s.show_shelf()
		await _step(10)
		_check(f.receiving.is_empty() and (not is_instance_valid(f.lamp) or not f.lamp.visible),"no light on "+dest)
		_check(s.flow==("dialog" if dest=="desk" else dest),"expected scene "+dest)
		s.resume()
		await _step(12)
		_check(s.flow=="play" and g.player.visible,"runner returns")
		var list:Array=s.stage.find_children("SpeakerBounce*","OmniLight3D",true,false)
		_check(list.size()<=1,"no duplicate lamp after "+dest)
	var old_stage:Node3D=s.stage
	await _menu(1)
	await _step(6)
	_check(not is_instance_valid(old_stage) and not is_instance_valid(f.lamp) and f.receiving.is_empty(),"stage and lamp released together")

func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-worker-light-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(10)
	s=g.story
	capture=DisplayServer.get_name()!="headless" and folder!=""
	await _tap(KEY_F5)
	await _step(19)
	for d in ([0,2] if capture else [0,2,1]):
		await _menu(d)
		g.player.set_first_person(true)
		if capture:
			for id in (["optional_npc2","local2","coordinator"] if d==0 else ["optional_npc2","local2","optional_npc"]):
				await _light(id)
		else:
			for id in s.stage.residents:
				await _light(id)
		_check(s.marks[d]==[0,0,0],"no tasks accepted")
	if not capture:await _leave_in_place()
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(6)
	print("V64_SOFTLIGHT %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
