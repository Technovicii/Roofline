extends RefCounted
## Only the two original Blender batches that contain the ledger loft,
## wing pier and bell landing receive close grain. The lamp, linen, signs,
## other districts and shared imported materials are never edited.
const Terrace = preload("res://game/openstory/vista/terrace.gdshader")
const Grain = preload("res://game/openstory/vista/joinery.gdshader")
const TILES := ["MirrorQuay_4_4","MirrorQuay_4_5"]
var slots := []
var enabled := false
var host: Node3D
var shops: MeshInstance3D

func bind(stage:Node3D,owner:Node3D=null)->void:
	host=owner
	for id in TILES:
		var node:=stage.find_child(id,true,false) as MeshInstance3D
		if not is_instance_valid(node) or not node.mesh or node.material_override!=null:continue
		for slot in node.mesh.get_surface_count():
			if node.get_surface_override_material(slot)!=null:continue
			var source:=node.mesh.surface_get_material(slot) as StandardMaterial3D
			if not source or source.resource_name!="Weathered larch" or not source.albedo_texture or not source.normal_texture:continue
			var material:=ShaderMaterial.new()
			material.shader=Grain
			material.set_shader_parameter("boards",source.albedo_texture)
			material.set_shader_parameter("ridges",source.normal_texture)
			slots.append([node,slot,material])

func finish(use:bool)->void:
	if use==enabled:return
	enabled=use
	if use and not slots.is_empty() and not is_instance_valid(shops) and is_instance_valid(host):_open()
	if is_instance_valid(shops):shops.visible=use
	for binding in slots:
		var node=binding[0]
		if not is_instance_valid(node):continue
		var old:Material=node.get_surface_override_material(binding[1])
		if use and old==null:node.set_surface_override_material(binding[1],binding[2])
		elif not use and old==binding[2]:node.set_surface_override_material(binding[1],null)

func _open()->void:
	# Keep both carved fronts and the 110 offset pavers to one draw,
	# without touching the existing walls or any walkable geometry.
	var scene:=load("res://assets/v64/vista/west_terrace.glb") as PackedScene
	if not scene:return
	var piece:=scene.instantiate()
	shops=piece.find_child("WestFacade",true,false) as MeshInstance3D
	if piece is MeshInstance3D:shops=piece
	if not is_instance_valid(shops):
		piece.free()
		return
	var glaze:=ShaderMaterial.new()
	glaze.shader=Terrace
	glaze.set_shader_parameter("relief",slots[0][2].get_shader_parameter("boards"))
	shops.material_override=glaze
	shops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shops.visibility_range_end=114.
	shops.visibility_range_end_margin=9.
	host.add_child(piece)
