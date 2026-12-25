extends "res://tests/v64_market_dock.gd"
const LOFT:=[[134.28,-78.,4.11,7.14],[142.42,-78.,4.11,0.,0.,0.,5.40],[142.52,-72.2,5.89,0,5.61],[138.4,-72.18,7.5,0.,4.13]]
const WESTERN_STREET:=[[129.31,-66.54,0.],[134.72,-66.51,0.]]
const RETURN_FLIGHT:=[[139.,-21.,27.28,12.9,8.7],[139.,-37.,24.98,12.36],[97.,-80.,14.65,54.71,7.6,3.45],[96.,-81.,14.65]]
const WILL_CALL:=[[142.42,-75.06,4.11]]
const STAIR:=[[134.72,-70.42,1.77,0.,5.29],[134.72,-72.88,3.74,0.,4.51],[134.72,-75.32,4.11,1.98]]
const UPTOWN:=[[151.4,-72.1,9.8,11.26,7.55],[153.7,-56.72,11.7,13.81,9.87]]
const SHAFT:=[[154.,-47.39,21.27,0.,4.66],[154.,-38.25,22.55,9.18,7.88]]
func catch_edge()->bool:
    p.yaw=0.
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(148)
    check(p.glide.active and p.glide.hovering,"Hold still over the kiln")
    if trace:print("UP ",p.position)
    await photo("410-vent")
    if "retry" in OS.get_cmdline_user_args():
        key(KEY_W,true)
        await tick(71)
        clear()
        await tick(69)
        check(p.is_on_floor() and absf(p.position.y-11.70)<.06 and p.position.z<53.7,"Miss onto the working floor, not the quay")
        if failures:return false
        if not await run_legs([[154.,-56.65,11.7]],"Walk to the same vent"):return false
        p.yaw=0.
        p.aim.rotation.y=p.yaw
        key(KEY_SPACE,true)
        await tick(148)
        check(p.glide.active and p.glide.hovering,"Retry the wind without relocation")
    key(KEY_W,true);key(KEY_E,true)
    var hung:=false
    var landed:=false
    for i in 150:
        await tick(1)
        if trace and i%4==0:print("KILN ",i," ",p.position," ",p.state)
        if p.state=="hang" and not hung:
            hung=true
            clear()
            await tick(6)
            key(KEY_SPACE,true)
            await tick(3)
            key(KEY_SPACE,false)
        if p.is_on_floor() and p.position.y>19.85:
            landed=true
            break
    clear()
    await tick(23)
    check(hung and landed,"Cling to the flue screen")
    return landed
func walk_from_market(check_pin:bool)->bool:
    var counter:=Vector3(134.72,0.,66.51)
    var letter:Vector3=w.anchors.echo_2
    if check_pin:
        var job:int=s.nav.current_task()
        var nearest:Dictionary=s.nav.advise("echo_2")
        check(nearest.via==counter and nearest.via_name=="晒盐行北门","Closer loft from the square")
        var point:=Vector3(127.42,0.,35.771)
        s.nav.focus("@pin",point)
        check(s.nav.custom==point and s.nav.current()=="@pin" and s.nav.title("@pin")=="自由标记","Manual point stays manual")
        s.nav.focus("echo_2",letter)
        s.nav.pin_access()
        check(s.nav.override=="@via" and s.nav.custom==counter and s.nav.current_task()==job,"Doorway does not change the mission")
    if not await run_legs(THROUGH_MARKET.slice(0,7)+[[103.,.86,0.],[129.12,0.,0.]],"Approach from the saltern"):return false
    if check_pin:
        # The north road became closer on the bridge. Never move a chosen pin.
        check(s.nav.current()=="@via" and s.nav.custom==counter and s.nav.title("@via")=="晒盐行北门","Keep the chosen door across the central bridge")
        s.nav.focus("echo_2",letter)
        var north:Dictionary=s.nav.advise("echo_2")
        check(north.via_name=="盐窑坡" and north.via==Vector3(171,0,-27),"Closer northern ramp at street level")
    if not await run_legs([[129.33,-10.5,0.],WESTERN_STREET[0]],"South along the saltern"):return false
    if check_pin:
        s.nav.pin_access()
        check(s.nav.current()=="@via" and s.nav.custom==counter,"Nearest actual doorway by the scales")
    if not await run_legs([WESTERN_STREET[1]],"Across to the north door"):return false
    if check_pin:
        check(s.nav.current()=="echo_2" and s.nav.current_position("echo_2")==letter,"Approach releases to the original letter")
    return true

func salthall()->void:
    if not await start_story():return
    var args:=OS.get_cmdline_user_args()
    if "well" in args:
        await start(Vector3(154,11.7,56.65),Vector3.FORWARD)
    else:
        if "ground" in args:
            if "local" in args:await start(Vector3(134.72,0.,66.52),Vector3.BACK)
            elif not await walk_from_market("compass" in args):return
            await angle(134.72,-76.)
            await photo("310-scale")
            if not await run_legs(STAIR,"Up the scale"):return
            await angle(142.,-75.08)
            await photo("320-room")
            if not await run_legs(WILL_CALL+LOFT.slice(2),"Go around the roller"):return
            check(actions.get("滑铲",0)==0,"No slide required on the north side of the works")
        else:
            if "local" in args:await start(Vector3(125.72,4.85,78),Vector3.RIGHT)
            elif not await run_legs(SOUTH+[[108.46,-8.,0.],[109.25,-14.,0.]]+FIRST+UPPER.slice(0,5),"From the water to the freight window"):return
            await angle(134.,-78.)
            await photo("330-dock")
            var already:int=actions.get("滑铲",0)
            if "chain" in args:
                if not await run_legs([[142.45,-78.,4.11,15.24,0.,0.,5.4]]+LOFT.slice(2),"Freight jump straight into a slide"):return
            else:
                if not await run_legs(LOFT.slice(0,1),"Up from the salt pontoon"):return
                await angle(142.,-78.)
                await photo("340-squeeze")
                if not await run_legs(LOFT.slice(1),"Through the press"):return
            check(actions.get("滑铲",0)>already,"Under the salt press")
        await angle(149.,-72.)
        await photo("350-roof")
        if not await run_legs(UPTOWN.slice(0,1),"Across the brine"):return
        await angle(154.,-56.)
        await photo("360-works")
        if not await run_legs(UPTOWN.slice(1),"Toward the mill"):return
    if not await catch_edge():return
    if not await run_legs(SHAFT+ROUTE.ROUTES.lighthouse.slice(12),"Last jumps"):return
    await tick(18)
    check(s._nearest(p.position)=="echo_2","Reach the real letter")
    await tap(KEY_E)
    check(s.flow=="dialog" and int(s.found_mail[0])&4,"The third letter")
    await tap(KEY_ESCAPE)
    await tick(20)
    if "answer" in args:
        await letter_board()
        return
    if not "return" in args:return
    if not await run_legs(RETURN_FLIGHT,"Return over the water"):return
    await tick(24)
    check(s._nearest(p.position)=="optional2_a","Back at the umbrella")
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(16)
    check((int(s.marks[0][2])&5)==1 and int(s.found_mail[0])&4 and int(s.marks[0][0])==0,"Both deliveries held, no mainline skipped")
    if "delivery" in args:
        if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Keep going across the weaving lofts"):return
        await tap(KEY_E)
        if s.flow=="dialog":await tap(KEY_ESCAPE)
        await tick(22)
        check(int(s.marks[0][2])&4 and int(s.found_mail[0])&4,"Hand over the repaired umbrella in person")
func _test()->void:
    await salthall()
    print("MARKET_SALTHALL ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
func letter_board()->bool:
    var signal_star=w.find_child("GuoHomeStar",true,false)
    check(is_instance_valid(signal_star),"A real star plate exists")
    if not is_instance_valid(signal_star):return false
    check(not signal_star.visible and (int(s.thanked_mail[0])&4)==0,"Reading is not delivering")
    if shoot:
        p.pitch=.24
        await angle(157.,-15.)
        await photo("510-before")
        p.pitch=-.12
    if not await run_legs([[76.5,15.,0.,80.,0.,13.95]],"Down to the counting house"):return false
    await tick(18)
    check(s._nearest(p.position)=="local2","Arrive beside Guo")
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(32)
    check(signal_star.visible and (int(s.thanked_mail[0])&4)!=0,"Only the clerk's answer fills the final star")
    if shoot and "inspect" in OS.get_cmdline_user_args():
        # Visual probe only after completing the run and answering Guo.
        await start(w.anchors.echo_2,Vector3.RIGHT)
        await angle(157.,-15.)
        p.pitch=.24
        await tick(14)
        await photo("520-after")
    return true
