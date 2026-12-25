extends SceneTree
## Release QA: drive the actual F5 input, approach/interaction gating, atlas,
## alternate order, loss/recovery, non-overlapping saves and city handback.
## Positions in this suite put the runner near tasks; map authors separately
## test continuous movement and authored takeoff approaches.
var g
var s
var checks := 0
var failed := 0
var savefile := ""

func _initialize() -> void: _run.call_deferred()
func _step(n := 3) -> void:
	for _i in n: await physics_frame

func _tap(code: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _step()

func _assert(note: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print("OK " if ok else "FAIL ",note)

func _approach(id: String) -> bool:
	if not is_instance_valid(s.stage) or not s.stage.anchors.has(id): return false
	var pt: Vector3 = s.stage.anchors[id]
	for d in [Vector3.BACK,Vector3.FORWARD,Vector3.RIGHT,Vector3.LEFT,Vector3.ZERO]:
		var at: Vector3 = pt + d*.70 + Vector3.UP*.14
		g.player.respawn(at,-d if d!=Vector3.ZERO else Vector3.FORWARD)
		await _step(18)
		if s._nearest(g.player.global_position)==id: return true
	return false

func _use(id: String) -> void:
	var close_enough := await _approach(id)
	_assert("%s: feet and line of sight reach %s" % [s.data().name,id],close_enough)
	if not close_enough: return
	await _tap(KEY_ENTER)
	_assert("%s opens district interface" % id,s.flow in ["dialog","shelf"])
	if id=="task_b" and s.flow=="dialog":
		var report: Dictionary = s.data().tasks[0].get("report",{})
		if not report.is_empty() and int(s.marks[s.current][0])&1 and not int(s.marks[s.current][0])&4:
			var correct := int(report.correct)
			var wrong: int = (correct+1)%report.options.size()
			var option := _find_button(s.ui.screen,str(report.options[wrong]))
			_assert("wrong answer button is available",is_instance_valid(option))
			if is_instance_valid(option): option.pressed.emit()
			await _step()
			_assert("wrong answer does not mark communications complete",not int(s.marks[s.current][0])&4)
			option = _find_button(s.ui.screen,str(report.options[correct]))
			_assert("correct answer accessible after retry",is_instance_valid(option))
			if is_instance_valid(option): option.pressed.emit()
			await _step() 
	if s.flow=="dialog": await _tap(KEY_ESCAPE)

func _find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text==caption: return node
	for child in node.get_children():
		var found := _find_button(child,caption)
		if found!=null: return found
	return null

func _run() -> void:
	g = load("res://main.tscn").instantiate()
	savefile = "user://qa-open-%d.cfg" % Time.get_ticks_usec()
	g._save_file = savefile
	root.add_child(g)
	await _step(3)
	_assert("V6.3 launches in the original game",ProjectSettings.get_setting("application/config/version")=="6.3.0" and g.phase=="menu")
	s = g.story
	if not is_instance_valid(s):
		_assert("director must compile",false)
		quit(1)
		return
	await _tap(KEY_F5)
	_assert("F5 opens an unstarted 3-district selection",s.active and s.flow=="shelf" and s.districts.size()==3)
	if not s.active or s.districts.size()!=3:
		quit(1)
		return
	# The final station can be the first stop; none of the 3 map entries
	# requires the previous chapter or a staged line to unlock.
	for index in [2,0,1]:
		s.travel(index)
		await _step(20)
		if not is_instance_valid(s.stage):
			_assert("district %d builds" % index,false)
			break
		var prefix: String = s.data().name
		_assert(prefix+": free play starts without any accepted job",s.flow=="play" and s.stage.location==index and s.marks[index]==[0,0,0])
		_assert(prefix+": player camera on real ground",g.player.camera.current and g.player.is_on_floor())
		_assert(prefix+": six residents and six task devices",s.stage.residents.size()==6 and s.stage.equipment.size()==6)
		_assert(prefix+": open-world size",s.stage.bounds.x>=58. and s.stage.bounds.y>=58.)
		var at: Vector3 = g.player.global_position
		Input.action_press("forward")
		await _step(20)
		Input.action_release("forward")
		await _step(4)
		_assert(prefix+": uncommissioned movement is not constrained to a scripted transition",g.player.global_position.distance_to(at)>.55 and s.marks[index]==[0,0,0])
		await _tap(KEY_TAB)
		_assert(prefix+": Tab opens independent atlas with an actual minimap",s.flow=="journal" and is_instance_valid(s.ui.paper_atlas))
		await _tap(KEY_TAB)
		_assert(prefix+": Tab closes the atlas instead of cycling focus",s.flow=="play")
		if s.stage.anchors.has("lookout"):
			await _use("lookout")
			_assert(prefix+": optional vista does not start any mission",s.vistas[index] and s.marks[index]==[0,0,0])
		for npc in ["contact","coordinator","optional_npc","optional_npc2","local1","local2"]:
			await _use(npc)
		var before: int = s.marks[index][0]
		await _use("task_b")
		_assert(prefix+": true early interaction, no sequence bypass if ordered",int(s.marks[index][0])==(10 if index==2 else before))
		for location in ["optional2_a","optional_a","task_a","optional2_b","optional_b"]:
			await _use(location)
		if index!=2: await _use("task_b")
		_assert(prefix+": all three completed, including two interleaved side jobs",s.marks[index]==[15,15,15])
		for i in range(3):
			for n in s.stage.outcomes[i]:
				if n is CollisionShape3D: _assert(prefix+": restored bridge now solid",not n.disabled)
				else: _assert(prefix+": district visibly responds",n.visible)
		if index in [1,2]:
			var found := await _approach("optional_npc")
			_assert(prefix+": return to the courier quest giver",found)
			if found:
				await _tap(KEY_ENTER)
				var retry := _find_button(s.ui.screen,"再送一趟")
				_assert(prefix+": optional transport can be replayed",is_instance_valid(retry))
				if is_instance_valid(retry):
					retry.pressed.emit()
					var pick_up := await _approach("optional_a")
					if pick_up: await _tap(KEY_ENTER)
					_assert(prefix+": repeat time starts at pickup only",s._replay_step==1)
					var hand_over := await _approach("optional_b")
					if hand_over: await _tap(KEY_ENTER)
					_assert(prefix+": repeat records time without reopening completed flags",s._replay_job==-1 and int(s.best[index][1])>0 and s.marks[index]==[15,15,15])
					if s.flow=="dialog": await _tap(KEY_ESCAPE)
		var flags: Array = s.marks[index].duplicate()
		g.player.global_position.y = s.stage.fall_y-4.
		await _step(28)
		_assert(prefix+": falling recovers while preserving all flags",g.player.global_position.y>s.stage.fall_y and s.marks[index]==flags)
		root.focus_exited.emit()
		await _step()
		_assert(prefix+": background loses focus safely",s.flow=="pause" and paused)
		await _tap(KEY_TAB)
		_assert(prefix+": Tab opens the atlas from pause",s.flow=="journal")
		s.show_shelf()
		_assert(prefix+": can return to district atlas at any time",s.flow=="shelf")
		if index==0:
			s.resume()
			await _tap(KEY_F4)
			_assert(prefix+": F4 can configure graphics while story is safely paused",g.settings_open() and s.flow=="pause" and paused)
			if g.settings_open(): g.settings.close_panel(false)
			s.show_shelf()
	_assert("three replies unlock the ending",s.ending_available())
	if s.ending_available():
		s.ending()
		_assert("epilogue is available without leaving the map behind",s.flow=="ending")
	g._show_menu()
	_assert("original city and title restored on exit",not s.active and g.phase=="menu" and g.city.is_inside_tree())
	await _tap(KEY_F5)
	_assert("completed main and optional jobs survived save/re-entry",s.marks==[[15,15,15],[15,15,15],[15,15,15]] and s._ending_seen)
	g._show_menu()
	var damaged := FileAccess.open(s.path,FileAccess.WRITE)
	if damaged: damaged.store_string("[story]\ndistrict=2\n")
	damaged = null
	await _tap(KEY_F5)
	_assert("truncated current save is rejected; intact previous profile survives",s.marks==[[15,15,15],[15,15,15],[15,15,15]] and s._recover_save)
	g._show_menu()
	await _tap(KEY_F9)
	_assert("old chase independent from the story",g.escape.active and not s.active)
	g._show_menu()
	await _tap(KEY_B)
	_assert("old relay independent from the story",g.campaign.active and not s.active)
	g._show_menu()
	await _step()
	for suffix in ["",".previous",".tmp"]:
		var path: String = s.path+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("V63_OPENSTORY %d/%d" % [checks-failed,checks])
	quit(1 if failed else 0)
