extends "res://tests/v64_market_walk.gd"
## Repeatable launch fixture only. The independent F5 walk tests cover
## the actual streets; this grid measures the tolerance of a diagonal
## crossing instead of assuming one exact input angle per street.
## Start at 19.31 m, sweep east of target to west, vary jump by 15 frames.
func glide_to_paper(yaw:float,delay:int)->String:
    await start(Vector3(125.26,19.31,139.79),Vector3.FORWARD)
    p.yaw=yaw
    p.aim.rotation.y=p.yaw
    key(KEY_W,true);key(KEY_SHIFT,true)
    var latched:=false
    var jump_at:=Vector3.ZERO
    var hit:=Vector3.ZERO
    var outlet:=Vector3.ZERO
    var actual:=""
    for i in 355:
        if i==delay:
            jump_at=p.position
            key(KEY_SPACE,true)
        if p.position.z<114.68:
            key(KEY_E,not latched)
            if outlet==Vector3.ZERO:outlet=p.position
        if i>delay and p.position.z<105.36:key(KEY_SPACE,false)
        await tick(1)
        if p.state=="hang" and not latched:
            hit=p.position
            latched=true
            clear()
            await tick(5)
            key(KEY_SPACE,true)
            await tick(3)
            key(KEY_SPACE,false)
        if i>delay+13 and p.is_on_floor():
            hit=p.position
            clear();await tick(17)
            var x:float=p.position.x
            var z:float=p.position.z
            var y:float=p.position.y
            if p.is_on_floor() and x>70. and x<105.3 and z>93. and z<107.4 and y>11.8:
                actual="climb" if latched else "land"
            break
        if p.position.y<2. or p.position.z<91.:break
    clear()
    if trace:print("AIM ",yaw," ",delay," ",jump_at," ",outlet," ",hit," ",p.position," ",actual)
    return actual
func _test()->void:
    await boot()
    var soft:=0
    var latch:=0
    for j in 13:
        var yaw:=.425+j*.029
        var good:=[]
        for reach in [4,12,19]:
            var res:=await glide_to_paper(yaw,reach)
            if res!="":good.append([reach,res])
            if j in [0,1]:
                check(res=="","Over-east misses the quay: %.3f @%d"%[yaw,reach])
            elif j>=4 and j<=11:
                check(res!="","Reach silk stand: %.3f @%d"%[yaw,reach])
                if res=="land":soft+=1
                if res=="climb":latch+=1
        print("AIMED ",yaw," ",good)
    check(soft>=3 and latch>=3,"Support both direct touchdown and manual hang without forced paths")
    print("MARKET_PORCELAIN_WIND ",total-failures,"/",total)
    quit(1 if failures else 0)
