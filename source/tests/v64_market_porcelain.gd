extends "res://tests/v64_market_salthall.gd"
## Start a real fresh story. All travel is by normal movement inputs.
## Surface coordinates use metres east, north, height, then timing marks.
## No route, waypoint, player override or timer is added to the game.
const HILL:=[[134.91,-146.386,4.47],[134.86,-141.636,6.11,0.,5.15],[134.8,-139.39,7.8,0.,3.21],[140.29,-139.67,9.61,0.,5.6],[140.26,-155.41,13.66],[135.6,-155.51,13.66]]
const BELLS:=[[133.063,-155.31,13.66],[132.65,-139.73,15.57,10.14,7.46],[128.46,-139.73,17.4,0.,6.7],[125.48,-139.73,19.31,0.,5.02]]
const WEST:=[[127.26,-146.18,4.47],[124.56,-146.18,6.38,0.,5.72],[121.83,-146.18,8.65,2.51,4.58]]
const SALT:=[[135.62,-102.4,7.5,49.1,7.4,4.1]]
const TO_LIFT:=[[103.,.86,0.],[129.12,0.,0.],[129.33,-10.5,0.],[129.17,-66.53,0.],[129.27,-109.03,0.],[146.32,-109.03,0.],[146.11,-146.31,0.]]
const VIA_BAZAAR:=[[4.56,-15.,0.],[4.56,-43.86,0.],[8.74,-46.35,0.],[9.14,-49.48,0.],[9.23,-66.15,0.],[0.,-67.24,0.],[0.,-134.21,0.],[64.9,-134.21,0.],[125.53,-134.44,0.],[125.45,-157.58,0.],[134.93,-157.35,0.]]
const ACROSS:=[[150.76,-102.,9.25,11.81,7.85],[152.7,-96.42,9.25],[152.,-76.96,9.80,15.25,9.4,3.11]]
const TO_PIER:=[[101.14,-105.42,13.84,40.96,9.14,1.83],[100.12,-97.81,11.92]]
const SOFT_TOUCHDOWN:=[[102.46,-103.87,11.92,40.696,0.,1.883]]
const FAR_KILNS:=[[40.37,-166.83,11.1],[53.67,-166.79,8.6,12.01],[72.54,-166.9,6.65,13.021],[92.07,-166.41,8.4,14.03,9.99],[109.71,-166.68,9.10,12.82,8.96],[126.41,-166.71,11.40,11.78,7.01],[131.55,-165.17,11.4],[134.53,-155.79,13.66,6.79,5.64]]
const VIA_GLAZER:=[[125.47,-146.42,0.],[146.10,-146.43,0.]]
const SOUTH_LOOKOUT:=[[0.,-140.,0.],[0.,-161.,7.45],[-4.,-161.44,7.45],[14.,-161.7,8.65,13.03,8.36,1.3],[14.,-170.,8.65],[30.,-170.,11.1,11.31,7.72],[29.,-171.,11.1]]
func enter_wind(fold_after:int)->bool:
    p.yaw=PI*.5
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(154)
    check(p.glide.hovering,"Catch the south kiln's existing thermal")
    if not p.glide.hovering:return false
    key(KEY_W,true)
    var made:=false
    for i in 152:
        if i==fold_after:key(KEY_SPACE,false)
        await tick(1)
        if p.is_on_floor():
            made=p.position.y>4.32
            break
    clear()
    await tick(21)
    return made and p.is_on_floor() and absf(p.position.y-4.47)<.1
func carry()->void:
    var args:=OS.get_cmdline_user_args()
    if not await start_story():return
    var pot=w.find_child("Rotor_PotterLever",true,false)
    check(pot!=null,"Working wheel imported")
    if not pot:return
    if not s.reduce_motion() and not game._graphics_economy:
        var old_angle:float=pot.rotation.z
        await tick(43)
        check(absf(wrapf(pot.rotation.z-old_angle,-PI,PI))>.06,"Treadle is turning")
    if "vista" in args:
        if not await run_legs(VIA_BAZAAR.slice(0,7)+SOUTH_LOOKOUT,"From the gate to the old kiln view"):return
        await tick(19)
        check(s._nearest(p.position)=="market_vista_1","At the old south vista")
        await tap(KEY_E)
        await tick(18)
        check(s.flow=="viewfinder" and (int(s.observations[0])&2),"Record the south view")
        await tap(KEY_ESCAPE)
        await tick(27)
        if not await run_legs(FAR_KILNS,"The six old southern roofs still feed the upper furnace"):return
    else:
        if "cross" in args or "street" in args:
            if "street" in args:
                if not await run_legs(VIA_BAZAAR.slice(0,10)+VIA_GLAZER,"Take the open passage below the wheel"):return
            elif not await run_legs(THROUGH_MARKET.slice(0,7)+TO_LIFT,"Follow the eastern coast"):return
            if "early" in args:
                var initial:bool=await enter_wind(29)
                check(not initial and p.is_on_floor() and p.position.y<.16 and p.position.x<143.,"Fold early: recover on the covered street")
                if failures:return
                if not await run_legs([[146.04,-146.34,0.]],"Back outside without reset"):return
            var made:=await enter_wind(180)
            check(made,"Through the potter's open side to the second floor")
            if not made:return
            if "exit" in args:
                if not await run_legs(WEST,"West exit into the previous brickworks"):return
                check(s.flow=="play" and int(s.marks[0][0])==0,"No forced interactions at the workshop")
                return
        elif not await run_legs(VIA_BAZAAR,"Along the south bank"):return
        if not await run_legs(HILL,"From the wheel to the furnace"):return
    if "slip" in args:
        if not await run_legs(BELLS.slice(0,1),"Set up at the narrow crossing"):return
        p.yaw=0.
        p.aim.rotation.y=p.yaw
        key(KEY_W,true)
        if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
        var airborne:=false
        var leaped:=false
        for i in 180:
            if not leaped and p.position.z<149.89 and p.is_on_floor():
                leaped=true
                key(KEY_SPACE,true)
            await tick(1)
            if not p.is_on_floor():
                airborne=true
                key(KEY_SPACE,false)
            if airborne and p.is_on_floor():break
        clear()
        await tick(19)
        if trace:print("RECOVERED ",p.position)
        check(leaped and p.is_on_floor() and p.position.y>5.8 and p.position.y<8.,"Missing the grip lands in the loft, not a forced reset")
        if failures:return
        if p.position.y<7.:
            if not await run_legs(HILL.slice(2,3),"Out of the tray"):return
        if not await run_legs(HILL.slice(3),"Back to the kiln on foot"):return
    if "diagonal" in args:
        var across:=SOFT_TOUCHDOWN if "soft" in args else TO_PIER
        if not await run_legs(BELLS+across,"Across the atrium, over the diagonal"):return
        if not await run_legs(UPPER.slice(10),"Walk back to the umbrella stand"):return
        await tick(21)
        check(s._nearest(p.position)=="optional2_a","Reach the umbrella without dropping to the street")
        await tap(KEY_E)
        if s.flow=="dialog":await tap(KEY_ESCAPE)
        await tick(16)
        check((int(s.marks[0][2])&5)==1 and int(s.marks[0][0])==0,"Collected the umbrella independently")
        if "delivery" in args:
            if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Take it across the weaving lofts"):return
            await tap(KEY_E)
            if s.flow=="dialog":await tap(KEY_ESCAPE)
            await tick(22)
            check(int(s.marks[0][2])&4,"Umbrella delivered")
        return
    if not await run_legs(SALT+ACROSS,"Across the water to the saltworks"):return
    if not await run_legs(UPTOWN.slice(1),"Above the east coast"):return
    if not await catch_edge():return
    if not await run_legs(SHAFT+ROUTE.ROUTES.lighthouse.slice(12),"Old kiln to sheaf"):return
    await tick(18)
    check(s._nearest(p.position)=="echo_2","From the southern doorway to the east island light")
    await tap(KEY_E)
    check(s.flow=="dialog" and int(s.found_mail[0])&4,"A real letter, no scripted progression")
    await tap(KEY_ESCAPE)
    await tick(20)
func _test()->void:
    await carry()
    print("MARKET_PORCELAIN ",total-failures,"/",total)
    quit(1 if failures else 0)
