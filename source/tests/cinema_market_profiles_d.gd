extends "res://tests/cinema_market_crossing_test.gd"
var baseline:bool="baseline" in args
var scope:String=OS.get_environment("MARKET_V7_SHOTS")
func open_real_card()->bool:
    await ticks(16)
    await tap(KEY_ENTER)
    for i in 530:
        if story.flow!="loading":break
        await process_frame
    await ticks(49)
    if story.flow=="dialog":await tap(KEY_ESCAPE)
    return check(story.flow=="play" and story.current==0,"F5 bell-market card via actual Enter; no relocation")

func look_up(angle:float)->void:
    for _i in 30:
        var diff:float=clampf(angle-p.pitch,-.08,.08)
        if absf(diff)<.0006:break
        if opengl:
            var e:=InputEventMouseMotion.new()
            e.screen_relative=Vector2(0.,-diff/p.sensitivity)
            e.relative=e.screen_relative
            Input.parse_input_event(e)
            Input.flush_buffered_events()
        else:
            p.pitch+=diff
            p.boom.rotation.x=p.pitch
        await ticks(1)

func frame(label:String,vec:Vector3,pitch:float,first:bool)->void:
    if bool(p.first_person)!=first:await tap(KEY_V)
    await face(vec)
    await look_up(pitch)
    await ticks(22)
    snap(label)

func snap(label:String)->void:
    var cam:=root.get_camera_3d()
    print("D_CAMERA ",label," physics=",Engine.get_physics_frames()," feet=",p.position," camera=",cam.global_position," yaw=",p.yaw," pitch=",p.pitch," fov=",cam.fov," first=",p.first_person)
    if not opengl or scope.is_empty() or ("selected" in args and label not in args):return
    game.hud.hide()
    story.ui.hide()
    RenderingServer.force_draw(false,1./60.)
    var im:=root.get_texture().get_image()
    var saved:=im.save_jpg(scope.path_join(label+".jpg"),.952)
    check(saved==OK and not im.is_empty(),"Native Godot camera JPEG "+label)
    game.hud.show()
    story.ui.show()

func run()->void:
    if baseline:OS.set_environment("ROOFLINE_MARKET_D_REFERENCE","1")
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    if not await open_real_card():
        await report("MARKET_PROFILES_D");return
    var s:Node3D=story.stage.get_node_or_null("MarketMeasuredRoofProfiles")
    check(is_instance_valid(s)!=baseline,"Correct D/B2 A/B")
    if s:
        var shapes:=s.find_children("*","CollisionShape3D",true,false)
        check(shapes.size()==12,"Twelve surveyed convex solids, no hidden rectangular placeholder")
        for shape:CollisionShape3D in shapes:
            check(shape.shape is ConvexPolygonShape3D and not shape.disabled,"Profile live "+str(shape.get_parent().name))
    var start:=Engine.get_physics_frames()
    if "roof" in args:
        await roof_play()
    else:
        var steps=[
            [Vector3(-3.,0.,8.5),"",Vector3.FORWARD,0.,false],
            [Vector3(-11.5,0.,10.5),"",Vector3.FORWARD,0.,false],
            [Vector3(-10.45,0.,7.1),"",Vector3.LEFT,0.,true],
            [Vector3(-10.2,0.,-.53),"",Vector3.LEFT,0.,true],
            [Vector3(-27.82,0.,-.53),"D-01-residence",Vector3(-.91,0,-.42),.19,false],
            [Vector3(-27.82,0.,-12.22),"D-02-loom",Vector3(-.03,0,-1.),.19,true],
            [Vector3(-30.4,0.,-14.12),"",Vector3.FORWARD,0.,true],
            [Vector3(-30.4,0.,-16.24),"",Vector3.FORWARD,0.,true],
            [Vector3(-30.4,0.,-29.7),"",Vector3.FORWARD,0.,true],
            [Vector3(-11.1,0.,-29.7),"D-03-roastery-and-workshop",Vector3(-1.,0,-.16),.17,false],
            [Vector3(-12.51,0.,-44.4),"",Vector3.FORWARD,0.,true],
            [Vector3(-12.51,0.,-51.75),"",Vector3.FORWARD,0.,true],
            [Vector3(-1.1,0.,-51.75),"",Vector3.FORWARD,0.,true],
            [Vector3(13.,0.,-51.5),"",Vector3.FORWARD,0.,true],
            [Vector3(13.,0.,-43.1),"",Vector3.FORWARD,0.,true],
        ]
        var metres:=0.
        var last:Vector3=p.position
        for row:Array in steps:
            var aim:Vector3=row[0]
            if not check(await walk(aim,.345),"Continuous old street leg "+str(aim)):
                await report("MARKET_PROFILES_D");return
            var here:Vector3=p.position
            metres+=last.distance_to(here)
            last=here
            if not String(row[1]).is_empty():await frame(row[1],row[2],row[3],row[4])
        print("D_WALK metres=",metres," FIXED_PHYSICS_FRAMES=",Engine.get_physics_frames()-start)
        check(metres>140.,"Unbroken F5 street traversal 140+ m")
    await report("MARKET_PROFILES_D")

func roof_play()->void:
    # First approach then up the original rear ramp, no scripted relocation.
    for at in [Vector3(-3.,0.,8.5),Vector3(-11.5,0.,10.5),Vector3(-10.45,0.,7.1),Vector3(-10.2,0.,-.53),Vector3(-22.,0.,-.53),Vector3(-22.,0.,-3.30),Vector3(-22.,5.9,-16.28)]:
        if not check(await walk(at,.32),"Original approach/ramp "+str(at)):return
    if not check(await walk(Vector3(-26.27,5.9,-16.30),.28),"Original garden-side launch lane remains walkable"):return
    if not check(await walk(Vector3(-26.27,5.9,-22.70),.30),"Cross along whole original western roof rim"):return
    if not check(await walk(Vector3(-26.27,5.9,-16.30),.30),"Same original corridor in reverse"):return
    if not check(await walk(Vector3(-22.,5.9,-16.27),.27),"Reach old south apron"):return
    await frame("D-11-sole-loft-apron",Vector3.FORWARD,.11,false)
    if not baseline:
        await face(Vector3.FORWARD)
        key(KEY_W)
        await ticks(11)
        key(KEY_SPACE)
        await ticks(2)
        key(KEY_SPACE,false)
        for i in 90:
            await ticks(1)
            if p.is_on_floor() and p.position.y>6.62:break
        release()
        await ticks(15)
        if not check(p.is_on_floor() and p.position.y>6.62,"Landed on the modeled pitch, not a visual-only rooftop"):return
        await frame("D-12-slope-landing",Vector3(-.5,0,-.87),-.27,false)
        var origin:Vector3=p.position
        var high:=origin+Vector3.UP*2.
        var low:=origin+Vector3.DOWN*.3
        var query:=PhysicsRayQueryParameters3D.create(high,low,1,[p.get_rid()])
        var sampled:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(query)
        check(not sampled.is_empty() and String(sampled.collider.name).begins_with("Loom_NorthLight") and absf(sampled.position.y-origin.y)<.2,"Underfoot ray matches live convex slope")
        await face(Vector3.BACK)
        key(KEY_W)
        for i in 105:
            await ticks(1)
            if p.position.z>-16.17:break
        release()
        await ticks(22)
        if not check(p.is_on_floor() and absf(p.position.y-5.9)<.06,"Down to existing landing apron from modeled pitch"):return
    if not check(await walk(Vector3(-22.,0.,-2.20),.31),"Return to same street down the unchanged original ramp"):return
    snap("D-13-return-street")
