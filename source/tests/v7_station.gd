extends SceneTree
## Run with godot --headless --path . --script res://tests/v7_station.gd .
## Uses real import data: no runtime test hooks or modification of gameplay.
const Station = preload("res://game/v7/station.gd")
const Ring = preload("res://assets/v64/station/StationRing.glb")
var checks := 0
var errors := 0
var worst_rise := 0.
var worst_lip := 0.
var least_span := 1.e6

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, label: String) -> void:
    checks += 1
    if ok: return
    errors += 1
    push_error("North Works check failed: " + label)

func _run() -> void:
    var stage := Node3D.new()
    root.add_child(stage)
    var stock := Ring.instantiate() as Node3D
    stage.add_child(stock)
    var art := (load(Station.ART) as PackedScene).instantiate() as Node3D
    stage.add_child(art)
    var controller := Station.new()
    stage.add_child(controller)
    controller._fit(stage, art)
    var new_houses := art.find_children("CourtHouse_*", "MeshInstance3D", true, false)
    var rooms := art.find_children("RoofCabin_*", "MeshInstance3D", true, false)
    _check(new_houses.size()==102 and rooms.size()==7,"102 blind lots and seven surveyed roof sheds")
    _check(controller._originals.size()==38 and controller._new_courts.size()==38,"paired precinct batches")
    for forbidden in ["CollisionObject3D","CollisionShape3D","NavigationRegion3D","Area3D","Camera3D","Light3D","AnimationPlayer","Skeleton3D"]:
        _check(art.find_children("*",forbidden,true,false).is_empty(),"visual-only: "+forbidden)
    # The only unchanged lot is the old walk-through mezzanine.
    var loft := stock.find_child("Court_SouthWest_06",true,false) as Node3D
    _check(loft!=null and loft.visible,"open tea loft retained")
    var centers := {}
    var surveys := {}
    var n := 0
    for group in ["Housing","RoofRoom"]:
        var source := stock.find_children("COL_*_"+group,"Node3D",true,false)
        for locator:Node3D in source:
            var ext := locator.global_basis.get_scale().abs()
            var origin := locator.global_position - Vector3.UP*ext.y*.5
            if group=="Housing" and origin.y>8.:continue
            var key := Vector3i((origin*100).round())
            surveys[key]=ext
            n+=1
    _check(n==109,"original engineering sample count")
    for piece: MeshInstance3D in new_houses + rooms:
        var key := Vector3i((piece.global_position*100).round())
        _check(surveys.has(key) and not centers.has(key),"center "+String(piece.name))
        if not surveys.has(key):continue
        centers[key]=true
        var ref: Vector3 = surveys[key]
        var bounds := piece.global_transform*piece.get_aabb()
        var dimensions := bounds.size
        var height_error := absf(bounds.end.y-piece.global_position.y-ref.y)
        var lip := Vector2(dimensions.x-ref.x,dimensions.z-ref.z)*.5
        worst_rise=maxf(worst_rise,height_error)
        worst_lip=maxf(worst_lip,maxf(lip.x,lip.y))
        least_span=minf(least_span,minf(lip.x,lip.y))
        _check(height_error<.031,"flashings "+String(piece.name))
        _check(lip.x>=-.001 and lip.y>=-.001 and lip.x<=.267 and lip.y<=.267,"non-platform trim "+String(piece.name))
    _check(centers.size()==surveys.size(),"one-to-one occupied lots")
    var unique := {}
    for m: MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
        if m.name == &"NorthWorksSaltRoof":
            _check(m.material_override==null and m.mesh.surface_get_material(0).resource_name=="Pitted render","rain alias")
            var extent := m.global_transform*m.get_aabb()
            _check(extent.position.distance_to(Vector3(-107.5435,14.42,-187.5435))<.001 and extent.size.distance_to(Vector3(25.087,0.,21.087))<.001,"old rain footprint")
        else:
            _check(m.material_override==controller._alloy,"shared material "+String(m.name))
        if unique.has(m.mesh):continue
        unique[m.mesh]=true
        _check(m.mesh.get_surface_count()==1,"one surface: "+String(m.name))
        var f: int = m.mesh.surface_get_format(0)
        _check((f & Mesh.ARRAY_FORMAT_TEX_UV)!=0 and (f & Mesh.ARRAY_FORMAT_NORMAL)!=0 and (f & Mesh.ARRAY_FORMAT_TANGENT)!=0 and (f & Mesh.ARRAY_FORMAT_COLOR)!=0,"PBR mesh streams "+String(m.name))
    for t: Texture2D in [controller._alloy.orm_texture,controller._alloy.albedo_texture,controller._alloy.emission_texture,controller._alloy.normal_texture]:
        _check(t!=null and t.get_width()==1024 and t.get_height()==1024,"one 1K map")
    var film := preload("res://game/openstory/vista/nightshift.gd").new()
    film.bind(stage)
    film._bind_rain()
    var rain_bound:=0
    for slot in film.wet_slots:
        if slot[0].name==&"NorthWorksSaltRoof":
            if slot[2].get_shader_parameter("place")==2 and slot[2].get_shader_parameter("coat")==1: rain_bound+=1
    _check(rain_bound==1,"one salt rooftop bound to original wet shader")
    var rain := art.find_child("NorthWorksSaltRoof",true,false) as MeshInstance3D
    film._apply(film.wet_slots,true)
    _check(rain.get_surface_override_material(0) is ShaderMaterial,"wet active")
    film._apply(film.wet_slots,false)
    _check(rain.get_surface_override_material(0)==null,"wet released")
    for eco in [true,false,true,false]:
        controller.set_low_spec(eco)
        for old: MeshInstance3D in controller._originals:
            _check(old.is_visible_in_tree()==eco,"fallback "+String(old.name))
        for piece: MeshInstance3D in new_houses+rooms:
            _check(piece.is_visible_in_tree()!=eco,"replacement "+String(piece.name))
        for tier: Array in controller._ranges:
            var m := tier[0] as MeshInstance3D
            _check(m.visible==(float(tier[2 if eco else 1])>0.),"level switch "+String(m.name))
        _check(controller._alloy.normal_enabled!=eco,"normal budget")
        _check(loft.visible,"no hide on mezzanine")
    stage.queue_free()
    await process_frame
    await process_frame
    _check(get_nodes_in_group(&"roofline_detail_profile").is_empty(),"unregister")
    print("V7_STATION ",checks-errors,"/",checks," mesh libraries ",unique.size()," flashings max ",worst_rise," mean relief per side min ",least_span," max ",worst_lip)
    quit(int(errors>0))
