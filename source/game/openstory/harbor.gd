extends RefCounted
## V6.4 • 共岸. Blender geometry is surveyed once, all movement is free in world space.
const PORTHOUSE := "res://assets/v64/harbor/quay.glb"
const Ferry = preload("res://game/openstory/harbor_ferry.gd")
const Sounding = preload("res://game/openstory/harbor_sounding.gd")
const Leaves = preload("res://game/openstory/harbor_leaves.gd")
const Wind = preload("res://game/openstory/harbor_wind.gd")
const ATLAS_REGIONS := [
	["water",-206,-188,206,188,""],
	["yard",-76,-36,-28,36,"西岸"],["yard",28,-36,76,36,"东岸"],
	["court",-76,-65,76,-36,""],["court",-76,36,-12,65,""],
	["court",-12,36,20,45,""],["court",20,36,76,65,""],["court",-16,-24,16,24,"内港"],
	["yard",-176,40,-90,125,""],["yard",-176,-20,-120,40,"西崖"],
	["yard",-154,-118,-90,-20,""],["yard",-176,-24,-154,-20,""],["yard",-176,-118,-154,-62,""],
	["water",-177,-62,-154,-24,"回水湾"],["court",-185.43,-58,-178.37,-31.73,""],
	["court",-178.37,-58,-158.4,-53,""],["court",-168,-31.93,-154,-26.5,""],
	["yard",-115,20,-90,40,""],["yard",-103,-20,-90,-2,""],
	["yard",95,44,156,125,""],["yard",156,44,177,67,""],["yard",156,117,177,125,""],
	["court",97.,125.,112.,148.74,"攀缆架"],
	["court",156,67,166.74,117,"潮阶"],["court",183,72,189,113,""],
	["rail",-167,67.5,-163,101.8,"11 路"],["yard",95,-121,177,-44,""],
	["yard",95,-44,113,44,""],["yard",148,-44,177,44,""],["yard",113,-44,148,-32,""],
	["court",-90,-126,-20,-89,""],["court",-20,-110,66,-89,"北堤"],
	["court",66,-121,95,-89,""],["court",10,-127,26,-119,""],
	["court",43.81,-124.67,50.03,-113.17,""],["court",-90,-89,-56,-76,""],
	["roof",121.16,-21.71,138.84,29.71,"修船坞"],["roof",109.1,-169,124.9,-141,"灯塔"],
	["roof",-140.1,95.11,-123.9,106.01,"客运西楼"],["roof",-155.5,-85,-136.5,-71,"外仓"],
	["roof",-156.26,-114,-143.89,-109,"制灯工场"],
	["roof",135.5,96.5,152.5,109.5,"东机房"],["roof",111.8,-120,122.2,-108.42,"02 吊机"],
	["roof",-81.65,-115.16,-68.35,-102.84,"黄帆楼"],["roof",8.30,-109.4,27.7,-94.6,"茶馆"],
	["roof",-153.21,16.43,-136.79,27.57,"风筝铺"],["roof",-136.5,148.95,136.5,157.05,"南湾索桥"]
]
const MOORINGS := {
	"spawn": Vector3(0,0,17), "coordinator": Vector3(1,0,6), "contact": Vector3(-36,0,11),
	"task_a": Vector3(-132,11.3,100), "task_b": Vector3(117,14.2,-151),
	"harbor_winch": Vector3(117,19,-116),
	"optional_npc": Vector3(-37,0,-17), "optional_a": Vector3(-146,10,-77),
	"optional_b": Vector3(4,2.1,54), "optional_npc2": Vector3(36,0,14),
	"optional2_a": Vector3(4,5.7,-48), "optional2_b": Vector3(144,11.4,103),
	"exit": Vector3(0,0,-38), "local1": Vector3(12.86,0,-7.875), "local2": Vector3(-21,0,41),
	"lookout": Vector3(-34,9,3), "echo_0": Vector3(-27,6.4,-118),
	"echo_1": Vector3(0,24,153), "echo_2": Vector3(-196.5,11.4,4),
	"harbor_vista_0":Vector3(-154.12,10.136,2.0), "harbor_vista_1":Vector3(0.,2.85,115.),
	"harbor_vista_2":Vector3(137.61,11.77,-148.),
	"visitor_0": Vector3(-142,0,24), "visitor_1": Vector3(16.35,0,-99), "visitor_2": Vector3(158,0,-8)
}

func build(w: Node3D) -> void:
	w.bounds = Vector2(206,188)
	w.fall_y = -2.3
	w.view_heading = Vector3(1.,0.,-.2).normalized()
	w.spawn_heading = Vector3(-.075,0,-1).normalized()
	w.water(Vector3(0,-2.10,0),Vector2(1150,1150))
	if not ResourceLoader.exists(PORTHOUSE):
		push_error("The harbour district must be imported from Blender first")
		return
	var port := w.prop(PORTHOUSE, Vector3.ZERO) as Node3D
	var ferry_shapes: Array=[]
	var gate_shapes: Array=[]
	var berth_panels: Array=[]
	for locator in port.find_children("COL_*","Node3D",true,false):
		var t: Transform3D = locator.transform
		var s: Vector3 = t.basis.get_scale().abs()
		var p: Vector3 = t.origin
		var a: Basis = t.basis.orthonormalized()
		var hit := w.collider(p,s,a) as CollisionShape3D
		hit.name = locator.name
		var detail:=str(locator.name).get_slice("_",2)
		if detail=="RopeFloor": hit.set_meta(&"v64_footstep",3)
		elif detail in ["RopeFirst","RopeSecond","RopeThird"]: hit.set_meta(&"v64_footstep",1)
		elif detail in ["LightBeam","LightNorth","LightTurn"]: hit.set_meta(&"v64_footstep",3)
		elif detail=="LightSlope" and p.x< -150.: hit.set_meta(&"v64_footstep",3)
		elif detail in ["LightCart","LightStool","LightLens","LightShade"]: hit.set_meta(&"v64_footstep",1)
		elif str(locator.name).ends_with("_PressureWell") or str(locator.name).ends_with("_Tread") or str(locator.name).ends_with("_Intake"): hit.set_meta(&"v64_footstep",1)
		elif str(locator.name).ends_with("_SailLoft") or str(locator.name).ends_with("_TurbineFoot"): hit.set_meta(&"v64_footstep",3)
		var deck:=str(locator.name).contains("_F7_")
		if deck:
			var timber: bool = str(locator.name).get_slice("_",3) in ["Hull","Sundeck","Bench","Stair","Stairhead"]
			hit.set_meta(&"v64_footstep",3 if timber else 1)
			hit.disabled=true
			ferry_shapes.append(hit)
		elif str(locator.name).contains("_Gate7_"):
			gate_shapes.append(hit)
		if s.x>1.35 and s.z>1.35:
			var extent: Vector3 = a.x.abs()*s.x + a.y.abs()*s.y + a.z.abs()*s.z
			var half := Vector2(extent.x,extent.z)*.5
			var center := Vector2(p.x,p.z)
			var panel := {"a":center-half, "b":center+half, "level":p.y+extent.y*.5}
			if absf(a.y.y)>.72 and (absf(a.y.y)<.9999 or (absf(a.x.x)>.005 and absf(a.x.x)<.9999)):
				var x_axis := Vector2(a.x.x,a.x.z)*s.x*.5
				var z_axis := Vector2(a.z.x,a.z.z)*s.z*.5
				var top := center+Vector2(a.y.x,a.y.z)*s.y*.5
				panel.poly=PackedVector2Array([top-x_axis-z_axis,top+x_axis-z_axis,top+x_axis+z_axis,top-x_axis+z_axis])
				panel.kind="rise"
			if deck:
				panel.show=false
				panel.kind="restored"
				berth_panels.append(panel)
			w.atlas.append(panel)
		locator.free()
	var wind:=Wind.new()
	wind.name="PortWind"
	w.add_child(wind)
	wind.bind(port,w)
	for id in MOORINGS:w.anchor(id,MOORINGS[id])
	# Place all six lamps on their instruments, not under the player's
	# standing footprint. The original interaction anchors never move.
	w.set_meta("v64_device_offsets",{
		"task_a":Vector3(.794,0,.13),"task_b":Vector3(.794,0,-.125),
		"optional_a":Vector3(.781,0,-.15),"optional_b":Vector3(.802,0,.083),
		"optional2_a":Vector3(-.794,0,-.109),"optional2_b":Vector3(.762,0,.207)})
	w.set_meta("v64_viewpoints",{
		"harbor_vista_0":["纸燕挑台","三只燕子追着一道海风，线头却系在同一根木柱上。",Vector3(.155,.14,1.)],
		"harbor_vista_1":["海心台","从这里回头，才看清两座桥塔之间那道细细的红环。",Vector3(0.,.445,1.)],
		"harbor_vista_2":["引航墩","检修员每天都要走过这几级高墩，来换灯塔里的灯。",Vector3(-1.,.608,-.36)]
	})
	for task in 3:
		for mesh in port.find_children("Power%d_*" % task,"MeshInstance3D",true,false):
			w.outcome(task,mesh)
	w.repair_bridge(0,Vector3(16,3.5,-12),Vector3(28,4,-12),3.15,Color("#c08b50"))
	w.repair_bridge(1,Vector3(4,0,45),Vector3(4,.25,49),2.70,Color("#907259"))
	w.repair_bridge(0,Vector3(114,19,-120),Vector3(114,14.2,-141),3.3,Color("#eb9554"))
	var vessel:=Ferry.new()
	vessel.name="PortPilot"
	w.add_child(vessel)
	vessel.bind(port,w,ferry_shapes,gate_shapes,berth_panels)
	var ring:=Sounding.new()
	ring.name="Sounding"
	w.add_child(ring)
	ring.bind(port,w)
	var vane:=Leaves.new()
	vane.name="TwinLeaf"
	w.add_child(vane)
	vane.bind(port,w)
	_thermal(w,Vector3(-181,-.25,4),6.3,17.,5.25)
	# These wells are optional shortcuts at opposite ends of the inner basin.
	# Their upper grilles support a standing start; the street runs beneath.
	if port.find_child("Pump_West",true,false): _thermal(w,Vector3(-81.85,3.26,66.6),5.48,14.75,5.65)
	if port.find_child("Pump_Sluice",true,false): _thermal(w,Vector3(8.94,.987,-26.95),6.30,15.68,8.21)
	preload("res://game/openstory/v7_harbor.gd").install(w)

func _thermal(w: Node3D, base: Vector3, radius: float, height: float, rise: float) -> void:
	var lift:=Node3D.new()
	w.add_child(lift)
	lift.position=base
	lift.set_meta("radius",radius)
	lift.set_meta("height",height)
	lift.set_meta("rise",rise)
	lift.add_to_group(&"v64_lift")

func guidebook() -> Dictionary:
	return {
		"harbor_vista_0":{"landmark":"纸燕挑台","approach":"在风筝铺南侧上木阶，向北攀过棚顶，再向西跳上挑台。","retry":"绕到店铺东边，沿斜坡重新起跑。","via":Vector3(-145,3.277,28.96),"via_name":"风筝铺南阶","skill":"climb"},
		"harbor_vista_1":{"landmark":"海心台","approach":"穿过西岸两只错开的货箱，沿木栈桥向左拐。","retry":"也可从索桥顶向北跳过红环，飞过半程收翼。","via":Vector3(-60,0,64.78),"via_name":"西木栈桥","skill":"glide",
			"alternate":{"via":Vector3(60,0,64.78),"via_name":"东木栈桥","approach":"绕到东岸早市的背面，沿木栈桥向右拐。"}},
		"harbor_vista_2":{"landmark":"引航墩","approach":"从检修道上长坡，朝灯塔连跳两段，抓住第二道沿。","retry":"已到灯塔？从塔东侧反向跳回来。","via":Vector3(160,0,-121),"via_name":"检修道长坡","skill":"jump"},
		"task_a":{"landmark":"客运站·西楼屋顶","approach":"从西楼北坡起跳，连跨两道缺口，攀上高台。","retry":"东侧木坡能重新登上候船厅。","via":Vector3(-132,0,55),"via_name":"西楼北坡","skill":"climb"},
		"task_b":{"landmark":"红白灯塔","approach":"从 02 号吊臂向北冲刺，按住跳跃滑翔过海。","retry":"矮台可攀沿；不想飞，走东边检修道。","via":MOORINGS.harbor_winch,"via_name":"02 号起飞台","skill":"glide"},
		"harbor_winch":{"landmark":"02 号吊机顶","approach":"从吊机南坡起跑，跳到木台，再攀橙色横梁。","retry":"也可从东侧配重机房上楼。","via":Vector3(117,0,-48),"via_name":"吊机南坡","skill":"climb"},
		"optional_a":{"landmark":"海事仓·外仓","approach":"从外仓南坡跳上货台，再攀过货台高沿。","retry":"西侧守夜室的屋顶也能搭上仓顶。","via":Vector3(-146,0,-45),"via_name":"外仓南坡","skill":"climb"},
		"optional2_b":{"landmark":"冷库·东机房","approach":"北坡上滑过低梁，在坡顶冲刺起跳。","retry":"西侧压缩机房的货箱也能借力。","via":Vector3(144,0,53),"via_name":"东机房北坡","skill":"slide"},
		"echo_0":{"landmark":"北堤风琴亭","approach":"踏上亭西的四级木阶，攀上风琴台。","retry":"从南面小屋顶向北跳也能上去。","via":Vector3(-53,0,-118),"via_name":"风琴亭木阶","skill":"climb"},
		"echo_1":{"landmark":"南湾索桥红环","approach":"从西楼往南上桥，向左转，顺红环牌上坡跳攀。","retry":"落到下层后，往任一座桥塔外侧找红环牌。","via":Vector3(-130,0,123.88),"via_name":"索桥西坡","skill":"jump",
			"alternate":{"via":Vector3(130,0,123.88),"via_name":"索桥东坡","approach":"从东机房往南上桥，向右转，顺红环牌上坡跳攀。"}},
		"echo_2":{"landmark":"西崖风哨","approach":"向西展翼穿过风柱正中，接近孤礁前沿时松开跳跃。","retry":"对准孤礁铜管，落地时松开前进。","via":Vector3(-162,11.4,4),"via_name":"西崖观风台","skill":"glide"},
		"optional_b":{"landmark":"南码头救援艇","approach":"从南码头尽头冲刺跳，抓住桥口边沿。","retry":"先找船尾的白色救援牌。","via":Vector3(4,0,40),"via_name":"南跳板","skill":"jump"},
		"optional2_a":{"landmark":"北泵站楼顶","approach":"走修理房北坡上屋，向东跃到泵站。","retry":"瞄准贴铜边的屋檐，按住抓边。","via":Vector3(-10.386,0,-61.88),"via_name":"修理房北坡","skill":"jump",
			"alternate":{"via":Vector3(9.61,0,-7.81),"via_name":"鱼档近路","approach":"近路：滑过鱼档旁的低梁，跳上风机。站定展翼升高，向北飞一半收翼。","retry":"也可过桥，从修理房北坡上屋东跳。","skill":"glide"}}
	}
