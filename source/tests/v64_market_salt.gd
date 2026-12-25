extends "res://tests/v64_market_umbrella.gd"
# Get out of the bazaar and reach the observatory on the actual east island.
# This visitor has no story flags or save slots prepared for them.
const EAST:=[[103.,.86,0.],[132.,.1,0.],[160.58,.5,0.],[160.72,25.,0.],[171.,25.,0.]]
func visit_east()->void:
    if not await start_story():return
    if not await run_legs(THROUGH_MARKET.slice(0,7)+EAST,"Cross the island"):return
    var tower:Array=ROUTE.ROUTES.lighthouse
    await angle(171,47)
    await photo("010-saltworks")
    if not await run_legs(tower.slice(1,2),"By the kilns"):return
    await angle(138,45)
    await photo("020-walk")
    if not await run_legs(tower.slice(2,6),"Cross the salt court"):return
    await angle(168.45,16)
    await photo("030-steep")
    if not await run_legs(tower.slice(6,10),"By the sea"):return
    await angle(166,-37)
    await photo("040-tide")
    if not await run_legs(tower.slice(10,13),"Over the wind shaft"):return
    await angle(154,-15)
    await photo("050-beacon")
    if not await run_legs(tower.slice(13),"To the mast"):return
    await tick(26)
    check(s._nearest(p.position)=="echo_2","Reach the brass letterbox")
    await tap(KEY_E)
    check(s.flow=="dialog" and int(s.found_mail[0])&4,"Found the third family before the main quest")
    await tap(KEY_ESCAPE)
    await tick(13)
    await angle(84,18)
    await photo("060-island")
func _test()->void:
    await visit_east()
    print("MARKET_SALT ",total-failures,"/",total)
    quit(1 if failures else 0)
