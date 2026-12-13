extends RefCounted
## XII. Three-dimensional spiral. A lap rises far enough for the route
## below to be playable, with rapid section-relative recovery on falls.
const Kit:=preload("res://game/campaign/master_kit.gd")
const R:=Vector3.RIGHT
const N:=Vector3.FORWARD
const U:=Vector3.UP
const TITLES:=["上升气流","风切口","外沿检修台","防雨闸","折返层","不稳定甲板","稳压环","青色气闸","外环窄轨","溢流层","落雷塔","云盖下缘","气象风眼","观测台"]
const TIPS:=[
	"向前冲上外环，在黄线前跳过第一道风口。",
	"过低闸后贴左墙疾跑起跳。紧贴墙面，保持向前。",
	"过矮箱进入红板。红板一踩就松动，保持冲刺，到板尾起跳。",
	"抓边攀上，滑过防雨闸，再沿坡道疾跑向上。",
	"贴右墙跑后收正方向。窄梁尽头有新的落点。",
	"红板不能停，末端起跳。随后撑过矮箱再跳。",
	"上坡后在脚印处站稳，按住 Q 蓄满，松开飞越风口。",
	"左转入低闸，贴左墙疾跑起跳，抓住高处的蓝边攀上。",
	"转弯上坡，对齐细梁，沿中线保持疾跑。",
	"冲过易坠板，接滑铲再疾跑跳。别在红板上蓄力。",
	"贴右墙跑后直上。落地站稳，按住 E 抓边后再攀上。",
	"上坡，穿过低闸，在黄色脚印处蓄力远跳。",
	"两段易坠板之间留有稳定地面。瞄准第二道黄线再跳。",
	"最后一段上坡。贴左墙起跳，落地后稳住视角，疾跑跳进观测台。"
]
const STOPS:=[2,4,6,9,11,14,16,19,21,24,26,29,31,34]

static func build(stage:Node3D) -> Dictionary:
	var k:=Kit.new(stage)
	k.prepare(2)
	var p:Array[Vector3]=[
		Vector3(-39,0,0),Vector3(-39,4.8,-19),Vector3(-39,4.8,-37),Vector3(-39,4.8,-55),Vector3(-39,4.8,-76),
		Vector3(-22,4.8,-76),Vector3(2,4.8,-76),Vector3(20,6.91,-76),Vector3(39,6.91,-76),
		Vector3(39,11.81,-57),Vector3(39,11.81,-36),Vector3(39,11.81,-18),Vector3(39,11.81,6),
		Vector3(20,11.81,6),Vector3(0,11.81,6),Vector3(-20,16.21,6),Vector3(-39,16.21,6),
		Vector3(-39,16.21,-13),Vector3(-39,16.21,-35),Vector3(-39,18.31,-54),
		Vector3(-39,23.11,-76),Vector3(-22,23.11,-76),Vector3(2,23.11,-76),Vector3(21,23.11,-76),Vector3(39,23.11,-76),
		Vector3(39,23.11,-55),Vector3(39,25.25,-36),Vector3(39,30.2,-16),Vector3(39,30.2,3),
		Vector3(19,30.2,3),Vector3(-6,30.2,3),Vector3(-31,30.2,3),
		Vector3(-31,35.6,-18),Vector3(-31,35.6,-40),Vector3(-31,35.6,-60)
	]
	k.lay(p,[
		["ramp",3.33],["jump",2.64,5.92],
		["slide",3.45],["left",3.47,8.85],
		["vault",3.12],["break",3.03,5.58],
		["climb",3.22],["slide",3.28],["ramp",2.72],
		["right",3.58,8.93],["rail",2.73],
		["break",2.62,5.79],["vault",3.05],["jump",2.38,6.04],
		["ramp",2.67],["charge",3.18,7.99],
		["slide",3.19],["left",3.49,9.03],["climb",3.16],
		["ramp",2.54],["rail",2.75],
		["break",2.53,5.86],["slide",3.04],["jump",2.26,6.08],
		["right",3.41,9.03],["climb",3.05],
		["ramp",2.48],["slide",3.13],["charge",3.29,8.07],
		["break",2.46,5.82],["break",2.32,5.94],
		["ramp",2.54],["left",3.44,9.16],["jump",2.33,6.13]
	],STOPS)
	k.archive(2,-R,10.81)
	k.archive(14,-N,10.35)
	k.archive(26,R,10.94)
	k.issue(0,"lens",2.31)
	k.issue(2,"step",2.47,-.91)
	k.issue(4,"pin",2.32,.86)
	k.issue(6,"jump",2.82,-.72)
	k.issue(9,"speed",2.34,.77)
	k.issue(12,"lens",2.53,.85)
	k.issue(14,"pin",2.14,-.76)
	k.issue(16,"step",2.39,.83)
	k.issue(19,"jump",2.16,.89)
	k.issue(21,"speed",1.85,-.77)
	k.issue(24,"lens",2.33,-.78)
	k.issue(26,"step",2.21,.74)
	k.issue(28,"pin",2.42,.91)
	k.issue(31,"jump",2.04,-.70)
	_dress(k,p)
	return k.complete(-6.73,TITLES,TIPS)

static func _dress(k:Kit,p:Array[Vector3]) -> void:
	_mast(k)
	_fleet(k)
	_landed(k,p)

const HUB:=Vector3(0,0,-38)

# Cylindrical instrument drum, a glazed control cabin for each storey,
# and a lattice array well clear of the playable spiral. The long trusses
# built by MasterKit end inside this shell rather than hanging in the air.
static func _mast(k:Kit) -> void:
	var shell:=k.mat("outer","487092",.52,.46,.028)
	shell.albedo_texture=preload("res://assets/materials/concrete_floor_02_diff.jpg")
	shell.uv1_triplanar=true
	shell.uv1_world_triplanar=true
	shell.uv1_scale=Vector3(.031,.054,.031)
	shell.normal_enabled=true
	shell.normal_texture=preload("res://assets/materials/concrete_floor_02_nor_gl.jpg")
	shell.normal_scale=.56
	k.mat("lithium","7fe8ff",.19,.063,1.05)
	k.mat("cinder","ff7256",.45,.33,.41)
	k.mat("golden","ffcb77",.22,.15,1.16)
	k.mat("petrol","0a1e36",.22,.42,.029)
	k.pipe(HUB-U*47.,HUB+U*47.1,24.64,"outer",24)
	k.pipe(HUB-U*37.,HUB-U*17.,31.75,"hull",24)
	for layer in 8:
		var c:=HUB+U*(-17.+8.*layer)
		var color:="golden" if layer%3==0 else "lithium"
		k.pipe(c-U*.91,c+U*.83,26.21,"slate",24)
		k.pipe(c+U*.12,c+U*.34,26.29,color,24,false)
		k.pipe(c+U*.71,c+U*.85,27.13,"steel",24)
		k.pipe(c+U*6.42,c+U*6.61,25.45,"steel",24,false)
		for j in 16:
			var radial:=R.rotated(U,TAU*j/16.)
			var r:=radial.cross(U)
			var b:=Basis.looking_at(-radial,U)
			var base:=c+radial*12.4
			var cabin:=base+U*4.15
			k.box(cabin,Vector3(4.48,4.09,.38),"hull",false,b)
			k.box(cabin+radial*.22,Vector3(4.13,2.53,.19),"cabin",false,b,false)
			k.box(cabin+radial*.36-U*1.59,Vector3(4.63,.25,.51),"steel",false,b)
			for side:float in [-1.,1.]:
				var spine:=base+r*2.33*side+radial*.23
				k.pipe(spine+U*.82,spine+U*7.21,.29 if j%2==0 else .179,"steel" if j%2 else "wire",8,false)
				k.box(cabin+r*side*1.41+radial*.34,Vector3(.144,2.61,.17),"petrol",false,b,false)
			if j%4==0:
				k.box(cabin+radial*.46,Vector3(4.12,2.54,.29),"slate",false,b)
				if layer in [2,4,6]:
					k.sign_at(cabin+radial*.69,-radial,"%02d"%(layer/2),3.61,2.28,color,"petrol",.038)
				else:
					for n in 7:
						var fin:=cabin+radial*.63+U*(n-3)*.31
						k.box(fin,Vector3(3.27,.185,.33),"outer",false,b,false)
			elif j%2==1:
				k.box(cabin+radial*.36+U*1.55,Vector3(2.72,.093,.15),color,false,b,false)
	for n in 12:
		var d:=N.rotated(U,TAU*n/12.)
		var top:=HUB+d*13.62+U*47.
		k.beam(top-U*66.,top,.43,.43,"hull")
		for row in 10:
			var anchor:=top-U*(1.17+6.72*row)
			k.beam(anchor+U*.19,anchor-U*.19,.56,.53,"enamel",false,false)
			k.beam(anchor,anchor-d*1.6-U*1.54,.16,.34,"steel")
		k.pipe(top,top+U*3.13,.11,"enamel")
		k.pipe(top+U*3.13,top+U*3.39,.39,"beacon",8,false)
		var strut:=HUB+U*49.+d*6.12
		k.beam(top-U*1.83,strut,.39,.51,"steel")
		k.beam(strut,strut-d*5.62+U*12.13,.43,.67,"hull")
	k.pipe(HUB+U*46.52,HUB+U*47.39,28.63,"steel",24)
	k.pipe(HUB+U*47.39,HUB+U*49.17,16.63,"hull",24)
	k.pipe(HUB+U*49.17,HUB+U*60.34,3.71,"wire",16)
	k.pipe(HUB+U*56.17,HUB+U*56.44,12.72,"enamel",24)
	k.pipe(HUB+U*60.34,HUB+U*78.33,1.17,"enamel",16)
	for h:float in [61.5,65.,68.5,72.,75.5]: k.pipe(HUB+U*h,HUB+U*(h+1.71),1.24,"cinder")
	k.pipe(HUB+U*78.33,HUB+U*78.97,1.47,"beacon")
	for x:float in [-1.,1.]:
		var radar:=HUB+R*9.25*x+U*51.33
		k.pipe(radar-U*4.04,radar,1.74,"outer")
		k.pipe(radar-U*.39,radar+U*.29,5.91,"steel",24)
		var pivot:=k.rig.rotor(radar+U*.38,Basis(R,-PI*.5),.67*x)
		k.rig._bar(pivot,Vector3(0,0,.76),Vector3(.43,.53,1.63),k.mats.slate)
		k.rig._bar(pivot,Vector3(0,0,1.79),Vector3(8.38,.83,1.51),k.mats.enamel)
		k.rig._bar(pivot,Vector3(0,.43,1.85),Vector3(8.26,.11,.21),k.mats.lithium)

static func _fleet(k:Kit) -> void:
	var ocean:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1048.,1048.)
	plane.subdivide_width=165
	plane.subdivide_depth=165
	ocean.mesh=plane
	var cloud:=ShaderMaterial.new()
	cloud.shader=preload("res://game/campaign/stormspire_inversion.gdshader")
	cloud.set_shader_parameter("grain",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	ocean.material_override=cloud
	ocean.position=HUB-U*30.
	ocean.extra_cull_margin=61.
	ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.stage.add_child(ocean)
	var tip:=CylinderMesh.new()
	tip.radial_segments=12
	tip.rings=0
	tip.top_radius=.207
	tip.bottom_radius=.5
	tip.height=1.
	k.models.flue=tip
	var balloon:=SphereMesh.new()
	balloon.radius=.5
	balloon.height=1.
	balloon.radial_segments=20
	balloon.rings=10
	k.models.balloon=balloon
	# Offset outlying towers make the passing direction readable even when
	# a corner takes the player away from the hub. Offset every blade phase.
	for j in 12:
		var d:=N.rotated(U,.09+TAU*j/12.)
		var radius:=k.rng.randf_range(95.,143.)
		var head:=HUB+d*radius+U*k.rng.randf_range(9.,48.)
		var bottom:=Vector3(head.x,-43.,head.z)
		k.shape(head.lerp(bottom,.5),Vector3(7.4,head.y+43.,7.4),"enamel","flue",Basis.IDENTITY,false)
		k.pipe(head-U*4.73,head-U*2.73,4.12,"cinder",16,false)
		k.pipe(head-U*.91,head+U*.11,4.21,"slate",16,false)
		var front:=N.rotated(U,.4+sin(float(j)*.63)*.46)
		var axis:=Basis.looking_at(front,U)
		var center:=head+U*1.06
		k.box(center,Vector3(4.6,3.24,9.55),"enamel",false,axis,false)
		k.box(center-front*3.2+U*1.21,Vector3(3.47,1.28,2.42),"outer",false,axis,false)
		k.pipe(center-front*3.2+U*1.84,center-front*3.2+U*2.38,.59,"beacon",8,false)
		var core:=center+front*5.31
		k.pipe(core-front*1.34,core+front*1.53,4.67,"slate",16,false)
		k.shape(core+front*1.24,Vector3(4.44,4.44,4.44),"enamel","balloon",Basis.IDENTITY,false)
		var hub:=k.rig.rotor(core,axis,.39+.014*j,0.,float(j)*.75)
		for n in 3:
			var tilt:=TAU*n/3.
			var blade:=U.rotated(Vector3.BACK,tilt)
			var sweep:=R.rotated(Vector3.BACK,tilt)
			k.rig._bar(hub,blade*3.66,Vector3(1.11,4.6,.63),k.mats.ink,tilt)
			k.rig._bar(hub,blade*10.28+sweep*.22,Vector3(1.93,10.29,.58),k.mats.enamel,tilt-.056)
			k.rig._bar(hub,blade*18.73+sweep*.23,Vector3(1.10,9.66,.36),k.mats.enamel,tilt+.061)
			k.rig._bar(hub,blade*23.53-sweep*.079,Vector3(1.03,1.72,.39),k.mats.cinder,tilt+.061)
	for j in 8:
		var radial:=N.rotated(U,.32+j*TAU/8.)
		var p:=HUB+radial*k.rng.randf_range(71.,84.)+U*k.rng.randf_range(23.,59.)
		k.shape(p,Vector3(5.84,8.52,5.84),"enamel","balloon",Basis.IDENTITY,false)
		k.pipe(p-U*.38,p+U*.37,5.91,"cinder",24,false)
		k.pipe(p-U*4.42,p-U*3.97,2.56,"wire",16,false)
		k.box(p-U*7.97,Vector3(1.73,1.88,1.73),"signal",false,Basis.IDENTITY,false)
		k.pipe(p-U*9.87,p-U*8.81,.25,"steel",8,false)
		k.pipe(p-U*10.32,p-U*9.87,.49,"beacon",8,false)
		for d:Vector3 in [R,N,-R,-N]:
			k.pipe(p+d*2.92,p+d*1.21-U*4.2,.073,"wire",8,false)
			k.pipe(p+d*1.21-U*4.2,p+d*.71-U*7.14,.052,"ink",8,false)

static func _landed(k:Kit,p:Array[Vector3]) -> void:
	# Weather gauges, outriggers and elevation markers face the runner,
	# never span across a parallel level or overlap a technical takeoff.
	for i in [0,4,8,12,16,20,24,28,31,34]:
		var a:=p[i]
		var outer:=((a-HUB)*Vector3(1,0,1)).normalized()
		var base:=a+outer*5.61-U*1.72
		if i==34:
			base+=N*3.17
		k.beam(a-U*.83,base,.51,.67,"steel")
		k.beam(a-U*.79,base-U*2.83,.36,.35,"wire")
		k.pipe(base-U*3.23,base+U*6.39,.44,"outer")
		k.pipe(base+U*.17,base+U*4.16,.53,"enamel")
		for j in 5:
			k.pipe(base+U*(.36+j*.87),base+U*(.67+j*.87),.545,"cinder")
		k.pipe(base+U*6.33,base+U*6.56,.61,"beacon",16,false)
		var sensor:=base+U*5.47
		var pivot:=k.rig.rotor(sensor,Basis(R,-PI*.5),-1.69-.014*i,0.,i*.064)
		for j in 3:
			var tilt:=j*TAU/3.
			var arm:=R.rotated(Vector3.BACK,tilt)
			k.rig._bar(pivot,arm*.617,Vector3(1.31,.081,.073),k.mats.ink,tilt)
			k.rig._bar(pivot,arm*1.28,Vector3(.49,.58,.47),k.mats.golden,tilt)
		if i==0:
			k.sign_at(base+U*3.11,N,"12    /    风暴天梯",4.85,.86,"cream","ink",.0112)
		if i in [4,8,12,16,20,24,28,31]:
			k.sign_at(base+U*3.11,((a-p[i-1])*Vector3(1,0,1)).normalized(),"+%02d  m"%roundi(a.y),2.08,.79,"edge","ink",.0108)
	for i in [0,9,17,25,32]:
		var a:=p[i]
		var dir:=((p[i+1]-a)*Vector3(1,0,1)).normalized()
		var s:=dir.cross(U)
		var arch:=a-dir*.29
		for signum:float in [-1.,1.]:
			var foot:=arch+s*3.17*signum
			k.beam(arch-U*.81,foot-U*1.82,.28,.45,"steel")
			k.pipe(foot-U*2.82,foot+U*2.70,.38,"outer",16)
			k.pipe(foot+U*.38,foot+U*2.64,.43,"hull")
			k.pipe(foot+U*2.57,foot+U*2.81,.44,"signal")
			k.pipe(foot+U*2.76,foot+U*4.85,.16,"steel")
			k.pipe(foot+U*4.62,foot+U*4.93,.33,"lithium",8,false)
			k.pipe(foot+U*4.23,arch+s*2.37*signum+U*5.42,.23,"steel")
		k.beam(arch-s*2.46+U*5.42,arch+s*2.46+U*5.42,.30,.21,"ink")
		k.beam(arch-s*2.36+U*5.26,arch+s*2.36+U*5.26,.25,.17,"edge",false,false)
		k.light(arch+U*4.4,"7becff",1.32,7.44)
