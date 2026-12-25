extends RefCounted
## BRAZEN | 锻潮 — immutable shared Blender catalogue, no scene logic.
const STUDY := preload("res://assets/v7/works/Brazen.glb")
const PLATE := preload("res://assets/v7/works/Verdigris.png")
const ENAMEL := preload("res://game/v7_works/weather.gdshader")
static var meshes:Dictionary = {}
static var enamel:ShaderMaterial

static func load_plates() -> void:
	if not meshes.is_empty(): return
	var models:=STUDY.instantiate()
	for item in models.get_children():
		if item is MeshInstance3D:
			meshes[item.name] = item.mesh
	models.free()
	enamel=ShaderMaterial.new()
	enamel.shader=ENAMEL
	enamel.set_shader_parameter(&"weather",PLATE)

static func wetness(amount:float) -> void:
	load_plates()
	enamel.set_shader_parameter(&"saturation",amount)

static func service(parent:Node3D,key:StringName) -> MeshInstance3D:
	load_plates()
	var unit:=MeshInstance3D.new()
	unit.name=key
	unit.mesh=meshes[key]
	unit.material_override=enamel
	unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(unit)
	return unit

static func rack(parent:Node3D,key:StringName,count:int) -> MultiMeshInstance3D:
	load_plates()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=meshes[key]
	batch.instance_count=count
	batch.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.name=key
	node.multimesh=batch
	node.material_override=enamel
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
