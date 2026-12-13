extends SceneTree
## Headless reproducible geometry check; no display, driver or GPU needed.
## godot --headless --path . --script tools/city_budget.gd
## For a V4 reference, copy just this script to its tools directory.
## Counts whole instances in the static visible batches intersecting each
## camera frustum and inside their nominal visibility ranges. Not GPU draw
## calls or FPS: excludes shadows, sky, UI, signs, actor, transient guides,
## occlusion and hysteresis. Use render_bench.gd to count native draw work.

const VIEWS := preload("res://tools/render_bench.gd").VIEWS

# Dummy rendering returns identity instance transforms. Capture actual
# bounds at construction time so this is valid even without a display.
class Probe extends "res://game/city.gd":
	var boxes: Array[AABB] = []
	func _flush(target:Node3D=null) -> void:
		if not target:
			for key in _batches:
				var transforms:Array=_batches[key]
				var local:AABB=_base_mesh[_keys[key][0]].get_aabb()
				var box:AABB=transforms[0]*local
				for tr:Transform3D in transforms:
					box=box.merge(tr*local)
				boxes.append(box)
		super._flush(target)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var city:=Probe.new()
	root.add_child(city)
	root.size=Vector2i(1024,576)
	var cam:=Camera3D.new()
	cam.fov=74
	cam.far=1550
	root.add_child(cam)
	cam.current=true
	var layers:Array[MultiMeshInstance3D]=[]
	for node in city.get_children():
		if node is MultiMeshInstance3D and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			layers.append(node)
	if layers.size()!=city.boxes.size():
		printerr("Unexpected layer count: ",layers.size()," vs ",city.boxes.size())
		quit(1)
		return
	for i in layers.size():
		var box:=layers[i].multimesh.custom_aabb
		if box.has_surface(): city.boxes[i]=box
	var full:=_measure(cam,layers,city.boxes,"full")
	var failed:=false
	if city.has_method("set_low_spec"):
		city.call("set_low_spec",true)
		var economy:=_measure(cam,layers,city.boxes,"economy")
		# All ranged batches have a full near-field safety margin, even
		# approaching from their outermost corners after a long absence.
		for i in layers.size():
			var limit:=layers[i].visibility_range_end
			if limit<=0.: continue
			var clearance:=limit-layers[i].visibility_range_end_margin-city.boxes[i].size.length()*.5
			if clearance<32.9:
				printerr("Unprotected near geometry: ",clearance)
				failed=true
		city.call("set_low_spec",false)
		var restored:=_measure(cam,layers,city.boxes,"restored")
		if full!=restored or economy.y>=full.y or economy.x>=full.x: failed=true
	quit(1 if failed else 0)

func _measure(cam:Camera3D,layers:Array[MultiMeshInstance3D],boxes:Array[AABB],mode:String) -> Vector2i:
	var triangles:Dictionary={}
	var total:=Vector2i.ZERO
	for i in VIEWS.size():
		cam.position=VIEWS[i][0]
		cam.rotation_degrees=VIEWS[i][1]
		var planes:=cam.get_frustum()
		var counts:=Vector2i.ZERO
		for j in layers.size():
			var box:=boxes[j]
			var layer:=layers[j]
			if layer.visibility_range_end>0. and cam.position.distance_to(box.get_center())>layer.visibility_range_end: continue
			var intersects:=true
			for plane in planes:
				if plane.distance_to(box.get_center())>plane.normal.abs().dot(box.size*.5):
					intersects=false
					break
			if not intersects: continue
			var mesh:=layer.multimesh.mesh
			if not triangles.has(mesh):
				triangles[mesh]=mesh.get_faces().size()/3
			counts.x+=1
			counts.y+=triangles[mesh]*layer.multimesh.instance_count
		print("%s view=%d static batches=%d triangles=%d"%[mode,i,counts.x,counts.y])
		total+=counts
	print("%s total batches=%d triangles=%d"%[mode,total.x,total.y])
	return total
