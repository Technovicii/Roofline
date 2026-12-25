extends Node3D
## Full valley visible even in economy. No tick, collisions or gameplay hooks.
const Survey = preload("res://game/openstory/cinema_teabank_layout.gd")
const Materials = preload("res://game/openstory/cinema_teabank.gdshader")
const ROOT = "res://assets/cinema/market/"
const FACE = "res://assets/v7/market/"
var _materials:Array[ShaderMaterial]=[]
var _daymarks:Array[MultiMeshInstance3D]=[]
var _housings:ORMMaterial3D
var _batches:Array[MultiMeshInstance3D]=[]
var _tiers:Array[int]=[]
static func install(stage: Node3D)->void:
    var school=load("res://game/openstory/cinema_teabank.gd").new()
    school.name="TeaEscarpment"
    stage.add_child(school)
    school.add_to_group(&"roofline_detail_profile")
    school.populate()
    var director:=stage.get_parent()
    var game=director.get("game") if is_instance_valid(director) and "game" in director else null
    school.set_low_spec(bool(game.get("_graphics_economy")) if is_instance_valid(game) and "_graphics_economy" in game else false)

func _material(terrain:bool=false,leaves:bool=false)->ShaderMaterial:
    var layer:=ShaderMaterial.new()
    layer.shader=Materials
    if leaves:
        layer.shader=preload("res://game/openstory/cinema_turning.gdshader")
        layer.set_shader_parameter("canopy",load(ROOT+"turning.png"))
        return layer
    layer.set_shader_parameter("rock",terrain)
    layer.set_shader_parameter("leaf",leaves)
    layer.set_shader_parameter("grit",load("res://assets/materials/cliff_side_diff.jpg"))
    layer.set_shader_parameter("basalt",load("res://assets/materials/cliff_side_nor_gl.jpg"))
    layer.set_shader_parameter("glaze",load(FACE+"glaze.png"))
    layer.set_shader_parameter("relief",load(FACE+"glaze_relief.png"))
    layer.set_shader_parameter("porosity",load(FACE+"glaze_orm.png"))
    return layer

func populate()->void:
    var library:=load(ROOT+"teabank.glb") as PackedScene
    if not library:return
    var kit:=library.instantiate()
    var shapes:={}
    for n in kit.find_children("*","MeshInstance3D",true,false):shapes[String(n.name)]=n.mesh
    kit.free()
    _materials=[_material(),_material(true),_material(false,true)]
    _housings=ORMMaterial3D.new()
    _housings.albedo_texture=load(FACE+"glaze.png")
    _housings.orm_texture=load(FACE+"glaze_orm.png")
    _housings.vertex_color_use_as_albedo=true
    _housings.vertex_color_is_srgb=true
    _housings.cull_mode=BaseMaterial3D.CULL_DISABLED
    _housings.normal_enabled=true
    _housings.normal_texture=load(FACE+"glaze_relief.png")
    _housings.normal_scale=.75
    _housings.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    var canopy:=ShaderMaterial.new()
    canopy.shader=preload("res://game/openstory/cinema_canopy.gdshader")
    canopy.set_shader_parameter("glaze",_housings.albedo_texture)
    canopy.set_shader_parameter("orm",_housings.orm_texture)
    canopy.set_shader_parameter("relief",_housings.normal_texture)
    var data:=Marshalls.base64_to_raw(Survey.ROWS).decompress(Survey.LENGTH,FileAccess.COMPRESSION_DEFLATE).to_float32_array()
    var cursor:=0
    for row in Survey.TABLE:
        var key:String=row[0]
        var count:int=row[3]
        if not shapes.has(key):
            push_error("Missing Tea Escarpment geometry: "+key)
            return
        var chunk:=MultiMesh.new()
        chunk.mesh=shapes[key]
        chunk.transform_format=MultiMesh.TRANSFORM_3D
        chunk.instance_count=count
        chunk.buffer=data.slice(cursor,cursor+12*count)
        cursor+=12*count
        var batch:=MultiMeshInstance3D.new()
        batch.name=key+"_"+str(cursor)
        batch.multimesh=chunk
        batch.material_override=_materials[1 if key.begins_with("Mossbank") else (2 if key.begins_with("SlopeTrees") else 0)]
        if key.begins_with("Shop"):batch.material_override=_housings
        if key.begins_with("ShopLantern") or key in ["ShopBao","ShopSilk","ShopTea","ShopHerbs","ShopNarcissus","ShopWeaversGallery","ShopApothecaryTransom"]:batch.material_override=canopy
        batch.visibility_range_end=float(row[1])
        batch.visibility_range_end_margin=5. if int(row[1])>0 else 0.
        batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        add_child(batch)
        if key.begins_with("Ridge"):
            batch.hide()
            _daymarks.append(batch)
            continue
        _batches.append(batch)
        _tiers.append(row[2])

func set_low_spec(eco:bool)->void:
    var director:=get_parent().get_parent()
    var game=director.get("game") if is_instance_valid(director) and "game" in director else null
    var world=game.get("world") if is_instance_valid(game) and "world" in game else null
    var grade:=int(world.get("_quality")) if is_instance_valid(world) and "_quality" in world else 2
    if eco or grade==3:grade=0
    for i in _batches.size():
        var obj:=_batches[i]
        obj.visible=grade>=_tiers[i]
        obj.lod_bias=[.36,.64,.89][grade]
    for m in _materials:m.set_shader_parameter("eco",grade==0)


func transfer_daymarks(owner:Node3D)->Array[MultiMeshInstance3D]:
    # Reuse the scene-owned film/response shader as well as the original visibility
    # band. Low-spec direct entry remains unlit until the full band is requested.
    var sent:Array[MultiMeshInstance3D]=[]
    for b in _daymarks:
        b.reparent(owner,false)
        sent.append(b)
    _daymarks.clear()
    return sent
