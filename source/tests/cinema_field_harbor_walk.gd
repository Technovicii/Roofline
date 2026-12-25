extends "res://tests/v64_harbor_case.gd"
const Protocol=preload("res://tests/cinema_field_job_protocol.gd")
func _talk(id:String)->void:
	if id!="task_a":
		await super._talk(id)
		return
	if stopped:return
	var d:Vector3=w.anchors[id]-p.position
	if d.length()>.19:_aim(d)
	await _f(16)
	var reached:bool=s._near==id and not bool(int(s.marks[1][0])&1)
	_test(reached,"real continuous route reached the register without confirming automatically")
	if not reached or not await Protocol.operate(s,_panel_tap,_test,0,0):
		stopped=true
		return
	await _tap(KEY_ESCAPE,18)
	_test(s.flow=="play","back on the same roof to continue to the lighthouse")

func _panel_tap(code:Key)->void:
	await _tap(code,14)

func _run()->void:
	flags=Array(OS.get_cmdline_user_args())
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-harbor-field-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(21)
	await _tap(KEY_F5,13)
	s=game.story
	_test(s.flow=="shelf","F5 original city shelf")
	await _tap(KEY_RIGHT,8)
	await _tap(KEY_ENTER,8)
	for i in 720:
		if s.flow!="loading":break
		await process_frame
	await _f(51)
	if s.flow=="dialog":await _tap(KEY_ESCAPE,8)
	p=game.player
	w=s.stage
	var entered:bool=s.current==1 and s.flow=="play" and p.position.distance_to(w.anchors.spawn)<.23
	_test(entered,"keyboard selected the original harbour card, natural spawn")
	if entered:
		p.set_comfort({"toggle_sprint":false})
		p.action_performed.connect(_act)
		await _main_case()
	print("CINEMA_FIELD_HARBOR_WALK %d/%d %.1f m  "%[checks-errors,checks,meters],actions)
	quit(int(errors>0))
