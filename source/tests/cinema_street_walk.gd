extends "res://tests/cinema_workshop.gd"
## No respawn, translation, velocity, time/timer adjustment or collision bypass.
## On a real display, heading is exclusively a relative mouse motion. Godot's
## headless backend cannot capture the pointer; it takes the heading directly.
const STREETS := [
	[Vector3(-5.9,0,9.1),Vector3(-10.54,0,9.1),Vector3(-10.54,0,6.5)],
	[Vector3(0,0,11),Vector3(10.53,0,11),Vector3(10.53,0,8.12)],
	[Vector3(0,0,26),Vector3(-10.34,0,26),Vector3(-10.34,0,21.5)]
]
func held(key:Key,down:bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.physical_keycode=key
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func look(vector:Vector3,pitch:float=-.13) -> void:
	var desired:=atan2(-vector.x,-vector.z)
	if DisplayServer.get_name()=="headless":
		g.player.yaw=desired
	else:
		var e:=InputEventMouseMotion.new()
		e.screen_relative=Vector2(angle_difference(desired,g.player.yaw),g.player.pitch-pitch)/g.player.sensitivity
		e.relative=e.screen_relative
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await _step(2)
	_check(absf(angle_difference(g.player.yaw,desired))<.015,"look angle")

func walk(goal:Vector3) -> bool:
	var start:Vector3=g.player.global_position
	var direction:=goal-start
	direction.y=0.
	direction=direction.normalized()
	await look(direction)
	held(KEY_W,true)
	for frame in 360:
		await physics_frame
		var foot:Vector3=g.player.global_position
		if (goal-foot).dot(direction)<.42:break
	held(KEY_W,false)
	await _step(30)
	var end:Vector3=g.player.global_position
	print("FOOT ",start," -> ",end," | goal ",goal)
	return s.feet_planted() and end.distance_to(goal)<.48

func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-street-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(14)
	s=g.story
	for d in 3:
		if options.size()>0 and str(d) not in options:continue
		if g.phase=="menu":await _tap(KEY_F5)
		else:
			await _tap(KEY_TAB)
			for b in s.ui.screen.find_children("*","Button",true,false):
				if b.text=="三个街区":
					await click(b.get_global_rect().get_center())
					break
		await _step(18)
		_check(s.flow=="shelf","F5 or travel shelf")
		var cards:=[]
		for b in s.ui.screen.find_children("*","Button",true,false):
			if b.text.begins_with("进入街区") or b.text.begins_with("继续探索"):cards.append(b)
		await click(cards[d].get_global_rect().get_center())
		for j in 600:
			if s.flow=="play":break
			await _step(1)
		await _step(45)
		_check(s.flow=="play" and s.current==d and g.player.global_position.distance_to(s.stage.anchors.spawn)<.2,"unmodified entry %d"%d)
		var slot:int=[0,3,4][d]
		var id:String=Bench.ID[slot]
		var ok:=true
		var storyboard:bool="storyframes" in options
		var legs:Array=STREETS[d].duplicate()
		if storyboard and d==0:legs.append(Vector3(-11.04,0.,6.50))
		if storyboard:shot("walk%d-entry"%d)
		for goal:Vector3 in legs:
			ok=await walk(goal)
			_check(ok,"walk to "+str(goal))
			if not ok:break
		if not ok:continue
		await look(-Bench.FACE[slot],-.24)
		await _step(10)
		if storyboard and not g.player.first_person:
			shot("walk%d-approach"%d)
			held(KEY_V,true)
			await _step(4)
			held(KEY_V,false)
			await _step(17)
			_check(g.player.first_person,"V switches camera")
			await look(Bench.MOUNT[slot]-g.player.global_position,-.295)
			await _step(9)
		print("OFFER ",s._nearest(g.player.global_position)," ",s.ui.tip.text)
		_check(s._nearest(g.player.global_position)==id and s.ui.tip.text.contains(Bench.Mechanism.TITLES[slot]),"authored request in prompt")
		shot("walk%d"%d)
		held(KEY_E,true)
		await _step(2)
		held(KEY_E,false)
		await _step(18)
		_check(s.flow=="workshop","activate with E")
		if s.flow!="workshop":continue
		var panel=s.ui.screen
		if storyboard:shot("walk%d-start"%d)
		var moves:=0
		for j:int in ANSWERS[slot]:
			var n:=0
			while panel.model.selected!=j and n<4:
				await _tap(KEY_RIGHT)
				n+=1
			await _tap(KEY_UP)
			moves+=1
			if storyboard and moves==2:shot("walk%d-weights"%d)
		await _step(16)
		_check(panel.model.valid(),"ready")
		shot("walk%d-ready"%d)
		await _tap(KEY_ENTER)
		await _step(14)
		_check(s.flow=="play" and s.workshop.finished.has(slot),"success from spawn")
		shot("walk%d-done"%d)
	if s.active:s.leave()
	await _step(5)
	g.queue_free()
	await _step(4)
	print("STREET_WALK %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
