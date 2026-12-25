extends "res://tests/v7_visual_probe.gd"
## Each first roof entry uses a stated test placement on a legacy flat edge.
## All four crossings after that come from W, not from vertex teleportation.
const PATHS := [
    [Vector3(-18.59,3.6,21.42),-12.40,4.48],
    [Vector3(12.42,3.6,20.77),18.58,4.77]
]
var roof_rows:Array=[]
func aim(dir:Vector3)->void:
    var angle:=atan2(-dir.x,-dir.z)
    for i in 61:
        if turn(angle,9.):break
        await ticks(1)
    await ticks(19)
func strip(target:float,dir:Vector3,peak:float,caption:String)->bool:
    await aim(dir)
    key(KEY_W)
    var highest:float=p.position.y
    var target_dot:float=target*dir.x
    var good:=false
    for i in 200:
        if p.position.dot(dir)>=target_dot-.392:
            good=true
            break
        await ticks(1)
        highest=maxf(highest,p.position.y)
    release()
    await ticks(23)
    print("CROWN_CROSS ",caption," max_y ",highest," end ",p.position)
    return check(good and p.is_on_floor() and absf(p.position.y-3.6)<.07 and absf(p.position.x-target)<.22 and absf(highest-peak)<.12,caption)
func _roof_contract(stage:Node3D)->void:
    var raw=contacts(stage)
    var added:Array=[]
    var signature:Array=[]
    for hit:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        if not hit.has_meta(&"cinema_ticket_crown"):continue
        var owner:=hit.get_parent() as StaticBody3D
        var dims=hit.shape.get_class()
        var vertices:Array=[]
        var box:=AABB()
        var hull:=hit.shape as ConvexPolygonShape3D
        if not hull:continue
        for v in hull.points:
            var pos:=hit.global_transform*v
            if vertices.is_empty():box=AABB(pos,Vector3.ZERO)
            else:box=box.expand(pos)
            vertices.append(vec(pos))
        var coords:Array=vec(box.position)+vec(box.end)
        signature.append({"owner":String(owner.name),"world_box":coords,"vertices":vertices})
        var row=[owner.get_class(),owner.collision_layer,owner.collision_mask,hit.disabled,transform_value(hit.global_transform),dims,hit.get_meta(&"v64_footstep",-1)]
        added.append(row)
        raw.erase(row)
    print("STATION_D_CONVEX ",JSON.stringify(signature))
    print("STATION_D_COLLISION_ADDITIONS ",JSON.stringify(added))
    checkpoint(2)
    snapshots["2"]["contacts"]=raw
    print("BASE_CONTRACT_SHA256 ",JSON.stringify(snapshots["2"]).sha256_text())
    print("BASE_CONTACT_COUNT ",raw.size(), " CROWN_CONTACT_COUNT ",added.size())
    check(added.size()==(2 if "B" in args else 0),"new roof count with all prior geometry enumerated")

func run()->void:
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    if not await visit(2):
        await report("TICKET_ROOFLETS")
        return
    _roof_contract(story.stage)
    if "B" in args:
        for row in PATHS:
            var pos:Vector3=row[0]
            var right:float=row[1]
            var top:float=row[2]
            await ready_at(pos,Vector3.RIGHT)
            var tag0:="west" if pos.x<0. else "east"
            if await strip(right,Vector3.RIGHT,top,tag0+" cross ascending/descending"):
                await strip(pos.x,Vector3.LEFT,top,tag0+" return ascending/descending")
        # This track is the exact original east passenger assembly's
        # discharge and pickup position, south of the new metal roof.
        await ready_at(Vector3(13.25,3.6,22.52),Vector3.RIGHT)
        await strip(16.97,Vector3.RIGHT,3.6,"original east lift collar")
        await strip(13.25,Vector3.LEFT,3.6,"original east lift collar return")
    await report("TICKET_ROOFLETS")
