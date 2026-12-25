extends RefCounted
## Phase D only: append measured solid forms on three original roofs.
const SOLIDS = preload("res://game/openstory/cinema_market_d_shapes.gd").SOLIDS
const Finishes = preload("res://game/openstory/cinema_market_street_c.gd")
const MODEL := "res://assets/cinema/market_d/roof_profiles.glb"
static func install(stage: Node3D)->void:
    if OS.get_environment("ROOFLINE_MARKET_D_REFERENCE")=="1" or not ResourceLoader.exists(MODEL):return
    var art_pack:=load(MODEL) as PackedScene
    if not is_instance_valid(art_pack):return
    var roofs:=art_pack.instantiate() as Node3D
    if not is_instance_valid(roofs):return
    roofs.name="MarketMeasuredRoofProfiles"
    Finishes._finish(roofs)
    stage.add_child(roofs)
    for source:Array in SOLIDS:
        var name_string:String=source[0]
        var p:Array=source[1]
        var body:=StaticBody3D.new()
        body.name=name_string
        body.position=Vector3(p[0],p[1],p[2])
        body.collision_layer=1
        body.collision_mask=1
        body.set_meta(&"cinema_market_d_solid",name_string)
        roofs.add_child(body)
        var hit:=CollisionShape3D.new()
        hit.name="SurveyedHull"
        var hull:=ConvexPolygonShape3D.new()
        var corners:=PackedVector3Array()
        for v:Array in source[2]:
            corners.append(Vector3(v[0],v[1],v[2]))
        hull.points=corners
        hit.shape=hull
        hit.set_meta(&"v64_footstep",2)
        body.add_child(hit)
