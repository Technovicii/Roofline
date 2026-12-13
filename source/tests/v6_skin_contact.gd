extends SceneTree
## Measure the actual boot triangles and grip instead of inferring contact
## from just the ankle / wrist joints. Optional GL snapshots with a directory.
const Player = preload("res://game/player.gd")
const Keys = preload("res://game/keybindings.gd")
const Atmosphere = preload("res://game/visual_atmosphere.gd")
var p
var stage:Node3D
var cam: Camera3D
var shots := ""
var errors := 0
var count := 0
var shoe_points: Array = []

func _initialize() -> void: call_deferred("_go")

func _wait(ticks: int) -> void:
	for _i in ticks:await physics_frame

func _check(ok: bool,desc: String) -> void:
	count+=1
	if not ok:
		printerr("FAIL ",desc)
		errors+=1
	else:print("PASS ",desc)

func _block(at:Vector3,size:Vector3,paint:Color) -> void:
	var body:=StaticBody3D.new()
	body.position=at
	var shape:=CollisionShape3D.new()
	var solid:=BoxShape3D.new()
	solid.size=size
	shape.shape=solid
	body.add_child(shape)
	if shots!="":
		var brick:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=size
		brick.mesh=box
		var coating:=StandardMaterial3D.new()
		coating.albedo_color=paint
		brick.material_override=coating
		body.add_child(brick)
	stage.add_child(body)

func _shot(name:String,at:Vector3,focus:Vector3,fov:float) -> void:
	if shots=="":return
	cam.current=true
	cam.fov=fov
	cam.global_position=at
	cam.look_at(focus)
	cam.force_update_transform()
	await process_frame
	_save(name)

func _save(name:String) -> void:
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var im:=root.get_texture().get_image()
	_check(im!=null and not im.is_empty() and im.save_jpg(shots.path_join(name+".jpg"),.96)==OK, "native "+name)

func _lowest() -> float:
	var low:=INF
	for i in 2:
		var xf:Transform3D=p.visual.ankles[i].global_transform
		for v in shoe_points[i]: low=minf(low,(xf*v).y)
	return low

func _palm(i: int) -> Vector3:
	# Same local curl and same pivot as the player shader. Compare the closest
	# point on the upper ledge to the actual contact triangles on each glove.
	var wrist:Node3D=p.visual.wrists[i]
	var a:Array=wrist.get_node("Garment").mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var pn:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var side:=float(i*2-1)
	var opening:float=p.visual._curl[i]
	var low:=INF
	var depth:float=-INF
	var touching:=0
	for j in pos.size():
		var v:=pos[j]
		if roundi(pn[j].y) in [4,5]:
			var phalanx:=clampf((-v.y-.080)/.056,0.,1.)
			var bend:=-side*opening*(.65+.56*phalanx)
			var pivot:=Vector2(-.001*side,-.081)
			var point:=pivot+(Vector2(v.x,v.y)-pivot).rotated(bend)
			v.x=point.x
			v.y=point.y
		var q:Vector3=wrist.to_global(v)-p._lip
		if q.z<0.:
			depth=maxf(depth,-q.z)
			low=minf(low,q.y)
			if absf(q.y)<.012:touching+=1
	return Vector3(low,depth,float(touching))

func _go() -> void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0:
		shots=args[0]
		DirAccess.make_dir_recursive_absolute(shots)
		root.size=Vector2i(1440,810)
	Keys.install(Keys.DEFAULTS)
	stage=Node3D.new()
	root.add_child(stage)
	_block(Vector3(0,-.50,0),Vector3(100,1,210),Color("#546974"))
	_block(Vector3(17,.94,-2.5),Vector3(18,1.88,2),Color("#758d93"))
	p=Player.new()
	stage.add_child(p)
	var id := "ferry" if args.is_empty() else args[-1]
	if id == "school": p.visual.set_memory_skin(true)
	elif id in ["ferry","foundry","summit","kite"]: p.visual.set_skin(id)
	else: p.visual.set_skin("ferry")
	if shots!="":
		Atmosphere.install(stage)
		cam=Camera3D.new()
		cam.near=.02
		stage.add_child(cam)
	p.respawn(Vector3(0,.08,62.))
	await _wait(18)
	for ankle in p.visual.ankles:
		shoe_points.append(ankle.get_node("Garment").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var rest:=_lowest()
	print("Idle minimum outsole clearance (mm): ",rest*1000.)
	_check(absf(rest)<.008,"stance shoe on ground")
	Input.action_press("forward")
	Input.action_press("sprint")
	await _wait(2)
	Input.action_release("sprint")
	await _wait(34)
	var travel_min:=INF
	var contact:=0
	for i in 92:
		var low:=_lowest()
		travel_min=minf(low,travel_min)
		if absf(low)<.012:contact+=1
		await physics_frame
	print("Sprint minimum sole (mm) ",travel_min*1000.,"; support frames ",contact)
	_check(p.state=="sprint" and travel_min>-.012 and contact>=20,"sprint touches ground without buried shoe")
	Input.action_press("crouch")
	await _wait(10)
	print("Slide sole (mm): ",_lowest()*1000.)
	_check(p.state=="slide" and _lowest()>-.012,"sliding shoes")
	await _shot("13-slide",p.position+Vector3(2.1,.64,-1.26),p.position+Vector3.UP*.42,32.)
	Input.action_release("crouch")
	Input.action_release("forward")
	p.respawn(Vector3(17,.05,-.70))
	await _wait(20)
	Input.action_press("grab")
	await _wait(2)
	Input.action_release("grab")
	await _wait(17)
	_check(p.state=="hang","real ledge grab")
	for i in 2:
		var result:=_palm(i)
		print("Glove ",i,": touch height mm ",result.x*1000.,"; reach mm ",result.y*1000.,"; surface samples ",result.z)
		_check(absf(result.x)<.012 and result.y>.056 and result.z>0,"glove reaches over coping "+str(i))
	await _shot("14-contact",p._lip+Vector3(1.3,.48,.93),p._lip+Vector3(0,-.12,.19),34.)
	p.camera.current=true
	p.set_first_person(true)
	await _wait(8)
	if shots!="": _save("15-POV")
	p.set_first_person(false)
	await _wait(10)
	Input.action_press("jump")
	await _wait(1)
	Input.action_release("jump")
	await _wait(19)
	await _shot("16-mantle",p._lip+Vector3(2.4,.58,1.6),p._lip+Vector3(0,.07,.32),42.)
	await _wait(44)
	_check(p.position.y>1.84 and p.is_on_floor(),"pull-up completes with camera switched")
	print("V6 CONTACT " + p.visual.worn_skin + " ",count-errors,"/",count)
	quit(1 if errors else 0)
