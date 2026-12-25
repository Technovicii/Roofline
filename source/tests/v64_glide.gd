extends SceneTree
## V6.4 flight regression; physical input only between restarts.
## godot --headless --fixed-fps 60 --path . --script tests/v64_glide.gd
const Keys = preload("res://game/keybindings.gd")
const Player = preload("res://game/player.gd")
var p
var platform: Node3D
var vent: Node3D
var logbook: Array[String] = []
var air_ticks := 0
var errors := 0
var checks := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS ",label)
	else:
		errors += 1
		printerr("FAIL ",label,": ",p.position," ",p.velocity," ",p.state," ",logbook)

func ticks(n: int) -> void:
	for i in n: await physics_frame

func key(code: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func release() -> void:
	for k in Keys.DEFAULTS+[KEY_J]: key(k,false)

func box(center: Vector3,size: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := BoxShape3D.new()
	s.size = size
	var c := CollisionShape3D.new()
	c.shape = s
	b.add_child(c)
	b.position = center
	platform.add_child(b)

func make_world() -> void:
	platform = Node3D.new()
	root.add_child(platform)
	for n in 5:
		box(Vector3(n*16,19.5,8),Vector3(9,1,16))
		box(Vector3(n*16,19.5-[0.,2.,4.,8.,16.][n],-55),Vector3(9,1,94))
	box(Vector3(-16,19.5,8),Vector3(9,1,16))
	box(Vector3(-16,19.5,-35),Vector3(10,1,11))
	box(Vector3(-32,19.5,0),Vector3(10,1,10))
	box(Vector3(80,19.5,8),Vector3(9,1,16))
	box(Vector3(79,22,-9),Vector3(.28,7,8))
	vent = Node3D.new()
	vent.add_to_group(&"v64_lift")
	vent.set_meta("height",12.)
	vent.set_meta("radius",6.)
	vent.set_meta("rise",5.25)
	vent.position = Vector3(-16,15,-17)
	platform.add_child(vent)
	p = Player.new()
	platform.add_child(p)
	p.action_performed.connect(func(event):logbook.append(event))
	p.set_comfort({"toggle_sprint":false})

func reset_landing(x: int) -> void:
	release()
	p.respawn(Vector3(x,20.06,7.55 if x!=-32 else 0.))
	await ticks(13)
	logbook.clear()

func launch(x: int, jump := KEY_SPACE) -> void:
	await reset_landing(x)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z<=.18:break
		await physics_frame
	key(jump)

func survey() -> void:
	await launch(16)
	await ticks(56)
	check(not p.glide.enabled and not p.glide.active and not is_instance_valid(p.glide.wing),"non-story leaves flight disabled")
	check(p.position.z>-10. and p.position.y<20.,"old ballistic jump untouched")
	p.configure_glide(true)
	check(is_instance_valid(p.glide.wing) and is_instance_valid(p.glide.shadow),"one rig and one guide per character")
	var spans := [11.1,19.57,27.97,44.96,78.74]
	for n in 5:
		await launch(16*n)
		await ticks(19)
		check(not p.glide.active,"no early deploy: %d"%n)
		await ticks(15)
		check(p.glide.active and p.velocity.y<0.,"opens on descent: %d"%n)
		for i in 580:
			if p.is_on_floor():break
			await physics_frame
		print("flight ",n," touchdown ",p.position," deployed ",p.glide.distance,"m")
		check(p.is_on_floor() and absf(-p.position.z-spans[n])<.32,"landing envelope: %d"%n)
		check(not p.glide.active and p.glide.touch_window>0. and p.get_speed()>9.2,"exit momentum retained")
		check(p.glide.last_landing.get("count",0)==n,"no credit for touching an edge")
		await ticks(8)
		check(p.glide.last_landing.get("count",0)==n+1 and p.glide.last_landing.to.distance_to(p.position)<1.5,"settled landing: %d"%n)
		check(logbook.count("开翼")==1,"one opener per arc")

func brake_and_chain() -> void:
	await launch(48)
	await ticks(142)
	check(p.glide.active and p.get_speed()>10.9 and p.glide.shadow.visible,"steady descent has a landing line")
	var at: Vector3 = p.glide.shadow.aim
	p.glide.clean = true
	await ticks(2)
	check(not p.glide.shadow.visible,"clean view excludes the landing mark")
	p.glide.clean = false
	p.glide.clear_landing_ring_area([at])
	await ticks(10)
	check(not p.glide.shadow.visible,"do not overlap a quest marker")
	p.glide.clear_landing_ring_area([])
	await ticks(5)
	check(p.glide.shadow.visible,"landing mark reappears on clear ground")
	key(KEY_S)
	await ticks(32)
	check(p.glide.braking and absf(p.get_speed()-3.55)<.05,"W+S flares without reversing")
	check(logbook.count("展翼减速")==1,"one brake cue")
	var estimate: Vector3 = p.glide.shadow.aim
	for i in 140:
		if p.is_on_floor():break
		await physics_frame
	check(p.is_on_floor() and p.position.distance_to(estimate)<.25,"braked projection matches landing")
	key(KEY_W,false)
	key(KEY_S,false)
	await ticks(12)
	await launch(32)
	await ticks(67)
	key(KEY_SPACE,false)
	await ticks(4)
	check(not p.glide.active and not p.glide.shadow.visible,"release folds instantly")
	key(KEY_SPACE)
	await ticks(10)
	check(p.glide.active and logbook.count("开翼")==1,"reopen in air without spamming cues")
	for i in 200:
		if p.is_on_floor():break
		await physics_frame
	var mark: int = p.glide.last_landing.count
	key(KEY_SPACE,false)
	await ticks(2)
	key(KEY_SPACE)
	await ticks(3)
	check(p.velocity.y>6. and p.get_speed()>9.2 and logbook.has("翼降接跳"),"link straight into a running jump")
	check(p.glide.last_landing.get("count",0)==mark+1,"jump confirms only one landing")
	release()
	await ticks(70)
	check(p.glide.last_landing.get("count",0)==mark+1,"ordinary landing does not replace the result")

func crossing() -> void:
	await launch(-16)
	var top := 0.
	for i in 180:
		if p.position.z<-28.:break
		await physics_frame
		top=maxf(top,p.position.y)
	print("vent z=-28 ",p.position," top ",top)
	check(p.glide.active and logbook.count("借风")==1,"one wind cue while crossing")
	key(KEY_SPACE,false)
	for i in 100:
		if p.is_on_floor():break
		await physics_frame
	check(p.is_on_floor() and absf(p.position.z+35.)<5.5,"cross a true 29.5-m level gap")
	vent.position = Vector3(-32,20.,0.)
	await reset_landing(-32)
	key(KEY_SPACE)
	await ticks(240)
	var height: float = p.position.y
	check(p.glide.active and p.glide.hovering and p.get_speed()<.03 and absf(height-31.3)<.42,"standstill lift settles at the vent roof")
	await ticks(60)
	check(absf(height-p.position.y)<.015 and absf(p.velocity.y)<.03,"no bouncing at the roof")
	key(KEY_W)
	await ticks(26)
	check(not p.glide.hovering and p.position.z<-.5,"move from hover to a chosen heading")
	await reset_landing(-32)
	vent.hide()
	key(KEY_SPACE)
	await ticks(40)
	check(not p.glide.active and p.position.y<22.,"inactive vent does not lift the player")
	vent.show()

func controls() -> void:
	var keys: Array = Keys.DEFAULTS.duplicate()
	keys[5] = KEY_J
	Keys.install(keys)
	await launch(48,KEY_J)
	await ticks(50)
	check(p.glide.active and not Input.is_key_pressed(KEY_SPACE),"remapped jump opens rig")
	key(KEY_D)
	await ticks(14)
	check(p.glide.bank>.55 and p.velocity.x>4.,"smooth bank turns the arc")
	key(KEY_D,false)
	key(KEY_W,false)
	var heading: Vector3 = p.glide._heading
	p.yaw += .94
	await ticks(12)
	check(p.glide._heading.dot(heading)>.999,"free look preserves heading")
	key(KEY_J,false)
	release()
	Keys.install(Keys.DEFAULTS)
	await launch(48)
	await ticks(64)
	key(KEY_F)
	await ticks(3)
	check(not p.glide.active and p.state=="dive","dive takes priority")
	key(KEY_F,false)
	for i in 130:
		if p.is_on_floor():break
		await physics_frame
	check(p.state=="roll" and logbook.has("俯冲翻滚") and logbook.count("开翼")==1,"one committed dive through landing")
	await launch(80)
	await ticks(57)
	check(p.glide.active and p.glide.wing._clearance[0]<.58 and p.glide.wing._clearance[1]>.96,"one arm tucks by a wall")
	check(p._wing_shoulder>.36,"3rd person follows outside wing root")
	p.set_first_person(true)
	await ticks(5)
	check(p.glide.active and not p.glide.wing.is_visible_in_tree() and not p.glide.wing._streak.visible,"no tips in first person")
	p.set_first_person(false)
	p.set_comfort({"reduced_motion":true})
	await ticks(7)
	check(p.glide.active and p._wing_shoulder<.01 and not p.glide.wing._streak.visible,"minimal motion suppresses wake and camera expansion")
	p.set_comfort({"reduced_motion":false})
	await ticks(14)
	var total: int = p.glide.last_landing.count
	await reset_landing(32)
	check(not p.glide.active and not p.glide.shadow.visible and not p.glide.wing.visible and p.glide.wing.extension==0.,"reset folds the whole rig")
	check(p.glide.last_landing.get("count",0)==total,"reset is never a forged landing")
	p.configure_glide(false)
	await ticks(4)
	check(not is_instance_valid(p.glide.wing) and not is_instance_valid(p.glide.shadow),"leaving story detaches rig")
	p.configure_glide(true)
	p.configure_glide(true)
	await ticks(2)
	check(p.visual.spine.find_children("R03FlightRig","Node3D",false,false).size()==1,"repeated enable keeps a single harness")

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	await survey()
	await brake_and_chain()
	await crossing()
	await controls()
	release()
	p.configure_glide(false)
	platform.queue_free()
	await ticks(5)
	print("V64_GLIDE ", checks-errors, "/", checks)
	quit(1 if errors else 0)
