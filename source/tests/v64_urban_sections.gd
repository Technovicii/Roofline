extends SceneTree
## 6m samples and real capsule headroom; these are not route connectivity.
const STEP := 6.
const BUMP := 2.75
const WAS := [17,60,51]
var ray := PhysicsRayQueryParameters3D.new()
var body := PhysicsShapeQueryParameters3D.new()
func _initialize() -> void: run.call_deferred()
func ticks(n: int) -> void:
	for i in n: await physics_frame
func run() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius=.30
	capsule.height=1.78
	body.shape=capsule
	body.collision_mask=1
	ray.collision_mask=1
	var g: Node=load("res://main.tscn").instantiate()
	g.set("_save_file","user://v64-open-qa-"+str(Time.get_ticks_usec())+".cfg")
	root.add_child(g)
	await ticks(10)
	var s: Node=g.get("story")
	s.call("open")
	await ticks(6)
	var fails:=0
	var baseline: bool="--baseline" in OS.get_cmdline_user_args()
	for i in 3:
		s.call("travel",i)
		await ticks(22)
		var stage := s.get("stage") as Node3D
		if not is_instance_valid(stage):
			fails+=1
			continue
		var world:=stage.get_world_3d().direct_space_state
		var extent: Vector2=stage.bounds
		var base:=maxf(-5.,float(stage.fall_y)+.12)
		var columns:=0
		var surfaces:=0
		var multi:=0
		var by_quad: Array[int]=[0,0,0,0]
		for x in range(ceili(-extent.x/STEP),floori(extent.x/STEP)+1):
			for z in range(ceili(-extent.y/STEP),floori(extent.y/STEP)+1):
				var at:=Vector3(x*STEP,0,z*STEP)
				var n:=0
				var previous:= -INF
				for level in range(1,25):
					ray.from=at+Vector3.UP*(110. if level==24 else base+level*BUMP)
					ray.to=at+Vector3.UP*(base-.05)
					var hit:=world.intersect_ray(ray)
					if hit.is_empty() or hit.normal.y<.73 or hit.position.y-previous<2.05: continue
					body.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.945)
					if not world.intersect_shape(body,1).is_empty(): continue
					previous=hit.position.y
					n+=1
				if n>0: columns+=1
				surfaces+=n
				if n>1:
					multi+=1
					by_quad[int(x>=0)+2*int(z>=0)]+=1
		print("URBAN_SECTION ",i," extent=",extent*2," columns=",columns," layers=",surfaces," stacked=",multi," quadrants=",by_quad)
		if columns<100 or multi<13 or (not baseline and (multi<2*WAS[i] or by_quad.min()<10)): fails+=1
	print("V64_URBAN_SECTIONS failures=",fails)
	quit(1 if fails else 0)
