extends "res://tests/v64_pilot.gd"
## Starts on the floor, then uses only mapped keys and the pilot yaw helper.
## Dedicated physical-key test, including release/repress of Space at each catch.
const STREET:=Vector3(-66.4,0.,-109.64)
const EDGES:=[-63.8,-59.54,-54.52,-108.32]
const TOPS:=[3.10,5.33,7.57,9.13]
func _initialize():run.call_deferred()
func record_frame(tag:String):
 if not opengl or not "photos" in args:return
 RenderingServer.force_draw(false,1./60.)
 var image:=root.get_texture().get_image()
 var out:=OS.get_environment("V7_PROOF")
 if out.is_empty():out="user://"
 image.save_jpg(out.path_join("rack-"+tag+".jpg"),.963)
func ascend(label:String,delta:=0.,sprint:=false)->bool:
 var snap:=false
 for step in 4:
  var pressed:=-1
  var seen:=""
  var cling:=0
  var high:=0
  var grabbed:=false
  var up:=false
  if step==3:
   for j in 35:
    if turn(PI):break
    await physics_frame
  var take:float=([2.09,1.76,2.15,.91] if not sprint else [2.29,2.16,2.47,.91])[step]+delta
  key(KEY_W)
  key(KEY_SHIFT,sprint and step<3)
  for tick in 149:
   var remain:float=EDGES[step]-(p.position.x if step<3 else p.position.z)
   if seen!=p.state:
    print("RUN ",label," ",step," ",tick," ",p.state," ",p.position," remaining ",remain)
    seen=p.state
   if pressed<0 and remain<=take:
    pressed=tick
    key(KEY_SPACE,true)
    key(KEY_E,true)
   if pressed>=0 and tick==pressed+3:key(KEY_SPACE,false)
   if p.state=="hang":
    grabbed=true
    cling+=1
    key(KEY_E,false)
    if cling==8:
     key(KEY_SPACE,true)
     if step==1 and not snap:
      record_frame(label+"-catch")
      capture("03-grip")
      snap=true
    if cling==11:key(KEY_SPACE,false)
   if p.state=="climb":
    key(KEY_SPACE,false)
    up=true
   if p.is_on_floor() and p.state not in ["hang","climb"] and absf(p.position.y-TOPS[step])<.091:
    high+=1
    if high>=1:break
   if remain< -2.34 or p.position.y<(0. if step==0 else TOPS[step-1])-.82:break
   await physics_frame
  release()
  await ticks(9)
  if not check(grabbed and up and absf(p.position.y-TOPS[step])<.11 and p.is_on_floor(),label+" step "+str(step+1)):return false
  if step==0:record_frame(label+"-first")
  if step==2:record_frame(label+"-last")
 return check(record.count("抓住屋檐")>=4 and record.count("攀上屋顶")>=4 and p.position.z> -108.32,label+" four catches, free roof")
func face(direction:Vector3):
 var goal:=atan2(-direction.x,-direction.z)
 for i in 48:
  if turn(goal,7.5):break
  await physics_frame
func walk(x:float,z:float,accept:=.8)->bool:
 var goal:=Vector3(x,0,z)
 var diff:Vector3=(goal-p.position)*Vector3(1.,0.,1.)
 await face(diff)
 key(KEY_W,true)
 var previous:=diff.length()
 for j in 1050:
  await physics_frame
  var length:float=((goal-p.position)*Vector3(1.,0.,1.)).length()
  if length<.432 or length>previous+.064:break
  previous=length
 release()
 await ticks(14)
 return check(((goal-p.position)*Vector3(1.,0.,1.)).length()<accept,"walk "+str(goal))
func traverse_quay()->bool:
 if not check(p.position.distance_to(Vector3(0,0,17))<.2,"unassisted ferry spawn"):return false
 for goal in [Vector2(0.,-39.901),Vector2(-4.,-40.88),Vector2(-4.,-57.5),Vector2(-2.,-64.2),Vector2(-2.,-93.),Vector2(-66.4,-93.),Vector2(-66.4,-109.64)]:
  if not await walk(goal.x,goal.y):return false
 await face(Vector3.RIGHT)
 return true

func run()->void:
 await launch_game()
 if await start_map(1):
  if await traverse_quay() and await walk(-62.45,-109.64) and await code_card() and await walk(-66.4,-109.64):
   await face(Vector3.RIGHT)
   await ticks(12)
   if await ascend("north") and await walk(-58.7,-102.55) and await repair():
    await walk(-66.33,-102.55,2.)
    await ticks(86)
    check(p.is_on_floor() and absf(p.position.y)<.1 and p.position.x< -64. and p.position.z< -99.,"street return west of gallery")
 await report("ROOF_HARBOR")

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
