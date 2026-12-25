extends "res://tests/v64_pilot.gd"
## Full F5 selection from spawn using the real controls. All four ascents,
## the interrupted crossing and second approach use unmodified controls.
const STREET := Vector3(29.4,0.,-43.16)
var out:=""
var snapshot={}
var verbosity:=false
var distance_walked:=0.
func tilt(target:float)->void:
    if opengl:
        var ev:=InputEventMouseMotion.new()
        ev.screen_relative=Vector2(0.,(p.pitch-target)/p.sensitivity)
        ev.relative=ev.screen_relative
        Input.parse_input_event(ev)
        Input.flush_buffered_events()
    else:p.pitch=target
func _initialize():run.call_deferred()
func plate(label:String):
    if not opengl or snapshot.has(label) or out.is_empty():return
    snapshot[label]=true
    RenderingServer.force_draw(false,1./60.)
    var frame=root.get_texture().get_image()
    if frame!=null:frame.save_jpg(out.path_join(label+".jpg"),.975)
func face(direction:Vector3):
    var a:=atan2(-direction.x,-direction.z)
    for i in 43:
        if turn(a,12.):break
        await ticks(1)
    await ticks(3)
func cross(tag:String,dir:Vector3,top:float,boundary:float,jump_distance:float=0.,sprint:bool=false)->bool:
    await face(dir)
    var jumped:=false
    var hangs:=0
    var last=""
    var history:Array[String]=[]
    key(KEY_SHIFT,sprint)
    key(KEY_W)
    for i in 166:
        var pos:Vector3=p.position
        var d:float=boundary-pos.dot(dir)
        if p.state!=last:
            history.append(str(p.state))
            if verbosity:print(tag," frame ",i," ",pos," state ",p.state," remaining ",d)
            last=p.state
        if p.is_on_floor() and absf(pos.y-top)<.07 and not p.state in ["climb","vault","hang"] and d<-.23:
            release()
            await ticks(19)
            print(tag," phases ",history)
            plate(tag)
            return check(absf(p.position.y-top)<.07 and p.is_on_floor(),tag+" stand")
        if i>4 and pos.y<top-2.67:break
        if p.is_on_floor() and d<=jump_distance and jump_distance>0 and not jumped:
            jumped=true
            key(KEY_SPACE)
        elif p.state=="hang":
            hangs+=1
            key(KEY_SPACE,hangs==17)
            if hangs==14:plate(tag+"-grip")
        else:key(KEY_SPACE,false)
        if p.state=="jump" and d>.63:plate(tag+"-leap")
        key(KEY_E,not p.state in ["vault","hang","climb"] and d<1.49)
        await ticks(1)
    release()
    return check(false,tag+" failed "+str(history))

func route()->bool:
    if not await cross("01-cabinet",Vector3.RIGHT,1.30,30.75):return false
    if not await cross("02-beam",Vector3.RIGHT,3.18,33.88):return false
    if not await cross("03-access",Vector3.RIGHT,5.27,37.85,2.97,true):return false
    await face(Vector3(.62,0.,1.).normalized())
    tilt(-.103)
    await ticks(12)
    plate("03-panel")
    if not await cross("04-roof",Vector3.BACK,7.05,-42.):return false
    return check(p.position.z>=-42. and p.position.z< -40. and p.position.x>37.9 and p.position.x<40.94,"original Clock Office roof")
func run():
    verbosity="verbose" in args
    await launch_game()
    game.settings.options.quality=2
    game.settings._apply("quality")
    await ticks(17)
    await tap(KEY_RIGHT)
    await tap(KEY_RIGHT)
    await tap(KEY_ENTER)
    for t in 540:
        if story.flow!="loading": break
        await process_frame
    await ticks(42)
    if story.flow=="dialog": await tap(KEY_ESCAPE)
    if not check(story.current==2 and story.flow=="play" and p.position.distance_to(Vector3(0.,0.,40.))<.09,"F5 native selection and station spawn"):
        await report("VENT_CLOCK")
        return
    out=OS.get_environment("OUT")
    if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
    var stage:Node=story.stage
    var loads=[]
    for c:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        if c.has_meta("cinema_station_bearing"):loads.append(c.get_meta("cinema_station_bearing"))
    if not check(loads.size()==3,"three additional contacts "+str(loads)):
        await report("VENT_CLOCK")
        return
    game.hud.hide()
    story.ui.hide()
    if await approach() and await retry_run():
        await route()
    await report("VENT_CLOCK")

func street(dir:Vector3,coordinate:float)->bool:
    await face(dir)
    key(KEY_W)
    var origin:Vector3=p.position
    var value:float=coordinate*(dir.x+dir.z)
    var prior:Vector3=p.position
    var timeout_ticks:=0
    for i in 830:
        if value-p.position.dot(dir)<.386:break
        if p.position.distance_to(prior)<.0013:timeout_ticks+=1
        else:timeout_ticks=0
        if timeout_ticks>35:break
        prior=p.position
        await ticks(1)
    release()
    await ticks(17)
    distance_walked+=origin.distance_to(p.position)
    return check(absf(p.position.dot(dir)-value)<.24 and absf(p.position.y)<.09,"street "+str(dir)+" "+str(coordinate))
func approach()->bool:
    for lane in [[Vector3.FORWARD,38.65],[Vector3.RIGHT,48.27],[Vector3.FORWARD,-27.82],[Vector3.LEFT,45.38],[Vector3.FORWARD,-46.08],[Vector3.LEFT,29.4]]:
        if not await street(lane[0],lane[1]):return false
    await face(Vector3(.824,0.,1.).normalized())
    tilt(.192)
    await ticks(12)
    plate("00-wall")
    tilt(-.046)
    if not await street(Vector3.BACK,-43.16):return false
    print("measured street approach: ",snappedf(distance_walked,.01)," m, no respawn")
    return check(p.position.distance_to(STREET)<.27,"reach cable counter on foot")
func retry_run()->bool:
    if not await cross("01-cabinet",Vector3.RIGHT,1.30,30.75):return false
    if not await cross("02-beam",Vector3.RIGHT,3.18,33.88):return false
    # Deliberately walk off the raised beam without a jump or grip.
    key(KEY_W)
    for i in 64:
        if p.position.x>35.94:break
        await ticks(1)
    release()
    for i in 125:
        if p.is_on_floor() and absf(p.position.y)<.05:break
        if p.position.y<1.36:plate("02-missed")
        await ticks(1)
    await ticks(3)
    plate("02-street")
    await ticks(32)
    if not check(p.is_on_floor() and absf(p.position.y)<.08 and p.position.x>35.63 and p.position.x<41.,"miss lands on original street"):return false
    for lane in [[Vector3.FORWARD,-45.65],[Vector3.LEFT,29.4],[Vector3.BACK,-43.16]]:
        if not await street(lane[0],lane[1]):return false
    return check(p.position.distance_to(STREET)<.27,"return on foot without reset")
