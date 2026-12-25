extends "res://tests/v64_market_umbrella.gd"
## The west berth is just 1.48m tall, the accessible eastern arcade is
## 2.55m high. The old bridge remains passable in either direction.
const FIRST:=[[113.18,-14.,0.],[113.18,-27.1,-1.92],[113.18,-44.,-1.92,0.,0.,0.,13.32],[113.35,-54.75,-2.64,9.66,6.8]]
const CROSS:=[[122.65,-54.75,-2.11,7.66,5.3],[125.72,-42.5,-2.99,9.69,6.66],[125.72,-27.,-2.99],[125.72,-9.9,0.],[130.45,-9.9,0.]]
const SOUTH_RUN:=[[113.22,-68.,-.68,9.73,7.22],[108.95,-68.,0.,0.,3.67]]
const BACK:=[[125.78,-10.5,0.],[125.78,-43.15,-2.99],[122.55,-54.92,-2.11,9.45,7.77],[113.39,-54.65,-2.64,7.96,6.87],[113.18,-43.,-1.92,8.95,6.91],[113.18,-26.,-1.92,0.,0.,0.,13.61],[113.18,-14.,0.],[109.1,-14.,0.]]
const UPPER:=[[122.65,-54.75,-2.11,7.66,5.3],[125.62,-65.92,-1.07,8.86,5.45],[125.68,-69.81,.85,0.,4.2],[125.64,-73.59,2.85,0.,4.15],[125.72,-78.,4.85,0.,5.2],[112.71,-78.,4.34,10.84,0.,5.42],[111.26,-83.53,6.34,0.,4.71],[111.03,-86.61,8.34,0.,4.87],[110.31,-89.62,10.38,0.,4.87],[102.77,-96.74,11.92,8.97,7.18],[96.14,-100.14,11.92],[96.,-81.,14.65,13.34,9.69]]
const CROSSLINK:=[[125.78,-10.5,0.],[125.78,-26.1,-2.99],[119.6,-20.43,-2.33,7.85,5.55],[113.18,-19.,-.28,6.33,4.9]]
func missed_transfer()->void:
    await tick(46)
    var last:Vector3=s._stable
    check(last.distance_to(p.position)<2.01 and s._safe_footprint(last),"Dry planks below the street are valid")
    p.yaw=-PI*.5
    key(KEY_W,true)
    var water:=false
    for i in 92:
        await tick(1)
        if p.position.y< -3.719:
            water=true
            break
    clear()
    await tick(78)
    check(water and s.feet_planted() and p.position.distance_to(last)<.19,"Recover on the same skiff")
    check(s.current==0 and not int(s.marks[0][2]) and s.flow=="play","No free handoff after a slip")

func miss_the_window()->void:
    await tick(55)
    var old:Vector3=s._stable
    check(old.distance_to(p.position)<2.015 and s._safe_footprint(old),"Stable at the winding deck")
    p.yaw=PI*.5+.29
    key(KEY_W,true)
    if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
    var opened:=false
    var water:=false
    for i in 230:
        await tick(1)
        if p.position.x<123.64 and not opened:
            opened=true
            key(KEY_SPACE,true)
        if p.position.x<118.:key(KEY_SPACE,false)
        if p.position.y< -3.53:
            water=true
            break
    clear()
    await tick(68)
    check(water and s.feet_planted() and p.position.distance_to(old)<.18,"Too wide: hit the screen, miss the window, recover on the launch deck")
    if failures:return
    check(s.current==0 and not int(s.marks[0][2]),"A missed flight did not take the umbrella")

func low_glance()->bool:
    # Inspect the real following camera while the body is sliding.
    p.yaw=PI
    p.aim.rotation.y=p.yaw
    key(KEY_W,true)
    if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
    var took:=false
    for f in 250:
        await tick(1)
        key(KEY_C,p.position.z>30.62 and p.position.z<37.)
        if not took and p.position.z>=35.16:
            took=true
            check(p.state in ["slide","crouch"],"Shoulder under the bridge")
            await photo("125-slide")
        if p.position.z>42.83:break
    clear()
    await tick(24)
    var valid:bool=p.position.z>43. and p.position.z<45.67 and p.is_on_floor()
    check(valid,"Back to open air")
    return valid
func sweep()->void:
    if not await start_story():return
    var args:=OS.get_cmdline_user_args()
    var ordinary:bool=not "local" in args
    if "link" in args or "back" in args:
        if ordinary:
            if not await run_legs(THROUGH_MARKET.slice(0,7)+[[103.,.86,0.],[129.12,0.,0.],[129.33,-10.5,0.]],"Across the street bridge"):return
        else:await start(Vector3(129.33,0.,10.5),Vector3.LEFT)
        if "link" in args:
            await run_legs(CROSSLINK,"North ferry")
            return
        if not await run_legs(BACK,"Across to the flower loft"):return
    else:
        if ordinary:
            if not await run_legs(SOUTH+[[108.46,-8.,0.],[109.25,-14.,0.]],"From the yard to the quay"):return
        else:await start(Vector3(109.25,0.,14.),Vector3.RIGHT)
        if not await run_legs(FIRST.slice(0,1),"Reed slope"):return
        if shoot:
            await angle(113.74,-31.)
            await photo("110-entrance")
        if not await run_legs(FIRST.slice(1,2),"Descend to the low quay"):return
        if shoot:
            await angle(113.18,-37.)
            await photo("120-overhang")
        if "glance" in args:
            if not await low_glance():return
            if not await run_legs(FIRST.slice(3),"Step onto the salt barge"):return
        elif not await run_legs(FIRST.slice(2),"Under the west apron"):return
        if shoot:
            await angle(122.65,-54.75)
            await photo("130-water")
        if "miss" in args:
            await missed_transfer()
            if failures:return
        if "upper" in args:
            if not await run_legs(UPPER.slice(0,5),"Into the loading yard"):return
            if shoot:
                await angle(111.,-78.)
                await photo("140-window")
            if "spill" in args:
                await miss_the_window()
                if failures:return
            if not await run_legs(UPPER.slice(5,6),"Pass through the opening"):return
            check(actions.get("开翼",0)>0 and p.position.x<114.7 and p.position.z>76.1 and p.position.z<79.9,"Wing, fold, clear the receiving window")
            if shoot and not "glance" in args:
                await angle(111.,-85.)
                await photo("150-deck")
            if not await run_legs(UPPER.slice(6),"Scale the folding frame"):return
            await tick(23)
            check(s._nearest(p.position)=="optional2_a","Find the umbrella shop by water")
            await tap(KEY_E)
            if s.flow=="dialog":await tap(KEY_ESCAPE)
            await tick(24)
            check((int(s.marks[0][2])&5)==1,"Take an actual parcel")
            if "delivery" in args:
                var loads:Node3D=w.find_child("Lit_2_PaperRoute",true,false)
                check(is_instance_valid(loads) and not loads.visible,"The workshop has not reopened")
                if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Bring it downriver"):return
                await tap(KEY_E)
                if s.flow=="dialog":await tap(KEY_ESCAPE)
                await tick(24)
                check((int(s.marks[0][2])&4)!=0 and is_instance_valid(loads) and loads.visible,"Paper shipments resume only after arrival")
        elif not await run_legs(SOUTH_RUN if "south" in args else CROSS,"Between berths"):return
    check(actions.get("滑铲",0)>0,"Slide under a real low deck")
func _test()->void:
    await sweep()
    print("MARKET_DOCK ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
