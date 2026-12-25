extends RefCounted
## Side work for the current visit, completely outside the original quest,
## clock, checkpoint and ConfigFile schema. An idle offer has last priority.
const Mechanism = preload("res://game/openstory/workshop/engine.gd")
const Console = preload("res://game/openstory/workshop/console.gd")
const Keys = preload("res://game/keybindings.gd")
const ALLOY = preload("res://game/openstory/workshop/brass.gdshader")
const ART = "res://assets/cinema_workshop/StreetWorks.glb"
const Routes=preload("res://game/openstory/workshop/errands.gd")
var routes:=Routes.new()
const ID := ["@desk_tea","@desk_water","@desk_cargo","@desk_ferry","@desk_rail","@desk_clocks","@route_garden","@route_coast","@route_relay","@roof_garden","@roof_coast","@roof_relay"]
const MOUNT := [
	Vector3(-12.14,1.30,6.50),Vector3(-38.28,6.74,17.00),
	Vector3(111.47,20.25,-113),Vector3(10.53,1.29,6.52),
	Vector3(-11.94,1.28,21.5),Vector3(34,8.23,-31.99)
]
const FACE := [Vector3.RIGHT,Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.RIGHT,Vector3.BACK]
const FLOOR := [0.,5.65,19.,0.,0.,7.05]
const HINT := [
	"看广场西边的茶铺，天平装在茶罐架上。",
	"上旧钟街西边的屋顶，在水塔北侧找三只红阀门。",
	"登上 02 号吊机，控制台在顶层西侧的立柱上。",
	"找渡口东边仓库南面的双铜号。",
	"在南广场西边的售票亭，找朝向站台的四根红手柄。",
	"登上青钟厅以西的钟楼屋顶。双钟装在大钟下南侧的矮墙上。"
]
const MOVES := ["jump","crouch","dive","precision","left","right","forward","back"]
var finished:Dictionary={}
var memory:Dictionary={}
var mounts:Dictionary={}
var kit_mat:ShaderMaterial
var last_values:Dictionary={}
var lamp_materials:Dictionary={}

func standing(slot:int) -> Vector3:
	var spot:Vector3=MOUNT[slot]+FACE[slot]*1.6
	spot.y=FLOOR[slot]
	return spot

func unmount() -> void:
	routes.detach()
	mounts.clear()
	lamp_materials.clear()
	kit_mat=null

func install(s) -> void:
	unmount()
	if not ResourceLoader.exists(ART):
		push_error("Missing StreetWorks kit")
		return
	var art:Node3D=load(ART).instantiate()
	kit_mat=ShaderMaterial.new()
	kit_mat.shader=ALLOY
	kit_mat.set_shader_parameter("pitting",load("res://assets/materials/concrete_floor_02_diff.jpg"))
	kit_mat.set_shader_parameter("grain",load("res://assets/materials/concrete_floor_02_nor_gl.jpg"))
	# Private copy of directions: no new anchor, collision or story metadata.
	s.nav.book=s.nav.book.duplicate()
	for i in 2:
		var slot:int=s.current*2+i
		var base:=Node3D.new()
		base.name="StreetWorks%d"%slot
		base.position=MOUNT[slot]
		base.rotation.y=atan2(FACE[slot].x,FACE[slot].z)
		var housing:=art.find_child("Unit%d"%slot,true,false) as MeshInstance3D
		if not housing:
			base.free()
			push_error("Missing StreetWorks assembly %d"%slot)
			continue
		var center:=housing.position
		var parts:=["Unit%d"%slot,"Lens%d"%slot,"Dial%d_0"%slot,"Dial%d_1"%slot,"Dial%d_2"%slot,"TeaChest%d"%slot]
		for k in 7:parts.append("Part%d_%d"%[slot,k])
		for part:String in parts:
			var piece:=art.find_child(part,true,false) as MeshInstance3D
			if not piece:continue
			piece.owner=null
			piece.get_parent().remove_child(piece)
			piece.position-=center
			piece.visibility_range_end=50.
			piece.visibility_range_end_margin=3.
			piece.material_override=kit_mat
			base.add_child(piece)
		s.stage.add_child(base)
		mounts[slot]=base
		_refresh(s,slot)
	art.free()
	routes.install(s,self)

func _refresh(s,slot:int) -> void:
	var done:=finished.has(slot)
	var title:String=Mechanism.TITLES[slot]+(" · 已办" if done else "")
	var info: String = "本次探索已办好，还能再玩。" if done else "计时送货或挑战结束后再来。"
	s.nav.book[ID[slot]]={"landmark":title,"approach":HINT[slot]+"站稳后面向装置按 Enter。"+info}
	var positions:Array=Mechanism.INITIAL[slot]
	if done:positions=last_values[slot]
	elif memory.has(slot):positions=memory[slot].values
	_apply(slot,positions,done,-1)

func _gem(tint:Color)->StandardMaterial3D:
	if not lamp_materials.has(tint):
		var jewel:=StandardMaterial3D.new()
		jewel.albedo_color=tint
		jewel.emission_enabled=true
		jewel.emission=tint
		jewel.emission_energy_multiplier=.65 if tint!=Color("#1b242b") else 0.
		jewel.roughness=.17
		lamp_materials[tint]=jewel
	return lamp_materials[tint]

func _apply(slot:int,values:Array,done:bool,playing:int) -> void:
	if not mounts.has(slot) or not is_instance_valid(mounts[slot]):return
	var unit:Node3D=mounts[slot]
	var amber:=Color("#ffa02c")
	var mint:=Color("#1bdb74")
	var lens:=unit.get_node("Lens%d"%slot) as MeshInstance3D
	lens.material_override=_gem(mint if done else amber)
	var parts:Array[Node3D]=[]
	for j in 7:
		var part:=unit.get_node_or_null("Part%d_%d"%[slot,j]) as Node3D
		if part:parts.append(part)
	match slot:
		0:
			var torque:=7.
			for j in 3:torque-=float(values[j]*Mechanism.MASS[j])
			var beam:=unit.get_node("Dial0_0") as Node3D
			beam.rotation.z=clampf(torque*.015,-.135,.135)
			for j in parts.size():
				if values[j]==0:parts[j].position=Vector3(.072*j-.072,-.193,.232)
				else:
					var offset:=Vector3(.263*values[j]+.042*(j-1),-.146,.018)
					parts[j].position=beam.transform*offset
		1:
			for j in parts.size():
				parts[j].rotation.z= -TAU*.115*values[j]
				unit.get_node("Dial1_%d"%j).rotation.z=1.45-2.90*values[j]/Mechanism.LIMIT[j]
		2:
			for j in parts.size():parts[j].position.y=-.107+.049*(values[j]-1)
			unit.get_node("Dial2_0").rotation.z=clampf((16-2*values[0]-3*values[1])*.12,-1.39,1.39)
		3:
			for j in parts.size():
				var light:=Color("#1b242b")
				if playing==j:light=amber
				elif j<values.size():light=mint if values[j]==Mechanism.TAPS[j] else Color("#ff6050")
				parts[j].material_override=_gem(light)
		4:
			for j in parts.size():parts[j].rotation.x= -.82 if values[j] else .82
		5:
			for j in 2:
				unit.get_node("Dial5_%d"%j).rotation.z= -TAU*values[j]/60.
				if j<parts.size():parts[j].rotation.z= -TAU*(9.+float(values[j])/60.)/12.

func offer(s,at:Vector3,forward:Vector3) -> String:
	if s.flow!="play":return ""
	for slot:int in mounts:
		var shift:Vector3=at-MOUNT[slot]
		if absf(at.y-FLOOR[slot])>.31:continue
		shift.y=0.
		if shift.length_squared()>5.76 or shift.dot(FACE[slot])<.1:continue
		if absf(shift.dot(FACE[slot].cross(Vector3.UP)))>1.12:continue
		if -forward.dot(shift.normalized())<.54 or not s.can_watch():continue
		if s.p.glide.active or s.p.state!="idle":continue
		if s.current==0 and s.stage.has_meta("v64_loom") and s.stage.get_meta("v64_loom").active:return ""
		for action in MOVES:
			if Input.is_action_pressed(action):return ""
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.37,MOUNT[slot]+FACE[slot]*.16,1,[s.p.get_rid()])
		if not s.stage.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
		return ID[slot]
	return routes.offer(s,self,at,forward)

func prompt(id:String) -> String:
	if ID.find(id)>=6:return routes.caption(self,id)
	var slot:=ID.find(id)
	return "%s   %s  ·  %s"%[Keys.caption("grab"),"再玩一次" if finished.has(slot) else "街坊小事",Mechanism.TITLES[slot]]

func open(s,id:String) -> void:
	if ID.find(id)>=6:
		routes.act(s,self,id)
		return
	var slot:=ID.find(id)
	if slot<0 or not mounts.has(slot):return
	if not memory.has(slot):memory[slot]=Mechanism.new(slot)
	s._modal("workshop")
	var panel:=Console.new()
	panel.model=memory[slot]
	panel.still=s.reduce_motion()
	panel.compact=slot!=4
	panel.operated.connect(_apply)
	_apply(slot,panel.model.values,false,-1)
	panel.dismissed.connect(_finish.bind(s,slot,panel))
	s.ui.instrument_panel(panel)

func _finish(success:bool,s,slot:int,panel:Control) -> void:
	if s.flow!="workshop" or panel!=s.ui.screen:return
	if success and panel.model.valid():
		last_values[slot]=panel.model.values.duplicate()
		finished[slot]=true
		memory.erase(slot)
		s.nav.reached(ID[slot])
		_refresh(s,slot)
		s.resume()
		if not s._clean:s.ui.toast(Mechanism.COMPLETION[slot])
	else:
		_refresh(s,slot)
		s.resume()

func journal(ui,row) -> void:
	var s=ui.story
	for slot:int in mounts:
		var here:bool=s.nav.current()==ID[slot]
		var button:Button=ui._chip(Mechanism.TITLES[slot],s.chart_pin.bind(ID[slot],standing(slot)),row,here)
		button.accessibility_name="街坊小事 · "+Mechanism.TITLES[slot]
		button.tooltip_text=Mechanism.COMPLETION[slot] if finished.has(slot) else Mechanism.PURPOSES[slot]
		button.add_theme_color_override("font_color",ui.MINT if finished.has(slot) else ui.ACCENT)

	routes.add_button(s,self,ui,row)

func add_pins(s,pins:Array[Dictionary]) -> Array[Dictionary]:
	for slot:int in mounts:
		if s.nav.override!=ID[slot]:
			pins.append({"id":ID[slot],"kind":"place","label":Mechanism.TITLES[slot],"position":standing(slot)})
	routes.add_pin(s,self,pins)
	return pins
