extends "res://tests/v64_pilot.gd"
## Full main scene, F5 Old Harbor. Replay the same measurements in both builds.
const VIEWS=[
 ["arrival",Vector3(0,0,17),Vector3(-.075,0,-1),.018],
 ["west", Vector3(-36,0,11),Vector3(-1,0,.53),.025],
 ["inner", Vector3(-34,9,3),Vector3(1,0,-.17),-.23],
 ["gate", Vector3(12,0,-7),Vector3(-.1,0,-1),.053],
 ["jetty", Vector3(-130,0,63),Vector3(-.15,0,1),.05],
 ["registry", Vector3(-132,11.3,100),Vector3(.95,0,-.36),-.185],
 ["cranes", Vector3(117,0,-49),Vector3(.1,0,-1),.109],
 ["beam", Vector3(117,19,-116),Vector3(-.1,0,-1),.05],
 ["relay",Vector3(117,14.2,-150),Vector3(0,0,-1),.3],
 ["service",Vector3(160.,8.38,-148.),Vector3(-1.,0.,-.16),.115],
 ["loft",Vector3(-146,10,-77),Vector3(.31,0,-1),-.19],
 ["east",Vector3(144,11.4,103),Vector3(-1,0,-.85),-.179],
 ["span", Vector3(0,24,153),Vector3(0,0,-1),-.19],
 ["close",Vector3(4.26,0,5.68),Vector3(.69,0,-1),.109],
 ["shop",Vector3(-3.82,0,-1.72),Vector3(-1,0,-.61),.102],
 ["ticket",Vector3(-132,0,88.74),Vector3(-1,0,.61),.155],
 ["front",Vector3(5.31,0,13.37),Vector3(.12,0,-1),.047],
 ["north",Vector3(117,14.2,-147),Vector3(-.52,0,-1),.069],
 ["harboroffice",Vector3(-10,0,-52),Vector3(.86,0,.69),.097],
]
var dest:=""
func _initialize():run.call_deferred()
func capture(id: String)->void:
 if not opengl:return
 var quick:=OS.get_environment("V7_FAST")=="1"
 if not quick:
  for i in 2:RenderingServer.force_draw(false,1./60.)
 var samples:=1 if quick else 3
 var start:=Time.get_ticks_usec()
 for i in samples:RenderingServer.force_draw(false,1./60.)
 var im:=root.get_texture().get_image()
 var duration:=(Time.get_ticks_usec()-start)/(samples*1000.)
 var vp:=root.get_viewport_rid()
 var typ:=RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
 var draws:=RenderingServer.viewport_get_render_info(vp,typ,RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var prims:=RenderingServer.viewport_get_render_info(vp,typ,RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
 var items:=RenderingServer.viewport_get_render_info(vp,typ,RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
 print("MEASURE ",id," ",draws," ",prims," ",items," ",duration)
 check(im.save_jpg(dest.path_join(id+".jpg"),.95)==OK,id)
func run():
 dest=OS.get_environment("V7_PROOF")
 if dest.is_empty():dest="user://V7HarborViews"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
 await launch_game()
 game.settings.options.quality=2
 game.settings.options.reduced_motion=false
 game.settings._apply("quality")
 game.settings._apply("reduced_motion")
 if not await visit(1):
  quit(1)
  return
 var w:Node3D=story.stage
 var dock:=w.find_child("V7PortWorks",true,false)
 print("NEW_HARBOR=",dock," SHAPES=",w._static.get_child_count())
 if dock:
  check(dock.find_children("*","MeshInstance3D",true,false).size()>0,"V7 art loaded")
  check(dock.find_children("*","CollisionObject3D",true,false).is_empty(),"No bodies")
  check(dock.find_children("*","CollisionShape3D",true,false).is_empty(),"No shapes")
 if opengl:
  game.hud.hide()
  story.ui.hide()
  for v in VIEWS:
   if not args.is_empty() and not v[0] in args and not "fp-"+v[0] in args:continue
   var want:bool=("fp-"+v[0] in args)
   if p.first_person!=want:await tap(KEY_V)
   check(p.first_person==want,"active view "+v[0])
   await ready_at(v[1],v[2])
   p.pitch=v[3]
   await ticks(20)
   capture(("fp-" if want else "")+v[0])
  if args.is_empty() or "glide" in args or "fp-glide" in args:
   var want:bool="fp-glide" in args
   if p.first_person!=want:await tap(KEY_V)
   check(p.first_person==want,"glide perspective")
   await ready_at(Vector3(117.,19.,-116.),Vector3(0,0,-1))
   p.pitch=.056
   await ticks(18)
   key(KEY_SHIFT)
   key(KEY_W)
   await ticks(18)
   key(KEY_SPACE)
   for i in range(4):
    await ticks(42)
    capture(("fp-" if want else "")+"glide-%d"%i)
   release()
 for quality in [3,0,1,2]:
  game.world.set_effects(quality,true,true,true)
  game.apply_graphics_profile(quality)
  await ticks(8)
  if dock:
   var live:=0
   for m in dock.find_children("*","MeshInstance3D",true,false):
    if m.visible:live+=1
   print("GRADE ",quality," ",dock.get_meta("tier",-1)," available ",live)
   check(dock.get_meta("tier",-1)==quality,"tier "+str(quality))
   var flag:ShaderMaterial=dock.get("_flags")
   check(bool(flag.get_shader_parameter("moving"))==(quality in [1,2]),"signal cloth in tier "+str(quality))
 if dock:
  var flag:ShaderMaterial=dock.get("_flags")
  for quiet in [true,false]:
   paused=true
   game.settings.options.reduced_motion=quiet
   game.settings._apply("reduced_motion")
   await process_frame
   paused=false
   await ticks(5)
   check(bool(flag.get_shader_parameter("moving"))!=quiet,"quiet signal cloth "+str(quiet))
 await report("PORT_VIEWS")
