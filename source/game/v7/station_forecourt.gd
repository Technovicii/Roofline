extends RefCounted
## Forecourt & arrivals visual replacement. No collision or Save/Game changes.
const CAMP := "res://assets/cinema/station_forecourt/"
const ASHLAR := "res://assets/cinema/station_hero/materials/ashlar_"
const TIMBER := "res://assets/v64/station/StationRing_weathered_planks_"

static func install(w:Node3D,hall:Node3D)->void:
    var old:=w.find_child("District_1_0",true,false) as MeshInstance3D
    var screen:=hall.find_child("Rose_South",true,false) as MeshInstance3D
    if not old or not screen or not old.mesh:return
    if not ResourceLoader.exists(CAMP+"ForecourtNeighbours.glb") or not ResourceLoader.exists(CAMP+"Forecourt.glb"):return
    var remnant:Node3D=w.prop(CAMP+"ForecourtNeighbours.glb",Vector3.ZERO)
    var clean:=remnant.find_child("ForecourtNeighbours",true,false) as MeshInstance3D
    if not clean or not clean.mesh:
        remnant.queue_free()
        return
    var slots:Dictionary={}
    for i in old.mesh.get_surface_count():
        var material:=old.mesh.surface_get_material(i)
        if material:slots[material.resource_name]=material
    for i in clean.mesh.get_surface_count():
        var material:=clean.mesh.surface_get_material(i)
        if not material or not slots.has(material.resource_name):
            push_warning("Forecourt: retained scene has an unknown material slot")
            remnant.queue_free()
            return
        clean.set_surface_override_material(i,slots[material.resource_name])
    var model:Node3D=w.prop(CAMP+"Forecourt.glb",Vector3.ZERO)
    for key in [&"Brick",&"Ashlar",&"GlassClerestory",&"Coffer"]:
        if not model.find_child(key,true,false):
            model.queue_free();remnant.queue_free()
            return
    var roofs:=preload("res://game/v7/canopy_crowns.gd")
    if not roofs.verify(model):
        push_warning("Canopy slopes unmatched; retained measured flat-roof forecourt")
        model.queue_free();remnant.queue_free()
        return
    clean.cast_shadow=old.cast_shadow
    for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        match m.name:
            &"Ashlar":_texture(m,ASHLAR,Color("#d1bd9d"),.66,true)
            &"Brick":
                m.material_override=preload("res://game/v7/station_wall.gd").patina("brick")
            &"Coffer",&"Timber":_texture(m,TIMBER,Color("#a98e73"),.59,false)
            &"GlassClerestory":
                var glass:=m.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
                glass.metallic=.16
                glass.metallic_specular=.224
                glass.roughness=.39
                glass.albedo_color=Color(.458,.563,.681,.39)
                glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
                glass.cull_mode=BaseMaterial3D.CULL_DISABLED
                glass.emission_enabled=false
                m.material_override=glass
            _:pass
    roofs.install(w,model)
    old.hide()
    screen.hide()

static func _texture(m:MeshInstance3D,path:String,tone:Color,strength:float,rough:bool)->void:
    if not ResourceLoader.exists(path+"diff.jpg"):return
    var surface:=m.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    surface.albedo_texture=load(path+"diff.jpg")
    surface.albedo_color=tone
    if ResourceLoader.exists(path+"nor_gl.jpg"):
        surface.normal_texture=load(path+"nor_gl.jpg")
        surface.normal_enabled=surface.normal_texture!=null
        surface.normal_scale=strength
    if rough and ResourceLoader.exists(path+"rough.jpg"):
        surface.roughness_texture=load(path+"rough.jpg")
        surface.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
    surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    m.material_override=surface
