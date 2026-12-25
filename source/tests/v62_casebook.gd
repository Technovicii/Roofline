extends SceneTree
## V6.2 story fixture. Run from the source tree with Godot 4.5.1:
##   godot --headless --fixed-fps 60 --script tests/v62_casebook.gd
##   godot --fixed-fps 60 --disable-render-loop --script tests/v62_casebook.gd -- --pointer
## Never reads or updates the player's story file. Direct placements below
## isolate interaction rules and do NOT constitute course traversal tests.
var game
var d
var p
var passed := 0
var failed := 0
var use_pointer := false
var capture_dir := ""

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> bool:
	if ok:
		passed += 1
		print("PASS ",label)
	else:
		failed += 1
		push_error("FAIL "+label+" [chapter=%d flow=%s done=%d]"%[d.chapter,d.flow,d.done])
	return ok

func _ticks(n:=3) -> void:
	for i in n: await physics_frame

func _draw_now(name: String="") -> void:
	if not use_pointer: return
	await process_frame
	RenderingServer.force_draw(false,1./60.)
	await process_frame
	if not name.is_empty() and not capture_dir.is_empty():
		RenderingServer.force_draw(false,1./60.)
		var frame := root.get_texture().get_image()
		var error := frame.save_jpg(capture_dir.path_join(name+".jpg"),.96)
		_check(error==OK,name+" screenshot")

func _down(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _key(code: Key) -> void:
	_down(code,true)
	_down(code,false)

func _read_all() -> void:
	for i in 30:
		if d.flow!="talk": return
		_key(KEY_ENTER)
		await _ticks(2)

func _new_chapter(id: int) -> void:
	d.start(id,true)
	await _ticks()
	await _read_all()
	await _ticks(8)

func _at(slot: int, district:=true) -> void:
	var pos: Vector3 = d.stage.urban.pos(slot) if district else Vector3(0.,0.,-40.*slot)
	p.respawn(pos+Vector3.UP*.054)
	await _ticks(18)

func _point(id: String) -> Vector2:
	if not d.ui.area.has(id):
		_check(false,"missing clickable region "+id)
		return Vector2.ZERO
	return d.ui.area[id].get_center()

func _pointer(local: Vector2, motion: bool, held: bool) -> void:
	# Feed through the viewport and Control's real transformed mouse path;
	# the arguments are the 1280 x 720 artwork coordinates, not OS pixels.
	var physical: Vector2 = root.get_final_transform()*d.ui.sheet.get_global_transform_with_canvas()*local
	var ev: InputEventMouse
	if motion:
		ev = InputEventMouseMotion.new()
	else:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = held
		ev = click
	ev.position = physical
	ev.global_position = physical
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _click(id: String) -> void:
	var at := _point(id)
	_pointer(at,true,false)
	_pointer(at,false,true)
	_pointer(at,false,false)
	await _ticks()

func _drag(id: String, dest: Vector2, name: String="") -> void:
	var at := _point(id)
	_pointer(at,true,false)
	_pointer(at,false,true)
	_pointer(at.lerp(dest,.5),true,true)
	_pointer(dest,true,true)
	if not name.is_empty(): await _draw_now(name)
	_pointer(dest,false,false)
	await _ticks()

func _typography() -> void:
	var actual := 0
	var ok := true
	for entry in d.BOOK:
		var dialogue: Array = entry.intro.duplicate()
		dialogue.append_array(entry.outro)
		for beat in entry.beats: dialogue.append_array(beat.lines)
		for item in dialogue:
			actual+=1
			var text: String = item.get_slice("｜",1) if "｜" in item else item
			var rows: Array = d.ui._rows_for(text,22,900.)
			if rows.size()>2: ok=false
			for line in rows:
				if line.is_empty() or line[0] in d.ui.CLOSE_MARKS or line[-1] in d.ui.OPEN_MARKS: ok=false
				if d.ui.F.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x>900.1: ok=false
		if d.ui._rows_for(entry.pitch,19,467.).size()>2: ok=false
	_check(ok,"all %d base dialogue cards and shelf summaries fit their frames"%actual)

func _opening() -> void:
	_key(KEY_F5)
	await _ticks()
	if not _check(d.flow=="shelf" and d.unlocked==0,"F5 opens a fresh chapter shelf"): return
	_key(KEY_ENTER)
	await _ticks()
	_check(d.chapter==0 and d.flow=="talk" and d.lines.size()==1,"one short opening before control")
	_key(KEY_ENTER)
	await _ticks(8)
	_check(d.flow=="play" and d.target_slot==2 and d.done==0,"first objective is the breakfast shop, not a distant generic pad")
	_key(KEY_ENTER)
	await _ticks(23)
	_check(d.flow=="play" and d.done==0,"Enter from the tower cannot start a remote conversation")
	_key(KEY_F2)
	await _ticks()
	_check(d.clean and not d.ui.visible,"clean run hides HUD")
	_key(KEY_TAB)
	await _ticks()
	_check(d.flow=="journal" and d.ui.visible,"map still accessible in clean mode")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _ticks()
	_check(d.flow=="notes" and d.casebook.evidence_mask(d)==0 and d.casebook.checked_mask(d)==0,"opening notes reveal no late clues")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	await _ticks()
	_check(d.flow=="timeline" and "林苒" not in str(d.casebook.history(d)),"early timeline does not reveal the letter's discovery")
	_key(KEY_TAB)
	_check(d.flow=="notes","Tab from timeline returns to notebook")
	_key(KEY_ESCAPE)
	_key(KEY_TAB)
	await _ticks()
	_check(d.clean and d.flow=="play" and not d.ui.visible,"closing notes restores clean run")
	_key(KEY_F2)
	for n in [2,4]:
		await _at(n)
		_check(d.flow=="play" and d.available>=0,"stop %d waits for local confirmation"%n)
		_key(KEY_ENTER)
		await _read_all()
		await _ticks()
	var route: Dictionary = d.ui.field_map.route()
	_check(route.slot==6 and route.first.is_equal_approx(d.stage.urban.pos(5)) and route.distance>48.,"letter points through west gallery instead of the void")
	await _at(6)
	_key(KEY_ENTER)
	await _ticks()
	route = d.ui.field_map.route()
	_check(d.tasks&1 and d.done==3 and route.slot==7 and d.flow=="play","posting and checking the directory are separate actions")
	_check("纸袋" in d.casebook.shelf_line(d,0) and "林苒" not in d.casebook.shelf_line(d,0),"resume shelf remembers delivery without spoiling the paper bag")

func _interviews() -> void:
	await _new_chapter(1)
	_check(d.casebook.evidence_mask(d)==0,"replaying a chapter starts an empty evidence page")
	var mask := 0
	for n in [5,1,3]:
		await _at(n)
		_check(d.flow=="play","witness %d does not interrupt a landing"%n)
		_key(KEY_ENTER)
		await _read_all()
		await _ticks()
		mask |= 1<<int(d.STOPS[1].find(n))
		_check(d.casebook.evidence_mask(d)==mask and d.casebook.checked_mask(d)==0,"interview order %d retained without revealing comparisons"%mask)
		if n in [5,1]:
			await _pin("pin1")
			var via: int = 4 if n==5 else 2
			var nav: Dictionary = d.ui.field_map.route()
			_check(nav.first.is_equal_approx(d.stage.urban.pos(via)) and absf(nav.distance-64.)<.05,"equal paths favor the fresh overlook at %d"%via)
	_check(d.mission_edges().has([5,6]) and d.mission_edges().has([1,6]),"both return paths open after field visits")
	_check(d.ui.field_map.route().slot==6,"last statement points to the repair shop")

func _compare() -> void:
	await _new_chapter(4)
	_check(d.casebook.evidence_mask(d)==7 and d.casebook.checked_mask(d)==0,"cabinet starts with three field records and no findings")
	for i in 3:
		await _at(i+1,false)
		var before := (1<<i)-1
		if not _check(d.flow=="play" and d.done==before,"cabinet %d waits for local Enter"%i): return
		_down(KEY_ENTER,true)
		await _ticks(6)
		_down(KEY_ENTER,true)
		_down(KEY_ENTER,false)
		if not _check(d.flow=="inquest" and d.casebook.index==i and d.done==before,"held Enter cannot confirm evidence on entry"): return
		var wrong: int = [2,1,0][i]
		_key((KEY_1+wrong) as Key)
		await _ticks()
		_check(d.flow=="inquest" and d.done==before and d.casebook.examined==1<<wrong and d.casebook.last_mismatch==wrong and not d.casebook.NUDGES[i][wrong].is_empty(),"mismatch explains what this slip actually proves")
		_key(KEY_ESCAPE)
		await _ticks()
		_check(d.flow=="play" and d.done==before and p.is_on_floor(),"withdraw keeps the physical desk and progress")
		_key(KEY_ENTER)
		await _ticks()
		if not _check(d.flow=="inquest" and d.casebook.last_mismatch==-1,"reopening clears temporary mismatch"): return
		_key([KEY_1,KEY_3,KEY_2][i])
		await _ticks()
		_check(d.flow=="talk" and d.awaiting==i and d.done==before,"reading a finding precedes its save")
		await _read_all()
		await _ticks()
		_check(d.casebook.checked_mask(d)==(1<<(i+1))-1,"only committed comparisons appear in notes")
		if i==1:
			game._show_menu()
			await _ticks()
			_key(KEY_F5)
			await _ticks()
			if not _check(d.chosen==4 and d.can_continue(4),"F5 resumes a partial investigation"): return
			var text: String = d.casebook.shelf_line(d,4)
			_check("2 / 3" in text and "调度批复" in text,"resume shelf points at the next cabinet, not the chapter start")
			await _draw_now("resume")
			_key(KEY_ENTER)
			await _ticks(8)
			_check(d.flow=="play" and d.done==3 and d.target_slot==3,"only the third cabinet remains after reopening")
	_check(d.done==7 and d.target_slot==4,"all three records lead to the dispatcher")

func _pin(key: String) -> void:
	_key(KEY_TAB)
	await _ticks(2)
	var choices: Array = d.options()
	if not _check(d.flow=="journal" and choices.has(key),"keyboard can select "+key): return
	for n in choices.find(key): _key(KEY_DOWN)
	_key(KEY_ENTER)
	await _ticks()
	_check(d.flow=="play" and d.pinned==key.substr(3).to_int(),"pin resumes without travel")

func _neighborhoods() -> void:
	await _new_chapter(6)
	var nav = d.ui.field_map
	await _pin("pin1")
	_check(nav.route().slot==7 and nav.resolve("map7")=="pin1" and nav.resolve("map2")=="","station sign, not its recipient, is clickable first")
	await _at(7)
	_key(KEY_ENTER)
	await _ticks()
	_check(d.tasks&1 and nav.route().slot==2 and nav.resolve("map7")=="" and nav.resolve("map2")=="pin1","taking the sign redirects to its recipient")
	_check("父亲" in d.casebook.shelf_line(d,6),"the shelf knows the sign is in hand")
	_check("等交给父亲" in d.casebook.margin_rows(d)[1][1],"notebook distinguishes fetched from handed over")
	await _pin("pin4")
	_check(nav.route().slot==8 and nav.resolve("map8")=="pin4" and nav.resolve("map5")=="","kite selected before its recipient")
	await _at(8)
	_key(KEY_ENTER)
	await _ticks()
	_check(d.tasks&2 and nav.route().slot==5 and nav.resolve("map5")=="pin4","kite points back to the child")
	await _at(4)
	_key(KEY_ENTER)
	await _read_all()
	await _ticks()
	_check(d.meal==d.Meal.HOT and "0 / 5" in d.ui._running_label() and "我手里" in d.casebook.margin_rows(d)[3][1],"a hot meal is carried but not counted as delivered")
	await _pin("pin-2")
	_check(nav.route().slot==6 and d.meal==d.Meal.HOT,"direct route goes to the northern handoff")
	for direct in [true,false]:
		await _new_chapter(7)
		await _pin("pin-3" if direct else "pin2")
		var start: int = 4 if direct else 7
		var route: Dictionary = nav.route()
		_check(route.slot==start and nav.resolve("map4")=="pin-3" and nav.resolve("map7")=="pin2","father can be sent via either physical route")
		await _at(start)
		_key(KEY_ENTER)
		await _ticks(5)
		_check(d.tasks&2 and d.pinned==2 and nav.route().slot==5 and nav.resolve("map5")=="pin2","father found, next stop is the actual reunion")
		_check("转运站" in d.casebook.shelf_line(d,7),"the shelf remembers contact, not just the unfinished rescue count")
		await _at(5)
		_key(KEY_ENTER)
		await _read_all()
		await _ticks(4)
		_check(d.done&4 and d.flow=="play","reunion confirms after contact")
		await _pin("pin0")
		_check(nav.route().slot==2 and nav.resolve("map1")=="","western power must be restored before escort")
		await _at(2)
		_key(KEY_ENTER)
		await _ticks(4)
		_check(d.tasks&1 and nav.route().slot==1 and nav.resolve("map1")=="pin0","lit stairway points back to the mother and child")

func _consequences() -> void:
	await _new_chapter(7)
	for mask in 8:
		d.done = mask
		var replies: Array = d.casebook.outro_for(d)
		var exact := true
		for i in 3:
			if replies.has(d.casebook.REPLIES[i])!=bool(mask&(1<<i)): exact=false
		_check(exact,"rescue replies match mask %d"%mask)
	d.done = 0
	d.favors = 2
	_check("站牌" in d.casebook.lines_for(d,2)[0],"retrieving the station sign changes the reunion")
	d.favors = 0
	_check("站牌" not in d.casebook.lines_for(d,2)[0],"skipped favor does not claim a station sign")
	await _new_chapter(8)
	var usual: int = d.casebook.lines_for(d,0).size()
	d.favors = 5
	_check(d.casebook.lines_for(d,0).size()==usual+1 and "花园" in d.casebook.lines_for(d,0)[0],"anonymous testimony and the garden promise reach the hearing")
	d.favors = 0
	_check(d.casebook.lines_for(d,0).size()==usual,"personalized lines do not mutate the original screenplay")
	d.branch = 0
	d.plea = 2
	d.favors = 18
	await _new_chapter(9)
	var recap := str(d.casebook.history(d))
	_check("北侧送了名单" in recap and d.PLEAS[d.plea] in recap and d.AMENDMENTS[d.plea] not in recap,"recap knows prior choices but not the epilogue")
	_check("站牌" in d.casebook.lines_for(d,1)[2] and "小燕子" in d.casebook.lines_for(d,1)[2],"both personal deliveries show up in the final picture")
	d.branch = 1
	await _new_chapter(10)
	recap = str(d.casebook.history(d))
	_check("东侧取了原档" in recap and d.AMENDMENTS[d.plea] in recap,"postscript shows the correct outcome")
	d.heard |= 1<<d.part
	_check("换乘" in d.casebook.now(d) and d.ui._mark(6)[0]=="换乘处","collecting the last-platform tape exposes its transfer stop")
	d.heard = 0
	await _new_chapter(0)
	recap = str(d.casebook.history(d))
	_check("林苒" not in recap and "台风" not in recap and "听证会" not in recap,"newly replayed prologue has its own timeline")
	_check(d.casebook.checked_mask(d)==0 and d.casebook.evidence_mask(d)==0,"late progress never leaks into a replay of the opening")

func _pointer_trial() -> void:
	await _new_chapter(1)
	_key(KEY_TAB)
	await _draw_now("map")
	await _click("notes")
	if not _check(d.flow=="notes","click opens notebook"): return
	await _draw_now("notes")
	await _click("timeline")
	_check(d.flow=="timeline","click opens personal timeline")
	await _draw_now("timeline")
	await _click("to_notes")
	_check(d.flow=="notes","click returns to notebook")
	await _draw_now()
	await _click("to_map")
	await _draw_now()
	await _click("map5")
	_check(d.flow=="play" and d.pinned==2 and d.target_slot==5,"map label pins the seafront without teleporting")
	await _new_chapter(6)
	_key(KEY_TAB)
	await _draw_now()
	await _click("pin-2")
	_check(d.flow=="play" and d.pinned==-2 and d.target_slot==6,"a direct exit does not require optional jobs")
	await _new_chapter(7)
	_key(KEY_TAB)
	await _draw_now("rescue")
	await _click("map4")
	_check(d.flow=="play" and d.pinned==-3 and d.ui.field_map.route().slot==4,"direct father map label lands on the radio")
	await _new_chapter(4)
	for i in 3:
		await _at(i+1,false)
		_key(KEY_ENTER)
		await _draw_now("cabinet%d"%i)
		if not _check(d.flow=="inquest","mouse case %d"%i): return
		var card: String = ["field0","field2","field1"][i]
		var wrong: String = ["field2","field1","field0"][i]
		await _drag(card,Vector2(650.,568.))
		_check(d.flow=="inquest" and d.ui.desk._drag=="" and d.casebook.last_mismatch==-1,"drop on empty space is canceled")
		await _click(wrong)
		_check(d.flow=="inquest" and d.casebook.last_mismatch>=0,"mouse mismatch leaves all field materials accessible")
		await _draw_now()
		if i==1: await _click(card)
		else: await _drag(card,Vector2(358.,304.),"dropped%d"%i)
		if not _check(d.flow=="talk" and d.awaiting==i,"real mouse selects the submitted card"): return
		await _draw_now()
		await _click("next")
		await _read_all()
		await _ticks()
		_check(d.done==(1<<(i+1))-1,"mouse commits cabinet %d"%i)
	_check(d.done==7,"all three records confirmed with pointer input")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	use_pointer = "--pointer" in args
	for arg in args:
		if arg.begins_with("--capture-dir="): capture_dir = arg.trim_prefix("--capture-dir=")
	if use_pointer and DisplayServer.get_name()=="headless":
		push_error("--pointer requires a rendering display")
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	game._save_file = "user://qa-v62-case-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	d = game.story
	p = game.player
	await _ticks(5)
	_typography()
	await _opening()
	d.unlocked = 10
	await _interviews()
	await _compare()
	await _neighborhoods()
	await _consequences()
	if use_pointer: await _pointer_trial()
	game._show_menu()
	await _ticks()
	print("V6.2 field notebook ",passed,"/",passed+failed," | pointer=",use_pointer," | ",root.size)
	quit(int(failed!=0))
