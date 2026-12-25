extends SceneTree
## Ambient loading benchmark, not an FPS or GPU measurement.
## Inspect the same static box bodies, transforms and flags with pooling on/off.
const Stage = preload("res://game/openstory/stage.gd")
const Cases = preload("res://game/openstory/cases.gd")

func _initialize() -> void: _run.call_deferred()

func _run() -> void:
	var pooling := OS.get_environment("ROOFLINE_UNIQUE_STATIC_SHAPES")!="1"
	var failures := 0
	var cases: Array = Cases.districts()
	var accum := [[],[],[]]
	for cycle in 2:
		for d in 3:
			var st = Stage.new()
			root.add_child(st)
			var before := Time.get_ticks_usec()
			var built: bool = st.build(d,cases[d])
			var elapsed := Time.get_ticks_usec()-before
			var static_a: Node = st.get_node("DistrictCollision")
			var rids := {}
			var dims := {}
			var count := 0
			var check := HashingContext.new()
			check.start(HashingContext.HASH_SHA256)
			for c in static_a.get_children():
				if not c is CollisionShape3D or not c.shape is BoxShape3D: continue
				var size: Vector3 = c.shape.size
				var bin := PackedFloat32Array([size.x,size.y,size.z,c.shape.margin,
					c.position.x,c.position.y,c.position.z,c.basis.x.x,c.basis.x.y,c.basis.x.z,
					c.basis.y.x,c.basis.y.y,c.basis.y.z,c.basis.z.x,c.basis.z.y,c.basis.z.z,
					float(c.disabled)]).to_byte_array()
				check.update(bin)
				dims[size] = true
				rids[c.shape.get_rid()] = true
				count += 1
			var expected := dims.size() if pooling else count
			if not built or count<50 or rids.size()!=expected: failures += 1
			accum[d].append(elapsed)
			print("STATIC_BOXES district=",d," cycle=",cycle," count=",count," sizes=",dims.size(),
				" physics_shapes=",rids.size()," geometry=",check.finish().hex_encode()," mount_us=",elapsed)
			if cycle==0:
				var a: CollisionShape3D = st.collider(Vector3(-7,142,0),Vector3(2,1,2))
				var b: CollisionShape3D = st.collider(Vector3(7,142,0),Vector3(2,1,2))
				a.set_deferred("disabled",true)
				for _i in 4: await physics_frame
				var space: PhysicsDirectSpaceState3D = st.get_world_3d().direct_space_state
				var gone := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-7,146,0),Vector3(-7,137,0),1))
				var present := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(7,146,0),Vector3(7,137,0),1))
				if not (a.disabled and not b.disabled and gone.is_empty() and not present.is_empty() and (a.shape==b.shape)==pooling):
					failures += 1
					print("FAIL independent bridge collision state, district ",d)
			st.queue_free()
			for _i in 4: await process_frame
	print("V64_BOX_SHAPES failures=",failures," mount_us=",accum)
	quit(int(failures>0))
