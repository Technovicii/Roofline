extends "res://tests/v64_market_walk.gd"
## Unlike the mission routes, these are isolated two-way checks: a normal walk
## onto each slope and a return walk to street height. No jumps or assists.
const Market=preload("res://game/openstory/market.gd")

func across(dest:Vector3, d:Vector3)->bool:
    p.yaw=atan2(-d.x,-d.z)
    key(KEY_W,true)
    for k in 410:
        await physics_frame
        var here:Vector3=p.position
        if (dest-here).dot(d)<=.58:
            clear()
            await tick(22)
            return p.is_on_floor() and absf(dest.y-p.position.y)<.15 and p.position.distance_to(dest)<.75
    clear()
    return false

func _test()->void:
    await boot()
    var rows:=Market.SLOPES+Market.Isles.RAMPS
    var args:=OS.get_cmdline_user_args()
    for i in range(rows.size()):
        if i==Market.SLOPES.size():continue
        var a:Array=rows[i]
        var b:Array=rows[Market.SLOPES.size()] if i==1 else a
        var low:=Vector3(b[0],a[2],-a[1])
        var high:=Vector3(b[3],b[5],-b[4])
        var d:=((high-low)*Vector3(1.,0.,1.)).normalized()
        var slide:=d.cross(Vector3.UP)
        for j in ([0.,-.71,.71] if "margin" in args else [0.]):
            var from:Vector3=low-1.65*d+slide*j
            var dest:Vector3=high+1.65*d+slide*j
            await start(from,d)
            var label:="Ramp %d %.2f %s"%[i,j,from]
            var valid:bool=p.position.distance_to(from)<.18 and p.is_on_floor()
            check(valid,label+" start")
            if not valid:continue
            var climbed:=await across(dest,d)
            check(climbed,label+" up")
            if climbed:check(await across(from,-d),label+" down")
    print("MARKET_RAMPS ",total-failures,"/",total)
    quit(1 if failures else 0)
