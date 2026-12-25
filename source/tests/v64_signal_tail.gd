extends "res://tests/v64_harbor_case.gd"
const Pilot=preload("res://game/openstory/harbor_ferry.gd")
var pilot
var voice:AudioStreamPlayer3D
var first: Array=[]
var last_playing:=false
var onsets:=0
var meter_pos:=.0
var audible_stride:=false
var snaps:=OS.get_environment("YH_PHOTOS")
func _listen():
	if not is_instance_valid(voice) or not is_instance_valid(pilot):return
	if voice.playing and not last_playing:
		onsets+=1
		if onsets==1:first=[s.flow,pilot._age,pilot._lights[0].visible,voice.get_playback_position()]
	if s.flow=="play" and voice.playing:
		meter_pos=maxf(meter_pos,voice.get_playback_position())
		audible_stride=audible_stride or p.get_speed()>3.2
	last_playing=voice.playing
func _state(label:String)->void:
	print("TRACE ",label," ",s.flow," age=",pilot._age," lights=",pilot._lights.map(func (lamp):return lamp.visible)," stream=",voice.playing," start=",first," position=",voice.get_playback_position()," paused=",voice.stream_paused," parent_can_process=",voice.can_process())
func _proof(label:String)->void:
	if not mouse or snaps=="":return
	RenderingServer.force_draw(false,1./60.)
	var image:=root.get_texture().get_image()
	_test(image.save_jpg(snaps.path_join(label+".jpg"),.95)==OK,"saved "+label)
func _talk(id:String)->void:
	if id!="task_b":
		await super._talk(id)
		_test(not voice.playing and first.is_empty(),"before finale "+id)
		return
	if stopped:return
	pilot=w.get_node_or_null("PortPilot")
	if not is_instance_valid(pilot):
		_test(false,"production ferry")
		stopped=true
		return
	var comfort:bool="still" in flags
	game.settings.options.reduced_motion=comfort
	p.set_comfort({"reduced_motion":comfort})
	_aim(w.anchors[id]-p.position)
	await _f(13)
	_test(s._near==id,"at real beacon")
	await _tap(KEY_ENTER,17)
	_test(s.flow=="console","signal wheel")
	for i in 13:await _tap(KEY_RIGHT,2)
	physics_frame.connect(_listen)
	await _tap(KEY_ENTER,17)
	_test(s.flow=="dialog" and (s.marks[1][0]&4)!=0,"complete existing job")
	var old:bool="old" in flags
	var immediate:=old or comfort
	var ages:float=pilot._age
	_state("receipt open")
	_test((onsets>0)==immediate and (first.is_empty() or first[0]=="dialog"),"only immediate path can emit in receipt")
	_test(pilot.phase==(2 if comfort else 1),"same physical state")
	_proof("receipt")
	await _f(72)
	_state("receipt held")
	_test(pilot._age==ages,"motion paused throughout reading")
	_test((onsets>0)==immediate,"holding receipt cannot start an ordinary new sound")
	if mouse and immediate:
		# Mix cursor tracks wall time, not simulation frames.
		var cutoff:=Time.get_ticks_msec()+1450
		while Time.get_ticks_msec()<cutoff:await process_frame
		_state("original sound after ~1.45s reading")
		_test(not voice.playing,"original sample can end entirely before resume")
	if "cancel" in flags:
		await _leave_and_reopen()
		physics_frame.disconnect(_listen)
		return
	if "leave" in flags:
		game._show_menu()
		await _f(16)
		_test(not s.active and onsets==0 and not voice.playing and not is_instance_valid(pilot),"quit cancels pending cue")
		physics_frame.disconnect(_listen)
		return
	if "vol0" in flags:
		game.settings.options.volume=0
		game.settings._apply("volume")
		_test(AudioServer.get_bus_volume_db(0)<-99.5,"the real 0% slider gates queued sound")
	if "mute" in flags:
		await _tap(KEY_M)
		_test(AudioServer.is_bus_mute(0) and voice.bus==&"Master","ordinary M mutes queued spatial audio")
	await _tap(KEY_ESCAPE,0)
	var later:bool="settings" in flags
	if "hold" in flags or later:
		await _tap(KEY_ESCAPE,0)
		_test(s.flow=="pause" and not voice.playing and onsets==0,"pause before first lamp")
		if later:
			game.settings.options.reduced_motion=true
			game.settings._apply("reduced_motion")
		var held_age:float=pilot._age
		await _f(72)
		_test(onsets==0 and (later or pilot._age==held_age),"read/pause cannot use kept reply")
		await _tap(KEY_ESCAPE,0)
	for tick in range(15):
		await _f(1)
		if onsets>0 and not immediate:break
	_state("running again")
	_test(s.flow=="play" and p.camera.current,"no forced camera / movement lock")
	if not immediate:
		_test(not first.is_empty() and first[0]=="play" and ((later and pilot.phase==2) or (first[1]>=.088 and first[1]<=.14)) and first[2],"first lamp aligns with audio")
		if not first.is_empty():
			_test(voice.stream.resource_path.ends_with("harbor.wav") and voice.global_position.is_equal_approx(w.anchors.task_b+Vector3.UP),"same 3D source and waveform")
	_proof("first-lit")
	var once:=onsets
	if mouse and "proof" in flags:
		await _leg(Vector3(111.55,14.2,-148.676),[],false,false,-100.,[],true)
		_aim(Vector3(71,5,-158)-p.position)
		_proof("still-running")
		if not immediate:
			_test(meter_pos>.018 and audible_stride,"WAV advances while the character runs")
	if "vol0" in flags:
		_test(AudioServer.get_bus_volume_db(0)<-99.5,"unchanged Master level at actual playback")
		game.settings.options.volume=100
		game.settings._apply("volume")
	voice.stop()
	await _tap(KEY_TAB,20)
	_test(s.flow=="journal","ordinary tabs work after signal")
	await _tap(KEY_TAB,18)
	_test(s.flow=="play" and onsets==once and not voice.playing,"no re-arm after returning from the journal")
	if "mute" in flags:
		_test(AudioServer.is_bus_mute(0),"no new bus bypasses mute")
		await _tap(KEY_M)
		_test(not AudioServer.is_bus_mute(0),"original mute toggle remains")
	physics_frame.disconnect(_listen)
func _enter_district(name:String)->void:
	for b:Button in s.ui.screen.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.accessibility_name.ends_with(name):
			b.grab_focus()
			await _tap(KEY_ENTER,10)
			return
	_test(false,"actual shelf entry "+name)
	stopped=true

func _leave_and_reopen()->void:
	var button:Button=null
	for b:Button in s.ui.screen.find_children("*","Button",true,false):
		if b.text=="查看其他街区":button=b
	if not button:
		_test(false,"shelf button exists")
		return
	button.grab_focus()
	await _tap(KEY_ENTER,24)
	_test(s.flow=="shelf" and onsets==0,"leaving through receipt button does not speak in shelf")
	await _enter_district("云台车站")
	for i in 650:
		if s.flow=="play":break
		await _f(1)
	_test(s.flow=="play" and s.current==2 and onsets==0 and not voice.playing,"no old cue in another district")
	game._show_menu()
	await _f(19)
	await _tap(KEY_F5,16)
	await _enter_district("旧港")
	for i in 650:
		if s.flow=="play":break
		await _f(1)
	var again=s.stage.get_node_or_null("PortPilot")
	await _f(28)
	_test(s.marks[1][0]==15 and again!=null and again.phase==2 and not voice.playing,"reopened save is moored and silent")
func _run()->void:
	flags=Array(OS.get_cmdline_user_args())
	# Until geometry calls bind(), an inert ferry has no director to read.
	var unbound:=Pilot.new()
	root.add_child(unbound)
	await _f(3)
	_test(unbound.phase==0 and not unbound.defer_reply(func():pass),"unbound ferry has no pending voice")
	unbound.queue_free()
	await _f(3)
	_test(not is_instance_valid(unbound),"unbound ferry frees cleanly")
	mouse=DisplayServer.get_name()!="headless"
	game=load("res://main.tscn").instantiate()
	game._save_file="user://signal-audio-%d.cfg"%Time.get_ticks_usec()
	root.add_child(game)
	await _f(20)
	voice=game.sound._response
	if voice==null:
		# Use the same AudioStreamPlayer3D method under headless Dummy; don't
		# claim audible playback time, live WAV checks belong to X11.
		voice=AudioStreamPlayer3D.new()
		game.sound._response=voice
		game.sound.add_child(voice)
	AudioServer.set_bus_mute(0,false)
	await _tap(KEY_F5,12)
	s=game.story
	_test(s.flow=="shelf","F5 story entrance")
	await _enter_district("旧港")
	for i in 650:
		if s.flow=="play":break
		await _f(1)
	p=game.player
	w=s.stage
	if not is_instance_valid(w) or s.flow!="play":
		quit(4)
		return
	await _f(45)
	p.set_comfort({"toggle_sprint":false})
	p.action_performed.connect(_act)
	_test(p.position.distance_to(w.anchors.spawn)<.24,"Natural spawn")
	await _main_case()
	voice.stop()
	voice.stream=null
	game._show_menu()
	await _f(12)
	game.queue_free()
	await _f(12)
	print("V64_SIGNAL_TAIL ",checks-errors,"/",checks,"  %.1f m  "%meters,actions)
	quit(1 if errors or stopped else 0)
