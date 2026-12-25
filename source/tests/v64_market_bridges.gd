extends "res://tests/v64_market_story.gd"
## Continuity and return-from-water probes. Independent case per crossing,
## with a real run to both banks and one intentional miss from the middle.
const Quays=preload("res://game/openstory/market_quays.gd")

func leg(a:Vector3)->bool:
    return await go([a.x,-a.z,a.y])

func cross_bank(r:Array)->void:
    var label:String=r[0]
    var foot:=Vector3(.5*(r[1]+r[2]),0.,-.5*(r[3]+r[4]))
    var n_s:bool=r[2]-r[1]<r[4]-r[3]
    var d:=Vector3.FORWARD if n_s else Vector3.RIGHT
    var depth:float=.5*maxf(r[2]-r[1],r[4]-r[3])+1.5
    var start_point:=foot-d*depth
    await start(start_point,d)
    var safe:bool=p.is_on_floor() and p.position.distance_to(start_point)<.16
    check(safe,label+" approach")
    if not safe:return
    var a:=await leg(foot+d*depth)
    check(a,label+" cross")
    if not a:return
    var b:=await leg(foot)
    check(b,label+" back")
    if not b:return
    await tick(42)
    var anchor:Vector3=s._stable
    # While moving, checkpoints can be up to two metres behind a subsequent
    # stop. Verify both the surface and an actual return to that saved point.
    var offset:Vector3=anchor-foot
    var on_span:bool=absf(offset.x)<.5*(r[2]-r[1])-.66 and absf(offset.z)<.5*(r[4]-r[3])-.66
    check(s._safe_footprint(foot) and s._safe_footprint(anchor) and on_span and anchor.distance_to(p.position)<2.02,label+" stable on timber")
    if "fast" in OS.get_cmdline_user_args():return
    var side:=d.cross(Vector3.UP)
    if "reverse" in OS.get_cmdline_user_args():side=-side
    p.yaw=atan2(-side.x,-side.z)
    key(KEY_W,true)
    if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
    var fell:=false
    for i in 250:
        await tick(1)
        if trace and label=="Locks_3" and i%4==0:print("SIDE ",i," ",p.position," ",p.state," ",s._stable)
        if p.position.y< -3.52:
            fell=true
            break
    clear()
    await tick(66)
    check(fell and s.current==0 and s.flow=="play" and s.feet_planted() and p.position.distance_to(anchor)<.17 and s._safe_footprint(p.position),label+" recover after side miss")
    check(await leg(start_point),label+" return")
func _test()->void:
    if not await start_story():
        quit(1)
        return
    for row in Quays.LOTS:
        if "one" in OS.get_cmdline_user_args() and row[0]!="Locks_3":continue
        if row[7]=="low":await cross_bank(row)
    print("MARKET_BRIDGES ",total-failures,"/",total)
    quit(1 if failures else 0)
