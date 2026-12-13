extends RefCounted
## Chapter III • 洪水线 / the overflow channel.
const Kit = preload("res://game/campaign/rift_build.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const MESSAGES := [
	"按住 E 翻过隔离栏，沿黄线冲刺跳过第一道水口。",
	"看见低闸提前按住 C，穿过闸门后向右转。",
	"贴近前方高台按住 E 抓边，空格攀上。",
	"跨过进水槽后用 E 撑跃，左侧是穿行支路。",
	"靠近蓝色管架时按住 C，从下方滑过。",
	"跳过水槽，在尽头向左转，按 E 抓住上一层。",
	"沿钢梁向西，下落前按 C 翻滚，留足助跑距离。",
	"先滑过横梁，再贴近高台 E 抓边、空格攀上。",
	"向右转进北闸廊道，按住 Shift 跳过两道水口。"
]
const TITLES := ["进水格栅","沉沙池","东岸上层","引水桥","冷凝排管","转轮层","检修横梁","高位闸室","北闸控制台"]

static func build(stage: Node3D) -> Dictionary:
	var k := Kit.new(stage)
	var points:Array[Vector3]=[
		Vector3(0,0,0),Vector3(0,0,-20),Vector3(0,0,-42),Vector3(0,0,-62),
		Vector3(20,1.85,-62),Vector3(42,1.85,-62),Vector3(62,1.85,-62),
		Vector3(62,1.85,-84),Vector3(62,1.85,-106),Vector3(42,3.7,-106),
		Vector3(21,1.6,-106),Vector3(0,1.6,-106),Vector3(-21,1.6,-106),
		Vector3(-42,3.45,-106),Vector3(-42,3.45,-128),
		Vector3(-42,3.45,-148),Vector3(-42,3.45,-170)]
	var legs := [
		["vault",5.3,0],["jump",4.85,3.85],["slide",4.8,0],["climb",4.75,0],
		["jump",4.3,4.26],["vault",4.4,0],["slide",3.85,0],["jump",3.65,4.5],
		["climb",4.2,0],["drop",3.6,1.05],["jump",3.7,4.45],["slide",3.7,0],
		["climb",4.35,0],["jump",3.85,4.35],["vault",3.6,0],["jump",3.75,4.85]]
	k.build_track(points,legs,[2,3,4,6,7,9,11,13,16])
	k.secret_branch(points[1],-R,6.3)
	k.secret_branch(points[6],R,7.6)
	k.secret_branch(points[14],-R,6.7)
	# A narrower bypass around the broken intake. Its 1.50 m race line and no
	# obstacle are faster than correcting a missed vault on the wide bridge.
	k._leg_span(points[5],points[5]+N*4.5,1.65,0)
	k._leg_span(points[5]+N*4.5,points[6]+N*4.5,1.48,0)
	k._leg_span(points[6]+N*4.5,points[6],1.75,0)
	_dress(k)
	var tips:Array[String]=[]
	tips.assign(MESSAGES)
	var data := k.finish(-5.15,tips)
	preload("res://game/campaign/rift_surfaces.gd").install(stage, k.mats, "sluice")
	data["gate_names"] = TITLES
	data["hints"] = tips
	return data

const FX = preload("res://game/campaign/rift_fx.gd")

static func _dress(k:Kit) -> void:
	k.mat("band","285763",.66,.32)
	k.mat("teak","dd8952",.57,.24)
	k.mat("tank","c4d5d3",.43,.26)
	k.mat("cool","90dff0",.48,.09,.88)
	k.mat("boxlight","acded5",.31,.0,.54)
	# A common water table, fully walled, with separate pressure tunnels and
	# a four-storey open turbine cathedral between them.
	FX.fluid(k,Vector3(5,-5.97,-83),Vector3(147,.33,205))
	k.box(Vector3(0,1.85,8.1),Vector3(23,25,.9),"concrete",true)
	_tunnel(k,Vector3(0,0,7),Vector3(0,0,-49),10.6)
	_tunnel(k,Vector3(-42,3.45,-120),Vector3(-42,3.45,-182),11.6)
	# Side galleries are set back enough to leave the camera and the secrets clear.
	k.box(Vector3(7,20.7,-84.5),Vector3(139,1.09,72.25),"ink",false)
	for i:int in [-1,1]:
		k.box(Vector3(-60 if i<0 else 76,6,-84.5),Vector3(2.38,31,73),"concrete",true)
		for line in 4:
			var x:float=-56.4 if i<0 else 73.5
			var z := -57.0-line*17.75
			FX.fan(k,Vector3(x,9.65,z),R*i,5.64,(.48+line*.056)*i)
			k.pipe(Vector3(x,2.85,z-6.8),Vector3(x,-1.22,z-6.8),1.36,"rust",16)
			FX.fluid(k,Vector3(x,-3.52,z-6.8),Vector3(.98,5.3,1.05),true)
		for m in [0,1,2]:
			var h:float=[.35,1.64,17.46][m]
			k.pipe(Vector3(-58 if i<0 else 74,h,-49),Vector3(-58 if i<0 else 74,h,-120),.7,"teal" if m==1 else "steel",16)
	# End bulkheads around the supply and outlet portals.
	for v in [Vector3(-36,47,-49),Vector3(44,64,-49),Vector3(-56.5,6,-120),Vector3(22,105,-120)]:
		k.box(Vector3(v.x,5.6,v.z),Vector3(v.y,32,.94),"concrete",true)
	for v in [Vector3(0,0,-49),Vector3(-42,3.45,-120)]:
		k.box(v+U*16.12,Vector3(25.2,9.66,1.1),"band")
	# Rail crane with reeved spreader and a suspended chain block.
	for z:float in [-52.8,-115.4]:
		k.beam(Vector3(-59,16.9,z),Vector3(75,16.9,z),1.63,1.48,"yellow")
		for x in range(-57,77,5):
			k.beam(Vector3(x,16.84,z+1),Vector3(x+2.7,18.72,z+1),.19,.16,"teak")
			k.beam(Vector3(x+2.7,18.72,z+1),Vector3(x+5,16.84,z+1),.19,.16,"teak")
			k.box(Vector3(x,15.94,z),Vector3(2.7,.17,.55),"warm",false,Basis.IDENTITY,false)
	for x in range(-54,76,12):
		k.beam(Vector3(x,19.55,-49),Vector3(x,19.55,-120),1.5,.94,"steel")
		k.beam(Vector3(x,18.21,-49),Vector3(x,18.21,-120),.34,.33,"dark")
		for z in range(-52,-119,-6):
			k.beam(Vector3(x,18.23,z),Vector3(x,19.44,z-3.0),.14,.16,"steel")
			k.box(Vector3(x,18.04,z),Vector3(.21,.3,3.68),"lamp",false,Basis.IDENTITY,false)
		if absf(x)<50 and absf(x)>1:
			k.box(Vector3(x,5.7,-49.54),Vector3(1.23,29,1.85),"slab")
			k.box(Vector3(x,4.1,-119.43),Vector3(1.86,32,1.90),"slab")
	var crane := Vector3(16,15.52,-68)
	k.box(crane,Vector3(8.9,1.26,3.9),"yellow")
	for j:int in [-1,1]:
		for i:int in [-1,1]:
			k.pipe(crane+R*3*i+N*j,crane+R*1.81*i+N*.51*j-U*7.4,.083,"bare")
	k.box(crane-U*7.4,Vector3(4.5,.63,1.3),"rust")
	# Three islands of machinery divide the broad hall into distinct vistas.
	for i in range(5):
		var x := -38.0+20.55*i
		var base := Vector3(x,0,-83)
		k.pipe(base-U*7.0,base+U*7.44,11.45,"concrete",24)
		k.pipe(base+U*7.25,base+U*10.24,10.82,"teal",24)
		k.pipe(base+U*10.10,base+U*10.55,11.7,"bare",24)
		k.pipe(base+U*10.53,base+U*11.84,9.83,"band",24)
		k.pipe(base+U*11.82,base+U*18.72,4.36,"dark",24)
		k.ring(base+U*6.48,R,N,5.81,.17,"lamp",32)
		for j in range(3):
			k.ring(base+U*(1.4+j*1.66),R,N,5.76,.22,"rust" if j==1 else "steel",28)
		for j in 24:
			var ang:=TAU*j/24.0
			var d:=R*cos(ang)+N*sin(ang)
			k.pipe(base+d*5.75+U*7.5,base+d*5.75+U*10.36,.18,"steel",8,false)
			if j%3==0:
				k.pipe(base+d*5.8-U*5.86,base+d*5.8+U*5.92,.29,"yellow",8,false)
		k.sign_at(base-N*5.94+U*4.17,N,"P  /  %02d"%(i+1),4.61,1.93,"cream","teal",.019)
		k.sign_at(base+N*5.94+U*4.17,-N,"%02d"%(i+1),3.7,1.82,"cream","rust",.022)
	# Two rotating intake fans on the first turn's forward sightline.
	for pos in [Vector3(0,7.56,-76.9),Vector3(63.5,10.5,-117.6)]:
		FX.fan(k,pos,N,4.57,.64)
	# Longitudinal warning beacons guide the eyes past the big machinery.
	for i in k.gates.size():
		var p:Vector3=k.gates[i]
		k.light(p+U*3.6,("ffba73" if i%3==1 else "7bddeb"),2.6,10.4)
	# Overhead work lights illuminate the narrow transitions.
	for i in k.moves.size():
		var m:Dictionary=k.moves[i]
		var dir:Vector3=m.to-m.from
		dir.y=0
		dir=dir.normalized()
		var mid:Vector3=(m.from+m.to)*.5
		var side:=dir.cross(U)
		var arm:=mid+side*(float(m.width)*.5+.34)
		var beam_color:="warm" if i%3==1 else "lamp"
		k.beam(arm-U*6,arm+U*5.31,.16,.15,"steel")
		k.beam(arm+U*5.26,mid+U*5.26-side*.81,.17,.19,"steel")
		k.beam(mid+U*5.13+side*.81,mid+U*5.13-side*.81,.54,.15,beam_color,false,false)
		k.light(mid+U*4.72,"ffb66e" if i%3==1 else "bdfdff",2.28,8.5)
	for i in [0,2,5,7,9,11,14,15]:
		var p:Vector3=k.route[i]
		k.box(p-U*.98,Vector3(5.8,.21,3.4),"steel")
	k.beam(Vector3(-5.25,4.39,-17.5),Vector3(-5.25,8.39,-17.5),.11,.12,"steel")
	k.sign_at(Vector3(-5.25,4.39,-17.42),N,"06   /   潮门",5.43,1.23,"cream","teal",.013)
	k.sign_at(Vector3(-42,10.35,-178.96),N,"NORTH  /  06",10.45,2.5,"trail","ink",.023)
	k.box(Vector3(-42,2.92,-182.63),Vector3(24,28,1.48),"concrete",true)
	FX.fan(k,Vector3(-42,9.46,-181.75),N,5.88,.43)

static func _tunnel(k:Kit,a:Vector3,b:Vector3,r:float) -> void:
	var d:=(b-a).normalized()
	var side:=d.cross(U)
	var n:=ceili(a.distance_to(b)/6.4)
	var base:=(a+b)*.5
	var span:=a.distance_to(b)
	k.box(base+U*11.70,Vector3(2.0*r+1.56,1.25,span+.18),"ink")
	for i:int in [-1,1]:
		var zedge:=side*r*i
		k.box(base+zedge+U*.86,Vector3(.81,22.26,span+.15),"concrete",true)
		k.box(base+zedge*.968+U*.54,Vector3(.46,4.84,span+.07),"band")
		k.beam(a+zedge*.933+U*2.1,b+zedge*.933+U*2.1,.26,.084,"lamp",false,false)
		for pipe_idx in 3:
			var track:=zedge*(.82-.038*pipe_idx)+U*(2.9+pipe_idx*1.32)
			k.pipe(a+track,b+track,.83,"rust" if pipe_idx==0 else "tank",16)
			for j in n:
				var foot:=a.lerp(b,(j+.5)/n)+track
				k.pipe(foot-d*.067,foot+d*.067,1.02,"dark",16,false)
		for j in range(n+1):
			var spot:=a.lerp(b,float(j)/n)+zedge*.95
			k.box(spot+U*.45,Vector3(.72,17.38,.81),"steel")
			k.box(spot+U*4.24-zedge*.053,Vector3(.08,3.7,.42),"cool",false,Basis.IDENTITY,false)
			k.beam(spot+U*6.24,spot+U*9.35-zedge*.54,.52,.62,"steel")
			k.pipe(spot+U*.27,spot+U*.27-zedge*.29,1.36,"teal",16)
			FX.fluid(k,spot-zedge*.29-U*2.94,Vector3(.99,6.25,1.04),true)
			k.box(spot-zedge*.21-U*1.35,Vector3(2.79,.44,1.5),"steel")
	# Curved ribs, utility tray and suspended tubes.
	for j in range(n+1):
		var p:=a.lerp(b,float(j)/n)
		k.ring(p+U*.86,side,U,r*.92,.53,"dark",20,.5)
		k.ring(p+U*.86+d*.051,side,U,r*.895,.105,"warm" if j%3==2 else "lamp",20,.5)
		k.beam(p+U*9.19-side*5.2,p+U*9.19+side*5.2,.29,.25,"bare")
		k.box(p+U*8.97,Vector3(3.2,.15,.73),"lamp",false,Basis.IDENTITY,false)
	for i:int in [-1,1]:
		k.pipe(a+U*8.72+side*2.31*i,b+U*8.72+side*2.31*i,.44,"yellow",16)
		k.beam(a+U*8.43+side*2.31*i,b+U*8.43+side*2.31*i,.16,.17,"dark")
