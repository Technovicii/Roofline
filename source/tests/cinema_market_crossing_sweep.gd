extends "res://tests/v64_pilot.gd"
## All travel from the street entrance to the roof and back uses gameplay keys.
## Independent cases reset only at the start on street level under the wall.
var trace:bool="trace" in args
var frame_no:=0
var leg:=0
var lead2:=4
var deviation:=.0
func _initialize()->void:
    run.call_deferred()
func trace_step(frame:int)->void:
    if trace and frame%4==0: print("STEP ",leg," ",frame," ",p.position," ",p.state," v=",p.velocity.snapped(Vector3(.1,.1,.1))," g=",p.is_on_floor())
func face(direction:Vector3)->void:
    var yaw:=atan2(-direction.x,-direction.z)
    for k in 88:
        if await turn(yaw,8.5):return
        await ticks(1)
func walk(at:Vector3,stand:float=.19)->bool:
    var start:Vector3=p.position
    var d:Vector3=(at-start);d.y=0.;d=d.normalized()
    await face(d)
    key(KEY_W)
    for k in 380:
        await ticks(1)
        trace_step(k)
        if (at-p.position).dot(d)<stand:break
    release()
    await ticks(17)
    return p.position.distance_to(at)<.62 and p.is_on_floor()
func leap(direction:Vector3,level:float,lead:int=0,steer:Vector3=Vector3.ZERO)->bool:
    leg+=1
    await face(direction)
    key(KEY_W)
    if lead>0:await ticks(lead)
    key(KEY_SPACE)
    await ticks(2)
    key(KEY_SPACE,false)
    if leg!=2:key(KEY_E)
    var latched:=false
    var stopped:=false
    for k in 142:
        await ticks(1)
        if steer!=Vector3.ZERO and k>10 and not latched:
            await turn(atan2(-steer.x,-steer.z),6.)
        trace_step(k)
        if p.state=="hang" and not latched:
            latched=true
            release()
            print("HANG ",leg," ",p.position," lip=",p._lip)
            await ticks(9)
            key(KEY_SPACE)
            await ticks(3)
            key(KEY_SPACE,false)
        if p.is_on_floor() and absf(p.position.y-level)<.06 and k>8:
            stopped=true
            break
        if p.is_on_floor() and k>48 and p.state!="climb":break
    release()
    await ticks(20)
    print("CONTACT ",leg," ",p.position," ",p.state," ",record)
    return stopped and p.is_on_floor() and absf(p.position.y-level)<.08
func run()->void:
    await launch_game()
    game.settings.options.quality=3 if "economy" in args else 2
    game.settings._apply("quality")
    if not await visit(0):
        await report("CROSSING")
        return
    var entries:=0
    var ok:=0
    for need in range(1,9):
        for degrees in [-9,-6,-3,0,3,6,9]:
            lead2=need
            deviation=float(degrees)
            leg=0
            entries+=1
            await ready_at(Vector3(-30.40,0.,-16.24),Vector3.FORWARD)
            var active:bool=await travel()
            print("PROBE ",need," ",degrees," ",int(active)," ",p.position)
            if active:ok+=1
    print("MATRIX ",ok,"/",entries)
    check(ok==56,"Full crossing robustness matrix")
    await report("CROSSING")
func travel()->bool:
    if not await walk(Vector3(-29.63,0.,-18.65),.34):return false
    if not await leap(Vector3.LEFT,2.55):return false
    if not await leap(Vector3(1.,0.,-1.31).rotated(Vector3.UP,deg_to_rad(deviation)),4.09,lead2):return false
    return await leap(Vector3(-1.,0.,-.48),6.4,4)
