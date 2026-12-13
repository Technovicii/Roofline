extends Node3D
## Harbor Works / 港湾工务
## One reusable GLB, two mesh tiers. Body placements belong to city.gd.
## Never attach the catalogue scene or any collisions from the art file.
const CATALOGUE := preload("res://assets/beta3/city/HarborWorks.glb")
const COATING := preload("res://game/city_foundry.gdshader")
const FIELD := preload("res://assets/materials/concrete_floor_02_diff.jpg")
const SKY := ["Shale","Spire","Lantern"]
var _meshes:Dictionary={}
var _bin:Dictionary={}
var _material:=ShaderMaterial.new()
var _close:=Node3D.new()
var counts:Dictionary={}
var batches:=0
var fine_batches:=0
var fine_count:=0
var total_count:=0

func _init() -> void:
	name="HarborWorks"
	_material.shader=COATING
	_material.set_shader_parameter("aggregate",FIELD)
	_close.name="ServiceDetail"
	add_child(_close)
	var catalog:=CATALOGUE.instantiate()
	for obj in catalog.find_children("*","MeshInstance3D",true,false):
		_meshes[String(obj.name)]=obj.mesh
	catalog.free()

func rain_texture(tex:Texture2D) -> void:
	_material.set_shader_parameter("rain_map",tex)

func wet(amount:float) -> void:
	_material.set_shader_parameter("wetness",amount)

func economical(enabled:bool) -> void:
	_close.visible=not enabled
	_material.set_shader_parameter("economy",enabled)

func place(part:String,pos:Vector3,dimensions:=Vector3.ONE,paint:=Color.WHITE) -> void:
	var tr:=Transform3D(Basis.from_scale(dimensions),pos)
	# Across one depth tier each asset has a single opaque surface.
	# Keep infinite silhouettes apart by view sector. Region grouping
	# does not randomize or displace any neighbouring solids.
	var horizon:bool=part in SKY
	var sector:=Vector2i.ZERO
	if horizon:
		sector=Vector2i(signi(roundi(pos.x)),0) if absf(pos.x)>absf(pos.z) else Vector2i(0,signi(roundi(pos.z)))
	elif part in ["Chiller","Tank","SlideGate"]:
		# Common pressure vessels and arches: quadrants over tiny cells.
		sector=Vector2i(int(pos.x>=0.),int(pos.z>=0.))
	# The smaller utility shells share one silhouette batch across the district.
	_append(part+"Core",sector,tr,paint)
	if _meshes.has(part+"Near"):
		sector=Vector2i(floori((pos.x+230.)/62.),floori((pos.z+230.)/62.))
		_append(part+"Near",sector,tr,paint)
		fine_count+=1
	counts[part]=counts.get(part,0)+1
	total_count+=1

func _append(id:String,sector:Vector2i,tr:Transform3D,paint:Color) -> void:
	var key:="%s_%d_%d"%[id,sector.x,sector.y]
	if not _bin.has(key): _bin[key]=[id,[]]
	_bin[key][1].append([tr,paint])

func finish() -> void:
	for key:String in _bin:
		var row:Array=_bin[key]
		var id:String=row[0]
		var entries:Array=row[1]
		var detail:=id.ends_with("Near")
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		# Compatibility GL binds black instance color when only the custom
		# data stream is enabled. White preserves the Blender point paint.
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=_meshes[id]
		mm.instance_count=entries.size()
		var local:=mm.mesh.get_aabb()
		var box:AABB=entries[0][0]*local
		for i in entries.size():
			var tr:Transform3D=entries[i][0]
			mm.set_instance_transform(i,tr)
			mm.set_instance_color(i,Color.WHITE)
			mm.set_instance_custom_data(i,entries[i][1])
			box=box.merge(tr*local)
		mm.custom_aabb=box.grow(.035)
		var batch:=MultiMeshInstance3D.new()
		batch.name=key
		batch.multimesh=mm
		batch.material_override=_material
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if detail:
			batch.visibility_range_end=ceilf(box.size.length()*.5+40.)
			batch.visibility_range_end_margin=5.
			_close.add_child(batch)
			fine_batches+=1
		else:
			add_child(batch)
		batches+=1
	_bin.clear()
