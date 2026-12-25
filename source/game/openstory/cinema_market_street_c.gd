extends Node3D
## Phase C: replace the visible layers of six surveyed fronts, and dress the
## intervening public street. No collision, actor, movement or environment edits.
const SCENE := "res://assets/cinema/market_c/thresholds.glb"
const LIMITS := [
    # Min X, max X, min Z, max Z, finish cut height. Roof and grabbing bands stay.
    [-47.33,-31.68,-28.34,-14.67,6.314],
    [-28.33,-14.67,-27.33,-14.67,5.814],
    [-48.33,-33.67,-11.33,.33,5.914],
    [-30.33,-15.67,-45.33,-31.07,5.914],
    [-17.13,-11.16,3.06,9.94,3.874],
    [-17.13,-11.16,-8.94,-1.06,3.874],
]
const MATERIALS := {
    "ApothBrick":["cinema/surfaces/grey",.39,1.34],"WarehouseBrick":["cinema/surfaces/brick",.44,1.38],
    "PittedLime":["materials/concrete_floor_02",.41,1.28],"DarkLime":["materials/concrete_floor_02",.40,1.27],
    "WarmLime":["materials/concrete_floor_02",.39,1.31],"Ashlar":["materials/cliff_side",.49,1.37],
    "Threshold":["materials/concrete_floor_02",.44,1.40],"ShadedOak":["materials/weathered_planks",.51,1.53],
    "SilverOak":["materials/weathered_planks",.48,1.58],"Oxblood":["materials/weathered_planks",.46,1.54],
    "SagePaint":["materials/weathered_planks",.44,1.50],"IndigoPaint":["materials/weathered_planks",.44,1.61],
    "Paper":["materials/concrete_floor_02",.16,1.49],"Linen":["materials/concrete_floor_02",.28,1.43],
    "Textile":["materials/concrete_floor_02",.31,1.42],"Iron":["cinema/surfaces/oxide",.41,1.63],
    "GreenCopper":["cinema/surfaces/oxide",.38,1.54],"Brass":["cinema/surfaces/oxide",.32,1.60],
    "Slate":["materials/concrete_floor_02",.38,1.46],"Clay":["materials/concrete_floor_02",.35,1.45],
    "FloorHearth":["cinema/market_c/paving",.43,1.36],"FloorSetts":["cinema/surfaces/cobble",.47,1.42],
    "FloorVerge":["materials/concrete_floor_02",.40,1.36]
}

static func install(stage:Node3D,art:Node3D)->void:
    if OS.get_environment("ROOFLINE_MARKET_C_VISUAL_REFERENCE")=="1":return
    if stage.has_node("MarketWestThresholds") or not ResourceLoader.exists(SCENE):return
    var kit:=load(SCENE) as PackedScene
    if kit==null:return
    var shell:=kit.instantiate() as Node3D
    if not is_instance_valid(shell):return
    shell.name="MarketWestThresholds"
    _finish(shell)
    # This skips the original collision authoring entirely. Trim arrays only
    # on renderable GLB chunks after the original static shapes have mounted.
    var cuts:Array[AABB]=[]
    for row in LIMITS:
        cuts.append(AABB(Vector3(row[0],-.014,row[2]),Vector3(row[1]-row[0],row[4]+.014,row[3]-row[2])))
    var records:=[]
    for item:MeshInstance3D in art.find_children("MirrorQuay*","MeshInstance3D",true,false):
        if not item.mesh is ArrayMesh:continue
        var pose:=item.global_transform
        var selection:Array[AABB]=[]
        var extent:=pose*item.get_aabb()
        for cut in cuts:
            if extent.intersects(cut):selection.append(cut)
        if selection.is_empty():continue
        var out:=_without_old_shell(item,pose,selection)
        if out>0:records.append([String(item.name),out])
    shell.set_meta(&"old_visual_faces_cut",records)
    var tea:=stage.get_node_or_null("TeaEscarpment")
    if is_instance_valid(tea):
        for child in tea.get_children():
            if child is MultiMeshInstance3D and (String(child.name).begins_with("ShopTea_") or String(child.name).begins_with("ShopHerbs_")):
                child.multimesh.visible_instance_count=0
                child.set_meta(&"market_c_visual_only",true)
    stage.add_child(shell)
    var bell:=stage.get_node_or_null("BellworkV7")
    if is_instance_valid(bell):
        _replace_old_window_instances(bell,shell)
        # Economy can mount geography before the V7 detail bands are built.
        # If the player later enables detail, apply the same local source cut.
        bell.child_entered_tree.connect(func(_band:Node):_replace_old_window_instances(bell,shell))

static func _replace_old_window_instances(bell:Node,shell:Node3D)->void:
    var tags:=["MoonCasement_","CloudLattice_","SundialBlind_","ReedShade_",
        "Draper_","Fanlight_","SaffronBay_","TeaArchive_","TeaShutter_","Weft_"]
    var modified:Dictionary=shell.get_meta(&"old_visual_instances_trimmed",{})
    for batch:MultiMeshInstance3D in bell.find_children("*","MultiMeshInstance3D",true,false):
        var name_string:=String(batch.name)
        if batch.has_meta(&"market_c_trimmed"):continue
        var tag:=""
        for candidate in tags:
            if name_string.begins_with(String(candidate)):
                tag=candidate
                break
        if tag.is_empty():continue
        var mesh:=batch.multimesh
        if mesh==null or mesh.use_colors or mesh.use_custom_data:continue
        var raw:=mesh.buffer
        if raw.size()!=mesh.instance_count*12:continue
        batch.set_meta(&"market_c_trimmed",true)
        var survivors:=PackedFloat32Array()
        var hidden:=PackedFloat32Array()
        for i in mesh.instance_count:
            var q0:=i*12
            var center:=batch.global_transform*Vector3(raw[q0+3],raw[q0+7],raw[q0+11])
            var restrain:=false
            for j in 4:
                var row:Array=LIMITS[j]
                if center.x>=float(row[0])-.31 and center.x<=float(row[1])+.31 and center.z>=float(row[2])-.31 and center.z<=float(row[3])+.31 and center.y>-.04 and center.y<float(row[4])-.11:
                    restrain=true
                    break
            if restrain:hidden.append_array(raw.slice(q0,q0+12))
            else:survivors.append_array(raw.slice(q0,q0+12))
        if hidden.is_empty():continue
        var keep:=int(survivors.size()/12)
        modified[tag]=int(modified.get(tag,0))+int(hidden.size()/12)
        # Keep allocation/format and remaining placements exact. All extras
        # are after the visible prefix. New & original physical grab plates
        # are separate TeaEscarpment nodes and absent from this tag list.
        survivors.append_array(hidden)
        mesh.buffer=survivors
        mesh.visible_instance_count=keep
    shell.set_meta(&"old_visual_instances_trimmed",modified)

static func _pick(p:Vector3,cuts:Array[AABB])->int:
    for i in cuts.size():
        if cuts[i].has_point(p):return i
    return -1

static func _without_old_shell(item:MeshInstance3D,pose:Transform3D,cuts:Array[AABB])->int:
    var original:=item.mesh as ArrayMesh
    var revised:=ArrayMesh.new()
    var overrides:Array[Material]=[]
    var cut_count:=0
    for s in original.get_surface_count():
        var src:=original.surface_get_arrays(s)
        var v:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
        var i0:PackedInt32Array=src[Mesh.ARRAY_INDEX]
        var changed:=false
        if original.surface_get_primitive_type(s)==Mesh.PRIMITIVE_TRIANGLES and not i0.is_empty():
            var labels:=PackedInt32Array()
            var hs:=PackedFloat32Array()
            labels.resize(v.size())
            hs.resize(v.size())
            for i in v.size():
                var p:=pose*v[i]
                labels[i]=_pick(p,cuts)
                hs[i]=p.y
            var i1:=PackedInt32Array()
            i1.resize(i0.size())
            var length:=0
            for k in range(0,i0.size(),3):
                var ia:=i0[k]
                var ib:=i0[k+1]
                var ic:=i0[k+2]
                if labels[ia]>=0 and labels[ia]==labels[ib] and labels[ia]==labels[ic] and maxf(hs[ia],maxf(hs[ib],hs[ic]))>.057:
                    changed=true
                    cut_count+=1
                else:
                    i1[length]=ia
                    i1[length+1]=ib
                    i1[length+2]=ic
                    length+=3
            if changed:
                if length==0:
                    i1[0]=0
                    i1[1]=0
                    i1[2]=0
                    length=3
                i1.resize(length)
                src[Mesh.ARRAY_INDEX]=i1
        revised.add_surface_from_arrays(original.surface_get_primitive_type(s),src,[],{},original.surface_get_format(s))
        revised.surface_set_material(revised.get_surface_count()-1,original.surface_get_material(s))
        overrides.append(item.get_surface_override_material(s))
    if cut_count>0:
        item.mesh=revised
        for s in overrides.size():item.set_surface_override_material(s,overrides[s])
    return cut_count

static func _finish(shell:Node3D)->void:
    var bank:Dictionary={}
    for node:MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
        if node.mesh==null:continue
        node.visibility_range_end=118.
        node.visibility_range_end_margin=8.
        node.lod_bias=.79
        for i in node.mesh.get_surface_count():
            var src:=node.mesh.surface_get_material(i) as StandardMaterial3D
            if src==null:continue
            var tag:=src.resource_name
            if not bank.has(tag):
                var m:=src.duplicate() as StandardMaterial3D
                if tag!="Letter":m.vertex_color_use_as_albedo=true
                m.vertex_color_is_srgb=false
                if MATERIALS.has(tag):
                    var p:Array=MATERIALS[tag]
                    var from:="res://assets/"+String(p[0])
                    m.albedo_texture=load(from+"_diff.jpg")
                    m.normal_texture=load(from+"_nor_gl.jpg")
                    m.normal_scale=float(p[1])
                    m.normal_enabled=m.normal_texture!=null
                    m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
                    if ResourceLoader.exists(from+"_rough.jpg"):
                        m.roughness_texture=load(from+"_rough.jpg")
                        m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
                    var c:=m.albedo_color
                    c.r=minf(1.,c.r*float(p[2]))
                    c.g=minf(1.,c.g*float(p[2]))
                    c.b=minf(1.,c.b*float(p[2]))
                    m.albedo_color=c
                if tag=="Glazing":
                    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
                    m.cull_mode=BaseMaterial3D.CULL_DISABLED
                    m.clearcoat_enabled=true
                    m.clearcoat=.23
                    m.clearcoat_roughness=.41
                    var tint:=m.albedo_color
                    tint.a=.16
                    m.albedo_color=tint
                bank[tag]=m
            node.set_surface_override_material(i,bank[tag])
