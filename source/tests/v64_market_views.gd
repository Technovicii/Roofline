extends "res://tests/v64_market_story.gd"
## Walk each skyline from the nearest street or public square. Then use the
## same E → look → Escape interaction, with idle-vs-timed guard checks.
const ROUTE=preload("res://tests/v64_market_routes.gd")
const LIME:=[[0,-140,0],[0,-161,7.45],[-4,-161.44,7.45],[14,-161.7,8.65,13.03,8.36,1.3],[14,-170,8.65],[30,-170,11.1,11.31,7.72],[29,-171,11.1]]
func occupy(i:int,legs:Array)->void:
    var id:="market_vista_%d"%i
    var first:Array=legs[0]
    await start(Vector3(first[0],first[2],-first[1]),Vector3.FORWARD)
    if not await run_legs(legs.slice(1),id):return
    await tick(23)
    check(p.position.distance_to(w.anchors[id])<1.3 and p.is_on_floor(),"Arrived "+id)
    s._replay_job=1
    check(not s.can_watch(),"Locked on a delivery")
    s._replay_job=-1
    check(s._nearest(p.position)==id,"Ready "+id)
    var saved:Vector3=p.position
    await tap(KEY_E)
    if s.flow!="viewfinder":
        check(false,"Viewfinder input "+id)
        return
    await tick(24)
    await photo(id)
    check(int(s.observations[0])&(1<<i),"Memory "+id)
    await tap(KEY_ESCAPE)
    await tick(23)
    check(s.flow=="play" and p.position.distance_to(saved)<.1 and p.visible,"Returned "+id)
func _test()->void:
    if not await start_story():
        quit(1)
        return
    var rows:=[ROUTE.ROUTES.west.slice(0,4)+[[-172.235,75.91,9.5]],LIME,ROUTE.ROUTES.lighthouse.slice(0,13)+[[136.5,-35,24.98]]]
    for i in rows.size():await occupy(i,rows[i])
    check(int(s.observations[0])==7 and s.remembered_views().size()==3,"Three independent entries")
    print("MARKET_VIEWS ",total-failures,"/",total)
    quit(1 if failures else 0)
