extends "res://tests/cinema_market_crossing_test.gd"
## Same fixed timestep and locally ordinary WASD/mouse/V. No direct transforms.
var meters:=0.
var prior:=Vector3.ZERO
func run()->void:
    if "baseline" in args:OS.set_environment("ROOFLINE_MARKET_C_VISUAL_REFERENCE","1")
    await launch_game()
    game.settings.options.quality=3 if "economy" in args else 2
    game.settings._apply("quality")
    if not await visit(0):
        await report("MARKET_STREET");return
    var frame_start:=Engine.get_physics_frames()
    var expected:=not "baseline" in args
    if not check(story.stage.has_node("MarketWestThresholds")==expected,"Correct A/B visual layer"):
        await report("MARKET_STREET");return
    if expected:
        var shell:Node3D=story.stage.get_node("MarketWestThresholds")
        var cuts:Array=shell.get_meta(&"old_visual_faces_cut",[])
        print("MARKET_VISUAL_CUTS ",cuts)
        print("MARKET_INSTANCES_HIDDEN ",shell.get_meta(&"old_visual_instances_trimmed",{}))
        check(cuts.size()>=2 and shell.find_children("*","CollisionObject3D",true,false).is_empty(),"Six fronts replace existing art only")
    await face(Vector3(-.58,0,1.))
    await ticks(25)
    snap("01-square")
    prior=p.position
    var rows=[
        [Vector3(-3.0,0,8.5),Vector3.LEFT,"",false],
        [Vector3(-11.5,0,10.5),Vector3.LEFT,"",false],
        [Vector3(-10.45,0,7.1),Vector3(-1.,0.,.04),"02-shop",true],
        [Vector3(-10.2,0,-.53),Vector3(-1.,0.,0.),"",false],
        [Vector3(-27.82,0,-.53),Vector3(-.76,0,-.61),"03-turn",false],
        [Vector3(-27.82,0,-12.22),Vector3(-.32,0,-1.),"04-loom",true],
        [Vector3(-30.4,0,-14.12),Vector3(-.44,0,-1.),"",false],
        [Vector3(-30.4,0,-16.24),Vector3(-.46,0,-1.),"05-apothecary",false],
        [Vector3(-30.4,0,-29.7),Vector3(.53,0,-.23),"06-roastery",false],
        [Vector3(-11.1,0,-29.7),Vector3(0,0,-1.),"",false],
        [Vector3(-12.51,0,-44.4),Vector3(0,0,-1.),"",false],
        [Vector3(-12.51,0,-51.75),Vector3(1.,0,.04),"",false],
        [Vector3(-1.1,0,-51.75),Vector3(1.,0,.063),"07-north",false],
        [Vector3(13.0,0,-51.5),Vector3(0.,0.,-1.),"",false],
        [Vector3(13.0,0,-43.1),Vector3(-1.,0,.062),"",false],
    ]
    for ins in rows:
        var at:Vector3=ins[0]
        var label:String=ins[2]
        if not check(await walk(at,.345),"Normal F5 street leg "+str(at)):
            await report("MARKET_STREET");return
        meters+=prior.distance_to(p.position)
        prior=p.position
        if not label.is_empty():
            if bool(p.first_person)!=bool(ins[3]):await tap(KEY_V)
            await face(ins[1])
            await ticks(26)
            print("STREET_CAMERA ",label," fov=",root.get_camera_3d().fov," yaw=",p.yaw," first_person=",p.first_person," frames=",Engine.get_physics_frames()-frame_start)
            snap(label)
    print("STREET_PATH_METRES ",meters," FIXED_FRAMES ",Engine.get_physics_frames()-frame_start)
    check(meters>111.,"Extended birth plaza through north lane traversal")
    await report("MARKET_STREET")

func snap(label:String)->void:
    if not opengl or shots.is_empty() or ("selected" in args and label not in args and label not in ["04-loom","06-roastery"]):return
    game.hud.hide()
    story.ui.hide()
    RenderingServer.force_draw(false,1./60.)
    var frame:=root.get_texture().get_image()
    if is_instance_valid(frame):
        var path:=shots.path_join(label+".jpg")
        var saved:=frame.save_jpg(path,.96)
        print("TRAVERSE_SHOT ",label," feet=",p.position," state=",p.state," camera=",root.get_camera_3d().global_position," image=",saved)
    game.hud.show()
    story.ui.show()
