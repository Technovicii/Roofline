extends Node3D
## Bell Market | V7
## Visual survey layer. ApothecaryCrossing explicitly adds two independent colliders.
## No process callback, event listeners,
## actor inputs, objective ownership, world-environment changes or lights.
const Plan = preload("res://game/openstory/v7_market_layout.gd")
const Boards = preload("res://game/openstory/cinema_bell_larch.gdshader")
const Granite = preload("res://game/openstory/cinema_bell_stone.gdshader")
const Facing = preload("res://game/openstory/cinema_bell_mullion.gdshader")
const PARTS := "res://assets/v7/market/bellwork.glb"
const KIT := "res://assets/v7/market/"
var _art:Node3D
var _bands:Array[Node3D]=[]
var _finish:ORMMaterial3D
var _dressed:Array[Array]=[]
var _ridge:Array[MultiMeshInstance3D]=[]
var _current:=-5
var _ready_to_draw:=false

static func install(stage:Node3D,art:Node3D)->void:
    if stage.has_node("BellworkV7") or not is_instance_valid(art):return
    var district=load("res://game/openstory/v7_market.gd").new()
    district.name="BellworkV7"
    district._art=art
    preload("res://game/openstory/cinema_teabank.gd").install(stage)
    preload("res://game/openstory/cinema_market_crossing.gd").install(stage)
    stage.add_child(district)
    district.add_to_group(&"roofline_detail_profile")
    var director:=stage.get_parent()
    var game=director.get("game") if is_instance_valid(director) and "game" in director else null
    district.set_low_spec(bool(game.get("_graphics_economy")) if is_instance_valid(game) and "_graphics_economy" in game else false)

func _kit()->ORMMaterial3D:
    var result:=ORMMaterial3D.new()
    result.resource_name="Salt, brass and oiled larch"
    result.albedo_texture=load(KIT+"glaze.png")
    result.orm_texture=load(KIT+"glaze_orm.png")
    result.vertex_color_use_as_albedo=true
    result.vertex_color_is_srgb=true
    result.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    result.normal_enabled=true
    result.normal_texture=load(KIT+"glaze_relief.png")
    result.normal_scale=.61
    return result

func _record_materials()->void:
    var stone:ShaderMaterial
    var joinery:ShaderMaterial
    var glass:ShaderMaterial
    var court:Texture2D=load(KIT+"court.png")
    # Do not touch any of the film/neutral deck slots, desk or active silk.
    for node in _art.find_children("MirrorQuay*","MeshInstance3D",true,false):
        var mesh:MeshInstance3D=node
        if mesh.material_override or not mesh.mesh:continue
        for k in mesh.mesh.get_surface_count():
            var slot:=mesh.mesh.surface_get_material(k) as StandardMaterial3D
            if not slot:continue
            var kept:=mesh.get_surface_override_material(k)
            if slot.resource_name=="Pitted render":
                if not stone:
                    stone=ShaderMaterial.new()
                    stone.shader=Granite
                    stone.set_shader_parameter("pigment",slot.albedo_texture)
                    stone.set_shader_parameter("relief",slot.normal_texture)
                    stone.set_shader_parameter("court",court)
                    stone.set_shader_parameter("matrix",load("res://assets/materials/concrete_floor_02_diff.jpg"))
                    stone.set_shader_parameter("aggregate",load("res://assets/materials/concrete_floor_02_nor_gl.jpg"))
                    stone.set_shader_parameter("erosion",load("res://assets/materials/concrete_floor_02_rough.jpg"))
                    for surf in ["grey","cobble"]:
                        for channel in ["diff","nor_gl","rough"]:
                            var key:String=surf+"_"+channel
                            stone.set_shader_parameter(key,load("res://assets/cinema/surfaces/"+key+".jpg"))
                _dressed.append([mesh,k,kept,stone])
            elif slot.resource_name=="Weathered larch" and not kept and not String(mesh.name) in ["MirrorQuay_4_4","MirrorQuay_4_5","MirrorQuay_5_1"]:
                if not joinery:
                    joinery=ShaderMaterial.new()
                    joinery.shader=Boards
                    joinery.set_shader_parameter("pigment",slot.albedo_texture)
                    joinery.set_shader_parameter("relief",slot.normal_texture)
                    joinery.set_shader_parameter("court",court)
                    joinery.set_shader_parameter("wood",load("res://assets/materials/weathered_planks_diff.jpg"))
                    joinery.set_shader_parameter("carve",load("res://assets/materials/weathered_planks_nor_gl.jpg"))
                _dressed.append([mesh,k,null,joinery])
            elif slot.resource_name=="Inhabited skyline" and not kept and slot.emission_texture:
                if not glass:
                    glass=ShaderMaterial.new()
                    glass.shader=Facing
                    glass.set_shader_parameter("pigment",slot.albedo_texture)
                    glass.set_shader_parameter("candles",slot.emission_texture)
                    glass.set_shader_parameter("lighting",slot.emission_energy_multiplier*Vector3(slot.emission.r,slot.emission.g,slot.emission.b))
                    glass.set_shader_parameter("court",court)
                _dressed.append([mesh,k,null,glass])

func _populate()->bool:
    var source:=load(PARTS) as PackedScene
    if not source:return false
    var kit:=source.instantiate()
    var shapes:Dictionary={}
    for piece in kit.find_children("*","MeshInstance3D",true,false):
        shapes[String(piece.name)]=piece.mesh
    kit.free()
    var raw:=Marshalls.base64_to_raw(Plan.ROWS).decompress(Plan.LENGTH,FileAccess.COMPRESSION_DEFLATE)
    if raw.size()!=Plan.LENGTH:return false
    var matrix:=raw.to_float32_array()
    for row in Plan.TABLE:
        if not shapes.has(row[0]):
            push_error("Incomplete Bell Market kit: "+String(row[0]))
            return false
    _finish=_kit()
    var offset:=0
    for title in ["Silhouettes","Architecture","Benchwork"]:
        var band:=Node3D.new()
        band.name=title
        _bands.append(band)
    for row in Plan.TABLE:
        var key:String=row[0]
        var grade:int=row[2]
        var count:int=row[3]
        # Skip the legacy floating horizon rather than leaving invisible copies in memory.
        if key.begins_with("Ridge"):
            offset+=12*count
            continue
        var stream:=MultiMesh.new()
        stream.mesh=shapes[key]
        stream.transform_format=MultiMesh.TRANSFORM_3D
        stream.instance_count=count
        stream.buffer=matrix.slice(offset,offset+12*count)
        offset+=12*count
        var batch:=MultiMeshInstance3D.new()
        batch.name=key+"_"+str(offset)
        batch.multimesh=stream
        batch.material_override=_finish
        batch.visibility_range_end=float(row[1])
        batch.visibility_range_end_margin=4.25 if int(row[1])>0 else 0.
        batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
        batch.lod_bias=.82 if grade<2 else .64
        _bands[grade].add_child(batch)
    for band in _bands:add_child(band)
    _record_materials()
    _bind_horizon.call_deferred()
    return true

func _bind_horizon()->void:
    # The stage creates its landscape just after market.build(). Borrow its
    # existing ShaderMaterial reference, not its uniforms, controller or signal.
    # The shader (including its reply state) is assigned by the stage at mount.
    var stage:=get_parent()
    if not is_instance_valid(stage) or not ("vista" in stage):return
    var mountain:Node3D=stage.get("vista")
    if not is_instance_valid(mountain) or not ("_mountain" in mountain):return
    var dye:=mountain.get("_mountain") as ShaderMaterial
    if not dye:return
    var tea:=stage.get_node_or_null("TeaEscarpment")
    if is_instance_valid(tea) and _ridge.is_empty():
        _ridge=tea.transfer_daymarks(_bands[0])
    for batch in _ridge:
        batch.material_override=dye
        batch.visible=true

func set_low_spec(eco:bool)->void:
    var stage:=get_parent()
    var director:=stage.get_parent() if is_instance_valid(stage) else null
    var game=director.get("game") if is_instance_valid(director) and "game" in director else null
    var world=game.get("world") if is_instance_valid(game) and "world" in game else null
    var grade:=int(world.get("_quality")) if is_instance_valid(world) and "_quality" in world else 2
    if eco or grade==3:grade=-1
    if grade==_current:return
    _current=grade
    if grade>=0 and not _ready_to_draw:_ready_to_draw=_populate()
    if not _ready_to_draw:return
    for i in _bands.size():_bands[i].visible=grade>=i
    for slot in _dressed:
        var piece:MeshInstance3D=slot[0]
        if is_instance_valid(piece):piece.set_surface_override_material(slot[1],slot[3] if grade>0 else slot[2])
