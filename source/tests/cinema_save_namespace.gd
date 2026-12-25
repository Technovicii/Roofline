extends "res://tests/v64_market_story.gd"
## Fresh engine for each phase. Never sets _save_file, success flags, or
## positions of the new profile. Legacy seed is written only in an isolated
## QA XDG root. Actual game interactions earn the market radio completion.
const APP_DIR:="Roofline-V7-Cinema-Final"
const MAIN:="user://roofline-record"
const STORY:=MAIN+"-openstory-v64.cfg"
const CampaignBook=preload("res://game/campaign/chronicle.gd")
const DispatchCatalog=preload("res://game/dispatch/catalog.gd")
var phase:String
var use_field_jobs:=false
func _boot()->void:
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await tick(18)
	p=game.player
	s=game.story
	p.action_performed.connect(func(a):actions[a]=actions.get(a,0)+1)
	check(game._save_file==MAIN+".cfg","Uses production filename instead of a test profile")
func _shelf()->bool:
	await tap(KEY_F5)
	var ready:bool=s.flow=="shelf"
	check(ready,"Real F5 shelf")
	return ready
func start_story()->bool:
	if not s or s.flow!="shelf":return false
	await tap(KEY_ENTER)
	for i in 600:
		if s.flow not in ["loading","shelf"]:break
		await tick(1)
	if s.flow=="dialog":await tap(KEY_ESCAPE)
	await tick(46)
	w=s.stage
	var ready:bool=s.flow=="play" and s.current==0 and p.position.distance_to(w.anchors.spawn)<.25 and p.is_on_floor()
	check(ready,"Actual fresh market spawn through Enter")
	return ready
func _field_tap(code:Key)->void:
	await tap(code)
	# Match the narrative gate's normal post-dismiss delay on Esc before
	# attempting a fresh interaction with the roster.
	await tick(16)
func visit(id:String)->bool:
	if id!="task_a" or not use_field_jobs:
		return await super.visit(id)
	await tick(14)
	var near:bool=s._nearest(p.position)==id and (int(s.marks[0][0])&1)==0
	check(near,"Physical roster reached on foot with no automatic pickup")
	if not near:return false
	var protocol=load("res://tests/cinema_field_job_protocol.gd")
	if protocol==null:
		check(false,"Combined-candidate instrument test protocol is present")
		return false
	return await protocol.operate(s,_field_tap,check,0,0)
func write_file(cfg:ConfigFile,path:String)->void:
	check(cfg.save(path)==OK,"Wrote synthetic legacy fixture "+path.get_file())
func seed_legacy()->void:
	var c:=ConfigFile.new()
	c.set_value("story","district",2)
	c.set_value("story","ending",true)
	c.set_value("story","market_cable",3)
	c.set_value("story","compass",false)
	for d in 3:
		var group:="district_%d"%d
		c.set_value(group,"tracked",2)
		c.set_value(group,"foothold",Vector3(0.,0.,40.) if d==2 else Vector3(-2.5,0.,8.))
		c.set_value(group,"foothold_look",Vector3.FORWARD)
		c.set_value(group,"seen_vista",true)
		c.set_value(group,"observed",7)
		c.set_value(group,"letters",7)
		c.set_value(group,"thanks",7)
		for slot in 3:
			c.set_value(group,"job_%d"%slot,15)
			c.set_value(group,"ms_%d"%slot,98765)
			c.set_value(group,"carry_%d"%slot,11.0)
	for ext in ["",".previous",".tmp"]:write_file(c,STORY+ext)
	c.clear()
	c.set_value("practice","seen",true)
	c.set_value("practice","completed",true)
	c.set_value("time_trial","best_seconds",9.75)
	write_file(c,MAIN+".cfg")
	c.clear()
	c.set_value("profile","selected",0)
	c.set_value("profile","relay_best",321.)
	c.set_value(CampaignBook.BOOK[0].id,"done",true)
	c.set_value(CampaignBook.BOOK[0].id,"stars",3)
	# Only the legacy fallback is present, no new primary in either namespace.
	write_file(c,MAIN+"-campaign-v3.cfg")
	c.clear()
	c.set_value("sky","score",671)
	c.set_value("sky","code",236541)
	write_file(c,MAIN+"-escape-v51.cfg")
	c.clear()
	var plan:Dictionary=DispatchCatalog.plans(game.city)[0]
	c.set_value(plan.id,"clears",5)
	c.set_value(plan.id,"points",1523)
	c.set_value(plan.id,"rank","S")
	write_file(c,MAIN+"-dispatch-v1.cfg")
	c.clear()
	c.set_value("comfort","reduced_motion",true)
	c.set_value("controls","revision",4)
	var keymap:Array=Keys.DEFAULTS.duplicate()
	keymap[0]=KEY_I
	c.set_value("controls","positions",keymap)
	write_file(c,"user://roofline-comfort.cfg")
	c.clear()
	c.set_value("outfit","skin","kite")
	write_file(c,"user://roofline-v6-outfit.cfg")
func score_state(old:bool)->void:
	check(is_equal_approx(game.best,9.75 if old else 0.),"Main time-trial profile read or isolated")
	check(game._practice_finished==old,"Opening training records read or isolated")
	check(bool(game.campaign.archive.entries[0].completed)==old,"Campaign legacy fallback cannot cross namespace")
	check(is_equal_approx(game.campaign.archive.relay_best,321. if old else 0.),"Echo relay personal best isolated")
	game.escape._load()
	check(int(game.escape.records[0].score)==(671 if old else 0),"Escape score read or isolated")
	var catalog:Array=DispatchCatalog.plans(game.city)
	game.dispatch.ledger.load_records(game._save_file,catalog)
	check(int(game.dispatch.ledger.records[catalog[0].id].clears)==(5 if old else 0),"Dispatch scorebook read or isolated")
	check(game.settings.options.reduced_motion==old,"Comfort remains distinct")
	check(game.settings.keys[0]==(KEY_I if old else Keys.DEFAULTS[0]),"Custom key layout does not silently migrate")
	check(game.wardrobe.equipped==(3 if old else 0),"Outfit not shared")
func _test()->void:
	var arg:=OS.get_cmdline_user_args()
	phase=arg[0] if arg.size()==1 else ""
	if phase not in ["legacy-seed","legacy-check","earn","resume"] or OS.get_environment("ROOFLINE_SAVE_TEST_ROOT").is_empty():
		push_error("Run only via the isolated namespace verifier")
		quit(2)
		return
	var expected_dir:=OS.get_environment("ROOFLINE_SAVE_TEST_ROOT").path_join("data")
	var profile:=OS.get_user_data_dir()
	print("PROFILE ",phase," ",profile)
	if not profile.begins_with(expected_dir+"/"):
		push_error("Refusing to operate outside the isolated fixture directory")
		quit(3)
		return
	var legacy:=phase.begins_with("legacy")
	if (not legacy and profile.get_file()!=APP_DIR) or (legacy and profile.get_file()==APP_DIR):
		push_error("Wrong edition namespace: "+profile)
		quit(4)
		return
	use_field_jobs=ResourceLoader.exists("res://game/openstory/workshop/job_objectives.gd")
	var expect_field:=OS.get_environment("ROOFLINE_SAVE_EXPECT_FIELD")=="1"
	if use_field_jobs != expect_field:
		push_error("Wrong fixture branch: expected objective gates = "+str(expect_field))
		quit(6)
		return
	await _boot()
	if phase=="legacy-seed":
		seed_legacy()
	else:
		score_state(legacy)
		if not await _shelf():
			quit(5);return
		if legacy:
			check(s.path==STORY and s.current==2 and s._ending_seen,"Older edition opens the filled story")
			check(s.marks==[[15,15,15],[15,15,15],[15,15,15]],"Older edition still reads nine completion flags")
			check(s.has_saved_foothold(2) and s.selected[2]==2 and s.market_cable==3 and s.found_mail[2]==7,"Older saved foothold, tracked job, cable and notes intact")
		elif phase=="earn":
			check(not FileAccess.file_exists(STORY) and not FileAccess.file_exists(STORY+".previous") and not FileAccess.file_exists(STORY+".tmp"),"No automatic story copies on first boot")
			check(s.path==STORY and s.current==0 and s.marks==[[0,0,0],[0,0,0],[0,0,0]] and not s._ending_seen,"All F5 task cards start fresh")
			check(not s.has_saved_foothold(0) and not s.has_saved_foothold(2) and s.selected==[0,0,0] and s.market_cable==0 and s.found_mail==[0,0,0] and s.nav.show_nav,"No old footholds, tracked job, mechanism, letters or compass option")
			check(s.workshop.finished.is_empty() and s.workshop.memory.is_empty(),"Optional workbench session starts at default state")
			await tour()
			check((int(s.marks[0][0])&s.DONE)!=0 and FileAccess.file_exists(STORY),"Won market radio task using this edition's real controls")
			check(s.market_cable==1,"Real tower approach unlocks its own cable end only")
			print("SAVE_NAMESPACE ",phase," ",total-failures,"/",total)
			if failures==0:
				root.close_requested.emit()
				return
		else:
			check(s.current==0 and s.marks[0]==[15,0,0] and s.marks[1]==[0,0,0] and s.marks[2]==[0,0,0],"Actual earned completion survives a new process; no old completions")
			check(s.has_saved_foothold(0) and not s.has_saved_foothold(2) and not s._ending_seen,"New safe foothold remains but old status is absent")
			check(s.market_cable==1,"Only the earned tower cable end persists; old other end stays locked")
			var saved:Vector3=s._local_spawns.get(0,Vector3.ZERO)
			await tap(KEY_ENTER)
			for i in 600:
				if s.flow not in ["loading","shelf"]:break
				await tick(1)
			if s.flow=="dialog":await tap(KEY_ESCAPE)
			await tick(31)
			check(s.flow=="play" and p.position.distance_to(saved)<.19 and p.is_on_floor(),"Actual new F5 entry resumes the earned foothold")
	print("SAVE_NAMESPACE ",phase," ",total-failures,"/",total)
	if s.active:s.leave()
	game.queue_free()
	await tick(7)
	quit(1 if failures>0 else 0)
