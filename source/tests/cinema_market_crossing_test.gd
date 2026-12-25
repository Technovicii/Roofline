extends "res://tests/v64_pilot.gd"
## All travel from the street entrance to the roof and back uses gameplay keys.
## Starts at default F5 district spawn. No relocation or direct player edits.
var trace:bool="trace" in args
var shots:=OS.get_environment("MARKET_V7_SHOTS")
func snap(label:String)->void:
    if not opengl or shots.is_empty() or ("selected" in args and label not in args):return
    game.hud.hide()
    story.ui.hide()
    RenderingServer.force_draw(false,1./60.)
    RenderingServer.force_draw(false,1./60.)
    var im:=root.get_texture().get_image()
    if is_instance_valid(im):im.save_jpg(shots.path_join(label+".jpg"),.971)
    print("TRAVERSE_SHOT ",label," feet=",p.position," state=",p.state," camera=",root.get_camera_3d().global_position)
    game.hud.show()
    story.ui.show()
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
    if leg==1:snap("32-crossing")
    if leg==2:snap("34-facing")
    if leg==3:snap("37-return")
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
        if leg==2 and k==15:snap("35-transfer")
        if leg==3 and k==12:snap("38-ascending")
        if p.state=="hang" and not latched:
            latched=true
            release()
            print("HANG ",leg," ",p.position," lip=",p._lip)
            await ticks(9)
            if leg==1:snap("33-hold")
            if leg==3:snap("39-grip")
            key(KEY_SPACE)
            await ticks(3)
            key(KEY_SPACE,false)
            if leg==1:
                await ticks(8)
                snap("33-pull")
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
    if not await visit(0):
        await report("CROSSING")
        return
    print("SPAWN ",p.position)
    for at in [Vector3(-2.42,0.,-.53),Vector3(-27.82,0.,-.53),Vector3(-27.82,0.,-12.22),Vector3(-30.4,0.,-14.12),Vector3(-30.4,0.,-16.24)]:
        if not check(await walk(at,.376),"Walk from street "+str(at)):
            await report("CROSSING")
            return
    if "recover" in args and not await retry():
        await report("CROSSING")
        return
    await travel()
    await report("CROSSING")
func travel()->void:
    snap("32-lane")
    if not check(await walk(Vector3(-29.63,0.,-18.65),.34),"Set under the apothecary"):return
    if not check(await leap(Vector3.LEFT,2.55),"Catch the sill"):return
    if not check(await leap(Vector3(1.,0.,-1.31).rotated(Vector3.UP,deg_to_rad(deviation)),4.09,lead2),"Transfer to weavers gallery"):return
    if not check(await leap(Vector3(-1.,0.,-.48),6.4,4),"Jump and pull up to the old apothecary roof"):return
    if not check(await walk(Vector3(-35.17,6.4,-23.6),.35),"Stand by the rooftop hatch"):return
    check(record.count("抓住屋檐")>=2 and record.count("攀上屋顶")>=2,"Two fully completed grip and mantle cycles")
    if not check(await walk(Vector3(-35.17,6.4,-16.58),.35),"Walk to the south edge"):return
    check(await walk(Vector3(-35.17,0.,-11.47),.35),"Back on street level")

func retry()->bool:
    # Two deliberate street tests at full standing height, one beneath each
    # projection. Then drop from the first hold, return and run the normal ascent.
    for at in [Vector3(-31.29,0.,-16.8),Vector3(-31.29,0.,-20.02),Vector3(-28.82,0.,-20.06),Vector3(-28.82,0.,-24.98),Vector3(-30.31,0.,-24.98),Vector3(-30.4,0.,-16.24)]:
        if not check(await walk(at,.356),"Open ground under both balconies"):return false
    if not check(await walk(Vector3(-29.63,0.,-18.65),.34),"Align below the ground floor window"):return false
    if not check(await leap(Vector3.LEFT,2.55),"Test the first balcony"):return false
    await face(Vector3.RIGHT)
    key(KEY_W)
    await ticks(17)
    release()
    await ticks(60)
    if not check(p.is_on_floor() and p.position.y<.05 and p.position.x> -30.66 and p.position.z< -17.6,"Drop back into the original alley"):return false
    if not check(await walk(Vector3(-30.4,0.,-16.24),.34),"Return to the foot of the wall without resetting"):return false
    leg=0
    record.clear()
    return true
