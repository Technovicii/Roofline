extends RefCounted
## IX / Follow the ascending feed lines between three radio interferometers.
const Kit := preload("res://game/campaign/expedition_kit.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const TITLES := ["雪线","校准舱","一号基线","低温导管","镜面平台","频率井","阵列横梁","静默舱","北斗测站","高架调谐器","冰穹","天顶馈源"]
const TIPS := [
	"从雪线上坡，贴近发光边缘抓攀，登上通向阵列的栈桥。",
	"疾跑跳过冰隙，再滑进校准舱。留意出口的转向灯。",
	"左转越过第一段天线梁，贴左墙冲刺跳；右侧有慢线。",
	"上坡翻过设备，再抓住导管上沿。窄台上先对正再加速。",
	"向北两次连续疾跑跳。第二段更长，可以用道具保留余量。",
	"跨下落差时翻滚。下穿频率井，出井后转向右侧。",
	"翻过仪器箱，下一段贴左墙跑。想稳一点就走外侧。",
	"沿静默舱坡道上行，停在亮边前抓攀。",
	"右转后连续两次起跳。落脚面变窄，用视角微调方向。",
	"下穿调谐箱，抓边爬回高架。",
	"左转越过横梁，贴左墙冲过最长的断口。",
	"上坡后不要提前起跳。对准天顶馈源，踩着琥珀线飞过去。"
]

static func build(stage:Node3D) -> Dictionary:
	var k := Kit.new(stage)
	k.setup(true)
	k.suspended = [21,22] # a clear overpass high above the calibration chamber
	var points:Array[Vector3] = [
		Vector3(0,0,0),Vector3(0,3.5,-21),Vector3(0,5.54,-39),
		Vector3(0,5.54,-59),Vector3(0,5.54,-77),
		Vector3(-20,5.54,-77),Vector3(-43,5.54,-77),
		Vector3(-64,9.24,-77),Vector3(-82,9.24,-77),Vector3(-100,11.34,-77),
		Vector3(-100,11.34,-96),Vector3(-100,11.34,-115),
		Vector3(-100,7.34,-132),Vector3(-100,7.34,-150),
		Vector3(-81,7.34,-150),Vector3(-58,7.34,-150),
		Vector3(-37,11.27,-150),Vector3(-19,13.32,-150),
		Vector3(-19,13.32,-130),Vector3(-19,13.32,-111),
		Vector3(-19,13.32,-93),Vector3(-19,15.46,-75),
		Vector3(1,15.46,-75),Vector3(24,15.46,-75),
		Vector3(46,19.46,-75),Vector3(67,19.46,-75)]
	k.layout(points,[
		["ramp",3.91,0],["climb",3.98,0],["jump",3.44,5.21],["slide",3.72,0],
		["jump",3.11,5.27],["wall",3.93,7.96],["ramp",3.18,0],["vault",3.31,0],["climb",3.76,0],
		["jump",3.17,5.18],["jump",2.77,5.48],["drop",3.17,3.54],["slide",3.38,0],
		["vault",3.42,0],["wall",3.87,8.09],["ramp",3.19,0],["climb",3.6,0],
		["jump",2.96,5.35],["jump",2.54,5.57],["slide",3.29,0],["climb",3.53,0],
		["jump",2.79,5.41],["wall",3.66,8.24],["ramp",2.94,0],["jump",2.68,5.67]
	],[2,4,6,9,11,13,15,17,19,21,23,25])
	k.clue(2,R,8.55)
	k.clue(11,-R,9.36)
	k.clue(19,R,8.9)
	k.pickup(2,"jump")
	k.pickup(9,"speed")
	k.pickup(17,"jump")
	_dress(k,points)
	return k.complete(-7.6,TITLES,TIPS)

static func _dress(k:Kit,p:Array[Vector3]) -> void:
	k.mat("snow","e0ebf7",.77,.05,.041)
	k.mat("rock","243250",.76,.24,.033)
	k.mat("glacier","2d4f70",.39,.21,.085)
	k.mat("lens","0b294f",.13,.66,.22)
	k.mat("lavender","b197ff",.32,.29,1.62)
	_pack_ice(k)
	_mountains(k)
	_reflector(k)
	# Radius and tracking direction vary among red-shifted and blue stations.
	for station:Array in [
		[Vector3(18,6,-27),12.,-.63],[Vector3(-28,8,-47),14.,.6],
		[Vector3(-66,15,-104),17.,1.39],[Vector3(-120,10,-63),13.,-.19],
		[Vector3(-82,18,-176),16.,.61],[Vector3(19,14,-125),18.,-.89],
		[Vector3(-44,16,-210),11.,-.2],[Vector3(61,24,-101),16.,-1.22],
		[Vector3(89,22,-49),13.,-2.03],[Vector3(-158,10,-118),12.,1.02],
		[Vector3(-53,13,7),12.,1.21],[Vector3(63,11,-9),17.,-1.89]
	]:
		_antenna(k,station[0],station[1],station[2])
	for a:Array in [[0,-R],[4,R],[9,-R],[13,N],[17,R],[24,-N]]:
		_lab(k,p[a[0]]+a[1]*9.15,a[1])
	# Cable-supported crossover: no invisible strut through the lower deck.
	for x:float in [-25.,6.4]:
		var top:=Vector3(x,15.46,-75.)
		k.pipe(Vector3(x,-23.,-75.),top-U*1.08,2.3,"steel")
		for side:float in [-1.,1.]:
			var anchor:=top+N*side*2.84
			k.beam(anchor-U*1.72,anchor+U*6.41,.48,.56,"hull")
			k.pipe(anchor+U*6.26,anchor+U*6.8,.38,"lavender")
			k.pipe(anchor+U*5.8,anchor+R*(11. if x<0. else -11.)-U*.52,.093,"enamel",8,false)
		k.beam(top-N*3.25-U*1.12,top+N*3.25-U*1.12,.73,.74,"hull")
		k.beam(top-N*3.02+U*5.98,top+N*3.02+U*5.98,.62,.62,"enamel")
	# Frosted induction hoops at the base of each incline.
	for i:int in [0,6,15,23]:
		var d:=((p[i+1]-p[i])*Vector3(1,0,1)).normalized()
		var axis:=d.cross(U)
		for j in 3:
			var a:=p[i].lerp(p[i+1],.26+.13*j)+U*.08
			k.ring(a,axis,U,3.56,.29,"hull",14,.5)
			k.ring(a-d*.11,axis,U,3.43,.065,"lavender" if j==1 else "trail",14,.5)
			for s:float in [-1.,1.]:
				var root:=a+axis*s*3.56
				k.beam(root-U*.8,root+U*.48,.56,.49,"steel")
				k.beam(root-U*.76,a+axis*s-U*.76,.44,.28,"hull")
		k.light(p[i].lerp(p[i+1],.41)+U*2.98,"91cbff",1.41,7.)
	var last:=p[-1]+R*6.3
	for i in 3:
		k.ring(last+U*.17+R*i,N,U,6.71+.77*i,.16,"lavender" if i%2==0 else "trail",28,.5)
	# Thin perimeter lighting along service rails creates a blue hour horizon.
	for i in 16:
		var az := TAU*i/16.
		var root := Vector3(-16+132*cos(az),-17,-80+132*sin(az))
		var cap := root+U*k.rng.randf_range(22.,37.)
		k.pipe(root,cap,.68,"steel",8,false)
		k.pipe(cap-U*4.,cap-U*1.,.71,"lavender",8,false)
		k.pipe(cap,cap+U*.45,.53,"beacon",8,false)

static func _pack_ice(k:Kit) -> void:
	# Three different broken floes. Windward edges expose translucent-looking
	# blue ice below the snow line; there is a worn bevel, not a second disc.
	# Local formulae do not advance the seeded generator used by the chapter.
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://game/campaign/nightarray_rime.gdshader")
	mat.set_shader_parameter("stone",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	k.mats.pack_ice=mat
	for n in 3:
		var patch:=SurfaceTool.new()
		patch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sections:=11+n
		for j in sections:
			var angle:=j*TAU/sections
			var d:=Vector3(cos(angle),0,sin(angle))
			var radius:=.416+.055*cos(j*3.52+n)+.072*sin(j*4.85+n*1.198)
			var height:=.48+.038*sin(j*1.54+n*7.02)+.024*cos(j*4.82)
			var slope:=.054+.037*sin(j*1.47)
			var normals:Array[Vector3]=[d,d,(d*.44+U*.83).normalized(),U]
			var points:Array[Vector3]=[d*(radius+.042)-U*.48,d*radius+U*(height-.12),
				d*(radius-.022)+U*(height-.041),d*(radius-slope-.032)+U*height]
			for row in 4:
				patch.set_normal(normals[row])
				patch.set_uv(Vector2(angle,[.0,.57,.84,1.][row]))
				patch.add_vertex(points[row])
		patch.set_normal(U)
		patch.set_uv(Vector2(.0,1.))
		patch.add_vertex(U*.54)
		for j in sections:
			var a:=j*4
			var b:=((j+1)%sections)*4
			for row in 3:
				for idx:int in [a,b,b+1,a,b+1,a+1]:
					patch.add_index(idx+row)
			for idx:int in [a+3,b+3,sections*4]: patch.add_index(idx)
		k.models["floe"+str(n)]=patch.commit()

static func _mountains(k:Kit) -> void:
	# One ridged terrain strip around the instrument field. Facet colour is
	# slope-dependent; steep northern flanks retain exposed blue rock.
	var surf := SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:Array = []
	for j in 10:
		var row:Array[Vector3] = []
		for i in 138:
			var az := TAU*i/138.
			var radius := 147.+22.*j+k.rng.randf_range(-8.,8.)
			var h := -19.+(1.-absf(j-6.)/6.)*(62.+18.*cos(az*14.)+15.*sin(az*6.5)+18.*sin(az*3.))
			if j==9: h=-36.
			row.append(Vector3(-14+cos(az)*radius,h+k.rng.randf_range(-6.,9.),-78+sin(az)*radius))
		rows.append(row)
	for j in 9:
		for i in 138:
			var nxt:=(i+1)%138
			var corners: Array[Vector3]=[rows[j][i],rows[j][nxt],rows[j+1][nxt],rows[j+1][i]]
			for tri:Array in [[0,1,3],[1,2,3]]:
				var a:=corners[tri[0]]
				var b:=corners[tri[1]]
				var c:=corners[tri[2]]
				var normal:=(b-a).cross(c-a).normalized()
				for pt:Vector3 in [a,c,b]:
					surf.set_normal(normal if normal.y>0 else -normal)
					surf.add_vertex(pt)
	var terrain:=MeshInstance3D.new()
	terrain.mesh=surf.commit()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://game/campaign/nightarray_rime.gdshader")
	material.set_shader_parameter("ridge",true)
	material.set_shader_parameter("stone",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	terrain.material_override=material
	terrain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.stage.add_child(terrain)
	k.box(Vector3(-15,-23.,-77),Vector3(1096,.8,1148),"glacier",false,Basis.IDENTITY,false)
	for i in 174:
		var p := Vector3(k.rng.randf_range(-161.,142.),-23.1,k.rng.randf_range(-214.,62.))
		var size := Vector3(k.rng.randf_range(8.,32.),k.rng.randf_range(4.,11.),k.rng.randf_range(7.,31.))
		var b := Basis(U,k.rng.randf_range(0.,6.))*Basis(R,k.rng.randf_range(-.13,.19))
		k.shape(p,size,"pack_ice","floe"+str(i%3),b,false)

static func _reflector(k:Kit) -> void:
	# Triangulate a segmented paraboloid once; all dishes share the same mesh.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 4:
		for slice in 24:
			for step:Vector2 in [Vector2(0,0),Vector2(1,1),Vector2(0,1),Vector2(0,0),Vector2(1,0),Vector2(1,1)]:
				var radius:=(ring+step.x)*.25
				var angle:=(slice+step.y)*TAU/24.
				var p:=Vector3(radius*cos(angle),radius*sin(angle),.32*radius*radius)
				surface.set_uv(Vector2(slice+step.y,radius*7.))
				surface.set_normal(Vector3(-.64*p.x,-.64*p.y,1.).normalized())
				surface.add_vertex(p)
	k.models.dish=surface.commit()
	var panel:=ShaderMaterial.new()
	panel.shader=preload("res://game/campaign/nightarray_dish.gdshader")
	k.mats.reflector=panel

static func _antenna(k:Kit,root:Vector3,r:float,az:float) -> void:
	var dir := (Vector3(sin(az),.8,cos(az))).normalized()
	var q := Basis.looking_at(-dir,U)
	var center := root+U*(r*.53)
	var bottom := Vector3(root.x,-23.,root.z)
	k.pipe(bottom,root,5.4,"hull",16)
	k.pipe(root-U*4.92,root-U*.32,6.54,"enamel",16)
	k.pipe(root-U*2.75,root-U*2.19,6.63,"lavender",16,false)
	k.pipe(root-U*.52,root+U*.49,8.6,"steel",16)
	k.pipe(root+U*.41,root+U*.72,8.74,"snow",16)
	k.shape(center,Vector3.ONE*r,"reflector","dish",q)
	k.ring(center+dir*(r*.32),q.x,q.y,r,.31,"enamel",24)
	k.ring(center+dir*(r*.32),q.x,q.y,r+.17,.12,"lavender",24)
	for i:float in [-1.,1.]:
		var base := root+q.x*i*2.19
		k.beam(base,center-dir*1.56+q.x*i*r*.28,1.29,1.72,"steel")
		k.pipe(center-dir*1.42+q.x*i*r*.21,center-dir*1.42+q.x*i*r*.48,2.34,"hull")
	var receiver := center+dir*r*.82
	for i in 12:
		var tangent := q.x*cos(i*TAU/12.)+q.y*sin(i*TAU/12.)
		var tip := center+tangent*r+dir*r*.32
		var mount := center-dir*(r*.34)+tangent*.85
		k.beam(mount,tip,.194,.222,"steel",false,false)
		var mid:=center+tangent*(r*.59)+dir*(r*.086)
		k.beam(mid,mount.lerp(tip,.52),.109,.155,"steel",false,false)
		if i%2==0:
			var bracket:=root+tangent*4.1
			k.beam(bracket,root-U*3.+tangent*2.2,.215,.283,"steel",false,false)
		if i%3==0:
			k.pipe(tip,receiver,.153,"slate",8,false)
	k.pipe(receiver-dir*1.37,receiver+dir*.86,1.37,"hull",8)
	k.pipe(receiver-dir*1.68,receiver-dir*1.32,1.41,"trail",8,false)
	k.pipe(receiver+dir*.85,receiver+dir*1.41,.61,"beacon",8,false)

static func _lab(k:Kit,p:Vector3,d:Vector3) -> void:
	var s:=d.cross(U)
	var b:=Basis.looking_at(d,U)
	k.pipe(Vector3(p.x,-23.,p.z),p-U*1.47,5.47,"rock",8)
	k.box(p-U*1.01,Vector3(12.48,1.81,10.9),"hull",false,b)
	k.box(p+U*1.62,Vector3(11.54,3.44,10.23),"enamel",false,b)
	k.box(p+U*3.41,Vector3(11.88,.38,10.45),"snow",false,b)
	k.box(p+U*3.04,Vector3(11.6,.37,10.29),"accent",false,b)
	for i in 6:
		var pos:=p+s*(i-2.5)*1.82-d*5.16
		k.service_bay(pos+U*1.88,d,1.56,1.34)
		k.box(pos+U*2.76,Vector3(1.87,.094,.4),"snow",false,b,false)
		k.box(pos+U*.203,Vector3(1.83,.116,.19),"hull",false,b,false)
		# Isolated melt icicles hang at the eave, clear of player routes.
		for j in 3:
			var tip:=pos+s*(.57*j-.76)+U*3.21-d*.126
			var h:=.171+.204*(.5+.5*sin(i*4.91+3.47*j))
			k.beam(tip,tip-U*h,.036,.05,"snow",false,false)
	var pole:=p+U*3.46
	k.pipe(pole,pole+U*1.36,7.84,"hull",16)
	k.pipe(pole+U*1.08,pole+U*1.27,7.98,"trail",16,false)
	var dome:=pole+U*1.36
	if not k.models.has("cupola"):
		var sphere := SphereMesh.new()
		sphere.is_hemisphere=true
		sphere.radius=1.
		sphere.height=1.
		sphere.radial_segments=24
		sphere.rings=9
		k.models.cupola=sphere
	k.shape(dome,Vector3.ONE*3.75,"lens","cupola")
	for i in 6:
		var axis:=R.rotated(U,i*PI/6.)
		k.ring(dome,axis,U,3.77,.11,"enamel",10,.5)
	k.ring(dome+U*1.88,R,N,3.26,.07,"lavender",16)
	k.light(p-d*5.6+U*2.3,"ffc592",1.53,7.2)
