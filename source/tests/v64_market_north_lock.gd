extends "res://tests/v64_market_story.gd"
## Fresh F5 loop, no stage or position overrides. Reuse the central streets,
## dye house and bell ascent from market_walk. Pass -- alt for a higher grip.
## Rows follow market_walk's east / north / height / input-distance notation.
const TO_EAST:=[[81.03,90.8,14.5],[129.31,92.05,0.,41.80,0.,13.65],[151.35,92.01,0.],[151.43,107.14,0.],[157.23,107.1,0.]]
const BRIDGE_RAMP:=[[157.12,140.29,0.],[157.04,174.62,6.7],[165.81,174.31,6.7],[166.21,165.39,6.7]]
const FAR:=[[166.24,150.12,6.35,12.59],[166.27,166.43,6.7,11.06,6.01],[146.72,166.35,7.05,12.88,8.21]]
const RIDGE:=[[146.66,149.38,7.4,12.18,6.50],[121.8,149.48,8.60,10.91,7.54],[104.18,149.61,7.85,10.88],[104.03,143.03,7.85,0.,6.5]]
const OTHER:=[[126.67,165.17,9.45,12.77,8.62],[122.13,149.9,8.60,11.76,7.02]]
const TO_LOCK:=[[124.62,163.12,9.45,36.58,8.11,6.62],[125.15,165.98,9.45],[146.88,166.16,7.05,16.11],[146.90,149.33,7.40,12.53,6.32],[157.04,114.18,0.,33.61,0.,6.62]]
const BACK_SWING:=[[157.17,107.2,0.],[151.49,107.10,0.],[151.48,92.02,0.],[129.27,92.02,0.],[129.11,.03,0.]]

var finished:=false
var metres:=0.
var greatest:=0.
var last:Vector3

func length_check()->void:
    var dist:float=last.distance_to(p.position)
    metres+=dist
    greatest=maxf(greatest,dist)
    last=p.position

func ride()->void:
    if not await start_story():return
    last=p.position
    physics_frame.connect(length_check)
    if not await run_legs([THROUGH_MARKET[0]],"Coordinator"):return
    if not await visit("coordinator"):return
    await tap(KEY_ENTER)
    await tick(16)
    check(s.flow=="play" and (int(s.marks[0][0])&8),"Accept the head count")
    if not await run_legs(THROUGH_MARKET.slice(1)+BLUE_HALL,"Get to the ledger"):return
    if not await visit("task_a"):return
    check((int(s.marks[0][0])&1)!=0,"Take the register")
    await tap(KEY_ESCAPE)
    await tick(13)
    if not await run_legs(TO_EAST+BRIDGE_RAMP+FAR,"Fly to the east bank, cross the far lock and use the roof ramp"):return
    if "alt" in OS.get_cmdline_user_args():
        if not await run_legs(OTHER+RIDGE.slice(2),"North-end houses, high crest"):return
    else:
        if not await run_legs(RIDGE,"Quarry houses, lower way"):return
    if not await run_legs(NO_WING.slice(7),"Tool house, then climb the bell"):return
    check(s._nearest(p.position)=="task_b","Transmission console")
    await tap(KEY_ENTER)
    check(s.flow=="console","Radio appears")
    if s.flow!="console":return
    for i in 48:
        if s.console.ready_now():break
        await tap(KEY_RIGHT)
    check(s.console.ready_now(),"Frequency aligned")
    await tap(KEY_ENTER)
    check(s.flow=="dialog" and (int(s.marks[0][0])&4)!=0,"37 names transmitted")
    await tap(KEY_ESCAPE)
    await tick(22)
    if not await run_legs(TO_LOCK+BACK_SWING,"Use the north roofs, fly to the lock and return down the east bank"):return
    var home:=THROUGH_MARKET.slice(0,7)
    home.reverse()
    if not await run_legs(home+[[-2.5,-8.,0.]],"Return to the original courtyard"):return
    check(w.anchors.spawn.distance_to(p.position)<.4 and p.is_on_floor() and (int(s.marks[0][0])&4),"At spawn with the relay finished")
    check(greatest<1. and metres>900.,"Continuous journey through all three banks")
    check(actions.get("开翼",0)>=3 and actions.get("撑跃",0)>0,"Launch, ridge, and lock flights plus rail vault")
    finished=true

func _test()->void:
    await ride()
    if physics_frame.is_connected(length_check):physics_frame.disconnect(length_check)
    print("EAST_LOOP_METRES ",metres," MAX_STEP ",greatest)
    print("MARKET_NORTH_LOCK ",total-failures,"/",total)
    quit(1 if failures or not finished else 0)
