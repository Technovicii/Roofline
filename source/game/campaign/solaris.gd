extends RefCounted
## X. A clockwise sweep around a salt-basin power plant. At the far side
## the bearing changes through two 45-degree tangents, not a right-angle zigzag.
const Kit:=preload("res://game/campaign/master_kit.gd")
const R:=Vector3.RIGHT
const N:=Vector3.FORWARD
const U:=Vector3.UP
const CENTER:=Vector3(-18,0,-83)
const TITLES:=["集热阀","盐湖西缘","追日轴","风沙井","晨光台","西北镜架","镀银槽","冷凝脊","折光环","东回廊","受光门","聚光塔"]
const TIPS:=[
	"疾跑跨第一道断口，撑跃矮箱再跳。空踏芯可在腾空接近最高点时按 G 使用。",
	"左转穿过低闸，出闸加速，在黄线前起跳。回溯钉能在平地暂设落点。",
	"上坡后紧贴左墙，疾跑起跳，向前跑过断口。不要急着蹬开。",
	"右转跳过缺口，按住 Ctrl 滑铲，再靠近矮箱撑跃。",
	"按住 E 抓边，再按空格攀上。对准青色落点，在黄线前冲刺跳。",
	"沿斜向窄道贴右墙跑。保持向前，落脚后再跳过第二处缺口。",
	"过矮箱后在脚印处停稳，按住 Q 蓄满再松开，跨过长槽。",
	"低闸后收正视角通过细梁，贴左墙疾跑起跳。",
	"向右前方看齐落点，跳过断口后撑跃。",
	"下落时按 Ctrl 翻滚，滑过低闸后直线冲刺跳。",
	"右转上坡，靠右墙疾跑起跳。出墙时对准下一段。",
	"疾跑跳、滑铲，最后停在脚印处，按住 Q 蓄满松开远跳。"
]
const STOPS:=[3,5,7,10,12,14,16,19,21,24,26,29]

static func build(stage:Node3D) -> Dictionary:
	var k:=Kit.new(stage)
	k.prepare(0)
	var p:Array[Vector3]=[
		Vector3(0,0,2),Vector3(0,0,-18),Vector3(0,0,-34),Vector3(0,0,-49),
		Vector3(-20,0,-49),Vector3(-38,0,-49),Vector3(-54,3.8,-49),Vector3(-75,3.8,-49),
		Vector3(-75,3.8,-68),Vector3(-75,3.8,-85),Vector3(-75,3.8,-103),
		Vector3(-75,5.9,-120),Vector3(-75,5.9,-140),Vector3(-59.4,5.9,-155.6),Vector3(-43.8,5.9,-171.2),
		Vector3(-22,5.9,-171.2),Vector3(-3,5.9,-171.2),Vector3(17,5.9,-171.2),Vector3(37,5.9,-171.2),
		Vector3(56,5.9,-171.2),Vector3(72,5.9,-155.2),Vector3(88,5.9,-139.2),Vector3(88,1.9,-120),
		Vector3(88,1.9,-103),Vector3(88,1.9,-83),Vector3(68,6.1,-83),Vector3(48,6.1,-83),
		Vector3(31,6.1,-83),Vector3(13,6.1,-83),Vector3(-6,6.1,-83)
	]
	k.lay(p,[
		["jump",3.94,5.32],["vault",3.30],["jump",2.91,5.74],
		["slide",3.92],["jump",2.72,5.83],
		["ramp",2.96],["left",3.81,8.68],
		["jump",2.84,5.94],["slide",3.03],["vault",3.16],
		["climb",3.40],["jump",2.52,5.89],
		["right",3.55,8.71],["jump",2.33,5.75],
		["vault",3.23],["charge",3.47,7.69],
		["slide",3.25],["rail",3.04],["left",3.68,8.84],
		["jump",2.29,5.97],["vault",3.27],
		["drop",3.34,3.94],["slide",3.38],["jump",2.66,6.03],
		["ramp",2.95],["right",3.49,8.94],
		["jump",2.37,5.93],["slide",3.25],["charge",3.43,7.92]
	],STOPS)
	k.archive(2,R,9.82)
	k.archive(14,N,10.83)
	k.archive(24,R,10.71)
	k.issue(0,"step")
	k.issue(1,"lens",3.04,-.95)
	k.issue(3,"pin",2.85,.76)
	k.issue(7,"jump",2.42,-.71)
	k.issue(10,"speed",3.4,.91)
	k.issue(13,"lens",3.21,-.8)
	k.issue(16,"pin",2.66,-.74)
	k.issue(19,"step",2.71,.85)
	k.issue(23,"lens",2.98,-.83)
	k.issue(26,"jump",2.83,.69)
	_dress(k,p)
	return k.complete(-6.8,TITLES,TIPS)

static func _dress(k:Kit,p:Array[Vector3]) -> void:
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://game/campaign/solaris_glass.gdshader")
	glass.set_shader_parameter("grit",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	k.mats.reflector=glass
	var ground:=ShaderMaterial.new()
	ground.shader=preload("res://game/campaign/solaris_salt.gdshader")
	ground.set_shader_parameter("grain",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	k.mats.salt=ground
	k.mat("heat","ffcd6f",.097,.20,3.92)
	k.mat("pearl","e1dac2",.52,.26,.05)
	k.mat("skyglass","254461",.13,.69,.21)
	k.mat("pump","9d512e",.61,.36,.074)
	_basin(k)
	_field(k)
	_receiver(k,CENTER,1.)
	for far:Vector3 in [Vector3(-198,0,-165),Vector3(187,0,-161),Vector3(-122,0,109),Vector3(51,0,-279)]:
		_receiver(k,far,.61)
	for idx in [0,5,9,15,19,23,26,28]:
		var d:=((p[idx+1]-p[idx])*Vector3(1,0,1)).normalized()
		var s:=d.cross(U)
		var spot:=p[idx]
		var b:=Basis.looking_at(d,U)
		for side:float in [-1.,1.]:
			var root:=spot+s*side*3.01
			k.beam(root-U*1.33,root+U*4.63,.26,.39,"accent")
			k.beam(root-U*1.20,spot-U*1.20,.29,.34,"hull")
			k.beam(root-d*.25+U*.16,root-d*.25+U*3.6,.081,.046,"glow",false,false)
			k.beam(root+U*3.07,spot+s*side*1.77+U*4.67,.25,.29,"pearl")
			k.box(root+U*4.56,Vector3(.61,.36,.69),"hull",false,b)
			k.box(root+U*4.95,Vector3(.19,.31,.19),"beacon",false,b,false)
		k.beam(spot-s*3.27+U*4.77,spot+s*3.27+U*4.77,.64,.33,"enamel")
		k.beam(spot-s*2.14+U*4.56,spot+s*2.14+U*4.56,.32,.086,"lamp",false,false)
		k.light(spot+U*4.1,"ffda90",.89,7.2)
		if idx==0: k.sign_at(spot+U*5.26,d,"10   /   日轮镜田",4.61,.72,"cream","hull",.008)
	# Bare intake galleries on the inside radius, distributed as landmarks.
	for pair in [[1,-R],[5,N],[8,-R],[11,-R],[17,N],[19,N],[23,-R],[27,-N]]:
		var o:Vector3=p[pair[0]]
		var side:Vector3=pair[1]
		var root:=o+side*9.4
		var b:=Basis.looking_at(side,U)
		var r:=side.cross(U)
		k.box(root-U*1.07,Vector3(9.53,1.74,6.8),"hull",false,b)
		k.box(root+U*1.31,Vector3(9.16,3.21,6.54),"pearl",false,b)
		k.box(root+U*2.86,Vector3(9.5,.31,6.85),"accent",false,b)
		k.box(root+U*3.12,Vector3(9.95,.25,7.34),"cream",false,b)
		k.box(root+U*3.9,Vector3(4.2,1.4,2.34),"pump",false,b)
		for j in 5:
			k.service_bay(root+U*1.6+r*(j-2)*1.72-side*3.31,side,1.54,1.38)
		for signum:float in [-1.,1.]:
			var face:=root+r*signum*4.62
			k.box(face+U*1.28,Vector3(.12,2.73,5.80),"accent",false,b)
			k.box(face+r*signum*.075+U*1.28,Vector3(.14,2.43,5.41),"hull",false,b)
			for n in 7:
				k.box(face+r*signum*.16+U*(.44+.268*n),Vector3(.09,.16,5.12),"steel",false,b,false)
			for n in 3:
				var vent:=root+r*signum*(.79+.62*n)+U*4.58
				k.pipe(vent,vent+U*.44,.38,"steel",8,false)
				k.pipe(vent+U*.46,vent+U*.52,.52,"ink",8,false)
			var support:=root+r*signum*3.17
			k.pipe(Vector3(support.x,-18,support.z),support-U*1.87,2.21,"steel")
		var cap:=root+U*3.32+r*3.02
		k.pipe(cap,cap+U*3.14,.19,"wire")
		k.pipe(cap+U*3.10,cap+U*3.48,.22,"glow",8,false)
		for i in 3:
			var start:=root-U*1.51+r*(i*.54-2.02)
			k.pipe(start,start-U*(5.92+i*.36),.28,"steel",8,false)
			k.pipe(start-U*(5.92+i*.36),start-U*(5.92+i*.36)-side*9.4,.28,"steel",8,false)

static func _basin(k:Kit) -> void:
	k.box(CENTER-U*18.32,Vector3(1600,.65,1600),"salt",false,Basis.IDENTITY,false)
	# Oxide ridges shaped by radial erosion and two sharp escarpments.
	var surf:=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands:Array=[]
	var steps:=171
	for j in 17:
		var row:Array[Vector3]=[]
		for i in steps:
			var az:float=TAU*i/steps
			var r:float=153.+j*17.+k.rng.randf_range(-4.,4.)+13.*sin(az*11.+j*.13)
			var envelope:=smoothstep(1.,6.,j)*(1.-smoothstep(11.,16.,j))
			var height:=31.+18.*sin(3.*az)+17.*sin(19.*az+j*.18)+14.*sin(7.*az+j*.33)
			var y:float=-20.+(height+k.rng.randf_range(-5.,5.))*envelope+1.25*sin(i*.51+j*.76)
			row.append(CENTER+Vector3(cos(az)*r,y,sin(az)*r))
		bands.append(row)
	for j in 16:
		for i in steps:
			var edge:=(i+1)%steps
			var v:Array[Vector3]=[bands[j][i],bands[j][edge],bands[j+1][edge],bands[j+1][i]]
			for tri in [[0,1,2],[0,2,3]]:
				var normal:Vector3=(v[tri[1]]-v[tri[0]]).cross(v[tri[2]]-v[tri[0]]).normalized()
				for idx in [tri[0],tri[2],tri[1]]:
					var col:int=edge if idx in [1,2] else i
					var row:int=j+1 if idx>=2 else j
					var across:Vector3=bands[row][(col+1)%steps]-bands[row][posmod(col-1,steps)]
					var deep:Vector3=bands[mini(row+1,16)][col]-bands[maxi(row-1,0)][col]
					var mean:=across.cross(deep).normalized()
					surf.set_normal(mean.lerp(normal,.19).normalized())
					surf.add_vertex(v[idx])
	var dunes:=MeshInstance3D.new()
	dunes.mesh=surf.commit()
	dunes.material_override=k.mats.salt
	dunes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.stage.add_child(dunes)

static func _field(k:Kit) -> void:
	# Individual heliostat frames and elevation joints share just a handful
	# of instanced draw calls. Access channels radiate from the tower.
	var sun:=Vector3(-.393,.258,-.883).normalized()
	for j in 18:
		var radius:=16.+j*9.42
		var total:=floori(radius*TAU/9.)
		for i in total:
			var az:float=TAU*(i+.5*(j%2))/total
			if absf(sin(az*4.))<.092: continue
			var axis:=Vector3(cos(az),0,sin(az))
			var at:=CENTER+axis*radius
			at.y=-9.14+1.5*sin(float(j)*.62)
			var bottom:=Vector3(at.x,-18,at.z)
			var towards:=(CENTER+U*43.-at).normalized()
			# Tilted slightly toward the sky to keep the glass face visible.
			var normal:=(towards+sun+U*.26).normalized()
			var right:=U.cross(normal).normalized()
			var vertical:=normal.cross(right)
			var b:=Basis(right,vertical,normal)
			var bearing:=at-normal*.71
			k.pipe(Vector3(bearing.x,-18.,bearing.z),bearing,1.14,"steel",8,false)
			bottom.x=bearing.x
			bottom.z=bearing.z
			k.pipe(bottom,bottom+U*1.27,2.03,"enamel",8,false)
			k.box(at,Vector3(6.86,5.15,.21),"reflector",false,b,false)
			if j<13:
				var pivot:=at-normal*.58
				k.beam(pivot-right*3.18,pivot+right*3.18,.29,.39,"hull",false,false)
				k.pipe(pivot-right*.71,pivot+right*.71,.86,"accent",8,false)
			if j<7:
				for off:float in [-1.,1.]:
					var rim:=at-normal*.22+right*off*2.09
					k.beam(rim-vertical*2.34,rim+vertical*2.34,.16,.19,"steel",false,false)
	# Small foreground modules at shoulder height where the runner can
	# actually see the front glass and tread in the frame.
	for entry in [[0,1.],[2,-1.],[3,-1.],[7,-1.],[9,1.],[12,-1.],[16,-1.],[17,1.],[21,-1.],[24,1.],[27,-1.]]:
		var i:int=entry[0]
		var p:=k.route[i]
		var d:=((k.route[i+1]-p)*Vector3(1,0,1)).normalized()
		var s:=d.cross(U)*float(entry[1])
		for j in 2:
			var at:=p+s*6.39+d*(4.5+j*5.64)-U*.86
			var normal:=(-s*.61-d*.29+U*.63).normalized()
			var right:=U.cross(normal).normalized()
			var b:=Basis(right,normal.cross(right),normal)
			var joint:=at-normal*.77
			k.pipe(Vector3(joint.x,-18,joint.z),joint,1.21,"enamel")
			k.beam(joint-right*1.61,joint+right*1.61,.38,.36,"accent")
			k.pipe(joint,at-normal*.11,.92,"steel",16)
			k.box(at,Vector3(4.54,4.05,.29),"reflector",false,b)
			k.beam(at-right*2.26+b.y*2.04,at+right*2.26+b.y*2.04,.115,.14,"enamel")
			k.pipe(joint-U*3.71,joint-U*2.97,1.39,"accent")

static func _receiver(k:Kit,base:Vector3, scale:float) -> void:
	var low:=base-U*18.
	var top:=base+U*(42.3*scale)
	k.pipe(low,top,6.21*scale,"pearl",24)
	for i in 12:
		var d:=R.rotated(U,TAU*i/12.)
		var foot:=low+d*9.76*scale
		var apex:=top+d*2.81*scale
		k.beam(foot,apex,.88*scale,1.06*scale,"enamel" if i%3 else "accent")
		var u:=d.cross(U)
		for j in 5:
			var collar:=foot.lerp(apex,.13+.166*j)
			var span:=(collar-base).dot(d)*.284
			k.beam(collar-u*span,collar+u*span,.59,.44,"steel")
	k.pipe(top-U*4.8*scale,top-U*3.07*scale,10.29*scale,"hull",24)
	k.pipe(top-U*3.17*scale,top-U*2.8*scale,10.41*scale,"edge",24,false)
	k.pipe(top-U*2.67*scale,top+U*9.75*scale,6.89*scale,"heat",24,false)
	for j in 12:
		var q:=top+R.rotated(U,TAU*j/12.)*3.45*scale
		k.pipe(q-U*2.81*scale,q+U*9.75*scale,.20*scale,"brass",8,false)
	k.pipe(top+U*9.75*scale,top+U*10.65*scale,8.16*scale,"hull",24)
	k.pipe(top+U*10.65*scale,top+U*10.91*scale,7.76*scale,"glow",16,false)
	for j in 4:
		var q:=top+R.rotated(U,TAU*j/4.)*3.39*scale
		k.pipe(q+U*10.58*scale,q+U*14.33*scale,.21*scale,"wire",8,false)
		k.pipe(q+U*14.33*scale,q+U*14.7*scale,.25*scale,"beacon",8,false)
	if scale==1.:
		for j in 3:
			k.ring(top+U*(.28+j*2.71),R,N,3.61,.11,"enamel",24)
		for h:float in [3.8,10.8,22.7,27.4]:
			var c:=base+U*h
			var w:float=15.7-h*.189
			k.pipe(c-U*.55,c+U*.55,w,"hull",24)
			k.pipe(c+U*.55,c+U*.76,w+.12,"glow",24,false)
			for j in 12:
				var d:=R.rotated(U,TAU*j/12.)
				k.beam(c+d*w*.473,c+d*w*.473+U*.94,.09,.09,"steel")
		k.light(top+U*1.36,"ffad51",2.78,16.)
