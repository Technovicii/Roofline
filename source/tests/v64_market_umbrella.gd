extends "res://tests/v64_market_delivery.gd"
## A player outing from courtyard to the umbrella repairman, across the
## workshops, to the canteen child. Ordinary inputs, without resets.
const SOUTH:=[[11,-12,0],[11,-14.25,0],[18.81,-14.25,0],[27.76,-13.43,0],[32.36,-12,0],[43.82,-12,0],[67.51,-11.59,0],[88,-8,0],[96,-8,0]]
const THREAD:=[[78,-77,12.05,11.77,6.9],[78,-98.9,11.92],[54,-99,9.6,18.17,0,2.83],[33,-99,11.1,12.78,10.8,0,18.76],[14,-98,8.5,13.63],[10.4,-96,8.5],[-10,-88,6.91,19.33,7.3,1.97],[-12,-83,6.91]]
const RACKS:=[[52,-71.83,0],[40.79,-71.83,1.38,0,3.77],[37,-71.83,3.31,0,4.18],[33.86,-71.83,5.28,0,4.08],[30.4,-71.83,7.31,0,4.08],[30.4,-81.7,8.5,0,9.87],[33,-92.78,9.17,8.11,6.78],[33,-99,11.1,0,6.22]]
func angle(x:float,n:float)->void:
    var dir:=Vector3(x,0,-n)-Vector3(p.position)
    p.yaw=atan2(-dir.x,-dir.z)
    p.aim.rotation.y=p.yaw
    await tick(27)
func round_trip()->void:
    if not await start_story():return
    var rack:bool="racks" in OS.get_cmdline_user_args()
    var upper:bool="upper" in OS.get_cmdline_user_args()
    if not await run_legs(SOUTH.slice(0,1),"Umbrella maker"):return
    if not await visit("optional_npc2"):return
    await tap(KEY_ENTER)
    await tick(15)
    check(int(s.marks[0][2])&8,"Accepted the umbrella")
    await angle(96,-10)
    await photo("010-south")
    if not await run_legs(SOUTH.slice(1),"East to papermakers"):return
    await angle(96,-81)
    await photo("020-hill")
    if not await run_legs(ROUTE.ROUTES.paper.slice(1),"Parasol roof"):return
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(12)
    check(int(s.marks[0][2])&1,"Took the red umbrella")
    await angle(-62,-104)
    await photo("030-scan")
    if rack:
        if not await run_legs(PARASOL_EXIT.slice(0,2)+RACKS+THREAD.slice(4),"Regain the roof via the loom counter"):return
    elif upper:
        if not await run_legs(THREAD.slice(0,3),"Glide across weaving roofs"):return
        await photo("035-weave")
        if not await run_legs(THREAD.slice(3),"Slide and transfer"):return
        check(actions.get("滑铲",0)>0,"Threaded the loom")
    else:
        if not await run_legs(PARASOL_EXIT.slice(0,2),"Safer street"):return
        await angle(-12,-69)
        await photo("040-street")
        if not await run_legs(PARASOL_EXIT.slice(2),"Find the warehouse"):return
        await angle(-12,-83)
        await photo("050-climb")
        if not await run_legs([ROUTE.ROUTES.dinner[1]],"Climb alley"):return
    await angle(-62,-83)
    await photo("060-roofline")
    if not await run_legs(ROUTE.ROUTES.dinner.slice(2,7),"Warehouse"):return
    await angle(-62,-145)
    await photo("070-spring")
    if not await run_legs(ROUTE.ROUTES.dinner.slice(7),"Canteen"):return
    await tap(KEY_E)
    check(int(s.marks[0][2])&4,"Open umbrella on the roof")
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    var lid=w.find_child("Lit_2_Lid",true,false)
    var lens=w.find_child("ReplyHalo",true,false)
    check(is_instance_valid(lid) and lid.visible,"Reply visible across the lane")
    if is_instance_valid(lens):
        var times:=0
        var previous:=false
        for f in 180:
            await tick(1)
            if lens.visible and not previous:times+=1
            previous=lens.visible
            if f==33 and shoot:await photo("075-reply")
        check(times==2 and not lens.visible,"Two reflections and no repeat")
    await tick(21)
    print("DELIVERY upper=",upper," racks=",rack," stored ",s.best[0][2])
    await angle(-70,-148)
    await photo("080-supper")
    if not await run_legs([[-62,-142.7,10.75],[-42.55,-142,0],[-51.3,-134.2,0],[-60,-134,0]],"Say hello"):return
    if not await visit("local1"):return
    check(s.flow=="dialog","Canteen conversation")
    await photo("090-aqi")
func turn_held(goal:float)->void:
    # Never teleport turns or auto-correct velocity. Change target heading
    # at most ~9 times/s and rotate by <=10 degrees per step. In headless
    # mode the OS cannot capture; apply the same mouse delta to yaw there.
    var change:=clampf(angle_difference(p.yaw,goal),-.17453,.17453)
    var px:=roundf(-change/p.sensitivity)
    if is_zero_approx(px):return
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        var mouse:=InputEventMouseMotion.new()
        mouse.screen_relative=Vector2(px,0.)
        mouse.relative=mouse.screen_relative
        Input.parse_input_event(mouse)
        Input.flush_buffered_events()
    else:
        p.yaw=wrapf(p.yaw-px*p.sensitivity,-PI,PI)
        p.aim.rotation.y=p.yaw
func lead(row:Array,k:int)->bool:
    var end:=Vector3(row[0],row[2],-row[1])
    var jump:=float(row[3]) if row.size()>3 else 0.
    var grip:=float(row[4]) if row.size()>4 else 0.
    var fold:=float(row[5]) if row.size()>5 else 0.
    var slide:=float(row[6]) if row.size()>6 else 0.
    var d:Vector3=(end-p.position)*Vector3(1.,0.,1.)
    d=d.normalized()
    var jumping:=false
    var lock:=0
    var hanging:=0
    key(KEY_W,true)
    if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
    var desired:float=p.yaw
    for f in 360:
        var horizontal:Vector3=(end-p.position)*Vector3(1.,0.,1.)
        var left:=horizontal.dot(d)
        if left>1.45 and f%7==0:
            desired=atan2(-horizontal.x,-horizontal.z)
        turn_held(desired)
        if trace and f%7==0:print("leg ",k,".",f," ",p.position," ",p.velocity," ",p.state," d=",left)
        if left<1.12 and left> -2.8 and p.is_on_floor() and absf(end.y-p.position.y)<.29:
            print("SEAM ",k," ",p.position," ",p.state," ",Engine.get_physics_frames())
            return true
        if left< -2.9 or p.position.y< -2.9:break
        if not jumping and p.is_on_floor() and jump>0 and left<jump:
            jumping=true
            lock=3
        if p.state=="hang":
            hanging+=1
            fold=0.
            if hanging%9==0:lock=2
        else:hanging=0
        if jumping and lock<0 and p.is_on_floor():fold=0.
        key(KEY_E,grip>0 and left<grip and p.state not in ["hang","climb","vault"])
        key(KEY_C,slide>0 and left<slide and left>slide-4.9)
        key(KEY_SPACE,lock>0 or (jumping and fold>0 and left>fold))
        lock-=1
        await tick(1)
    return false
func _test()->void:
    await round_trip()
    print("MARKET_UMBRELLA ",total-failures,"/",total)
    quit(1 if failures else 0)
