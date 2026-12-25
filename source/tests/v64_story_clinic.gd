extends "res://tests/v64_station_walk.gd"
## game boot -> F5 -> station -> first story delivery -> clean practice ->
## challenge the recording -> deliberate R -> abandon next practice.
## Run using --fixed-fps 60 --script res://tests/v64_story_clinic.gd -- native clinic
## No warps, flag edits, transforms or replays of the player input motor.
var photos := OS.get_environment("YH_PHOTOS")
var original := PackedByteArray()
var clocked := 0
var tape_path := ""
const HOME_RUN := [[-38,-33.,5.2],[-26,-33.,4.5,{"jump":9.4}],[-17.5,-33.,0],[-22,-33.,0],[-22,-1.8,0]]
func shot(file: String) -> void:
	if photos=="" or DisplayServer.get_name()=="headless": return
	RenderingServer.force_draw(false)
	check(root.get_texture().get_image().save_jpg(photos.path_join(file+".jpg"),.94)==OK,"saved "+file)

func journal_press(prefix: String) -> bool:
	await tap(KEY_TAB)
	await wait(16)
	if not check(s.flow=="journal","journal opened"):return false
	var before:float = s._replay_time
	var b: Button
	for c in s.ui.root.find_children("*","Button",true,false):
		if c.is_visible_in_tree() and str(c.text).begins_with(prefix):
			b=c
			break
	if not check(is_instance_valid(b),"visible button "+prefix):return false
	b.grab_focus()
	await wait(12)
	if not check(b.has_focus(),"keyboard reachable "+prefix):return false
	await tap(KEY_ENTER)
	await wait(12)
	if prefix=="与纸影":
		check(s.flow=="journal" and b.has_focus() and "开" in b.text,"same keyboard focus and enabled label")
		check(s._replay_time==before,"no paused race progress")
		shot("clinic-menu")
		await tap(KEY_TAB)
		await wait(9)
	return check(s.flow=="play","resume via map")

func on_way() -> bool:
	if not await journal_press("与纸影"):return false
	if not check(s.pace.enabled and is_instance_valid(s.pace._double),"in-flight activation"):return false
	var paper=s.pace._double
	aim((point(MED[7])-p.position).normalized())
	await wait(41)
	check(paper.visible and paper._running.valid,"other runner visible after headstart")
	check(paper.get_child_count()==0 and paper.mesh.get_blend_shape_count()==9,"single surface, zero game objects")
	shot("clinic-ahead")
	await tap(KEY_H)
	check(s._clean and not paper.visible,"H immediate off")
	await tap(KEY_H)
	await wait(3)
	check(not s._clean and paper.visible,"H resumes with timer")
	await tap(KEY_F2)
	check(s._clean and not paper.visible,"F2 immediate off")
	await tap(KEY_F2)
	await wait(4)
	await tap(KEY_ESCAPE)
	await wait(4)
	var frozen:float=s._replay_time
	var at:Vector3=paper.global_position
	await wait(39)
	check(s.flow=="pause" and not paper.visible and s._replay_time==frozen and paper.global_position==at,"pause fixed")
	shot("clinic-paused")
	await tap(KEY_ESCAPE)
	await wait(31)
	check(s.flow=="play" and s._replay_time>frozen and paper.visible,"pause return")
	check(paper.global_position.distance_to(at)<10.,"resumed without waiting debt")
	aim((paper.global_position-p.position).normalized())
	await wait(5)
	shot("clinic-return")
	return true

func medicine() -> void:
	route="Clinic-Paper"
	if not await run_route([[0,-16,0],[-22,-16,0],[-22,-1.8,0]],false):return
	tape_path=s.pace._path(s,1)
	for run in 5:
		if run and not await run_route(HOME_RUN,false):return
		if not await run_route(MED.slice(0,7),false):return
		if run and not check(s._replay_step==1 and s.pace._candidate!=null,"repeat run accepted"):return
		if run==0:
			check(s.pace._candidate==null and s.pace._double==null,"ordinary delivery, no record")
		if run==1:
			check(not s.pace.enabled and s.pace._double==null and not FileAccess.file_exists(tape_path),"first rehearsal starts empty")
		if run==2 and not await on_way():return
		if run==3:
			await wait(26)
			var prior:float=s._replay_time
			check(is_instance_valid(s.pace._double),"enabled in second challenge")
			await tap(KEY_R)
			check(s.delivery.trial_faults==1 and s._replay_time>=prior+5. and s._replay_time<prior+5.3,"reset cost")
			check(s.pace._candidate==null and s.pace._double==null,"reset immediately drops rehearsal")
			await wait(32)
		if run==4:
			if not await journal_press("停止重送"):return
			check(s._replay_job==-1 and s.pace._candidate==null and s.pace._double==null,"abandoned safely")
			check(FileAccess.get_file_as_bytes(tape_path)==original,"old clean practice intact on disk after abort")
			break
		if not await run_route(MED.slice(7),false):return
		check(s.delivery.clean[2][1]>0 and s.delivery.halfway[2][1]>0,"real delivery")
		check(s._replay_job==-1 and s.pace._candidate==null and s.pace._double==null,"idle after delivery")
		if run:
			check(s.delivery.trial_mid>0 and s.delivery.trial_faults==(1 if run==3 else 0),"correct split time")
		else:
			check(not FileAccess.file_exists(tape_path),"first story end still no recording")
		if run==1:
			var logdata=s.pace.previous_run(s,1)
			if not check(logdata!=null and logdata.valid and FileAccess.file_exists(tape_path),"clean practice saved"):return
			original=FileAccess.get_file_as_bytes(tape_path)
			clocked=logdata.ms
			check(clocked>9000 and clocked<26000 and original.size()<6000,"record bounded")
			var animations:Dictionary={}
			for j in logdata.count:
				animations[logdata.code_at(j)>>4]=true
			check(animations.has(1) and animations.has(2) and animations.size()>=3,"physical movement poses")
			print("Recorded ",clocked,"ms ",original.size()," bytes ",animations)
		if run>=2:
			check(s.pace.previous_run(s,1).ms==clocked and FileAccess.get_file_as_bytes(tape_path)==original,"unchanged prior after slower/recovered run")
		print("PAPER CLINIC ",run," ",s.delivery.stats(2,1,s.best)," +faults ",s.delivery.trial_faults)
