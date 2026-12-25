extends RefCounted
## Cloudline / old terminal embedded in a continuous rail neighbourhood.
## The Blender engineering survey uses (east,north,height). The live compass,
## all markers and ATLAS_REGIONS use Godot metres (east,height,south).
const ART := "res://assets/v63/station/station_terminal.glb"
const OUTER := "res://assets/v64/station/StationRing.glb"
const ATLAS_REGIONS := [
	["court",-20.5,7.5,20.5,50.5,"南广场"],
	["rail",-11.75,-58.5,-7.25,9.5,""],["rail",6.75,-58.5,11.25,9.5,""],
	["yard",-174,-91,-112,0,"红炉厂"],["court",105,-110,161,-9,"青钟厅"],
	["rail",-176,-131,176,-123,""],["court",-10.5,-134.5,10.5,-119.5,""],
	["yard",-19,-194,19,-145,"风塔"],["yard",-146,-168,-114,-135,"车工街"],["rail",-134.3,-155.67,-129.7,-136.33,""],["park",-159,83,-82,138,"银杏茶社"],
	["yard",75,69,122,143,"邮电总局"],["yard",88.5,31.,103.5,59.,"分拣所"],["yard",135,127,155,171,"第三货场"],
	["court",-39.5,78.5,39.5,166.5,"旧车廊"],
	["yard",-121.5,-9.,-99.,18.3,"回炉转盘"],["yard",-153.,21.,-125.,43.,"洗灰房"],["court",138.,8.5,160.,27.5,"站工宿舍"],["court",149.,-36.,172.,3.,"雨廊"],
	["rail",-15.9,90,-12.1,154,""],["rail",12.1,90,15.9,154,""],["rail",144.75,141,149.25,168,""]
]
const PLACES := {
	"station_vista_0": Vector3(127,14.9,-188),"station_vista_1": Vector3(-164,17.77,-82.5),
	"station_vista_2": Vector3(70,17.5,201.5),
	"spawn": Vector3(0,0,40),"coordinator": Vector3(-1.6,0,32),"contact": Vector3(0,0,-12),
	"task_a": Vector3(-145,10.42,-78),"task_b": Vector3(135,11.5,-97),
	"optional_npc": Vector3(-30,0,1.5),"optional_a": Vector3(-9.5,3.55,-14.66),"optional_b": Vector3(-42,5.2,35),
	"optional_npc2": Vector3(23,0,13),"optional2_a": Vector3(106,10.25,101),"optional2_b": Vector3(48,10.25,-127),
	"local1": Vector3(5,0,-51),"local2": Vector3(-15,0,26),
	"station_cook": Vector3(-128.6,0.,-135.3),
	"visitor_0": Vector3(4.38,0,24.95),"visitor_1": Vector3(41,10.25,-124),
	"bell_pad": Vector3(95,12,-182),"east_lift": Vector3(7.82,0,22.52),"east_drop": Vector3(35,5.6,31),
	"lookout": Vector3(0,18.7,-121.8),"echo_0": Vector3(147,11.18,157),
	"echo_1": Vector3(-111,7.35,131),"echo_2": Vector3(2,23.6,-184),"exit": Vector3(12,0,31)
}
const SURVEY := [
	["Esplanade",-68,68,-66,66,-1.8,0,"paving"],
	["CabinetWest",-19,-12,-24,-19,0,3.6,"ticket"],
	["CabinetEast",12,19,-24,-19,0,3.6,"ticket"],
	["Crossing",-18,18,-59,-52,4.06,4.55,"arcade"],
	["Local",-11.17,-7.83,-8.22,37.54,0.11,3.55,"local"],
	["LuggageRamp",-11.12,-7.88,-13.8,-11.1,0,1.3,"baggage"],
	["LuggageTall",-11.12,-7.88,-11.1,-8.22,0,2.42,"baggage"],
	["CarriageEast",7.45,10.55,-7,6,0,2.89,"mail"],
	["Flatbed",7.45,10.55,8,20,0,1.17,"mail"],
	["ParcelEast",7.8,10.2,15,19,1.17,2.62,"baggage"],
	["CentralHall",-5,5,-10,27,4.21,4.8,"awning"],
	["Viaduct",-30,27,29.5,35.5,5.38,5.95,"overpass"],
	["WestArcade",-19,-13,5,25,4.52,5,"awning"],
	["EastArcade",13,19,1,22,4.64,5.15,"awning"],
	["BlueTruss",-30,-19,7.7,12.3,4.58,5,"link"],
	["BayTruss",-30,-19,20,24,4.58,5,"link"],
	["StoreBridge",19,28,9.8,14.2,4.72,5.15,"link"],
	["EastTruss",14,18,22,26.5,4.72,5.15,"link"],
	["ParcelHouse",-41,-30,4,28,0,5,"storage"],
	["NorthParcel",-42,-30,30,44,0,5.95,"jade"],
	["RelayHall",-59,-44,9,28,0,5.6,"scarlet"],
	["Repeater",-57.25,-47.75,18.25,26.75,5.6,7.4,"stair"],
	["WestAerial",-55.6,-53.8,24,25.8,7.4,20.7,"aerial"],
	["NorthStaging",-59,-43,31,36,4.22,4.75,"arcade"],
	["Offload",-44,-28,-16,-4,0,4.1,"brass"],
	["Incoming",-44,-28,-22,-19,0,3.88,"mail"],
	["WestSpur",-38,-33,-4,0.5,3.66,4.1,"link"],
	["WestGoods",-35,-31,-27,-25,0,1.35,"baggage"],
	["WestLoading",-35,-31,-25,-22,0,2.98,"baggage"],
	["RailHouse",-62,-48,-13,4,0,4.8,"jade"],
	["RailBay",-56,-51,-19,-16,0,1.16,"baggage"],
	["RailBay2",-56,-51,-16,-13,0,2.94,"baggage"],
	["Clinic",-55,-35,-43,-25,0,5.2,"clinic"],
	["Triage",-32,-24,-38,-28,4.05,4.5,"arcade"],
	["HousesWest",-56,-38,-60,-47,0,4.9,"rose"],
	["RoofGarden",-35,-21,-61,-56,0,4.5,"herb"],
	["Tally",-62,-57,-57,-52,0,1.38,"baggage"],
	["TallyHigh",-59,-56,-52,-47,0,2.93,"baggage"],
	["TeaRooms",-36,-21,48,60,0,4.91,"jade"],
	["TeaRacks",-26,-21,42,45,0,1.1,"baggage"],
	["TeaStair",-26,-21,45,48,0,2.97,"baggage"],
	["Telegraph",29,47,-36,-18,0,5.6,"post"],
	["PostWalk",18,26,-37,-26,4.49,4.95,"arcade"],
	["EastGoods",22,34,-61,-56,0,4.95,"scarlet"],
	["EastDepot",37,51,-60,-40,0,5.15,"rose"],
	["EastAnnex",50,62,-37,-19,0,4.84,"brass"],
	["EastHotel",50,62,-15,0,0,4.53,"jade"],
	["HotelLow",55,60,3,6,0,1.21,"baggage"],
	["HotelHigh",55,60,0,3,0,2.83,"baggage"],
	["StationWorkshop",25,35,-13,-1,0,4.45,"storage"],
	["WorkshopBay",35,48,-6,-2,3.95,4.45,"link"],
	["Annex",38,46,-15,-6,0,4.65,"storage"],
	["MainControl",28,42,7,23,0,5.15,"turquoise"],
	["LiftMotor",30,40,17,23,5.15,6.75,"stair"],
	["ClockOffice",27,43,26,42,0,7.05,"rose"],
	["ClockBalcony",31,41,32,40,7.05,8.95,"stair"],
	["Broadcast",33.3,38.7,37,41,8.95,25.1,"clock"],
	["NorthRoof",17,26,38.5,47,0,5.35,"jade"],
	["EastDivider",49,63,10,26,0,4.54,"scarlet"],
	["ServiceWay",45,49,12,19,4.13,4.54,"link"],
	["Generator",48,62,30,43,0,5.75,"brass"],
	["EastFootway",51,56,43,47,5.33,5.75,"link"],
	["ParkShelter",33,49,49,60,0,4.88,"storage"],
	["PlantLuggage",57,61,46,49,0,2,"baggage"],
	["PlantLuggageHigh",57,61,43,46,0,3.37,"baggage"],
	["NorthTea",-2,9,53,60,0,4.3,"ticket"],
	["ArchwayWest",-6.55,-5.43,-11.85,-10.73,0,8.2,"portico"],
	["ArchwayEast",5.43,6.55,-11.85,-10.73,0,8.2,"portico"],
	["Frieze",-5.43,5.43,-14.8,-10.77,5.3,7.85,"header"],
	["MarqueeCase",-3.65,3.65,-10.77,-7.0,4.8,6.28,"stair"],
	["ServiceVent",-38.7,-33.1,15.45,16.1,5,5.88,"vent"],
	["ShutterWest",-13.8,-13.44,29.8,35.2,7.19,8.74,"shutter"],
	["ShutterFootA",-13.8,-13.44,29.5,29.8,5.95,8.74,"stanchion"],
	["ShutterFootB",-13.8,-13.44,35.2,35.5,5.95,8.74,"stanchion"]
]
# x, south/north start, start altitude, end north, end altitude, width.
const SLOPES := [
	[-16,-11,0,5,5,5],
	[16,-15,0,1,5.15,5],
	[-51,52,0,36,4.75,6],
	[-28,-53,0,-38,4.5,5],
	[22,-53,0,-37,4.95,5],
	[21,62,0,47,5.35,5],
	[-9,-40,0,-52,4.55,4],
	[9,-40,0,-52,4.55,4]
]

func build(w:Node3D)->void:
	w.bounds = Vector2(216,212)
	w.fall_y = -1.67
	w.spawn_heading = Vector3.FORWARD
	w.view_heading = Vector3.BACK
	var art: Node3D = w.prop(ART,Vector3.ZERO)
	if not art or not art.get_child_count():
		push_error("Missing Blender model: "+ART)
		return
	for row in SURVEY:
		var extent := Vector3(row[2]-row[1],row[6]-row[5],row[4]-row[3])
		var c := Vector3(row[1],row[5],-row[4])+extent*.5
		var support:CollisionShape3D=w.collider(c,extent)
		# Each surface is attached to its own CollisionShape3D owner, not
		# to a pooled BoxShape3D. Equal footprints can sound different.
		if row[0]=="Esplanade":support.set_meta(&"v64_footstep",0)
		if row[0] in ["Local","CarriageEast","Flatbed"]:support.set_meta(&"v64_footstep",1)
		if extent.x>1.35 and extent.z>1.35:
			w.atlas.append({"a":Vector2(row[1],-row[4]),"b":Vector2(row[2],-row[3]),"level":row[6]})
	for slope in SLOPES:
		var a := Vector3(slope[0],slope[2],-slope[1])
		var b := Vector3(slope[0],slope[4],-slope[3])
		var bridge: MeshInstance3D = w.ramp(a,b,slope[5],Color("#b48137"))
		bridge.visible = false
	# Remove only the former boundary and decorative skyline.
	for old in ["EsplanadeWalls","HillFlats"]:
		var scenery:=art.find_child(old,true,false)
		if scenery:scenery.free()
	for locator:Node3D in art.find_children("COL_*","Node3D",true,false):
		if str(locator.name).ends_with("_Boundary"):continue
		var detail:CollisionShape3D=w.collider(locator.position,locator.basis.get_scale().abs(),locator.basis.orthonormalized())
		if str(locator.name).ends_with("_VentCap"):
			detail.set_meta(&"v64_footstep",1)
			_train_tread(w,locator.position,locator.basis.get_scale().abs())
	for i in 3:
		var lights:=art.find_child("Restored"+str(i),true,false) as Node3D
		if lights:w.outcome(i,lights)
	w.repair_bridge(0,Vector3(-46,4.75,-31),Vector3(-46,5.6,-28),3.25,Color("#a5b4ad"))
	var next: Node3D = w.prop(OUTER,Vector3.ZERO)
	if not next or not next.get_child_count():
		push_error("Missing Blender expansion: "+OUTER)
		return
	_add_ring(w,next)
	var engine:=art.find_child("NightLocal",true,false) as Node3D
	if engine:
		engine.position = Vector3(-162,16,-228)
		engine.set_meta("v64_mutable",true)
		var service:=preload("res://game/openstory/station_motion.gd").new()
		service.name="NorthLine"
		w.add_child(service)
		service.stock=engine
		service.bind(w,next)
		var keeper:=preload("res://game/openstory/station_signal.gd").new()
		keeper.setup(w,engine,next)
	for id:String in PLACES:w.anchor(id,PLACES[id])
	# The pickup/repair disk stays in the natural line of motion, but the
	# physical prop and its status lamp sit at arm's reach at the side.
	w.set_meta("v64_device_offsets",{
		"task_a":Vector3(-.975,0,-.473),"task_b":Vector3(1.225,0,-.731),
		"optional_a":Vector3(.861,0,-.11),"optional_b":Vector3(-1.066,0,.36),
		"optional2_a":Vector3(-.97,0,.6),"optional2_b":Vector3(1.14,0,-.61)
	})
	w.set_meta("v64_viewpoints",{
		"station_vista_0":["北岸车窗","“来车”灯亮起，列车就要驶过湖面。",Vector3(-.76,.01,-1.)],
		"station_vista_1":["西厂旧脊","铆在红铁皮上的风杯还在转。对岸的风吹到这儿了。",Vector3(-.745,.286,-.745)],
		"station_vista_2":["南岸灯廊","顾伯说，岸边这一排灯，是给赶夜路的人留的。",Vector3(-1.,.228,.376)]
	})
	preload("res://game/v7/station.gd").install(w)

func _train_tread(w:Node3D,p:Vector3,sz:Vector3)->void:
	# The old .218m shoulders stopped a sprint dead. Fit each cap with
	# real lightweight chamfers instead of removing accurate contacts.
	for direction in [1.,-1.]:
		var top := p+Vector3(0,sz.y*.5,direction*(sz.z*.5-.018))
		var toe := top+Vector3(0.,-sz.y-.009,direction*.608)
		var shape:Dictionary=w._ramp_data(toe,top,sz.x,.045)
		w.collider(shape.center,shape.size,shape.basis).set_meta(&"v64_footstep",1)
		w._mesh(shape.center,shape.size,Color("#778a91"),shape.basis)

func _add_ring(w:Node3D,next:Node3D)->void:
	for mark:Node3D in next.find_children("COL_*","Node3D",true,false):
		var size:=mark.basis.get_scale().abs()
		var basis:=mark.basis.orthonormalized()
		var spot:=mark.position
		var body: CollisionShape3D=w.collider(spot,size,basis)
		body.name="Ring_"+str(mark.name)
		var tag:=str(mark.name).get_slice("_",2)
		# The owner receives the surface, never the pooled BoxShape3D.
		# Tag the four linked wooden pieces over the movie terrace by
		# their surveyed foundation; the low return apron is concrete.
		var theatre:=spot.x> -51. and spot.x< -27. and spot.z< -164. and spot.z> -184.
		var boiler:=spot.x> -164. and spot.x< -158. and spot.z< -110. and spot.z> -164.
		var boarding:=spot.x> -143. and spot.x< -134. and spot.z< -136. and spot.z> -151.
		if tag=="MailBelt":
			var conveyor=preload("res://game/openstory/station_belt.gd").new()
			conveyor.install(w,body,next)
		if tag in ["Street","Housing"] or (theatre and tag=="Apron" and spot.y<8.):
			body.set_meta(&"v64_footstep",0)
		elif tag in ["CarriageFloor","Bench","MealTable"] or (tag=="Quarters" and spot.y<4.) or (theatre and spot.y>11. and tag in ["Link","Stair","Apron"]):
			body.set_meta(&"v64_footstep",3)
		elif tag in ["MailDock","MailBin","MailRoof","MailBelt","Laundry","CarriageRoof","Washer","MetalTable","Turntable","RainShelf","RainGlass","Receive","WorkCrate"] or (boarding and tag=="Link") or (boiler and tag in ["Apron","Stair"]):
			body.set_meta(&"v64_footstep",1)
		if size.x<1.35 or size.z<1.35 or spot.y<=0. or basis.y.y<.67:continue
		if tag in ["MailSign","MailWall","Street","Parapet","Vault","Ridge","Shutter","Header","ArchFoot","Nameplate","ClockWall","Cornice"]:continue
		var mid:=spot+basis.y*size.y*.5
		var ends:=basis.z*size.z*.5
		if tag in ["Stair","Link","ShedRoof"] or absf(basis.z.x)>.01:
			w._surface_mark(mid-ends,mid+ends,size.x,"rise" if absf(ends.y)>.08 else "walk")
		else:
			var span:=Vector2(size.x,size.z)*.5
			var local:=Vector2(mid.x,mid.z)
			w.atlas.append({"a":local-span,"b":local+span,"level":mid.y})
	for layer in next.find_children("Live_*","Node3D",true,false):w.outcome(0,layer)
	if next.find_child("Moving_HotMeal",true,false):
		_thermal(w,"Night",Vector3(-132.,0.,-160.98),5.28,10.5,6.38,false)
	_thermal(w,"Chapel",Vector3(-2.58,10.71,-164),5.25,20.6,6.7,false)
	_thermal(w,"Western",Vector3(-8.2,0,29),4.46,13.2,8.1,true)
	_thermal(w,"Eastern",Vector3(8.2,0,29),4.46,13.2,8.1,true)
	_thermal(w,"Carriage",Vector3(0,0,166),5.46,17.,7.86,true)
	w.repair_bridge(0,Vector3(-145.,10.42,-83),Vector3(-145.,10.25,-123),4.3,Color("#be8569"))
	w.repair_bridge(0,Vector3(135.,11.5,-102),Vector3(135.,10.25,-123),4.4,Color("#609b9e"))
	w.repair_bridge(2,Vector3(0,9.36,-103),Vector3(0,10.25,-108),5.62,Color("#76b3a7"))

func _thermal(w:Node3D,title:String,where:Vector3,radius:float,height:float,strength:float,unlocks:bool)->void:
	var jet:=Node3D.new()
	jet.name="StationWind"+title
	jet.position=where
	jet.set_meta("radius",radius)
	jet.set_meta("height",height)
	jet.set_meta("rise",strength)
	w.add_child(jet)
	jet.add_to_group(&"v64_lift")
	if unlocks:w.outcome(0,jet)

func guidebook()->Dictionary:
	return {
		"station_vista_0":{"landmark":"北岸车窗","approach":"东侧高架向北跃上屋顶，越过断桥。","retry":"走东北角的双层梯，穿过低桥。","via":Vector3(134,10.25,-126),"via_name":"北岸桥头","skill":"jump"},
		"station_vista_1":{"landmark":"西厂旧脊","approach":"在红炉厂西南门上梯，翻到锯齿屋顶，滑过两道低梁。","retry":"从厂东的高廊也能上屋脊。","via":Vector3(-154,0,17.88),"via_name":"西厂屋脊外梯","skill":"slide"},
		"station_vista_2":{"landmark":"南岸灯廊","approach":"从旧车廊下登灯廊梯，向东连续攀上提货臂。","retry":"通电后也能借南风井飞向对面落台。","via":Vector3(-21,0,164.7),"via_name":"南岸灯廊梯","skill":"climb"},
		"bell_pad":{"landmark":"北环报站铃","approach":"过灯闸后的桥，右转上屋顶。越过空巷后向北跃上铜台。","retry":"也能从北面 43 号站房长坡上楼，沿连桥向东。","via":Vector3(48,8.8,-142),"via_name":"报站铃西引桥","skill":"climb"},
		"east_lift":{"landmark":"东口客梯","approach":"先接通两处电源。站到四柱中间，升至亭顶后往东。","retry":"脚下没台面时先走出四柱，等升降台降到地面。","via":Vector3(4.38,0,24.95),"via_name":"东口站务","skill":"walk"},
		"east_drop":{"landmark":"东站房屋顶","approach":"从候车亭顶向南过斜桥，在桥尽头左转跳上站房。","retry":"也可以从南广场沿斜坡上邮路平台。","via":Vector3(21.53,4.95,31),"via_name":"邮路平台","skill":"jump"},
		"task_a":{"landmark":"红炉厂配电台","approach":"沿红色 01 街牌入南门，跃过断梁，抓边攀两层。","retry":"厂房东边有返程坡，西廊可从侧面上台。","via":Vector3(-143,0,-3.3),"via_name":"红炉厂南门","skill":"climb"},
		"task_b":{"landmark":"青钟厅配电台","approach":"跟青色 02 街牌，登大钟下两段楼梯，迎着对岸展翼。","retry":"落到下层，走东侧回梯绕回橙色翼台。","via":Vector3(132,0,1.1),"via_name":"青钟厅南门","skill":"glide"},
		"optional_a":{"landmark":"停靠列车药箱","approach":"车尾堆着两摞行李箱，可连续攀到车顶。","retry":"也能从车旁的候车雨棚下到车顶。","via":Vector3(-9.5,0,15.54),"via_name":"车尾行李","skill":"climb"},
		"optional_b":{"landmark":"医务室露台","approach":"红十字在西南，从屋旁坡道跳向蓝檐。","retry":"回到医务室东南角的坡脚再试。","via":Vector3(-28,0,54.74),"via_name":"医务室外坡","skill":"jump"},
		"optional2_a":{"landmark":"邮电总局","approach":"由北坡登台，滑过低闸，向东跳过空隙。","retry":"绕到大楼东北角有条回到平台的长坡。","via":Vector3(80,0,46.1),"via_name":"邮局北坡","skill":"slide"},
		"optional2_b":{"landmark":"北环天桥灯闸","approach":"沿站场向北登桥，越过断层再向东。","retry":"从环桥东北或西北的落地坡也能登桥。","via":Vector3(0,0,-67.),"via_name":"北环桥坡口","skill":"jump"},
		"lookout":{"landmark":"北环天台","approach":"到北环天桥，上中间两侧的大楼梯。","retry":"在环桥上认准高处的铜环平台。","via":Vector3(36,10.25,-124.2),"via_name":"天台东梯","skill":"walk"},
		"echo_0":{"landmark":"第三货场","approach":"登 03 货场北阶，沿青色踏印向左前方斜跳上车厢雨棚。","retry":"也能从雨棚西边的检修梯连续抓边，回到斜跳台。","via":Vector3(140,0,101.7),"via_name":"货场北阶","skill":"jump"},
		"echo_1":{"landmark":"银杏茶社","approach":"茶楼北梯上去，向南跳过木廊，再攀高檐。","retry":"东西两边各有一条独立的木梯。","via":Vector3(-111,0,81.8),"via_name":"茶社北梯","skill":"climb"},
		"echo_2":{"landmark":"风塔观测台","approach":"从北环天台的橙翼起跳，穿过风柱滑向塔尖。","retry":"落在风井，走东侧的回梯重登翼台。","via":Vector3(-6,23.6,-149),"via_name":"北环上翼台","skill":"glide"}
	}
