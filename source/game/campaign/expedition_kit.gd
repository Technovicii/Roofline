extends "res://game/campaign/rift_build.gd"
## Offshore and polar expeditions use a common work-platform specification.
## Only structural steel is solid. Each incline has flat ends so a checkpoint
## never spawns on a slope. The optional maintenance path has no locked gates.
const R := Vector3.RIGHT
const FLAT := Vector3(1,0,1)
var polar := false
var suspended: Array[int] = []
var gear: Array[Dictionary] = []

func setup(ice:bool) -> void:
	polar = ice
	rng.seed = 809029 if ice else 794083
	body.name = "ArrayDeck" if ice else "CablePier"
	base_y = -23.0 if ice else -13.0
	mats.concrete.albedo_color = Color("c1d9ea" if ice else "a5b6bd")
	mat("ink","0b1731" if ice else "142432",.55,.32)
	mat("steel","6881a5" if ice else "627984",.48,.51)
	mat("enamel","bbcce3" if ice else "e9e4d7",.47,.23,.085)
	mat("accent","5745be" if ice else "d66226",.57,.31,.07)
	mat("hull","223d61" if ice else "225c62",.42,.45)
	mat("edge","a7d8ff" if ice else "ffd577",.38,.32,.58)
	mat("signal","ffab38",.34,.19,.94)
	mat("trail","79f7ff",.37,.18,1.03)
	mat("slate","293946",.54,.43)
	mat("beacon","ff3b2b",.41,.01,2.95)
	# Only visual surfaces: retain every physical deck, camera clearance,
	# gap, marker and obstacle exactly as laid out by the original build.
	var panel:=ShaderMaterial.new()
	panel.shader=preload("res://game/campaign/expedition_grip.gdshader")
	panel.set_shader_parameter("ice",polar)
	panel.set_shader_parameter("mottling",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	panel.set_shader_parameter("brushed",preload("res://assets/materials/concrete_floor_02_nor_gl.jpg"))
	mats.floor=panel
	var window:=ShaderMaterial.new()
	window.shader=preload("res://game/campaign/expedition_window.gdshader")
	window.set_shader_parameter("ice",polar)
	mats.cabin=window

func service_bay(at:Vector3,d:Vector3,w:float,h:float) -> void:
	var rot:=Basis.looking_at(d,UP)
	var s:=d.cross(UP)
	box(at+d*.042,Vector3(w+.11,h+.14,.127),"ink",false,rot,false)
	box(at,Vector3(w,h,.105),"cabin",false,rot,false)
	box(at+UP*(h*.5+.104),Vector3(w+.152,.085,.28),"hull",false,rot,false)
	box(at-UP*(h*.5+.065),Vector3(w+.12,.095,.252),"enamel",false,rot,false)
	box(at-d*.053+s*.254,Vector3(.055,h+.05,.048),"hull",false,rot,false)
	# Stainless drip flashing, contact shadows and a louvred intake.
	var vent:=at-UP*(h*.5+.536)+s*.052
	box(vent,Vector3(w*.84,.49,.129),"slate",false,rot,false)
	for i in 4:
		box(vent+UP*(.158-.107*i)-d*.045,Vector3(w*.83,.052,.117),"steel",false,rot,false)

func _deck(a:Vector3,b:Vector3,w:float) -> void:
	var d := (b-a).normalized()
	var s := d.cross(UP).normalized()
	var u := s.cross(d)
	var l := a.distance_to(b)
	var basis := Basis(s,u,-d)
	var c := a.lerp(b,.5)
	box(c-u*.23,Vector3(w,.46,l+.006),"floor",true,basis)
	# Reinforced girder with a lit edge and a thin recessed expansion seam.
	for sign_i:float in [-1.,1.]:
		var side := s*(w*.5-.06)*sign_i
		beam(a+side-u*.29,b+side-u*.29,.18,.56,"accent")
		beam(a+side-u*.54,b+side-u*.54,.24,.09,"ink",false,false)
		beam(a+side*.9+u*.012,b+side*.9+u*.012,.088,.014,"edge",false,false)
		beam(a+side*.68+u*.006,b+side*.68+u*.006,.033,.01,"ink",false,false)
	var n := maxi(1,roundi(l/2.65))
	for i in n:
		var center := a+d*l*(i+.5)/n
		box(center+u*.008,Vector3(w-.2,.013,.033),"slate",false,basis,false)
		for sign_i:float in [-1.,1.]:
			var p := center+s*w*.391*sign_i
			box(p+u*.015,Vector3(.093,.021,.48),"bare",false,basis,false)
			box(p+u*.028,Vector3(.052,.018,.32),"edge",false,basis,false)
		if i%2==0:
			box(center-u*.59,Vector3(w+.33,.21,.31),"slate",false,basis)
	if polar:
		# Trace a service conduit under the observatory walkway.
		for slope:float in [-.23,.23]:
			var ofs := s*w*slope-u*.68
			pipe(a+ofs,b+ofs,.31,"steel",8,false)

func _pier(p:Vector3,d:Vector3,w:float) -> void:
	var s := d.cross(UP)
	var low := Vector3(p.x,base_y,p.z)
	var b := Basis.looking_at(d,UP)
	var r := w*.39
	box(p-UP*.76,Vector3(w+.92,.53,2.3),"ink",false,b)
	if polar:
		pipe(low,p-UP*.8,2.29,"slate",8)
		pipe(p-UP*3.75,p-UP*1.28,2.78,"hull")
		pipe(p-UP*2.13,p-UP*1.93,2.84,"trail",8,false)
		for j in range(2,floori((p.y-base_y)*.2)):
			var flange := p-UP*(5*j)
			pipe(flange-UP*.55,flange,2.48,"steel")
		for i:float in [-1.,1.]:
			beam(p-UP*5.05,p+s*r*i-UP*.88,.56,.54,"steel")
	else:
		for i:float in [-1.,1.]:
			var offset := s*r*i
			pipe(low+offset,p+offset-UP*.75,.87,"slate")
			pipe(low+offset,low+UP*4.95+offset,1.14,"accent")
			pipe(low+offset+UP*3.26,low+offset+UP*3.57,1.15,"enamel")
			beam(p+offset-UP*1.0,p-offset-UP*6.6,.25,.35,"steel")
			beam(p+offset-UP*6.6,low-offset,.24,.34,"steel")
		beam(p+s*r-UP*6.61,p-s*r-UP*6.61,.31,.28,"accent")

func _obstacle_v4(p:Vector3,d:Vector3,w:float,low:bool) -> void:
	var b := Basis.looking_at(d,UP)
	var s := d.cross(UP)
	var base := 1.23 if low else 0.
	var h := 2.26 if low else .88
	var z := 1.38 if low else .57
	var front := p-d*(z*.5+.025)
	box(p+UP*(base+h*.5),Vector3(w+.07,h,z),"hull",true,b)
	for i:float in [-1.,1.]:
		var end := s*i*(w*.5-.04)
		box(p+end+UP*(base+h)*.5,Vector3(.18,base+h,z+.07),"enamel",low,b)
		box(front+end*.91+UP*(base+h*.51),Vector3(.048,h*.75,.042),"edge",false,b,false)
	if low:
		for i in 4:
			box(front+UP*(base+1.63+.13*i),Vector3(w*.78,.073,.14),"slate",false,b)
		sign_at(front+UP*2.22,d,"↓   滑铲   ↓",2.1,.66,"trail","ink",.0075)
	else:
		box(p+UP*(h-.055),Vector3(w+.15,.125,z+.06),"signal",false,b)
		sign_at(front+UP*.45,d,"↑   撑跃   ↑",1.79,.47,"cream","ink",.0065)
	var n := maxi(3,floori((w-.23)/.34))
	for i in n:
		var t := front+s*((n-1)*.5-i)*.34+UP*(base+.127)
		box(t,Vector3(.315,.21,.023),"signal" if i%2==0 else "ink",false,b*Basis(FWD,.27),false)
	for i in 2:
		arrow(front-d*(1.32+i*.91)+UP*.047,d,"trail",.88)

func _bypass(a:Vector3,b:Vector3,d:Vector3) -> void:
	# Safe but slower outside line for those not yet fluent in wall-running.
	var s := d.cross(UP)
	var offset := s*6.05
	_deck(a+s*.42,a+offset,3.12)
	_deck(a+offset-s*.016,b+offset-s*.016,3.28 if polar else 3.36)
	_deck(b+s*.42,b+offset,3.12)
	for p:Vector3 in [a+offset,b+offset]:
		box(p-UP*.245,Vector3(3.49,.46,3.49),"hull",true)
		_pier(p,d,2.23)
	for i in 4:
		arrow(a.lerp(b,(i+.5)/4.)+offset+UP*.04,d,"trail",.64)
	arrow(a+s*2.52+UP*.075,s,"trail",.89)
	arrow(b+s*4.29+UP*.075,-s,"trail",.89)
	sign_at(a+offset+d*1.4+s*1.34+UP*1.1,d,"外侧慢线",1.67,.49,"trail","ink",.0066)

func _corner(p:Vector3,prev:Vector3,d:Vector3,w:float) -> void:
	var right := prev.cross(UP).dot(d)>0
	var side := prev.cross(UP)
	# Non-overlapping base under the two perpendicular lanes.
	box(p-UP*.33,Vector3(w,.625,w),"concrete",true)
	var front := p+prev*(w*.5-.07)
	for sign_i:float in [-1.,1.]:
		var post := front+side*sign_i*1.38
		beam(post-UP*.8,post+UP*1.84,.102,.12,"slate")
		beam(post+UP*1.68,post+UP*1.93,.145,.14,"signal",false,false)
	sign_at(front+UP*1.27,prev,">   >   >" if right else "<   <   <",2.93,.8,"signal","ink",.013)
	for j in 2:
		arrow(p+d*(1.40+.87*j)+UP*.052,d,"signal",1.12)

func layout(points:Array[Vector3],legs:Array,stops:Array) -> void:
	assert(legs.size()+1==points.size() and stops[-1]==legs.size())
	for i in points.size():
		route.append(points[i]+UP*.1)
		if i in stops: gates.append(route[i])
	for i in legs.size():
		var a := points[i]
		var b := points[i+1]
		var c := (a+b)*.5
		var d := ((b-a)*FLAT).normalized()
		var s := d.cross(UP)
		var kind := str(legs[i][0])
		var w := float(legs[i][1])
		var gap := float(legs[i][2])
		var half := (b-a).dot(d)*.5
		var at := half-gap*.5
		var takeoff := a+d*at
		var landing := b-d*at
		var flat_basis := Basis.looking_at(d,UP)
		if i not in suspended: _pier(a,d,w)
		if i==0:
			_deck(a-d*6.3,a,w)
		elif ((a-points[i-1])*FLAT).normalized().dot(d)<.99:
			_corner(a,((a-points[i-1])*FLAT).normalized(),d,maxf(w,float(legs[i-1][1]))+1.47)
		else:
			arrow(a+d*1.44+UP*.050,d,"edge",.81)
		if kind=="ramp":
			_deck(a,a+d*2.65,w)
			_deck(a+d*2.65,b-d*2.65,w)
			_deck(b-d*2.65,b,w)
			for j in 3:
				var center := (a+d*2.65).lerp(b-d*2.65,.42+.093*j)
				arrow(center+UP*.053,(b-a-d*5.3).normalized(),"trail",1.01)
		elif kind in ["slide","vault"]:
			_deck(a,b,w)
			_obstacle_v4(c,d,w,kind=="slide")
			at -= 2.42 if kind=="slide" else 1.40
		else:
			_deck(a,takeoff,w)
			_deck(landing,b,w)
			_edge(takeoff-d*.079,d,w,"signal")
			_edge(landing+d*.077,-d,w,"trail")
			for j in 2:
				arrow(takeoff-d*(.59+j*.88)+UP*.048,d,"signal",minf(.99,w*.33))
			if kind=="climb":
				var rise := b.y-a.y
				assert(rise<=2.2 and gap==0)
				box(landing+d*.25-UP*rise*.5,Vector3(w,rise,.50),"hull",true,flat_basis)
				box(landing-UP*.066,Vector3(w+.02,.119,.088),"trail",false,flat_basis)
				sign_at(landing-d*.06-UP*.96,d,"↑   抓边攀上   ↑",w*.81,.52,"trail","ink",.0067)
				at -= 1.
			elif kind=="wall":
				_wall_panel(c,d,gap)
				sign_at(takeoff-d*1.9+s*1.62+UP*1.12,d,"←  贴墙疾跑跳",2.04,.52,"trail","ink",.0058)
				_bypass(a,b,d)
				at -= .47
			elif kind=="jump":
				at -= .79
			elif kind=="drop":
				at += .35
		moves.append({"kind":kind,"at":at,"gap":gap,"width":w,"from":a,"to":b})
	var end := points[-1]
	var forward := ((end-points[-2])*FLAT).normalized()
	var basis := Basis.looking_at(forward,UP)
	box(end+forward*2.1-UP*.4,Vector3(9.4,.793,8.24),"concrete",true,basis)
	_pier(end,forward,6.8)
	for i:float in [-1.,1.]:
		var base := end+forward*4.24+forward.cross(UP)*i*3.17
		beam(base-UP*.45,base+UP*5.77,.48,.56,"hull")
		beam(base-forward*.3+UP*.48,base-forward*.3+UP*5.25,.095,.08,"trail")
		box(base+UP*5.78,Vector3(.33,.21,.33),"beacon")
	sign_at(end+forward*4.24+UP*4.71,forward,"09    /    极夜阵列" if polar else "08    /    逆风栈道",6.5,1.17,"cream","ink",.012)
	light(end+UP*3.45,"73eaff",1.6,7.8)

func clue(i:int,out:Vector3,span:float) -> void:
	var a := route[i]-UP*.1
	var p := a+out*span
	var s := out.cross(UP)
	var rot := Basis.looking_at(out,UP)
	_deck(a+out*.59,p+out*1.,3.26)
	_pier(p,out,3.9)
	box(p-UP*.31,Vector3(4.75,.60,3.68),"hull",true,rot)
	for j:float in [-1.,1.]:
		var anchor := p+s*2.28*j
		box(anchor+UP*.33,Vector3(.12,.68,3.6),"enamel",false,rot)
		pipe(anchor-out*1.8+UP*.71,anchor+out*1.80+UP*.71,.087,"trail",8,false)
		pipe(anchor+out*1.53,anchor+out*1.53+UP*3.71,.12,"steel")
	beam(p+out*1.53+s*2.24+UP*3.46,p+out*1.53-s*2.24+UP*3.46,.27,.25,"hull")
	sign_at(p+out*1.52+UP*3.17,out,"接收点    /    S0%d"%(secrets.size()+1),3.3,.59,"trail","ink",.007)
	light(p+UP*2.7,"6ff6ff",1.26,5.9)
	arrow(a+out*2.34+UP*.068,out,"trail",.82)
	secrets.append(p+UP*.1)

func pickup(index:int,kind:String,along:float=3.2) -> void:
	var d := ((route[index+1]-route[index])*FLAT).normalized()
	gear.append({"point":route[index]+d*along,"kind":kind})

func complete(death:float,titles:Array,messages:Array) -> Dictionary:
	var tips:Array[String]=[]
	tips.assign(messages)
	assert(tips.size()==gates.size() and gates.size()==titles.size())
	var result := finish(death,tips)
	result.gear=gear
	result.gate_names=titles
	result.hints=tips
	return result

static func wave_detail() -> Texture2D:
	# A small deterministic tile is sufficient for moving surface detail.
	# No viewport copy, depth readback or full-screen texture is required.
	var noise:=FastNoiseLite.new()
	noise.seed=4567
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves=4
	noise.frequency=.077
	noise.fractal_gain=.55
	var image:=noise.get_seamless_image(192,192,false,false,.16,true)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
