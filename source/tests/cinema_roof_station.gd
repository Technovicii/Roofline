extends "res://tests/v64_pilot.gd"
## Full F5 selection from spawn using the real controls. All four ascents,
## the interrupted crossing and second approach use unmodified controls.
const STREET := Vector3(29.4,0.,-43.16)
var out:=""
var snapshot={}
var verbosity:=false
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
            key(KEY_SPACE,hangs==6)
            if hangs==3:plate(tag+"-grip")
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
    capture("03-platform")
    if not await repair():return false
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
        await report("ROOF_STATION")
        return
    out=OS.get_environment("OUT")
    if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
    var stage:Node=story.stage
    var loads=[]
    for c:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        if c.has_meta("cinema_station_bearing"):loads.append(c.get_meta("cinema_station_bearing"))
    if not check(loads.size()==3,"three additional contacts "+str(loads)):
        await report("ROOF_STATION")
        return

    if await approach() and await code_card() and await retry_run():
        await route()
    await report("ROOF_STATION")

func street(dir:Vector3,coordinate:float)->bool:
    await face(dir)
    key(KEY_W)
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
    return check(absf(p.position.dot(dir)-value)<.24 and absf(p.position.y)<.09,"street "+str(dir)+" "+str(coordinate))
func approach()->bool:
    for lane in [[Vector3.FORWARD,38.65],[Vector3.RIGHT,48.27],[Vector3.FORWARD,-27.82],[Vector3.LEFT,45.38],[Vector3.FORWARD,-46.08],[Vector3.LEFT,29.4]]:
        if not await street(lane[0],lane[1]):return false
    await face(Vector3.BACK)
    await tilt(.231)
    await ticks(12)
    plate("00-wall")
    await tilt(-.046)
    if not await street(Vector3.BACK,-43.16):return false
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
        await ticks(1)
    await ticks(35)
    if not check(p.is_on_floor() and absf(p.position.y)<.08 and p.position.x>35.63 and p.position.x<41.,"miss lands on original street"):return false
    for lane in [[Vector3.FORWARD,-45.65],[Vector3.LEFT,29.4],[Vector3.BACK,-43.16]]:
        if not await street(lane[0],lane[1]):return false
    return check(p.position.distance_to(STREET)<.27,"return on foot without reset")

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
