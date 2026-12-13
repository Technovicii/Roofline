extends RefCounted
## Chapter IV • a narrow-gauge railway winding across a sandstone gorge.
const Kit = preload("res://game/campaign/rift_build.gd")
const U := Vector3.UP
const R := Vector3.RIGHT
const N := Vector3.FORWARD
const MESSAGES := [
	"沿旧铁轨起跑，冲刺跳过断口，按 E 翻越止挡。",
	"下落时按 C 翻滚；站稳后冲刺跳过崖口。",
	"沿断梁右转，利用检修台 E 抓边攀上。",
	"跃过缺口，贴着梁上的黄线转向。",
	"贴近左墙按住 W、Shift，黄线处跳起，保持向前跑过断桥。",
	"按住 C 通过坍塌车厢；右转越过废轨。",
	"沿铁轨落到下一层，再跃过窄梁。",
	"转向北塔，先撑跃再抓边，登上检修平台。",
	"沿木板向左，保持冲刺通过连续的两次跨越。",
	"通过最后一节车厢，从指示线冲刺跳往中继站。"
]
const TITLES := ["南线桥台","峡口栈桥","检修台","东桥头","悬壁","旧道岔","赤岩下层","北塔","旧货运线","跨谷中继"]

static func build(stage:Node3D) -> Dictionary:
	var k := Kit.new(stage,true)
	var points:Array[Vector3]=[
		Vector3(0,0,0),Vector3(0,0,-23),Vector3(0,0,-44),Vector3(0,-2.4,-67),
		Vector3(0,-2.4,-91),Vector3(23,-.5,-91),Vector3(48,-.5,-91),
		Vector3(48,-.5,-113),Vector3(48,-.5,-139),Vector3(48,-.5,-161),
		Vector3(71,-.5,-161),Vector3(93,-3.6,-161),Vector3(115,-3.6,-161),
		Vector3(115,-3.6,-182),Vector3(115,-1.65,-205),Vector3(90,-1.65,-205),
		Vector3(66,-1.65,-205),Vector3(66,-1.65,-229),Vector3(66,-1.65,-254)]
	var legs:=[
		["jump",4.25,4.65],["vault",4.1,0],["drop",3.8,1.7,0],["jump",3.6,4.8,0],
		["climb",4.50,0,0],["jump",3.25,5.04],["jump",3.7,4.55],["wall",4.4,7.75,0],
		["slide",3.86,0],["jump",3.65,4.93],["drop",3.4,1.7,0],["jump",3.14,5.08,0],
		["vault",3.85,0],["climb",4.32,0,0],["jump",3.12,5.03],["jump",3.3,4.85],
		["slide",4.0,0],["jump",3.7,5.25]]
	k.build_track(points,legs,[2,4,5,6,8,10,12,14,16,18])
	k.secret_branch(points[2],R,7.4)
	k.secret_branch(points[8],-R,6.85)
	k.secret_branch(points[12],R,8.5)
	# The right-hand maintenance cradle bypasses the wall-run for explorers.
	# A tight corner and a separate 4 m gap keep the easier route slower.
	var out := R*6.4
	k._leg_span(points[7],points[7]+out,2.32,0)
	k._leg_span(points[7]+out,points[7]+out+N*10.94,2.18,0)
	k._leg_span(points[8]+out-N*10.94,points[8]+out,2.18,0)
	k._leg_span(points[8]+out,points[8],2.32,0)
	k.arrow(points[7]+out+N*10.31+U*.06,N,"signal",.75)
	k.arrow(points[7]+R*2.70+U*.1,R,"trail",.52)
	k.beam(points[7]+R*3.34+N*.08,points[7]+R*3.34+N*.08+U*1.24,.07,.07,"dark")
	k.sign_at(points[7]+R*3.34+U*1.24,N,"绕行  >  4 m",2.14,.48,"trail","dark",.0054)
	_dress(k)
	var tips:Array[String]=[]
	tips.assign(MESSAGES)
	var data := k.finish(-12.0,tips)
	preload("res://game/campaign/rift_surfaces.gd").install(stage, k.mats, "gorge", k.batches.get("wood|box|1", []))
	data["gate_names"] = TITLES
	data["hints"] = tips
	return data

const FX = preload("res://game/campaign/rift_fx.gd")
static func _dress(k:Kit) -> void:
	k.mat("window","265368",.24,.57,.02)
	k.mat("dune","da9761",.78,.15)
	k.mat("coke","41302b",.85,.14)
	k.mat("pine","5a6d4b",.79,.08)
	k.mat("shrubs","99a352",.79,.04)
	k.mat("stone","bd7047",.86,.02)
	# River and a deep layer of ochre talus.
	k.box(Vector3(48,-63,-130),Vector3(1240,3.5,1170),"dune")
	FX.fluid(k,Vector3(42,-56,-116),Vector3(208,.57,382),false,true)
	_geology(k)
	# Broken railway pylons beyond the playable viaduct show its old alignment.
	for i in 9:
		var edge := Vector3(11.5,-4.25-i*.68,-9-i*13.25)
		var l := 4.15 if (i==2 or i==3 or i==6) else 10.15
		for sign_i:int in [-1,1]:
			var top:=edge+R*1.58*sign_i
			k.pipe(top-U*57,top,1.3,"concrete",8)
			k.beam(top-N*l*.5,top+N*l*.5,.45,.50,"rust")
			k.beam(top-U*2.86,edge-U*.29,.30,.25,"steel")
		k.box(edge+U*.21,Vector3(3.93,.45,l),"wood")
		for n in range(floori(l)):
			var pt:=edge+N*(n-l*.5+.46)+U*.48
			k.box(pt,Vector3(4.25,.16,.33),"dark")
		if i%3==1:
			_rust_cart(k,edge+U*.64,N,false)
	# The steel arch is anchored on two approach piers; geometry stays outside the lane.
	_suspension(k,Vector3(0,0,-4),Vector3(0,-2.4,-86),13.8)
	_suspension(k,Vector3(54,-.50,-161),Vector3(108.9,-3.60,-161),15.1)
	_suspension(k,Vector3(66,-1.65,-207),Vector3(66,-1.65,-251),11.1)
	# Worn crossing gates and wire-frame signal towers.
	for i in [0,2,4,5,6,8,10,12,14,16]:
		var p:Vector3=k.route[i]
		var d:Vector3=k.route[i+1]-p
		d.y=0
		d=d.normalized()
		var side:=d.cross(U)
		var offset:float=4.17 if i%3==0 else 3.33
		var anchor:=p-side*offset-d*2.95
		k.beam(anchor-U*4.5,anchor+U*5.45,.18,.18,"wood")
		k.beam(anchor-side*1.38+U*4.7,anchor+side*1.38+U*4.7,.18,.21,"dark")
		for n:int in [-1,1]:
			k.pipe(anchor+U*4.65+side*n,anchor+U*5.1+side*n,.18,"bare")
			k.pipe(anchor+U*4.65+side*(n*.54),anchor+U*5.1+side*(n*.54),.18,"bare")
			k.beam(anchor+U*3.63,anchor+U*4.7+side*1.1*n,.065,.07,"rust")
		if i%2==0:
			k.sign_at(anchor+U*1.8-d*.12,d,"K.%02d"%(43+i),1.4,.6,"cream","rust",.0082)
			k.box(anchor+U*3.24,Vector3(.57,1.05,.38),"dark")
			k.pipe(anchor+U*3.43-d*.36,anchor+U*3.43-d*.16,.31,"warm",16,false)
			k.pipe(anchor+U*3.05-d*.36,anchor+U*3.05-d*.16,.31,"ink",16,false)
	# The old cable car is never a required moving platform; it is a scenic time cue.
	_tram(k,Vector3(-28,17,-34),Vector3(39,17,-34))
	_tram(k,Vector3(23,23,-141),Vector3(99,23,-141))
	_tram(k,Vector3(31,17,-224),Vector3(158,17,-224))
	# Fallen freight wagons form the two underpasses.
	for index in [8,16]:
		var p:Vector3=(k.route[index]+k.route[index+1])*.5-U*.1
		_rust_cart(k,p+U*1.11,R,true)
	# Chinese route plate and wind vanes.
	k.beam(Vector3(-5.24,2.78,-16.09),Vector3(-5.24,-50,-16.09),.24,.24,"steel")
	k.beam(Vector3(-5.24,1.83,-16.09),Vector3(-1.91,-.51,-16.09),.15,.17,"steel")
	k.sign_at(Vector3(-5.24,2.80,-16.0),N,"赤峡断桥    /    K43",5.5,1.1,"cream","rust",.012)
	for x:float in [39.2,57.6]:
		var arch:=Vector3(x,.8,-139.4)
		k.pipe(arch-U*54,arch+U*11,1.14,"concrete",16)
		k.box(arch+U*10.5,Vector3(2.16,1.14,2.12),"dark")
		for off:int in [-1,1]:
			k.pipe(arch+R*off+U*10.34,arch+R*off+U*14.3,.12,"rust")
		k.box(arch+U*14.4,Vector3(2.31,.28,1.11),"steel")
		k.pipe(arch+U*14.54,arch+U*15.32,.19,"stop",8,false)
	for i in range(5):
		var p:=Vector3(60+i*3.18,0,-264.1)
		k.pipe(p-U*55,p+U*19,1.32,"concrete",16)
		k.box(p+U*18.6,Vector3(3.21,1.73,4.32),"rust")
		k.pipe(p+U*19.64,p+U*22.1,.31,"steel",8,false)
		k.pipe(p+U*22.1,p+U*22.5,.26,"stop",8,false)
	k.sign_at(Vector3(66,10.7,-261.7),N,"04  /  赤峡中继",13.7,2.92,"cream","rust",.023)

static func _suspension(k:Kit,a:Vector3,b:Vector3,h:float) -> void:
	var dir:Vector3=(b-a)
	dir.y=0
	dir=dir.normalized()
	var side:=dir.cross(U)
	for end in [a,b]:
		for i:int in [-1,1]:
			var p:Vector3=end+side*3.65*i
			k.beam(p-U*55,p+U*h,.74,.83,"rust")
			k.beam(p-dir*.44-U*12,p-dir*.44+U*h,.16,.86,"steel")
			k.beam(p-dir*2.07-U*52,p-dir*2.07+U*(h-1),.44,.47,"dark")
			for j in range(-18,ceili(h),3):
				k.beam(p+U*j,p+U*j-dir*2.08,.24,.24,"rust")
				k.beam(p+U*j-dir*2.08,p+U*(j+2.96),.16,.18,"steel")
			k.box(p+U*h,Vector3(1.08,.71,1.06),"cream")
			k.pipe(p+U*h,p+U*(h+.7),.25,"stop",8,false)
			k.beam(p+U*(h-1.8),p+U*(h-.3)-side*3.1*i,.3,.3,"rust")
		k.beam(end-side*3.64+U*(h-1.66),end+side*3.64+U*(h-1.66),.47,.56,"rust")
		k.beam(end-side*3.64+U*(h-.3),end+side*3.64+U*(h-.3),.40,.30,"steel")
		for j in 7:
			k.beam(end-side*(3.45-j)+U*(h-1.6),end-side*(2.45-j)+U*(h-.37),.16,.14,"rust")
	for s:int in [-1,1]:
		var last:=a+U*h+side*s*3.65
		var steps:=ceili(a.distance_to(b)/2.65)
		for i in range(1,steps+1):
			var progress:=float(i)/steps
			var deck:=a.lerp(b,progress)+side*s*3.65
			var target:=deck+U*(h-(h-4.5)*4.0*progress*(1.0-progress))
			k.pipe(last,target,.18,"dark")
			k.pipe(last-U*.38,target-U*.38,.11,"rust")
			if i%2==1:
				k.pipe(target,deck-U*.81,.073,"steel",8,false)
				k.beam(deck-U*.76,deck-side*1.5*s-U*.76,.35,.24,"steel")
				k.beam(deck-U*.71,deck-side*1.71*s-U*1.88,.19,.24,"rust")
			last=target

static func _rust_cart(k:Kit,p:Vector3,d:Vector3,ghost:bool) -> void:
	var side:=d.cross(U)
	var rot:=Basis.looking_at(d,U)
	var length:=8.50 if ghost else 6.85
	k.box(p+U*1.58,Vector3(2.84,2.85,length),"rust",false,rot)
	k.box(p+U*2.72,Vector3(2.91,.55,length-.12),"cream",false,rot)
	k.box(p+U*3.05,Vector3(3.05,.24,length+.26),"steel",false,rot)
	for s:int in [-1,1]:
		k.beam(p+side*1.46*s-d*length*.5+U*.30,p+side*1.46*s+d*length*.5+U*.30,.12,.22,"dark")
		k.beam(p+side*1.451*s-d*length*.5+U*1.44,p+side*1.451*s+d*length*.5+U*1.44,.13,.13,"signal")
		for i in range(5):
			var base:=p+d*((i-2)*length*.18)+side*1.45*s
			k.box(base+U*2.17,Vector3(.14,.84,length*.156),"dark",false,rot)
			k.box(base+U*2.2+side*.079*s,Vector3(.05,.63,length*.142),"window",false,rot)
			k.box(base+U*.88,Vector3(.13,.78,.091),"teak" if k.mats.has("teak") else "yellow",false,rot)
		for i in [-1,1]:
			var wheel:Vector3=p+d*(length*.39*i)+side*.79*s
			k.pipe(wheel,wheel+side*.27*s,.81,"dark",16)
			k.pipe(wheel+side*.30*s,wheel+side*.22*s,.44,"rust",16)
	if ghost:
		for s:int in [-1,1]:
			var support := p+d*3.35*s
			k.beam(support-U*54,support+U*.17,.68,.86,"rust")
			k.beam(support-d*s*1.23,support-U*2.75,.28,.23,"steel")
			k.beam(support-side*1.2,support+side*1.2,.75,.59,"steel")
			k.box(support+side*1.57+U*.42,Vector3(.15,.65,.14),"warm",false,Basis.IDENTITY,false)
		k.sign_at(p+U*.87+side*1.60,-side,"按住 C   /   滑铲",3.2,.61,"cream","dark",.0075)

static func _tram(k:Kit,a:Vector3,b:Vector3) -> void:
	for s:int in [-1,1]:
		k.pipe(a+N*.46*s,b+N*.46*s,.10,"dark",8,false)
		k.pipe(a+N*.46*s-U*.43,b+N*.46*s-U*.43,.043,"steel",8,false)
	for foot in [a,b]:
		k.pipe(foot-U*67,foot+U*1.37,.57,"dark",16)
		k.beam(foot+N*2,foot-N*2,.63,.51,"rust")
		k.box(foot+U*1.26,Vector3(1.46,.33,1.62),"steel")
	var tram:=FX.Trolley.new()
	tram.a=a
	tram.b=b
	tram.position=a
	k.stage.add_child(tram)
	for v in [[Vector3(0,-.24,0),Vector3(1.5,.63,1.43),"steel"],
			[Vector3(0,-1.6,0),Vector3(.22,2.75,.18),"dark"],
			[Vector3(0,-2.8,0),Vector3(4.4,.37,2.2),"cream"],
			[Vector3(0,-3.63,0),Vector3(4.04,1.4,1.94),"window"],
			[Vector3(0,-4.88,0),Vector3(4.2,1.28,2.06),"signal"],
			[Vector3(0,-5.54,0),Vector3(4.26,.29,2.12),"dark"]]:
		var section:=MeshInstance3D.new()
		section.mesh=k.models.box
		section.material_override=k.mats[v[2]]
		section.position=v[0]
		section.scale=v[1]
		tram.add_child(section)
	for i in [-1,0,1]:
		var pillar:=MeshInstance3D.new()
		pillar.mesh=k.models.box
		pillar.material_override=k.mats.dark
		pillar.position=Vector3(1.43*i,-3.6,0)
		pillar.scale=Vector3(.086,1.56,2.0)
		tram.add_child(pillar)

static func _geology(k:Kit) -> void:
	var sandstone:=ShaderMaterial.new()
	sandstone.shader=preload("res://game/campaign/rift_stone.gdshader")
	sandstone.set_shader_parameter("grain",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	var face:=SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_material(sandstone)
	# Staggered ramparts with large voids, then isolated stacks rising from the river.
	var shapes := [
		[-31,4,22,21,27],[-27,-33,13,16,31],[-42,-69,39,18,14],[-18,-61,12,8,17],
		[-25,-91,32,11,22],[40,-7,58,21,19],[35,-42,18,15,20],[27,-59,24,10,11],
		[41,-67,12,16,8],[25,-78,5,8,4],[-9,-132,33,18,17],
		[16,-126,56,11,19],[26,-136,45,8,9],[65,-114,12,8,19],[78,-117,41,10,20],
		[89,-126,47,13,14],[104,-139,16,11,11],[95,-178,12,9,8],
		[150,-166,44,25,32],[136,-191,23,10,10],[143,-218,65,15,15],
		[109,-242,34,21,24],[35,-191,29,18,33],[42,-223,13,10,18],[35,-243,25,17,26],
		[46,-278,53,11,23],[87,-292,75,18,25]]
	for item in shapes:
		var crown:=Vector3(item[0],item[2],item[1])
		_stack(face,k,crown,Vector2(item[3],item[4]),17)
		for j in range(3):
			var run:=Vector3(k.rng.randf_range(-.47,.47)*item[3],0,k.rng.randf_range(-.53,.53)*item[4])
			_stack(face,k,crown+run-U*k.rng.randf_range(3,12),Vector2(item[3]*.71,item[4]*.71),11)
		for j in range(6):
			var plant:=crown+Vector3(k.rng.randf_range(-.31,.31)*item[3],-.3,k.rng.randf_range(-.29,.29)*item[4])
			var height:float=k.rng.randf_range(.69,4.55)
			k.pipe(plant-U*.82,plant+U*height,.21,"wood",8,false)
			for m in range(3):
				var h:float=height*(.39+.17*m)
				k.pipe(plant+U*h,plant+U*(h+height*.26),height*(.45-.09*m),"pine" if m!=1 else "shrubs",8,false)
	for i in range(68):
		var ang:=i*TAU/68
		var point := Vector3(49+cos(ang)*k.rng.randf_range(201,304),k.rng.randf_range(28,129),-124+sin(ang)*k.rng.randf_range(232,345))
		_stack(face,k,point,Vector2(k.rng.randf_range(18,37),k.rng.randf_range(15,36)),12)
	face.generate_normals()
	var ridges:=MeshInstance3D.new()
	ridges.mesh=face.commit()
	ridges.name="SedimentaryBasin"
	k.stage.add_child(ridges)

static func _stack(st:SurfaceTool,k:Kit,top:Vector3,radii:Vector2,n:int) -> void:
	var angles:=PackedFloat32Array()
	var spans:=PackedFloat32Array()
	var phase:float=k.rng.randf_range(0,TAU)
	for i in n:
		angles.append(phase+TAU*i/n+k.rng.randf_range(-.08,.08))
		spans.append(k.rng.randf_range(.82,1.06))
	var z:=top.y+61.0
	var strata:=[[-z,1.38],[-z*.56,1.05],[-z*.47,1.015],[-z*.46,1.10],[-z*.4,.97],[-z*.21,.93],[-z*.19,.86],[-z*.05,.84],[-1.67,.96],[-.36,.91],[-.13,.79]]
	var last:=PackedVector3Array()
	for band in strata:
		var ring:=PackedVector3Array()
		var modulate:float=k.rng.randf_range(.43,.99)
		for i in n:
			var radius:float=spans[i]*band[1]*k.rng.randf_range(.947,1.04)
			var a:float=angles[i]
			var point:=top+Vector3(radii.x*cos(a)*radius,band[0]+k.rng.randf_range(-.23,.23),radii.y*sin(a)*radius)
			ring.append(point)
		st.set_color(Color(modulate,.42,.15))
		if not last.is_empty():
			for j in n:
				var q:=(j+1)%n
				for v in [last[j],last[q],ring[j],last[q],ring[q],ring[j]]: st.add_vertex(v)
		last=ring
	for j in n:
		for v in [last[j],last[(j+1)%n],top]:st.add_vertex(v)
