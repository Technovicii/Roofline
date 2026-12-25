extends "res://tests/v64_pilot.gd"
## Capture both seam stages; compare original shape digest between the two runs.
## Run on the immutable stage with -- baseline then on the merged stage.
func _initialize()->void:run.call_deferred()
func scalar(q:float)->float:
    return snappedf(q,.00001)
func v3(v:Vector3)->Array:
    return [scalar(v.x),scalar(v.y),scalar(v.z)]
func T(t:Transform3D)->Array:
    return [v3(t.basis.x),v3(t.basis.y),v3(t.basis.z),v3(t.origin)]
func run()->void:
    await launch_game()
    if not await visit(0):
        await report("SILK_CONTRACT")
        return
    var stage:Node3D=story.stage
    var old:Array=[]
    var extra:Array=[]
    var nodes:Dictionary={}
    for n:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        var body:=n.get_parent() as CollisionObject3D
        var footsteps:=int(n.get_meta(&"v64_footstep",-1))
        var shp:Variant=v3(n.shape.size) if n.shape is BoxShape3D else n.shape.get_class()
        var row:=[body.get_class(),body.collision_layer,body.collision_mask,n.disabled,T(n.global_transform),shp,footsteps]
        if str(body.name)=="SilkCourtSolids":
            extra.append(row)
            nodes[str(n.name)]=row
        else:
            old.append(JSON.stringify(row))
    old.sort()
    var nav:=[stage.get("anchors"),stage.get("atlas"),stage.get("bounds"),stage.get("fall_y")]
    print("SILK_BASE_DIGEST ",JSON.stringify(old).sha256_text()," CONTACTS ",old.size()," NAV ",JSON.stringify(nav).sha256_text())
    print("SILK_ADDED ",JSON.stringify({"0":extra}))
    if "baseline" in args:check(extra.is_empty(),"Baseline has no silk cutout")
    else:
        check(extra.size()==23 and nodes.size()==23,"Exactly 23 independent new collision owners")
        var world:Node3D=stage.get_node_or_null("WestSilkCourt")
        check(is_instance_valid(world) and world.find_children("*","MeshInstance3D",true,false).size()==67,"Editable Blender mesh imported in stage")
    await report("SILK_CONTRACT")
