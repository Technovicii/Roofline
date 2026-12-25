extends "res://tests/v64_market_story.gd"
## Open district traversal: the very same runner can leave a completed story
## station, free-fly over homes without rails or checkpoints, take a letter,
## and naturally unlock the basket for a return ride.
const BANKS:=[
    [75,160.15,17.4],
    [37,154,9.95,36.65,0,7.9],
    [21.3,155,11.9,11.32,7.9],
    [18,155,11.9]]
const BOOK:=[[18,170,9.8,10.8],[23.1,170,10.4]]
func ride()->void:
    await tour()
    if failures:return
    var line=w.get_meta("v64_ropeway")
    check(s.market_cable==1,"Real transmission recorded the east roof only")
    if not await run_legs(BANKS,"Fly to the glass mill"):return
    await tick(17)
    check(s._nearest(p.position)=="echo_1","Can reach glass mill receiver")
    await tap(KEY_E)
    check(s.flow=="dialog" and int(s.found_mail[0])&2,"Picked up the letter after flying")
    await tap(KEY_ESCAPE)
    await tick(19)
    if not await run_legs(BOOK,"Wander to bookbindery"):return
    check(s.market_cable==3 and line._blocked().is_empty(),"Discovery only, no fixture flags")
    await tap(KEY_E)
    await tick(405)
    check(line.car_stop==1,"Summoned the empty basket")
    if not await run_legs([[25.65,170,10.4]],"Board"):return
    await tick(15)
    await tap(KEY_E)
    await tick(400)
    check(line.car_stop==0 and p.is_on_floor() and p.position.distance_to(line.RIDGE[0])<1.5,"Carried back to tower")
    if not await run_legs([[72,162,17.4],[80,161,17.4]],"Home"):return
    check(p.position.distance_to(w.anchors.task_b)<1.25,"Complete circuit without reset")
func _test()->void:
    await ride()
    print("MARKET_BANKS ",total-failures,"/",total)
    quit(1 if failures else 0)
