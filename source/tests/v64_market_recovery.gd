extends "res://tests/v64_market_umbrella.gd"
# Missing a lower roof does not auto-advance a delivery or strand the player.
# Start at the real pickup; no position edits once the parcel is in hand.
const ALLEY:=[[-4.07,-88.7,0],[-4.21,-69.161,0],[-8.46,-60.4,0],[-12,-59,0]]
const AWNING:=[[-45,-142.,0],[-45,-168.,7.4],[-64,-168.,9.85,15.182,12.34],[-65,-162,9.85],[-65,-149,10.75,10.18,6.6],[-65,-144.27,10.75],[-62,-145,10.75]]
func _test()->void:
    if not await start_story():
        quit(1)
        return
    if "awning" in OS.get_cmdline_user_args():
        await start(Vector3(-46,0,138),Vector3.BACK)
        await run_legs(AWNING,"Side climb")
    else:
        await start(w.anchors["optional2_a"],Vector3.LEFT)
        await tick(42)
        await tap(KEY_E)
        if s.flow=="dialog":await tap(KEY_ESCAPE)
        await tick(13)
        check((int(s.marks[0][2])&5)==1,"Carrying umbrella")
        if await run_legs(THREAD.slice(0,6),"Start from dyed silk") and await run_legs(ALLEY,"Missed the hop"):
            check(p.is_on_floor() and p.position.y<1 and s.current==0 and (int(s.marks[0][2])&5)==1,"Same ward after dropped jump")
            if await run_legs(ROUTE.ROUTES.dinner.slice(1,7),"Another chance"):
                await tick(50)
                p.yaw=PI
                key(KEY_W,true)
                key(KEY_SHIFT,true)
                var water:=false
                for f in 204:
                    await tick(1)
                    if p.position.y< -3.45:
                        water=true
                        clear()
                        break
                await tick(84)
                check(water,"Missed the river crossing as intended")
                check(p.position.distance_to(Vector3(-62,15.86,104))<4. and p.is_on_floor() and s.current==0 and (int(s.marks[0][2])&5)==1,"Restored high ground without serving the parcel")
                await run_legs([[-62,-99.7,15.86],[-62,-140.5,10.75,34.52,0,.85],[-62,-145,10.75]],"Retry")
                await tap(KEY_E)
                check((int(s.marks[0][2])&4)!=0,"Only the real handoff counts")
    print("MARKET_MISSED ",total-failures,"/",total)
    quit(1 if failures else 0)
