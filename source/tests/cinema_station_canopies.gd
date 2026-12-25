extends "res://tests/v64_pilot.gd"
## Authentic F5 approach and same control sequence in the two variants.
var out:String
var tally:=0
func _initialize()->void:run.call_deferred()
func snap(tag:String)->void:
    var cam:=root.get_camera_3d()
    print("STATION_WALK ",tag," frame ",tally," player ",p.position," camera ",cam.global_position," yaw ",p.yaw," pitch ",p.pitch," state ",p.state)
    if "A" in args and FileAccess.file_exists(out.path_join(tag+".jpg")):return
    if "east-only" in args and tag!="03-waiting-east":return
    if opengl and not out.is_empty() and (not "close-only" in args or tag!="01-wide"):
        RenderingServer.force_draw(false,1./60.)
        var frame:=root.get_texture().get_image()
        if frame!=null:frame.save_jpg(out.path_join(tag+".jpg"),.955)
func look(dir:Vector3,pitch:=.0)->void:
    var a:=atan2(-dir.x,-dir.z)
    for i in 43:
        if turn(a,9.):break
        await ticks(1);tally+=1
    if opengl:
        var ev:=InputEventMouseMotion.new()
        ev.screen_relative=Vector2(0.,(p.pitch-pitch)/p.sensitivity)
        ev.relative=ev.screen_relative
        Input.parse_input_event(ev)
        Input.flush_buffered_events()
    else:p.pitch=pitch
    await ticks(16);tally+=16
func march(dir:Vector3,end:float,sprint:=false,pitch:=.0)->bool:
    await look(dir,pitch)
    var target:=end*(dir.x+dir.z)
    var advance:=false
    key(KEY_W)
    key(KEY_SHIFT,sprint)
    for j in 880:
        if p.position.dot(dir)>=target-(.94 if sprint else .388):
            advance=true
            break
        await ticks(1);tally+=1
    release()
    await ticks(19);tally+=19
    return check(advance and p.is_on_floor() and absf(p.position.y)<.07 and absf(p.position.dot(dir)-target)<.74,"walk to "+str(end))
func run()->void:
    out=OS.get_environment("OUT")
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    await ticks(17)
    await tap(KEY_RIGHT);await tap(KEY_RIGHT);await tap(KEY_ENTER)
    for t in 650:
        if story.flow!="loading":break
        await process_frame
    await ticks(42)
    if story.flow=="dialog":await tap(KEY_ESCAPE)
    if not check(story.current==2 and story.flow=="play" and p.position.distance_to(Vector3(0,0,40))<.12,"actual F5 selection and original spawn"):
        await report("CANOPIES")
        return
    game.hud.hide()
    story.ui.hide()
    if "B" in args or "B2" in args:
        var roof=story.stage.find_child("TicketCrown_West",true,false)
        check(is_instance_valid(roof),"new measured roof present")
    await look(Vector3.FORWARD,.09)
    snap("01-wide")
    if await march(Vector3.LEFT,-18.55) and await march(Vector3.FORWARD,26.90):
        await look(Vector3(.62,0.,-1.).normalized(),.245)
        snap("02-ticket-west")
        if await march(Vector3.RIGHT,15.69):
            await look(Vector3(-.14,0.,-1.).normalized(),.26)
            snap("03-waiting-east")
            if await march(Vector3.LEFT,.0) and await march(Vector3.FORWARD,8.30,true,.057):
                if await march(Vector3.FORWARD,-10.4,true,-.015):
                    check(true,"original door, station aisle and platform reached")
    print("PLAY_TICKS ",tally)
    await report("CANOPIES")
