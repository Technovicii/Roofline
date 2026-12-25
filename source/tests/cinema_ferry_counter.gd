extends "res://tests/cinema_ferry_walk.gd"
func run():
 await launch_game()
 game.settings.options.quality=1
 game.settings._apply("quality")
 if not await start_harbour():quit(2);return
 game.hud.hide()
 story.ui.hide()
 var asset:=story.stage.find_child("FerryWorks",true,false) as Node3D
 if not check(asset!=null,"live ferry structure"):quit(4);return
 print("TICKET VARIANT ",asset.scene_file_path)
 if await walk(0.,7.45) and await walk(-.05,1.14) and await walk(-3.66,.28) and await walk(-4.17,-5.29):
  if not p.first_person:await tap(KEY_V)
  check(p.first_person and root.get_camera_3d()==p.camera,"original first-person camera")
  await frame("ticket-window",Vector3(-.949,0,-.315),.128)
 await report("FERRY_COUNTER")
