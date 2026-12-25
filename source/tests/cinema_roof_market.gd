extends "res://tests/v64_pilot.gd"
## All travel from the street entrance to the roof and back uses gameplay keys.
## Starts at default F5 district spawn. No relocation or direct player edits.
var trace:bool="trace" in args
var frame_no:=0
var leg:=0
var lead2:=4
var deviation:=.0
func _initialize()->void:
    run.call_deferred()
func trace_step(frame:int)->void:
    if trace and frame%4==0: print("STEP ",leg," ",frame," ",p.position," ",p.state," v=",p.velocity.snapped(Vector3(.1,.1,.1))," g=",p.is_on_floor())
func face(direction:Vector3)->void:
    var yaw:=atan2(-direction.x,-direction.z)
    for k in 88:
        if await turn(yaw,8.5):return
        await ticks(1)
func walk(at:Vector3,stand:float=.19)->bool:
    var start:Vector3=p.position
    var d:Vector3=(at-start);d.y=0.;d=d.normalized()
    await face(d)
    key(KEY_W)
    for k in 380:
        await ticks(1)
        trace_step(k)
        if (at-p.position).dot(d)<stand:break
    release()
    await ticks(17)
    return p.position.distance_to(at)<.62 and p.is_on_floor()
func leap(direction:Vector3,level:float,lead:int=0,steer:Vector3=Vector3.ZERO)->bool:
    leg+=1
    await face(direction)
    key(KEY_W)
    if lead>0:await ticks(lead)
    key(KEY_SPACE)
    await ticks(2)
    key(KEY_SPACE,false)
    if leg!=2:key(KEY_E)
    var latched:=false
    var stopped:=false
    for k in 142:
        await ticks(1)
        if steer!=Vector3.ZERO and k>10 and not latched:
            await turn(atan2(-steer.x,-steer.z),6.)
        trace_step(k)
        if p.state=="hang" and not latched:
            latched=true
            release()
            if leg==3:capture("03-grip")
            print("HANG ",leg," ",p.position," lip=",p._lip)
            await ticks(9)
            key(KEY_SPACE)
            await ticks(3)
            key(KEY_SPACE,false)
        if p.is_on_floor() and absf(p.position.y-level)<.06 and k>8:
            stopped=true
            break
        if p.is_on_floor() and k>48 and p.state!="climb":break
    release()
    await ticks(20)
    print("CONTACT ",leg," ",p.position," ",p.state," ",record)
    return stopped and p.is_on_floor() and absf(p.position.y-level)<.08
func run()->void:
    await launch_game()
    game.settings.options.quality=3 if "economy" in args else 2
    game.settings._apply("quality")
    if not await start_map(0):
        await report("ROOF_MARKET")
        return
    print("SPAWN ",p.position)
    for at in [Vector3(-2.42,0.,-.53),Vector3(-27.82,0.,-.53),Vector3(-27.82,0.,-12.22),Vector3(-30.4,0.,-14.12),Vector3(-30.4,0.,-16.24)]:
        if not check(await walk(at,.376),"Walk from street "+str(at)):
            await report("ROOF_MARKET")
            return
    if await code_card():await travel()
    await report("ROOF_MARKET")
func travel()->void:
    if not check(await walk(Vector3(-29.63,0.,-18.65),.34),"Set under the apothecary"):return
    if not check(await leap(Vector3.LEFT,2.55),"Catch the sill"):return
    if not check(await leap(Vector3(1.,0.,-1.31).rotated(Vector3.UP,deg_to_rad(deviation)),4.09,lead2),"Transfer to weavers gallery"):return
    if not check(await leap(Vector3(-1.,0.,-.48),6.4,4),"Jump and pull up to the old apothecary roof"):return
    if not check(await walk(Vector3(-35.17,6.4,-23.6),.35),"Stand by the rooftop hatch"):return
    if not await repair():return
    if not check(await walk(Vector3(-35.17,6.4,-16.58),.35),"Walk to the south edge"):return
    check(await walk(Vector3(-35.17,0.,-11.47),.35),"Back on street level")

func capture(tag:String)->void:
    if not opengl or "frames" not in args:return
    var path:=OS.get_environment("YH_PHOTOS")
    if path.is_empty():return
    RenderingServer.force_draw(false,1./60.)
    var image:=root.get_texture().get_image()
    check(image!=null and image.save_jpg(path.path_join("route%d-"%story.current+tag+".jpg"),.967)==OK,"capture "+tag)

func tilt(target:float):
    if not opengl:return
    var e:=InputEventMouseMotion.new()
    e.screen_relative=Vector2(0,(p.pitch-target)/p.sensitivity)
    e.relative=e.screen_relative
    Input.parse_input_event(e)
    Input.flush_buffered_events()
    await ticks(9)

func start_map(index:int)->bool:
    await ticks(17)
    for j in index:await tap(KEY_RIGHT)
    await tap(KEY_ENTER)
    for t in 550:
        if story.flow!="loading":break
        await process_frame
    await ticks(49)
    if story.flow=="dialog":await tap(KEY_ESCAPE)
    return check(story.current==index and story.flow=="play" and p.position.distance_to(story.stage.anchors.spawn)<.25,"original F5 spawn")

func code_card()->bool:
    var d:int=story.current
    await face(Vector3.LEFT if d==0 else Vector3.BACK)
    await ticks(21)
    print("READ ",story._nearest(p.position)," ",story.ui.tip.text)
    if not check(story._nearest(p.position)==story.workshop.ID[6+d],"street card in reach"):return false
    capture("01-card")
    await tap(KEY_E)
    await ticks(16)
    capture("02-received")
    return check(story.flow=="play" and story.workshop.routes.heard.has(d) and story.nav.current()==story.workshop.ID[9+d],"E reads signal and points to roof")

func repair()->bool:
    var d:int=story.current
    var high:Vector3=story.workshop.routes.POS[3+d]
    await face(high-p.position)
    await ticks(21)
    print("ROOF ",story._nearest(p.position)," ",story.ui.tip.text)
    if not check(story._nearest(p.position)==story.workshop.ID[9+d],"receiver in reach"):return false
    var before:Vector3=p.position
    var marks:Array=story.marks.duplicate(true)
    var was_first:bool=p.first_person
    if not was_first:
        key(KEY_V)
        await ticks(3)
        key(KEY_V,false)
        await ticks(17)
    await tilt(-.851 if d<2 else -.235)
    await tap(KEY_E)
    await ticks(18)
    if not check(story.flow=="workshop","E at receiver"):return false
    var q=story.ui.screen.unit
    capture("04-control")
    await tap(KEY_ENTER)
    if not check(story.flow=="workshop" and not q.valid(),"no free success"):return false
    await tap(KEY_R)
    var moves:Array=[
        [KEY_SPACE,KEY_RIGHT,KEY_RIGHT,KEY_SPACE,KEY_RIGHT,KEY_RIGHT,KEY_SPACE],
        [KEY_RIGHT,KEY_RIGHT,KEY_SPACE,KEY_RIGHT,KEY_RIGHT,KEY_RIGHT,KEY_RIGHT,KEY_RIGHT,KEY_SPACE],
        [KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_RIGHT,KEY_DOWN]
    ][d]
    for k in moves:await tap(k)
    await ticks(15)
    print("MACHINE ",d," ",q.values)
    if not check(q.valid(),"real key solution"):return false
    capture("05-solved")
    await tap(KEY_ENTER)
    await ticks(13)
    if not check(story.flow=="play" and story.workshop.routes.done.has(d),"commit"):return false
    capture("06-done")
    if not check(p.position.distance_to(before)<.08 and marks==story.marks and story.nav.override=="","same foothold and story flags"):return false
    await tilt(-.12)
    if not was_first:
        key(KEY_V)
        await ticks(3)
        key(KEY_V,false)
        await ticks(12)
    return true
