extends "res://tests/v7_market_freeze.gd"
## The legacy all-shapes digest intentionally changes. Preserve BOTH old
## digests on the original subset, then verify each new shape separately.
const WALLS := {
    "ApothecaryTransom":[Vector3(-31.34,2.3825,-18.655),Vector3(1.32,.335,1.93),1],
    "WeaversGallery":[Vector3(-28.925,3.871,-22.035),Vector3(1.85,.438,3.57),3]
}
func quantize(x:float)->float:return snappedf(x,.00001)
func vec(v:Vector3)->Array:return [quantize(v.x),quantize(v.y),quantize(v.z)]
func transform_value(t:Transform3D)->Array:return [vec(t.basis.x),vec(t.basis.y),vec(t.basis.z),vec(t.origin)]
func audit()->void:
    var stage=load("res://game/openstory/stage.gd").new()
    root.add_child(stage)
    stage.location=0
    stage._static=StaticBody3D.new()
    stage._geo=Node3D.new()
    stage.add_child(stage._static)
    stage.add_child(stage._geo)
    stage._water_mat.shader=load("res://game/openstory/water.gdshader")
    load("res://game/openstory/market.gd").new().build(stage)
    var old:Array=[]
    var added:Array=[]
    var silk:Array=[]
    var seen:={}
    var approved:=true
    var route:StaticBody3D=stage.get_node_or_null("ApothecaryCrossing")
    for hit in stage.find_children("*","CollisionShape3D",true,false):
        var body:=hit.get_parent() as CollisionObject3D
        if str(body.name)=="SilkCourtSolids":
            var shape:Variant=vec(hit.shape.size) if hit.shape is BoxShape3D else hit.shape.get_class()
            silk.append([body.get_class(),body.collision_layer,body.collision_mask,hit.disabled,transform_value(hit.global_transform),shape,int(hit.get_meta(&"v64_footstep",-1))])
            continue
        if body==route:
            var label:=str(hit.name)
            if not WALLS.has(label) or seen.has(label) or not hit.shape is BoxShape3D:
                approved=false
                continue
            seen[label]=true
            var expected:Array=WALLS[label]
            var sound:int=hit.get_meta(&"v64_footstep",-1)
            approved=approved and not hit.disabled and hit.global_transform.basis.is_equal_approx(Basis.IDENTITY)
            approved=approved and body.collision_mask==1 and body.collision_layer==1
            approved=approved and hit.global_position.distance_to(expected[0])<.00001
            approved=approved and hit.shape.size.distance_to(expected[1])<.00001 and sound==expected[2]
            var part:MultiMeshInstance3D=stage.get_node("TeaEscarpment").find_child("Shop"+label+"*",true,false)
            approved=approved and is_instance_valid(part) and part.multimesh.instance_count==1 and part.visible
            added.append([body.get_class(),body.collision_layer,body.collision_mask,hit.disabled,transform_value(hit.global_transform),vec(hit.shape.size),sound])
        else:
            old.append([hit.global_transform,hit.shape.size if hit.shape is BoxShape3D else hit.shape.get_class(),hit.disabled,body.collision_layer,body.collision_mask])
    var physical:=digest(old)
    var navigation:=digest([stage.anchors,stage.atlas,stage.bounds,stage.fall_y,stage.spawn_heading,stage.view_heading])
    print("CINEMA_MARKET_FREEZE original=",old.size()," sha256=",physical," anchors=",stage.anchors.size()," atlas=",navigation)
    print("CINEMA_MARKET_ADDED ",JSON.stringify({"0":added}))
    var silk_ok:bool=silk.size()==23 and JSON.stringify({"0":silk}).sha256_text()=="b2cf8ad4d9c5c864d365dd246825f66c170ab3eead7ec5f43243fcd592c240f1"
    print("CINEMA_MARKET_SILK_EXACT ",silk.size()," / ",silk_ok)
    var all_ok:bool=silk_ok and approved and old.size()==1247 and seen.size()==2 and added.size()==2 and physical==COLLISION_SHA and navigation==NAV_SHA
    print("CINEMA_MARKET_CONTRACT ", "PASS" if all_ok else "FAIL")
    stage.free()
    await process_frame
    quit(0 if all_ok else 1)
