extends "res://tests/v64_pilot.gd"
## Physical accessibility survey, independent of the courtyard's bounding box.
const STEP:=.5
const EAST:=-180.
const NORTH:=19.
const NX:=80
const NZ:=78
const MASK:=1
func _initialize()->void:run.call_deferred()
func run()->void:
    await launch_game()
    if not await visit(0):
        await report("SILK_SURFACE")
        return
    var stage:Node3D=story.stage
    var part:=stage.get_node_or_null("WestSilkCourt")
    if not check(is_instance_valid(part),"Dedicated court node exists"):
        await report("SILK_SURFACE")
        return
    var world:=p.get_world_3d() as World3D
    var q:=world.direct_space_state
    var shape:=CapsuleShape3D.new()
    shape.radius=.32
    shape.height=1.78
    var area:=PhysicsShapeQueryParameters3D.new()
    area.collision_mask=MASK
    area.exclude=[p.get_rid()]
    area.shape=shape
    var clear:Dictionary={}
    for i in NX:
        for j in NZ:
            var x:=EAST-(i+.5)*STEP
            var z:=NORTH+(j+.5)*STEP
            var ray:=PhysicsRayQueryParameters3D.create(Vector3(x,.35,z),Vector3(x,-.35,z),MASK,[p.get_rid()])
            var hit:=q.intersect_ray(ray)
            if hit.is_empty() or absf(hit.position.y)>.043:continue
            area.transform.origin=Vector3(x,1.0,z)
            if not q.intersect_shape(area,1).is_empty():continue
            clear[Vector2i(i,j)]=true
    var reached:Dictionary={}
    var queue:Array[Vector2i]=[Vector2i(1,21)]
    var n:=0
    while n<queue.size():
        var a:=queue[n]
        n+=1
        if reached.has(a) or not clear.has(a):continue
        reached[a]=true
        for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
            var k:Vector2i=a+delta
            if clear.has(k) and not reached.has(k):queue.append(k)
    print("SILK_WALKABLE_M2 gross=",NX*NZ*STEP*STEP," clear=",clear.size()*STEP*STEP," connected_ground=",reached.size()*STEP*STEP)
    check(reached.size()>=4500,"At least 1125 square metres of connected standing-clear surface")
    check(reached.has(Vector2i(1,63)),"Both original alley portals connect by surveyed street")
    check(reached.has(Vector2i(51,30)),"Covered through-arcade connects")
    check(reached.has(Vector2i(77,36)),"Rear maintenance lane connects")
    for row in [[-205.23,1.08,53.0],[-205.23,3.18,50.0],[-205.23,5.35,48.6],[-205.23,7.56,43.0]]:
        var mid:=Vector3(row[0],row[1],row[2])
        var ray:=PhysicsRayQueryParameters3D.create(mid+Vector3.UP*.12,mid-Vector3.UP*.12,MASK,[p.get_rid()])
        var hit:=q.intersect_ray(ray)
        check(not hit.is_empty() and absf(hit.position.y-mid.y)<.018,"Climb deck physically present at "+str(mid))
    await report("SILK_SURFACE")
