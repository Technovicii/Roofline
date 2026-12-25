extends "res://tests/v64_dispatch.gd"
## The archive is always readable, with no optional quest, or with six.
## Actual main/interaction/prop state is separately covered by home_replies.
class LatePost extends Host:
	var districts:=Jobs.districts()
	var stage: Node
	var flow:="ending"
	func revisit(area:int)->void: index=area

func _run() -> void:
	s=LatePost.new()
	s.game=s
	s.ui=UI.new()
	root.add_child(s)
	s.add_child(s.ui)
	s.ui.setup(s)
	folder=OS.get_environment("YH_PHOTOS")
	var bare:=DisplayServer.get_name()=="headless"
	var sizes:=[Vector2i(1280,720)] if bare else [Vector2i(800,450),Vector2i(1366,768),Vector2i(1920,1080)]
	for dim in sizes:
		dimensions=dim.x
		root.size=dim
		await _step(5)
		for j in [0,1,2,3]:
			var responded:bool=j>=2
			var signed_off:int=6 if j%2 else 0
			s.reduced=j%2==0
			s.home.visited=7 if j else 0
			s.home.checked_in=responded
			s.stage=s if j else null
			s.index=-1
			s.ui.epilogue(Jobs.closing(responded,signed_off))
			await _step(18)
			_bounds("archive-%d"%j)
			var panel:Rect2=s.ui.screen.get_child(0).get_global_rect()
			var text:=""
			var pictures:Array=s.ui.screen.find_children("*","TextureRect",true,false)
			var buttons:Array=s.ui.screen.find_children("*","Button",true,false)
			for item in s.ui.screen.find_children("*","Label",true,false):
				if item.is_visible_in_tree():
					text+=item.text
					_check(panel.grow(1.).encloses(item.get_global_rect()),"label and visible panel bounds")
			_check(panel.grow(-.2).end.y<=root.get_visible_rect().end.y and panel.grow(-.2).end.x<=root.get_visible_rect().end.x,"archive contained")
			_check(("林渡：我也平安" in text)==responded,"personal reply only when player chose it")
			_check(("六张" in text)==bool(signed_off),"optional replies do not falsely appear")
			_check("奶粉" in text and "引航灯" in text and "电梯" in text and "整车药" in text and "候车厅" in text,"outcomes with a cause")
			_check(buttons.size()==4 and buttons[0].text.ends_with("已报平安" if responded else "可以报平安"),"speaking is distinct from sending a personal reply")
			for k in [1,2]:
				_check(buttons.size()==4 and not "平安" in buttons[k].text and buttons[k].text.ends_with("已见")==bool(j),"other visits unchanged")
			_check(pictures.size()==3,"actual desk and switch illustrations")
			for k in 3:
				if pictures.size()>k:
					_check(pictures[k].texture.resource_path.ends_with(Jobs.REPORTS[k][0]+".png"),"proof %d"%k)
			_check(buttons.size()==4 and buttons[0].has_focus(),"no new step in the archive")
			if not bare and folder!="" and j in [0,3]:
				RenderingServer.force_draw(false)
				var sample:=root.get_texture().get_image()
				_check(sample.save_jpg(folder.path_join("%d_archive_%d.jpg"%[dimensions,j]),.96)==OK,"captured archive")
			for k in buttons.size():
				buttons[k].grab_focus()
				await _tap(KEY_ENTER)
				_check(s.index==k,"control %d responds to Enter"%k)
			s.ui.close()
			await _step()
	s.free()
	print("V64_ARCHIVE %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
