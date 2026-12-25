extends "res://tests/v64_pilot.gd"
## A/B fixture: shipped camera, genuine inputs, same launch/route/light preset.
## RenderingServer measurements are software renderer measurements, not a hardware promise.
const STARTS := [
	[Vector3(71.,20.,-106.7),Vector3(80.,13.6,-146.),19,.046],
	[Vector3(117.,19.,-116.),Vector3(117.,14.2,-151.),18,.056],
	[Vector3(-6.,23.6,-149.),Vector3(2.,23.6,-184.),24,.008],
]
const STREET := [
	[Vector3(26.7,0.,-9.),Vector3.FORWARD,.019],
	[Vector3(0.,0.,17.),Vector3(-.075,0.,-1.),.018],
	[Vector3(-69.83,0.,101.5),Vector3.LEFT,-.017],
]
var out := ""
var tag := ""
var rows := {}
var shots_only := false
var frame_budget := 48
var snapshots := {}
func _initialize() -> void: run.call_deferred()
func snap(label: String) -> void:
	if not opengl: return
	print("V7_CAPTURE_BEGIN ",label)
	RenderingServer.force_draw(false,1./60.)
	RenderingServer.force_draw(false,1./60.)
	var im := root.get_texture().get_image()
	if im.is_empty() or im.save_jpg(out.path_join("%s-%s.jpg"%[tag,label]),.95)!=OK:
		check(false,"capture "+label)
func q(x: float) -> float:
	return snappedf(x,.00001)
func vec(v: Vector3) -> Array:
	return [q(v.x),q(v.y),q(v.z)]
func transform_value(t: Transform3D) -> Array:
	return [vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),vec(t.origin)]
func contacts(n: Node3D) -> Array:
	var coll := []
	for candidate in n.find_children("*","CollisionShape3D",true,false):
		var hit := candidate as CollisionShape3D
		if not is_instance_valid(hit.shape): continue
		var owner := hit.get_parent() as CollisionObject3D
		if not owner: continue
		var dims = null
		if hit.shape is BoxShape3D: dims=vec(hit.shape.size)
		elif hit.shape is CapsuleShape3D: dims=[q(hit.shape.radius),q(hit.shape.height)]
		elif hit.shape is SphereShape3D: dims=q(hit.shape.radius)
		elif hit.shape is CylinderShape3D: dims=[q(hit.shape.radius),q(hit.shape.height)]
		else: dims=hit.shape.get_class()
		coll.append([owner.get_class(),owner.collision_layer,owner.collision_mask,hit.disabled,transform_value(hit.global_transform),dims,hit.get_meta(&"v64_footstep",-1)])
	coll.sort_custom(func(a,b):return JSON.stringify(a)<JSON.stringify(b))
	return coll
func checkpoint(id: int) -> void:
	var d: Node3D = story.stage
	var anchor_values := {}
	for k in d.anchors:
		anchor_values[k]=vec(d.anchors[k])
	var lifts := []
	for node in get_nodes_in_group(&"v64_lift"):
		if d.is_ancestor_of(node):
			lifts.append([vec(node.global_position),node.get_meta("radius",0),node.get_meta("height",0),node.get_meta("rise",0)])
	snapshots[str(id)]={"contacts":contacts(d),"anchors":anchor_values,"lifts":lifts,"atlas":str(d.atlas),"bounds":str(d.bounds),"fall":d.fall_y}
func pctl(integers: Array, v: float) -> float:
	return integers[clampi(ceili(integers.size()*v)-1,0,integers.size()-1)]
func measure(label: String, n: int, flight_tick: int=-1) -> void:
	if not opengl or shots_only: return
	n=mini(n,frame_budget)
	var futures: Array[float] = []
	var draws: Array = []
	var primitives: Array = []
	var objects: Array = []
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var now := Time.get_ticks_usec()
	for i in n:
		if i==flight_tick: key(KEY_SPACE)
		await RenderingServer.frame_post_draw
		var after := Time.get_ticks_usec()
		futures.push_back((after-now)/1000.0)
		now=after
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	var total := float(futures.reduce(func(a,b):return a+b,0.0))
	futures.sort()
	draws.sort()
	primitives.sort()
	objects.sort()
	var summary := {"samples":n,"wall_avg_fps":1000.*n/maxf(total,.001),"median_ms":pctl(futures,.5),"p95_ms":pctl(futures,.95),"p99_ms":pctl(futures,.99),"one_percent_low_fps":1000./maxf(pctl(futures,.99),.001),"draws_median":pctl(draws,.5),"primitives_median":pctl(primitives,.5),"objects_median":pctl(objects,.5),"texture_bytes":Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)}
	rows[label]=summary
	print("V7_AB ",label," ",JSON.stringify(summary))
func run() -> void:
	out=OS.get_environment("ROOFLINE_V7_OUT")
	tag=OS.get_environment("ROOFLINE_V7_LABEL")
	shots_only=OS.get_environment("ROOFLINE_V7_SHOTS_ONLY")=="1"
	var requested:=int(OS.get_environment("ROOFLINE_V7_FRAMES"))
	if requested>0: frame_budget=requested
	if out.is_empty() or tag.is_empty():
		quit(2)
		return
	if not DirAccess.dir_exists_absolute(out): DirAccess.make_dir_recursive_absolute(out)
	await launch_game()
	var first_quality := 3 if "--low" in args else 2
	game.settings.options.quality=first_quality
	game.settings.options.reduced_motion=false
	game.settings._apply("quality")
	game.settings._apply("reduced_motion")
	for id in STARTS.size():
		var label := str(id)
		var begin := Time.get_ticks_msec()
		if not await visit(id): continue
		print("V7_STAGE_READY ",id)
		rows["load-"+label]={"wall_ms":Time.get_ticks_msec()-begin}
		checkpoint(id)
		if not opengl: continue
		var start: Array=STARTS[id]
		var street: Array=STREET[id]
		await ready_at(start[0],start[1]-start[0])
		p.pitch=start[3]
		await ticks(12)
		snap(label+"-panorama")
		await measure(label+"-panorama",96)
		await ready_at(street[0],street[1])
		p.pitch=street[2]
		await ticks(14)
		snap(label+"-street")
		await measure(label+"-street",96)
		await ready_at(start[0],start[1]-start[0])
		p.pitch=start[3]
		await ticks(14)
		key(KEY_SHIFT)
		key(KEY_W)
		await ticks(start[2])
		key(KEY_SPACE)
		await ticks(58)
		check(p.glide.active,"real glider "+label)
		snap(label+"-glide")
		release()
		await ready_at(start[0],start[1]-start[0])
		p.pitch=start[3]
		await tap(KEY_V)
		key(KEY_SHIFT)
		key(KEY_W)
		await ticks(10)
		snap(label+"-first-person")
		await measure(label+"-first-person",90,7)
		release()
		await tap(KEY_V)
	game._show_menu()
	await ticks(12)
	await tap(KEY_F9)
	check(game.escape.active and game.phase=="escape_select","F9 opens")
	await tap(KEY_ENTER)
	await ticks(28)
	check(p._escape_run and game.escape.distance>0.,"actual moving F9")
	if opengl:
		snap("escape")
		await measure("escape",96)
	var f := FileAccess.open(out.path_join(tag+".json"),FileAccess.WRITE)
	if not f:
		quit(3)
		return
	f.store_string(JSON.stringify({"stage_contracts":snapshots,"measurements":rows},"\t"))
	f.close()
	await report("V7_AB")
