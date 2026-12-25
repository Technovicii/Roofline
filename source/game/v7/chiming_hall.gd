extends RefCounted
## No player, trigger, camera, light or physics nodes. Imported as independent set pieces.
const HALL := "res://assets/cinema/station/ChimingHall.glb"

static func install(w:Node3D,rail:Node) -> void:
    var hall:Node3D=w.prop(HALL,Vector3.ZERO)
    if not hall or not hall.get_child_count():return
    var stone:=StandardMaterial3D.new()
    stone.albedo_texture=load("res://assets/materials/cliff_side_diff.jpg") as Texture2D
    stone.uv1_triplanar=true
    stone.uv1_world_triplanar=true
    stone.uv1_scale=Vector3(.042,.037,.042)
    stone.vertex_color_use_as_albedo=true
    stone.albedo_color=Color("#43627a")
    stone.roughness=.89
    stone.cull_mode=BaseMaterial3D.CULL_DISABLED
    var sheet:=rail._alloy.duplicate() as ORMMaterial3D
    sheet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    sheet.albedo_color=Color(.72,.811,.929,.265)
    sheet.cull_mode=BaseMaterial3D.CULL_DISABLED
    sheet.emission_enabled=false
    sheet.metallic_specular=.291
    rail._cove=rail._alloy.duplicate() as ORMMaterial3D
    rail._cove.emission_energy_multiplier=.983
    var city:=rail._alloy.duplicate() as ORMMaterial3D
    city.emission_energy_multiplier=.627
    city.emission=Color.BLACK
    if hall.find_child("Moraine_*",true,false):
        # V7's copper rims sat on the old valley background. The new shoreline
        # has a different grading profile, so remove the entire old horizon.
        for n:MeshInstance3D in w.find_children("Sky_*","MeshInstance3D",true,false):
            if n.name.begins_with("Sky_Neighborhood_") or n.name.begins_with("Sky_Arcades_"):
                n.hide()
                for index in range(rail._ranges.size()-1,-1,-1):
                    if rail._ranges[index][0]==n:rail._ranges.remove_at(index)
    for m: MeshInstance3D in hall.find_children("*","MeshInstance3D",true,false):
        m.material_override=rail._alloy
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var layer:=String(m.name).get_slice("_",0)
        match layer:
            "Glass":m.material_override=sheet
            "Moraine":m.material_override=stone
            "Borough","Palace","Estuary","Crown":m.material_override=city
            "Spruce":rail._ranges.append([m,536.,0.])
            "Plaza":rail._ranges.append([m,59.,0.])
            "Infill":
                if not m.name.begins_with("Infill_Bay_"):
                    m.material_override=rail._cove
                rail._ranges.append([m,119.,0.])
            _:pass
    preload("res://game/v7/station_wall.gd").install(w,rail._alloy)

    preload("res://game/v7/casting_house.gd").install(w)

    preload("res://game/v7/station_forecourt.gd").install(w,hall)
