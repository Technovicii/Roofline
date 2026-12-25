extends "res://tests/v64_glide_reopen_route.gd"
## First-person vignettes in the actual press room and over the dining car.
## Each run starts on a known roof. No actuator writes to the eye or motor.
## Sample after presentation: conservative 21:9 near rectangle plus the four
## rig meshes against a nine-ray central crop. Not an image or GPU benchmark.
class Observer extends Node:
	var sim
	func _process(dt: float) -> void:sim.audit(dt)

var head := Observer.new()
var seen := false
var car := false
var query := PhysicsShapeQueryParameters3D.new()
var panel := BoxShape3D.new()
var meshes := {}
var garments := []
var probes := 0
var cuts := 0
var blocked := 0
var hands := 0
var shown := 0
var tilt := 0.
var drift := 0.
var down := 0.
var up := 0.
var flare := 0.
var airflow := 0.
var previous := Vector3.INF
var contact := Vector3.INF
var still := false

func audit(dt:float) -> void:
	if not seen or story.flow!="play":return
	var at: Vector3=p.position
	if car and (at.z> -123.30 or at.z< -174.17):return
	var eye: Camera3D = p.camera
	var gt := eye.global_transform
	var now := gt.origin
	var basis := gt.basis
	var in_gate := (at.z< -138.5 and at.z> -144.6) if car else (at.x>134. and at.x<142.)
	if in_gate and previous.is_finite():
		var speed := (now.y-previous.y)/dt
		down=maxf(down,-speed)
		up=maxf(up,speed)
	previous=now
	tilt=maxf(tilt,absf(asin(clampf(-basis.z.y,-1.,1.))-p.pitch))
	drift=maxf(drift,absf(eye.fov-p._first_fov))
	var height := 2.*tan(deg_to_rad(eye.fov)*.5)*eye.near
	panel.size=Vector3(height*21./9.,height,.003)
	query.transform=gt.translated(-basis.z*eye.near)
	if not eye.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		if cuts==0:contact=now
		cuts+=1
	if not p._ray(now,now-basis.z*.15).is_empty():blocked+=1
	if p.avatar_pivot.is_visible_in_tree() or p.glide.wing.is_visible_in_tree() or p.glide.wing._streak.is_visible_in_tree():shown+=1
	for leaf in garments:
		if not leaf.is_visible_in_tree() or leaf.mesh==null:continue
		var id:RID=leaf.mesh.get_rid()
		if not meshes.has(id):meshes[id]=leaf.mesh.generate_triangle_mesh()
		var inv:Transform3D=leaf.global_transform.affine_inverse()*gt
		for x in [-.08,0.,.08]:
			for y in [-.08,0.,.08]:
				var dir := Vector3(x,y,-1.)
				if not meshes[id].intersect_segment(inv*(dir*eye.near),inv*(dir*.7)).is_empty():hands+=1
	if p.glide.active and p.visual._flight>.88:
		if p.glide.braking:flare=maxf(flare,p.visual._pilot.z)
		if p.glide.lifting:airflow=maxf(airflow,p.visual._pilot.y)
	probes+=1

func begin(fov: int) -> void:
	p.set_comfort({"toggle_sprint":false,"reduced_motion":still,"fov":fov})
	if not p.first_person:await tap(KEY_V)
	query.shape=panel
	query.collision_mask=1
	query.exclude=[p.get_rid()]
	query.collide_with_areas=false
	garments=p.camera.find_children("ViewGarment","MeshInstance3D",true,false)
	check(p.first_person and p.camera.current and garments.size()==4,"first-person rig")
	probes=0
	cuts=0
	hands=0
	blocked=0
	shown=0
	drift=0.
	tilt=0.
	up=0.
	down=0.
	flare=0.
	airflow=0.
	contact=Vector3.INF
	previous=Vector3.INF
	seen=true

func end(id:String) -> void:
	seen=false
	print("EYE ",id," frames ",probes," cuts ",cuts," first ",contact," blocked ",blocked," tilt ",tilt," speed ",down,"/",up," gloves ",hands," wing ",shown," fov change ",drift," trim ",flare,"/",airflow)
	check(probes>45 and cuts==0 and blocked==0,id+" near crop clear")
	check(shown==0 and hands==0 and tilt<.001,id+" no forced pitch or body in centre")
	if still:check(drift<.001,id+" reduced motion fixed FOV")

func press(takeoff:float, gap:int, fov:int, arm:float, denied:=false) -> void:
	var id := "press %.2f / %d / %d / %.2f"%[takeoff,gap,fov,arm]
	await ready_at(Vector3(125.65,4.85,78.),Vector3.RIGHT)
	await begin(fov)
	key(KEY_W)
	key(KEY_SHIFT)
	var launched:=false
	var braking:=-1
	var armed:=-1
	var hit:=-1
	var sliding:=-1
	var released:=false
	var lip:=Vector3.ZERO
	var under:=0
	var approach:=0.
	for i in 230:
		if not launched and p.position.x>takeoff:
			launched=true
			key(KEY_SPACE)
		if p.glide.active and braking<0:
			braking=i
			key(KEY_S)
		if braking>=0 and i==braking+gap:key(KEY_S,false)
		if p.glide.active and armed<0 and p.position.y<4.11+arm:
			armed=i
			key(KEY_C)
		if braking>0 and p.is_on_floor() and hit<0:
			hit=i
			lip=p.position
			approach=p.get_speed()
			key(KEY_SPACE,false)
		if sliding<0 and p.state=="slide":sliding=i
		if p.position.x>140.63 and not released:
			key(KEY_C,false)
			released=true
		if p.position.x>141.83 or p.position.y<3.9:break
		if p.position.x>138.12 and p._low:under+=1
		await physics_frame
	release()
	await ticks(15)
	print("PRESS ",id," lip ",lip," lead ",hit-armed," delay ",sliding-hit if sliding>=0 else -1," under ",under," finish ",p.position," ",record)
	if denied:
		# A slightly later launch bumps the press. Landing below the speed
		# threshold must produce a crouch, not an assisted pass.
		check(approach<5. and hit>armed and armed>=0 and sliding<0 and not record.has("滑铲"),id+" no slide after clipped approach")
	else:
		check(armed>=0 and hit>armed and sliding-hit==1 and under>7 and p.position.x>141.8 and p.is_on_floor(),id+" slide on first grounded step")
		check(record.count("滑铲")==1 and record.count("开翼")==1 and record.count("展翼减速")==1,id+" same field inputs")
	end(id)

func run() -> void:
	await launch_game()
	head.sim=self
	head.process_priority=490
	root.add_child(head)
	still="still" in args
	if await visit(0):
		await press(127.20,13,77,.29)
		check(down<9.5 and up<7.5, "smooth approach in the press room")
		await press(127.35,13,95,.29,true)
		await press(127.20,13,95,.09)
		check(down<11.5 and up<7.5, "late press remains responsive")
		await press(127.20,17,65,.24)
		await press(127.20,17,95,.09)
	if await visit(2):
		car=true
		await begin(77)
		var order=story.stage.get_node_or_null("NightMeal")
		twitch()
		await through(order)
		end("train")
		check(caught and flare>.85 and airflow>.60,"first-person hand response")
		check(down<9. and up<7.5,"smooth low transition")
	head.queue_free()
	await report("GLIDE_EYE")
