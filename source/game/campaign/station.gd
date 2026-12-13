extends RefCounted
## VI / Magnetic interchange. Four parallel platforms and three crossovers.
const Kit = preload("res://game/campaign/industry_kit.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const TITLES := ["东站口","检票区","北换乘桥","二号站台","折返道岔","南连廊","三号站台","快线入口","北联络线","末班车","列车调度台"]
const MESSAGES := [
	"点按疾跑键起跑，跳过第一道检修缝。",
	"撑跃越过闸机，随即滑铲穿过低矮风口。",
	"沿平台右转，跨过断口后滑铲；斜梁是进阶捷径。",
	"抓边攀上联络桥，向右转入二号站台。",
	"冲刺跳过首个缺口，贴左墙再跳入蹬墙跑；也可向右绕行。",
	"撑跃后落到下层，落地前按下滑铲翻滚，左转穿过南连廊。",
	"从黄线起跳，再攀上桥头，左转回到主线。",
	"滑过风口，在指示箭头末端起跳。",
	"先撑跃，接一次冲刺跳，留出右转空间。",
	"攀上北联络线，右转后下落翻滚，面向末班车。",
	"滑过风口，瞄准两段连跳的落点，直达调度台。"
]

static func build(stage:Node3D) -> Dictionary:
	var k:=Kit.new(stage)
	k.configure(false)
	var points:Array[Vector3] = [
		Vector3(0,0,0),Vector3(0,0,-22),Vector3(0,0,-44),Vector3(0,0,-66),Vector3(0,0,-88),
		Vector3(22,0,-88),Vector3(44,1.85,-88),Vector3(44,1.85,-66),Vector3(44,1.85,-44),
		Vector3(44,1.85,-22),Vector3(44,-.50,0),Vector3(66,-.50,0),Vector3(88,1.35,0),
		Vector3(88,1.35,-22),Vector3(88,1.35,-44),Vector3(88,1.35,-66),Vector3(88,1.35,-88),
		Vector3(110,3.2,-88),Vector3(132,3.2,-88),Vector3(132,.40,-66),
		Vector3(132,.40,-44),Vector3(132,.40,-22),Vector3(132,.40,0)
	]
	var legs:=[
		["jump",4.35,4.65],["vault",4.1,0],["slide",4.0,0],["jump",3.85,4.85],
		["slide",3.68,0],["climb",3.97,0],["jump",3.70,4.82],["wall",4.0,7.95],
		["vault",3.53,0],["drop",3.40,1.50],["jump",3.56,5.08],["climb",3.70,0],
		["slide",3.38,0],["jump",3.28,5.20],["vault",3.46,0],["jump",3.19,5.18],
		["climb",3.75,0],["jump",3.30,5.31],["drop",3.42,1.84],["slide",3.40,0],
		["jump",3.15,5.16],["jump",3.08,5.44]]
	k.build_track(points,legs,[1,3,5,6,8,10,12,14,16,19,22])
	k.secret_branch(points[2],-R,6.8)
	k.secret_branch(points[9],R,6.4)
	k.secret_branch(points[15],R,6.65)
	k.cut(points[3],points[5],1.68,5.9)
	k.bypass(points[7],points[8])
	_dress(k)
	var tips:Array[String]=[]
	tips.assign(MESSAGES)
	var data:=k.finish(-5.2,tips)
	data.gate_names=TITLES
	data.hints=tips
	data.gear=[{"point":points[0]+N*3.6+U*.10+R*.90,"kind":"jump"},{"point":points[7]+U*.10,"kind":"speed"},
		{"point":points[13]+U*.10,"kind":"speed"},{"point":points[20]+U*.10,"kind":"jump"}]
	return data

static func _dress(k:Kit) -> void:
	k.mat("enamel","b2bfc9",.42,.31)
	k.mat("cobalt","243f99",.45,.42)
	k.mat("glass","1b314b",.15,.62,.12)
	k.mat("interior","75b5dd",.27,.19,.61)
	k.mat("tile","97a2ac",.6,.25)
	k.mat("rim","95bde0",.42,.03,.83)
	k.mat("dial","a9c4cd",.61,.08,.51)
	var vault:=k.mat("skylight","669fd9",.24,.28)
	vault.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	vault.albedo_color.a=.14
	vault.cull_mode=BaseMaterial3D.CULL_BACK
	# Trains on the main lines are parked; the express line is out of reach.
	# Leave the overhead crossovers and each clue branch entirely clear.
	k.box(Vector3(66,-9.62,-44),Vector3(220,.52,410),"ink")
	for x:int in [-12,9,33,55,77,99,121,144]:
		_line(k,x)
	for i in 4:
		var x:=44.*i
		var d:=N if i%2==0 else -N
		_arch(k,x)
		_platform(k,x,d,i)
		_train(k,Vector3(x+(9 if i==0 else -11),-2.25,-44),3,i%2==0)
		# Two service cars stabled beyond each buffer, behind the transfer decks.
		_train(k,Vector3(x+(9 if i==0 else -11),-2.25,27 if i%2==0 else -115),2,false)
	_express(k)
	for i:int in [-1,1]:
		var x:=66.+i*89.
		k.box(Vector3(x,1,-44),Vector3(.74,21,173),"concrete")
		for j in 12:
			var mid:=Vector3(x-i*.63,1.5,33-j*14.)
			k.box(mid,Vector3(.60,9.6,12.65),"glass")
			for row in 3:
				k.box(mid+U*(row*3.0-3.)-R*i*.34,Vector3(.12,1.98,11.73),"interior" if (row+j)%3 else "cobalt",false,Basis.IDENTITY,false)
			k.box(mid+U*5.35,Vector3(1.18,.14,13.7),"rim",false,Basis.IDENTITY,false)
			k.box(mid-N*6.84,Vector3(1.6,18,.61),"steel")
	for direction:Vector3 in [-N,N]:
		var p:=Vector3(66,-.45,-44)+direction*91.0
		k.box(p+U*6.,Vector3(180,3.8,3.2),"dark")
		k.box(p+U*4.13-direction*1.46,Vector3(180,.16,.38),"rim",false,Basis.IDENTITY,false)
		for i in 9:
			var stud:=p+R*(i*22.-88.)
			k.box(stud-U*3,Vector3(3.3,16,4),"dark")
			k.box(stud-direction*2.,Vector3(.35,8.63,.28),"accent",false,Basis.IDENTITY,false)
		# A skyline through the open south and north faces of the station.
		for j in 30:
			var size:=k.rng.randf_range(9.,38.)
			var h:=k.rng.randf_range(14.,70.)
			var spire:=p+R*k.rng.randf_range(-163.,163.)+direction*k.rng.randf_range(34.,126.)
			k.box(spire+U*(h*.5-11.),Vector3(size,h,21.4),"dark" if j%2 else "steel",false,Basis.IDENTITY,false)
			k.box(spire+U*(h-10.5),Vector3(size*.57,2.,11.4),"ink",false,Basis.IDENTITY,false)
			k.box(spire-direction*10.72+U*(h-11.8),Vector3(size,.23,.15),"accent",false,Basis.IDENTITY,false)

static func _arch(k:Kit,x:float) -> void:
	# A truss web in the transversal ribs and continuous luminous stringers.
	var curve:Array[Vector3]=[]
	for a in 13:
		var angle:=PI*float(a)/12.0
		curve.append(Vector3(x-21.92*cos(angle),8.7+9.6*sin(angle),0))
		if a%2==0:
			k.beam(curve[a]-N*38.,curve[a]+N*126.,.39,.36,"steel")
			k.beam(curve[a]-N*38.-U*.32,curve[a]+N*126.-U*.32,.12,.10,"rim",false,false)
		if a>0:
			var left:=curve[a-1]
			var b:=curve[a]
			var rot:=Basis(N,-atan2(b.y-left.y,b.x-left.x))
			k.box((left+b)*.5+U*.32+N*44,Vector3(left.distance_to(b),.06,164.),"skylight" if a%4 else "steel",false,rot,false)
	for rib in 9:
		var base:=N*(rib*20.-36.)
		for i in 12:
			var edge:=curve[i]+base
			var end:=curve[i+1]+base
			k.beam(edge,end,.33,.29,"bare")
			k.beam(edge-U*.94,end-U*.94,.23,.22,"steel")
			k.beam(edge-U*.94*(i%2),end-U*.94*((i+1)%2),.16,.16,"steel")
		for side:int in [-1,1]:
			var col:=base+R*(x+21.97*side)
			if side==1 or x==0:
				k.box(col,Vector3(1.21,17.45,1.2),"steel")
				k.box(col-U*3.,Vector3(2.20,11.3,2.2),"concrete")
				k.box(col+U*2.61,Vector3(2.3,.26,2.3),"accent",false,Basis.IDENTITY,false)
			k.beam(col+U*2.46,col-R*side*6.15+U*13.53,.5,.5,"bare")
			k.beam(col+U*4.64,col-R*side*3.42+U*11.23,.25,.25,"steel")

static func _platform(k:Kit,x:float,d:Vector3,index:int) -> void:
	for s:int in [-1,1]:
		var beam_x:=x+s*4.86
		var hanging:=Vector3(beam_x,9.42,0)
		k.beam(hanging-N*14,hanging+N*102,.24,.31,"dark")
		k.beam(hanging-N*14-U*.17,hanging+N*102-U*.17,.16,.077,"lamp",false,false)
		for j in 6:
			var anchor:=hanging+N*(20.*j-6.)
			k.beam(anchor,anchor+U*7.88,.076,.076,"steel",false,false)
	for j in 2:
		var origin:=Vector3(x,7.72,(-14. if d==N else -74.))+d*56.*j
		k.box(origin,Vector3(12.85,1.82,.37),"ink")
		k.box(origin-U*.89,Vector3(12.9,.11,.4),"accent",false,Basis.IDENTITY,false)
		var right:=d.cross(U)
		var text:="0%d    /    %s    ·    %s"%[index+1,["北港快线","南环列车","直达专线","末班列车"][index],["NORTH","SOUTH","EXPRESS","LAST"][index]]
		k.sign_at(origin-d*.245,d,text,11.9,1.34,"trail","ink",.0134)
		if j==0:
			var clock:=origin+right*8.39
			_clock(k,clock,d)
			k.light(origin-U*2.70,"82baff",2.4,9.3)
		var side:=1 if index==0 else -1
		var edge:=origin+R*side*14.8-U*9.74
		k.box(edge,Vector3(3.7,1.38,31.35),"concrete")
		k.box(edge+U*.72,Vector3(3.65,.08,31.26),"tile")
		for row in 4:
			var post:=edge+N*(row*8.-12.)
			k.box(post+U*3.9,Vector3(.43,6.4,.53),"bare")
			k.box(post+U*7.1,Vector3(4.52,.27,8.01),"cobalt")
			k.box(post+U*6.94-R*side*1.6,Vector3(.23,.16,7.75),"lamp",false,Basis.IDENTITY,false)
			k.box(post+N*2.26+U*1.4,Vector3(.66,.18,2.54),"dark")
			k.box(post+N*2.26+U*1.73+R*side*.32,Vector3(.11,.57,2.55),"teal")
			for end:int in [-1,1]:
				k.box(post+N*(2.26+.9*end)+U*1.08,Vector3(.36,.52,.24),"steel")

static func _clock(k:Kit,mid:Vector3,d:Vector3) -> void:
	var right:=d.cross(U)
	k.pipe(mid+d*.21,mid-d*.21,3.23,"ink",24)
	k.pipe(mid-d*.22,mid-d*.27,2.91,"dial",24,false)
	k.beam(mid+U*1.6,mid+U*8.51,.13,.13,"steel")
	var p:=mid-d*.30
	for i in 12:
		var hand:=right*sin(i*TAU/12.)+U*cos(i*TAU/12.)
		k.beam(p+hand*(.98 if i%3==0 else 1.16),p+hand*1.34,.104,.073,"ink",false,false)
	k.beam(p,p-U*.48-right*.62,.16,.13,"ink",false,false)
	k.beam(p,p+U*.68+right*.93,.126,.102,"ink",false,false)
	k.beam(p-d*.06,p-d*.06-U*.96+right*.53,.042,.041,"rust",false,false)

static func _line(k:Kit,x:float) -> void:
	k.box(Vector3(x,-3.44,-44),Vector3(4.97,.78,363),"dark")
	for s:int in [-1,1]:
		k.box(Vector3(x+s*2.16,-2.79,-44),Vector3(.53,.96,363),"steel")
		k.box(Vector3(x+s*2.16,-2.30,-44),Vector3(.106,.035,363),"rim",false,Basis.IDENTITY,false)
		k.box(Vector3(x+s*.98,-2.84,-44),Vector3(.19,.39,363),"bare")
		k.box(Vector3(x+s*1.38,-2.87,-44),Vector3(.27,.22,363),"ink",false,Basis.IDENTITY,false)
	for i in 65:
		k.box(Vector3(x,-3.,51.-i*3.),Vector3(4.48,.22,.85),"ink",false,Basis.IDENTITY,false)

static func _express(k:Kit) -> void:
	# Entire non-playable express consists move together, no car-by-car process.
	var shuttle:=Node3D.new()
	shuttle.name="ThroughService"
	k.stage.add_child(shuttle)
	var train:=Kit.new(shuttle)
	train.mats=k.mats
	_train(train,Vector3(-12,-2.25,0),5,true)
	_train(train,Vector3(144,-2.25,54),4,false)
	train.route=[Vector3.ZERO,N]
	train.finish(-10.,[])
	shuttle.position=Vector3(0,0,113)
	var path:=shuttle.create_tween().set_loops()
	path.tween_property(shuttle,"position:z",-278.,15.4)
	path.tween_interval(2.8)
	path.tween_property(shuttle,"position:z",113.,0.)

static func _train(k:Kit,origin:Vector3,count:int,blue:bool) -> void:
	var coat:="cobalt" if blue else "teal"
	for c in count:
		var p:=origin+N*(c-(count-1)*.5)*18.76
		k.box(p+U*.5,Vector3(3.35,1.,18.57),"ink")
		k.box(p+U*1.32,Vector3(3.87,1.57,18.31),"enamel")
		k.box(p+U*2.53,Vector3(3.89,1.12,18.29),"glass")
		k.box(p+U*3.28,Vector3(3.68,.46,18.23),"enamel")
		k.box(p+U*3.52,Vector3(3.00,.18,18.11),"bare")
		k.box(p+U*3.68,Vector3(2.05,.39,8.5),"steel")
		for s:int in [-1,1]:
			k.box(p+R*s*1.94+U*1.34,Vector3(.022,.54,18.25),coat,false,Basis.IDENTITY,false)
			k.box(p+R*s*1.95+U*1.68,Vector3(.028,.057,18.23),"rim",false,Basis.IDENTITY,false)
			# Side skirt / low sill breaks up the broad painted fairing.
			k.box(p+R*s*1.922+U*.76,Vector3(.046,.23,18.30),"ink",false,Basis.IDENTITY,false)
			k.box(p+R*s*1.93+U*1.97,Vector3(.046,.13,18.24),"glass",false,Basis.IDENTITY,false)
			k.box(p+R*s*1.8+U*3.32,Vector3(.43,.43,18.16),"enamel",false,Basis(N,s*.69))
			for j in 8:
				var glass:=p+R*s*1.95+N*(j-3.5)*2.21+U*2.54
				if j==1 or j==6:
					k.box(glass-U*.65,Vector3(.04,2.71,1.91),coat,false,Basis.IDENTITY,false)
					for h:int in [-1,1]:
						k.box(glass+R*s*.03+N*h*.46,Vector3(.04,.82,.67),"interior",false,Basis.IDENTITY,false)
					k.box(glass-U*.64+R*s*.03,Vector3(.046,2.64,.061),"ink",false,Basis.IDENTITY,false)
					k.box(glass-U*1.89+R*s*.047,Vector3(.069,.059,1.91),"rim",false,Basis.IDENTITY,false)
				else:
					k.box(glass,Vector3(.032,.83,1.89),"interior" if j%3 else "glass",false,Basis.IDENTITY,false)
					k.box(glass+R*s*.022+U*.32,Vector3(.038,.059,1.79),"lamp",false,Basis.IDENTITY,false)
		if c==0 or c==count-1:
			var dir:=N if c>0 else -N
			var nose:=p+dir*9.34
			_cab(k,nose,dir,c>0,coat)
		else:
			k.box(p+U*1.78+N*9.4,Vector3(3.32,2.72,.5),"ink")

static func _cab(k:Kit,nose:Vector3,d:Vector3,leading:bool,coat:String) -> void:
	# Raked windshield, chamfered shoulders and a recessed magnetic coupler.
	# These use the car's existing batches, including the moving express.
	var rake:=Basis(R,-d.z*.56)
	k.box(nose+U*.78+d*.19,Vector3(3.27,.67,2.02),"ink",false,Basis.IDENTITY,false)
	k.box(nose+U*1.47+d*.28,Vector3(3.15,1.25,2.25),"enamel")
	k.box(nose+U*2.52+d*.62,Vector3(3.31,1.61,.77),"glass",false,rake)
	k.box(nose+U*3.34-d*.19,Vector3(3.23,.21,1.22),"enamel")
	k.box(nose+U*1.60+d*1.424,Vector3(3.19,.40,.09),"ink")
	k.box(nose+U*1.27+d*1.409,Vector3(3.14,.105,.059),coat,false,Basis.IDENTITY,false)
	k.box(nose+U*.89+d*1.247,Vector3(1.07,.37,.42),"ink",false,Basis.IDENTITY,false)
	k.box(nose+U*.89+d*1.449,Vector3(.63,.18,.11),"interior",false,Basis.IDENTITY,false)
	for s:int in [-1,1]:
		var cheek:=Basis(U,-s*d.z*.24)
		k.box(nose+U*1.47+d*.28+R*1.487*s,Vector3(.714,1.24,2.17),"enamel",false,cheek)
		k.box(nose+U*2.68+d*.31+R*1.489*s,Vector3(.452,1.29,1.01),"glass",false,rake)
		k.box(nose+U*1.63+d*1.481+R*1.20*s,Vector3(.62,.104,.058),"lamp" if leading else "stop",false,Basis.IDENTITY,false)
		k.box(nose+U*1.52+d*1.48+R*1.43*s,Vector3(.15,.060,.061),"lamp" if leading else "stop",false,Basis.IDENTITY,false)
