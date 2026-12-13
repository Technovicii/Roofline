extends RefCounted
## XI. The clockworks are offset from the roofs. On the main line, an
## incoming copper shutter always leaves a full slide-height opening.
const Kit:=preload("res://game/campaign/master_kit.gd")
const R:=Vector3.RIGHT
const N:=Vector3.FORWARD
const U:=Vector3.UP
const TITLES:=["更衣间","报时庭","铁皮街","擒纵门","天井","西钟楼","青瓦檐","偏摆架","弦桥","铜叶廊","分针轴","主钟台","十二点"]
const TIPS:=[
	"疾跑撑过矮箱，过机械闸。绿灯能跑过，黄灯按住 Ctrl 滑铲。",
	"贴左墙疾跑起跳再接长跳。手边的拾音镜能接收同层 12 米内的回声。",
	"右转上坡，撑过矮箱再过机械闸。黄灯时滑铲，不必等灯。",
	"上高台先抓边，再右转疾跑跳过瓦缝。",
	"先下坠翻滚，再穿低闸。窄梁上别大幅摆动视角。",
	"右转贴右墙跑，落地滑过机械闸，或趁绿灯直冲。",
	"对正前方斜檐。在脚印处收步，按住 Q 蓄满松开，再冲刺跳。",
	"滑过机械闸，抓攀左前方屋顶，再越过箱子。",
	"按箭头走过两个弯口。紫色双墙是可选捷径，切墙后再蹬回中线。",
	"翻过矮箱，走窄梁，贴左墙跑过天井。",
	"右转跨过屋脊缺口。沿上坡走，紧接着滑过机械闸。",
	"贴右侧高墙起跳，落地对准铜色起跳线，再飞越最后一道瓦缝。",
	"滑过低闸后按住 Q 蓄满松开，登上主钟楼。"
]
const STOPS:=[2,4,7,9,12,14,16,19,22,25,28,30,32]

static func build(stage:Node3D) -> Dictionary:
	var k:=Kit.new(stage)
	k.prepare(1)
	k.mat("masonry","785857",.79,.03,.046)
	k.mat("window","eaad78",.26,.19,.58)
	var p:Array[Vector3]=[
		Vector3(-41,0,18),Vector3(-41,0,1),Vector3(-41,0,-17),
		Vector3(-41,0,-38),Vector3(-41,0,-57),
		Vector3(-23,4.3,-57),Vector3(-7,4.3,-57),Vector3(13,4.3,-57),
		Vector3(31,6.39,-57),Vector3(31,6.39,-37),
		Vector3(31,2.19,-17),Vector3(31,2.19,1),Vector3(31,2.19,20),
		Vector3(10,2.19,20),Vector3(-8,2.19,20),
		Vector3(-24,2.19,36),Vector3(-40,2.19,52),
		Vector3(-56,2.19,68),Vector3(-73,4.27,68),Vector3(-90,4.27,68),
		Vector3(-109,4.27,68),Vector3(-109,4.27,49),Vector3(-109,4.27,30),
		Vector3(-109,4.27,12),Vector3(-109,4.27,-5),Vector3(-109,4.27,-26),
		Vector3(-90,4.27,-26),Vector3(-72,8.41,-26),Vector3(-72,8.41,-46),
		Vector3(-72,8.41,-67),Vector3(-72,8.41,-86),
		Vector3(-53,8.41,-86),Vector3(-33,8.41,-86)]
	k.lay(p,[
		["vault",3.69],["shutter",3.34],
		["left",3.45,8.76],["jump",2.64,5.86],
		["ramp",2.91],["vault",3.12],["shutter",3.25],
		["climb",3.33],["jump",2.58,5.94],
		["drop",3.08,3.83],["slide",3.42],["rail",2.95],
		["right",3.52,8.77],["shutter",3.39],
		["charge",3.06,7.82],["jump",2.32,6.04],
		["shutter",3.29],["climb",3.26],["vault",3.11],
		["jump",2.77,5.89],["slide",3.41],["jump",2.53,5.92],
		["vault",3.03],["rail",2.86],["left",3.57,8.99],
		["jump",2.46,6.07],["ramp",2.61],["shutter",3.32],
		["right",3.46,9.06],["jump",2.24,5.96],
		["slide",3.17],["charge",3.16,8.03]
	],STOPS)
	k.archive(4,-R,10.37)
	k.archive(14,N,10.12)
	k.archive(23,-R,10.47)
	k.issue(0,"pin")
	k.issue(2,"lens",2.95,.98)
	k.issue(4,"speed",1.87,-.94)
	k.issue(7,"step",2.73,-.71)
	k.issue(10,"pin",3.42,.97)
	k.issue(13,"lens",2.71,-.90)
	k.issue(16,"jump",2.61,.84)
	k.issue(19,"step",2.79,-.67)
	k.issue(22,"lens",2.68,-.91)
	k.issue(25,"pin",2.82,.86)
	k.issue(28,"step",2.87,-.84)
	var cut:=_switch(k,p[19],p[22])
	_dress(k,p)
	var result:=k.complete(-6.65,TITLES,TIPS)
	result.switch_path=cut
	return result

static func _switch(k:Kit,a:Vector3,b:Vector3) -> Dictionary:
	# A 13 m corner cut across the clock court. Neither a simple boost nor
	# the first wall alone reaches the exit. Both walls end before the main
	# route, so the normal right turn never needs this advanced technique.
	k.mat("violet","cba0ff",.36,.12,1.38)
	var d:=(b-a).normalized()
	var s:=d.cross(U)
	var center:=a.lerp(b,.5)
	var basis:=Basis.looking_at(d,U)
	var run:=center-d*6.5
	var receive:=center+d*6.5
	k._deck(a+d*.68,run,2.67)
	k._deck(receive,b-d*.46,3.35)
	k._edge(run-d*.081,d,2.67,"violet")
	k._edge(receive+d*.079,-d,3.35,"violet")
	for i in 4:
		k.arrow(a+d*(2.72+1.49*i)+U*.072,d,"violet",.74)
	for i in 3:
		k.arrow(receive+d*(1.28+1.24*i)+U*.052,d,"violet",.81)
	for signum:float in [-1.,1.]:
		var r:float=2.5 if signum>0. else -.60
		var panel:=center+s*(r+signum*.21)+U*1.68
		k.box(panel,Vector3(.42,6.68,18.6),"hull",true,basis)
		for j in 5:
			var y:float=-1.34+.931*j
			var trim:=panel-s*signum*.225+U*y
			k.beam(trim-d*9.11,trim+d*9.11,.027,.061,"violet" if j%2==0 else "brass",false,false)
		for i in 11:
			var point:=panel-s*signum*.239+d*(i-5)*1.62
			for j:float in [-1.,1.]:
				k.beam(point,point-d*.47+U*.33*j,.068,.057,"violet",false,false)
		for end:float in [-1.,1.]:
			k.box(panel+d*9.26*end,Vector3(.44,6.77,.13),"brass",false,basis)
	var label:=a+d*5.83+s*1.74
	k.beam(label-U*.71,label+U*1.65,.137,.15,"ink")
	k.sign_at(label+U*1.44,d,"捷径   /   双墙换步",2.74,.61,"violet","ink",.0069)
	k.sign_at(label+U*.85,d,"先左  →  右  →  蹬回",2.74,.53,"cream","ink",.006)
	return {"kind":"switch","from":a,"to":b,"at":a.distance_to(run)-.68,"gap":13.0,"start":19,"finish":22}

static func _dress(k:Kit,p:Array[Vector3]) -> void:
	var facade:=ShaderMaterial.new()
	facade.shader=preload("res://game/campaign/bellforge_facade.gdshader")
	facade.set_shader_parameter("grain",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	k.mats.masonry=facade
	k.mat("umber","78452e",.67,.16,.038)
	k.mat("zinc","33455c",.42,.46,.048)
	k.mat("patina","367672",.54,.42,.053)
	k.mat("sunset","f9b967",.42,.08,1.05)
	k.mat("roofred","803e35",.71,.16,.052)
	k.mat("clockbody","365364",.55,.56,.043)
	for key:String in ["zinc","patina","roofred","umber"]:
		var m:StandardMaterial3D=k.mats[key]
		m.albedo_texture=preload("res://assets/materials/concrete_floor_02_diff.jpg")
		m.uv1_triplanar=true
		m.uv1_world_triplanar=true
		m.uv1_scale=Vector3(.12,.14,.12)
		m.normal_enabled=true
		m.normal_texture=preload("res://assets/materials/concrete_floor_02_nor_gl.jpg")
		m.normal_scale=.59
	# Baked unit geometry repeated across the skyline.
	var cap:=CylinderMesh.new()
	cap.top_radius=.036
	cap.bottom_radius=.50
	cap.height=1.
	cap.radial_segments=4
	cap.rings=0
	k.models.spire=cap
	var bell:=CylinderMesh.new()
	bell.top_radius=.27
	bell.bottom_radius=.5
	bell.height=1.
	bell.radial_segments=16
	bell.rings=0
	k.models.bell=bell
	var towers:Array[Vector3]=[Vector3(-54,11,-34),Vector3(14,14,-36),Vector3(3,12,43),
			Vector3(-76,18,49),Vector3(-95,22,2),Vector3(-90,19,-67),Vector3(-17,17,-86)]
	for i in towers.size():
		_clock(k,towers[i],i)
	_streets(k,towers,p)
	_cornice(k,p)
	# A passage of high suspended steel bells above the final court.
	for i in [0,7,11,16,18,24,28,31]:
		var d:=((p[i+1]-p[i])*Vector3(1,0,1)).normalized()
		var s:=d.cross(U)
		var pos:=p[i]
		var b:=Basis.looking_at(d,U)
		for side:float in [-1.,1.]:
			var post:=pos+s*side*3.01
			k.box(post+U*2.11,Vector3(.38,6.31,.62),"hull",false,b)
			k.box(post+U*1.13,Vector3(.46,2.95,.75),"clockbody",false,b)
			for y:float in [.21,2.55,4.26]:
				k.box(post+U*y,Vector3(.49,.116,.76),"brass",false,b)
			k.pipe(post+U*3.98-d*.39,post+U*3.98-d*.92,.087,"wire",8,false)
			var lamp:=post+U*3.59-d*.92
			k.pipe(lamp-U*.43,lamp+U*.29,.38,"window",8,false)
			k.pipe(lamp+U*.29,lamp+U*.36,.51,"brass",8,false)
			k.pipe(lamp-U*.53,lamp-U*.395,.45,"zinc",8,false)
		k.beam(pos+s*3.38+U*4.93,pos-s*3.38+U*4.93,.63,.27,"umber")
		k.beam(pos+s*3.32+U*4.76,pos-s*3.32+U*4.76,.42,.095,"brass")
		for signum:float in [-1.,1.]:
			k.beam(pos+s*3.31*signum+U*5.04,pos+U*6.56,.66,.14,"patina")
		k.pipe(pos+U*5.15,pos+U*6.07,.12,"ink")
		k.shape(pos+U*5.64,Vector3(.74,.89,.74),"brass","bell")
		k.pipe(pos+U*5.16,pos+U*5.25,.91,"enamel",16)
		if i==0:
			k.sign_at(pos+U*4.57,d,"11   /   钟楼暗巷",4.63,.78,"cream","ink",.0083)
		k.light(pos+U*4.31,"ffc483",1.46,6.65)

static func _streets(k:Kit,towers:Array[Vector3],p:Array[Vector3]) -> void:
	k.box(Vector3(-39,-24.53,0),Vector3(1367,.78,1276),"slate",false,Basis.IDENTITY,false)
	# A canal under the mechanical district; sodium shop lights reflect
	# from its own material rather than a second viewport.
	k.mat("canal","193547",.21,.66,.13)
	k.box(Vector3(-16,-23.85,-18),Vector3(15.83,.63,382.6),"canal",false,Basis.IDENTITY,false)
	for i in 41:
		var v:=Vector3(k.rng.randf_range(-21.,-12.),-23.461,k.rng.randf_range(-128.,103.))
		k.box(v,Vector3(k.rng.randf_range(.43,3.8),.03,.087),"window",false,Basis.IDENTITY,false)
	for signum:float in [-1.,1.]:
		k.box(Vector3(-16+signum*7.86,-22.81,-17),Vector3(.39,2.52,383),"enamel",false,Basis.IDENTITY,false)
	# Each roof is placed only after checking the actual line of every
	# route, the twin wall cut and the three side station landings.
	var spans:Array=[]
	for i in range(1,p.size()): spans.append([p[i-1],p[i]])
	for b in k.branches: spans.append([p[b.start],b.point])
	spans.append([p[19],p[22]])
	for x in range(-14,9):
		for z in range(-10,10):
			var at:=Vector3(x*13.+3.,0.,z*13.+3.)
			if absf(at.x+16.)<11.: continue
			var nearest:=INF
			for pair in spans:
				var line:Vector3=(pair[1]-pair[0])*Vector3(1,0,1)
				var delta:Vector3=(at-pair[0])*Vector3(1,0,1)
				var f:=clampf(delta.dot(line)/line.length_squared(),0.,1.)
				nearest=minf(nearest,delta.distance_to(line*f))
			for tower in towers:
				nearest=minf(nearest,Vector2(tower.x-at.x,tower.z-at.z).length()-.97)
			if nearest<9.56: continue
			var high:=k.rng.randf_range(-10.96,4.16)
			if nearest>27.: high+=k.rng.randf_range(-3.,14.)
			if nearest<16.: high-=1.8
			var sides:=k.rng.randf_range(8.53,10.23)
			var depth:=k.rng.randf_range(8.21,10.41)
			var tall:=k.rng.randf_range(2.67,4.61)
			var style:=k.rng.randi_range(0,2)
			var roof:String=["zinc","patina","roofred"][style]
			var b:=Basis(U,PI*.5*float(k.rng.randi_range(0,1)))
			var d:=b.z
			var r:=b.x
			var c:=at+U*high
			var h:=high+24.46
			k.box(c-U*h*.50,Vector3(sides,h,depth),"masonry",false,b,nearest<35.)
			k.box(c-U*.35,Vector3(sides+.31,.46,depth+.32),"clockbody",false,b,false)
			k.box(c+U*.01,Vector3(sides+.47,.24,depth+.47),"brass",false,b,false)
			var tilt:=atan2(tall,depth*.5)
			for signum:float in [-1.,1.]:
				var slope:=b*Basis(R,tilt*signum)
				var length:=sqrt(tall*tall+depth*depth*.25)+.56
				var pos:=c+d*depth*.25*signum+U*tall*.5
				k.box(pos,Vector3(sides+.65,.33,length),roof,false,slope,nearest<35.)
				if nearest<28.:
					for n in 3:
						var dormer:=pos+r*(n-1)*2.75
						k.box(dormer,Vector3(1.68,1.39,1.42),"umber",false,b)
						k.box(dormer+d*.733*signum+U*.10,Vector3(1.15,.84,.104),"window" if n%2 else "cabin",false,b,false)
						k.box(dormer+U*.76,Vector3(1.91,.12,1.71),"zinc",false,b)
			# Sloping gable fill under the roof; each step is behind the fascia.
			for n in 4:
				k.box(c+U*(tall*(n+.5)*.25),Vector3(sides,tall*.251,depth*(.88-.245*n)),"umber",false,b,false)
			k.beam(c-r*(sides*.50+.39)+U*tall,c+r*(sides*.50+.39)+U*tall,.23,.24,"clockbody",false,false)
			var chimney:=c-r*(sides*.31)+d*1.88+U*tall
			k.box(chimney,Vector3(1.42,4.25,.84),"masonry",false,b,nearest<22.)
			k.box(chimney+U*2.09,Vector3(1.64,.21,1.18),"brass",false,b,false)
			if nearest<37.:
				for n in 2:
					var top:=chimney+U*2.14+r*(n-.5)*.81
					k.pipe(top,top+U*.59,.47,"slate",8,false)
			if absf(float(x*7+z*5))>0 and (x*13+z*17)%11==0:
				var loft:=c+U*tall
				k.box(loft,Vector3(3.26,4.93,3.26),"masonry",false,b,false)
				k.shape(loft+U*5.41,Vector3(5.82,6.35,5.82),roof,"spire",b*Basis(U,PI*.25),false)
				k.pipe(loft+U*8.46,loft+U*10.74,.118,"wire",8,false)

static func _clock(k:Kit,o:Vector3,index:int) -> void:
	var low:=Vector3(o.x,-24.,o.z)
	var l:=o.y+24.
	k.box(low.lerp(o,.5),Vector3(9.88,l,9.88),"masonry")
	k.box(o+U*1.10,Vector3(10.51,12.77,10.51),"clockbody")
	for height:float in [-11.32,-5.44,-4.67,5.18,5.87,7.34]:
		k.box(o+U*height,Vector3(11.03,.31,11.03),"brass")
	for d:Vector3 in [N,R,-N,-R]:
		var r:=d.cross(U)
		var face:=o+d*5.35
		# A four-face dial can be read from every side of the switchback.
		k.pipe(face,face+d*.22,8.12,"ink",24)
		k.pipe(face+d*.19,face+d*.26,7.64,"sunset",24,false)
		k.ring(face+d*.28,r,U,3.91,.21,"brass",24)
		k.ring(face+d*.28,r,U,2.65,.099,"umber",24)
		for n in 12:
			var arm:=U.rotated(d,TAU*n/12.)
			k.beam(face+d*.31+arm*2.96,face+d*.31+arm*3.59,.17 if n%3 else .29,.084,"ink",false,false)
		var plate:=face+d*.41
		var hour:=U.rotated(d,.96-.062*index)
		var minute:=U.rotated(d,-.91+.174*index)
		k.beam(plate-hour*.42,plate+hour*1.84,.242,.199,"ink",false,false)
		k.beam(plate-minute*.67,plate+minute*2.8,.159,.137,"ink",false,false)
		k.pipe(plate,plate+d*.16,.67,"brass",16,false)
		for j:float in [-1.,1.]:
			var foot:=face+r*j*4.44
			k.beam(foot-U*4.57,foot+U*4.87,.22,.37,"brass")
			k.beam(foot-U*10.9,foot-U*5.62,.33,.49,"clockbody")
		if d.dot((Vector3(-42,0,-5)-o).normalized())>.42 or (index==0 and d==-N):
			var b:=Basis.looking_at(-d,U)
			var pivot:=k.rig.rotor(plate+d*.19,b,-TAU/60.,0.,.9*index)
			k.rig._bar(pivot,U*1.21,Vector3(.065,3.74,.077),k.mats.red)
			var hub:=face-U*6.3+d*.26
			k.box(hub-U*3.56-d*.17,Vector3(7.44,7.52,.33),"ink",false,b)
			var pendulum:=k.rig.rotor(hub,b,2.73,.37,index*.49)
			k.rig._bar(pendulum,-U*2.54,Vector3(.14,5.12,.14),k.mats.brass)
			var weight:=MeshInstance3D.new()
			weight.mesh=k.models.pipe24
			weight.material_override=k.mats.sunset
			weight.transform=Transform3D(Basis(R,PI*.5)*Basis.from_scale(Vector3(1.51,.22,1.51)),-U*5.)
			pendulum.add_child(weight)
			_gear(k,face+U*6.36+d*.12,b,index)
	# Open belfry, a suspended cast bell, oxidised spire and weather vane.
	for side:float in [-1.,1.]:
		for dz:float in [-1.,1.]:
			var pillar:=o+R*4.12*side+N*4.12*dz
			k.box(pillar+U*10.33,Vector3(.84,6.04,.84),"clockbody")
			k.box(pillar+U*10.42,Vector3(.98,.79,.98),"brass",false,Basis.IDENTITY,false)
	k.pipe(o+U*8.00,o+U*12.97,.73,"wire")
	k.shape(o+U*10.24,Vector3(4.44,3.45,4.44),"brass","bell")
	k.pipe(o+U*8.37,o+U*8.63,4.91,"enamel",16)
	k.box(o+U*13.46,Vector3(11.51,.62,11.51),"brass")
	k.shape(o+U*20.42,Vector3(16.87,13.99,16.87),"patina","spire",Basis(U,PI*.25))
	k.pipe(o+U*26.8,o+U*30.4,.29,"brass",8,false)
	k.beam(o+U*29.9-R*1.26,o+U*29.9+R*1.26,.21,.18,"glow",false,false)

static func _gear(k:Kit,at:Vector3,b:Basis,i:int) -> void:
	var rotor:=k.rig.rotor(at,b,.25+i*.018)
	var rim:=MeshInstance3D.new()
	rim.mesh=k.models.pipe16
	rim.material_override=k.mats.umber
	rim.transform=Transform3D(Basis(R,PI*.5)*Basis.from_scale(Vector3(1.30,.17,1.30)),Vector3.ZERO)
	rotor.add_child(rim)
	for n in 4:
		k.rig._bar(rotor,Vector3.ZERO,Vector3(.22,1.89,.146),k.mats.brass,n*PI/4.)

static func _cornice(k:Kit,p:Array[Vector3]) -> void:
	# A sequence of slate roofs beneath the runnable spine, not floating
	# scenery crossing a cut. Physical gaps remain unobstructed.
	for i in k.moves.size():
		var m:Dictionary=k.moves[i]
		var a:=p[i]
		var b:=p[i+1]
		if m.kind in ["drop","climb","ramp"]: continue
		var d:Vector3=(b-a).normalized()
		var s:=d.cross(U)
		var basis:=Basis.looking_at(d,U)
		var len:float=(a.distance_to(b)-m.gap)*.5
		for end in [a+d*len*.5,b-d*len*.5]:
			for side:float in [-1.,1.]:
				var trim:Vector3=end+s*side*(m.width*.5+.79)-U*.91
				var tilt:=basis*Basis(Vector3.FORWARD,.50*side)
				k.box(trim,Vector3(1.97,.21,len-.011),"zinc",false,tilt)
				k.box(trim+s*side*.86-U*.56,Vector3(.11,.15,len),"brass",false,basis,false)
				k.box(trim-U*1.33+s*.77*side,Vector3(.31,1.65,len-.01),"umber",false,basis,false)
			var h:float=end.y+22.
			k.box(end-U*(h*.5+.74),Vector3(m.width+1.14,h,len-.036),"masonry",false,basis,false)
			var lip:Vector3=end+d*(len*.5-.31)-U*1.27
			k.box(lip,Vector3(m.width+.98,.21,.53),"brass",false,basis,false)
	for i in [2,6,13,17,23,27,31]:
		var d:=((p[i+1]-p[i])*Vector3(1,0,1)).normalized()
		var r:=d.cross(U)
		for side:float in [-1.,1.]:
			var start:=p[i]+d*1.32+r*side*6.72
			var end:=start+d*6.45
			# Cross-wires attach to the roof braces; both halves must
			# sag toward the same middle, including the lamps themselves.
			k.pipe(start+U*8.09,end+U*8.09,.068,"ink",8,false)
			for pole:Vector3 in [start,end]:
				k.pipe(pole-U*7.67,pole+U*8.42,.125,"brass",8,false)
				k.pipe(pole+U*8.42,pole+U*8.65,.19,"window",8,false)
				k.pipe(pole-U*6.64,pole-r*side*6.72-U*1.36,.16,"clockbody",8,false)
		for j in 4:
			var o:=p[i]+d*(1.32+j*2.15)+U*6.17
			for side:float in [-1.,1.]:
				var anchor:=o+side*r*6.72+U*1.92
				k.pipe(anchor,o,.044,"ink",8,false)
				for n in 4:
					var t:=o.lerp(anchor,(n+.46)/4.)
					k.pipe(t,t-U*.22,.11,"sunset",8,false)
