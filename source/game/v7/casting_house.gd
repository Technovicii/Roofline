extends RefCounted
## Clock casting house: two physical expansions, no changes to stage bounds.
const ROOT := "res://assets/cinema/station_hero/"
const PLATES := [
    ["Gangway",21.9,27.005,-37.94,-35.90,6.77,7.05],
    ["LayBy",19.80,24.65,-39.95,-37.94,6.77,7.05]
]
static func install(w:Node3D) -> void:
    var old:=w.find_child("District_2_1",true,false) as MeshInstance3D
    if not old or not old.mesh or not ResourceLoader.exists(ROOT+"DistrictWithoutOffice.glb") or not ResourceLoader.exists(ROOT+"CastingHouse.glb"):return
    var neighbours:Node3D=w.prop(ROOT+"DistrictWithoutOffice.glb",Vector3.ZERO)
    var clean:=neighbours.find_child("DistrictWithoutOffice",true,false) as MeshInstance3D
    if not clean: return
    var mat:Dictionary={}
    for j in old.mesh.get_surface_count():
        var stock:Material=old.mesh.surface_get_material(j)
        if stock:mat[stock.resource_name]=stock
    var match_ok:=true
    for j in clean.mesh.get_surface_count():
        var tag:String=clean.mesh.surface_get_material(j).resource_name
        if not mat.has(tag):
            push_warning("Casting House: unidentified district surface "+tag)
            match_ok=false
        else: clean.set_surface_override_material(j,mat[tag])
    if not match_ok:
        neighbours.queue_free()
        return
    var house:Node3D=w.prop(ROOT+"CastingHouse.glb",Vector3.ZERO)
    var brick:=house.find_child("Brick",true,false) as MeshInstance3D
    var plates:Array[MeshInstance3D]=[]
    for row in PLATES:
        var m:=house.find_child("Aged_"+row[0],true,false) as MeshInstance3D
        if not m or not m.mesh:break
        var target:=Vector3(row[1],row[5],row[3])
        var far:=Vector3(row[2],row[6],row[4])
        var ab:=m.transform*m.get_aabb()
        if ab.position.distance_to(target)>.005 or ab.end.distance_to(far)>.005:break
        plates.append(m)
    if not brick or plates.size()!=PLATES.size():
        neighbours.queue_free()
        house.queue_free()
        return
    old.hide()
    clean.cast_shadow=old.cast_shadow
    var surface:=preload("res://game/v7/station_wall.gd")
    brick.material_override=surface.patina("brick")
    var oxide:=surface.patina("oxide")
    for aged in plates:aged.material_override=oxide
    var ashlar:=house.find_child("Ashlar",true,false) as MeshInstance3D
    var texture:Texture2D=load(ROOT+"materials/ashlar_diff.jpg")
    if ashlar and texture:
        var stone:=ashlar.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
        stone.albedo_texture=texture
        stone.albedo_color=Color("#c2b3a0")
        stone.normal_enabled=true
        stone.normal_texture=load(ROOT+"materials/ashlar_nor_gl.jpg")
        stone.normal_scale=.87
        stone.roughness_texture=load(ROOT+"materials/ashlar_rough.jpg")
        stone.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
        stone.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        ashlar.material_override=stone
    for n in house.find_children("*","MeshInstance3D",true,false):
        n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for row in PLATES:
        var a:=AABB(Vector3(row[1],row[5],row[3]),Vector3(row[2]-row[1],row[6]-row[5],row[4]-row[3]))
        var solid:CollisionShape3D=w.collider(a.get_center(),a.size)
        solid.set_meta(&"cinema_station_gangway",row[0])
        solid.set_meta(&"v64_footstep",1)
        w.atlas.append({"a":Vector2(a.position.x,a.position.z),"b":Vector2(a.end.x,a.end.z),"level":a.end.y})
