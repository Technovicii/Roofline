extends "res://tests/v64_market_salt.gd"
## Find the east family, then carry the news straight back along the roofline.
## The ordinary run begins with F5. --high and --low isolate one local segment.
const SWITCHBACK:=[[139.,-21.,27.28,12.9,8.7],[139.,-37.,24.98,12.36]]
const HEADLAND:=[[137.,-36.5,24.98,24.6,0,1.17]]
const LONGSAIL:=[[97.,-80.,14.65,54.71,7.6,3.45],[96.,-81.,14.65]]
const TO_KITES:=[[-81.,-145.,8.45,13.78],[-100.,-146.,7.85,13.80]]
const KILNS:=[[-144.,-81.,9.8,61.6,0,9.34],[-144.,-62.,10.1,13.69,8.93],[-144.,-40.,8.2,15.82,8.73],[-144.,-20.,7.45,15.52,8.8,5.03],[-144.,-.38,6.8,13.53,8.97]]
func back_to_kitchen()->bool:
    var first:Array=HEADLAND if "cut" in OS.get_cmdline_user_args() else SWITCHBACK
    if not await run_legs(first,"Around the salt shaft"):return false
    if not await run_legs(LONGSAIL,"Wing to the red umbrellas"):return false
    await tick(24)
    check(s._nearest(p.position)=="optional2_a","Arrive at the workshop")
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(13)
    check((int(s.marks[0][2])&5)==1,"Pick up the mended umbrella")
    if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Through the looms"):return false
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(22)
    check((int(s.marks[0][2])&4)!=0,"Thanked at the night kitchen")
    return true

func cross_west()->bool:
    if not await run_legs(TO_KITES+ROUTE.ROUTES.kites.slice(2),"Up through the kite shops"):return false
    if not await run_legs(KILNS,"Long reach"):return false
    if not await run_legs([[-103.3,-2.31,0.,34.21,0.,3.82],[-93.,4.7,0.]]+ROUTE.ROUTES.pool.slice(1),"East over the locks"):return false
    await tick(22)
    if s._nearest(p.position)!="optional_a":
        check(false,"West storehouse valve")
        return false
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(22)
    check((int(s.marks[0][1])&5)==1,"The valve is in hand")
    if not await run_legs(TANK_EXIT+ROUTE.ROUTES.glass.slice(1),"To the greenhouse"):return false
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(16)
    check((int(s.marks[0][1])&4)!=0,"Water for the west island")
    return true

func journey()->void:
    var args:=OS.get_cmdline_user_args()
    if "high" in args or "low" in args:
        if not await start_story():return
        if "low" in args:await start(w.anchors.optional2_b,Vector3.LEFT)
        else:await start(w.anchors.echo_2,Vector3.LEFT)
        await tick(42)
    else:await visit_east()
    if failures:return
    if not "low" in args and not await back_to_kitchen():return
    if failures or "high" in args:return
    if not await cross_west():return
    if not "low" in args:check(bool(int(s.found_mail[0])&4) and bool(int(s.marks[0][2])&4) and int(s.marks[0][0])==0,"Independent tasks preserved")

func _test()->void:
    await journey()
    print("MARKET_TRAVERSE ",total-failures,"/",total)
    quit(1 if failures or total<1 else 0)
