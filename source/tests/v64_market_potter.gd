extends "res://tests/v64_market_porcelain.gd"
## F5 routes: first | carry | carry again. No manual player placement.
## guards checks isolated inputs and locations; signals checks flags only.
const BENCH:=[[125.56,-146.57,0.],[131.17,-146.53,0.],[131.32,-143.01,0.]]
const LEAVE:=[[131.29,-146.52,0.],[146.15,-146.32,0.]]
const REJOIN:=[[0.,-69.24,0.],[0.,-134.21,0.]]
const SEAM_RETURN:=[[-62.,-142.7,10.75],[-42.55,-142.,0.],[-42.55,-134.2,0.],[0.,-134.2,0.]]
const POTTER:="market_potter"

func has_dish(expected:bool,reason:String)->void:
    var dish=s.stage.find_child("Lit_2_PotterDish",true,false)
    var reply=s.stage.find_child("Lit_2_Lid",true,false)
    check(dish and reply and dish.visible==expected and reply.visible==expected,reason)

func resume_save()->void:
    var old_dish=s.stage.find_child("Lit_2_PotterDish",true,false)
    var progress:Array=s.marks.duplicate(true)
    await tick(64)
    game._show_menu()
    await tick(7)
    await tap(KEY_F5)
    await tick(6)
    await tap(KEY_ENTER)
    for i in 540:
        if s.flow=="play":break
        await tick(1)
    if s.flow!="play":check(false,"Story reload");return
    await tick(27)
    check(not is_instance_valid(old_dish) and progress==s.marks,"Same progress in a rebuilt district")
    has_dish(true,"The clay bowl is also here after reload")

func visible_has(word:String)->bool:
    for l in root.find_children("*","Label",true,false):
        if l.is_visible_in_tree() and word in str(l.text):return true
    return false

func speak(fragment:String,leave:=KEY_ESCAPE,open:=KEY_E)->bool:
    await angle(128.488,-143.024)
    var old:Array=s.marks.duplicate(true)
    var where:String=s.nav.override
    var pin:Vector3=s.nav.custom
    var focus:int=s.selected[0]
    var cargo:int=s._payload_kind
    var funds:Array=s.best.duplicate(true)
    check(s.flow=="play" and s._nearest(p.position)==POTTER and not visible_has(fragment),"Look alone only offers a conversation")
    check(s._near==POTTER and s.ui.tip.is_visible_in_tree() and "叶姐" in s.ui.tip.text,"The existing interaction prompt is visible only when eligible")
    if failures:return false
    key(open,true)
    if open==KEY_E:
        await tick(1)
        check(s.flow=="dialog","Grab opens within one physics step")
    else:
        check(s.flow=="dialog","Explicit Enter responds on key-down")
    await tick(1 if open==KEY_E else 2)
    key(open,false)
    await tick(19)
    check(s.flow=="dialog" and visible_has("叶姐") and visible_has(fragment),"Hear "+fragment)
    if failures:return false
    await tap(leave)
    await tick(18)
    check(s.flow=="play" and p.camera.current,"Return directly to player")
    check(old==s.marks and focus==s.selected[0] and where==s.nav.override and pin==s.nav.custom,"No tracking, payment or progress changes")
    check(cargo==s._payload_kind and funds==s.best,"Carry model and best times unchanged")
    return failures==0

func blocked(cause:String)->void:
    await angle(128.488,-143.024)
    check(s._nearest(p.position)=="" and s._near!=POTTER and "叶姐" not in s.ui.tip.text,cause+": no prompt")
    await tap(KEY_E)
    await tick(3)
    check(s.flow=="play",cause+": pressing grab stays in play")

func fly_home()->bool:
    if not await run_legs(LEAVE,"Step back into the kiln's updraft"):return false
    if not await enter_wind(180):check(false,"East loft");return false
    if not await run_legs(HILL+BELLS+TO_PIER+UPPER.slice(10),"Cross the open kiln and fly to the canopy"):return false
    return true

func to_workbench()->bool:
    return await run_legs(VIA_BAZAAR.slice(7,10)+BENCH,"The working wheel")

func visit_corner()->void:
    var args:=OS.get_cmdline_user_args()
    if not await start_story():return
    check(not w.anchors.has(POTTER),"Not a map pin")
    has_dish(false,"No dish before accepting")
    if "guards" in args:
        await negatives()
        return
    if "first" in args:
        if not await run_legs(VIA_BAZAAR.slice(0,7),"South bank"):return
        if not await to_workbench():return
        await angle(145.,-143.1)
        check(s._nearest(p.position)=="" and s._near=="" and not s.ui.tip.is_visible_in_tree(),"Walk up facing away: no offer")
        s.nav.focus("@pin",Vector3(54.,3.,27.))
        check(s.nav.override=="@pin","Personal marker active")
        if not await speak("晾架"):return
        if not await speak("晾架",KEY_ENTER,KEY_ENTER):return
        if not await run_legs(BENCH.slice(1,2),"Leave the counter for the passage"):return
        await angle(128.488,-143.024)
        check(s._near=="" and s.ui.tip.text=="" and not s.ui.tip.is_visible_in_tree(),"Crosswalk cleared the hint")
        return
    if not await run_legs(SOUTH.slice(0,1),"Umbrella repairman"):return
    if not await visit("optional_npc2"):return
    await tap(KEY_ENTER)
    await tick(16)
    check(int(s.marks[0][2])&8,"Accepted the request")
    has_dish(false,"No dish while following the trail")
    if not await run_legs(VIA_BAZAAR.slice(0,7),"South bank"):return
    if not await to_workbench():return
    if not await speak("陶师傅那把红伞"):return
    if not await fly_home():return
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(18)
    check((int(s.marks[0][2])&5)==1,"Picked up a timed delivery")
    has_dish(false,"No dish during delivery")
    if "carry" in args:
        if not await run_legs(PARASOL_EXIT.slice(0,2)+REJOIN,"Carry it back through the old streets"):return
        if not await to_workbench():return
        var before:float=s.clocks[0][2]
        var held_id:int=s._payload_kind
        await blocked("Timed umbrella delivery")
        check(s.clocks[0][2]>before and held_id==s._payload_kind and (int(s.marks[0][2])&5)==1,"Clock and payload intact")
        if not await fly_home():return
    if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Cross the old looms and deliver"):return
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(19)
    check(int(s.marks[0][2])&4,"The canteen received the umbrella")
    has_dish(true,"The window signal and the bowl appear together")
    if not await run_legs(SEAM_RETURN,"Return from the canteen roof"):return
    if not await to_workbench():return
    if not await speak("碗口都歪了"):return
    if not "again" in args:
        await resume_save()
        return
    var reverse:=VIA_BAZAAR.slice(0,10)+BENCH.slice(0,2)
    reverse.reverse()
    if not await run_legs(reverse+SOUTH.slice(0,1),"Back to the repairman"):return
    if not await visit("optional_npc2"):return
    await tap(KEY_ENTER)
    await tick(22)
    check(s._replay_job==2 and s._replay_step==0,"Started his replay through the conversation")
    has_dish(true,"A replay does not take the memory away")
    if not await run_legs(VIA_BAZAAR.slice(0,7),"Back to the southern crossing"):return
    if not await to_workbench():return
    await blocked("Replay before picking up the umbrella")
    if not await fly_home():return
    await tap(KEY_E)
    if s.flow=="dialog":await tap(KEY_ESCAPE)
    await tick(17)
    check(s._replay_job==2 and s._replay_step==1,"Timed replay under way")
    if not await run_legs(PARASOL_EXIT.slice(0,2)+REJOIN,"Take the old street during replay"):return
    if not await to_workbench():return
    var t:float=s._replay_time
    await blocked("Timed replay")
    check(s._replay_time>t and s._replay_step==1,"Clock and replay active")
    if not await fly_home():return
    if not await run_legs(THREAD+ROUTE.ROUTES.dinner.slice(2),"Deliver the replay"):return
    await tap(KEY_E)
    await tick(14)
    check(s.flow=="dialog" and s._replay_job<0,"Replay completed")
    has_dish(true,"Still present after the replay")

func negatives()->void:
    for at in [Vector3(131.3,0,146.5),Vector3(127.5,0,143.1),Vector3(131.3,4.47,146.5),Vector3(133.15,0,142.88)]:
        await start(at,Vector3.LEFT)
        await blocked("Outside the public counter "+str(at))
    await start(Vector3(131.3,0,143.04),Vector3.LEFT)
    await angle(146.,-143.)
    check(s._nearest(p.position)=="","Looking away")
    await angle(128.488,-143.024)
    check(s._nearest(p.position)==POTTER,"Positive control")
    var old_pitch:float=p.pitch
    p.pitch=1.14
    check(s._nearest(p.position)=="","Looking up at the gallery")
    p.pitch=old_pitch
    var anchor:Vector3=w.anchors.lookout
    w.anchors.lookout=p.position+Vector3.LEFT*.422
    check(s._nearest(p.position)=="lookout","Existing interaction has priority")
    w.anchors.lookout=anchor
    key(KEY_W,true)
    check(s._nearest(p.position)=="","The first live direction press already yields the grab key")
    await tick(8)
    check(s._nearest(p.position)=="" and p.velocity.length()>1.2,"Moving toward a climb does not claim the grab key")
    key(KEY_W,false)
    await tick(26)
    check(s._nearest(p.position)==POTTER,"Rest after moving restores conversation")
    key(KEY_SPACE,true)
    key(KEY_E,true)
    await tick(6)
    key(KEY_SPACE,false)
    key(KEY_E,false)
    check(s.flow=="play" and not p.is_on_floor(),"Jump and grab on the same physics frame")
    if s.flow!="play":return
    check(not p.is_on_floor() and s._nearest(p.position)=="","No prompt in the air")
    await tick(88)
    check(s._nearest(p.position)==POTTER,"Still at the counter for grab-first input")
    key(KEY_E,true)
    key(KEY_SPACE,true)
    await tick(6)
    key(KEY_SPACE,false)
    key(KEY_E,false)
    check(s.flow=="play" and not p.is_on_floor(),"Grab then jump on the same physics step")
    if s.flow!="play":return
    await tick(88)
    check(s._nearest(p.position)==POTTER,"Rest at the same counter")
    key(KEY_E,true)
    key(KEY_E,false)
    await tick(1)
    check(s.flow=="dialog","A single-batch grab tap still speaks within one physics step")
    if s.flow!="dialog":return
    await tick(17)
    await tap(KEY_ESCAPE)
    await tick(20)
    check(s.flow=="play" and p.state=="idle" and s._nearest(p.position)==POTTER,"A single tap cannot open twice")
    for state in ["grab","vault","climb","mantle","hang","shimmy","wallrun","wallkick","dive","roll","slide","run","walk","charge","sprint","crouch"]:
        var saved=p.state
        p.state=state
        check(s._nearest(p.position)=="","Hands occupied: "+state)
        p.state=saved
    for job in [1,2]:
        s.marks[0][job]=1
        check(s._nearest(p.position)=="","Timed delivery "+str(job))
        s.marks[0][job]=0
    s._replay_job=2
    check(s._nearest(p.position)=="","Replay lock")
    s._replay_job=-1
    s.trials.active=0
    check(s._nearest(p.position)=="","Resident trial lock")
    s.trials.active=-1
    var shuttle=w.get_meta("v64_loom")
    shuttle.active=true
    check(s._nearest(p.position)=="","Shuttle lock")
    shuttle.active=false
    s.marks[0][0]=4
    if not await speak("三十七份"):return
    for code in [KEY_SPACE,KEY_CTRL,KEY_C,KEY_F,KEY_Q]:
        key(code,true)
        check(s._nearest(p.position)=="","No takeover on key-down "+str(code))
        key(code,false)
    key(KEY_W,true)
    key(KEY_S,true)
    check(s._nearest(p.position)=="","Opposed directional inputs")
    key(KEY_W,false)
    key(KEY_S,false)

func signal_test()->void:
    # Isolate the window from the independent water / radio tasks. No story
    # save is made in this direct stage test; see --carry for real delivery.
    await boot()
    var dish=w.find_child("Lit_2_PotterDish",true,false)
    var mirror=w.find_child("Lit_2_Lid",true,false)
    check(dish!=null and mirror!=null,"Art in the scene")
    if failures:quit(1);return
    check(dish is MeshInstance3D and dish.get_child_count()==0,"Nothing but the ceramic")
    check(w.outcomes[2].has(dish) and not w.outcomes[1].has(dish) and not w.outcomes[0].has(dish),"Only the umbrella")
    check(not dish.visible and not mirror.visible,"New profile, unlit")
    for a in [0,4,8,15]:
        for b in [0,4,8,15]:
            for c in [0,8,9,15]:
                w.apply_results([a,b,c])
                await tick(1)
                check(dish.visible==(c==15) and mirror.visible==dish.visible,"Window and dip on %d/%d/%d"%[a,b,c])
    w.apply_results([0,0,0])
    await tick(6)
    check(not dish.visible,"Fresh reset after complete")

func _test()->void:
    if "signals" in OS.get_cmdline_user_args():await signal_test()
    else:await visit_corner()
    print("MARKET_POTTER_LIFE ",total-failures,"/",total)
    quit(1 if failures else 0)
