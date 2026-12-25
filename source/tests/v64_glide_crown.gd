extends "res://tests/v64_glide.gd"
## Equilibrium feedback in updrafts. No threshold depends on the draw rate.
const Sound = preload("res://game/sound.gd")
var audio
var deliveries := []

func on_action(label: String) -> void:
	audio.play_event(label)
	if label!="风满": return
	var route := "headless"
	if DisplayServer.get_name()!="headless":
		route=audio.feet.stream.resource_path.get_file()
		if audio.feet.volume_db>-15.:route="loud"
	deliveries.append([p.position.y,p.velocity.y,p.glide._steady_at_top,route])

func trace_hover(quiet: bool,fp: bool) -> void:
	p.set_comfort({"reduced_motion":quiet})
	p.set_first_person(fp)
	await reset_landing(-32)
	key(KEY_SPACE)
	await ticks(80)
	check(p.glide.lifting and not logbook.has("风满"),"still rising")
	var labels=[]
	for i in 185:
		var label: String=p.glide.caption()
		if labels.is_empty() or labels.back()!=label:labels.append(label)
		await physics_frame
	check(labels==["借风上升","悬停"],"no transitory caption: "+str(labels))
	check(p.glide.caption()=="悬停" and logbook.count("风满")==1,"reached equilibrium")
	if not fp:
		check(p.glide.wing._signal>.995 and p.glide.wing._air.y<.05,"cyan light outlasts wingtip rise")
	for j in 3:
		key(KEY_SPACE,false)
		await ticks(12)
		key(KEY_SPACE)
		await ticks(77)
	check(logbook.count("风满")==1,"stow and redeploy cannot duplicate chime")
	check(p.glide.hovering and absf(p.velocity.y)<.05,"stationary after redeploy")
	key(KEY_W)
	await ticks(87)
	check(not p.glide.hovering and logbook.count("风满")==1,"exit without a second cue")
	release()

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	if DisplayServer.get_name()!="headless":RenderingServer.render_loop_enabled=false
	make_world()
	audio=Sound.new()
	root.add_child(audio)
	p.action_performed.connect(on_action)
	p.configure_glide(true)
	var sample=load("res://assets/v64/flight/crown.wav")
	check(sample!=null and sample.get_length()>.30 and sample.get_length()<.33,"short reed sample")
	await launch(-16)
	await ticks(175)
	check(logbook.has("借风") and not logbook.has("风满"),"crossing without dwelling")
	vent.position=Vector3(-32,20.,0.)
	for quiet in [false,true]:
		for fp in [false,true]:await trace_hover(quiet,fp)
	p.set_comfort({"reduced_motion":false})
	p.set_first_person(false)
	await reset_landing(-32)
	key(KEY_SPACE)
	await ticks(100)
	key(KEY_W)
	await ticks(153)
	check(not logbook.has("风满"),"no preemptive announcement")
	box(Vector3(-32,27.,0.),Vector3(5,.5,5))
	await reset_landing(-32)
	key(KEY_SPACE)
	await ticks(330)
	check(p.position.y<25.2 and not logbook.has("风满"),"blocked by a roof before peak")
	check(deliveries.size()==4,"one per visit")
	for d in deliveries:
		check(d[0]>30.95 and absf(d[1])<.10 and d[2]>=.16 and d[3] in ["headless","crown.wav"],"vertical equilibrium and sound route")
	release()
	p.configure_glide(false)
	p.action_performed.disconnect(on_action)
	platform.queue_free()
	for speaker in audio.get_children():
		if speaker is AudioStreamPlayer or speaker is AudioStreamPlayer3D:speaker.stop()
	audio.queue_free()
	await ticks(6)
	# The Dummy output callback runs in wall time, not fixed-fps time.
	if DisplayServer.get_name()!="headless":
		for mix in 4:
			OS.delay_msec(35)
			await process_frame
	print("crown ",deliveries)
	print("V64_GLIDE_CROWN %d/%d"%[checks-errors,checks])
	quit(0 if errors==0 else 1)
