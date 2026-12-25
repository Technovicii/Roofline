extends Node3D
## Additive Bell Market west mill yard. No old shape, anchor or route is moved.
const MODEL := "res://assets/cinema/silk/silk_court.glb"
const PEER_WALKS:=&"cinema_public_walks"
const PLOTS := [
    ["SilkQuay", -0.125, 40, -10, 29, -5.0, 0.0, 0],
    ["QuayWestCoping", 39.56, 40, -10, 29, 0, 1.2, 0],
    ["QuaySouthCoping", 0, 39.56, 28.56, 29, 0, 1.2, 0],
    ["QuayNorthCoping", 0, 39.56, -10, -9.56, 0, 1.2, 0],
    ["MillWestWall", 36.65, 37, -4.0, 21.7, 0, 7.45, 0],
    ["MillInnerSpine", 27.09, 27.49, -4.0, 21.7, 0, 7.35, 0],
    ["MillSouthWall", 27.49, 36.65, 21.3, 21.7, 0, 7.45, 0],
    ["MillNorthWall", 27.49, 36.65, -4, -3.58, 0, 7.45, 0],
    ["LowerLoading", 24.0, 26.65, 22.2, 24.45, 0, 1.08, 3],
    ["CoveredGallery", 22.2, 27.1, -4, 22.25, 2.92, 3.18, 3],
    ["LiftCageLanding", 24.0, 26.97, 16.65, 20.25, 5.08, 5.35, 1],
    ["UpperWalk", 22.46, 27.1, -4, 16.35, 7.29, 7.56, 3],
    ["UpperWall", 22.82, 23.28, -4.0, 16.35, 3.18, 7.28, 0],
    ["TopParapet", 22.4, 22.6, -4, 13.65, 7.56, 8.36, 0],
    ["TopNorthRailing", 22.6, 27.1, -4, -3.8, 7.56, 8.42, 1],
    ["TopSkylightWall", 27.1, 27.5, -4.0, 16.35, 7.45, 8.56, 0],
    ["RoofEdgeBlock", 27.49, 36.65, -3.58, 21.3, 7.4, 8.8, 0],
    ["MillArcadePier0", 22.83, 23.36, -4.13, -3.63, 0, 2.92, 0],
    ["MillArcadePier1", 22.83, 23.36, 0.9299999999999999, 1.43, 0, 2.92, 0],
    ["MillArcadePier2", 22.83, 23.36, 6.0, 6.5, 0, 2.92, 0],
    ["MillArcadePier3", 22.83, 23.36, 11.07, 11.57, 0, 2.92, 0],
    ["MillArcadePier4", 22.83, 23.36, 16.14, 16.64, 0, 2.92, 0],
    ["MillArcadePier5", 22.83, 23.36, 21.2, 21.7, 0, 2.92, 0],
]

static func install(stage: Node3D) -> void:
    if stage.has_node("WestSilkCourt"):return
    var court:=Node3D.new()
    court.name="WestSilkCourt"
    court.position=Vector3(-180,0,29)
    var body:=StaticBody3D.new()
    body.name="SilkCourtSolids"
    court.add_child(body)
    for row in PLOTS:
        var n:=CollisionShape3D.new()
        n.name=row[0]
        var shape:=BoxShape3D.new()
        shape.size=Vector3(row[2]-row[1],row[6]-row[5],row[4]-row[3])
        n.shape=shape
        n.position=Vector3(-.5*(row[1]+row[2]),.5*(row[5]+row[6]),.5*(row[3]+row[4]))
        n.set_meta(&"v64_footstep",int(row[7]))
        body.add_child(n)
    var public_walks:Array=stage.get_meta(PEER_WALKS,[]).duplicate()
    public_walks.append(Rect2(-220.,19.,40.125,39.))
    stage.set_meta(PEER_WALKS,public_walks)
    if ResourceLoader.exists(MODEL):
        var imported:=load(MODEL) as PackedScene
        if imported!=null:
            var mesh:=imported.instantiate()
            _finish(mesh)
            court.add_child(mesh)
    stage.add_child(court)

static func _finish(mesh:Node3D)->void:
    var surfaces:Dictionary={
        "Woven_Brick":["cinema/surfaces/brick",.57,1.52],
        "Coal_Brick":["cinema/surfaces/grey",.48,1.49],
        "Limewash":["materials/concrete_floor_02",.42,1.51],
        "Stone_plinth":["materials/cliff_side",.63,1.39],
        "Stone_nosing":["materials/concrete_floor_02",.48,1.48],
        "Sett_pavement":["cinema/surfaces/cobble",.55,1.39],
        "Yard_patches":["materials/concrete_floor_02",.46,1.46],
        "Wood_gray":["materials/weathered_planks",.56,1.61],
        "Wood_end":["materials/weathered_planks",.48,1.67],
        "Shutters":["materials/weathered_planks",.51,1.66],
        "Rusted_iron":["cinema/surfaces/oxide",.49,1.64],
        "Paper_panels":["materials/concrete_floor_02",.23,1.60],
        "Slate_tile":["materials/concrete_floor_02",.40,1.37],
        "Earth":["materials/cliff_side",.52,1.44],
        "Moss":["materials/concrete_floor_02",.42,1.44],
        "Indigo_cloth":["materials/concrete_floor_02",.29,1.37],
    }
    var applied:Dictionary={}
    for item:MeshInstance3D in mesh.find_children("*","MeshInstance3D",true,false):
        if item.mesh==null:continue
        item.visibility_range_end=152.0 if String(item.name).begins_with("roof") else 129.0
        item.visibility_range_end_margin=9.0
        item.lod_bias=.83
        for i in item.mesh.get_surface_count():
            var src:=item.mesh.surface_get_material(i) as StandardMaterial3D
            if src==null:continue
            var tag:=src.resource_name
            if not applied.has(tag):
                var mat:=src.duplicate() as StandardMaterial3D
                mat.vertex_color_use_as_albedo=true
                mat.vertex_color_is_srgb=false
                if tag=="Glaze_inner":
                    mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
                    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
                    mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
                    mat.clearcoat_enabled=true
                    mat.clearcoat=.26
                    mat.clearcoat_roughness=.42
                    var clear_tint:=mat.albedo_color
                    clear_tint.a=.19
                    mat.albedo_color=clear_tint
                if tag=="Lamps":
                    mat.emission_enabled=true
                    mat.emission=Color("#eeb470")
                    mat.emission_energy_multiplier=.46
                if surfaces.has(tag):
                    var row:Array=surfaces[tag]
                    var file:="res://assets/"+String(row[0])
                    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
                    mat.albedo_texture=load(file+"_diff.jpg")
                    mat.normal_texture=load(file+"_nor_gl.jpg")
                    mat.normal_enabled=mat.normal_texture!=null
                    mat.normal_scale=float(row[1])
                    if ResourceLoader.exists(file+"_rough.jpg"):
                        mat.roughness_texture=load(file+"_rough.jpg")
                        mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
                    var shade:=mat.albedo_color
                    shade.r=minf(1.0,shade.r*float(row[2]))
                    shade.g=minf(1.0,shade.g*float(row[2]))
                    shade.b=minf(1.0,shade.b*float(row[2]))
                    mat.albedo_color=shade
                applied[tag]=mat
            item.set_surface_override_material(i,applied[tag])
