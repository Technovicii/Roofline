extends RefCounted
## Rendering only: materials are changed AFTER the opaque shadow proxies are
## grouped by RiftBuild. Nothing here owns a collider, route node or light.
const FINISH = preload("res://game/campaign/industry_finish.png")
const WALKWAY = preload("res://game/campaign/industry_walkway.gdshader")
const COATING = preload("res://game/campaign/industry_coating.gdshader")

# 0: salt-washed quay, 1: transit station, 2: ironworks.
static func _surface(program:Shader, district:int) -> ShaderMaterial:
	var paint:=ShaderMaterial.new()
	paint.shader=program
	paint.set_shader_parameter("district",district)
	paint.set_shader_parameter("finish_map",FINISH)
	return paint

static func _coating(original:StandardMaterial3D, district:int, finish:int) -> ShaderMaterial:
	var paint:=_surface(COATING,district)
	paint.set_shader_parameter("finish",finish)
	paint.set_shader_parameter("pigment",original.albedo_color)
	paint.set_shader_parameter("matte",original.roughness)
	paint.set_shader_parameter("metal",original.metallic)
	if original.emission_enabled:
		paint.set_shader_parameter("glow",original.emission)
		paint.set_shader_parameter("power",original.emission_energy_multiplier)
	return paint

static func quay(k) -> void:
	# Narrow cables and railings are straight: the midpoint ring and four
	# extra facets were invisible at playing distance, even at 1080p.
	k.shapes.o.rings=0
	k.shapes.o.radial_segments=8
	k.mat.plank=_surface(WALKWAY,0)
	k.mat.iron=_coating(k.mat.alloy,0,2)
	k.mat.alloy=_coating(k.mat.alloy,0,0)
	for key in ["signal","accent"]:
		k.mat[key]=_coating(k.mat[key],0,1)

static func works(k) -> void:
	var district:=2 if k.smelter else 1
	var updated:Dictionary={k.mats.floor:_surface(WALKWAY,district)}
	# Fittings share the same packed tile. Skip sign backgrounds and lights:
	# legibility of warnings and checkpoint silhouettes always takes priority.
	var types:={"steel":0,"bare":0,"edge":0,"teal":0,"slab":0,"rust":0,
		"signal":1,"trail":1,"alloy":0,"boiler":0,"carbon":0,"cobalt":0,
		"enamel":0,"glass":3,"interior":3,"tile":0,"concrete":4}
	for key:String in types:
		if k.mats.has(key):
			var source:StandardMaterial3D=k.mats[key]
			updated[source]=_coating(source,district,types[key])
	for node in k.stage.get_children():
		if node is MultiMeshInstance3D and updated.has(node.material_override):
			node.material_override=updated[node.material_override]
