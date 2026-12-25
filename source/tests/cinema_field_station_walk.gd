extends "res://tests/v64_station_walk.gd"
const Protocol=preload("res://tests/cinema_field_job_protocol.gd")
func interact(id:String)->bool:
	if id not in ["task_a","task_b"]:return await super.interact(id)
	var delta:Vector3=w.anchors[id]-p.position
	delta.y=0
	if delta.length()>.175:aim(delta.normalized())
	await wait(15)
	var reached:bool=s._near==id
	if not check(reached,"original station worksite ready after the actual parkour leg"):return false
	if (int(s.marks[2][0])&3)==0:
		if not await Protocol.operate(s,_panel_tap,check,0,0 if id=="task_a" else 1):return false
		await _panel_tap(KEY_ESCAPE)
		return check(s.flow=="play","operate one half then keep moving through the original route")
	await _panel_tap(KEY_ENTER)
	if not check(s.flow=="console" and not bool(int(s.marks[2][0])&4),"the other side still requires final three-slot power console"):return false
	await _panel_tap(KEY_ENTER)
	check(s.flow=="console" and not bool(int(s.marks[2][0])&4),"wrong power check doesn't enable elevator")
	for k in [KEY_UP,KEY_RIGHT,KEY_UP,KEY_UP,KEY_RIGHT,KEY_UP,KEY_ENTER]:await _panel_tap(k)
	if not check(s.flow=="dialog" and int(s.marks[2][0])==15,"valid power check, elevator unlocked from actual input"):return false
	await _panel_tap(KEY_ESCAPE)
	return s.flow=="play"

func _panel_tap(code:Key)->void:
	await tap(code)
	await wait(16)

func _run()->void:
	args=OS.get_cmdline_user_args()
	detailed="detail" in args
	native=true
	game=load("res://main.tscn").instantiate()
	game._save_file="user://qa-station-field-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await wait(20)
	p=game.player
	s=game.story
	await tap(KEY_F5)
	await wait(14)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await tap(KEY_ENTER)
	for i in 730:
		if s.flow!="loading":break
		await process_frame
	await wait(50)
	if s.flow=="dialog":await tap(KEY_ESCAPE)
	w=s.stage
	if not check(s.current==2 and s.flow=="play" and p.position.distance_to(w.anchors.spawn)<.20,"F5 select Cloudline and unchanged spawn"):
		quit(1)
		return
	p.set_comfort({"toggle_sprint":false})
	route="West works"
	if await run_route(START+WEST,false):
		route="Continuous interchange"
		if await run_route(INTERCHANGE,false):
			route="East works"
			await run_route(EAST,false)
	check(int(s.marks[2][0])==15,"both actual powered points completed")
	print("CINEMA_FIELD_STATION_WALK %d/%d %.1f m"%[assertions-failures,assertions,metres])
	quit(int(failures>0))
