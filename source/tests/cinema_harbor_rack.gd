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
   if tick==1 and step==2:record_frame(label+"-step2")
   if p.state=="hang":
    grabbed=true
    cling+=1
    key(KEY_E,false)
    if cling==6 and step!=1:record_frame(label+"-grip"+str(step))
    if cling==8:
     key(KEY_SPACE,true)
     if step==1 and not snap:
      record_frame(label+"-catch")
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
func run():
 await launch_game()
 game.settings.options.quality=2
 game.settings._apply("quality")
 if not await visit(1):
  quit(2)
  return
 game.hud.hide()
 story.ui.hide()
 var w:Node3D=story.stage
 var rack:=w.get_node_or_null("HarborFreightWall")
 if not check(rack!=null,"separate service rack"):quit(3);return
 check(rack.find_children("*","CollisionShape3D",true,false).size()==3,"3 static members")
 check(rack.find_children("*","MeshInstance3D",true,false).size()==4,"four Blender surfaces")
 check(w._static.get_child_count()==1769,"all original fixtures retained")
 if "bands" in args:
  for fast in [false,true]:
   for lateral in [-.249,0.,.249]:
    for aim in [-.131,0.,.131]:
     await ready_at(STREET+Vector3(0,0,lateral),Vector3.RIGHT)
     await ascend("speed%s lane%.3f jump%.3f"%[str(fast),lateral,aim],aim,fast)
  await report("PORT_FREIGHT_BANDS")
  return
 if opengl and "photos" in args and not "quay" in args:
  await ready_at(Vector3(-65.7,0.,-117.7),Vector3(.672,0.,1.))
  p.pitch=.296
  await ticks(20)
  record_frame("wall")
 for i in ([0,1] if "both" in args else [0]):
  var want:bool=i==1
  if p.first_person!=want:await tap(KEY_V)
  if "quay" in args:
   if not await traverse_quay():break
  else:await ready_at(STREET,Vector3.RIGHT)
  p.pitch=.133
  await ticks(14)
  record_frame(str(i)+"-approach")
  if not await ascend(str(i)):break
  if "quay" in args:
   if not await walk(-58.7,-102.55):break
   await face(Vector3.BACK)
   await ticks(8)
  record_frame(str(i)+"-roof")
  if "quay" in args:
   await walk(-66.33,-102.55,2.)
   await ticks(86)
   check(p.is_on_floor() and absf(p.position.y)<.1 and p.position.x< -64. and p.position.z< -99.,"street return west of gallery")
   break
 await report("PORT_FREIGHT")
