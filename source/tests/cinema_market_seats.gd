extends "res://tests/v64_pilot.gd"
## A/B capture fixture only. Exact same game with standard third-person camera.
## Usage: MARKET_V7_SHOTS=/tmp/market godot --fixed-fps 60 --disable-render-loop --script res://tests/cinema_market_seats.gd
const SEATS = {
    "27-bazaar":[Vector3(-9.91,0,-3.24),Vector3(-1,0,-.399),.111],
    "28-paper":[Vector3(10.32,0,8.64),Vector3(1,0,.52),.093],
    "29-buns":[Vector3(8.233,0,-6.519),Vector3(1,0,.55),.077],
    "30-ramp":[Vector3(0.,2.276,-10.316),Vector3(.031,0,-1.),.182],
    "31-jump":[Vector3(76.24,13.60,-149.56),Vector3(.46,0,-1.),.112],
    "23-breakfast":[Vector3(8.75,0,-4.18),Vector3(1,0,-.14),.072],
    "24-tea":[Vector3(-8.8,0,6.5),Vector3(-1,0,0),.056],
    "25-silk":[Vector3(9.55,0,10),Vector3(1,0,.093),.054],
    "26-plant":[Vector3(-9.3,0,-5.5),Vector3(-1,0,.03),.053],
    "01-spawn":[Vector3(-2.5,0,8), Vector3(.385,0,-1), .04],
    "02-mint":[Vector3(26.7,0,-9), Vector3(0.,0,-1.), .019],
    "03-quay":[Vector3(108.,0,-83),Vector3(-.4,0,-1), .05],
    "04-bell":[Vector3(80,13.6,-143.5),Vector3(0.,0,-1.), .20],
    "05-roof":[Vector3(20,5.9,-16.),Vector3(.45,0,-1), -.084],
    "06-tower":[Vector3(71,20,-106.7),Vector3(9.,0,-40.),.048],
    "07-east":[Vector3(31.8,0,-35),Vector3(.31,0,-1.),.10],
    "08-roofs":[Vector3(-144,24.74,146),Vector3(.617,0,-1.),-.183],
    "09-salt":[Vector3(139.,24.98,35.),Vector3(.54,0,-1.),-.15],
    "10-ferry":[Vector3(80.,0,-12.),Vector3(0.,0,-1.),.09],
    "11-landing":[Vector3(80.,17.4,-161),Vector3(.3,0,-1.),.136],
    "12-corner":[Vector3(14.,0,-12.),Vector3(-.3,0,-1.),.118],
    "13-adjacent":[Vector3(164.,0,-47.),Vector3(-1.,0,-.5),.218],
    "14-work":[Vector3(80.,7.4,-39.),Vector3(.0,0,-1.),-.135],
    "15-tank":[Vector3(-98.,14.95,40.),Vector3(.5,0,-1.),.117],
    "16-wing":[Vector3(79.,13.6,-145.),Vector3(.1,0,-1.),.22],
    "17-gallery":[Vector3(80,8.15,-51.8),Vector3(.34,0,-1.),.047],
    "18-console":[Vector3(-92.,14.95,38.),Vector3(-.9,0,.657),.18],
    "19-garden":[Vector3(-148.,11.75,-69.15),Vector3(.49,0,-1.),.012],
    "20-corner":[Vector3(29.7,5.90,-24.92),Vector3(.798,0,-.51),-.19],
    "21-side":[Vector3(35.55,0.,14.405),Vector3(.8,0,.279),.021],
    "22-ridge":[Vector3(80,13.6,-151.2),Vector3(.38,0,-1.),-.21]
}
func _initialize()->void:
    run.call_deferred()
func run()->void:
    var dst:=OS.get_environment("MARKET_V7_SHOTS")
    if dst.is_empty() or DisplayServer.get_name()=="headless":
        quit(2)
        return
    await launch_game()
    game.settings.options.quality=2
    game.settings.options.reduced_motion=false
    game.settings._apply("quality")
    game.settings._apply("reduced_motion")
    if not await visit(0):
        quit(3)
        return
    await ticks(45)
    game.hud.hide()
    story.ui.hide()
    for mark in SEATS:
        if args.size()>0 and not args.has(mark):continue
        var row: Array = SEATS[mark]
        await ready_at(row[0],row[1])
        p.pitch=row[2]
        await ticks(33)
        RenderingServer.render_loop_enabled=true
        await RenderingServer.frame_post_draw
        await RenderingServer.frame_post_draw
        var shot:=root.get_texture().get_image()
        RenderingServer.render_loop_enabled=false
        if not shot.is_empty():
            shot.save_jpg(dst.path_join(str(mark)+".jpg"), .962)
        print("V7_SHOT ", mark, " pos=", p.position, " camera=", root.get_camera_3d().global_position, " draw=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    game.hud.show()
    story.ui.show()
    await report("A_B_MARKET")
