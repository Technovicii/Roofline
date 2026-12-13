extends RefCounted
## Geometry common only to the two canal / canyon chapters.
## Render batches and physical support are separate so each floor is one box.
const UP := Vector3.UP
const FWD := Vector3.FORWARD
const FONT = preload("res://assets/ui-font.otf")
var stage: Node3D
var body: StaticBody3D
var batches := {}
var mats := {}
var models := {}
var rng := RandomNumberGenerator.new()
var is_gorge := false
var route: Array[Vector3] = []
var moves: Array[Dictionary] = []
var gates: Array[Vector3] = []
var secrets: Array[Vector3] = []
var base_y := -8.0
var _panels := 0
var _solid := 0

func _init(target:Node3D, outdoor:bool = false):
	stage = target
	is_gorge = outdoor
	base_y = -60.0 if is_gorge else -8.0
	rng.seed = 344117 if outdoor else 64122
	body = StaticBody3D.new()
	body.name = "Viaduct" if outdoor else "MaintenanceGantry"
	body.collision_layer = 1
	stage.add_child(body)
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	models.box = b
	for count in [8,16,24]:
		var c := CylinderMesh.new()
		c.top_radius = 0.5
		c.bottom_radius = 0.5
		c.height = 1.0
		c.radial_segments = count
		c.rings = 0  # A straight pipe does not need a midpoint ring.
		models["pipe"+str(count)] = c
	mat("steel","6a747a" if not outdoor else "797776",.57,.55)
	mat("dark","273943" if not outdoor else "443d38",.65,.24)
	mat("ink","162c30" if not outdoor else "272e36",.83,.11)
	mat("rust","bc582f" if not outdoor else "a94b2e",.68,.26)
	mat("bare","bcc9c8" if not outdoor else "c4b392",.53,.4)
	mat("cream","fff6d2",.52,.2)
	mat("signal","ffb341",.59,.20,.21)
	mat("yellow","e89530",.57,.15)
	mat("teal","157975" if not outdoor else "257e79",.63,.17)
	mat("trail","82f8d9",.52,.12,.48)
	mat("stop","ff603e",.39,.2,1.5)
	mat("warm","ffcf83",.38,.04,2.8)
	mat("lamp","b5fcfa" if not outdoor else "ffe595",.39,.02,2.6)
	mat("slab","818b88" if not outdoor else "aa8d74",.85,.05)
	mat("floor","a3b3b4" if not outdoor else "c5a27c",.64,.14)
	var boards:=mat("wood","705237",.84,.01)
	if outdoor:
		boards.albedo_texture = preload("res://assets/materials/concrete_floor_02_diff.jpg")
		boards.albedo_color = Color("b99875")
		boards.uv1_triplanar=true
		boards.uv1_world_triplanar=true
		boards.uv1_scale=Vector3(.061,.41,.55)
	mat("concrete","909896" if not outdoor else "bc9b7e",.84,.06)
	for n in ["floor","concrete"]:
		var floor_mat:StandardMaterial3D = mats[n]
		if not outdoor:
			floor_mat.emission_enabled = true
			floor_mat.emission = Color("1a3038" if n=="floor" else "122630")
			floor_mat.emission_energy_multiplier = .66
		floor_mat.albedo_texture = preload("res://assets/materials/concrete_floor_02_diff.jpg")
		floor_mat.normal_enabled = true
		floor_mat.normal_texture = preload("res://assets/materials/concrete_floor_02_nor_gl.jpg")
		floor_mat.normal_scale = .68
		floor_mat.roughness_texture = preload("res://assets/materials/concrete_floor_02_rough.jpg")
		floor_mat.uv1_triplanar = true
		floor_mat.uv1_world_triplanar = true
		floor_mat.uv1_scale = Vector3.ONE * (.32 if n == "floor" else .13)
		floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func mat(key:String, hex:String, rough:float=.7, metal:float=.2, emit:float=0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	if emit > 0:
		m.emission_enabled = true
		m.emission = Color(hex)
		m.emission_energy_multiplier = emit
	mats[key] = m
	return m

func solid(p:Vector3, size:Vector3, rot:Basis = Basis.IDENTITY) -> void:
	var collider := CollisionShape3D.new()
	var boxshape := BoxShape3D.new()
	boxshape.size = size
	collider.shape = boxshape
	collider.transform = Transform3D(rot,p)
	body.add_child(collider)
	_solid += 1

func shape(p:Vector3, size:Vector3, material:String, model:String="box", rot:Basis=Basis.IDENTITY, shadow:bool=true) -> void:
	var key := material+"|"+model+"|"+str(int(shadow))
	if not batches.has(key): batches[key] = []
	batches[key].append(Transform3D(rot*Basis.from_scale(size),p))
	_panels += 1

func box(p:Vector3,size:Vector3,m:String,collide:bool=false,rot:Basis=Basis.IDENTITY,shadow:bool=true) -> void:
	shape(p,size,m,"box",rot,shadow)
	if collide: solid(p,size,rot)

func pipe(a:Vector3,b:Vector3,d:float,material:String,sides:int=8,shadow:bool=true) -> void:
	var axis := b - a
	if axis.length_squared() < .00001: return
	var n := axis.normalized()
	var cross := n.cross(Vector3.RIGHT if absf(n.y)>.95 else UP).normalized()
	shape((a+b)*.5,Vector3(d, axis.length(), d),material,"pipe"+str(sides),Basis(cross,n,cross.cross(n)),shadow)

func beam(a:Vector3,b:Vector3,w:float,h:float,material:String,collide:bool=false,shadow:bool=true) -> void:
	var axis := b-a
	if axis.length_squared() < .00001: return
	var rot := Basis.looking_at(axis.normalized(),Vector3.RIGHT if absf(axis.normalized().y)>.98 else UP)
	box((a+b)*.5,Vector3(w,h,axis.length()+.012),material,collide,rot,shadow)

func ring(p:Vector3,right:Vector3,up:Vector3,r:float,w:float,m:String,count:int=32,fraction:float=1.0) -> void:
	var a := p + right*r
	for i in range(1,count+1):
		var tilt := TAU * fraction * i / count
		var b := p + r*(right*cos(tilt)+up*sin(tilt))
		pipe(a,b,w,m,8,false)
		a=b

func sign_at(p:Vector3,direction:Vector3,label:String,width:float,height:float,ink:String="trail",bg:String="ink",size:float=.009) -> void:
	var basis := Basis.looking_at(direction,UP)
	box(p,Vector3(width,height,.075),bg,false,basis,false)
	box(p+UP*(height*.47)-direction*.043,Vector3(width,.035,.022),ink,false,basis,false)
	var tag := Label3D.new()
	tag.text = label
	tag.font = FONT
	tag.font_size = 48
	tag.pixel_size = size
	tag.outline_size = 4
	tag.modulate = mats[ink].albedo_color
	tag.outline_modulate = Color("17252a")
	tag.double_sided = false
	tag.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tag.shaded = false
	tag.transform = Transform3D(basis,p-direction*.055)
	tag.visibility_range_end = 63
	stage.add_child(tag)

func light(p:Vector3,tint:String,power:float,radius:float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = p
	lamp.light_color = Color(tint)
	lamp.light_energy = power
	lamp.light_specular = .5
	lamp.omni_range = radius
	lamp.omni_attenuation = .93
	lamp.shadow_enabled = false
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 32
	lamp.distance_fade_length = 15
	stage.add_child(lamp)

func finish(death_y:float,tips:Array[String]) -> Dictionary:
	# Group opaque shadow geometry independently of visible materials. This
	# avoids resubmitting hundreds of metres of gantry in every sun cascade.
	var casters := {}
	for key in batches:
		var fields := str(key).split("|")
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = models[fields[1]]
		mm.instance_count = batches[key].size()
		for index in mm.instance_count:
			mm.set_instance_transform(index,batches[key][index])
		var batch := MultiMeshInstance3D.new()
		batch.name = "Layer_"+fields[0]+fields[1]+fields[2]
		batch.multimesh = mm
		batch.material_override = mats[fields[0]]
		if fields[2]=="0":
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif batch.material_override is StandardMaterial3D and batch.material_override.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for xform: Transform3D in batches[key]:
				var p := xform.origin
				var group := "%s|%d|%d" % [fields[1], floori(p.x/57.+.5), floori(p.z/57.+.5)]
				if not casters.has(group): casters[group] = []
				casters[group].append(xform)
		stage.add_child(batch)
	for group: String in casters:
		var layer := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = models[group.get_slice("|",0)]
		mm.instance_count = casters[group].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,casters[group][j])
		layer.multimesh = mm
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		stage.add_child(layer)
	var total := 0.0
	for i in range(1,route.size()): total += route[i-1].distance_to(route[i])
	return {"spawn": route[0], "look": (route[1]-route[0]).normalized(), "route": route,
		"moves": moves, "gates": gates, "gate_hints":tips, "death_y":death_y, "secrets":secrets,
		"length": total, "segments":_panels, "colliders":_solid}

func arrow(at:Vector3,dir:Vector3,m:String="signal",sz:float=.9) -> void:
	var side := dir.cross(UP)
	for i:int in [-1,1]:
		beam(at+side*sz*.58*i-dir*.52*sz,at,.105*sz,.018,m,false,false)

func _edge(p:Vector3,d:Vector3,width:float,m:String) -> void:
	var side := d.cross(UP)
	var above := p+UP*.026
	beam(above-side*(width*.5-.1),above+side*(width*.5-.1),.115,.028,m,false,false)
	for i:int in [-1,1]:
		var foot := above+side*(width*.5-.16)*i
		beam(foot,foot-d*1.5,.12,.028,m,false,false)

func _leg_span(a:Vector3,b:Vector3,width:float,style:int) -> void:
	var dir := (b-a).normalized()
	var side := dir.cross(UP)
	var mid := (a+b)*.5
	var length := a.distance_to(b)
	var rot := Basis.looking_at(dir,UP)
	var skin := "floor" if style!=1 else "wood"
	box(mid-UP*.265,Vector3(width,.53,length+.01),skin,true,rot)
	for i:int in [-1,1]:
		var edge := side * (width*.5-.084)*i
		beam(a+edge+UP*.007,b+edge+UP*.007,.12,.018,"cream" if is_gorge else "signal",false,false)
		edge += side*.087*i
		beam(a+edge-UP*.18,b+edge-UP*.18,.10,.34,"rust" if is_gorge else "teal")
		beam(a+edge-UP*.31,b+edge-UP*.31,.11,.037,"dark",false,false)
		beam(a+edge*.85-UP*.68,b+edge*.85-UP*.68,.26,.47,"dark")
		beam(a+edge*.85-UP*.88,b+edge*.85-UP*.88,.46,.09,"steel")
		if is_gorge and style==1:
			beam(a+edge*.53+UP*.036,b+edge*.53+UP*.036,.098,.092,"dark",false,false)
			beam(a+edge*.53+UP*.086,b+edge*.53+UP*.086,.125,.038,"bare",false,false)
	var n := maxi(1, floori(length / (0.56 if style==1 else 2.2)))
	for i in n:
		var at := a+dir*(length*(i+.5)/n)
		var w := .026 if style==1 else .042
		beam(at+UP*.006-side*width*.49,at+UP*.006+side*width*.49,w,.012,"dark",false,false)
		if style==1:
			beam(at-UP*.3-side*(width*.5+.16),at-UP*.30+side*(width*.5+.16),.26,.29,"wood",false,false)
		if style!=1 or i%4==0:
			for s:int in [-1,1]:
				var fastener := at+side*(width*.5-.265)*s
				box(fastener+UP*.013,Vector3(.071,.022,.11),"steel",false,rot,false)
				if style!=1:
					box(at+side*(width*.5-.25)*s-dir*.19+UP*.012,Vector3(.053,.018,.22),"trail",false,rot,false)
		if (i%3)==0 and style!=1:
			beam(at-side*width*.5-UP*.83,at+side*width*.5-UP*.83,.20,.19,"steel")

func _obstacle(p:Vector3,d:Vector3,width:float,kind:String) -> void:
	var rot := Basis.looking_at(d,UP)
	var side := d.cross(UP)
	var lower := kind=="slide"
	var base := 1.20 if lower else 0.0
	var height := 1.96 if lower else .85
	var depth := 1.22 if lower else .58
	var wide := width+.08
	var front := p-d*(depth*.5+.018)
	box(p+UP*(base+height*.5),Vector3(wide,height,depth),"rust" if is_gorge else "teal",true,rot)
	if lower:
		for i:int in [-1,1]:
			box(p+side*(wide*.5-.03)*i+UP*1.61,Vector3(.23,3.24,1.41),"steel",true,rot)
			beam(front+side*(wide*.5-.15)*i+UP*1.28,front+side*(wide*.5-.15)*i+UP*3.0,.06,.07,"signal",false,false)
		for j in range(5):
			box(p+UP*(base+height+.33+j*.24),Vector3(wide-.1,.12,1.5),"dark",false,rot)
		sign_at(front+UP*2.15,d,"滑铲  /  C",2.20,.65,"cream","ink",.008)
	else:
		box(p+UP*(height-.064),Vector3(wide+.08,.13,.62),"signal",false,rot)
		sign_at(front+UP*.46,d,"撑跃  /  E",1.91,.46,"cream","ink",.0065)
	var bands := floori((wide-.24)/.36)
	for j in bands:
		var at := front+side*(-(bands-1)*.18+.36*j)+UP*(base+.13)
		box(at,Vector3(.31,.219,.033),"signal" if j%2==0 else "dark",false,rot*Basis(FWD,.22),false)
	for i:int in [-1,1]:
		beam(p+side*i*(width*.45)-d*(2.78+depth*.5)+UP*.02,p+side*i*(width*.45)-d*(.12+depth*.5)+UP*.02,.22,.018,"trail",false,false)

func _wall_panel(mid:Vector3,d:Vector3,gap:float) -> void:
	var side := d.cross(UP)
	var length := gap+5.5
	var rot := Basis.looking_at(d,UP)
	var p := mid-side*.785+UP*1.05
	box(p,Vector3(.4,5.85,length),"slab",true,rot)
	for s:int in [-1,1]:
		box(p+d*(length*.5)*s,Vector3(.40,6.1,.19),"rust",false,rot)
		beam(p-side*.23+d*(length*.42)*s-UP*.91,p-side*.23+d*(length*.42)*s+UP*7.15,.15,.13,"rust")
	for j in 2:
		box(p+side*.208+UP*(-.56+1.27*j),Vector3(.021,.12,length),"signal",false,rot,false)
	for j in 13:
		var center := p+d*(length*(j-6)/13.0)+side*.214
		for s:int in [-1,1]:
			beam(center-d*.34+UP*s*.30,center,.08,.064,"trail",false,false)

func _support(p:Vector3,dir:Vector3,width:float) -> void:
	var bottom := Vector3(p.x,base_y,p.z)
	var rise := p.y-base_y
	var rot := Basis.looking_at(dir,UP)
	var side := dir.cross(UP)
	var half := width*.38
	if is_gorge:
		for i:int in [-1,1]:
			beam(bottom+side*half*i,p+side*half*i-UP*.83,.64,.64,"rust",false,true)
			beam(bottom+side*half*i-dir*.7,p+side*half*i-dir*.7-UP*.83,.29,.29,"dark",false,true)
		for j in floori(rise/5.2):
			var cap := p-UP*(j*5.2+1.11)
			beam(cap-side*half,cap+side*half,.45,.31,"rust")
			beam(cap-side*half,cap+side*half-UP*5.2,.18,.19,"steel")
			beam(cap+side*half,cap-side*half-UP*5.2,.18,.19,"steel")
	else:
		box((bottom+p)*.5-UP*.4,Vector3(width*.64,rise-.8,1.56),"concrete",false,rot)
		box(p-UP*.77,Vector3(width+.40,.65,2.12),"dark",false,rot)
		for i:int in [-1,1]:
			beam(p-UP*.85+side*width*.49*i,p-UP*2.23+side*.26*i,.42,.41,"steel")
		var cap := p-UP*1.19
		beam(cap+side*width*.50,cap-side*width*.50,.25,.059,"trail",false,false)

func build_track(points:Array[Vector3],legs:Array,gate_indices:Array) -> void:
	assert(legs.size()==points.size()-1)
	for i in points.size():
		route.append(points[i]+UP*.1)
		if i in gate_indices: gates.append(points[i]+UP*.1)
	for i in legs.size():
		var a := points[i]
		var b := points[i+1]
		var dir := (Vector3(b.x,0,b.z)-Vector3(a.x,0,a.z)).normalized()
		var side := dir.cross(UP)
		var distance := Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))
		var mid := (a + b)*.5
		var kind := str(legs[i][0])
		var width := float(legs[i][1])
		var gap := float(legs[i][2])
		var style := 1 if is_gorge and (legs[i].size()<4 or legs[i][3]==1) else 0
		var at := distance*.5-gap*.5
		var exit := a+dir*(distance*.5-gap*.5)
		var entry := b-dir*(distance*.5-gap*.5)
		var rot := Basis.looking_at(dir,UP)
		_support(a,dir,width)
		if i==0:
			_leg_span(a-dir*5.32,a,width,style)
		if i==legs.size()-1:
			_leg_span(b,b+dir*5.7,width,style)
			_support(b,dir,width)
		if kind in ["jump","wall","drop","climb"]:
			_leg_span(a,exit,width,style)
			_leg_span(entry,b,width,style)
			_edge(exit-dir*.095,dir,width,"trail" if kind=="climb" else "signal")
			_edge(entry+dir*.096,-dir,width,"trail")
			if kind=="climb":
				box(entry+dir*.25-UP*(entry.y-exit.y)*.5,Vector3(width,entry.y-exit.y,.50),"slab",true,rot)
				beam(entry-side*width*.49-UP*.04,entry+side*width*.49-UP*.04,.095,.072,"trail",false,false)
				sign_at(entry-dir*.054-UP*.81,dir,"抓边  E   /   攀上  SPACE",minf(4.62,width-.18),.60,"trail","ink",.0065)
				at -= 1.0
			elif kind=="wall":
				_wall_panel(mid,dir,gap)
				beam(exit-dir*1.83+side*1.30,exit-dir*1.83+side*1.30+UP*1.22,.08,.08,"steel")
				sign_at(exit-dir*1.9+side*1.30+UP*1.22,dir,"贴左墙  /  冲刺跳",2.03,.51,"trail","ink",.005)
				at -= .47
			elif kind=="jump":
				at -= .79
			elif kind=="drop":
				at += .35
			for k in 2: arrow(exit-dir*(.64+k*.78)+UP*.035,dir,"signal",minf(.91,width*.32))
		else:
			_leg_span(a,b,width,style)
			if kind in ["slide","vault"]:
				_obstacle(mid,dir,width,kind)
				at -= 2.42 if kind=="slide" else 1.40
		if i > 0:
			var prev := a-points[i-1]
			prev.y=0
			prev=prev.normalized()
			if prev.dot(dir)<.994:
				var pad_width := maxf(width,float(legs[i-1][1]))+1.25
				box(a-UP*.285,Vector3(pad_width,.55,pad_width),"concrete",true)
				# A turn is a safe brake point; use multiple arrows to face the exit.
				for k in 2: arrow(a+dir*(1.46+1.0*k)+UP*.14,dir,"trail",1.)
				beam(a+prev*2.83-UP*1.05,a+prev*2.83+UP*1.84,.09,.09,"steel")
				sign_at(a+prev*2.75+UP*1.71,prev,("  >  >  >  " if prev.cross(UP).dot(dir)>0 else "  <  <  <  "),2.35,.72,"trail","ink",.010)
			else:
				arrow(a+dir*1.65+UP*.125,dir,"trail",.66)
		moves.append({"kind":kind,"at":at,"gap":gap,"width":width,"from":a,"to":b})
	# End-of-line refuge. The outer span behind the gate has space to brake.
	var end := points[-1]
	var last := (points[-1]-points[-2]).normalized()
	last.y = 0
	last = last.normalized()
	box(end+last*2.3-UP*.41,Vector3(7.2,.80,7.25),"slab",true)
	for s:int in [-1,1]:
		var col := end+last*4.8+last.cross(UP)*s*2.88
		beam(col,col+UP*4.8,.32,.32,"steel")
		beam(col-last*.18+UP*.28,col-last*.18+UP*4.6,.11,.19,"trail",false,false)
	sign_at(end+last*4.8+UP*4.28,last,("04    /    跨谷中继" if is_gorge else "03    /    北闸控制台"),6.4,.99,"cream","teal",.011)

func secret_branch(p:Vector3,side:Vector3,length:float=6.0) -> Vector3:
	var end := p+side*length
	_leg_span(p+side*.20,end+side*.96,1.85,0)
	box(end-UP*.4,Vector3(3.55,.78,3.55),"dark",true)
	for i:int in [-1,1]:
		var rail := end+side*.80+side.cross(UP)*1.41*i
		beam(rail,rail+UP*1.20,.07,.07,"yellow")
		beam(rail+UP*1.2,rail+UP*1.2-side*1.68,.07,.07,"yellow")
	arrow(p+side*2.18+UP*.07,side,"trail",.64)
	secrets.append(end+UP*.1)
	return end
