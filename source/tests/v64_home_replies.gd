extends "res://tests/v64_receipt_live.gd"
## Full F5 entry, reply archive, contact and original receipt pauses.
## Controlled placement and isolated job flags; the movement tests own
## the complete parkour paths. No temporary config shared with the player.
var test_file := ""
var _original_options := {}
var capture := false
var shot := false

func _fake_jobs(neighbors: int) -> void:
	for d in 3:
		s.marks[d]=[15,15 if neighbors&(1<<(2*d)) else 0,15 if neighbors&(2<<(2*d)) else 0]

func _sheet() -> Node3D:
	return s.stage.get_node_or_null("DistrictArt/HearthReplies")

func _check_cards(value: int, project := false) -> void:
	var group:=_sheet()
	if not group:
		_check(value==0,"empty board only when no notes are expected %d"%value)
		return
	var good:=true
	var correct:=true
	var eye:Camera3D=s._talk_cam
	var viewport:=root.get_visible_rect().size
	var edges:=Rect2()
	var count:=0
	for i in 7:
		var leaf:MeshInstance3D=group.find_child(s.home.CARDS[i],true,false)
		if not is_instance_valid(leaf) or leaf.visible!=bool(value&(1<<i)):
			good=false
			continue
		if not leaf.visible: continue
		count+=1
		var tag:Label3D=leaf.get_node("Signed")
		correct=correct and tag.text==s.home.SIGNERS[i] and tag.font_size==48
		if not project: continue
		for k in 8:
			var q:=leaf.to_global(leaf.get_aabb().get_endpoint(k))
			var uv:=eye.unproject_position(q)/viewport
			if k==0 and count==1: edges=Rect2(uv,Vector2.ZERO)
			else: edges=edges.expand(uv)
	_check(good and correct,"only original earned signatures appear for bits %02d"%value)
	if project and count:
		print("SCREEN ",value," ",edges)
		_check(edges.position.x>.012 and edges.end.x<.988 and edges.position.y>.015 and edges.end.y<.519,"notes clear future dialogue")

func _shot(name: String) -> void:
	await _step(22)
	var inside:=true
	var viewport:=Rect2(Vector2.ZERO,root.get_visible_rect().size).grow(1.)
	for item in s.ui.screen.find_children("*","Control",true,false):
		if not item.is_visible_in_tree() or not (item is Label or item is Button): continue
		if not viewport.encloses(item.get_global_rect()):
			print("OVER ",name," ",item.text," ",item.get_global_rect())
			inside=false
	_check(inside,"all text and choices readable "+name)
	if capture:_frame(name)

func _close() -> void:
	await _tap(KEY_ESCAPE)
	await _step(16)
	_check(s.flow=="play" and g.player.visible,"no second blocking dialog or hidden actor")

func _slot(approach: float, expected: int, tag: String) -> void:
	var board:Vector3=s.home.BOARD
	g.player.respawn(board+Vector3(approach,.12,1.03),Vector3.FORWARD)
	await _step(28)
	var id:String=s._nearest(g.player.global_position)
	_check(id==s.home.ID,"board from "+tag+" got "+id)
	if id!=s.home.ID:return
	await _tap(KEY_ENTER)
	await _shot(tag+"_early")
	var timed:bool=s._talk_tween!=null and s._talk_tween.is_running()
	await _step(108)
	_check(s.flow=="dialog" and _visible().contains("留给林渡") and not s.home.checked_in,"inspecting cannot speak for player")
	_check(s.reduce_motion()!=timed,"honours reduced motion")
	_check_cards(expected,true)
	if capture and not shot:_frame(tag)
	await _close()

func _run() -> void:
	g=load("res://main.tscn").instantiate()
	test_file="user://qa-home-replies-%d.cfg"%Time.get_ticks_usec()
	g._save_file=test_file
	root.add_child(g)
	await _step(12)
	s=g.story
	capture=DisplayServer.get_name()!="headless" and folder!=""
	shot="brief" in options
	_original_options=g.settings.options.duplicate(true)
	await _tap(KEY_F5)
	await _step(20)
	_fake_jobs(0)
	_check(s.ending_available(),"no optional tasks required")
	s.ending()
	await _shot("zero-end")
	_check(s.flow=="ending" and not s.home.checked_in and not _visible().contains("我也平安") and not _visible().contains("六张"),"unvisited ending makes no choice; no unwanted checklist")
	var link: Button
	for button in s.ui.screen.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and button.text.contains("许遥"):
			link=button
			break
	_check(is_instance_valid(link),"acknowledgement can lead into any district")
	if is_instance_valid(link):
		link.grab_focus()
		await _tap(KEY_ENTER)
	else: await s.revisit(0)
	await _step(36)
	_check(s.flow=="play" and s.current==0 and s.stage.anchors.has(s.home.ID),"real delivered crates and unrestricted return")
	_check_cards(0)
	g.settings.options.reduced_motion=true
	await _slot(-.36,0,"zero-side")
	await _use("coordinator")
	await _step(21)
	_check(not s.home.checked_in and s.home.visited==1,"visiting still doesn't speak for player")
	await _close()
	var states:=[0,17,38,63] if capture else Array(range(64))
	for n in states:
		_fake_jobs(n)
		var before:Array=s.marks.duplicate(true)
		s.home.bind(s)
		s.home.bind(s)
		_check_cards(n)
		_check(before==s.marks and not s.home.checked_in,"read-only reconstruction")
		if n==17:await _slot(.34,n,"two-side")
	_fake_jobs(63)
	s.home.bind(s)
	g.settings.options.reduced_motion=false
	await _slot(-.41,63,"all-left")
	g.settings.options.reduced_motion=true
	await _slot(.42,63,"all-right")
	await _use("coordinator")
	await _step(18)
	_check(not s.home.checked_in and s.ui._focus.text.contains("我也平安"),"a voluntary choice after speaking")
	if capture and not shot:_frame("xuyao")
	await _tap(KEY_ENTER)
	await _shot("seven")
	_check(_visible().contains("我也平安") and _visible().contains("六张") and s.home.checked_in,"real key adds the runner only upon explicit consent")
	_check_cards(127,true)
	if not capture:
		for bits in 64:
			_fake_jobs(bits)
			s.home.bind(s)
			_check_cards(64+bits)
			_check(s.home.checked_in and s.home.visited==1,"changing neighbours cannot speak twice")
		_fake_jobs(63)
		s.home.bind(s)
	await _close()
	s.ending()
	await _shot("return-end")
	_check(_visible().contains("林渡：我也平安") and _visible().contains("六张"),"archive reflects actual voice and neighbors")
	if not capture:
		g._show_menu()
		await _step(12)
		await _menu(0)
		_check_cards(127)
		_check(s.home.checked_in and s.home.visited==1 and s.marks==[[15,15,15],[15,15,15],[15,15,15]],"profile restores actual job bits and visit state only")
		_check(s.stage.find_children("HearthReplies*","Node3D",true,false).size()==1,"no duplicate display")
	g.settings.options=_original_options
	s.leave()
	await _step(6)
	g.queue_free()
	await _step(8)
	print("V64_HOME_REPLIES %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
