extends RefCounted
## Spatial batches only for anonymous immutable opaque unit boxes.
const CELL := 22.
static func compact(parent: Node3D, cube: BoxMesh) -> Dictionary:
	var groups := {}
	var merged := 0
	var batches := 0
	for child in parent.get_children():
		var n := child as MeshInstance3D
		if not n or n.mesh != cube or n.get_child_count()>0 or n.has_meta("v64_mutable"): continue
		if not n.visible or n.layers != 1 or n.material_overlay or n.get_script() or n.transparency > 0.: continue
		if n.get_surface_override_material(0)!=null or n.lod_bias!=1. or n.visibility_range_begin!=0. or n.visibility_range_end!=0.: continue
		if n.transform.basis.get_scale().abs().length()>CELL or n.transform.basis.determinant()<.000001: continue
		var m := n.material_override as StandardMaterial3D
		if not m or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var tile := Vector3i((n.position/CELL).floor())
		var key := "%s|%s|%s"%[tile,m.get_instance_id(),n.cast_shadow]
		if not groups.has(key): groups[key]=[]
		groups[key].append(n)
	for nodes: Array in groups.values():
		if nodes.size()<4: continue
		var sample: MeshInstance3D=nodes[0]
		var origin: Vector3=(sample.position/CELL).floor()*CELL
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=cube
		mm.instance_count=nodes.size()
		var bounds := AABB()
		for i in nodes.size():
			var box: MeshInstance3D=nodes[i]
			var t:=box.transform
			t.origin-=origin
			mm.set_instance_transform(i,t)
			var a:=t*cube.get_aabb()
			bounds=a if i==0 else bounds.merge(a)
		mm.custom_aabb=bounds.grow(.01)
		var batch:=MultiMeshInstance3D.new()
		batch.name="V64Batch%d"%batches
		batch.multimesh=mm
		batch.material_override=sample.material_override
		batch.cast_shadow=sample.cast_shadow
		batch.position=origin
		parent.add_child(batch)
		batches+=1
		merged+=nodes.size()
		for box: Node in nodes:
			parent.remove_child(box)
			box.queue_free()
	return {"batches":batches,"merged":merged,"saved":merged-batches}
