extends "res://tests/v64_market_dock.gd"
## Wind window: stand on actual stone, let the vent carry you, then turn.
## The narrow and late probes indicate the limits; the middle must work.
func lift_once(offset:float,deviation:float,delay:int)->bool:
    await start(Vector3(154.+offset,11.7,56.65),Vector3.FORWARD)
    key(KEY_SPACE,true)
    await tick(150)
    if not p.glide.hovering:return false
    p.yaw=deg_to_rad(deviation)
    p.aim.rotation.y=p.yaw
    key(KEY_W,true)
    var hung:=false
    var landed:=false
    for i in 155:
        if i==delay:key(KEY_E,true)
        await tick(1)
        if p.state=="hang" and not hung:
            hung=true
            clear()
            await tick(7)
            key(KEY_SPACE,true)
            await tick(3)
            key(KEY_SPACE,false)
        if p.is_on_floor():
            landed=p.position.y>19.84
            break
    clear()
    await tick(6)
    return hung and landed and p.is_on_floor()
func _test()->void:
    if not await start_story():
        quit(1)
        return
    var valid:=0
    var trials:=0
    var middle:=0
    var target:=0
    for offset in [-.811,0.,.811]:
        for deviation in [-19.,-10.,0.,10.,19.]:
            var hits:=[]
            for delay in [0,45,65,78,89]:
                var made:=await lift_once(offset,deviation,delay)
                trials+=1
                if made:
                    hits.append(delay)
                    valid+=1
                if absf(deviation)<11. and delay<70:
                    target+=1
                    if made:middle+=1
            print("UPWELL ",offset," ",deviation," ",hits)
    print("SALT_WELL ",valid,"/",trials," Core ",middle,"/",target)
    check(middle==target,"Grip from either side with or without early input")
    print("MARKET_SALT_WELL ",total-failures,"/",total)
    quit(1 if failures else 0)
