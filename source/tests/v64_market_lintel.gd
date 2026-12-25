extends "res://tests/v64_market_walk.gd"
## Optional cargo-window envelope. Count real, grounded centre-lane entries
## and show the edges at which a player needs to fold the wing sooner.
func flight(depth:float,fold:float,degrees:float)->bool:
    var facing:=Vector3.LEFT.rotated(Vector3.UP,deg_to_rad(degrees))
    await start(Vector3(125.72,4.85,78),facing)
    p.yaw=atan2(-facing.x,-facing.z)
    key(KEY_W,true)
    key(KEY_SHIFT,true)
    var crossed:=false
    var took_off:=false
    var opened:=false
    for f in 145:
        var at:Vector3=p.position
        if not took_off and at.x<122.8+depth and p.is_on_floor():
            took_off=true
            key(KEY_SPACE,true)
        if p.glide.active:opened=true
        if at.x<115.12+fold:key(KEY_SPACE,false)
        if at.x<115.16 and at.x>114.57 and at.y>4.27 and at.y<5.56 and at.z>76.32 and at.z<79.68:crossed=true
        if took_off and f>44 and p.is_on_floor():
            clear()
            await tick(22)
            var finish:Vector3=p.position
            return crossed and opened and finish.x>109.15 and finish.x<114.72 and p.is_on_floor() and absf(finish.y-4.34)<.13
        if at.y<3.7 or at.x<108.6:break
        await physics_frame
    clear()
    return false
func _test()->void:
    await boot()
    var complete:=0
    var count:=0
    for depth in [.12,.54,.99,1.42]:
        for angle in [0.,-6.,6.,-11.,11.]:
            var band:=[]
            for fold in [1.8,2.4,2.75,3.,3.35,3.7,4.1,4.45]:
                var landed:bool=await flight(depth,fold,angle)
                if landed:
                    band.append(fold)
                    complete+=1
                count+=1
            print("FOLD depth ",depth," yaw ",angle," m ",band)
            if depth in [.54,.99] and absf(angle)<6.5:
                check(band.size()>=2,"Repeatable opening at %.2f / %d"%[depth,angle])
    print("MARKET_FOLD ",complete,"/",count," deliberate edge probes; required ",total-failures,"/",total)
    quit(1 if failures else 0)
