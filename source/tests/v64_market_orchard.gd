extends "res://tests/v64_market_umbrella.gd"
# A second fresh-player outing. Use the old public markets to approach
# the waterworks without switching districts or skipping a handoff.
const CLIENT:=[[-10.,5.,0.]]
const ALLEY:=[[-9.12,.31,0.],[-18.,.45,0.],[-26.7,.83,0.],[-26.75,13.12,0.],[-49.81,13.12,0.],[-50.14,-9.6,0.],[-64.,-9.81,0.],[-66.4,4.9,0.],[-78.,5.,0.],[-93.,5.,0.]]
const DYE:=[[-9.12,.31,0.],[-18.,.45,0.],[-22.,1.41,0.],[-22.,21.1,5.9],[-38.,21.1,6.4,11.4,6.45],[-44.2,18.96,6.4],[-56.6,12.11,5.,11.42,7.6],[-67.5,4.4,0.],[-78.,5.,0.],[-93.,5.,0.]]
# Side-facing run for the cover plate. No speculative scene camera,
# motion key mix is changed to keep crossing the catwalk while looking north.
func side_lane()->bool:
    await tap(KEY_F2)
    await tick(25)
    var south:bool="south" in OS.get_cmdline_user_args()
    var side:=KEY_D if south else KEY_A
    p.yaw=PI*.75 if south else PI*.25
    p.aim.rotation.y=p.yaw
    await tick(18)
    key(KEY_W,true)
    key(side,true)
    if not p._toggle_sprint or not p._sprint_latched:key(KEY_SHIFT,true)
    var moment:=0
    for f in 165:
        await tick(1)
        if moment<3 and p.position.x<[-137.8,-140.12,-143.63][moment]:
            print("SIDE ",moment," ",p.position," speed=",p.velocity.length())
            await photo("065-midrun-"+str(moment))
            moment+=1
        if p.position.x< -146.94:break
    clear()
    await tick(27)
    var passed:bool=moment==3 and p.is_on_floor() and p.position.distance_to(w.anchors.optional_b)<1.47
    check(passed,"Run past the washbasins")
    return passed
func tour_valve()->void:
    if not await start_story():return
    if not await run_legs(CLIENT,"Ask at the flower shop"):return
    if not await visit("optional_npc"):return
    await tap(KEY_ENTER)
    await tick(15)
    check(int(s.marks[0][1])&8,"Accepted the valve")
    await angle(-32.,0.)
    await photo("010-west")
    var roof:bool="roofs" in OS.get_cmdline_user_args()
    if not await run_legs(DYE if roof else ALLEY,"West lanes"):return
    await angle(-93.,-37.)
    await photo("020-water")
    if not await run_legs(ROUTE.ROUTES.pool.slice(1),"Blue canopy"):return
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(15)
    check((int(s.marks[0][1])&5)==1,"Picked up the valve")
    await angle(-102.,11.)
    await photo("030-valve")
    if not await run_legs(TANK_EXIT,"Return slope"):return
    await angle(-99.,34.)
    await photo("040-ramp")
    if not await run_legs(ROUTE.ROUTES.glass.slice(1,5),"Step garden"):return
    await angle(-104.,74.)
    await photo("050-flowers")
    if not await run_legs(ROUTE.ROUTES.glass.slice(5,7),"Flower wing"):return
    await angle(-148.,74.)
    await photo("060-wing")
    var wheel=w.find_child("Lit_1_OrchardWheel",true,false)
    check(is_instance_valid(wheel) and not wheel.visible,"No irrigation before turning the valve")
    if "cover" in OS.get_cmdline_user_args():
        if not await run_legs([ROUTE.ROUTES.glass[7]],"Greenhouse landing"):return
        if not await side_lane():return
    elif not await run_legs(ROUTE.ROUTES.glass.slice(7),"Greenhouse"):return
    await tap(KEY_E)
    check(int(s.marks[0][1])&4,"Delivered to the greenhouse")
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await angle(-154.,76.6)
    if is_instance_valid(wheel):
        var before:float=wheel.rotation.x
        await tick(49)
        check(wheel.visible and absf(before-wheel.rotation.x)>.05,"Water turns the wheel")
    check(s.current==0 and p.is_on_floor(),"District stays live after the handoff")
    await photo("070-orchard")
    print("VALVE ",s.best[0][1])
func _test()->void:
    await tour_valve()
    print("MARKET_ORCHARD ",total-failures,"/",total)
    quit(1 if failures else 0)
