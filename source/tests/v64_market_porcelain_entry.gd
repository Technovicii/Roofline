extends "res://tests/v64_market_walk.gd"
## Isolated probes, not a guide rail. Each start has the live player.
## X/Y on the street and a 56-frame range of folds for the thermal;
## side, take-off and grab variations for the manual atrium crossing.
func vent(shift:int,side:int,timing:int)->bool:
    await start(Vector3(146.21+.57*shift,0.,146.33+.87*side),Vector3.LEFT)
    p.yaw=PI*.5
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(154)
    check(p.glide.hovering,"Catch the vent from all nine approach points")
    if not p.glide.hovering:
        clear()
        return false
    key(KEY_W,true)
    for i in 139:
        if i==68+timing*14:key(KEY_SPACE,false)
        await tick(1)
        if p.is_on_floor():break
    clear()
    await tick(23)
    return p.is_on_floor() and absf(p.position.y-4.47)<.1

func _test()->void:
    await boot()
    var i_vent:=0
    var i_gap:=0
    for side in [-1,0,1]:
        for timing in [-2,-1,0,1,2]:
            for shift in [-1,0,1]:
                var desc:="side %d timing %d offset %d"%[side,timing,shift]
                var high:=await vent(shift,side,timing)
                if high:i_vent+=1
                if timing==-2:check(not high,"Deliberately fold early: "+desc)
                elif timing>=0:check(high,"Glide into dry loft: "+desc)
                var x:float=132.86+.659*side
                await start(Vector3(x,13.66,155.29),Vector3.FORWARD)
                var over:=await go([x,-139.74,15.57,10.01+timing*.55,6.41+shift*2.2])
                check(over,"Catch the bell deck: "+desc)
                if over:i_gap+=1
    print("LOFT ",i_vent,"/45 with early folds; ATRIUM ",i_gap,"/45")
    print("MARKET_PORCELAIN_ENTRY ",total-failures,"/",total)
    quit(1 if failures else 0)
