extends "res://tests/v64_market_orchard.gd"
const STAND:=Vector3(-173.21,0.0,-65.632)
const WEST:=[[-176.87,64.81,0.],[-176.9,22.38,0.],[-166.,22.94,0.],[-166.,42.,6.6],[-166.,56.,8.7,12.16,8.41],[-166.,74.,9.5,13.167,8.45],[-163.35,70.45,9.5]]
const ARCH:=[[-162.,74.,9.5],[-149.,74.,11.75],[-142.,74.,11.75],[-142.,61.,9.25,9.27],[-139.,47.6,8.8,9.42]]
const PORTAGE:=[[-163.5,58.43,8.7,9.72],[-141.67,58.4,9.25,6.72],[-139.,47.6,8.8,9.42]]
const STEPS:=[[-157.28,47.6,0.],[-157.28,64.43,0.],[-173.21,65.632,0.]]
const EAST_IN:=[[-157.28,64.42,0.],[-157.43,39.76,0.],[-148.66,39.64,0.],[-148.32,9.25,0.],[-137.,9.1,0.],[-137.,31.,6.05],[-139.,47.6,8.8,11.62,7.76]]
const RETURN:=[[-142.,61.,9.25,11.11,6.21],[-143.,58.,9.25],[-164.71,58.19,8.7,7.71],[-164.,71.,9.5,11.22,7.51],[-163.35,70.45,9.5]]
const POST:=[[-178.,62.1,0.],[-173.21,65.632,0.]]
const WINDBELL:=[[-157.61,64.48,0.],[-147.5,65.65,0.],[-134.,65.76,0.],[-134.,60.,0.]]
func ride_well()->bool:
    if not await run_legs(WINDBELL,"Along the brook"):return false
    p.yaw=PI*.5
    p.aim.rotation.y=p.yaw
    key(KEY_SPACE,true)
    await tick(137)
    check(p.glide.active and shuttle.instrument().is_empty(),"Thermal instrument has priority")
    await photo("101-b-thermal")
    key(KEY_W,true)
    key(KEY_E,true)
    var latched:=false
    var rose:=false
    for i in 154:
        await tick(1)
        if trace and i%8==0:print("WELL ",i," ",p.position," ",p.state)
        if p.position.x< -136.2 and p.position.y>6:rose=true
        if p.state=="hang":
            latched=true
            key(KEY_E,false)
            key(KEY_SPACE,false)
            await tick(7)
            key(KEY_SPACE,true)
            await tick(3)
            key(KEY_SPACE,false)
        if p.position.x< -141.5 and p.is_on_floor() and p.position.y>9.:
            clear()
            await tick(19)
            check(rose and latched,"Catch the tea house cornice")
            return await run_legs([[-139.,47.6,8.8,9.42]],"Leap back to the shuttle")
    clear()
    check(false,"Meet the west eave above the vent")
    return false

# The default run really collects the valve and opens the bridge. Isolated
# state fixtures are confined to -- guards/local so replays have no progression side effects.
var shuttle
func check_lit(value:int)->void:
    check(shuttle.touched==value,"Loom state %d"%value)
    for i in 2:
        var parts:Array=shuttle.pegs[i]
        check(parts.size()==2 and parts[0].visible==bool(value&(1<<i)) and parts[1].visible==bool(value&(1<<i)),"Counter and reel %d agree"%i)
func pulse()->bool:
    await tick(22)
    var tag:String=s._nearest(p.position)
    check(tag=="market_loom","Reachable with ordinary E: "+tag)
    if tag!="market_loom":return false
    await tap(KEY_E)
    await tick(11)
    return true
func sail(rows:Array,info:String)->bool:
    if not "sail" in OS.get_cmdline_user_args():return await run_legs(rows,info)
    for k in rows.size():
        var ok:=await lead(rows[k],k)
        check(ok,"%s %d"%[info,k])
        if not ok:
            clear()
            return false
    return true
func run_round(east:bool)->void:
    if shoot:
        await angle(-173.85 if east else -173.31,66.8)
        await photo("100-desktop-"+str(east))
    if not await pulse():return
    check(shuttle.active and not shuttle.touched and s.flow=="play","No popup when starting")
    await photo("101-arm-"+str(east))
    if east and "wind" in OS.get_cmdline_user_args():
        if not await ride_well():return
    elif not await sail(EAST_IN if east else WEST,"First spindle"):return
    check_lit(2 if east else 1)
    if shoot and not "sail" in OS.get_cmdline_user_args():
        await angle(-135.84 if east else -162.19,51.44 if east else 66.83)
        await photo("102-spindle-"+str(east))
    var cross:Array=RETURN if east else (PORTAGE if "portage" in OS.get_cmdline_user_args() else ARCH)
    if not await sail(cross,"Crossover"):return
    check_lit(3)
    if shoot and not "sail" in OS.get_cmdline_user_args():
        await angle(-162.19 if east else -135.84,66.83 if east else 51.44)
        await photo("103-cross-"+str(east))
    if not await sail(POST if east else STEPS,"Bring it home"):return
    if "sail" in OS.get_cmdline_user_args():
        clear()
        await tick(18)
    check(p.position.distance_to(STAND)<1.44,"Returned to the shuttle bench")
    if not await pulse():return
    check(shuttle.recent>0 and not shuttle.active and shuttle.best[int(east)]>0,"Personal time for this detour")
    print("SHUTTLE ",east," ",shuttle.recent)
func guards()->void:
    if not await start_story():return
    shuttle=w.get_meta("v64_loom")
    await start(STAND,Vector3.FORWARD)
    await tick(42)
    check(shuttle.offer(p.position)=="","Visible workshop does not bypass the valve")
    shuttle.use("market_loom")
    check(not shuttle.active,"Action guard")
    s.marks[0][1]=5
    w.apply_results(s.marks[0])
    await tick(41)
    for j in 3:
        if j==0:s.trials.active=1
        if j==1:s._replay_job=2
        if j==2:s.marks[0][2]=1
        shuttle.use("market_loom")
        check(shuttle.offer(p.position)=="" and not shuttle.active,"Priority guard %d"%j)
        s.trials.active=-1
        s._replay_job=-1
        s.marks[0][2]=0
    if not await pulse():return
    check(is_instance_valid(shuttle.crank) and shuttle.crank.visible,"Copper wheel fitted")
    if is_instance_valid(shuttle.crank) and not s.reduce_motion() and not game._graphics_economy:
        check(absf(shuttle.crank.rotation.z-shuttle.crank_home)>.12,"Turning the spindle is physical")
    check(shuttle.instrument().contains("红"),"Corner instrument while on foot")
    await tap(KEY_F2)
    check(shuttle.active and shuttle.instrument().is_empty(),"Clean mode leaves no counter")
    await tap(KEY_F2)
    check(shuttle.active and shuttle.instrument().contains("青"),"Return from clean mode")
    var elapsed:float=shuttle.elapsed
    await tap(KEY_TAB)
    await tick(32)
    check(shuttle.active and shuttle.elapsed-elapsed<.12,"Notebook does not eat the timer")
    await tap(KEY_ESCAPE)
    await tick(22)
    s.trials.active=1
    await tick(4)
    check(not shuttle.active and shuttle.best==[0,0],"No reward when another trial takes over")
    s.trials.active=-1
    if not await pulse():return
    shuttle.elapsed=44.97
    await tick(4)
    check(shuttle.active and shuttle.last_bell,"15-second chime without interrupting play")
    shuttle.elapsed=59.99
    await tick(3)
    check(not shuttle.active and s.flow=="play" and shuttle.best==[0,0],"Timeout keeps exploration")
    if not await pulse():return
    if not await pulse():return
    check(not shuttle.active and s.flow=="play","Explicit cancel at the desk")
    if not await pulse():return
    await tap(KEY_R)
    await tick(35)
    check(not shuttle.active and not shuttle.instrument() and s.flow=="play" and p.position.distance_to(STAND)<1.8,"Manual recovery cancels even at zero distance")
func circuit()->void:
    var args:=OS.get_cmdline_user_args()
    if "guards" in args:
        await guards()
        return
    if "local" in args:
        if not await start_story():return
        s.marks[0][1]=5
        w.apply_results(s.marks[0])
        await start(STAND,Vector3.FORWARD)
        await tick(28)
    else:
        await tour_valve()
        if failures>0:return
        if not await run_legs([[-164.,74.,9.5],[-163.35,70.45,9.5]]+POST,"From the greenhouse"):return
    shuttle=w.get_meta("v64_loom")
    if not "east" in args:await run_round(false)
    if not "west" in args and not failures:await run_round(true)
func _test()->void:
    await circuit()
    print("MARKET_SHUTTLE ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
