extends SceneTree
## Unsigned cargo survives a visit to another district or a reboot. That
## session counts for the storyline but cannot set a speed record. Independent
## of the map owners' continuous route replays (no geometry skipped there).
const Delivery = preload("res://game/openstory/delivery.gd")
var g
var s
var checks := 0
var failed := 0
var savefile := ""

func _initialize() -> void: _run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("OK " if ok else "FAIL ",label)

func _step(n := 4) -> void:
	for _i in n: await physics_frame

func _tap(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		root.push_input(e,true)
	await _step()

func _near(id: String) -> bool:
	var at: Vector3 = s.stage.anchors[id]
	for sign_value in [Vector3.BACK,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
		g.player.respawn(at+sign_value*.69+Vector3.UP*.14,-sign_value)
		await _step(34)
		if s._nearest(g.player.global_position)==id: return true
	return false

func _use(id: String) -> void:
	var found := await _near(id)
	_check(found,id+" can be approached")
	if found: await _tap(KEY_ENTER)

func _menu(index: int) -> void:
	if g.phase=="menu": await _tap(KEY_F5)
	if not s.flow=="shelf": s.show_shelf()
	s.travel(index)
	await _step(40)
	_check(s.flow=="play" and s.current==index,"play district %d"%index)

func _clock_boundaries() -> void:
	var d := Delivery.new()
	var best := [[0,0,0],[0,0,0],[0,0,0]]
	for town in 3:
		for j in [1,2]:
			if town==2 and j==2: continue
			var easy: int = Delivery.CUTS[town][j][0]
			var fast: int = Delivery.CUTS[town][j][1]
			_check(easy>fast and fast>0,"ordered targets %d-%d"%[town,j])
			d.begin(town,j,true)
			d.result(town,j,true,easy+1,best)
			_check(d.rank(town,j,best)==0,"too slow gets no badge")
			d.result(town,j,true,easy,best)
			_check(d.rank(town,j,best)==1,"exact regular cutoff included")
			d.lose(town,j,true)
			d.result(town,j,true,fast,best)
			_check(d.rank(town,j,best)==1,"a recovery never awards expert")
			d.begin(town,j,true)
			d.result(town,j,true,fast+1,best)
			_check(d.rank(town,j,best)==1,"one millisecond over expert cutoff")
			d.result(town,j,true,fast,best)
			_check(d.rank(town,j,best)==2,"exact clean cutoff counts")
			d.result(town,j,true,easy+1,best)
			_check(d.rank(town,j,best)==2,"a slower attempt keeps the achievement")
	d.begin(0,1,true)
	d.sample(0,1,true,2.,Vector3(4.,0.,0.),Vector3.ZERO,Vector3(10.,0.,0.))
	_check(d.trial_mid==0,"split never before halfway")
	d.sample(0,1,true,3.,Vector3(5.,38.,0.),Vector3.ZERO,Vector3(10.,0.,0.))
	d.sample(0,1,true,4.,Vector3(6.,38.,0.),Vector3.ZERO,Vector3(10.,0.,0.))
	_check(d.trial_mid==3000,"split records first horizontal crossing; no height rounding")
	var c := ConfigFile.new()
	d.save_district(c,"m",0)
	var loaded := Delivery.new()
	loaded.load_district(c,"m",0)
	_check(loaded.clean[0]==d.clean[0] and loaded.runs[0]==d.runs[0],"per-district records serialize")

func _labels() -> void:
	var mark: Label3D = s.stage.marks.coordinator
	var cam := root.get_camera_3d()
	var before := cam.global_transform
	var origin: Vector3 = s.stage.anchors.coordinator
	var last := 1.
	s.stage.mark_near(origin,true)
	for _i in 13:
		cam.global_position = origin+Vector3(0.,1.63,3.)
		s.stage.mark_near(origin+Vector3.BACK*3.,false,1./60.)
	for i in range(0,23):
		var dist := 3.-.1*i
		var at := origin+Vector3.BACK*dist
		cam.global_position = at+Vector3.UP*1.64
		s.stage.mark_near(at,false,1./60.)
		var alpha := mark.modulate.a if mark.visible else 0.
		_check(alpha<=last+.002 and last-alpha<.12,"no name pop at %.1fm"%dist)
		last = alpha
		if mark.visible: _check(mark.pixel_size<.00365,"near name width capped")
	for _i in 14: s.stage.mark_near(origin+Vector3.BACK*.72,false,1./60.)
	_check(not mark.visible,"name gone at face distance")
	cam.global_transform = before
	for _i in 13: s.stage.mark_near(origin+Vector3.BACK*3.,false,1./60.)
	_check(mark.visible,"name fades back after backing out")
	s.stage.face_resident("coordinator",origin+Vector3.BACK*2.)
	_check(not mark.visible,"portrait never shows duplicate name")
	s.stage.mute_residents()
	s.stage.mark_near(origin+Vector3.BACK*3.,false,1./60.)
	_check(mark.visible and mark.modulate.a<.12,"return from conversation fades in from zero")
	s.stage.mark_near(origin,true)
	_check(not mark.visible,"clean view hides sign immediately")

func _run() -> void:
	_clock_boundaries()
	if "unit" in OS.get_cmdline_user_args():
		quit(1 if failed else 0)
		return
	g = load("res://main.tscn").instantiate()
	savefile = "user://v64-receipt-%d.cfg"%Time.get_ticks_usec()
	g._save_file = savefile
	root.add_child(g)
	await _step(6)
	s = g.story
	await _menu(0)
	_labels()
	await _use("optional_a")
	_check(s.flow=="dialog" and s.marks[0][1]==9,"first pickup accepted at site")
	await _tap(KEY_ESCAPE)
	await _step(61)
	var before: float = s.clocks[0][1]
	await _tap(KEY_TAB)
	await _step(112)
	_check(absf(s.clocks[0][1]-before)<.002,"journal freezes delivery")
	await _tap(KEY_TAB)
	before = s.clocks[0][1]
	await _tap(KEY_R)
	_check(s.clocks[0][1]>=before+5. and s.clocks[0][1]<before+5.20 and s.delivery.faults[0][1]==1,"R adds five seconds once")
	_check(s._payload_kind==1 and s.marks[0][1]==9,"held item after R")
	await _menu(2)
	_check(s.delivery.interrupted[0][1] and s.marks[0][1]==9,"map change pauses request but marks assisted transport")
	await _menu(0)
	_check(s._payload_kind==1 and s.delivery.interrupted[0][1],"original item restored after district change")
	g._show_menu()
	await _step(5)
	await _menu(0)
	_check(s.marks[0][1]==9 and s._payload_kind==1 and s.delivery.faults[0][1]==1,"save/load preserves active delivery and penalty")
	await _use("optional_b")
	_check(s.marks[0][1]==15 and s.best[0][1]==0,"continuation gets completion but no false record")
	await _tap(KEY_ESCAPE)
	s._start_replay(1)
	await _use("optional_a")
	_check(s._replay_step==1 and s._payload_kind==1,"practice time starts at second pickup")
	before = s._replay_time
	await _tap(KEY_ESCAPE)
	await _step(120)
	_check(absf(s._replay_time-before)<.002,"paused practice does not tick")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_R)
	_check(s.delivery.trial_faults==1 and s._replay_time>=before+5. and s._payload_kind==1,"repeat fall does not remove package")
	await _use("optional_b")
	_check(s.best[0][1]>=5000 and s.delivery.clean[0][1]==0 and s.marks[0][1]==15,"completed practice has separate clean and absolute best")
	await _tap(KEY_ESCAPE)
	var previous: int = s.best[0][1]
	s._start_replay(1)
	await _use("optional_a")
	g._show_menu()
	await _step(4)
	await _menu(0)
	_check(s._replay_job<0 and s._payload_kind<0 and s.marks[0][1]==15 and s.best[0][1]==previous,"quit during replay preserves story and fastest signed leg")
	g._show_menu()
	await _step()
	print("V64_DELIVERY_RESUME %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)

