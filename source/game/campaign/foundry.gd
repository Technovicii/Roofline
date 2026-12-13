extends RefCounted
## VII / A tightening spiral on three tiers of the steelworks.
const Kit = preload("res://game/campaign/industry_kit.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const TITLES := ["入炉口","备料栈桥","热风管廊","加料平台","浇铸线","分流槽","转炉东翼","钢梁层","连铸机","回流塔","冷却塔顶","冷却总阀"]
const MESSAGES := [
	"撑跃越过挡板，保持疾跑起跳。注意下方的熔钢。",
	"攀上备料区，站稳后滑过低梁。",
	"向左贴墙冲刺起跳，或者走右边的检修支路。跨过断梁后右转。",
	"攀上加料平台，翻越面前的挡板。",
	"下落翻滚，站稳后跃过浇铸槽。",
	"滑过风箱，留意分岔的斜梁。",
	"两次起跳之间要右转；也可以沿窄梁直切转炉东翼。",
	"抓边登上钢架，滑过横梁，准备第二道墙。",
	"左侧蹬墙或右侧绕行，落地后再次起跳；左边有巡检记录。",
	"右转进入内圈，撑跃后在黄线处冲刺起跳。",
	"攀到冷却塔上层，跃过窄梁，在尽头右转。",
	"滑过最后的风箱，保持直线助跑，越过两段炉口，到达总阀。"
]

static func build(stage:Node3D) -> Dictionary:
	var k:=Kit.new(stage)
	k.configure(true)
	var points:Array[Vector3]=[
		Vector3(0,0,0),Vector3(0,0,-22),Vector3(0,0,-44),Vector3(0,1.85,-66),
		Vector3(0,1.85,-88),Vector3(0,1.85,-110),Vector3(0,1.85,-132),
		Vector3(22,3.70,-132),Vector3(44,3.70,-132),Vector3(66,.70,-132),
		Vector3(88,.70,-132),Vector3(110,.70,-132),Vector3(132,.70,-132),
		Vector3(132,.70,-110),Vector3(132,2.55,-88),Vector3(132,2.55,-66),
		Vector3(132,2.55,-44),Vector3(132,2.55,-22),Vector3(110,2.55,-22),
		Vector3(88,2.55,-22),Vector3(66,4.40,-22),Vector3(44,4.40,-22),
		Vector3(44,4.40,-44),Vector3(44,4.40,-66),Vector3(44,4.40,-88)]
	var legs:=[
		["vault",3.95,0],["jump",3.42,5.03],["climb",3.70,0],["slide",3.48,0],
		["wall",3.95,8.02],["jump",3.28,5.23],["climb",3.70,0],["vault",3.45,0],
		["drop",3.4,1.9],["jump",3.15,5.32],["slide",3.4,0],["jump",3.12,5.34],
		["jump",3.08,5.32],["climb",3.61,0],["slide",3.26,0],["wall",3.9,8.25],
		["jump",3.02,5.51],["vault",3.18,0],["jump",2.97,5.45],["climb",3.6,0],
		["jump",2.95,5.53],["slide",3.22,0],["jump",2.92,5.45],["jump",2.84,5.63]]
	k.build_track(points,legs,[2,4,6,8,10,11,13,15,17,19,21,24])
	k.secret_branch(points[3],-R,6.55)
	k.secret_branch(points[9],-N,7.18)
	k.secret_branch(points[16],R,7.12)
	k.cut(points[11],points[13],1.50,6.1)
	k.bypass(points[4],points[5])
	k.bypass(points[15],points[16])
	_dress(k)
	var tips:Array[String]=[]
	tips.assign(MESSAGES)
	var data:=k.finish(-5.0,tips)
	data.gate_names=TITLES
	data.hints=tips
	data.gear=[{"point":points[1]+U*.10,"kind":"jump"},{"point":points[5]+U*.10,"kind":"speed"},
		{"point":points[11]+R*3.4+U*.10,"kind":"jump"},{"point":points[22]+U*.10,"kind":"jump"}]
	return data

static func _dress(k:Kit) -> void:
	k.mat("fire","ff6c21",.37,.01,2.78)
	k.mat("coral","df4620",.64,.13,.38)
	k.mat("carbon","2b303b",.62,.53)
	k.mat("boiler","704232",.51,.39)
	k.mat("alloy","a08979",.51,.38)
	k.mat("amber","ffaa48",.48,.03,1.95)
	k.mat("sodium","ffe3b4",.31,.06,1.48)
	for key:String in ["pool","metal"]:
		var flow:=ShaderMaterial.new()
		flow.shader=preload("res://game/campaign/industry_slag.gdshader")
		flow.set_shader_parameter("cascade",key=="metal")
		flow.set_shader_parameter("scale_tex",preload("res://game/campaign/industry_finish.png"))
		k.mats[key]=flow
	var motes:=ShaderMaterial.new()
	motes.shader=preload("res://game/campaign/industry_sparks.gdshader")
	k.mats.sparks=motes
	k.box(Vector3(66,-9.84,-62),Vector3(310,.84,302),"carbon")
	# Channels follow the race line. The gaps look into moving molten metal
	# rather than a full-screen luminous floor; metal never hides a landing.
	_raceway(k,Vector3(0,-7.38,13),Vector3(0,-7.38,-147),15.4)
	_raceway(k,Vector3(-8,-7.48,-132),Vector3(148,-7.48,-132),17.3)
	_raceway(k,Vector3(132,-7.56,-145),Vector3(132,-7.56,-13),17.7)
	_raceway(k,Vector3(144,-7.66,-22),Vector3(33,-7.66,-22),17.2)
	_raceway(k,Vector3(44,-7.76,-14),Vector3(44,-7.76,-103),16.6)
	k.box(Vector3(85,-7.91,-76),Vector3(81.4,.45,60),"pool",false,Basis.IDENTITY,false)
	# Two banks of tilting ladles and their cross-travel cranes.
	for j in 3:
		_ladle(k,Vector3(11,6.15+j*1.3,-15-j*44),-R,j)
		_ladle(k,Vector3(121,8.22,-37-j*33),R,j+3)
	_ladle(k,Vector3(32,9.32,-66),R,6)
	_ladle(k,Vector3(79,8.15,-143),-N,7)
	_ladle(k,Vector3(98,10.16,-12),N,8)
	for j in 4:
		_tower(k,Vector3(-19,-9.6,-7-j*40),j)
		_tower(k,Vector3(151,-9.6,-27-j*36),j+1)
		_tower(k,Vector3(12+j*35,-9.6,-158),j+2)
	for j in 3:
		_tower(k,Vector3(28+j*41,-9.6,3),j)
		_tower(k,Vector3(78,-9.6,-46-j*31),j+1)
	_stacks(k)
	_machines(k)
	_valve(k,Vector3(44,4.40,-97))

static func _raceway(k:Kit,a:Vector3,b:Vector3,width:float) -> void:
	var d:=(b-a).normalized()
	var right:=d.cross(U)
	k.beam(a,b,width,.66,"pool",false,false)
	for s:int in [-1,1]:
		var offset:=right*s*(width*.5+.31)
		k.beam(a+offset,b+offset,1.02,3.04,"concrete")
		k.beam(a+offset+U*1.47,b+offset+U*1.47,1.14,.32,"carbon")
		k.beam(a+offset+U*1.04-right*s*.53,b+offset+U*1.04-right*s*.53,.14,.18,"fire",false,false)

static func _ladle(k:Kit,p:Vector3,d:Vector3,idx:int) -> void:
	var side:=d.cross(U)
	var y:=U*cos(.78)+d*sin(.78)
	var radius:=3.38
	var rim:=p+y*2.83
	var bottom:=p-y*2.45
	var outward:=d*cos(.78)-U*sin(.78)
	k.pipe(bottom,rim,radius*2.0,"boiler",24)
	# Bands of black refractory brick and the exposed ceramic liner.
	k.pipe(rim-y*.37,rim-y*.11,radius*2.06,"carbon",24)
	k.pipe(rim+y*.23,rim+y*.26,radius*1.98,"metal",24,false)
	k.pipe(bottom-y*.55,bottom,radius*1.67,"carbon",24)
	k.pipe(rim,rim+y*.24,radius*2.08,"alloy",24)
	k.pipe(rim+y*.24,rim+y*.27,radius*1.84,"metal",24,false)
	for i in 3:
		var belt:=bottom+y*(.42+i*1.83)
		k.pipe(belt,belt+y*.29,2.13*radius,"carbon",24)
	for j in 10:
		var vec:=sin(j*TAU/10.)*outward+cos(j*TAU/10.)*side
		k.beam(bottom+vec*3.33,rim+vec*3.33,.24,.22,"edge")
	# Pour lip and narrowing stream. Each shaft and splash shares two batches.
	var lip:=rim+y*.28+outward*(radius-.51)
	var spill:=lip+outward*1.26
	var basin:=Vector3(spill.x,-7.2,spill.z)
	k.pipe(lip,spill,1.52,"metal",16,false)
	k.pipe(spill,basin,1.21,"metal",16,false)
	for j in 6:
		var ringdir:=side*cos(j*TAU/6.)+d*sin(j*TAU/6.)
		k.pipe(spill+ringdir*.49,basin+ringdir*.79,.28,"metal" if j%2==0 else "fire",8,false)
	k.pipe(basin-U*.08,basin+U*.53,4.6,"metal",16,false)
	for j in 36:
		var pos:=basin+Vector3(k.rng.randf_range(-1.56,1.56),.82,k.rng.randf_range(-1.47,1.47))
		k.box(pos,Vector3(.049,k.rng.randf_range(.09,.31),.043),"sparks",false,Basis.IDENTITY,false)
	var beamhead:=p+U*10.30
	k.beam(beamhead-d*9.7,beamhead+d*32.,1.63,1.32,"edge")
	k.beam(beamhead-d*9.7-U*.72,beamhead+d*32.-U*.72,1.96,.25,"steel")
	k.beam(beamhead-d*5.1-U*.94,beamhead+d*23.-U*.94,.22,.16,"sodium",false,false)
	for s:int in [-1,1]:
		var axle:=p+side*s*4.29
		k.pipe(p+side*s*2.91,axle,1.58,"ink",16)
		k.pipe(axle,axle+side*s*.22,1.25,"amber",16,false)
		k.pipe(axle+side*s*.22,axle+side*s*.31,.89,"dark",16)
		for cable in 2:
			var rung:=side*(3.88+cable*.25)*s
			k.beam(p+rung,beamhead+rung,.11,.11,"alloy")
		if s==1:
			k.beam(beamhead-side*4.44,beamhead+side*4.44,1.48,1.67,"carbon")
		k.pipe(beamhead+side*s*3.45,beamhead+side*s*4.34,2.81,"boiler",16)
	var post_right:=beamhead+d*30.
	var post_left:=beamhead-d*8.03
	for post:Vector3 in [post_left,post_right]:
		k.beam(post,Vector3(post.x,-9.4,post.z),1.01,1.27,"steel")
		k.beam(post-U*4.5,post+(-d if post==post_right else d)*4.2,.69,.65,"edge")
	k.sign_at(beamhead-side*4.52,-side,"L  /  %02d"%(idx+1),2.61,.73,"cream","ink",.0096)
	k.light(spill-U*3.25,"ff7227",5.25,12.4)
	k.light(basin+U*3.76,"ff5526",4.37,13.2)

static func _tower(k:Kit,p:Vector3,idx:int) -> void:
	var cap:=p+U*(24.+3.*(idx%3))
	k.pipe(p,cap,12.82,"boiler" if idx%2==0 else "steel",24)
	k.pipe(cap,cap+U*3.2,9.55,"carbon",16)
	k.pipe(cap+U*3.2,cap+U*7.9,7.20,"boiler",16)
	k.pipe(cap+U*7.9,cap+U*8.25,7.95,"amber",16,false)
	for j in 5:
		var rib:=p.lerp(cap,.08+j*.221)
		k.pipe(rib,rib+U*.64,13.32,"carbon",24)
		k.pipe(rib+U*.66,rib+U*.82,13.06,"fire" if j in [1,3] else "alloy",24,false)
	for j in 8:
		var radial:=R*sin(j*TAU/8.)+N*cos(j*TAU/8.)
		k.pipe(p+radial*6.41,cap+radial*6.41,.55,"ink",8)
	for s:int in [-1,1]:
		var elbow:=cap+R*s*7.44
		k.pipe(cap,elbow,2.15,"boiler",16)
		k.pipe(elbow,elbow-U*16.4,2.15,"carbon",16)
		for j in 3: k.pipe(elbow-U*(j*5.4),elbow-U*(j*5.4+.39),2.51,"alloy",16)
		k.pipe(elbow-U*16.4,elbow-U*16.4-R*s*3.,2.15,"steel",16)

static func _stacks(k:Kit) -> void:
	var center:=Vector3(66,-9.6,-70)
	for i in 32:
		var radial:=R*sin(i*TAU/32.)+N*cos(i*TAU/32.)
		var p:=center+radial*k.rng.randf_range(133.,180.)
		var top:=p+U*k.rng.randf_range(36.,92.)
		var size:=k.rng.randf_range(5.,11.)
		k.pipe(p,top,size,"carbon",16,false)
		for j in 4:
			var stripe:=top-U*(j*4.15)
			k.pipe(stripe,stripe-U*1.76,size+.15,"edge" if j%2==0 else "alloy",16,false)
		k.pipe(top,top+U*.48,size+.58,"fire",16,false)
		k.box(p+U*10.,Vector3(30.,22.,33.),"ink",false,Basis.IDENTITY,false)
	# High gantries tie the two banks together, with long negative sky spaces.
	for j in 6:
		var mid:=Vector3(66,24.5,-j*29.)
		for s:int in [-1,1]:
			k.beam(mid+R*s*90.,mid+R*s*90.-U*34.,2.1,2.1,"carbon")
			var brace:=mid+N*s*1.84
			k.beam(brace-R*91.,brace+R*91.,.72,.81,"carbon")
			k.beam(brace-R*91.+U*4.,brace+R*91.+U*4.,.55,.56,"steel")
			for i in 22:
				var at:=brace+R*(i*8.-88.)
				k.beam(at+U*4.*(i%2),at+R*8.+U*4.*((i+1)%2),.36,.38,"alloy",false,false)
		for i in 8:
			var a:=mid+R*(i*22.-77.)
			k.box(a-U*.82,Vector3(6.,.51,3.32),"steel")
			k.box(a-U*1.1,Vector3(5.61,.10,3.06),"sodium",false,Basis.IDENTITY,false)

static func _machines(k:Kit) -> void:
	# The final approach is a cooler, more enclosed turbine corridor.
	for s:int in [-1,1]:
		var wall:=Vector3(44+s*13.8,1.7,-70.)
		k.box(wall,Vector3(2.1,24.,69.),"carbon")
		for j in 4:
			var p:=wall-R*s*1.25+N*(j*16.-24.)
			k.box(p,Vector3(.7,22.,14.3),"concrete")
			k.box(p-R*s*.41+U*8.25,Vector3(.31,.55,14.1),"trail",false,Basis.IDENTITY,false)
			k.box(p-R*s*.41-U*2.25,Vector3(.31,.35,14.1),"amber",false,Basis.IDENTITY,false)
			k.pipe(p-R*s*1.24+N*7.63-U*10.2,p-R*s*1.24+N*7.63+U*13.4,1.16,"alloy",16)
			if s==1 or j!=1:
				var hub:=p-R*s*.76+U*2.1
				preload("res://game/campaign/rift_fx.gd").fan(k,hub,R*s,4.12,(.71+j*.08)*s)
	for j in 5:
		var p:=Vector3(44,14.42,-38.-j*15.)
		k.beam(p-R*14.,p+R*14.,.96,.95,"steel")
		k.beam(p-R*7.-U*.55,p+R*7.-U*.55,.27,.14,"trail",false,false)
	k.light(Vector3(44,9,-49),"65d8ff",3.32,12.8)
	k.light(Vector3(44,10,-85),"90e6ff",3.45,14.45)

static func _valve(k:Kit,p:Vector3) -> void:
	k.pipe(p+N*1.03-U*10.,p+N*1.03+U*15.,5.42,"steel",24)
	k.pipe(p+U*3.,p+U*3.-N*2.73,2.41,"dark",16)
	var hub:=p+U*3.-N*2.84
	k.ring(hub,R,U,2.65,.32,"edge",24)
	k.ring(hub-N*.07,R,U,2.24,.11,"trail",24)
	for j in 8:
		var axis:=R*sin(j*TAU/8.)+U*cos(j*TAU/8.)
		k.pipe(hub,hub+axis*2.65,.21,"edge",8)
	k.pipe(hub,hub-N*.26,1.38,"alloy",16)
	k.light(hub-N*1.45,"81ffe3",3.16,9.4)
