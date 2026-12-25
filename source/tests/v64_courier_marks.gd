extends "res://tests/v64_station_walk.gd"
## Fresh F5. Accept two jobs, complete medication delivery, then repeat it.
## HUD and handoffs are reached through live input, not injected state.
## The parent station harness switches on tap-to-sprint; headless aim
## uses yaw only. No position, velocity or quest state writes.
func _run() -> void:
	args=PackedStringArray(["native","clinic","toggle"])
	native=true
	await _native()
	print("V64_COURIER_MARKS ",assertions-failures,"/",assertions," checks, metres=",snappedf(metres,.1))
	quit(0 if failures==0 else 1)

const RETURN_TO_NURSE := [[-38,-33.,5.2],[-26,-33.,4.50,{"jump":9.4}],[-17.5,-33.,0],[-22,-33.,0],[-22,-1.8,0]]
func _select(part:String) -> bool:
	await wait(17)
	for item: Button in s.ui.screen.find_children("*","Button",true,false):
		if item.text.contains(part) and item.is_visible_in_tree():
			print("  button ",item.text)
			item.grab_focus()
			await tap(KEY_ENTER)
			await wait(12)
			return true
	return check(false,"missing "+part)
func _mark(spot:String) -> bool:
	await tap(KEY_TAB)
	if not await _select("定位  "+s.nav.title(spot)):return false
	var e:=InputEventKey.new()
	e.keycode=KEY_ENTER
	e.physical_keycode=KEY_ENTER
	e.ctrl_pressed=true
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await wait(10)
	var a=s.ui.paper_atlas
	print("  hits ",a._hits.size()," marker ",a.key_position," spot ",w.anchors[spot])
	if not check(a.has_focus(),"focus"):return false
	await tap(KEY_ENTER)
	await wait(16)
	print("  chosen ",s.nav.override)
	if not check(s.nav.override==spot,"journal pin "+spot):return false
	await tap(KEY_TAB)
	await wait(16)
	return check(s.flow=="play","resumed after pin")
func _check_focus(expected:String) -> void:
	var line: String=s.ui.compass.caption+" / "+s.ui.compass.detail if s.ui.compass.visible else "-"
	print("  FOCUS ",s.nav.current()," override ",s.nav.marked_id()," replay ",s._replay_step," HUD ",line," prompt ",s._near," objective ",s.objective_copy(1)," / ",s.marks[2])
	check(s.nav.current()==expected,"correct active marker "+expected)
	if expected!="":
		check(s.ui.compass.visible and s.ui.compass.handle==expected and s.ui.compass.detail!="已处理","compass agrees with live job")
	else:check(not s.ui.compass.visible,"no spent bearing")
func _verify_map(spot:String) -> void:
	await tap(KEY_TAB)
	await wait(14)
	var footer:=false
	var goal:=false
	var outdated:=false
	for item:Button in s.ui.screen.find_children("*","Button",true,false):
		if not item.is_visible_in_tree(): continue
		if item.text.begins_with("定位  "+s.nav.title(spot)):footer=true
	for item:Label in s.ui.screen.find_children("*","Label",true,false):
		if not item.is_visible_in_tree(): continue
		if item.text.contains(s.data().tasks[1].step_b):goal=true
		if item.text.contains("这里已处理"):outdated=true
	check(footer and goal and not outdated,"journal shows the new location, not the pickup")
	await tap(KEY_TAB)
	await wait(16)
func _map_pin(spot:String) -> bool:
	await tap(KEY_TAB)
	await wait(14)
	var a=s.ui.paper_atlas
	var loc:Vector3=w.anchors[spot]
	var at:Vector2=a.project(Vector2(loc.x,loc.z))
	if not check(a._lookup(at).get("id","")==spot,"visible map target "+spot):return false
	var q:Vector2=a.get_global_transform_with_canvas()*at
	var motion:=InputEventMouseMotion.new()
	motion.position=q
	motion.global_position=q
	root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=q
		e.global_position=q
		root.push_input(e,true)
	await wait(15)
	if not check(s.nav.override==spot,"mouse mark "+spot):return false
	await tap(KEY_TAB)
	await wait(16)
	return check(s.flow=="play","resume after mouse mark")
func _stop() -> bool:
	await tap(KEY_TAB)
	if not await _select("停止重送"):return false
	return check(s.flow=="play" and s._replay_job<0,"manually ended replay")
func _repeat() -> bool:
	await tap(KEY_TAB)
	if s.nav.override!="" and not await _select("清除标记"):return false
	if not await _select("再送一趟"):return false
	return check(s._replay_job==1 and s.flow=="play","start another replay")
func medicine() -> void:
	route="Medicine"
	if not await run_route(["coordinator",[0,-16,0],[-22,-16,0],[-22,-1.8,0]],false):return
	if not await run_route(MED.slice(0,1),false):return
	if not check(s.marks[2]==[8,8,0],"accepted both on foot"):return
	for k in 3:
		if k and not await run_route(RETURN_TO_NURSE+MED.slice(0,1),false):return
		if k==2:
			if not await _map_pin("task_a"):return
		elif not await _mark("optional_a"):return
		if not await run_route(MED.slice(1,7),false):return
		_check_focus("task_a" if k==2 else "optional_b")
		if k==1:await _verify_map("optional_b")
		if s.nav.current()=="optional_a":
			# Keep probing the delivery on a buggy build: an explicit clear
			# is otherwise required just to see the destination.
			await tap(KEY_TAB)
			if not await _select("清除标记"):return
			await tap(KEY_TAB)
			await wait(16)
		if k==2:
			if not await _map_pin("optional2_b"):return
		elif not await _mark("optional_b"):return
		if not await run_route(MED.slice(7),false):return
		_check_focus("optional2_b" if k==2 else "")
		check(s.marks[2]==[8,15,0],"only side job fulfilled")
	if not await _repeat() or not await _mark("optional_a") or not await _stop():return
	_check_focus("")
	if not await _repeat():return
	await tap(KEY_TAB)
	if not await _select("标记车尾行李"):return
	if not check(s.nav.override=="@via" and s.nav.via=="optional_a","station entrance pinned"):return
	if not await _stop():return
	_check_focus("")
	if not await _repeat() or not await _map_pin("lookout") or not await _stop():return
	_check_focus("lookout")
	check(s.marks[2]==[8,15,0] and s.posted()==0,"no grants or altered story after cancellation")
