extends "res://tests/cinema_harbor_rack.gd"
func record_frame(tag:String):
 if "select" in args and not tag in ["hero-west","hero-catch","hero-grip3","hero-roof"]:return
 super.record_frame(tag)

func run():
 await launch_game()
 game.settings.options.quality=2
 game.settings._apply("quality")
 if not await visit(1):quit(2);return
 if "model" in args:
  var office:=story.stage.get_node_or_null("DistrictArt/NorthTidalOffice") as Node3D
  if not check(office!=null,"north office replacement"):quit(4);return
  check(office.get_meta(&"hidden_prior_triangles",0)==2574,"exact shell subtraction")
  check(office.find_children("*","MeshInstance3D",true,false).size()==6,"six editable mesh regions")
  check(office.find_children("*","CollisionObject3D",true,false).is_empty(),"same existing collision footprint")
  check(story.stage._static.get_child_count()==1769,"old fixtures unchanged")
  var rack=story.stage.get_node("HarborFreightWall")
  check(rack.find_children("*","CollisionShape3D",true,false).size()==3,"three extant climbing members")
 game.hud.hide()
 story.ui.hide()
 if not "quay" in args:
  await ready_at(Vector3(-69.95,0,-116.49),Vector3(.835,0,.55))
  p.pitch=.276
  await ticks(16)
  record_frame("hero-north")
  await ready_at(Vector3(-69.24,0,-96.64),Vector3(.87,0,-.492))
  p.pitch=.252
  await ticks(15)
  record_frame("hero-west")
  await ready_at(Vector3(-62.71,9.13,-100.08),Vector3(.87,0,-.48))
  p.pitch=-.131
  await ticks(12)
  record_frame("hero-roof")
  await ready_at(STREET,Vector3.RIGHT)
 else:
  if not await traverse_quay():quit(3);return
 p.pitch=.133
 await ticks(14)
 if await ascend("hero"):
  await walk(-58.7,-102.55)
  await face(Vector3.BACK)
  record_frame("hero-route-top")
  await walk(-66.33,-102.55,2.)
  await ticks(86)
  check(p.is_on_floor() and absf(p.position.y)<.1 and p.position.x< -64.,"street return")
 await report("PORT_HERO")
