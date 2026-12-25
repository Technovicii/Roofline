extends "res://tests/v64_glide.gd"
## Move the real runner through paired slots, isolated rods, small awnings
## and a roof. Test vertices in their animated transforms, not the glider's
## nominal span. Most breakages occur between old centreline samples.
var observer:=Fabric.new()
class Fabric extends Node:
	var p
	var tracking:=false
	var pieces:=[]
	var walls:Array[AABB]=[]
	var tested:=0
	var deepest:=0.
	var jump:=0.
	var shortest:=Vector2.ONE
	var previous:=Vector2.ONE
	func begin() -> void:
		tracking=true
		tested=0
		deepest=0.
		jump=0.
		shortest=Vector2.ONE
		previous=Vector2.ONE
		if not pieces.is_empty():return
		for n in p.glide.wing.find_children("*","MeshInstance3D",true,false):
			if n.name=="TipVortices" or n.mesh==null:continue
			pieces.append([n,n.mesh.get_aabb(),n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]])
	func _process(_dt:float) -> void:
		if not tracking or not p.glide.active or not p.glide.wing.is_visible_in_tree():return
		var rig:Node3D=p.glide.wing
		if rig.get("extension")<.98:return
		var extent:Vector2=rig.get("_span")
		if tested>0:jump=maxf(jump,maxf(previous.x-extent.x,previous.y-extent.y))
		previous=extent
		shortest=shortest.min(extent)
		tested+=1
		var near:=AABB(p.position-Vector3(2.6,.45,2.6),Vector3(5.2,3.6,5.2))
		for wall in walls:
			if not wall.intersects(near):continue
			var half:=wall.size*.5
			var midpoint:=wall.get_center()
			for part in pieces:
				var pose:Transform3D=part[0].global_transform
				var bounds:AABB=pose*part[1]
				if not wall.intersects(bounds):continue
				var cloud:PackedVector3Array=pose*part[2]
				for vertex in cloud:
					var inset:=half-(vertex-midpoint).abs()
					deepest=maxf(deepest,minf(inset.x,minf(inset.y,inset.z)))

func barrier(at:Vector3,size:Vector3) -> void:
	box(at,size)
	observer.walls.append(AABB(at-size*.5,size))

func pass_slot(x:int,side:float,width:float) -> void:
	observer.walls.clear()
	box(Vector3(x,19.5,8),Vector3(9.,1.,16.))
	barrier(Vector3(x+side*(width+.065),18.85,-11.1),Vector3(.13,9.,.14))
	barrier(Vector3(x+side*(width+1.9),19.40,-18.89),Vector3(3.8,.12,8.2))
	barrier(Vector3(x-side*(width+1.7),17.36,-25.32),Vector3(3.4,1.4,6.2))
	for sign_x in [-1.,1.]:
		barrier(Vector3(x+sign_x*(width+.6),16.,-37.33),Vector3(1.2,12.,8.5))
	barrier(Vector3(x+side*(width+.065),10.92,-53.1),Vector3(.13,9.,.14))
	await launch(x)
	observer.begin()
	await ticks(378)
	observer.tracking=false
	var desc:="%+.0f / %.2f m"%[side,width]
	print("STRIP ",desc," frames %d deepest %.4f largest step %.3f "%[observer.tested,observer.deepest,observer.jump],observer.shortest)
	check(observer.tested>90 and observer.deepest<.01,"cloth clears slot "+desc)
	check(absf(p.position.x-x)<.01 and p.position.z< -56. and record_clean(),"runner never deflected by an art query")
	if width>=2.15:
		check(observer.shortest.distance_to(Vector2.ONE)<.01,"open sky retains the full span")
	elif width<=.88:
		check(maxf(observer.shortest.x,observer.shortest.y)<.46,"both sides fold symmetrically")
	else:
		check(observer.jump<.43,"short anticipatory tuck")

func record_clean() -> bool:
	return logbook.count("开翼")==1 and not logbook.has("抓住屋檐")

func run() -> void:
	Keys.install(Keys.DEFAULTS)
	make_world()
	p.configure_glide(true)
	observer.p=p
	observer.process_priority=600
	root.add_child(observer)
	var x:=160
	var samples:=[.38,.48,.54,.61,.72,.88,1.01,1.27,1.54,1.68,1.82,1.94,2.15,2.55]
	if "stress" not in OS.get_cmdline_user_args():samples=[.38,.88,1.54,1.68,2.15]
	for side in [-1.,1.]:
		for width in samples:
			await pass_slot(x,side,width)
			x+=16
	release()
	p.configure_glide(false)
	observer.queue_free()
	platform.queue_free()
	await ticks(5)
	print("V64_WING_TUCK ",checks-errors,"/",checks)
	quit(1 if errors else 0)
