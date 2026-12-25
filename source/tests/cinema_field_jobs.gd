extends "res://tests/v64_carry_play.gd"
## Full native-main F5 interface; controlled stationary approach tests are
## labelled as such. They are not claimed as a continuous parkour route.
const Protocol=preload("res://tests/cinema_field_job_protocol.gd")
const JobProfiles=preload("res://game/openstory/workshop/job_profiles.gd")
var d:=0

func _gate(job:int,step:int)->void:
	var task_point:String=s.TASK_POINTS[job][step]
	var old:int=int(s.marks[d][job])
	var ready:=await _near(task_point)
	_check(ready and int(s.marks[d][job])==old,"standing at original anchor without pressing anything: "+task_point)
	if not ready:return
	if await Protocol.operate(s,_press,_check,job,step):
		await _press(KEY_ENTER)
		_check(s.flow=="play","completed device returns to the same active scene: "+task_point)
		await _step(15)

func _pickup(job:int)->void:
	if await _near(s.TASK_POINTS[job][0]):
		await _press(KEY_ENTER)
		_check(s.flow=="dialog" and bool(int(s.marks[d][job])&1) and not bool(int(s.marks[d][job])&4),"old goods pickup begins the delivery, never completes it")
		if s.flow=="dialog":await _press(KEY_ESCAPE)

func _press(code:Key)->void:
	await _tap(code)
	await _step(13)

func _old_relay(step:int)->void:
	var id:String=s.TASK_POINTS[0][step]
	if not await _near(id):
		_check(false,"old console interaction "+id)
		return
	var before:int=s.marks[d][0]
	await _press(KEY_ENTER)
	_check(s.flow=="console" and not bool(int(s.marks[d][0])&4),"existing radio / lighthouse / final power board still needed")
	if s.flow!="console":return
	await _press(KEY_ENTER)
	_check(s.marks[d][0]==before and s.flow=="console","legacy board also rejects an incorrect shortcut")
	await _press(KEY_ESCAPE)
	_check(s.flow=="play" and s.marks[d][0]==before,"legacy board exit retains first verified task step")
	await _step(15)
	await _press(KEY_ENTER)
	var actions: Array=[[],[],[KEY_UP,KEY_RIGHT,KEY_UP,KEY_UP,KEY_RIGHT,KEY_UP]][d]
	if d<2:
		for i in (16 if d==0 else 13):await _press(KEY_RIGHT)
	else:
		for input:Key in actions:await _press(input)
	_check(s.console.ready_now(),"legacy board correctly adjusted using real keys")
	await _press(KEY_ENTER)
	_check(s.flow=="dialog" and int(s.marks[d][0])==15,"validated main story and its original completion bit")
	if s.flow=="dialog":await _press(KEY_ESCAPE)

func _run()->void:
	var flags:=OS.get_cmdline_user_args()
	d=0 if flags.is_empty() else int(flags[0])
	g=load("res://main.tscn").instantiate()
	g._save_file="user://qa-field-jobs-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(18)
	s=g.story
	await _press(KEY_F5)
	_check(s.flow=="shelf","real F5 opened story shelf")
	for i in d:await _press(KEY_RIGHT)
	await _press(KEY_ENTER)
	for i in 720:
		if s.flow!="loading":break
		await process_frame
	await _step(48)
	if s.flow=="dialog":await _press(KEY_ESCAPE)
	var entered:bool=s.flow=="play" and s.current==d and g.player.position.distance_to(s.stage.anchors.spawn)<.21
	_check(entered,"actual district selection from fresh save and unchanged original spawn")
	if not entered:
		quit(1)
		return
	if d!=2:
		await _gate(0,0)
		await _old_relay(1)
	else:
		var first:=1 if "reverse" in flags else 0
		await _gate(0,first)
		await _old_relay(1-first)
	await _pickup(1)
	await _gate(1,1)
	if d<2:
		await _pickup(2)
		await _gate(2,1)
	else:
		await _gate(2,1)
		await _gate(2,0)
	_check(s.marks[d]==[15,15,15],"all three narrative jobs completed, all use verified field work")
	# Timed REPLAY is still the explicit start-to-finish challenge, without a
	# second task minigame. It cannot alter the original story completion.
	s._start_replay(1)
	await _step(15)
	if await _near(s.TASK_POINTS[1][0]):await _press(KEY_ENTER)
	_check(s.flow=="play" and s._replay_step==1,"timed replay still starts immediately with real cargo")
	if await _near(s.TASK_POINTS[1][1]):await _press(KEY_ENTER)
	_check(s.flow=="dialog" and s._replay_job==-1 and s.marks[d]==[15,15,15],"timed replay remains a finish-point exercise, separate from story")
	var disk:=ConfigFile.new()
	_check(disk.load(s.path)==OK and s.marks[d]==[15,15,15],"verified completions use the original persistence machinery")
	s.leave()
	await _step(7)
	g.queue_free()
	await _step(6)
	print("CINEMA_FIELD_JOBS %d/%d"%[checks-failed,checks])
	quit(int(failed>0))
