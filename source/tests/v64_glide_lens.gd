extends "res://tests/v64_glide.gd"
## Paired motor-identical camera trials. Render cadence is swept externally;
## physics stays 60 Hz. Scope observes AFTER the live lens is presented.
class Reference extends "res://game/v64_glide.gd":
	func view_offset(_pitch: float, _phase: float) -> float: return 0.
	func shoulder_lift() -> float:return .34

class Scope extends Node:
	var actor
	var on := false
	var previous := Vector3.INF
	var peak := Vector3.ZERO
	var speed := Vector3.ZERO
	var total := Vector3.ZERO
	var post := Vector3.ZERO
	var closest := 99.
	var blocked := 0
	var ticks := 0
	var air := false
	var contact := false
	var horizon_delta := 0.
	var max_kick := 0.
	var prior_height := NAN
	var opening := -1.
	var eye_delay := -1.
	var arm_delay := -1.
	var tilt_delay := -1.
	var phase_min := 99.
	var phase_index := -1
	var previous_pivot := Vector3.INF
	var raw := 99.
	var presented := 99.
	var min_phase := -1.
	var shift_at := Vector3.ZERO
	var goal := Vector3.ZERO
	var step := -1
	var eye_low := 99.
	var hints := 0
	var hit_count := 0
	var cuts := {}

	func see_at(lens: Camera3D, marker: Vector3) -> bool:
		var v := lens.global_transform.affine_inverse()*marker
		if v.z>=-.10 or absf(v.y/v.z)>=tan(deg_to_rad(lens.fov)*.5) or absf(v.x/v.z)>1.:return false
		if not actor._ray(lens.global_position,marker).is_empty():return false
		for n in actor.avatar_pivot.find_children("*","MeshInstance3D",true,false):
			if n.mesh==null or not n.is_visible_in_tree() or n.name=="TipVortices" or n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:continue
			var id: RID = n.mesh.get_rid()
			if not cuts.has(id):cuts[id] = n.mesh.generate_triangle_mesh()
			if cuts[id] and absf(n.global_basis.determinant())>.000001:
				var inv: Transform3D = n.global_transform.affine_inverse()
				if not cuts[id].intersect_segment(inv*lens.global_position,inv*marker).is_empty():return false
		return true

	func _physics_process(_dt: float) -> void:
		if not on or goal==Vector3.ZERO:return
		var pivot: Vector3 = actor.aim.global_position
		if previous_pivot.is_finite() and actor.position.z< -19. and actor.position.z> -32. and actor.glide.active:
			for i in 13:
				var t := i/12.
				var pitch: float = actor.pitch + actor.glide.view_offset(actor.pitch,t)
				var axis: Basis = actor.aim.global_basis*Basis(Vector3.RIGHT,pitch)
				var arm: float = actor.boom.spring_length
				var v: Vector3 = axis.z*arm + axis.x*actor._wing_shoulder
				var from: Vector3 = pivot+(previous_pivot-pivot)*actor._sweep_length(pivot,previous_pivot-pivot)*(1.-t)
				var test: float = actor._sweep_length(from,v)*arm
				if test<phase_min:
					phase_min=test
					phase_index=i
		previous_pivot=pivot

	func shelf(lens: Camera3D, dt: float) -> void:
		if goal==Vector3.ZERO or not actor.glide.active:return
		var length: float = actor.boom.spring_length
		var axis: Basis = actor.boom.global_basis
		var motion: Vector3 = axis.z*length + axis.x*actor._wing_shoulder
		var pivot: Vector3 = actor.aim.global_position
		var actual: Vector3 = lens.global_position - motion*(actor._arm_distance/length)
		var now: float = actor._sweep_length(actual,motion)*length
		if actor.position.z< -19.:raw = minf(raw, actor._sweep_length(pivot,motion)*length)
		if now<presented and actor.position.z< -19.:
			presented = now
			min_phase = Engine.get_physics_interpolation_fraction()
			shift_at = actual-pivot
		if actor.position.z< -17.:eye_low=minf(eye_low,actor._eye_height)
		if lens.global_position.z> -25.60:return
		opening = 0. if opening<0. else opening+dt
		if eye_delay<0. and actor._eye_height>=1.889:eye_delay=opening
		if arm_delay<0. and actor._arm_distance>=4.32:arm_delay=opening
		if tilt_delay<0. and absf(actor.boom.rotation.x-actor.pitch)>.159:tilt_delay=opening
		var frame := Engine.get_physics_frames()
		if frame-step<3 or actor.position.z-goal.z<1.85:return
		step=frame
		hints+=1
		if see_at(lens,goal):hit_count+=1

	func outlet(label: String, at: Vector3) -> void:
		goal = at
		opening = -1.
		eye_delay = -1.
		arm_delay = -1.
		tilt_delay = -1.
		hints = 0
		hit_count = 0
		step = -1
		raw = 99.
		phase_min = 99.
		phase_index = -1
		previous_pivot = Vector3.INF
		presented = 99.
		min_phase = -1.
		eye_low = 99.
		shift_at = Vector3.ZERO
		if label=="long_eave":goal=Vector3(at.x,4.75,-76.1)

	func trace_report(label: String) -> void:
		if goal==Vector3.ZERO:return
		print("EAVE ",label," pivot/actual %.3f %.3f phase %.2f eyeShift "%[raw,presented,min_phase],shift_at," out %.3f arm %.3f eye %.3f tilt %.3f low %.3f "%[opening,arm_delay,eye_delay,tilt_delay,eye_low],"visible ",hit_count,"/",hints," minimum %.3f at "%phase_min,phase_index,"/12")
		cuts.clear()

	func restart() -> void:
		on=true
		previous=Vector3.INF
		peak=Vector3.ZERO
		speed=Vector3.ZERO
		total=Vector3.ZERO
		post=Vector3.ZERO
		closest=99.
		blocked=0
		ticks=0
		air=false
		contact=false
		horizon_delta=0.
		max_kick=0.
		prior_height=NAN

	func _process(dt: float) -> void:
		if not on:return
		var lens: Camera3D = actor.camera
		shelf(lens,dt)
		var basis := lens.global_basis
		var shift := asin(clampf(-basis.z.y,-1.,1.))-float(actor.pitch)
		var bank := atan2(basis.x.y,basis.y.y)
		var arm := float(actor._arm_distance)
		var sample := Vector3(rad_to_deg(shift),rad_to_deg(bank),arm)
		var height := .5*tan(shift)/tan(deg_to_rad(lens.fov)*.5)
		if not is_nan(prior_height):horizon_delta=maxf(horizon_delta,absf(height-prior_height))
		prior_height = height
		if actor.glide.active:air=true
		if air and (actor.is_on_floor() or actor.is_on_wall() or actor.state=="hang"):contact=true
		if previous.is_finite():
			var delta := (sample-previous).abs()
			speed = speed.max(delta/maxf(dt,.00001))
			total += delta
			if contact:
				post += delta
				max_kick=maxf(max_kick,delta.z)
		if not actor.first_person and arm>.1 and not actor._ray(actor.aim.global_position,lens.global_position).is_empty():blocked+=1
		peak = peak.max(sample.abs())
		closest=minf(closest,arm)
		previous=sample
		ticks+=1

	func results() -> Dictionary:
		on = false
		return {"pitch":peak.x,"bank":peak.y,"travel":total.x,"horizon":100.*horizon_delta,"spin":speed.x,"response":speed.z,"closest":closest,"kick":max_kick,"post":post.z,"blocked":blocked,"frames":ticks}

var scope := Scope.new()
const JOBS := ["straight","offset","cross_left","cross_right","grab_early","grab_late","wall","lintel","shelf","right_eave","left_eave","long_eave","archive","roster","manual_up","manual_down","quiet","first"]

func fixtures() -> void:
	for x in [128,144,160,176,192,208,224,240,256]:
		box(Vector3(x,19.5,8),Vector3(12,1,16))
	box(Vector3(128,13.1,-42.),Vector3(13,1,12))
	box(Vector3(144,19.5,-27.),Vector3(5.9,1,8))
	box(Vector3(160,13.1,-38.25),Vector3(9.5,1,11))
	box(Vector3(176,19.,-25.),Vector3(30,16,1.2))
	box(Vector3(176,11.5,-23.),Vector3(16,1,14))
	box(Vector3(192,24.3,-14.),Vector3(24,1.,13.5))
	box(Vector3(208,22.,-25.),Vector3(30,6,1.2))
	for x in [224,240]:box(Vector3(x,13.1,-42.),Vector3(13,1,12))
	box(Vector3(227.35,22.,-25.),Vector3(6,6,1.2))
	box(Vector3(236.65,22.,-25.),Vector3(6,6,1.2))
	box(Vector3(256,22.,-25.),Vector3(30,6,1.2))
	box(Vector3(256,4.1,-76.),Vector3(13,1,14))
	box(Vector3(208,13.1,-42.),Vector3(13,1,12))
	box(Vector3(192,13.1,-42.),Vector3(13,1,12))
	vent.position = Vector3(144,8.35,-11.45)
	vent.set_meta("radius",6.3)
	vent.set_meta("height",17.)
	scope.actor = p
	scope.process_priority = 500
	scope.process_physics_priority = 500
	root.add_child(scope)

func attempt(which: String) -> Dictionary:
	var crosswind := which.begins_with("cross")
	var grab := which.begins_with("grab")
	var x := 128
	if crosswind:x=144
	if grab:x=160
	if which=="wall":x=176
	if which=="lintel":x=192
	if which in ["shelf","archive","roster"]:x=208
	if which=="right_eave":x=224
	if which=="left_eave":x=240
	if which=="long_eave":x=256
	var loadout: Node3D
	if which in ["archive","roster"]:
		var prop := "RosterCarry" if which=="roster" else "ArchiveCarry"
		loadout = load("res://assets/v62/civic/"+prop+".glb").instantiate()
		p.visual.bag.add_child(loadout)
		loadout.position = Vector3(.025,-.108,.149)
		loadout.rotation.y = PI
	p.set_comfort({"reduced_motion":which=="quiet"})
	p.set_first_person(which=="first")
	var angle := 0.
	if which=="cross_left":angle=4.
	if which=="cross_right":angle=-4.
	var dir := Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(angle))
	release()
	p.respawn(Vector3(x,20.06,7.55),dir)
	if which=="manual_up":p.pitch=.79
	if which=="manual_down":p.pitch=-1.
	await ticks(20)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 90:
		if p.position.z<=.18:break
		await physics_frame
	logbook.clear()
	scope.outlet(which,Vector3(x,13.75,-38.1) if x>=208 else Vector3.ZERO)
	scope.restart()
	key(KEY_SPACE)
	var hit := false
	for i in 550:
		if which=="offset":
			if i==45:key(KEY_D)
			if i==54:key(KEY_D,false)
		if crosswind and p.position.z< -21.65:key(KEY_SPACE,false)
		if grab and p.glide.distance>=(21.4 if which=="grab_early" else 23.75):
			key(KEY_W,false)
			key(KEY_S)
		if grab and p.position.z< -29.3:key(KEY_E)
		if i>30 and (p.state=="hang" or p.is_on_floor() or (which=="wall" and p.is_on_wall())):
			hit = p.state=="hang" if grab else (p.is_on_wall() if which=="wall" else p.is_on_floor())
			break
		await physics_frame
	var touchdown: Vector3 = p.position
	release()
	await ticks(42)
	var result := scope.results()
	scope.trace_report(which)
	if is_instance_valid(loadout):loadout.queue_free()
	result["touch"] = touchdown
	result["hit"] = hit
	print("TRACE ",which," ",result)
	return result

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	fixtures()
	var baseline := {}
	for mode in [0,1]:
		p.configure_glide(false)
		p.glide = Reference.new() if mode==0 else preload("res://game/v64_glide.gd").new()
		p.configure_glide(true)
		for job in JOBS:
			if not OS.get_cmdline_user_args().is_empty() and not job in OS.get_cmdline_user_args():continue
			var result := await attempt(job)
			if mode==0:
				baseline[job]=result
				continue
			var old: Dictionary = baseline[job]
			check(old.hit and result.hit and old.touch.distance_to(result.touch)<.003,job+" identical entry and contact")
			check(result.blocked<=old.blocked and result.blocked==0,job+" no wall crossed by lens")
			check(absf(result.bank-old.bank)<.25 and result.pitch<10.6,job+" roll and horizon bounded")
			check(result.kick<=old.kick+.06 and result.post<=old.post+.15,job+" no contact recoil")
			check(result.closest>=old.closest-.10 and result.response<=old.response+1.20,job+" arm has no extra collapse")
			if job in ["shelf","archive","roster","long_eave","left_eave","right_eave"]:
				check(scope.phase_min>4.25,job+" no compression in 13 swept phases")
				check(scope.eye_delay>=0. and scope.eye_delay<.58 and scope.arm_delay>=0. and scope.arm_delay<.18,job+" timely eye and lens recovery")
				if job=="long_eave":
					check(scope.tilt_delay>.2 and scope.tilt_delay<1.22 and scope.hit_count>.68*scope.hints,job+" smooth cruise recovery with landing in sight")
				elif job!="left_eave":
					check(scope.hit_count>.62*scope.hints and result.travel<23.,job+" no unnecessary nod just before landing")
			if job in ["manual_up","manual_down","quiet","first"]:
				check(result.pitch<.005,job+" no override")
			else:
				check(result.travel<(42. if job=="long_eave" else 27.) and result.spin<40.,job+" bounded angular travel")
	release()
	p.configure_glide(false)
	platform.queue_free()
	scope.queue_free()
	await ticks(4)
	print("V64_LENS ",checks-errors,"/",checks)
	quit(1 if errors else 0)
