extends SceneTree
const Player=preload("res://game/player.gd")
const Keys=preload("res://game/keybindings.gd")
var failed:=0
var ticks:=0
var runner
var held={}
func _initialize():
 call_deferred("run")
func set_key(action:String,on:bool):
 if held.get(action,false)==on:return
 held[action]=on
 if on:Input.action_press(action)
 else:Input.action_release(action)
func wait_frames(n:int):
 for i in n:
  ticks+=1
  await physics_frame
func stop():
 for name in held:set_key(name,false)
 await wait_frames(25)
func go(goal:Vector3):
 for j in 250:
  var off:Vector3=goal-runner.position
  if Vector2(off.x,off.z).length()<.35:break
  set_key("left",off.x<-.23)
  set_key("right",off.x>.23)
  set_key("forward",off.z<-.23)
  set_key("back",off.z>.23)
  await wait_frames(1)
  if runner.position.y<-.73:break
 await stop()
 var err:float=runner.position.distance_to(goal)
 if err>.49:
  print("FAIL at ",runner.position," target ",goal," state ",runner.state)
  failed+=1
  return false
 return true
func run():
 Keys.install(Keys.DEFAULTS)
 var maps=["oldtown","shipyard","observatory"]
 var routes=["VGSVGV","GVGSGV","VGVSGV"]
 var walks=[Vector4(12,173,188,200),Vector4(-11,54.4,73,87.6),Vector4(-12,211,219,229)]
 for i in 3:
  var z=load("res://assets/v6/districts/"+maps[i]+".glb").instantiate()
  root.add_child(z)
  var staticbody=StaticBody3D.new()
  z.add_child(staticbody)
  var count=0
  for marker in z.find_children("COL_*","Node3D",true,false):
   var box=BoxShape3D.new()
   box.size=marker.global_basis.get_scale().abs()
   var c=CollisionShape3D.new()
   c.shape=box
   staticbody.add_child(c)
   c.global_position=marker.global_position
   count+=1
  runner=Player.new()
  root.add_child(runner)
  runner.respawn(Vector3(0,.1,0))
  await stop()
  print("Testing ",maps[i]," ",count," shapes")
  set_key("forward",true)
  set_key("sprint",true)
  var last=0
  var first_tick=ticks
  for frame in 1930:
   var d:float=-runner.position.z
   if d>=239.65 or runner.position.y<-.65:break
   var gap=20.+40.*last-d
   if last<6 and gap<3.42:
    if routes[i][last]=="S":set_key("crouch",true)
    else:set_key("jump",true)
    last+=1
   elif gap<34.:
    set_key("jump",false)
    set_key("crouch",false)
   if frame>3:set_key("sprint",false)
   await wait_frames(1)
  print("Main route -> ",runner.position," in ",ticks-first_tick," physics frames")
  if -runner.position.z<239.5:failed+=1
  await stop()
  var p=walks[i]
  for rev in [false,true]:
   var a=p.w if rev else p.y
   var b=p.y if rev else p.w
   runner.respawn(Vector3(0,.1,-a))
   await stop()
   for g in [Vector3(p.x,1.2,-a),Vector3(p.x,1.2,-p.z),Vector3(p.x,1.2,-b),Vector3(0.,0.,-b)]:
    var ok=await go(g)
    if not ok:break
   print("Side route via ",Vector3(p.x,1.2,-p.z)," returned at ",runner.position)
  await stop()
  runner.queue_free()
  z.queue_free()
  await wait_frames(3)
 print("QA ",ticks," driver frames; errors: ",failed)
 quit(failed)
