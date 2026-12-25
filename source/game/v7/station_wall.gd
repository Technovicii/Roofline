extends RefCounted
## Optional eastbound maintenance traverse around the north side of the Clock Office.
## No physics change unless the three bearing meshes were loaded and matched.
const ART := "res://assets/cinema/station_wall/VentClock.glb"
# Identifier; west/east ends; south/north ends; lower/upper height. Metres.
const LEDGES := [
    ["RainCabinet",30.75,32.78,42.,43.76,0.,1.30],
    ["RunnerBeam",33.88,35.68,42.,43.78,2.85,3.18],
    ["AccessBay",37.85,40.95,42.,44.08,4.78,5.27]
]
static func install(w:Node3D,metal:ORMMaterial3D)->void:
    var art:Node3D=w.prop(ART,Vector3.ZERO)
    if not art or not art.get_child_count():return
    # The exact same survey drives the Blender tool. Verify the top
    # plane of every cast frame before enabling any one of the contacts.
    var bounds:Array[AABB]=[]
    for a in LEDGES:
        var shape:=AABB(Vector3(a[1],a[5],-a[4]),Vector3(a[2]-a[1],a[6]-a[5],a[4]-a[3]))
        var mesh:=art.find_child(a[0],true,false) as MeshInstance3D
        if not mesh or not mesh.mesh:
            art.hide()
            return
        var ab:AABB=mesh.transform*mesh.get_aabb()
        if ab.position.distance_to(shape.position)>.012 or ab.end.distance_to(shape.end)>.012:
            art.hide()
            push_warning("Clock Office: disabled unmatched maintenance skin "+str(a[0]))
            return
        bounds.append(shape)
    var brick:=patina("brick")
    var oxide:=patina("oxide")
    for part:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
        part.material_override=metal
        if part.name==&"Brick_North" and brick:part.material_override=brick
        if part.name==&"Oxide_Walks" and oxide:part.material_override=oxide
        if String(part.name).begins_with("Filigree"):
            part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            part.visibility_range_end=52.
            part.visibility_range_end_margin=4.
    for i in LEDGES.size():
        var a:AABB=bounds[i]
        var c:CollisionShape3D=w.collider(a.get_center(),a.size)
        c.set_meta(&"v64_footstep",1)
        c.set_meta(&"cinema_station_bearing",LEDGES[i][0])
        w.atlas.append({"a":Vector2(a.position.x,a.position.z),"b":Vector2(a.end.x,a.end.z),"level":a.end.y})

static func patina(material:String)->StandardMaterial3D:
    var folder:="res://assets/cinema/surfaces/"+material
    if not ResourceLoader.exists(folder+"_diff.jpg"):return null
    var t:=StandardMaterial3D.new()
    t.albedo_texture=load(folder+"_diff.jpg") as Texture2D
    t.albedo_color=Color("#aba69f") if material=="brick" else Color("#a8b3bf")
    t.normal_texture=load(folder+"_nor_gl.jpg") as Texture2D
    t.normal_enabled=t.normal_texture!=null
    t.normal_scale=.796
    t.roughness_texture=load(folder+"_rough.jpg") as Texture2D
    t.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
    t.roughness=.922 if material=="brick" else .769
    t.metallic=.317 if material=="oxide" else .0
    t.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    return t
