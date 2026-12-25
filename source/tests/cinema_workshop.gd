extends "res://tests/v64_carry_play.gd"
## F5 and story HUD, keyboard and mouse. Respawns are deterministic placement
## fixtures, not claims of a full human parkour traversal.
const Bench = preload("res://game/openstory/workshop/field.gd")
const ANSWERS := [
	[0,1,1,2],
	[0,1,1,2,2,0,1,2,0,1,1,2,2,0],
	[0,1,1,1],
	[0,1,0,0,1,1,0],
	[0,1,2],
	[0,0,0,0,1,1]
]
var options:=OS.get_cmdline_user_args()
var folder:=OS.get_environment("YH_PHOTOS")

func shot(tag:String)->void:
	if DisplayServer.get_name()=="headless" or folder.is_empty() or "nosnap" in options:return
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(tag+".jpg"),.97)==OK,"saved "+tag)

func physical_state(mount:Node3D)->Array:
	var state:=[]
	for piece in mount.get_children():
		if piece.name.begins_with("Part") or piece.name.begins_with("Dial"):
			state.append([piece.transform,piece.material_override])
	return state

func click(pt:Vector2)->void:
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=pt
		event.global_position=pt
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		root.push_input(event,true)
	await _step(2)

func _run()->void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-workshop-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(12)
	s=g.story
	for d in 3:
		if options.size()>0 and str(d) not in options:continue
		await _menu(d)
		var desk=s.workshop
		_check(desk.mounts.size()==2,"mounts")
		g.player.set_first_person(true)
		for i in [0,1]:
			var slot:int=d*2+i
			if "quick" in options and slot not in [0,3,4]:continue
			var id:String=Bench.ID[slot]
			var spot:Vector3=desk.standing(slot)
			g.player.respawn(spot+Vector3.UP*.12,-Bench.FACE[slot])
			await _step(48)
			print("PLAYER ",slot," ",g.player.global_position," ",g.player.state," ",s._nearest(g.player.global_position))
			_check(s._nearest(g.player.global_position)==id,"desk %d reachable"%slot)
			_check(not s.stage.anchors.has(id),"no existing anchor changed")
			_check(desk.mounts[slot].find_children("*","CollisionShape3D",true,false).is_empty(),"no gameplay body")
			var unit:Node3D=desk.mounts[slot]
			var lamp:MeshInstance3D=unit.get_node("Lens%d"%slot)
			var idle_parts:=physical_state(unit)
			_check(idle_parts.size()==[4,6,3,7,4,4][slot],"all moving parts")
			_check(lamp.material_override.albedo_color.is_equal_approx(Color("#ffa02c")),"amber")
			_check(desk.offer(s,g.player.global_position,Bench.FACE[slot])=="","no offer behind")
			var mark_copy:Array=s.marks.duplicate(true)
			var camera:Camera3D=g.player.camera
			var where:Vector3=g.player.global_position
			await _tap(KEY_TAB)
			await _step(18)
			_check(s.flow=="journal","journal")
			var chip:Button
			for b in s.ui.screen.find_children("*","Button",true,false):
				if b.text==Bench.Mechanism.TITLES[slot]:chip=b
			_check(is_instance_valid(chip),"chip")
			if is_instance_valid(chip):
				await click(chip.get_global_rect().get_center())
				await _step(18)
				_check(s.nav.current()==id and s.nav.current_position(id)==spot,"compass target")
				if i==0:shot("journal%d"%d)
			await _tap(KEY_TAB)
			await _step(28)
			shot("unit%d"%slot)
			await _tap(KEY_E)
			await _step(18)
			_check(s.flow=="workshop" and paused,"entered with E")
			if s.flow!="workshop":continue
			var panel=s.ui.screen
			_check(not panel.model.valid(),"requires actual input")
			if slot!=4:
				await _tap(KEY_F1)
				_check(not panel.compact and s.flow=="workshop","diagram fallback")
				await _tap(KEY_F1)
				_check(panel.compact,"back to street")
			shot("console%d"%slot)
			await _tap(KEY_ENTER)
			_check(s.flow=="workshop" and panel.model.attempts==1,"wrong answer remains live")
			await _tap(KEY_SPACE)
			var pieces:Array=panel.model.values.duplicate()
			await _tap(KEY_ESCAPE)
			_check(s.flow=="play" and not paused,"escape")
			await _step(22)
			await _tap(KEY_ENTER)
			await _step(18)
			_check(s.flow=="workshop" and s.ui.screen.model.values==pieces,"exact resume")
			if s.flow!="workshop":continue
			panel=s.ui.screen
			await _tap(KEY_Z)
			_check(panel.model.values==Bench.Mechanism.INITIAL[slot] and panel.model.source<0,"undo")
			await _tap(KEY_R)
			_check(panel.model.feedback()=="已重置。" and idle_parts==physical_state(unit),"mechanical reset")
			for j:int in ANSWERS[slot]:
				if slot%2==0:
					while panel.model.selected!=j:await _tap(KEY_RIGHT)
					await _tap(KEY_UP)
				else:
					await click(panel.origin()+panel._socket(j).get_center())
			await _step(18)
			print("ANSWER ",slot," ",panel.model.values)
			_check(panel.model.valid(),"solved %d"%slot)
			var solved_parts:=physical_state(unit)
			_check(idle_parts!=solved_parts,"machine visibly changed")
			shot("ready%d"%slot)
			await _tap(KEY_ENTER)
			await _step(15)
			_check(s.flow=="play" and desk.finished.has(slot),"commit")
			_check(s.marks==mark_copy and s.nav.override=="" and not s.stage.anchors.has(id),"independent")
			_check(g.player.global_position.distance_to(where)<.02 and camera.current and g.player.first_person,"camera and position")
			_check(solved_parts==physical_state(unit) and lamp.material_override.albedo_color.is_equal_approx(Color("#1bdb74")),"green lamp and held mechanical state")
			if s.flow=="play":
				await _step(24)
				await _tap(KEY_E)
				await _step(14)
				_check(s.flow=="workshop" and s.ui.screen.model.values==Bench.Mechanism.INITIAL[slot],"repeat ready")
			if s.flow=="workshop":await _tap(KEY_ESCAPE)
			_check(solved_parts==physical_state(unit) and desk.finished.has(slot),"cancel replay retains completion")
	if s.active:s.leave()
	await _step(5)
	g.queue_free()
	await _step(4)
	print("STREET_WORKS %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
