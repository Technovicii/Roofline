extends RefCounted
## Only the new measured rooflets have contacts. Legacy roof collars stay.
const ROOFS := [
 ["West",[[-18.16,3.60,19.84],[-12.84,3.60,19.84],[-12.84,3.60,23.16],[-18.16,3.60,23.16],[-15.92,4.48,20.95],[-15.92,4.48,22.05]],[[0,1,4],[1,2,5,4],[2,3,5],[3,0,4,5]],0],
 ["East",[[12.84,3.60,19.84],[18.16,3.60,19.84],[18.16,3.60,21.74],[12.84,3.60,21.74],[16.81,4.77,19.84],[16.81,4.77,21.74]],[[0,4,5,3],[4,1,2,5],[0,1,4],[2,3,5]],1]
]
static func _measure(row:Array) -> PackedVector3Array:
    var points:=PackedVector3Array()
    for v in row[1]:points.append(Vector3(v[0],v[1],v[2]))
    return points
static func verify(model:Node3D)->bool:
    for row in ROOFS:
        var roof:=model.find_child("TicketCrown_"+row[0],true,false) as MeshInstance3D
        if not roof or not roof.mesh:return false
        var vertices:PackedVector3Array=roof.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var end:PackedVector3Array=_measure(row)
        for pos in end:
            var present:=false
            for v in vertices:
                if pos.distance_to(roof.transform*v)<.004:present=true;break
            if not present:return false
        for v in vertices:
            var present:=false
            for pos in end:
                if pos.distance_to(roof.transform*v)<.004:present=true;break
            if not present:return false
    return true
static func install(w:Node3D,model:Node3D)->void:
    for row in ROOFS:
        var name0:String=row[0]
        var roof:=model.find_child("TicketCrown_"+name0,true,false) as MeshInstance3D
        var old:=roof.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
        var metal:StandardMaterial3D=preload("res://game/v7/station_wall.gd").patina("oxide")
        if metal:
            old.albedo_texture=metal.albedo_texture
            old.albedo_color=Color("#6c7471") if name0=="West" else Color("#9bafbd")
            old.normal_texture=metal.normal_texture
            old.normal_enabled=metal.normal_enabled
            old.normal_scale=.42
            old.metallic=.09 if name0=="West" else .57
            old.roughness=.82 if name0=="West" else .62
            old.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
            roof.material_override=old
        var hull:=ConvexPolygonShape3D.new()
        var shift:=Vector3(-15.5 if name0=="West" else 15.5,3.60,21.50)
        var points:=PackedVector3Array()
        for p in _measure(row):points.append(p-shift)
        hull.points=points
        hull.margin=.004
        var contact:=CollisionShape3D.new()
        contact.name="Support_"+name0;contact.shape=hull
        contact.set_meta(&"cinema_ticket_crown",name0)
        contact.set_meta(&"v64_footstep",row[3])
        var carrier:=StaticBody3D.new()
        carrier.name="TicketRoofContact_"+name0
        carrier.collision_layer=1;carrier.collision_mask=1
        carrier.position=shift
        w.add_child(carrier);carrier.add_child(contact)
