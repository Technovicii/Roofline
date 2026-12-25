extends "res://tests/v64_street_notes.gd"
## Main application and actual modal controls. For this pin-state regression
## only, feed already-qualified contact points to the same callbacks the
## physical route tests call, leaving the runner grounded at the district start.

func _grounded() -> void:
	await _step(20)
	_check(s.feet_planted(),"district spawn grounded")

func _load_town(d: int) -> void:
	if s.flow!="shelf": s.show_shelf()
	s.travel(d)
	await _step(45)
	_check(s.current==d and s.flow=="play","district %d loaded"%d)
	await _grounded()
	await _tap(KEY_TAB)
	await _step(18)
	_check(s.flow=="journal","opening district journal")

func _market() -> void:
	await _button("回执")
	await _button("挑战")
	_check(s.nav.panel==2 and s.nav.current()=="coordinator","unaccepted activity never hijacks main")
	await _button("回执")
	s.chart_mail(2)
	s.chart_pin("@pin",Vector3(110,0,141))
	await _step()
	await _button("罗盘")
	await _button("清除标记")
	_check(s.nav.panel==1 and s.nav.cur_page==2 and not s.nav.show_nav,"keeps mail page and muted compass")
	_check(s.nav.current()=="coordinator","manual pin returns to underlying job")
	await _button("罗盘")
	await _button("挑战")
	s.trials.start(s,1)
	_check(s.nav.current()=="market_flight_0","rooftop challenge starts at the first stamp")
	await _grounded()
	var street = s.trials.street
	for k in [0,1]:
		var id: String = street.SWALLOW[k]
		s.nav.focus(id,s.stage.anchors[id])
		street._run_roofs(s,s.trials,.02,s.stage.anchors[id])
		_check(street.step==k+1 and s.nav.override=="","cleared stamp "+id)
	_check(s.nav.current()=="market_launch","flight platform available")
	s.nav.focus("market_launch",s.stage.anchors.market_launch)
	street._run_roofs(s,s.trials,.02,s.stage.anchors.market_launch)
	_check(s.nav.current()=="market_flight_2" and street._boarded,"chosen takeoff does not point backward")
	s.nav.focus("market_flight_2",s.stage.anchors.market_flight_2)
	street.fall(s,1)
	_check(s.nav.current()=="market_flight_0","retry clears only failed-flight pins")
	s.nav.focus("optional_npc",s.stage.anchors.optional_npc)
	s.trials.finish(s)
	_check(s.nav.current()=="optional_npc" and s.trials.active<0,"unrelated resident pin outlives practice")
	_check(s.marks[0]==[0,0,0],"no task progress from navigation")

func _port() -> void:
	await _button("挑战")
	s.trials.start(s,0)
	_check(s.nav.current()=="","no forced launch")
	await _tap(KEY_TAB)
	await _step(18)
	_bounds("kite practices")
	await _button("标记西崖")
	_check(s.flow=="play" and s.nav.current()=="kite_west","western platform on request")
	await _tap(KEY_TAB)
	await _step(18)
	await _button("标记 02")
	_check(s.flow=="play" and s.nav.current()=="harbor_winch","crane on request")
	s.nav.pin_access()
	_check(s.nav.current()=="@via" and s.nav.marked_id()=="harbor_winch","optional crane entrance")
	s.trials.finish(s)
	_check(s.nav.current()=="coordinator","flight entrance clears on stop")
	s.trials.start(s,1)
	s.nav.focus("@pin",Vector3(20,0,20))
	await _tap(KEY_TAB)
	await _step(18)
	_check(_lines().contains("自由标记"),"arbitrary pin does not masquerade as bell")
	await _button("清除标记")
	_check(s.nav.panel==2 and s.trials.page==1,"stays in active bell page")
	await _button("找不到")
	_check(s.nav.current()=="@pin" and s.nav.custom==s.trials.BELL,"optional assistance only")
	s.trials.finish(s)
	await _grounded()
	for origin in [0,2]:
		s.trials.start(s,2)
		_check(s.nav.current()=="","either end before first contact")
		var start: String = "ring_%d"%origin
		s.nav.focus(start,s.stage.anchors[start])
		s.trials._deck(s,.016,s.stage.anchors[start])
		_check(s.nav.current()=="ring_1" and s.nav.override=="","contact releases "+start)
		s.nav.focus("ring_1",s.stage.anchors.ring_1)
		s.trials._deck(s,.016,s.stage.anchors.ring_1)
		var next: String = "ring_%d"%(2-origin)
		_check(s.nav.current()==next and s.nav.override=="","center shows other end")
		s.trials._deck(s,.016,s.stage.anchors[start])
		_check(s.nav.current()=="ring_1","backtracking safe")
		s.trials._deck(s,.016,s.stage.anchors[next])
		_check(s.nav.current()=="ring_1","missed hop reverses side")
		s.trials._deck(s,.016,Vector3.ZERO)
		_check(s.nav.current()=="","free side after a drop")
		s.trials.finish(s)
	_check(s.marks[1]==[0,0,0] and s.trials.deck_ms==0,"no false reward or job progress")

func _station() -> void:
	await _button("挑战")
	_bounds("lift out of service")
	await _button("查看供电委托")
	_check(s.nav.panel==0 and s.selected[2]==0 and s.marks[2][0]==0,"power preview is entirely optional")
	s.marks[2][0]=8
	var original:Vector3=s.p.global_position
	var west:Vector3=s.stage.anchors.task_a
	var east:Vector3=s.stage.anchors.task_b
	var middle:Vector3=west.lerp(east,.5)
	var axis:=west.direction_to(east)
	for item in [[-81.,"task_a"],[7.,"task_a"],[20.,"task_a"],[22.,"task_b"],[-18.,"task_b"],[-22.,"task_a"]]:
		s.p.global_position=middle+axis*item[0]
		_check(s.nav.current()==item[1],"significant relative lead and crossing hysteresis "+str(item))
	s.nav.focus("optional_npc2",s.stage.anchors.optional_npc2)
	s.p.global_position=east
	_check(s.nav.current()=="optional_npc2","user marker beats even the closest cabinet")
	s.chart_back()
	await _step()
	_check(s.nav.current()=="task_b","clearing a mark restores the nearer suggestion")
	s.p.global_position=west
	_check(s.nav.current()=="task_a","auto near west")
	s.open_journal()
	await _step()
	await _button("切换先去")
	_check(s.nav.current()=="task_b","east first")
	s.chart_pin("optional_npc",s.stage.anchors.optional_npc)
	await _step()
	await _button("清除标记")
	_check(s.nav.current()=="task_b" and s.nav.alt,"fix eastern cabinet first after clearing a pin")
	s.nav.pin_access()
	_check(s.nav.marked_id()=="task_b","correct alternate entrance")
	s.nav.reached("task_a")
	_check(s.nav.current()=="@via","unrelated site does not clear entrance")
	s.nav.reached("task_b")
	_check(s.nav.current()=="task_b","direct arrival at elevated cabinet releases earlier entrance")
	_check(s.marks[2]==[8,0,0],"navigation never flips switches")
	s.chart_mail(0)
	await _step()
	s.chart_jobs()
	await _step()
	_check(s.nav.current()=="task_b","manual order remains after checking a receipt")
	_bounds("manual order")
	await _button("恢复就近")
	_check(s.nav.current()=="task_a" and not s.nav.fixed_order(0),"near preference restored by player")
	s.selected[2]=2
	s.marks[2][2]=8
	s.p.global_position=s.stage.anchors.optional2_b
	_check(s.nav.current()=="optional2_b","unordered optional switch acknowledges closer end")
	s.nav.choose_other()
	_check(s.nav.current()=="optional2_a","optional order can be pinned independently")
	s.selected[2]=0
	s.p.global_position=east
	_check(s.nav.current()=="task_b","optional order never controls the main task")
	s.marks[2][0]=10
	_check(s.nav.current()=="task_a","after one repair the other is mandatory")
	s.p.global_position=original
	s.resume()

func _run() -> void:
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-mark-release-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(5)
	s=g.story
	dimensions=int(root.get_visible_rect().size.x)
	await _tap(KEY_F5)
	await _step(18)
	for d in 3:
		await _load_town(d)
		if d==0: await _market()
		elif d==1: await _port()
		else: await _station()
	g._show_menu()
	await _step(7)
	print("V64_MARK_RELEASE %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
