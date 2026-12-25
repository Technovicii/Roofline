extends SceneTree
## Single active pocket, all other assignments retain their flags. Explicit
## action fixtures separate UI/animation checks from district route tests.
const Case = preload("res://game/openstory/courier_case.gd")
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

func _verify(d: int, i: int) -> void:
	var label: String = Case.FILES[d][i]
	_check(s._payload_kind==i and is_instance_valid(s._payload),label+" model present")
	if not is_instance_valid(s._payload): return
	var sleeve: Node3D = s._payload
	_check(sleeve.scene_file_path.ends_with(label+".glb"),"correct parcel "+label)
	var shape_ids: Array = g.player.find_children("*","CollisionShape3D",true,false)
	for suit in ["kite","ferry","foundry","summit"]:
		_check(g.player.visual.set_skin(suit),"wear "+suit)
		g.player.set_first_person(true)
		_check(not sleeve.is_visible_in_tree(),"hands only "+label)
		g.player.set_first_person(false)
		_check(sleeve.is_visible_in_tree() and sleeve.position.is_equal_approx(Case.MOUNT),"third-person "+label)
	_check(shape_ids==g.player.find_children("*","CollisionShape3D",true,false),"suit never reshapes motor")

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	g._save_file = "user://qa-case-%d.cfg"%Time.get_ticks_usec()
	root.add_child(g)
	await _step(6)
	s = g.story
	for d in 3:
		await _menu(d)
		_check(s._payload_kind<0,"empty on fresh visit")
		for j in 3:
			var pickup: String = s.TASK_POINTS[j][0]
			_check(s._action_caption(pickup).contains(str(s.data().tasks[j].a_tag)),"first action uses verb "+pickup)
			s._advance(j,0)
			_check(s._action_caption(pickup)=="" and s.nav.caption(pickup)=="已处理","no second pickup prompt "+pickup)
			s.resume()
			await _step(6)
			if not Case.FILES[d][j].is_empty():
				_verify(d,j)
			elif d==2:
				_check(s._payload_kind==(-1 if j==0 else 1),"turning on power adds no extra baggage")
		if d!=2:
			s.track(0)
			_check(s._payload_kind==0,"selected document visible")
			s.track(1)
			_check(s._payload_kind==1,"selected cargo 1 visible")
			s.track(2)
			_check(s._payload_kind==2 and s.marks[d]==[9,9,9],"selecting does not discard any progress")
			s.resume()
			s._advance(2,1)
			s.resume()
			_check(s._payload_kind==1,"next loaded package after delivery")
		s._advance(1,1)
		s.resume()
		await _step(12)
		_check(s._payload_kind==(0 if d!=2 else -1),"retains only unfinished dispatch")
		s._start_replay(1)
		s._replay_advance(0)
		_check(s._payload_kind==1,"retry takes precedence")
		s._finish_replay()
		_check(s._payload_kind==(0 if d!=2 else -1),"restored after replay")
		s._advance(0,1,true)
		s.resume()
		await _step(3)
		_check(s._payload_kind<0,"clears when delivered")
	g._show_menu()
	await _step()
	_check(g.player.visual.find_children("Dispatch*","Node3D",true,false).size()==0,"base game unaffected")
	print("V64_CARRY_PLAY %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
