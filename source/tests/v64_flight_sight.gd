extends "res://tests/v64_pilot.gd"
## A/B camera lab: estimate cover of a 2.5m target square using segment
## intersection with the live suit and wing triangles, not a billboard.
const BIAS := [0.,.12,.19,-1.]
var cuts := {}
var sampled := {}
var seen := {}
var ticks_seen := {}
var sweet := {}

func _initialize() -> void: run.call_deferred()

func cache_body() -> Array:
	var pose := []
	for piece in p.avatar_pivot.find_children("*","MeshInstance3D",true,false):
		var n := piece as MeshInstance3D
		if n==null or n.mesh==null or not n.is_visible_in_tree() or n.name=="TipVortices" or n.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
		var id := n.mesh.get_rid()
		if not cuts.has(id): cuts[id]=n.mesh.generate_triangle_mesh()
		if cuts[id] and absf(n.global_basis.determinant())>.000001:
			pose.append([cuts[id],n.global_transform.affine_inverse()])
	return pose

func trace(origin: Vector3, subject: Array, spot: Vector3) -> bool:
	for part in subject:
		var inv: Transform3D = part[1]
		if not part[0].intersect_segment(inv*origin,inv*spot).is_empty():return false
	return true

func measure(to: Vector3, label: String, shot: bool) -> void:
	var body := cache_body()
	var pivot: Vector3 = p.aim.global_position
	var points := []
	var old: Transform3D = p.camera.transform
	var old_boom: Transform3D = p.boom.transform
	for x in 5:
		for z in 5:points.append(to+Vector3((x-2)*.625,.13,(z-2)*.625))
	for angle in BIAS:
		var offset: float = -p.glide.view_offset(p.pitch,1.) if angle<0. else angle*p.glide.weight
		p.boom.rotation.x = p.pitch-offset
		var axis: Basis = p.boom.global_basis
		var extension: Vector3 = axis.z*p.boom.spring_length + axis.x*p._wing_shoulder
		var motion: Vector3 = extension*p._sweep_length(pivot,extension)
		var pos := pivot+motion
		var total := 0
		var aligned := false
		for i in points.size():
			var marker: Vector3 = points[i]
			var v := axis.transposed()*(marker-pos)
			if v.z>=-.1 or absf(v.y/v.z)>=tan(deg_to_rad(p.camera.fov)*.5) or absf(v.x/v.z)>1.:continue
			if not p._ray(pos,marker).is_empty():continue
			if trace(pos,body,marker):
				total += 1
				if i==12:aligned=true
		seen[angle] = seen.get(angle,0)+total
		sampled[angle] = sampled.get(angle,0)+points.size()
		ticks_seen[angle] = ticks_seen.get(angle,0)+1
		sweet[angle] = sweet.get(angle,0)+int(aligned)
		if shot and angle in [0.,-1.]:
			p.camera.position = axis.transposed()*motion
			photo("focus-"+label+"-"+str(roundi(angle*100.)))
	p.boom.transform = old_boom
	p.camera.transform = old

func pass_over(label: String, at: Vector3, to: Vector3, runup: float, stop: float) -> void:
	var dir := (to-at).slide(Vector3.UP).normalized()
	if label=="market":dir=Vector3(9.,0.,-40.).normalized()
	await ready_at(at,dir)
	key(KEY_W)
	key(KEY_SHIFT)
	for i in 130:
		if (p.position-at).dot(dir)>=runup:break
		await physics_frame
	key(KEY_SPACE)
	var captured := false
	for i in 390:
		var remaining: float = (to-p.position).dot(dir)
		if i>25 and p.is_on_floor():break
		if remaining<=stop and stop>0.:key(KEY_SPACE,false)
		if p.glide.active and i%6==0 and remaining>1.8 and remaining<=30.:
			var snap := not captured and remaining<21.5
			measure(to,label,snap)
			captured = captured or snap
		await physics_frame
	release()
	check(p.position.distance_to(to)<3.,label+" control pass")
	for a in BIAS:
		if not sampled.has(a):continue
		print("SIGHT ",label," ",("flight" if a<0. else str(a))," cell %.1f%%" % (100.*seen[a]/sampled[a])," center %.1f%%"%(100.*sweet[a]/ticks_seen[a])," n=",ticks_seen[a])
	sampled.clear()
	seen.clear()
	ticks_seen.clear()
	sweet.clear()
	cuts.clear()

func run() -> void:
	await launch_game()
	var all := not ("market" in args or "harbor" in args or "station" in args)
	if (all or "market" in args) and await visit(0):await pass_over("market",Vector3(71,20,-104.55),Vector3(80,13.6,-146),4.35,0.)
	if (all or "harbor" in args) and await visit(1):await pass_over("harbor",Vector3(-162,11.4,4),Vector3(-196.5,11.4,4),7.1,5.35)
	if (all or "station" in args) and await visit(2):await pass_over("station",Vector3(-6,23.6,-149),Vector3(2,23.6,-184),4.35,6.9)
	await report("SIGHT")
