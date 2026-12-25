extends "res://tests/cinema_harbor_rack.gd"
var active_frames:=0

func start_harbour()->bool:
 await ticks(17)
 await tap(KEY_RIGHT)
 await tap(KEY_ENTER)
 for t in 550:
  if story.flow!="loading":break
  await process_frame
 await ticks(49)
 if story.flow=="dialog":await tap(KEY_ESCAPE)
 return check(story.current==1 and story.flow=="play" and p.position.distance_to(story.stage.anchors.spawn)<.25,"original F5 spawn")

func frame(tag:String,dir:Vector3,pitch:=0.):
 await face(dir)
 if opengl:
  var e:=InputEventMouseMotion.new()
  e.screen_relative=Vector2(0,(p.pitch-pitch)/p.sensitivity)
  e.relative=e.screen_relative
  Input.parse_input_event(e)
  Input.flush_buffered_events()
 else:p.pitch=pitch
 await ticks(11)
 print("SHOT ",tag," ",p.position," heading ",p.yaw," pitch ",p.pitch," active=",root.get_camera_3d()==p.camera)
 if not "focus" in args or tag in ["02-tea","04-trestle"]:record_frame(tag)

func run():
 await launch_game()
 game.settings.options.quality=3 if "economy" in args else (1 if "balanced" in args else 2)
 if "economy" in args:root.msaa_3d=Viewport.MSAA_DISABLED
 game.settings._apply("quality")
 if not await start_harbour():quit(2);return
 var station:=story.stage.find_child("FerryWorks",true,false) as Node3D
 if "phase-c" in args:
  if not check(is_instance_valid(station),"Phase C actual asset loaded"):quit(4);return
  check(station.find_children("*","CollisionObject3D",true,false).is_empty(),"stage visuals have no collision")
 check(story.stage._static.get_child_count()==1769,"physical fixtures retained")
 var started:=Engine.get_physics_frames()
 game.hud.hide()
 story.ui.hide()
 await frame("01-spawn",Vector3(0,0,-1),.013)
 if await walk(0.,7.45) and await walk(4.31,6.47) and await walk(4.65,3.45):
  await frame("02-tea",Vector3(.89,0.,-.468),.043)
  if await walk(1.03,3.65) and await walk(-3.66,.28):
   await frame("03-tickets",Vector3(-.61,0.,-.807),.114)
   if await walk(-.05,1.14) and await walk(.03,-22.32) and await walk(.015,-27.05):
    await frame("04-trestle",Vector3(.18,0.,-.981),-.144)
    if await walk(0.02,-38.10):
     check(p.is_on_floor() and absf(p.position.y)<.08,"bridge joined north quay")
     check(p.position.distance_to(story.stage.anchors.exit)<1.0,"original gate access")
 print("FERRY SEQUENCE ",Engine.get_physics_frames()-started," physics ticks")
 await report("FERRY_WALK")
