extends "res://tests/v64_journal.gd"
## Original hot zones, plus two large +/- pad buttons for one-notch tuning.
const Relay = preload("res://game/openstory/relay_console.gd")

func _photo(name:String) -> void:
	if DisplayServer.get_name()=="headless" or folder.is_empty(): return
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(name+".jpg"),.96)==OK,"photo "+name)

func _press(at:Vector2,down:bool) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=at
	e.global_position=at
	e.pressed=down
	root.push_input(e,true)
	await _step(2)

func _other_face(d:int,dim:Vector2i) -> void:
	var panel := Relay.new()
	panel.area=d
	panel.still=dim.x!=1366
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(panel)
	await _step(5)
	_check(is_instance_valid(panel._plate),"actual instrument detail %d"%d)
	var o:Vector2=panel.origin()
	var prefix:="lamp" if d==1 else "bus"
	await _click(o+panel.CONFIRM.get_center())
	_check(panel.errors==1 and not panel.closing,"can retry on original spot, %s"%prefix)
	_photo("%s-%s-start"%[prefix,dim.x])
	if d==1:
		await _click(o+Vector2(172,226),MOUSE_BUTTON_LEFT,Vector2(63,-63))
		_check(panel.ready_now(),"drag beam between two markers")
		await _tap(KEY_LEFT,3)
		_check(not panel.ready_now(),"native arrows turn manually")
		await _tap(KEY_RIGHT,3)
		_check(panel.ready_now(),"arrows recover target")
	else:
		for n in [0,1,1,2]:
			await _click(o+Vector2(142+205*n,196))
		_check(panel.values==panel.SLOTS,"all three positions keep their original click targets")
		await _tap(KEY_LEFT)
		await _tap(KEY_DOWN)
		_check(panel.selector==1 and not panel.ready_now(),"keyboard steps one contact safely")
		await _tap(KEY_UP)
		_check(panel.ready_now(),"keyboard repairs contact")
	await _step(12)
	_check(panel.ready_now() and panel._lamp>.99,"ready contact %s"%prefix)
	if d==2:
		for j in 3: _check(panel._lever[j]==float(panel.SLOTS[j]),"slot %d settled"%j)
	_photo("%s-%s-ready"%[prefix,dim.x])
	await _click(o+panel.CONFIRM.get_center())
	_check(panel.closing,"confirm %s"%prefix)
	panel.free()
	await _step(2)

func _run() -> void:
	folder=OS.get_environment("YH_PHOTOS")
	var bare:=DisplayServer.get_name()=="headless"
	for dim in ([Vector2i(1280,720)] if bare else [Vector2i(800,450),Vector2i(1366,768),Vector2i(1920,1080)]):
		root.size=dim
		await _step(5)
		var panel:=Relay.new()
		panel.still=dim.x!=1366
		panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(panel)
		await _step(5)
		_check(is_instance_valid(panel._plate),"actual service face")
		var o:Vector2=panel.origin()
		var box:=Rect2(o+Vector2(-50,-108),Vector2(854,640))
		_check(Rect2(Vector2.ZERO,panel.size).encloses(box),"illustration fits scaled window")
		var plus:Vector2=o+panel.KNOBS[1]
		var minus:Vector2=o+panel.KNOBS[0]
		await _click(plus)
		_check(panel.pulse==12 and panel._held_arrow==0,"single increment")
		await _click(minus)
		_check(panel.pulse==11 and panel._held_arrow==0,"single decrement")
		await _tap(KEY_ENTER)
		_check(panel.errors==1 and not panel.closing,"miss does not seal")
		_photo("radio-%s-unmatched"%dim.x)
		await _press(plus,true)
		if dim.x==1366:_photo("radio-pressed")
		await _step(94)
		_check(panel.ready_now() and panel._held_arrow==0,"hold stops at acceptable frequency")
		await _press(plus,false)
		await _click(o+Vector2(207,222),MOUSE_BUTTON_LEFT,Vector2(192,0))
		await _step(12)
		_check(panel.pulse==27 and panel._lamp>.99 and panel.ready_now(),"original drag remains precise")
		_photo("radio-%s-aligned"%dim.x)
		await _press(minus,true)
		_move(o,Vector2(-2,-2),MOUSE_BUTTON_MASK_LEFT)
		await _step(2)
		_check(panel._held_arrow==0 and panel._picked==0,"pointer out cancels repeat")
		await _press(minus,false)
		await _tap(KEY_LEFT,3)
		_check(not panel.ready_now(),"single arrow still works")
		await _press(plus,true)
		panel.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		_check(panel._held_arrow==0 and panel._picked==0 and not panel.sliding,"no hold after losing focus")
		await _press(plus,false)
		var old:=panel._plate
		panel._plate=null
		await _click(o+Vector2(207,222),MOUSE_BUTTON_LEFT,Vector2(192,0))
		_check(panel.pulse==27 and panel.ready_now(),"fallback face can be operated")
		if dim.x==1366:_photo("radio-1366-flat")
		panel._plate=old
		await _click(o+panel.CONFIRM.get_center())
		_check(panel.closing,"original confirm")
		panel.free()
		await _step(2)
		for d in [1,2]: await _other_face(d,dim)
	print("V64_DIAL %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
