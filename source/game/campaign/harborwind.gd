extends RefCounted
## VIII / A crossing from the tidal breakwater to the offshore switchyard.
const Kit := preload("res://game/campaign/expedition_kit.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const TITLES := ["防浪堤","南侧索塔","海缆井","三号转子","下层码头","检修壁","迎风桁架","送电桥","北侧索塔","升压柜","风场母线"]
const TIPS := [
	"越过海沟后滑进第一座变电箱。琥珀色双箭头是起跳点。",
	"上坡后抓住亮边，拉上第一座索塔。",
	"右转沿海缆冲刺，连续两次跨越风口。",
	"翻过挡板后左转，沿窄梁向叶轮跳。",
	"踏出断口，下落时准备翻滚。紧接着从机柜下方滑过。",
	"贴左墙疾跑起跳，或走右侧外圈检修线。上岸再攀高。",
	"依次越过两段吊桥，第二段的落脚面更窄。",
	"沿拉索爬坡。西侧换流箱的横梁要从下方滑过。",
	"别跳下落差，冲出断层后翻滚，左转翻过止挡。",
	"沿白色电缆槽起跳，下一段换成贴左墙跑。",
	"抓住亮边登上最后一座塔，冲刺跳向送电母线。"
]

static func build(stage:Node3D) -> Dictionary:
	var k := Kit.new(stage)
	k.setup(false)
	var points:Array[Vector3] = [
		Vector3(0,0,0),Vector3(0,0,-21),Vector3(0,0,-39),
		Vector3(0,3,-61),Vector3(0,4.95,-80),
		Vector3(21,4.95,-80),Vector3(41,4.95,-80),
		Vector3(60,4.95,-80),Vector3(60,4.95,-102),
		Vector3(60,1.15,-120),Vector3(60,1.15,-139),
		Vector3(60,1.15,-162),Vector3(60,3.22,-181),
		Vector3(39,3.22,-181),Vector3(18,3.22,-181),
		Vector3(-3,6.72,-181),Vector3(-22,6.72,-181),
		Vector3(-42,2.42,-181),Vector3(-42,2.42,-162),
		Vector3(-42,2.42,-141),Vector3(-42,2.42,-117),
		Vector3(-42,4.55,-99),Vector3(-42,4.55,-77)]
	k.layout(points,[
		["jump",4.2,4.7],["slide",4.1,0],["ramp",3.8,0],["climb",4.12,0],
		["jump",3.72,4.96],["jump",3.22,5.31],["vault",3.75,0],["jump",3.03,5.13],
		["drop",3.48,2.86],["slide",3.63,0],["wall",4.04,7.92],["climb",3.84,0],
		["jump",3.2,5.15],["jump",2.74,5.37],["ramp",3.38,0],["slide",3.59,0],
		["drop",3.26,3.1],["vault",3.73,0],["jump",2.93,5.39],["wall",3.94,8.05],
		["climb",3.6,0],["jump",3.05,5.48]
	],[2,4,6,8,10,12,14,16,18,20,22])
	k.clue(2,-R,9.0)
	k.clue(9,-R,8.45)
	k.clue(14,N,8.7)
	k.pickup(4,"speed")
	k.pickup(12,"jump")
	k.pickup(18,"speed")
	_dress(k,points)
	return k.complete(-9.5,TITLES,TIPS)

static func _dress(k:Kit,p:Array[Vector3]) -> void:
	k.mat("turbine","dfddd0",.59,.12,.078)
	k.mat("glass","153d48",.23,.61,.094)
	k.mat("cliff","35454e",.95,.03)
	k.mat("moss","617573",.93,.02)
	var sea := PlaneMesh.new()
	sea.size = Vector2(536,551)
	sea.subdivide_depth = 106
	sea.subdivide_width = 102
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/campaign/harborwind_swell.gdshader")
	material.set_shader_parameter("grain",Kit.wave_detail())
	material.set_shader_parameter("facets",preload("res://assets/materials/asphalt_04_nor_gl.jpg"))
	k.models.sea = sea
	k.mats.ocean = material
	k.shape(Vector3(0,-10.4,-95),Vector3.ONE,"ocean","sea",Basis.IDENTITY,false)
	k.mat("horizon","17485b",.47,.09)
	k.box(Vector3(0,-12.38,-95), Vector3(1950,.46,1950),"horizon",false,Basis.IDENTITY,false)
	# Twin orange-stayed spans. Stays never cross a landing or a takeoff.
	_stays(k,p[5],R,9.6,16.)
	_stays(k,p[13],-R,11.8,17.)
	_stays(k,p[19],-N,9.5,14.7)
	_rotor(k)
	for spec:Vector3 in [
		Vector3(-14,27,-35),Vector3(19,32,-63),Vector3(76,38,-91),
		Vector3(41,29,-141),Vector3(8,36,-202),Vector3(-56,32,-146),
		Vector3(-62,34,-62),Vector3(-21,28,-106)]:
		_turbine(k,spec)
	for row in 4:
		for i in 6:
			var pt := Vector3(-152+61*i,34+k.rng.randf_range(-2.1,4.4),-245)
			if row==1: pt.z = 47
			if row>=2:
				pt.x = 133 if row==2 else -120
				pt.z = -218+41*i
			_turbine(k,pt)
	for j in 14:
		var angle := TAU*(j+.26)/14.
		var center := Vector3(cos(angle)*247,-14,-95+sin(angle)*294)
		for i in 6:
			var offset := Vector3(k.rng.randf_range(-46,46),0,k.rng.randf_range(-52,52))
			var rise := k.rng.randf_range(16,50)
			var dim := Vector3(k.rng.randf_range(22,59),rise,k.rng.randf_range(28,65))
			var rot := Basis(U,angle+.31*i)*Basis(R,.14*i-.34)
			k.shape(center+offset,dim,"cliff","pipe8",rot,false)
			k.shape(center+offset+rot.y*rise*.5,Vector3(dim.x*1.003,1.7,dim.z*1.003),"moss","pipe8",rot,false)
	for pair:Array in [[0,R],[7,N],[10,-R],[16,N],[22,R]]:
		var side:Vector3=pair[1]
		_hut(k,p[pair[0]]+side*6.57,side)
	for point:Vector3 in [Vector3(8,-10.03,-24),Vector3(82,-9.98,-166),Vector3(-9,-9.97,-154)]:
		_boat(k,point)
	for i in 28:
		var a := TAU*i/28.
		var buoy := Vector3(87*cos(a),-10.4,-90+sin(a)*124)
		k.pipe(buoy-U*1.41,buoy+U*1.54,.92,"accent")
		k.pipe(buoy+U*1.54,buoy+U*2.38,.29,"steel")
		k.pipe(buoy+U*2.35,buoy+U*2.74,.30,"beacon",8,false)

static func _stays(k:Kit,p:Vector3,d:Vector3,h:float,span:float) -> void:
	var s := d.cross(U)
	for i:float in [-1.,1.]:
		var base := p+s*i*3.33
		var top := p+s*i*2.54+U*h
		k.beam(base-U*1.11,top,.61,.85,"accent")
		k.beam(base-d*.45,top-d*.45,.1,.073,"edge",false,false)
		k.pipe(top,top+U*.64,.26,"beacon")
		for j:float in [-1.,1.]:
			for slot in 4:
				var foot := p+d*j*(span-2.97*slot)+s*i*2.19-U*.45
				k.beam(foot,foot-s*i*.91,.52,.34,"steel")
				k.pipe(foot,top-U*(.83+slot*.79),.088,"enamel",8,false)
	k.beam(p-s*2.82+U*(h-1.14),p+s*2.82+U*(h-1.14),.73,.76,"accent")
	k.beam(p-s*2.21+U*(h-1.54),p+s*2.21+U*(h-1.54),.24,.047,"warm",false,false)

static func _rotor(k:Kit) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# radius, distance of chord from radial centerline, half chord.
	var stations := [Vector3(.048,0,.018),Vector3(.19,-.01,.028),Vector3(.32,-.028,.051),Vector3(.68,-.006,.032),Vector3(.88,.022,.019),Vector3(.96,.043,.014),Vector3(1.,.059,.006)]
	for blade in 3:
		var rotate := Basis(Vector3.BACK,TAU*blade/3.)
		for j in range(stations.size()-1):
			for idx in [0,2,1,2,3,1]:
				var section:Vector3 = stations[j+int(idx/2.)]
				var x := section.y+section.z*(-1 if idx%2==0 else 1)
				tool.set_uv(Vector2(1. if j==4 else 0.,0))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(rotate*Vector3(x,section.x,.037*section.x*section.x))
	var rotor := tool.commit()
	rotor.custom_aabb=AABB(Vector3(-1,-1,-.15),Vector3(2,2,.3))
	k.models.rotor=rotor
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/campaign/harborwind_rotor.gdshader")
	k.mats.blades=mat

static func _turbine(k:Kit,top:Vector3) -> void:
	var foot := Vector3(top.x,-13.,top.z)
	var axis := Vector3(.29,0,.957).normalized()
	var basis := Basis.looking_at(-axis,U)
	var hub := top+axis*2.56
	k.pipe(foot,foot+U*9.6,3.76,"accent",16)
	k.pipe(foot+U*8.,foot+U*8.62,3.78,"slate",16)
	k.pipe(foot+U*9.5,top,2.01,"turbine",16)
	k.pipe(foot+U*10.7,foot+U*11.2,2.05,"accent",16)
	k.pipe(foot+U*9.54,foot+U*9.84,5.4,"slate",16)
	# Near turbines get a landfall collar, fender buffers, a caged service
	# platform and a segmented access ladder; no additional shadow pass.
	if top.x>-90. and top.x<100. and top.z<10. and top.z>-235.:
		var deck:=foot+U*9.84
		k.pipe(foot+U*1.43,foot+U*3.96,3.83,"hull",16,false)
		k.pipe(foot+U*4.23,foot+U*4.61,3.824,"enamel",16,false)
		k.pipe(deck,deck+U*.097,5.29,"edge",16,false)
		for n in 12:
			var d:=Vector3(cos(n*TAU/12.),0,sin(n*TAU/12.))
			var next:=Vector3(cos((n+1)*TAU/12.),0,sin((n+1)*TAU/12.))
			var a:=deck+d*2.425
			var end:=deck+next*2.425
			k.beam(a,a+U*1.17,.069,.069,"slate",false,false)
			for height:float in [.62,1.17]:
				k.beam(a+U*height,end+U*height,.082,.075,"steel",false,false)
			if n%3==0:
				k.beam(foot+U*1.54+d*1.92,foot+U*6.8+d*1.92,.33,.25,"slate",false,false)
		var ladder:=foot+U*3.97+axis*2.01
		for side:float in [-.28,.28]:
			k.beam(ladder+basis.x*side,ladder+basis.x*side+U*5.6,.076,.072,"enamel",false,false)
		for step in 15:
			var a:=ladder+U*(.36*step+.36)
			k.beam(a-basis.x*.28,a+basis.x*.28,.06,.061,"steel",false,false)
	k.box(top-axis*.54,Vector3(2.57,2.19,4.96),"turbine",false,basis)
	k.box(top-axis*1.61+U*1.13,Vector3(2.03,.19,1.79),"glass",false,basis)
	k.pipe(top+U*1.19,top+U*1.72,.28,"beacon",8,false)
	k.pipe(top+axis*1.7,hub+axis*.69,1.84,"enamel",16)
	k.pipe(hub+axis*.31,hub+axis*.49,1.89,"accent",16)
	k.shape(hub,Vector3.ONE*(top.y*.68),"blades","rotor",basis,false)

static func _hut(k:Kit,p:Vector3,side:Vector3) -> void:
	var rot := Basis.looking_at(side,U)
	k.box(p-U*.76,Vector3(10.1,1.25,6.9),"ink",false,rot)
	k.pipe(Vector3(p.x,-12.,p.z),p-U*.61,3.54,"concrete",8)
	k.box(p+U*1.65,Vector3(9.5,3.6,6.27),"enamel",false,rot)
	k.box(p+U*3.46,Vector3(9.86,.28,6.85),"accent",false,rot)
	for i in 5:
		var bay := p+side.cross(U)*(i-2)*1.8-side*3.16
		k.service_bay(bay+U*2.,side,1.54,1.23)
		k.box(bay+U*.315,Vector3(1.754,.132,.124),"accent",false,rot,false)
		k.box(bay+U*4.13,Vector3(1.22,1.01,.19),"slate",false,rot,false)
		k.box(bay+U*2.72,Vector3(1.6,.075,.22),"warm",false,rot,false)
		k.box(bay+U*4.11+side*1.034,Vector3(1.21,1.,2.05),"steel",false,rot)
		for j in 4:
			k.box(bay+U*(3.9+.139*j)-side*.119,Vector3(1.,.065,.052),"ink",false,rot,false)
	for i:float in [-1.,1.]:
		var rain:=p+side.cross(U)*i*4.59-side*3.274
		k.pipe(rain+U*.143,rain+U*3.32,.117,"steel",8,false)
		for j in 3:
			k.pipe(rain+U*(.46+j*1.212),rain+U*(.55+j*1.212),.149,"slate",8,false)
	k.light(p-side*3.9+U*2.61,"ffbe7e",2.15,7.46)

static func _boat(k:Kit,c:Vector3) -> void:
	k.box(c-U*.94,Vector3(4.45,3.7,12.8),"accent")
	# Tapered bow and rubbing strakes on each crew-transfer vessel.
	var bow:=c+N*6.44
	for i in 4:
		k.box(bow+N*(.4+i*.79)-U*.913,Vector3(4.2-.93*i,3.74,.81),"accent",false,Basis.IDENTITY,false)
		k.box(bow+N*(.4+i*.79)+U*.988,Vector3(4.28-.93*i,.22,.81),"slate",false,Basis.IDENTITY,false)
	for sx:float in [-1.,1.]:
		var rail:=c+R*2.17*sx
		k.beam(rail-N*6.33+U*1.89,rail+N*6.33+U*1.89,.076,.074,"enamel",false,false)
		for j in 7:
			var q:=rail-N*(j*2.1-6.3)
			k.beam(q+U*1.08,q+U*1.91,.069,.065,"steel",false,false)
			k.beam(q+R*sx*.137-U*.369,q+R*sx*.137+U*.744,.185,.29,"ink",false,false)
		k.box(c-N*1.07+R*sx*2.079+U*3.265,Vector3(.162,.147,.42),"beacon" if sx<0. else "trail",false,Basis.IDENTITY,false)
	k.box(c+U*.94,Vector3(4.62,.31,12.99),"ink")
	k.box(c+U*2.02-N,Vector3(3.84,2.09,6.66),"enamel")
	k.box(c+U*2.58-N,Vector3(3.87,.78,6.69),"glass")
	k.box(c+U*3.11-N,Vector3(4.37,.19,7.02),"enamel")
	k.pipe(c+U*3.-N,c+U*6.73-N,.18,"slate")
	k.pipe(c+U*6.72-N,c+U*6.96-N,.26,"beacon")
