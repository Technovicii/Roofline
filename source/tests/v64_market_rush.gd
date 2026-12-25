extends "res://tests/v64_market_umbrella.gd"
## A single sustained sprint through the workshop high route. No reposition
## between the pickup and the last eave, including the loom or flag platform.
const RUN:=[
    [75.45,-98.,11.92,19.84,0,4.18],
    [54.,-99.,9.6,17.98,0,3.54],
    [33.,-99.,11.1,12.78,10.8,0,18.76],
    [14.,-98.,8.5,13.63],
    [10.4,-96.,8.5],[-10.,-88.,6.91,19.33,7.3,1.97],
    [-27.,-87.,9.5,11.25,7.45],[-46.,-87.,10.45,12.13,7.45],
    [-61.,-87.,12.8,10.02,7.62],[-62.,-97.,13.92,8.57,6.15],
    [-62.,-102.,15.86,0,4.4],[-62.,-145.,10.75,39.02,0,5.35]]
const VALVE:=[
    [-102.23,8.46,5.19,45.54,0,1.5],[-100.,19.,6.8],
    [-97.,37.,7.62,13.02,8.55],[-96.,53.,9.9,13.11,8.24],
    [-96.,62.,11.84,0,6.],[-96.,74.,13.83,0,10.8],
    [-103.,74.,16.12,5.89,4.66],[-148.,74.,11.75,40.88,0,14.5]]
var job:=2
func _test()->void:
    if not await start_story():
        quit(1)
        return
    if "valve" in OS.get_cmdline_user_args():job=1
    var route:=RUN if job==2 else VALVE
    await start(w.anchors.optional2_a if job==2 else w.anchors.optional_a,Vector3.LEFT if job==2 else Vector3.FORWARD)
    await tick(42)
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(8)
    check((int(s.marks[0][job])&5)==1,"On the clock")
    for i in route.size():
        var ok:=await lead(route[i],i)
        check(ok,"Chain %d"%i)
        if not ok:break
    clear()
    await tick(20)
    if failures==0:
        await tap(KEY_E)
        check((int(s.marks[0][job])&4)!=0,"Physical handoff recorded")
        print("RUSH ",s.best[0][job])
    print("MARKET_RUSH ",total-failures,"/",total)
    quit(1 if failures else 0)
