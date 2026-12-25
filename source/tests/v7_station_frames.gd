extends "res://tests/v64_pilot.gd"
## Capture the real F5 district in a windowed Godot process; no custom camera or lights.
## Optional OUT = destination directory, and view names can be selected after --.
const VIEWS = [
["street",-174.7,0.,-18.,-.37,-1.,-.12], ["yard",-174.7,0.,-71.,-1.,.55,-.2],
["front",0.,0.,40.,0.,-1.,.055], ["turnstile",2.,0.,19.,-.12,-1.,-.106],
["arcade",.8,0.,3.,.3,-1.,.018],["gantry", 0.,4.8,0.,.60,-1.,.112],
["ward",-36.,0.,22.8,-.55,1.,-.01],["west",-143.,5.4,-32.,0.,-1.,.03], ["westgate",-143.,0.,-0.5,.02,-1.,-.22],
["blue",132.,0.,9.,0.,-1.,-.4],["inside",132.,15.2,-64.,0.,-1.,.179],["ring",0.,18.7,-121.8,-1.,-.1,.20],
["spire",-6.,23.6,-149.,.226,-1.,.1],["signal",2.,23.6,-184.,.11,-1.,-.034],
["express",127.,14.9,-188.,-.75,-1.,.016],
["northwing",-68.,10.1,-177.,-.49,.3,.061],
["post",106.,10.25,101.,0.,1.,.148],["vista",70.,17.5,201.5,-1.,.376,.08],
["tea",-69.83,0.,101.5,-1.,0.,.0],["rain",-95.,14.4,-177.,.23,-1.,.06],["curb", -178.25,0.,-32.1,-.61,-.2,-.10]]
func _initialize(): run.call_deferred()
func run():
    if DisplayServer.get_name()=="headless":
        push_error("This comparison needs a real OpenGL window.")
        quit(1)
        return
    await launch_game()
    game.settings.options.quality=2
    game.settings.options.reduced_motion=false
    game.settings._apply("quality")
    game.settings._apply("reduced_motion")
    if not await visit(2):
        quit(1)
        return
    var station=story.stage.find_child("NorthWorks*",true,false)
    if station: print("V7 found art ",station.name," active ",station.visible," with ",station.get_child_count())
    print("SHAPE COUNT ",story.stage.find_children("*","CollisionShape3D",true,false).size())
    game.hud.hide()
    story.ui.hide()
    var dir=OS.get_environment("OUT")
    if dir.is_empty(): dir = ProjectSettings.globalize_path("user://northworks_frames")
    if DirAccess.make_dir_recursive_absolute(dir)!=OK:
        push_error("Cannot write station captures to "+dir)
        quit(1)
        return
    print("North Works output: ",dir)
    for x in VIEWS:
        if args.size() and not x[0] in args:continue
        await ready_at(Vector3(x[1],x[2],x[3]),Vector3(x[4],0.,x[5]))
        p.pitch=-x[6]
        await ticks(22)
        RenderingServer.render_loop_enabled=true
        var t=Time.get_ticks_usec()
        await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        print(str([x[0],p.position,p.state,p.pitch,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),(Time.get_ticks_usec()-t)/2000.0]))
        var target=dir.path_join(str(x[0])+".jpg")
        var im=root.get_texture().get_image()
        if im.is_empty() or im.save_jpg(target,.96)!=OK:
            check(false,"rendered "+target)
        RenderingServer.render_loop_enabled=false
    await report("V7_STATION_PLATES")
