extends "res://tests/v64_market_walk.gd"
## Real shelf → Xu Yao → high ledger → glide → radio, with ordinary keys.
## If BELL_SHOTS is set and GL Compatibility is active, export actual frames.
var game
var s
var shoot:=false
var root_dir:=""
func tap(code:Key)->void:
	key(code,true)
	await tick(2)
	key(code,false)
	await tick(4)

func photo(label:String)->void:
	if not shoot:return
	await process_frame
	RenderingServer.force_draw(false,.016)
	await process_frame
	RenderingServer.force_draw(false,.016)
	var im:=root.get_texture().get_image()
	check(not im.is_empty() and im.save_jpg(root_dir.path_join(label+".jpg"),.941)==OK,label+" saved")

func start_story()->bool:
	trace="trace" in OS.get_cmdline_user_args()
	root_dir=OS.get_environment("BELL_SHOTS")
	shoot=not root_dir.is_empty() and DisplayServer.get_name()!="headless"
	if shoot:DirAccess.make_dir_recursive_absolute(root_dir)
	game=load("res://main.tscn").instantiate()
	game.set("_save_file","user://v64-market-%d.cfg"%Time.get_ticks_usec())
	root.add_child(game)
	await tick(17)
	p=game.get("player")
	p.action_performed.connect(func(a):actions[a]=actions.get(a,0)+1)
	s=game.get("story")
	await tap(KEY_F5)
	check(s.flow=="shelf","F5 story shelf")
	if s.flow!="shelf":return false
	await tap(KEY_ENTER)
	for i in range(540):
		if s.flow=="play":break
		await tick(1)
	check(s.flow=="play" and s.current==0,"Travel to Bell Market via Enter")
	if s.flow!="play":return false
	w=s.stage
	await tick(46)
	check(p.position.distance_to(w.anchors.spawn)<.25 and p.is_on_floor(),"At shipped spawn")
	await photo("010-spawn")
	return true

func visit(id:String)->bool:
	await tick(12)
	var now:String=s._nearest(p.global_position)
	check(now==id,"Facing "+id+" (near="+now+")")
	if now!=id:return false
	await tap(KEY_ENTER)
	if s.flow=="dialog":
		await tick(9)
		return true
	return false

func tour()->void:
	if not await start_story():return
	if not await run_legs([THROUGH_MARKET[0]],"To coordinator"):return
	if not await visit("coordinator"):return
	await photo("020-brief")
	await tap(KEY_ENTER)
	await tick(15)
	check(s.flow=="play" and (int(s.marks[0][0])&8)!=0,"Accept rescue count")
	if not await run_legs(THROUGH_MARKET.slice(1,4),"Rice street"):return
	await photo("030-street")
	if not await run_legs(THROUGH_MARKET.slice(4,8),"Indigo entrance"):return
	await photo("040-entry")
	if not await run_legs([THROUGH_MARKET[8]],"Guo"):return
	if not await run_legs(BLUE_HALL.slice(0,2),"Climb blue hall"):return
	await photo("050-roof")
	if not await run_legs(BLUE_HALL.slice(2,5),"Shutter"):return
	await photo("060-half")
	if not await run_legs(BLUE_HALL.slice(5),"Ledger"):return
	await photo("070-ledger")
	if not await visit("task_a"):return
	check((int(s.marks[0][0])&1)!=0,"Take list")
	await tap(KEY_ESCAPE)
	await tick(13)
	if not await run_legs(BELL.slice(0,4),"Reach twin flags"):return
	await photo("080-launch")
	if not await run_legs([BELL[4]],"Glide onto tower approach"):return
	await photo("090-landing")
	if not await run_legs(BELL.slice(5),"Climb to radio"):return
	await photo("100-tower")
	check(s._nearest(p.position)=="task_b","Transmission console is available")
	await tap(KEY_ENTER)
	check(s.flow=="console","Radio appears")
	if s.flow!="console":return
	for i in 16:await tap(KEY_RIGHT)
	await photo("110-radio")
	check(s.console.ready_now(),"Frequency aligned")
	await tap(KEY_ENTER)
	check(s.flow=="dialog" and (int(s.marks[0][0])&4)!=0,"37 names transmitted")
	await tap(KEY_ESCAPE)
	await tick(22)
	await photo("120-result")
	check(s.flow=="play" and p.is_on_floor(),"Player released on upper deck")

func _test()->void:
	await tour()
	print("MARKET_STORY ",total-failures,"/",total," flags=",s.marks[0])
	quit(1 if failures>0 or (int(s.marks[0][0])&4)==0 else 0)
