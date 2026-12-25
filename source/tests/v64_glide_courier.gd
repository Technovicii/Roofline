extends "res://tests/v64_glide.gd"
## Exercise the real bag attachment while opening and retracting the flight rig.
## TriangleMesh intersects both edge sets, not just each object's coarse AABB.
const Case = preload("res://game/openstory/courier_case.gd")
var cargo := []
var leaves := []
var rays := 0
var probe := Probe.new()
var samples := 0
var hits := {}
var tucked := 0

class Probe extends Node:
	var sim
	var request := ""
	func _process(_dt: float) -> void:
		if request.is_empty():return
		sim.examine(request)
		request=""

func edges(a: Dictionary,b: Dictionary,t: Transform3D) -> bool:
	var box: AABB=b.bounds
	if not (t * a.bounds).intersects(box):return false
	var pts: PackedVector3Array=t*a.faces
	var shape: TriangleMesh=b.tris
	var x:=box.position
	var y:=box.end
	for i in range(0,pts.size(),3):
		var u:=pts[i]
		var v:=pts[i+1]
		var w:=pts[i+2]
		var lo:=u.min(v.min(w))
		if lo.x>y.x or lo.y>y.y or lo.z>y.z:continue
		var hi:=u.max(v.max(w))
		if hi.x<x.x or hi.y<x.y or hi.z<x.z:continue
		rays+=3
		if not shape.intersect_segment(u,v).is_empty() or not shape.intersect_segment(v,w).is_empty() or not shape.intersect_segment(w,u).is_empty():return true
	return false

func examine(phase: String) -> void:
	if not p.glide.wing.visible:return
	samples+=1
	for sleeve in cargo:
		if sleeve.item.get_node("Webbing").tucked:tucked+=1
	for leaf in leaves:
		var inv: Transform3D=leaf.piece.global_transform.affine_inverse()
		for sleeve in cargo:
			var t: Transform3D=inv*sleeve.piece.global_transform
			if edges(sleeve,leaf,t) or edges(leaf,sleeve,t.affine_inverse()):
				hits[phase+" "+sleeve.item.name+" / "+leaf.piece.name]=true

func geometry(piece: MeshInstance3D,item: Node3D) -> Dictionary:
	return {"piece":piece,"item":item,"faces":piece.mesh.get_faces(),"tris":piece.mesh.generate_triangle_mesh(),"bounds":piece.mesh.get_aabb()}

func frame(label: String) -> void:
	probe.request=label
	while not probe.request.is_empty():await physics_frame

func close_wall(x: int,side: float) -> void:
	box(Vector3(x,19.5,8.),Vector3(9,1,16))
	box(Vector3(x+side*.59,16.,-42.),Vector3(.4,27.,70.))
	await launch(x)
	await ticks(28)
	for step in [1,5,9]:
		await frame("opening %d"%step)
		await ticks(3)
	await ticks(30)
	key(KEY_W,false)
	await ticks(28)
	await frame("at wall")
	for angle in [37.,86.,118.]:
		p.yaw=deg_to_rad(angle*side)
		p.aim.rotation.y=p.yaw
		await ticks(4)
		await frame("lookaround %.0f"%angle)
	key(KEY_SPACE,false)
	for delta in [1,3,2]:
		await ticks(delta)
		await frame("fold")
	p.yaw=0.
	p.aim.rotation.y=p.yaw

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	for i in 3:
		for j in 3:
			var item=Case.attach(p.visual,i,j)
			if item==null:continue
			for n in item.find_children("*","MeshInstance3D",true,false):
				cargo.append(geometry(n,item))
	for n in p.glide.wing.find_children("*","MeshInstance3D",true,false):
		if n.name=="TipVortices" or n.mesh==null:continue
		leaves.append(geometry(n,p.glide.wing))
	probe.process_priority=500
	probe.sim=self
	root.add_child(probe)
	check(cargo.size()==7 and leaves.size()==7,"seven real packages and seven rig pieces")
	await close_wall(144,-1.)
	await close_wall(160,1.)
	await launch(-16)
	await ticks(98)
	await frame("lift")
	key(KEY_S)
	await ticks(24)
	await frame("flare")
	release()
	check(samples>=12 and rays>100,"posed mesh samples and actual intersections queried")
	check(hits.is_empty(),"no wing or buckle crosses a parcel")
	if not hits.is_empty():print(hits)
	p.configure_glide(false)
	platform.queue_free()
	probe.queue_free()
	await ticks(6)
	print("courier poses=%d edges=%d tucked=%d"%[samples,rays,tucked])
	print("V64_GLIDE_COURIER %d/%d"%[checks-errors,checks])
	quit(0 if errors==0 else 1)
