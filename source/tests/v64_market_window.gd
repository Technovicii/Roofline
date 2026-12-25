extends "res://tests/v64_market_porcelain.gd"
## Isolated, real-profile lifecycle probe. Run fresh with or without -- low.
const WINDOW:="res://assets/v63/market/market_weaver.glb"
var low_boot:=false
var day
var cabinet:MeshInstance3D

func profile_options(q:int,quiet:bool)->void:
    game.settings.options.quality=q
    game.settings.options.reduced_motion=quiet
    game.settings._apply("quality")
    game.settings._apply("reduced_motion")

func low_before_story()->void:
    while not game:await physics_frame
    await tick(4)
    profile_options(3,true)

func profile(q:int,quiet:bool,enabled:=true)->void:
    var old=weakref(cabinet) if is_instance_valid(cabinet) else null
    profile_options(q,quiet)
    w.vista.set_film_enabled(enabled)
    await tick(54)
    var fine:bool=w.vista.is_film_active()
    check(fine==(q==2 and enabled and not quiet),"Expected profile q%d"%q)
    cabinet=w.find_child("WeaversWindow",true,false)
    check(is_instance_valid(cabinet)==fine,"Only display in fine mode")
    check(not old or fine or not is_instance_valid(old.get_ref()),"Release previous geometry")
    if not fine:return
    if not is_instance_valid(cabinet):check(false,"Display missing");return
    check(cabinet.is_visible_in_tree() and cabinet.mesh.get_surface_count()==1 and cabinet.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"One non-shadowing surface")
    check(day._display.find_children("*","Light3D",true,false).is_empty(),"No new lamps")
    check(day._display.find_children("*","CollisionObject3D",true,false).is_empty(),"No new collision")
    var box:AABB=cabinet.global_transform*cabinet.get_aabb()
    check(box.position.x>40.62 and box.end.x<43.306 and box.position.y>.47 and box.end.y<2.68 and box.position.z>14.8826 and box.end.z<14.953,"Behind mullions, in front of glass")

func visit_shop()->void:
    if low_boot:low_before_story()
    if not await start_story():return
    day=w.find_child("PorcelainMorning",true,false)
    cabinet=w.find_child("WeaversWindow",true,false)
    if low_boot:check(not cabinet and not ResourceLoader.has_cached(WINDOW),"No cabinet at low startup")
    else:check(cabinet!=null,"Fine profile already dressed")
    await profile(2,false)
    if failures:return
    if not await run_legs([THROUGH_MARKET[0]],"To coordinator"):return
    if not await visit("coordinator"):return
    await tap(KEY_ENTER)
    await tick(15)
    if not await run_legs(THROUGH_MARKET.slice(1,4)+[[35.1,-7.15,0.],[36.,-11.8,0.],[38.43,-11.95,0.],[42.1,-11.92,0.]],"Lower promenade"):return
    await angle(42.,-15.)
    check(s._nearest(p.position)=="","The display is not a doorway or prompt")
    if not await run_legs([[41.,-13.53,0.,0.,0.,0.,0.,.35],[45.,-13.53,0.],[47.,-10.,0.],[47.,-1.4,0.],[63.,0.,0.]]+THROUGH_MARKET.slice(6,9),"Return to the dyeing hall"):return
    check(int(s.marks[0][0])==8,"Main task retained")
    check(await visit("local2"),"The duty clerk still answers")
    await tap(KEY_ESCAPE)
    await tick(16)
    check(s.flow=="play" and int(s.marks[0][0])==8,"Return to the same main task")
    # Trigger a quality wake before the film layer has updated its comfort state.
    profile_options(0,false)
    profile_options(2,true)
    check(not is_instance_valid(day._display),"No second display opened in a reduced-motion burst")
    await tick(2)
    check(w.find_children("WeaversWindow","MeshInstance3D",true,false).is_empty(),"Old display released during the burst")
    await profile(0,false)
    await profile(3,false)
    await profile(1,false)
    await profile(2,true)
    await profile(2,false,false)
    await profile(2,false)
    var gone=weakref(cabinet)
    s.leave()
    await tick(33)
    check(not is_instance_valid(gone.get_ref()),"No display retained on exit")

func _test()->void:
    low_boot="low" in OS.get_cmdline_user_args()
    await visit_shop()
    print("MARKET_WINDOW ",total-failures,"/",total," low=",low_boot)
    quit(1 if failures else 0)
