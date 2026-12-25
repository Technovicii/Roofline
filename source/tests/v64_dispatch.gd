extends "res://tests/v64_journal.gd"
## A chapter card must reflect only the main report; side work and the
## optional reunion never lock or regress it. Runs without the 3D city.
const Jobs = preload("res://game/openstory/cases.gd")
const UI = preload("res://game/openstory/display.gd")
const Home = preload("res://game/openstory/homecoming.gd")

class Host extends Node:
	var current := 0
	var ui: CanvasLayer
	var game
	var home = Home.new()
	var active_state := []
	var index := -1
	var reduced := true
	var saved_at := -1
	func has_saved_foothold(d: int) -> bool: return saved_at==d
	func reduce_motion() -> bool: return reduced
	func ending_available() -> bool:
		for row in active_state:
			if not int(row[0])&4: return false
		return true
	func travel(x: int) -> void: index=x
	func resume() -> void: index=3
	func ending() -> void: index=4
	func _show_menu() -> void: index=5

func _run() -> void:
	s=Host.new()
	s.game=s
	s.ui=UI.new()
	root.add_child(s)
	s.add_child(s.ui)
	s.ui.setup(s)
	folder=OS.get_environment("YH_PHOTOS")
	var records=Jobs.districts()
	var samples := [
		[0,0,0,false], # fresh
		[8,8,8,false], # all accepted
		[9,9,9,false], # paperwork together
		[15,9,10,false], # station east was repaired first
		[15,15,8,false],
		[15,15,15,false], # optional visit
		[15,15,15,true]] # already visited
	var bare := DisplayServer.get_name()=="headless"
	for dim in ([Vector2i(1280,720)] if bare else [Vector2i(800,450),Vector2i(1366,768),Vector2i(1920,1080)]):
		root.size=dim
		dimensions=dim.x
		s.reduced=dim.x!=1366
		await _step(5)
		for n in samples.size():
			var row:Array=samples[n]
			s.current=n%3
			s.saved_at=s.current if n==1 else -1
			s.home.checked_in=row[3]
			s.active_state=[[row[0],15,0],[row[1],0,0],[row[2],8,9]]
			var snapshot: Array=s.active_state.duplicate(true)
			var returning:bool=n>1
			s.ui.shelf(records,s.active_state,returning)
			await _step(18)
			_bounds("board-"+str(n))
			var text:=""
			for label in s.ui.screen.find_children("*","Label",true,false):
				if label.visible: text+=label.text+"\n"
			var panel:Rect2=s.ui.screen.get_child(0).get_global_rect()
			_check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(panel),"board fits viewport")
			var entries=[]
			for button in s.ui.screen.find_children("*","Button",true,false):
				if "→" in button.text: entries.append(button)
			# A failed shelf build should fail this test, not throw on a
			# missing button and leave this SceneTree running forever.
			if entries.size()!=3 or not is_instance_valid(entries[s.current]):
				_check(false,"expected three district actions, got %d"%entries.size())
				s.ui.close()
				await _step(3)
				continue
			_check(s.ui._focus==entries[s.current],"retains district focus")
			_check(s.ui.screen.find_children("*","TextureRect",true,false).size()==3,"all original district photos")
			_check(text.contains(Jobs.dispatch_intro(s.active_state,s.home.checked_in)),"status headline")
			for d in 3:
				var predicted := Jobs.dispatch_card(records[d],row[d],n>=5,row[3])
				_check(text.contains(predicted[1]+"\n") and text.contains(predicted[2]+"\n"),"district %d matches actual flags"%d)
				var label:String=("继续探索 " if (returning or n==1) and d==s.current else "进入街区 ")+records[d].name
				_check(entries[d].accessibility_name==label,"district %d accessible"%d)
				entries[d].pressed.emit()
				_check(s.index==d,"district %d unlocked"%d)
			_check(s.active_state==snapshot,"read-only view")
			if n==1:_check(entries[s.current].tooltip_text.contains("落脚"),"current foothold described on a fresh shelf")
			if n==0:_check(text.count("已收到")==0 and text.count("可探索")==3,"side delivery never advances main plot")
			if n==3:_check("还差红炉厂" in text and "七号船在等灯" in text,"can repair station east first")
			if n>=5:
				_check(not ("药车堵" in text or "物资车还在等" in text or "雾里有船" in text),"resolved districts never show the old emergency")
				_check(text.count("已收到")==3,"side tasks stay optional")
				_check(("想回访" in text) != bool(row[3]),"reunion state has distinct message")
			if not bare and folder!="" and (dimensions==1366 or n in [1,3,5]):
				RenderingServer.force_draw(false)
				var sample := root.get_texture().get_image()
				_check(sample.save_jpg(folder.path_join("%d_dispatch_%d.jpg"%[dimensions,n]),.96)==OK,"photo captured")
			s.ui.close()
			await _step(3)
	s.free()
	print("V64_DISPATCH %d/%d"%[checks-failed,checks])
	quit(1 if failed else 0)
