extends RefCounted
## MultiMesh set dressing for 13–22. Only the white/amber guideway and
## the cyan receiving stations belong to the collision world. Keep every
## piece of scenery outside the course envelope, including the return jumps.
const U:=Vector3.UP
const N:=Vector3.FORWARD
const R:=Vector3.RIGHT
const XZ:=Vector3(1,0,1)
const GRAIN:=preload("res://assets/materials/concrete_floor_02_diff.jpg")
const NORMALS:=preload("res://assets/materials/concrete_floor_02_nor_gl.jpg")
const STEEL:=preload("res://game/campaign/industry_finish.png")
const MODEL:=preload("res://game/campaign/master_kit.gd")
const PORT_ART:=preload("res://game/escape/beta3_art.gd")

static func dress(k:MODEL,points:Array[Vector3],stops:Array) -> void:
	var n:=k.chapter_number
	var bounds:=AABB(points[0],Vector3.ZERO)
	for p in points: bounds=bounds.expand(p)
	var center:=bounds.get_center()*XZ
	var shell:=CylinderMesh.new()
	shell.top_radius=.29
	shell.bottom_radius=.5
	shell.radial_segments=12
	shell.rings=0
	shell.height=1.
	k.models.taper=shell
	var sphere:=SphereMesh.new()
	sphere.radius=.5
	sphere.height=1.
	sphere.radial_segments=16
	sphere.rings=8
	k.models.float=sphere
	k.mat("jade","228474",.4,.25,.096)
	k.mat("carmine","bf3b29",.53,.14,.08)
	k.mat("signblue","60eaff",.32,.12,1.62)
	k.mat("wine","843552",.52,.18,.09)
	k.mat("sand","cfbd9b",.64,.17,.04)
	k.mat("frost","78cada",.28,.46,.17)
	k.mat("shale","47586b",.87,.06)
	k.mat("honey","ffae46",.44,.24,.77)
	for m:String in ["shale","sand","frost","jade"]:
		var skin:StandardMaterial3D=k.mats[m]
		skin.albedo_texture=GRAIN
		skin.uv1_triplanar=true
		skin.uv1_world_triplanar=true
		skin.uv1_scale=Vector3(.071,.13,.071)
	_ground(k,center,bounds)
	_horizon(k,center,bounds)
	# A chapter's profile is recognisable from the very first landing.
	var first:=0
	for i in stops.size():
		var last:int=stops[i]
		var a:=points[first]
		var b:=points[last]
		var d:=((b-a)*XZ).normalized()
		var s:=d.cross(U)
		var sign_side:float=1. if i%2==0 else -1.
		var mid:=a.lerp(b,.48)
		if i==0 or i%4==2: _header(k,a+d*2.2,d,i)
		match n:
			13:
				var beacon:=mid+s*(14. if i%2==0 else -17.)
				if _clear(k,beacon,7.): _lighthouse(k,beacon,d,i)
				var other:=mid-s*(18.*sign_side)
				if _clear(k,other,5.7):
					for j in 3: _buoy(k,other+d*(j-1)*6.-U*11.,j)
			14:
				_arcade(k,a,b,d,sign_side)
				_arcade(k,a,b,d,-sign_side)
			15: _cable(k,a,b,d,sign_side,i)
			16,22:
				for signum:float in [-1.,1.]:
					var face:=mid+s*(14.5*signum)
					if _clear(k,face,8.2):
						_block(k,face,-s*signum,i,n==16 and signum==sign_side)
					if n==22: _lanterns(k,a,b,d,signum)
			17:
				for signum:float in [-1.,1.]:
					_shelves(k,mid,s*signum,i)
			18:
				var vent:=mid+s*(sign_side*15.2)
				if _clear(k,vent,8.): _geyser(k,vent,d,i)
				_heat_line(k,a,b,d,-sign_side)
			19:
				var hull:=mid+s*sign_side*15.4
				if _clear(k,hull,10.): _boat(k,hull,d,i)
				_hoist(k,mid-s*sign_side*18.5,d)
			20:
				for signum:float in [-1.,1.]:
					var ice:=mid+s*signum*15.
					if _clear(k,ice,8.): _ice(k,ice,d,i)
				if i%3==1: _camp(k,mid+s*23.*sign_side,d)
			21:
				var mast:=mid-s*sign_side*14.
				if _clear(k,mast,6.): _mooring(k,mast,d)
				if i%2==0:
					var airship:=mid+s*sign_side*31.+U*(10.+i*.8)
					if _clear(k,airship,19.): _zeppelin(k,airship,d)
		first=last
	if n==22:
		_wheel(k,points[-1]-R*44.-N*12.,R)
		_dinner(k,points[-1],-R)

static func _clear(k:MODEL,p:Vector3,radius:float) -> bool:
	var flat:=p*XZ
	for i in range(1,k.route.size()):
		var closest:=Geometry3D.get_closest_point_to_segment(flat,k.route[i-1]*XZ,k.route[i]*XZ)
		if flat.distance_to(closest)<radius+4.5: return false
	for b in k.branches:
		var near:=Geometry3D.get_closest_point_to_segment(flat,k.route[b.start]*XZ,b.point*XZ)
		if flat.distance_to(near)<radius+2.7: return false
	return true

static func _ground(k:MODEL,center:Vector3,bounds:AABB) -> void:
	var n:=k.chapter_number
	var root:=center+U*k.base_y
	if n in [13,14,15,19,20,21]:
		var cloud:=n in [15,21]
		var plane:=PlaneMesh.new()
		plane.size=Vector2(1024,1024)
		plane.subdivide_width=112 if cloud else 144
		plane.subdivide_depth=plane.subdivide_width
		var layer:=MeshInstance3D.new()
		layer.position=root+U*(-11. if cloud else (16. if n in [13,19] else 7.))
		layer.mesh=plane
		layer.extra_cull_margin=42.
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		if cloud:
			mat.shader=preload("res://game/campaign/stormspire_inversion.gdshader")
			mat.set_shader_parameter("grain",GRAIN)
		else:
			mat.shader=preload("res://game/campaign/harborwind_swell.gdshader")
			mat.set_shader_parameter("grain",STEEL)
			mat.set_shader_parameter("facets",NORMALS)
		layer.material_override=mat
		k.stage.add_child(layer)
	elif n==18:
		var lava:=ShaderMaterial.new()
		lava.shader=preload("res://game/campaign/industry_slag.gdshader")
		lava.set_shader_parameter("scale_tex",STEEL)
		k.mats.basalt=lava
		k.box(root+U*11.,Vector3(1300,1.5,1300),"basalt",false,Basis.IDENTITY,false)
	else:
		k.box(root-U*.5,Vector3(1600,1,1600),"slate",false,Basis.IDENTITY,false)
	if n==17:
		var size:=bounds.size+Vector3(78,66,78)
		var top:=bounds.get_center()+U*size.y*.5
		k.box(top,Vector3(size.x,1.,size.z),"ink",false,Basis.IDENTITY,false)
		for j in 18:
			var c:=top+R*size.x*((j+.5)/18.-.5)
			k.box(c-U*.77,Vector3(3.,.38,size.z),"cabin",false,Basis.IDENTITY,false)
			k.box(c-U*.99,Vector3(.25,.3,size.z),"honey",false,Basis.IDENTITY,false)
		for face:Vector3 in [R,N,-R,-N]:
			var w:=size.z if absf(face.x)>.5 else size.x
			var pos:=bounds.get_center()+face*.5*absf(face.dot(size))
			k.box(pos,Vector3(w,size.y,1.),"hull",false,Basis.looking_at(face,U),false)

static func _horizon(k:MODEL,center:Vector3,bounds:AABB) -> void:
	if k.chapter_number==17: return
	var city:=k.chapter_number in [16,22]
	var ice:=k.chapter_number==20
	var mountain:=k.chapter_number in [15,18,20]
	for j in 60:
		var d:=N.rotated(U,TAU*j/60.)
		var radius:=1./maxf(absf(d.x)/(bounds.size.x*.5+47.),absf(d.z)/(bounds.size.z*.5+47.))
		var root:=center+d*(radius+k.rng.randf_range(0.,33.))+U*(k.base_y-4.)
		if city:
			var h:=k.rng.randf_range(34.,89.)
			var b:=Basis.looking_at(d,U)
			var roof:=root+U*h
			k.box(root+U*h*.5,Vector3(20,h,17),"slate" if j%3 else "shale",false,b,false)
			for level in 9:
				k.box(roof-U*(level*5.+4.)-d*8.66,Vector3(19.,2.6,.34),"cabin",false,b,false)
			k.box(roof-U*1.,Vector3(20.2,.41,17.23),"local" if j%4==0 else "accent",false,b,false)
			if j%2==0: k.pipe(roof,roof+U*6.,.27,"steel",8,false)
		else:
			var height:=k.rng.randf_range(51.,126.) if mountain else k.rng.randf_range(21.,49.)
			var dim:=Vector3(k.rng.randf_range(27.,47.),height,k.rng.randf_range(23.,41.))
			var b:=Basis(U,float(j)*.67)*Basis(R,k.rng.randf_range(-.19,.19))
			k.shape(root+U*height*.43,dim,"frost" if ice else ("sand" if k.chapter_number==14 else "shale"),"taper",b,false)
			if k.chapter_number in [15,20]:
				k.shape(root+U*height*.89,dim*Vector3(.68,.24,.68),"enamel","taper",b,false)

static func _header(k:MODEL,p:Vector3,d:Vector3,idx:int) -> void:
	var s:=d.cross(U)
	for side:float in [-1.,1.]:
		var anchor:=p+s*side*3.7
		k.beam(p-U*1.31,anchor-U*1.1,.41,.38,"hull")
		k.beam(anchor-U*1.31,anchor+U*5.3,.31,.31,"hull")
		k.beam(anchor+U*.3-d*.17,anchor+U*4.47-d*.17,.09,.08,"local",false,false)
		k.beam(anchor+U*3.2,anchor-s*side*1.45+U*5.2,.18,.33,"accent")
	k.beam(p+s*3.99+U*5.2,p-s*3.99+U*5.2,.42,.38,"hull")
	k.beam(p+s*3.16+U*4.94,p-s*3.16+U*4.94,.21,.13,"local",false,false)
	if idx==0:
		var number:=k.chapter_number
		k.sign_at(p+U*5.51-d*.24,d,"%02d    /    %s"%[number,k.Story.BOOK[number-1].title],5.24,1.06,"local","ink",.0102)

static func _lighthouse(k:MODEL,p:Vector3,d:Vector3,idx:int) -> void:
	var foot:=p*XZ-U*16.
	var h:=p.y+26.+(idx%3)*2.
	var crown:=foot+U*h
	k.pipe(foot-U*5.,foot+U*5.,12.,"shale",16,false)
	k.shape(foot.lerp(crown,.5),Vector3(8.1,h,8.1),"enamel","taper",Basis.IDENTITY,false)
	for i in 3:
		var pos:=foot.lerp(crown,.35+.2*i)
		k.pipe(pos-U*1.73,pos+U*1.74,7.34-i*.72,"carmine",16,false)
	k.pipe(crown-U*.47,crown+U*.42,7.06,"hull",16)
	k.pipe(crown+U*.42,crown+U*4.43,3.66,"local",16,false)
	for j in 8:
		var side:=d.rotated(U,TAU*j/8.)
		k.pipe(crown+side*2.,crown+side*2.+U*4.41,.16,"ink",8,false)
		k.pipe(crown+side*3.32,crown+side*3.32+U*1.45,.106,"steel",8,false)
	k.ring(crown+U*1.39,R,N,3.31,.087,"enamel",16)
	k.shape(crown+U*5.4,Vector3(5.5,2.22,5.5),"carmine","taper")
	k.pipe(crown+U*6.42,crown+U*9.,.12,"slate",8,false)
	k.pipe(crown+U*8.91,crown+U*9.26,.35,"beacon",8,false)

static func _buoy(k:MODEL,p:Vector3,idx:int) -> void:
	var root:=p*XZ-U*14.
	k.pipe(root-U*1.,root+U*2.16,2.3,"carmine" if idx%2 else "teal",16,false)
	k.pipe(root+U*1.83,root+U*2.13,2.36,"cream",8,false)
	k.pipe(root+U*2.,root+U*5.4,.29,"steel",8,false)
	k.pipe(root+U*5.33,root+U*5.9,.53,"local",8,false)

static func _arcade(k:MODEL,a:Vector3,b:Vector3,d:Vector3,side:float) -> void:
	var across:=d.cross(U)*side
	var bays:=maxi(2,roundi(a.distance_to(b)/15.))
	var step:=(b-a).dot(d)/bays
	var base:=a+across*9.6
	base.y=minf(a.y,b.y)-3.5
	for i in bays:
		var center:=base+d*(i+.5)*step
		if not _clear(k,center,4.): continue
		var span:=step*.49
		k.beam(center-d*span,center+d*span,3.46,2.24,"sand")
		k.beam(center-d*span+U*1.14,center+d*span+U*1.14,2.71,.13,"teal",false,false)
		for t:float in [-1.,1.]:
			var leg:=center+d*t*span
			k.beam(leg,leg-U*22.,2.41,3.17,"concrete",false,false)
			k.beam(leg-U*1.4,leg-U*1.99,3.4,3.57,"jade",false,false)
			k.beam(leg-U*13.,leg-U*13.26,3.4,3.57,"jade",false,false)
			k.beam(leg+U*1.29,leg-d*t*span+U*1.29,.29,.46,"sand",false,false)
		var arc:=center-U*(span+1.)
		for j in 12:
			var start:=arc+(d*cos(PI*j/12.)+U*sin(PI*j/12.))*span
			var end:=arc+(d*cos(PI*(j+1)/12.)+U*sin(PI*(j+1)/12.))*span
			k.beam(start,end,2.93,1.56,"sand" if j%3 else "concrete",false,false)

static func _cable(k:MODEL,a:Vector3,b:Vector3,d:Vector3,side:float,idx:int) -> void:
	var s:=d.cross(U)
	var basis:=Basis.looking_at(d,U)
	var start:=a+s*side*11.+U*12.
	var end:=b+s*side*11.+U*12.
	for anchor:Vector3 in [start,end]:
		if not _clear(k,anchor,3.): continue
		k.pipe(anchor-U*66.,anchor,1.48,"slate")
		k.pipe(anchor-U*5.,anchor-U*2.,1.63,"carmine")
		k.beam(anchor-s*3.,anchor+s*3.,.85,.64,"steel")
		for i:float in [-1.,1.]:
			k.beam(anchor-U*3.,anchor+s*i*2.71,.26,.29,"enamel")
			k.pipe(anchor+s*i*2.31-d*.36,anchor+s*i*2.31+d*.36,1.09,"hull",8,false)
	for j:float in [-1.,1.]:
		var c:=start+s*j*2.31
		var e:=end+s*j*2.31
		k.pipe(c,e,.12,"ink",8,false)
		var at:=c.lerp(e,.5+j*.16)
		var p:=at-U*4.72
		k.pipe(p,at,.15,"steel")
		k.box(p,Vector3(3.47,3.39,4.68),"jade" if idx%2==1 else "carmine",false,basis)
		k.box(p+U*.43,Vector3(3.56,1.54,4.77),"cabin",false,basis,false)
		k.box(p+U*1.68,Vector3(3.75,.34,4.97),"cream",false,basis)
		for side_i:float in [-1.,1.]:
			k.box(p+s*side_i*1.81,Vector3(.076,3.42,.16),"ink",false,basis,false)

static func _block(k:MODEL,p:Vector3,face:Vector3,idx:int,billboard:bool) -> void:
	var axis:=Basis.looking_at(-face,U)
	var s:=face.cross(U)
	var roof:=p+U*(11.+idx%4*3.8 if billboard else -4.+idx%3*4.1)
	var height:=roof.y-k.base_y
	k.box(roof-U*height*.5,Vector3(12.5,height,10.5),"hull" if billboard else "shale",false,axis)
	k.box(roof,Vector3(13.2,.77,11.35),"steel",false,axis)
	k.box(roof+U*1.6,Vector3(6.,2.45,4.),"concrete",false,axis)
	k.pipe(roof+U*2.9,roof+U*7.34,.25,"wire",8,false)
	k.pipe(roof+U*7.34,roof+U*7.66,.37,"beacon",8,false)
	for row in 8:
		var line:=roof+face*5.38-U*(2.+row*3.1)
		k.box(line,Vector3(11.44,2.1,.22),"cabin",false,axis,false)
		k.box(line-U*1.13,Vector3(12.25,.18,.68),"steel",false,axis)
		for j in 5:
			k.box(line+s*(j-2)*2.23,Vector3(.13,2.2,.37),"ink",false,axis,false)
	if not billboard: return
	var signboard:=roof+face*6.21-U*8.75
	k.box(signboard,Vector3(8.9,18.,.71),"ink",false,axis,false)
	for side:float in [-1.,1.]:
		k.box(signboard+s*4.55*side,Vector3(.25,18.4,.9),"local",false,axis,false)
		k.box(signboard+U*9.*side,Vector3(9.1,.32,.9),"local",false,axis,false)
	for j in range(1,5):
		k.ring(signboard+face*.47+U*3.25,s,U,3.93-j*.48,.13,"local" if j%2==0 else "signblue",18)
	k.sign_at(signboard+face*.5-U*2.68,-face,"317  /  021",8.46,2.5,"signblue","ink",.029)
	for i in 7:
		k.box(signboard+face*.46+U*(-6.6)+s*(i-3),Vector3(.48,1.8+sin(i*1.71),.12),"wine" if i%2 else "local",false,axis,false)

static func _shelves(k:MODEL,mid:Vector3,side:Vector3,idx:int) -> void:
	var p:=mid+side*11.1
	if not _clear(k,p,5.4): return
	var axis:=Basis.looking_at(side,U)
	var s:=side.cross(U)
	k.box(p,Vector3(17.,59.,3.6),"wood",false,axis,false)
	var front:=p-side*1.91
	for bay in 5:
		k.box(front+s*(bay-2)*4.17,Vector3(.31,59.,1.02),"brass",false,axis,false)
	for row in range(-7,8):
		var shelf:=front+U*row*3.74
		k.box(shelf,Vector3(17.,.24,1.05),"slate",false,axis,false)
		if row%3==0: k.box(shelf+U*.22,Vector3(16.98,.084,1.08),"local",false,axis,false)
		if abs(row)>3:
			k.box(shelf+U*1.74,Vector3(16.24,2.95,.59),"cabin",false,axis,false)
			continue
		for j in 16:
			var h:=k.rng.randf_range(1.94,3.3)
			var a:=shelf+s*(j-7.5)*1.039
			var key:String=["jade","wine","sand","shale","hull","carmine"][(j*7+row*31+idx*5)%6]
			k.box(a+U*(.16+h*.5),Vector3(.84,h,.63),key,false,axis,false)
			k.box(a+U*.66-side*.33,Vector3(.56,.151,.045),"brass",false,axis,false)
	k.sign_at(front-side*.69+U*5.3,side,"%03d  /  %03d"%[317,9+idx],6.57,1.85,"local","ink",.023)

static func _geyser(k:MODEL,p:Vector3,d:Vector3,idx:int) -> void:
	var rim:=p+U*(5.+idx%4*3.)
	var base:=rim*XZ+U*(k.base_y+8.)
	var h:=rim.y-base.y
	k.shape(base.lerp(rim,.5),Vector3(11.,h,11.),"shale","taper")
	k.pipe(rim-U*.3,rim+U*.53,8.06,"ink",16)
	k.pipe(rim+U*.52,rim+U*.68,7.51,"honey",16,false)
	k.pipe(rim+U*.69,rim+U*.91,5.47,"slate",16,false)
	for j in 12:
		var side:=d.rotated(U,TAU*j/12.)
		k.pipe(base+side*5.49,rim+side*3.16,.31,"brass",8,false)
		k.pipe(base+side*5.51+U*1.11,rim+side*3.31-U*1.4,.117,"local",8,false)
	for j in 3:
		var mark:=rim-U*(3.+j*4.83)
		k.pipe(mark,mark+U*.35,8.3+j*.61,"carmine",16,false)
	var cap:=rim+U*4.6
	var spin:=k.rig.rotor(cap,Basis(R,-PI*.5),.81+idx*.036)
	for j in 4:
		var a:=TAU*j/4.
		k.rig._bar(spin,R.rotated(Vector3.BACK,a)*1.6,Vector3(2.58,1.,.31),k.mats.brass,a+.21)
	for t:float in [-1.,1.]:
		k.pipe(rim+d*3.36*t,cap,.21,"steel",8,false)

static func _heat_line(k:MODEL,a:Vector3,b:Vector3,d:Vector3,side:float) -> void:
	var s:=d.cross(U)*side
	for j in 3:
		var offset:=s*(4.5+j*.9)-U*(3.2+j*.37)
		var left:=a.lerp(b,.1)+offset
		var right:=a.lerp(b,.9)+offset
		k.pipe(left,right,.7,"slate" if j!=1 else "carmine",8,false)
		for i in 6:
			var p:=left.lerp(right,(i+.5)/6.)
			k.pipe(p-d*.18,p+d*.18,.81,"local" if i%2 else "brass",8,false)

static func _boat(k:MODEL,p:Vector3,d:Vector3,idx:int) -> void:
	var hull:=p*XZ-U*12.35
	var s:=d.cross(U)
	var b:=Basis.looking_at(d,U)
	k.shape(hull,Vector3(9.,6.8,25.4),"hull","float",b,false)
	k.box(hull+U*2.81,Vector3(7.1,.61,21.3),"wood",false,b)
	k.box(hull+U*2.94,Vector3(7.4,.24,21.5),"cream",false,b)
	k.box(hull-d*7.2+U*4.64,Vector3(5.1,3.23,5.75),"enamel",false,b)
	k.box(hull-d*7.2+U*5.42,Vector3(5.34,.91,5.97),"cabin",false,b,false)
	for j in 2:
		var step:=hull+U*3.+d*(j*7.-2.5)
		var height:=p.y+24.-j*4.+idx%3*2.
		var cap:=step+U*height
		k.pipe(step,cap,.29,"steel")
		k.pipe(cap,cap+U*.66,.35,"beacon",8,false)
		k.pipe(step-U*.35-s*4.,cap,.086,"wire",8,false)
		k.pipe(step-U*.35+s*4.,cap,.086,"wire",8,false)
		for row in 3:
			var w:=9.78-row*1.73
			var at:=step+U*height*(.31+row*.24)
			var fabric:="carmine" if idx%3==1 and row==1 else "cream"
			k.beam(at+s*.56*w,at-s*.56*w,.23,.21,"wire")
			for panel in 4:
				var rad:=(panel-1.5)*.16
				var cloth:=at+(panel-1.5)*w*.236*s-U*height*.105+d*(.21+.71*cos(rad*6.))
				k.box(cloth,Vector3(w*.259,height*.208,.14),fabric,false,b*Basis(U,rad*2.4),false)
		k.pipe(cap,hull+d*11.3+U*3.,.07,"wire",8,false)

static func _hoist(k:MODEL,p:Vector3,d:Vector3) -> void:
	# Decorative kit shared with the coastal pursuit district. It stands
	# well outside selectable branches and changes no collision geometry.
	if not _clear(k,p,10.0): return
	PORT_ART._prepare()
	var model := MeshInstance3D.new()
	model.name = "BlenderHarborHoist"
	model.mesh = PORT_ART.catalogue[&"Shipwright"]
	model.material_override = PORT_ART.finish
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := Basis(d,U,d.cross(U))
	model.basis = t.scaled_local(Vector3(1.30,1.47,1.32))
	model.position = p-U*5.5
	model.visibility_range_end = 178.0
	k.stage.add_child(model,true)
	var pile:=p-d*1.9
	var deck_y:=p.y-5.16
	var stand_y:=k.base_y+2.0
	k.box(Vector3(pile.x,deck_y-.36,pile.z),Vector3(7.8,.72,5.4),"hull",false,t)
	for off in [-2.43,2.43]:
		var foot:=pile+d*float(off)
		k.beam(Vector3(foot.x,stand_y,foot.z),Vector3(foot.x,deck_y-.54,foot.z),.72,.78,"steel",false,false)
	k.beam(Vector3(pile.x,stand_y,pile.z),Vector3(pile.x,deck_y-.52,pile.z),.22,.26,"accent",false,false)

static func _ice(k:MODEL,p:Vector3,d:Vector3,idx:int) -> void:
	for j in 6:
		var side:=d.rotated(U,TAU*j/6.)
		var base:=(p+side*3.86)*XZ+U*(k.base_y+6.)
		var h:=p.y-base.y+k.rng.randf_range(-1.,18.)
		var b:=Basis(side.cross(U),k.rng.randf_range(-.09,.09))*Basis(U,j*.76)
		k.shape(base+U*h*.45,Vector3(5.6,h,6.37),"frost" if (idx+j)%3 else "hull","taper",b,false)
		k.shape(base+U*(h*.94),Vector3(3.34,1.53,3.81),"enamel","taper",b,false)
		k.pipe(base+side*2.83,base+side*1.76+U*h*.88,.11,"local",8,false)

static func _camp(k:MODEL,p:Vector3,d:Vector3) -> void:
	if not _clear(k,p,8.): return
	var s:=d.cross(U)
	var axis:=Basis.looking_at(d,U)
	k.box(p-U*14.,Vector3(17.,27.,12.),"frost",false,axis,false)
	k.box(p-U*.61,Vector3(17.63,.72,12.4),"enamel",false,axis,false)
	for j in 2:
		var root:=p+s*(j-.5)*7.
		for side:float in [-1.,1.]: k.box(root+s*side*1.28+U*1.21,Vector3(4.02,.19,7.),"brass",false,axis*Basis(Vector3.BACK,-side*.8),false)
		k.box(root+U*.85,Vector3(2.4,1.87,6.78),"honey",false,axis,false)
	k.pipe(p,p+U*10.6,.14,"steel",8,false)
	k.pipe(p+U*10.56,p+U*10.92,.35,"beacon",8,false)

static func _mooring(k:MODEL,p:Vector3,d:Vector3) -> void:
	k.pipe(p-U*64.,p+U*14.,1.23,"steel",16)
	for j in 7:
		var at:=p+U*j*1.89
		k.pipe(at,at+U*.81,1.35,"carmine",8,false)
	k.pipe(p+U*13.,p+U*14.7,5.59,"hull",16,false)
	k.pipe(p+U*14.7,p+U*14.92,5.81,"local",16,false)
	k.pipe(p+U*15.,p+U*18.6,.41,"ink",8,false)
	k.pipe(p+U*18.43,p+U*19.12,.64,"beacon",8,false)
	for j in 3:
		var s:=d.rotated(U,j*TAU/3.)
		k.beam(p+s*4.2-U*12.8,p+U*10.2,.53,.53,"accent")

static func _zeppelin(k:MODEL,p:Vector3,d:Vector3) -> void:
	var s:=d.cross(U)
	var b:=Basis.looking_at(d,U)
	k.shape(p,Vector3(14.2,14.,39.),"enamel","float",b,false)
	for j:float in [-1.,1.]:
		var tail:=p-d*14.3
		k.box(tail+s*5.87*j,Vector3(7.6,.46,7.7),"carmine",false,b*Basis(U,j*.37),false)
		k.box(tail+U*5.2*j,Vector3(.53,7.2,6.1),"accent",false,b,false)
		k.pipe(p+d*5.5*j,p+d*6.73*j,13.76,"accent",16,false)
		k.beam(p-U*9.2+s*1.23*j,p+s*6.76*j-U*2.4,.12,.13,"wire",false,false)
	k.box(p-U*8.36,Vector3(4.24,3.46,12.4),"hull",false,b,false)
	k.box(p-U*8.42,Vector3(4.47,1.17,12.65),"cabin",false,b,false)
	k.box(p-U*9.63,Vector3(4.52,.29,12.73),"local",false,b,false)
	k.pipe(p+d*19.36,p+d*19.98,1.53,"local",16,false)

static func _wheel(k:MODEL,p:Vector3,face:Vector3) -> void:
	var hub:=p+U*12.
	var side:=face.cross(U)
	var b:=Basis.looking_at(face,U)
	for signum:float in [-1.,1.]:
		var axle:=hub+face*2.13*signum
		k.ring(axle,side,U,29.,.71,"carmine",56)
		k.ring(axle,side,U,27.6,.43,"local",56)
		k.pipe(hub-face*4.,hub+face*4.,4.5,"brass",16,false)
		for foot:float in [-1.,1.]:
			k.beam(axle,hub+face*signum*6.+side*foot*18.-U*44.,1.2,1.76,"enamel")
	for j in 24:
		var arm:=side*cos(TAU*j/24.)+U*sin(TAU*j/24.)
		var point:=hub+arm*29.
		k.pipe(hub+face*1.4,point,.18,"steel",8,false)
		k.pipe(hub-face*1.4,point,.18,"steel",8,false)
		k.pipe(point-face*2.43,point+face*2.43,.41,"hull",8,false)
		k.box(point-U*2.67,Vector3(3.35,3.41,4.13),"carmine" if j%2==0 else "jade",false,b,false)
		k.box(point-U*2.22,Vector3(3.47,1.53,4.26),"cabin",false,b,false)
		k.box(point-U*.91,Vector3(3.69,.31,4.46),"local",false,b,false)
		k.pipe(point,point-U*.91,.26,"ink",8,false)

static func _lanterns(k:MODEL,a:Vector3,b:Vector3,d:Vector3,signum:float) -> void:
	var s:=d.cross(U)*signum
	var start:=a+s*4.26+U*6.47
	var end:=b+s*4.26+U*6.47
	for p:Vector3 in [start,end]: k.pipe(p-U*9.7,p,.19,"ink",8,false)
	var prev:=start
	for j in range(1,11):
		var p:=start.lerp(end,j*.1)-U*1.3*sin(PI*j*.1)
		k.pipe(prev,p,.065,"wire",8,false)
		if j%2==1:
			k.shape(p-U*.53,Vector3(.72,1.15,.72),"local" if j%3 else "carmine","float",Basis.IDENTITY,false)
			k.pipe(p-U*1.26,p-U*.95,.17,"brass",8,false)
		prev=p

static func _dinner(k:MODEL,point:Vector3,d:Vector3) -> void:
	var s:=d.cross(U)
	var basis:=Basis.looking_at(d,U)
	var p:=point+d*3.23
	k.box(p+U*.86,Vector3(4.9,.17,1.43),"wood",true,basis)
	for j:float in [-1.,1.]:
		k.box(p+s*2.21*j+U*.39,Vector3(.14,.86,1.17),"brass",false,basis)
		k.pipe(p+s*j+U*.95,p+s*j+U*1.24,.24,"cream",16,false)
		k.pipe(p+s*j+U*1.24,p+s*j+U*1.26,.2,"wood",16,false)
	k.sign_at(p+U*2.57,d,"07    /    欢迎回家",4.11,.79,"local","ink",.0099)
	for x:float in [-1.,1.]:
		k.beam(p+s*1.96*x,p+s*1.96*x+U*2.46,.093,.091,"steel")
