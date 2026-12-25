extends "res://tests/v64_glide.gd"
## Close-clearance and quick look-back probe at both wing roots.
var shapes := {}
var vertices := {}
var intrusion := 0.
var full := 0
var clips := 0
var nearest := 99.
var worst := Vector3.ZERO
var worst_node := ""
var worst_local := Vector3.ZERO
var observer := EyeProbe.new()

class EyeProbe extends Node:
	var sim
	var tracking := false
	var check_bounds := false
	func _process(_dt: float) -> void:
		if tracking: sim.examine(check_bounds)
var wall_x := 0.
var side := 1.
var bits := 0

func examine(bank_axis: bool) -> void:
	var lens: Camera3D = p.camera
	if not p.glide.active or not p.glide.wing.is_visible_in_tree():return
	full+=1
	var sight := lens.global_transform
	var hit := 0
	for n in p.glide.wing.find_children("*","MeshInstance3D",true,false):
		if n.name=="TipVortices" or n.mesh==null or absf(n.global_basis.determinant())<.000001:continue
		var rid: RID = n.mesh.get_rid()
		if not shapes.has(rid):
			shapes[rid] = n.mesh.generate_triangle_mesh()
			vertices[rid] = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var gt: Transform3D = n.global_transform
		if bank_axis:
			var x: Vector3 = gt.basis.transposed().x*side
			var offset := (gt.origin.x-wall_x)*side
			var verts: PackedVector3Array = vertices[rid]
			for pt in verts:intrusion=maxf(intrusion,pt.dot(x)+offset)
		var view := gt.affine_inverse()*sight
		for dy in range(-2,3):
			for dx in range(-3,4):
				var endpoint := Vector3(dx*.45,dy*.39,-1.)*.31
				var collision: Dictionary = shapes[rid].intersect_segment(view.origin,view*endpoint)
				if collision.is_empty():continue
				var contact: Vector3 = lens.to_local(gt*collision.position)
				var depth := -contact.z
				if depth<nearest:
					nearest=depth
					worst=Vector3(rad_to_deg(p.yaw),rad_to_deg(p.pitch),p._arm_distance)
					worst_node=n.name
					worst_local=p.glide.wing.to_local(lens.global_position)
				if depth>.0 and depth<.25:hit+=1
	bits=maxi(bits,hit)
	if hit>0:clips+=1

func look(index: int, width: float, direction: float) -> void:
	side=direction
	var x := 160+index*16
	wall_x=x+side*width
	box(Vector3(x,19.5,8),Vector3(9,1,16))
	box(Vector3(wall_x+.2*side,16.,-42.),Vector3(.4,27.,70.))
	await launch(x)
	await ticks(51)
	key(KEY_W,false)
	nearest=99.
	clips=0
	intrusion=0.
	full=0
	bits=0
	worst_node=""
	worst_local=Vector3.ZERO
	worst=Vector3.ZERO
	await ticks(20)
	observer.tracking=true
	observer.check_bounds=true
	await ticks(8)
	observer.check_bounds=false
	for pitch in [-7.,8.,16.,23.,30.,37.]:
		p.pitch=deg_to_rad(pitch)
		for a in 26:
			p.yaw=deg_to_rad(side*float(30+5*a))
			p.aim.rotation.y=p.yaw
			await physics_frame
	observer.tracking=false
	p.pitch=-.12
	p.yaw=0.
	p.aim.rotation.y=p.yaw
	await ticks(19)
	var rank := 0 if side<0. else 1
	var span: float = p.glide.wing._span[rank]
	var reserve: float = p.glide.wing._clearance[rank]
	check(full>30 and clips==0,"near plane free at %.2f / %.0f"%[width,side])
	check(intrusion<.015 and absf(span-reserve)<.02,"wall clearance and recovery")
	print("CLOSE side %.1f width %.2f intrusion %.3f clip %d/%d depth %.3f rays %d "%[side,width,intrusion,clips,full,nearest,bits],worst," ",worst_node," eye ",worst_local)

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	observer.sim=self
	observer.process_priority=500
	root.add_child(observer)
	var index := 0
	for sign_x in [-1.,1.]:
		for width in [.69,.88,1.1,1.38,1.68,1.88,2.03,2.4,3.1]:
			await look(index,width,sign_x)
			index+=1
	release()
	p.configure_glide(false)
	platform.queue_free()
	observer.queue_free()
	await ticks(5)
	print("V64_GLIDE_SPACE ",checks-errors,"/",checks)
	quit(1 if errors else 0)
