extends "res://game/campaign/expedition_kit.gd"
## Act III has no hidden assists. Every takeoff and landing is a solid;
## graphite studs are a seam, amber is takeoff, white-blue is reception.
## Stepped gears, charge bars and crumbling tiles have distinct silhouettes.
const Rig:=preload("res://game/campaign/master_rig.gd")
const Story:=preload("res://game/campaign/chronicle.gd")
var rig:=Rig.new()
var district:=0
var chapter_number:=0
var branches:Array[Dictionary]=[]

func prepare(number:int) -> void:
	setup(false)
	district=number
	chapter_number=number+10
	body.name=["HeliostatYard","BelfryRoof","AnemometerMast"][number]
	base_y=[-18.,-24.,-31.][number]
	rng.seed=[133324,148103,179129][number]
	stage.add_child(rig)
	rig.name="Escapements"
	mat("edge",["fff0b2","fcc986","86d5fa"][number],.42,.22,.45)
	mat("accent",["167e94","976d50","285282"][number],.55,.36,.09)
	mat("hull",["244760","25344c","163556"][number],.4,.46,.05)
	mat("steel",["748996","76767c","688ba6"][number],.43,.53)
	mat("enamel",["f2efe1","dcbf8a","b1dcee"][number],.43,.26,.041)
	mat("trail",["53f1ff","92ffdf","68ffeb"][number],.31,.21,1.17)
	mat("signal","ffc052",.35,.12,1.14)
	mat("brass","d6944a",.32,.56,.074)
	mat("red","f23c29",.54,.24,.49)
	mat("glow",["ffdd86","ffab65","53f1dd"][number],.21,.03,1.49)
	mat("slate",["314651","1e2638","163150"][number],.56,.38)
	mat("wire",["64606a","2a3038","344c71"][number],.64,.48)
	mats.concrete.albedo_color=Color(["d3dce2","969392","92acca"][number])
	var deck:=ShaderMaterial.new()
	deck.shader=preload("res://game/campaign/master_deck.gdshader")
	deck.set_shader_parameter("district",district)
	deck.set_shader_parameter("grain",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	deck.set_shader_parameter("embossed",preload("res://assets/materials/concrete_floor_02_nor_gl.jpg"))
	mats.floor=deck

func _pier_v(p:Vector3, d:Vector3, w:float) -> void:
	var foot:=Vector3(p.x,base_y,p.z)
	var s:=d.cross(UP)
	var b:=Basis.looking_at(d,UP)
	var length:=p.y-base_y
	if district==0:
		pipe(foot,p-UP*.63,1.65,"enamel",16)
		pipe(foot,p-UP*(length-4.),2.71,"hull")
		pipe(p-UP*2.36,p-UP*.71,1.82,"accent")
		pipe(p-UP*1.56,p-UP*1.37,1.87,"edge",8,false)
		for side:float in [-1.,1.]:
			beam(p-UP*4.4,p+s*side*w*.48-UP*.63,.33,.52,"hull")
	elif district==1:
		# Stone buildings rise right under the landings. Their mass ends
		# beneath the visible eave, never intruding into an adjacent gap.
		var span:=maxf(w+.55,4.35)
		box(foot.lerp(p,.5)-UP*.52,Vector3(span,length-1.,4.29),"masonry",false,b)
		box(p-UP*1.31,Vector3(span+.32,.36,4.65),"brass",false,b)
		for side:float in [-1.,1.]:
			pipe(foot+s*span*.48*side,p+s*span*.48*side-UP*.73,.19,"wire")
			box(p+side*s*span*.5-UP*4.2,Vector3(.14,3.22,3.68),"window",false,b,false)
	else:
		# Each catwalk is braced to the mast rather than driving supports
		# through a previous storey. No vertical prop intersects a lower run.
		var center:=Vector3(0,p.y-3.82,-38)
		var dir:=(center-p)*FLAT
		if dir.length()>16.:
			var end:=center-dir.normalized()*12.
			beam(p-UP*1.15,end,.39,.57,"steel")
			beam(p-UP*1.23,end-UP*3.04,.17,.19,"wire")
			beam(p-UP*1.23,end+UP*.55,.14,.18,"accent")
			for n in 4:
				var point:=(p-UP*1.15).lerp(end,(n+.5)/4.)
				beam(point,point-UP*(n+.5)*.76,.123,.13,"slate",false,false)
	box(p-UP*.84,Vector3(w+.56,.48,2.58),"hull",false,b)
	box(p-UP*.82,Vector3(w+.60,.081,2.63),"edge",false,b,false)

func _wall_v(mid:Vector3,d:Vector3,gap:float,side:float) -> void:
	var s:=d.cross(UP)*side
	var l:=gap+5.6
	var b:=Basis.looking_at(d,UP)
	var p:=mid+s*.785+UP*1.1
	box(p,Vector3(.40,6.03,l),"hull",true,b)
	for sign_i:float in [-1.,1.]:
		var cap:=p+d*(l*.5)*sign_i
		box(cap,Vector3(.43,6.15,.16),"enamel",false,b)
		box(cap-s*.221,Vector3(.04,5.98,.095),"trail",false,b,false)
		var rail:=p+UP*(sign_i*2.18)
		beam(rail+s*.35-d*l*.49,rail+s*.35+d*l*.49,.24,.34,"steel")
	for h in [-.56,1.26,2.73]:
		box(p-s*.223+UP*h,Vector3(.04,.091,l),"signal" if h<2. else "trail",false,b,false)
	for n in 11:
		var x:=p-s*.229+d*((n-5)*l/11.)
		for si:float in [-1.,1.]:
			beam(x-d*.39+UP*si*.35,x,.097,.087,"trail",false,false)
		beam(x+d*.37+UP*1.69,x+d*.37+UP*2.43,.038,.039,"steel",false,false)

func _turn(p:Vector3,d:Vector3,prev:Vector3,w:float) -> void:
	var turn:=prev.signed_angle_to(d,UP)
	var bevel:=minf(2.98,w*.5+.83)
	var b:=Basis.looking_at(prev,UP)
	box(p-UP*.33,Vector3(bevel*2.,.62,bevel*2.),"concrete",true,b)
	var signum:float=signf(turn)
	var lateral:=prev.cross(UP)*signum
	var front:=p+prev*(bevel-.30)+lateral*.21
	# Soft elbows only get paint, not an apparent wall across the exit.
	if absf(turn)>1.20:
		for j:float in [-1.,1.]:
			var post:=front+lateral*1.34*j
			beam(post-UP*.45,post+UP*1.58,.119,.13,"ink")
			beam(post+UP*1.51,post+UP*1.71,.145,.14,"glow",false,false)
		sign_at(front+UP*1.09,prev,"<   <   <" if turn>0. else ">   >   >",2.82,.78,"signal","ink",.013)
	for n in 2:
		arrow(p+d*(1.16+n*.83)+UP*.063,d,"signal",.93)

func _vault(p:Vector3,d:Vector3,w:float) -> void:
	_obstacle_v4(p,d,w,false)

func _thermal(a:Vector3,b:Vector3,d:Vector3,w:float,gap:float) -> void:
	# Last 6.2 m of the launch lane release after sustained contact.
	var c:=a.lerp(b,.5)
	var end:=c-d*(gap*.5)
	var red:=end-d*6.2
	var other:=c+d*(gap*.5)
	_deck(a,red,w)
	_deck(other,b,w)
	rig.brittle(self,end-d*3.1,d,w,6.2,1.01-.045*rig.breaks.size())
	var s:=d.cross(UP)
	for j:float in [-1.,1.]:
		var post:=red+s*j*(w*.5+.18)-d*.83
		beam(post-UP*1.23,post+UP*1.64,.124,.17,"hull")
		beam(post+UP*.16,post+UP*1.62,.131,.176,"red",false,false)
		beam(post+UP*1.62,post+UP*1.75,.15,.19,"cream",false,false)
	sign_at(red+s*(w*.5+.37)+UP*1.33-d*.89,d,"易坠  /  快跳",1.72,.5,"cream","red",.0054)
	_edge(other+d*.074,-d,w,"trail")
	for j in 2: arrow(red-d*(.76+j*.80)+UP*.052,d,"signal",.88)

func _precision_exit(exit:Vector3, d:Vector3, w:float) -> void:
	var s:=d.cross(UP)
	var b:=Basis.looking_at(d,UP)
	var center:=exit-d*1.08
	for j:float in [-1.,1.]:
		var base:=exit-d*1.55+s*j*(w*.5+.085)
		beam(base-UP*.69,base+UP*1.68,.108,.13,"hull")
		beam(base+UP*.065,base+UP*1.56,.119,.16,"signal",false,false)
		var foot:=center+s*j*.25
		box(foot+UP*.046,Vector3(.135,.017,.37),"cream",false,b,false)
		box(foot+UP*.046+d*.286,Vector3(.155,.017,.131),"cream",false,b,false)
	box(center-d*.75+UP*.038,Vector3(w*.82,.018,.1),"signal",false,b,false)
	sign_at(exit-d*1.57+s*(w*.5+.17)+UP*1.45,d,"站稳  /  蓄力远跳",2.13,.53,"signal","ink",.0054)

func lay(p:Array[Vector3], legs:Array, stops:Array) -> void:
	assert(legs.size()+1==p.size() and stops[-1]==legs.size())
	for i in p.size():
		route.append(p[i]+UP*.10)
		if i in stops: gates.append(route[i])
	for i in legs.size():
		var a:=p[i]
		var b:=p[i+1]
		var c:=a.lerp(b,.5)
		var d:=((b-a)*FLAT).normalized()
		var s:=d.cross(UP)
		var basis:=Basis.looking_at(d,UP)
		var kind:=str(legs[i][0])
		var w:=float(legs[i][1])
		var gap:=float(legs[i][2]) if legs[i].size()>2 else 0.
		var half:float=(b-a).dot(d)*.5
		var at:=half-gap*.5
		var exit:=a+d*at
		var enter:=b-d*at
		var side:=1. if kind=="right" else -1.
		_pier_v(a,d,w)
		if i==0:
			_deck(a-d*6.4,a,w)
		else:
			var last:=((a-p[i-1])*FLAT).normalized()
			if last.dot(d)<.994:
				_turn(a,d,last,maxf(w,float(legs[i-1][1])))
			elif kind not in ["break","charge"]: arrow(a+d*1.42+UP*.057,d,"edge",.76)
		match kind:
			"ramp":
				_deck(a,a+d*2.8,w)
				_deck(a+d*2.8,b-d*2.8,w)
				_deck(b-d*2.8,b,w)
				var up:=(b-a-d*5.6).normalized()
				for n in 3: arrow(c+UP*.077+up*(n-1)*1.10,up,"trail",.90)
			"slide", "vault", "shutter":
				_deck(a,b,w)
				if kind=="shutter": rig.shutter(self,c,d,w)
				elif kind=="vault": _vault(c,d,w)
				else: _obstacle_v4(c,d,w,true)
				at-=1.26 if kind=="vault" else 2.54
			"break":
				assert(at>8.95)
				_thermal(a,b,d,w,gap)
				at-=.63
			"rail":
				var throat:=1.6
				_deck(a,a+d*3.13,w)
				_deck(a+d*3.13,b-d*3.13,throat)
				_deck(b-d*3.13,b,w)
				for n in 4:
					arrow(a.lerp(b,.27+n*.15)+UP*.049,d,"trail",.53)
			_:
				_deck(a,exit,w)
				_deck(enter,b,w)
				_edge(exit-d*.08,d,w,"signal")
				_edge(enter+d*.07,-d,w,"trail")
				if kind!="charge":
					for j in 2: arrow(exit-d*(.69+.9*j)+UP*.06,d,"signal",minf(.97,w*.35))
				match kind:
					"jump":
						at-=.63
					"left", "right":
						_wall_v(c,d,gap,side)
						var tag:=exit-d*2.96-s*side*1.6
						beam(tag-UP*.5,tag+UP*1.35,.10,.13,"hull")
						sign_at(tag+UP*1.26,d,"贴右墙疾跑跳  →" if side>0. else "←  贴左墙疾跑跳",2.29,.56,"trail","ink",.0057)
						at-=.46
					"charge":
						_precision_exit(exit,d,w)
						at-=1.52
					"climb":
						var rise:=b.y-a.y
						assert(gap==0. and rise>1.68 and rise<=2.185)
						box(enter+d*.25-UP*rise*.5,Vector3(w,rise,.50),"hull",true,basis)
						box(enter-UP*.069,Vector3(w+.02,.13,.10),"trail",false,basis)
						sign_at(enter-d*.074-UP*.96,d,"↑  抓边攀上  ↑",minf(w*.91,3.16),.56,"trail","ink",.0067)
						at-=1.08
					"drop":
						at+=.39
					_:
						assert(false,"Incomplete obstacle: "+kind)
		moves.append({"kind":kind,"at":at,"gap":gap,"width":w,"from":a,"to":b})
	var end:=p[-1]
	var d:=((end-p[-2])*FLAT).normalized()
	var s:=d.cross(UP)
	var b:=Basis.looking_at(d,UP)
	box(end+d*2.63-UP*.42,Vector3(8.75,.819,8.6),"concrete",true,b)
	_pier_v(end,d,6.67)
	for j:float in [-1.,1.]:
		var pole:=end+s*j*3.27+d*4.92
		beam(pole-UP*1.22,pole+UP*5.25,.43,.48,"hull")
		beam(pole-d*.26+UP*.31,pole-d*.26+UP*4.55,.126,.115,"trail",false,false)
		beam(pole+UP*5.25,pole+UP*5.53,.45,.53,"glow",false,false)
	beam(end-s*3.53+d*4.92+UP*5.01,end+s*3.53+d*4.92+UP*5.01,.54,.56,"hull")
	sign_at(end+d*4.86+UP*4.38,d,"%02d    /    %s"%[chapter_number,Story.BOOK[chapter_number-1].title],6.50,1.16,"cream","ink",.012)
	light(end+UP*3.63,"80f6ff",1.44,7.72)

func archive(i:int, side:Vector3, reach:=10.2) -> void:
	# Three optional out-and-back jumps; no main checkpoint depends on them.
	var a:=route[i]-UP*.1
	var p:=a+side*reach
	var s:=side.cross(UP)
	var b:=Basis.looking_at(side,UP)
	var e:=a+side*3.1
	var l:=p-side*3.14
	_deck(a+side*.76,e,2.29)
	_deck(l,p+side*2.,3.53)
	_edge(e-side*.071,side,2.29,"trail")
	_edge(l+side*.071,-side,3.53,"trail")
	arrow(e-side*.62+UP*.055,side,"trail",.74)
	arrow(l+side*.62+UP*.055,-side,"trail",.74)
	_pier_v(p,side,3.64)
	for j:float in [-1.,1.]:
		var pole:=p+s*j*1.84+side*1.70
		beam(pole-UP*1.,pole+UP*2.36,.14,.17,"hull")
		beam(pole+UP*.19,pole+UP*2.25,.154,.184,"trail",false,false)
		beam(pole+UP*2.25,pole+UP*3.3,.16,.17,"hull")
	sign_at(p+side*1.65+UP*3.13,side,"拾音站    /    S%02d"%(secrets.size()+1),3.89,.59,"trail","ink",.007)
	light(p+UP*2.46,"62faff",1.28,5.6)
	secrets.append(p+UP*.1)
	branches.append({"start":i,"point":p,"end":e,"land":l,"side":side})

func issue(i:int,kind:String,along:=3.06,offset:=.72) -> void:
	var d:=((route[i+1]-route[i])*FLAT).normalized()
	gear.append({"point":route[i]+d*along+d.cross(UP)*offset,"kind":kind})

func complete(death:float,titles:Array,messages:Array) -> Dictionary:
	var d:=super.complete(death,titles,messages)
	d.rig=rig
	d.branches=branches
	return d
