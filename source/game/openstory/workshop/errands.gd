extends RefCounted
## The street card and the high receiver form one optional errand. The map
## follows whichever half is current. Old anchors, collision and saves stay put.
const Puzzle=preload("res://game/openstory/workshop/relay_state.gd")
const RepairDesk=preload("res://game/openstory/workshop/relay_panel.gd")
const ART="res://assets/cinema_roofrelay/RelayCards.glb"
const POS:=[Vector3(-31.69,1.37,-16.24),Vector3(-62.45,1.20,-108.53),Vector3(29.40,1.26,-42.23),Vector3(-36.49,6.404,-23.6),Vector3(-58.7,9.135,-101.15),Vector3(40.20,6.39,-42.25)]
const STAND:=[Vector3(-30.40,0.,-16.24),Vector3(-62.45,0.,-109.64),Vector3(29.4,0.,-43.16),Vector3(-35.17,6.40,-23.6),Vector3(-58.7,9.13,-102.55),Vector3(40.2,5.27,-43.59)]
const FRONT:=[Vector3.RIGHT,Vector3.FORWARD,Vector3.FORWARD]
const SEEK:=["药房东墙、织院对门的街面信号牌。","北堤黄帆楼以东，到临海那面墙下读表。","先看钟楼广播台北墙西端的街面配线牌。"]
const VIA:=["沿药房外墙抓窗沿，跳到对面布廊，再斜跳回药房屋顶。","从北堤西侧沿架子往东攀上屋顶，在南边找检修盘。","沿钟楼北墙从检修箱往东，登上第三层平台。"]
const READ:=["门口点亮了 1、3、5 号。上药房屋顶开气窗。","潮表已记下。去北堤架子上方的检修盘。","已抄下配线图。沿外墙上第三层平台。"]
var d:=-1
var heard:Dictionary={}
var done:Dictionary={}
var plans:Dictionary={}
var front:Node3D
var receiver:Node3D
func detach()->void:
	d=-1
	front=null
	receiver=null
func install(s,desk)->void:
	detach()
	if not ResourceLoader.exists(ART):return
	d=s.current
	var source:Node3D=load(ART).instantiate()
	front=Node3D.new()
	front.name="StreetCode"
	front.position=POS[d]
	front.rotation.y=atan2(FRONT[d].x,FRONT[d].z)
	receiver=Node3D.new()
	receiver.name="RoofRepair"
	receiver.position=POS[d+3]
	receiver.rotation.y=front.rotation.y
	if d<2:receiver.rotation.x=-PI*.5
	var street_parts:=["Card%d"%d,"Read%d"%d]
	var upper_parts:=["Plate%d"%d,"Lit%d"%d]
	match d:
		0:
			for i in 5:upper_parts.append_array(["Leaf%d"%i,"Vent%d"%i])
		1:
			upper_parts.append("Arrow")
			for i in 12:upper_parts.append("Tick%d"%i)
		2:
			for i in 5:upper_parts.append("Tile%d"%(i+1))
	for high in [false,true]:
		var parts:Array=upper_parts if high else street_parts
		var fixture:=receiver if high else front
		var center:Vector3=source.find_child(parts[0],true,false).position
		for title:String in parts:
			var component:=source.find_child(title,true,false) as MeshInstance3D
			component.owner=null
			component.get_parent().remove_child(component)
			component.position-=center
			component.material_override=desk.kit_mat
			component.visibility_range_end=40.
			component.visibility_range_end_margin=2.
			fixture.add_child(component)
		s.stage.add_child(fixture)
	source.free()
	if not plans.has(d):plans[d]=Puzzle.new(d)
	for step in [d,d+3]:
		s.nav.book[desk.ID[6+step]]={"landmark":Puzzle.TITLES[d]+(" · 读信号" if step==d else " · 检修"),"approach":(SEEK[d] if step==d else VIA[d])+"站稳后面向装置按 Enter。"}
	_sync(desk)
func _sync(desk)->void:
	if d<0 or not is_instance_valid(receiver):return
	var green=desk._gem(Color("#1bdb74"))
	var gold=desk._gem(Color("#ffa02c"))
	var off=desk._gem(Color("#1b242b"))
	var q:Puzzle=plans[d]
	front.get_node("Read%d"%d).material_override=green if heard.has(d) else gold
	receiver.get_node("Lit%d"%d).material_override=green if done.has(d) else (gold if heard.has(d) else off)
	match d:
		0:
			for i in 5:
				receiver.get_node("Leaf%d"%i).rotation.y=1.04 if q.values[i] else 0.
				receiver.get_node("Vent%d"%i).material_override=green if q.values[i] else off
		1:
			receiver.get_node("Arrow").rotation.z= -TAU*q.hand/12.
			for i in 12:
				var first:=i in [2,3]
				var second:=i in [7,8]
				var scored:bool=(first and q.values.size()>0) or (second and q.values.size()==2)
				receiver.get_node("Tick%d"%i).material_override=green if scored else (gold if first or second else off)
		2:
			for i in 6:
				if q.values[i]==0:continue
				receiver.get_node("Tile%d"%q.values[i]).position=Vector3((i%3-1)*.228,.111 if i<3 else -.111,.114)
func _active()->int:
	return d+3 if heard.has(d) else d
func is_current(s,desk,id:String)->bool:
	return d>=0 and s.current==d and id in [desk.ID[d+6],desk.ID[d+9]]
func focus(s,desk)->void:
	s.nav.override=desk.ID[6+_active()]
	s.nav.custom=STAND[_active()]
	s.nav.via=""
	s.nav.show_nav=true
func offer(s,desk,at:Vector3,forward:Vector3)->String:
	if d<0 or s.flow!="play" or s.p.state!="idle":return ""
	for step in [d,d+3]:
		var shift:Vector3=at-POS[step]
		if absf(at.y-STAND[step].y)>.29:continue
		shift.y=0.
		if shift.length_squared()>5.76 or shift.dot(FRONT[d])<.12:continue
		if absf(shift.dot(FRONT[d].cross(Vector3.UP)))>1.56:continue
		if -forward.dot(shift.normalized())<.54 or not s.can_watch() or s.p.glide.active:continue
		if d==0 and s.stage.has_meta("v64_loom") and s.stage.get_meta("v64_loom").active:continue
		for action in desk.MOVES:
			if Input.is_action_pressed(action):return ""
		var target:Vector3=POS[step]+(Vector3.UP*.09 if step in [3,4] else FRONT[d]*.12)
		var test:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.32,target,1,[s.p.get_rid()])
		if not s.stage.get_world_3d().direct_space_state.intersect_ray(test).is_empty():continue
		return desk.ID[6+step]
	return ""
func caption(desk,id:String)->String:
	var action:="读街面信号"
	if desk.ID.find(id)>=9:
		action=("再玩一次" if done.has(d) else "检修") if heard.has(d) else "查看信号牌位置"
	return "%s   %s  ·  %s"%[desk.Keys.caption("grab"),action,Puzzle.TITLES[d]]
func act(s,desk,id:String)->void:
	if not is_current(s,desk,id):return
	var high:bool=desk.ID.find(id)>=9
	if not high or not heard.has(d):
		if not high:heard[d]=true
		if s.nav.show_nav and (s.nav.override=="" or is_current(s,desk,s.nav.override)):focus(s,desk)
		if not s._clean:s.ui.toast(READ[d] if not high else SEEK[d])
		_sync(desk)
		return
	var q:Puzzle=plans[d]
	if done.has(d):q=Puzzle.new(d)
	var panel:=RepairDesk.new()
	panel.unit=q
	panel.still=s.reduce_motion()
	panel.synced.connect(_play_sync.bind(desk,panel))
	panel.dismissed.connect(_end.bind(s,desk,panel))
	s._modal("workshop")
	s.ui.instrument_panel(panel)
	_play_sync(desk,panel)
func _play_sync(desk,panel)->void:
	var saved:Puzzle=plans[d]
	plans[d]=panel.unit
	_sync(desk)
	if done.has(d):receiver.get_node("Lit%d"%d).material_override=desk._gem(Color("#ffa02c"))
	plans[d]=saved
func _end(success:bool,s,desk,panel)->void:
	if s.flow!="workshop" or s.ui.screen!=panel:return
	if success and panel.unit.valid():
		plans[d]=panel.unit
		done[d]=true
		s.nav.reached(desk.ID[9+d])
	_sync(desk)
	s.resume()
	if success and not s._clean:s.ui.toast(Puzzle.FINAL[d])
func add_button(s,desk,ui,row)->void:
	if d<0:return
	var id:String=desk.ID[6+_active()]
	var b:Button=ui._chip(Puzzle.TITLES[d],s.chart_pin.bind(id,STAND[_active()]),row,s.nav.current()==id)
	b.tooltip_text=Puzzle.FINAL[d] if done.has(d) else (VIA[d] if heard.has(d) else SEEK[d])
	b.accessibility_name="外墙检修 · "+Puzzle.TITLES[d]
	b.add_theme_color_override("font_color",ui.MINT if done.has(d) else ui.ACCENT)
func add_pin(s,desk,pins:Array[Dictionary])->void:
	if d<0:return
	var id:String=desk.ID[6+_active()]
	if s.nav.override!=id:pins.append({"id":id,"kind":"place","label":Puzzle.TITLES[d],"position":STAND[_active()]})
