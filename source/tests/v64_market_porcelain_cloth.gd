extends "res://tests/v64_market_walk.gd"
## Interpolate each endpoint crossing the two decorative frames. These
## poles are not invisible collision helpers: avoid a visual fabric strike
## without changing glide controls, arm reach, or the landing tolerance.
var changed:=0
var passed:=0
var low:=1000.
var high:=0.
var max_height:=0.
var previous:=[]
func inspect_wing()->void:
    var wing=p.glide.wing
    if wing==null or not wing.visible or wing._tips.size()<2:
        previous.clear()
        return
    var now:=[]
    for i in 2:
        var tip:Vector3=wing._tips[i].to_global(Vector3(wing.TIP.x*(-1. if i==0 else 1.),wing.TIP.y,wing.TIP.z))
        now.append(tip)
        if previous.size()<2:continue
        var last:Vector3=previous[i]
        for x in [141.91,141.42]:
            if last.x<x or tip.x>=x:continue
            var cross:=last.lerp(tip,(last.x-x)/(last.x-tip.x))
            if cross.y<4.33:continue
            low=minf(low,cross.z)
            high=maxf(high,cross.z)
            max_height=maxf(max_height,cross.y)
            if x>141.86:
                if cross.z<142.12:changed+=1
            else:
                if cross.z<142.51 or cross.z>150.58:changed+=1
            if cross.y>7.34:changed+=1
            passed+=1
            if trace:print("RIM ",i," ",cross," / ",p.position," ",wing._span)
    previous=now
func _test()->void:
    await boot()
    for j in [-2,-1,0,1,2]:
        for side in [-1,0,1]:
            for shift in [-1,1]:
                var count_before:=passed
                previous.clear()
                await start(Vector3(146.21+.57*shift,0.,146.33+.87*side),Vector3.LEFT)
                p.yaw=PI*.5+.045*j
                p.aim.rotation.y=p.yaw
                key(KEY_SPACE,true)
                await tick(154)
                check(p.glide.hovering,"Catch the vent")
                key(KEY_W,true)
                for i in 139:
                    await tick(1)
                    inspect_wing()
                    if p.is_on_floor():break
                clear()
                # Cloth continues to fold for several frames after foot contact.
                for frame in 23:
                    await tick(1)
                    inspect_wing()
                check(passed-count_before>=2,"At least two plane crossings sampled on this pass")
                check(p.is_on_floor() and absf(p.position.y-4.47)<.1,"Loft through aperture "+str([j,side,shift]))
        print("VENT_CURVE ",j," tips ",passed," north ",low," south ",high," high ",max_height," clipped ",changed)
    check(passed>=60,"Live wing edges sampled at the opening")
    check(changed==0,"Clear the beam, sign and edge stanchions")
    print("MARKET_POTTERY_WINGS ",total-failures,"/",total)
    quit(1 if failures else 0)
