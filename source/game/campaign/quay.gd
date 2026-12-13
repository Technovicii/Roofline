extends RefCounted
## Episode 01 - A route threading the cargo cells of an anchored carrier.
const Kit = preload("res://game/campaign/botanic_kit.gd")
const U := Vector3.UP
const PATH := [
	[0,0,0], [0,0,-18], [0,.22,-36], [0,.45,-53],
	[18,.45,-53], [36,.45,-53], [36,.45,-71], [36,.83,-89],
	[36,1.1,-106], [18,1.1,-106], [0,1.48,-106], [-17,1.48,-106],
	[-17,1.1,-124], [-17,.45,-142], [-17,.45,-159], [1,.70,-159],
	[19,1.15,-159], [19,1.15,-178], [19,1.15,-196]]
const SIZES := [
	[11.4,17], [9.7,15], [7.65,14.6], [14.5,14.5],
	[15,7.65], [14.5,14.5], [8.2,15], [7.65,14.4],
	[14.5,14.5], [15.3,6.8], [14.6,7.7], [14.5,14.5],
	[6.0,15.2], [7.65,14.7], [14.5,14.5], [15,7.3],
	[14.5,14.5], [7.6,16], [17,18.2]]
const GATES := [2,3,5,7,8,10,12,14,16,18]
const SAFE := [0,3,5,8,10,13,16,17]
const COLORS:=["9f4434","315267","c87833","427473","b6b2a2","8b4337","265671"]
const CRANE:="dc762d"
const IRON:="293c48"
const IVORY:="b2b8af"

static func build(stage:Node3D) -> Dictionary:
	var b:=Kit.new(stage,1253)
	var map:=b.record(PATH,SIZES,GATES,
		["集装箱列","起重机东口","二号装卸台","舱顶","桅杆弯道","轮机房","外舷","防波堤","客运栈桥","信号船台"],
		["青色连板可以直跑，琥珀边线前起跳","落地后右转，穿过吊架","跨过东侧窄口","翻过短栏，跑向高箱","在长货舱末端左转","跨过红白相间的箱列","过窄桥，向右转往船尾","穿越外舷，沿灯带前进","右转跨过两处货箱","沿登船桥直达北灯台"],
		[Vector3(-10,.32,-36),Vector3(46,.93,-89),Vector3(-26,1.2,-124)],-6.)
	map["obstacles"]={6:"vault", 17:"vault"}
	preload("res://game/campaign/industry_art.gd").quay(b)
	b.water(Vector3(0,-6.25,-72),Vector2(1000,1000),1.0)
	for i in PATH.size():
		var p:=b.route[i]-U*.1
		var sz:Vector2=b.extents[i]
		var across:=sz.x>sz.y
		if i in [2,4,7,10,13,15]:
			for n in [-1,0,1]:
				var center:Vector3=p+(Vector3.BACK if across else Vector3.RIGHT)*n*minf(sz.x,sz.y)/3.
				var wide:=minf(sz.x,sz.y)/3.-.035
				var long:=maxf(sz.x,sz.y)
				_container(b,center,long,wide,across,COLORS[(i+2+n)%7],true)
				_container(b,center-U*2.57,long,wide,across,COLORS[(i+4-n)%7],false)
			b.collision(p-U*2.74,Vector3(sz.x,5.48,sz.y))
		else:
			_pier(b,p,sz,i)
	b.path_markings(SAFE,[8,10])
	b.hurdle(Vector3(36,.45,-71),Vector3.FORWARD,5.4)
	b.hurdle(Vector3(19,1.15,-178),Vector3.FORWARD,6.65)
	for q in map.secrets:
		var p:Vector3=q-U*.1
		_container(b,p,11.7,4.4,false,"e29d4c",true)
		_container(b,p-U*2.57,11.7,4.4,false,"316673",false)
		b.collision(p-U*2.56,Vector3(4.4,5.12,11.7))
		b.add(p-U*5.56,Vector3(5,1,12.2),"383c45","alloy")
	# Shorter sprint lines cut two corners; both require longer landings.
	_bypass(b,Vector3(0,.22,-40),Vector3(12,.45,-53))
	_bypass(b,Vector3(-17,.45,-147.5),Vector3(-5,.70,-159))
	_gantry(b,Vector3(0,0,-14),13.2,19.5,1)
	_gantry(b,Vector3(36,0,-74),12.,23.5,2)
	_gantry(b,Vector3(-17,0,-144),13.,21.,3)
	_gantry(b,Vector3(19,0,-189),15.,24.,4)
	# A dry dock at the start, a moored freighter alongside the run and
	# container yards on the western breakwater.
	for m in 2:
		for i in 14:
			var x:=(-29. if m==0 else 61.) + 6.0*float(m)
			var z:=-10.-i*15.
			var h:=b.rng.randi_range(1,4)
			for tier in h:
				for lane in 3:
					var p:=Vector3(x+(-1 if m==0 else 1)*(lane+1)*2.6,-4.85+tier*2.58,z)
					_container(b,p,14.76,2.57,false,COLORS[b.rng.randi_range(0,6)],false)
	b.add(Vector3(-51,-5.8,-108),Vector3(42,4,241),"424a53","alloy")
	b.add(Vector3(81,-5.8,-108),Vector3(30,4,241),"424a53","alloy")
	for n in 5:
		_gantry(b,Vector3(-44,0,-10-n*45),12.,24.+n*2.6,6+n)
		_gantry(b,Vector3(79,0,-20-n*55),12.,23.+n*2.,12+n)
	_ship(b,Vector3(24,-5.7,-8),false)
	_ship(b,Vector3(53,-5.7,-142),true)
	_ship(b,Vector3(-48,-5.7,-270),false)
	_ship(b,Vector3(69,-5.7,-262),false)
	_pilot_house(b,Vector3(19,1.15,-202.6))
	for row in 2:
		for j in 18:
			var h:=b.rng.randf_range(13.,33.)
			var p:=Vector3(-112.+j*13.,h*.5-7.,-295.-row*27.)
			b.add(p,Vector3(11,h,16),"425367")
			for stripe in 3:
				b.add(p+U*(2.-stripe*2.4),Vector3(11.1,.5,16.1),"9a9690","alloy")
	for c in 3:
		var n:=Vector3(48+c*6.,0,-206.)
		b.add(n+U*5.5,Vector3(4,25,4),"d9d6b9","alloy",Basis.IDENTITY,false,"o")
		for i in 3: b.add(n+U*(11.+i*2.),Vector3(4.05,1.,4.05),"b94834","alloy",Basis.IDENTITY,false,"o")
	# Quay fixtures are kept off the run and outside all secret jump volumes.
	for i in [0,3,5,8,11,14,16,18]:
		var p:=b.route[i]-U*.10
		var w:=b.extents[i].x*.5-.6
		var l:=b.extents[i].y*.5-.6
		for s in [-1,1]:
			var base:=p+Vector3(w*s,0,l)
			b.pipe(base,base+U*3.65,.086,IRON)
			b.add(base+U*3.61,Vector3(.45,.22,.45),"ffc66c","signal")
			b.add(base+U*.17,Vector3(.46,.34,.46),"5e666c","alloy",Basis.IDENTITY,true)
	b.plaque(Vector3(0,5.62,-14),"A 01    /    NORTH DOCK",Vector3.BACK,.63,"fff3cd")
	b.plaque(Vector3(36,5.62,-74),"B 02    /    TRANSFER",Vector3.BACK,.66,"fff3cd")
	b.plaque(Vector3(-17,5.62,-144),"C 03    /    PILOT",Vector3.BACK,.72,"fff3cd")
	for j in [[0.,-14.,19.5],[36.,-74.,23.5],[-17.,-144.,21.]]:
		for side in [-1.,1.]:
			var p:=Vector3(j[0]+side*3.,5.9,j[1])
			b.pipe(p,p+U*(j[2]-5.9)+Vector3.BACK*2.45,.074,IRON)
	b.finish()
	return map

static func _container(b:Kit,p:Vector3,length:float,width:float,across:bool,col:String,close:bool) -> void:
	var r:=Basis(U,PI*.5 if across else 0.)
	b.add(p-U*1.275,Vector3(width,2.55,length),col,"iron",r)
	for side in [-1,1]:
		var edge:Vector3=p+r.x*(width*.5-.04)*side
		b.add(edge-U*.055,Vector3(.12,.1,length+.01),"344652","alloy",r)
		if not close: continue
		# A dark gasket and bottom sill under the handwheel rods. These
		# small fittings only appear on the doors beside the playable deck.
		var end:Vector3=p+r.z*length*.5*side
		b.add(end-U*1.27,Vector3(.036,2.36,.047),"132733","alloy",r)
		b.add(end-U*2.44,Vector3(width-.09,.125,.083),IRON,"alloy",r)
		for k in [-1,1]:
			var fx:Vector3=p+r.z*length*.5*k
			b.add(fx+r.x*(width*.5-.07)*side-U*1.29,Vector3(.13,2.54,.12),IRON,"alloy",r)
			b.add(fx+r.x*width*.255*side-U*1.29,Vector3(.065,2.35,.12),IVORY,"alloy",r)
			b.add(fx+r.x*width*.33*side-U*1.88,Vector3(.4,.07,.14),IVORY,"alloy",r)
			for level in [.42,2.16]:
				b.add(fx+r.x*width*.255*side-U*level,Vector3(.175,.084,.16),IRON,"alloy",r)
			b.add(fx+r.x*(width*.5-.19)*side-U*.2,Vector3(.24,.17,.08),"d3a153","signal",r)

static func _pier(b:Kit,p:Vector3,sz:Vector2,i:int) -> void:
	b.add(p-U*.47,Vector3(sz.x,.94,sz.y),"e0ddd2","plank",Basis.IDENTITY,true)
	b.add(p-U*.86,Vector3(sz.x+.06,.25,sz.y+.06),"40555c","alloy")
	for sx in [-1,1]:
		for szs in [-1,1]:
			var pt:=p+Vector3((sz.x*.5-.7)*sx,0,(sz.y*.5-.7)*szs)
			b.pipe(pt-U*.9,pt-U*9.,.73,"455159")
			b.pipe(pt-U*1.15,pt-U*1.71,.89,"d6a247")
		for j in 7:
			var pt:=p+Vector3((sz.x*.5-.23)*sx,.014,sz.y*(j-3)/7.)
			b.add(pt,Vector3(.15,.02,sz.y/9.),"c7b77d","stone")
		if not i in [0,1,6,9,12,17]: continue
		var rail:=p+Vector3((sz.x*.5-.08)*sx,0,0)
		if i==9: rail=p+Vector3(0,0,(sz.y*.5-.08)*sx)
		var d:=Vector3.RIGHT if i==9 else Vector3.BACK
		var extent:float=(sz.x if i==9 else sz.y)*.35
		var hh:=.99 if i!=12 else .71
		for signum in [-1,0,1]:
			var v:Vector3=rail+d*extent*signum
			b.pipe(v,v+U*hh,.078,IRON)
			b.add(v+U*.056,Vector3(.165,.112,.165),"253942","alloy")
			b.add(v+U*(hh-.097),Vector3(.084,.094,.084),"bbc0b0","alloy")
		b.link(rail-d*extent+U*.103,rail+d*extent+U*.103,.051,.13,IRON,"alloy")
		for h in [hh,.38]:
			b.pipe(rail-d*extent+U*h,rail+d*extent+U*h,.066,"f3a345")
		if i!=12:
			b.collision(rail+U*hh*.5,Vector3(extent*2.,hh,.1) if i==9 else Vector3(.1,hh,extent*2.))

static func _bypass(b:Kit,a:Vector3,c:Vector3)->void:
	var d:=(c-a).normalized()
	var m:=(a+c)*.5
	b.link(a+d*4.-U*.15,c-d*4.-U*.15,1.86,.30,"396b77","alloy",true)
	b.arrow(m+U*.016,d,"7cf4d1","accent",1.15)

static func _gantry(b:Kit,p:Vector3,w:float,height:float,index:int) -> void:
	var top:=p+U*height
	for side in [-1,1]:
		for z in [-1,1]:
			var foot:=p+Vector3(side*w,-6.5,4*z)
			var cap:=top+Vector3(side*w*.72,-1.,2.3*z)
			b.pipe(foot,cap,1.24,CRANE,"alloy","b")
			b.pipe(foot+U*3.,cap-Vector3.BACK*4.6*z,.37,IRON,"alloy","b")
			b.add(foot+U*2.2,Vector3(2.55,3.8,3.3),IRON)
		var x:float=w*side*.72
		b.add(top+Vector3(x,-.4,0),Vector3(2.4,1.4,7.8),"a2462c","alloy")
		for j in 2:
			b.pipe(top+Vector3(x,.2,2.5*j),top+Vector3(x,9.,1.25),.52,CRANE)
		b.pipe(top+Vector3(x,9.,1.25),top+Vector3(23.5*side,.8,0),.108,IRON)
		b.pipe(top+Vector3(x,9.,1.25),top+Vector3(0,.8,0),.108,IRON)
		b.add(top+Vector3(x,9.,1.25),Vector3(.39,.24,.39),"ffd364","signal")
		b.add(top+Vector3(0,0,2.48*side),Vector3(50.,1.56,1.25),CRANE,"alloy")
		for j in 16:
			var off:=Vector3(-24.+j*3.,.7,2.5*side)
			b.pipe(top+off,top+off+Vector3(1.5,1.44,0),.09,IVORY)
			b.pipe(top+off+Vector3(1.5,1.44,0),top+off+Vector3(3.,0,0),.09,IVORY)
		b.add(top+Vector3(0,2.19,2.5*side),Vector3(49.,.21,.21),IRON,"alloy")
	var trolley:=Vector3(-3.3 if index%2==0 else 5.2,0,0)
	b.add(top+trolley,Vector3(6.,2.8,5.7),IVORY,"alloy")
	b.add(top+trolley+Vector3(0,-1.32,3),Vector3(3.4,2.1,1.7),"264052","alloy")
	for s in [-1,1]:
		var anchor:=top+trolley+Vector3(s*1.9,0,0)
		b.pipe(anchor,anchor-U*9.,.055,IRON)
		b.pipe(anchor+Vector3.BACK,anchor-U*9.+Vector3.BACK,.055,IRON)
	b.add(top+trolley-U*9.,Vector3(5,.4,2.8),"e69c46","alloy")

static func _ship(b:Kit,p:Vector3,reverse:bool) -> void:
	var dir:=Vector3.FORWARD if reverse else Vector3.BACK
	b.add(p,Vector3(14.,2.9,49.),"1f3640","alloy")
	b.add(p+U*.78,Vector3(14.2,.47,49.2),"995239","alloy")
	b.add(p+U*1.5,Vector3(14.2,.23,49.2),"afc0b6","alloy")
	for x in 4:
		for row in 3:
			var h:=b.rng.randi_range(1,2)
			for n in h:
				_container(b,p+Vector3(-4.05+x*2.7,4.15+n*2.58,0)+dir*(8.8-row*12.2),11.95,2.58,false,COLORS[(x+3*row+n)%7],false)
	_pilot_house(b,p+U*1.6+dir*20.)

static func _pilot_house(b:Kit,p:Vector3)->void:
	b.add(p+U*2.2,Vector3(9.,4.4,4.0),IVORY,"alloy",Basis.IDENTITY,true)
	b.add(p+U*5.42,Vector3(12.,2.1,4.78),"213d51","alloy",Basis.IDENTITY,true)
	b.add(p+U*6.57,Vector3(12.8,.37,5.1),IVORY,"alloy")
	for i in range(-5,6):
		b.add(p+Vector3(i,5.42,2.42),Vector3(.1,2.2,.1),IVORY)
	b.pipe(p+U*6.72,p+U*13.,.23,IRON)
	for h in [9.,11.]:
		b.pipe(p+U*h-Vector3.RIGHT*1.75,p+U*h+Vector3.RIGHT*1.75,.18,IRON)
	b.add(p+U*13.1,Vector3(.42,.26,.42),"ffc76e","signal")
