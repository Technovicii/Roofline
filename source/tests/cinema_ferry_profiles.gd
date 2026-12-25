extends "res://tests/cinema_ferry_walk.gd"
func run():
 await launch_game()
 if not await start_harbour():quit(2);return
 var art:=story.stage.find_child("FerryWorks",true,false) as Node3D
 if not check(is_instance_valid(art),"candidate stage décor"):quit(4);return
 check(art.find_children("*","MeshInstance3D",true,false).size()==7,"all seven Blender batches")
 print("FERRY CUT ",art.get_meta("removed_trim_triangles",0))
 for i in [3,0,1,2,3,1]:
  game.world.set_effects(i,true,true,true)
  game.apply_graphics_profile(i)
  await ticks(8)
  check(is_instance_valid(art),"retains same play area at quality "+str(i))
 check(story.stage.find_child("NorthTidalOffice",true,false)!=null,"previous whole building B2 retained")
 check(story.stage.find_child("HarborFreightWall",true,false)!=null,"previous grab route retained")
 check(root.get_camera_3d()==p.camera,"unchanged actual camera")
 await report("FERRY_PROFILES")
