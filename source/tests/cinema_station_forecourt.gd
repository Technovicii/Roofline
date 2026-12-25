extends "res://tests/v64_pilot.gd"
## Both project variants run this same input; no staging movement or camera.
var out:String
var tally:=0
func _initialize()->void: run.call_deferred()
func snap(tag:String)->void:
    var cam:=root.get_camera_3d()
    print("MARCH ",tag," frame ",tally," player ",p.position," camera ",cam.global_position," yaw ",p.yaw," pitch ",p.pitch," state ",p.state)
    if opengl and not out.is_empty() and (not "two-plates" in args or tag in ["01-plaza","04-platform"]):
        RenderingServer.force_draw(false,1./60.)
        if not "two-plates" in args:RenderingServer.force_draw(false,1./60.)
        var frame:=root.get_texture().get_image()
        if frame!=null:frame.save_jpg(out.path_join(tag+".jpg"),.955)
func look(dir:Vector3,pitch:=.0)->void:
    var a:=atan2(-dir.x,-dir.z)
    for i in 43:
        if turn(a,9.):break
        await ticks(1)
        tally+=1
    if opengl:
        var ev:=InputEventMouseMotion.new()
        ev.screen_relative=Vector2(0.,(p.pitch-pitch)/p.sensitivity)
        ev.relative=ev.screen_relative
        Input.parse_input_event(ev)
        Input.flush_buffered_events()
    else:p.pitch=pitch
    await ticks(16)
    tally+=16
func march(dir:Vector3,end:float,label:String,sprint:=false,pitch:=.0)->bool:
    await look(dir,pitch)
    var target:=end*(dir.x+dir.z)
    var advance:=false
    key(KEY_W)
    key(KEY_SHIFT,sprint)
    for j in 880:
        if p.position.dot(dir)>=target-(.94 if sprint else .388):
            advance=true
            break
        await ticks(1)
        tally+=1
    if not label.is_empty():snap(label)
    release()
    await ticks(19)
    tally+=19
    return check(advance and p.is_on_floor() and absf(p.position.y)<.07 and absf(p.position.dot(dir)-target)<.74,"street walk to "+str(end))
func run()->void:
    out=OS.get_environment("OUT")
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    await ticks(17)
    await tap(KEY_RIGHT);await tap(KEY_RIGHT);await tap(KEY_ENTER)
    for t in 700:
        if story.flow!="loading":break
        await process_frame
    await ticks(42)
    if story.flow=="dialog":await tap(KEY_ESCAPE)
    if not check(story.current==2 and story.flow=="play" and p.position.distance_to(Vector3(0,0,40))<.12,"actual F5 selection and original spawn"):
        await report("FORECOURT")
        return
    game.hud.hide()
    story.ui.hide()
    if "B" in args:
        var art=story.stage.find_child("GlassClerestory",true,false)
        check(is_instance_valid(art),"new model present")
    await look(Vector3.FORWARD,.12)
    snap("01-plaza")
    if await march(Vector3.LEFT,-18.28,"") and await march(Vector3.FORWARD,26.96,""):
        await look(Vector3(.37,0.,-1.).normalized(),.155)
        snap("02-ticket-lodge")
        if await march(Vector3.RIGHT,.0,"") and await march(Vector3.FORWARD,14.88,"03-vault-approach",true,.098):
            if await march(Vector3.FORWARD,-18.05,"04-platform",true,-.034):
                if await march(Vector3.BACK,31.80,"",false,.006):
                    check(true,"walked both ways on original platforms with no placement")
    await report("FORECOURT")
