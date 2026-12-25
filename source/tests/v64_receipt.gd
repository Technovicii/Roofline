extends "res://tests/v64_journal.gd"
## Lightweight dialog target matrix; full entry and interactions are in
## v64_receipt_live.gd. Keep this test runnable without a 3D main scene.
const Desk = preload("res://game/openstory/handoff.gd")
const UI = preload("res://game/openstory/display.gd")
const Jobs = preload("res://game/openstory/cases.gd")
class Host extends Node:
	var ui: CanvasLayer
	var reduced := false
	func reduce_motion() -> bool: return reduced

func _run() -> void:
	s=Host.new()
	s.ui=UI.new()
	root.add_child(s)
	s.add_child(s.ui)
	s.ui.setup(s)
	folder=OS.get_environment("YH_PHOTOS")
	var records=Jobs.districts()
	var bare := DisplayServer.get_name()=="headless"
	for dim in ([Vector2i(1280,720)] if bare else [Vector2i(800,450),Vector2i(1366,768),Vector2i(1920,1080)]):
		root.size=dim
		dimensions=dim.x
		s.reduced=dim.x!=1366
		await _step(5)
		for d in 3:
			for j in 3:
				if (d==2 and j!=1):
					_check(Desk.receipt(d,j,records[d],false).is_empty(),"no blank form")
					continue
				if "draft" in OS.get_cmdline_user_args() and (not [Vector2i(0,2),Vector2i(2,1)].has(Vector2i(d,j))): continue
				var task:Dictionary=records[d].tasks[j]
				for done in [false,true]:
					var receipt:=Desk.receipt(d,j,records[d],done)
					_check(not receipt.is_empty(),"actual model available")
					if receipt.is_empty():continue
					var lines: String=(str(task.done)+"\n21.60 秒  /  追平纪录  /  全程无复位" if done else str(task.after_a)+"\n"+str(task.step_b)+"\n不限时。复位不丢货，个人用时加 5 秒。")
					var options := [{"label":"继续探索","action":func(): pass,"strong":true},{"label":"回到主线" if done else "查看手记","action":func(): pass}]
					s.ui.dialog(task.title,"委托完成" if done else "现场",lines,options,receipt)
					await _step(18)
					var name := str(receipt.path).get_file().get_basename()+("-done" if done else "-start")
					_bounds(name)
					var icon = s.ui.screen.find_child("DeskPrint",true,false)
					_check(icon and icon.proof!=null and not s.ui.overlay.visible,"one printed item")
					var area: Rect2=s.ui.screen.get_child(0).get_global_rect()
					var controls=s.ui.screen.find_children("*","Button",true,false)
					_check(controls.size()==2 and controls[0].has_focus(),"first option focus retained")
					_check(area.end.y<=root.get_visible_rect().end.y-4. and area.encloses(icon.get_global_rect()),"panel within lower margin")
					for n in s.ui.screen.find_children("*","Label",true,false):
						if n.is_visible_in_tree():
							_check(not n.get_global_rect().intersects(icon.get_global_rect()) and area.encloses(n.get_global_rect()),"separate print and text")
					if not bare and folder!="" and (dimensions==1366 or (d==2 and not done)):
						RenderingServer.force_draw(false)
						var sample := root.get_texture().get_image()
						_check(sample.save_jpg(folder.path_join("%d_%s.jpg"%[dimensions,name]),.96)==OK,"photo captured")
					s.ui.close()
					await _step(3)
					_check(not is_instance_valid(icon) and s.ui.screen==null,"no image after dismiss")
	s.free()
	print("V64_RECEIPT %s/%s"%[checks-failed,checks])
	quit(1 if failed else 0)
