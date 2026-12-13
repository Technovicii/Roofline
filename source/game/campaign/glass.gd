extends RefCounted
## Episode 02 - a botanical sky garden. Three barrel vaults are connected
## by a hanging feeder line over lily ponds below an instrument tower.
const Kit=preload("res://game/campaign/botanic_kit.gd")
const U:=Vector3.UP
const PATH:=[
	[0,0,0],[0,0,-18],[0,.48,-36],[0,1.0,-54],
	[-18,1.0,-54],[-36,1.35,-54],[-36,1.35,-72],[-36,1.9,-90],
	[-36,2.45,-108],[-18,2.45,-108],[0,2.,-108],[18,2.4,-108],
	[36,2.4,-108],[36,2.4,-126],[36,2.9,-144],[54,2.9,-144],
	[72,3.35,-144],[72,3.35,-162],[72,3.91,-180],[72,4.1,-198],[72,4.65,-216]]
const SIZE:=[
	[9.2,15],[7.6,14.3],[4.9,14.5],[13.7,14.0],
	[14.,4.],[14.,13.8],[6.8,14.2],[4.8,14.],
	[14.,14.],[14.,4.],[14.25,4.5],[13.6,4.3],[14.,14.],
	[5.2,14.4],[13.8,14.1],[14.,4.1],[14.,14.],
	[5.6,14.3],[4.8,13.6],[3.6,13.8],[12.5,16.]]
const COLOR:="245c57"
const IVORY:="958363"
const BRONZE:="a77d4e"
const MOSS:=["255447","46632b","759547","2b603c","4e722b","3a7949"]
const PETALS:=["f5cb7b","e65261","ee942e","f1ada6","cc4330"]

static func build(stage:Node3D) -> Dictionary:
	var b:=Kit.new(stage,24019)
	var map:=b.record(PATH,SIZE,[2,4,5,7,8,10,12,14,16,18,20],
		["育苗室","转运桥","棕榈馆","树冠高廊","石楠出口","荫棚","水车庭","吊篮平台","观测回廊","东门天梯","气象花园"],
		["过短栏后在琥珀带起跳","向左转，上悬空连桥","注意下一个窄平台","低下头，按住 Ctrl 穿过水管","向前跳到树冠平台","右转穿过悬桥，朝通风扇前进","沿白色地砖跑到花房尽头","左转过栏后上吊篮","沿拱架向右，过窄桥再起跳","左转滑过灌溉梁，再起跳","在窄台上对准中线，最后两跳"],
		[Vector3(8.1,.58,-36.),Vector3(0,2.1,-116.4),Vector3(80.6,4.01,-180.)],-5.8)
	map["obstacles"]={1:"vault",6:"slide",13:"vault",17:"slide"}
	_foliage_material(b)
	b.water(Vector3(12.,-6.16,-99.),Vector2(430,392),.42)
	for i in PATH.size(): _deck(b,i)
	b.path_markings([0,3,5,8,11,12,14,16],[3,8,11,14])
	b.hurdle(Vector3(0,0,-18),Vector3.FORWARD,6.7)
	b.hurdle(Vector3(-36,1.35,-72),Vector3.FORWARD,6.6,true)
	b.hurdle(Vector3(36,2.4,-126),Vector3.FORWARD,5.1)
	b.hurdle(Vector3(72,3.35,-162),Vector3.FORWARD,5.4,true)
	for q in map.secrets:
		var p:Vector3=q-U*.1
		b.add(p-U*.3,Vector3(5.0,.6,5.),"c3d0b7","plank",Basis.IDENTITY,true)
		b.add(p-U*.56,Vector3(5.17,.32,5.17),COLOR,"alloy")
		b.pipe(p-U*.5,p-U*13.0,.45,COLOR)
		for s in [-1,1]:
			b.pipe(p+Vector3(2.25*s,-.3,2.25),p+Vector3(2.25*s,12.,2.25),.052,BRONZE)
			b.pipe(p+Vector3(2.25*s,-.3,-2.25),p+Vector3(2.25*s,12.,-2.25),.052,BRONZE)
	# Glazed galleries. The transfer hall is turned at ninety degrees, framing
	# the crossing through to the hanging greenhouse on the far end.
	_gallery(b,Vector3(0,0,7),12.,8,Vector3.FORWARD)
	_gallery(b,Vector3(-36,0,-48.),13.,8,Vector3.FORWARD)
	_gallery(b,Vector3(-43,0,-108.),14.,11,Vector3.RIGHT)
	_gallery(b,Vector3(72,2.,-137.),14.,11,Vector3.FORWARD)
	_gallery(b,Vector3(36,0,-115.),9.8,4,Vector3.FORWARD)
	_rotunda(b,Vector3(0.,0,-76.),21.)
	_rotunda(b,Vector3(39.,0,-174.),23.)
	_rotunda(b,Vector3(-62.,0,-29.),24.)
	_rotunda(b,Vector3(113.,2,-145.),19.)
	for i in 3:
		var p:=Vector3(-13.+15*i,0,-84)
		_fan(b,p+Vector3(0,8.5,0),4.2)
		_fan(b,Vector3(60.+12*i,9.,-227.),4.9)
	_weather(b,Vector3(72,4.65,-221))
	b.plaque(Vector3(0,6.25,-13),"01   /   NURSERY",Vector3.BACK,.64)
	b.plaque(Vector3(-36,6.75,-66),"02   /   PALM HOUSE",Vector3.BACK,.56)
	b.plaque(Vector3(72,8.15,-153),"03   /   OBSERVATORY",Vector3.BACK,.72)
	# Rows of hanging vines and wet planting beds fill the valleys without
	# touching any route tile, checkpoint, or collectible.
	for x in range(-78,130,9):
		for z in range(-240,24,10):
			var p:=Vector3(x+b.rng.randf_range(-1.4,1.4),-5.94,z+b.rng.randf_range(-1.3,1.3))
			var safe:=true
			for i in b.route.size():
				var diff:Vector3=p-b.route[i]
				if absf(diff.x)<b.extents[i].x*.5+3.5 and absf(diff.z)<b.extents[i].y*.5+3.5:
					safe=false
					break
			for q in map.secrets:
				if Vector2(p.x-q.x,p.z-q.z).length()<7.: safe=false
			if not safe: continue
			var h:=b.rng.randf_range(2.5,13.5)
			var kind:=b.rng.randf()
			if kind<.45:
				b.add(p,Vector3(7.6,.75,8.7),"415242","stone")
				_palm(b,p,h)
			elif kind<.8:
				_tree(b,p,h)
			else:
				for j in 5:
					var tip:=p+Vector3(b.rng.randf_range(-3.,3.),0,b.rng.randf_range(-3.6,3.6))
					b.add(tip,Vector3(1.55,.065,1.45),MOSS[j],"plant",Basis.IDENTITY,false,"o")
					b.add(tip+U*.10,Vector3(.38,.23,.4),PETALS[j],"plant",Basis.IDENTITY,false,"crown")
	for i in 36:
		var phi:=TAU*i/36.
		var dist:=b.rng.randf_range(161.,202.)
		var size:=b.rng.randf_range(20.,66.)
		var p:=Vector3(9.+cos(phi)*dist,-21.,-92.+sin(phi)*dist)
		b.add(p,Vector3(80.,size*1.8,57.),"496b5b","plant",Basis(U,phi),false,"crown")
	for anchor in [Vector3(-16,1.35,-79),Vector3(58,3.,-194.),Vector3(32,1.,-47)]:
		_tower(b,anchor)
	for j in [[0.,6.25,-13.,14.],[-36.,6.75,-66.,14.8],[72.,8.15,-153.,16.4]]:
		for side in [-1.,1.]:
			var p:=Vector3(j[0]+side*2.5,j[1]+.3,j[2])
			b.pipe(p,Vector3(p.x,j[3],p.z),.053,COLOR)
	_localize_batches(b)
	b.finish()
	return map

static func _foliage_material(b:Kit)->void:
	# Thin tubing is drawn thousands of times. Use an octagonal profile with
	# no central loop, not a 12-sided cylinder subdivided along its height.
	b.shapes.o.radial_segments=8
	b.shapes.o.rings=0
	var tube:CylinderMesh=b.shapes.o.duplicate()
	tube.cap_top=false
	tube.cap_bottom=false
	b.shapes.tube=tube
	b.shapes.t.rings=0
	b.shapes.t.radial_segments=7
	var tile:=ShaderMaterial.new()
	tile.shader=preload("res://game/campaign/glass_tile.gdshader")
	tile.set_shader_parameter("stone",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	tile.set_shader_parameter("grit",preload("res://assets/materials/concrete_floor_02_rough.jpg"))
	b.mat.plank=tile
	var pane:=ShaderMaterial.new()
	pane.shader=preload("res://game/campaign/glass_glaze.gdshader")
	pane.set_shader_parameter("mottling",preload("res://assets/materials/concrete_floor_02_rough.jpg"))
	b.mat.pane=pane
	var film:=PlaneMesh.new()
	film.size=Vector2.ONE
	b.shapes.film=film
	var m:=ShaderMaterial.new()
	m.shader=preload("res://game/campaign/glass_leaf.gdshader")
	b.mat.frond=m
	# Folded lanceolate leaves and flowers share a flexible mesh. Separate
	# longitudinal and transverse coordinates let the midrib stay sharp.
	var leaf:=SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var t:=i/5.
		var w:=maxf(.003,pow(sin(t*PI),.83)*(.65-.31*t))
		for side:float in [-1.,0.,1.]:
			leaf.set_uv(Vector2(.5+side*.5,t))
			leaf.set_normal(Vector3(-.22*side,1.,t*.77-.26).normalized())
			leaf.add_vertex(Vector3(side*w,.12*sin(t*PI)-.25*t*t+.043*absf(side),t-.5))
		if i<5:
			for side in 2:
				var k:=i*3+side
				for a:int in [k,k+1,k+3,k+3,k+1,k+4]:
					leaf.add_index(a)
	b.shapes.frond=leaf.commit()
	# Preserve the large canopy silhouettes but break the obvious sphere
	# edges. The smaller profile is reused for the long shot behind the domes.
	var clump:=SurfaceTool.new()
	clump.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 5:
		for j in 8:
			var a:=(j+.47*(ring%2))*TAU/8.
			var s:=ring*PI/4.
			var bend:=sin(a*3.+ring*1.9)
			var r:=sin(s)*(.5+.08*bend+.038*sin(7.*a+ring))
			var n:=Vector3(cos(a)*r,.45*cos(s)+.06*sin(s)*bend,sin(a)*r)
			clump.set_normal(n.normalized())
			clump.set_color(Color.WHITE.darkened(clampf(.09-.10*n.y+.09*bend,.0,.24)))
			clump.add_vertex(n)
			if ring<4:
				var i:=ring*8+j
				var end:=ring*8+(j+1)%8
				if ring>0:
					for k:int in [i,i+8,end]: clump.add_index(k)
				if ring<3:
					for k:int in [end,i+8,end+8]: clump.add_index(k)
	b.shapes.crown=clump.commit()
	var canopy:=ShaderMaterial.new()
	canopy.shader=preload("res://game/campaign/glass_canopy.gdshader")
	canopy.set_shader_parameter("crowns",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	b.mat.canopy=canopy
	var fan:=SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var rot:=Basis(Vector3.BACK,i*PI/3.)
		for row in 4:
			var a:=row/3.
			var span:=.052+.12*sin(a*2.12)
			for j:float in [-1.,1.]:
				fan.set_normal(rot*Vector3(.41-.31*a,0,1).normalized())
				fan.set_uv(Vector2(0,a))
				fan.add_vertex(rot*Vector3(.14+a*.78,j*span+.19*a*a,j*(.065-.031*a)))
			if row<3:
				var start:=8*i+2*row
				for j:int in [0,1,2,2,1,3]: fan.add_index(start+j)
	var wheel:=fan.commit()
	wheel.custom_aabb=AABB(Vector3(-1,-1,-.1),Vector3(2.,2.,.2))
	b.shapes.wheel=wheel
	var blades:=ShaderMaterial.new()
	blades.shader=preload("res://game/campaign/glass_exhaust.gdshader")
	b.mat.blades=blades

static func _bloom(b:Kit,p:Vector3,scale:float,color:String,phase:float)->void:
	# Overlapping cups, each face independent of the camera. Shade petals
	# in the frond batch, with the golden centre in the existing plant batch.
	for n in 6:
		var tilt:=(-.71 if n%2==0 else -.97)
		var r:=Basis(U,n*TAU/6.+phase)*Basis(Vector3.RIGHT,tilt)
		b.add(p+r.z*scale*.255,Vector3(.39,.54,.51)*scale,color,"frond",r,false,"frond")
	b.add(p+U*scale*.19,Vector3(.294,.31,.294)*scale,"ffbd31","plant",Basis.IDENTITY,false,"o")

static func _deck(b:Kit,i:int) -> void:
	var p:=b.route[i]-U*.1
	var s:=b.extents[i]
	b.add(p-U*.22,Vector3(s.x,.44,s.y),"d6dfd0","plank",Basis.IDENTITY,true)
	b.add(p-U*.54,Vector3(s.x+.05,.23,s.y+.05),COLOR,"alloy")
	var axial:=s.y>s.x
	var f:=Vector3.BACK if axial else Vector3.RIGHT
	var r:=f.cross(U)
	var l:=maxf(s.x,s.y)*.5
	var w:=minf(s.x,s.y)*.5
	for side in [-1,1]:
		var edge:Vector3=p+r*(w-.14)*side
		b.link(edge-f*(l-.08)+U*.016,edge+f*(l-.08)+U*.016,.13,.018,"78d7b1","alloy")
		b.pipe(edge-f*l-U*.7,edge+f*l-U*.7,.18,BRONZE)
		for j in [-1,1]:
			var anchor:Vector3=edge+f*(l-.55)*j
			b.pipe(anchor-U*.5,anchor-U*16.,.21,COLOR)
			b.pipe(anchor-U*.6,anchor-r*side*(w-.41)-U*(w+.7),.135,COLOR)
		if w<3.7 or i==2 or i==18: continue
		for j in [-1,1]:
			var point:Vector3=edge+f*(l-1.25)*j-r*side*.69
			b.add(point+U*.3,Vector3(1.45,.6,1.43),IVORY,"stone",Basis.IDENTITY,true)
			# Copper strap, stone plinth, oversailing lip and recessed potting soil.
			b.add(point+U*.062,Vector3(1.47,.115,1.45),"293932","alloy")
			b.add(point+U*.445,Vector3(1.462,.042,1.442),BRONZE,"alloy")
			b.add(point+U*.57,Vector3(1.51,.088,1.49),"bca588")
			b.add(point+U*.62,Vector3(1.28,.035,1.25),"392b1f")
			for slat in range(-3,4):
				b.add(point+U*.26+Vector3(.198*slat,0,0),Vector3(.118,.28,1.441),"b09970")
				b.add(point+U*.26+Vector3(0,0,.198*slat),Vector3(1.46,.28,.118),"b09970")
			for k in 17:
				var phi:=k*2.3999+i*.46
				var d:=Vector3(cos(phi),0,sin(phi))
				var fr:=Basis.looking_at(-d,U)*Basis(Vector3.RIGHT,-.42-.82*(k%5)/4.)
				var length:=.61+.24*sin(k*4.21)
				b.add(point+U*.621+d*.11+fr.z*length*.5,Vector3(.27,length,length),MOSS[(k+i)%6],"frond",fr,false,"frond")
			for k in 5:
				var bud:=point+U*(1.17+.092*k)+Vector3(cos(k*2.4),0,sin(k*2.4))*.355
				b.pipe(point+U*.61,bud,.027,"265638")
				_bloom(b,bud,.39-.019*k,PETALS[(i+k)%5],k*1.03)
	if i in [1,6,13,17]:
		for side in [-1,1]:
			var pos:Vector3=p+r*(w+.15)*side
			b.pipe(pos-U*1.4,pos+U*5.2,.17,COLOR)
			b.pipe(pos+U*5.2,p+U*5.2,.17,COLOR)
			b.pipe(pos+U*4.98,p+U*4.98,.05,"9de6b9","accent")

static func _gallery(b:Kit,base:Vector3,w:float,count:int,f:Vector3)->void:
	var r:=f.cross(U)
	var segment:=8.
	var center:=base+U*4.9
	for i in range(count+1):
		var off:=center+f*float(i)*segment
		for side in [-1,1]:
			var foot:Vector3=off+r*side*w
			b.pipe(foot-U*14.,foot,.25,COLOR)
			if i<count:
				b.link(foot,foot+f*segment,.23,.35,COLOR)
				b.link(foot-U*4.6,foot-U*4.6+f*segment,.15,.17,BRONZE)
				# Broken side glazing leaves clear access to transfer bridges.
				if i%3==1 and f==Vector3.RIGHT and side==-1 and i in [4,7]:
					b.link(foot-U*2.24,foot-U*2.24+f*segment,.05,4.3,"bddfd6","glass")
				b.link(foot+U*.4,foot+U*.4+f*segment,.072,.08,"fff1b3","signal")
		var n:=14
		for j in n:
			var phi:=j*PI/n
			var a:=off+r*w*cos(phi)+U*w*sin(phi)*.79
			var z:=(j+1)*PI/n
			var c:=off+r*w*cos(z)+U*w*sin(z)*.79
			b.pipe(a,c,.135,COLOR)
			if i==count: continue
			b.pipe(a,a+f*segment,.09,"74a698")
			if j%3==1: b.pipe(a,c+f*segment,.044,BRONZE)
			if (j+i*7)%13==0: continue
			var span:Vector3=c-a
			var face:=Basis(span.normalized(),f.cross(span.normalized()),f)
			b.add((c+a)*.5+f*segment*.5,Vector3(span.length()-.08,1.,segment-.08),"89ccc2","pane",face,false,"film")
		if i%3==0:
			var tip:=off+U*w*.79
			for signum in [-1,1]:
				var pendulum:Vector3=tip+r*w*.42*signum-U*2.13
				b.pipe(pendulum,pendulum-U*3.7,.038,COLOR)
				b.add(pendulum-U*3.71,Vector3(1.38,.46,1.38),BRONZE,"alloy",Basis.IDENTITY,false,"o")
				for j in 8:
					var ang:=j*TAU/8.
					var q:=pendulum+Vector3(cos(ang),0,sin(ang))*.56-U*3.59
					var drop:=1.17+.61*cos(j*1.98+i*.7)
					var outward:=Vector3(cos(ang),0,sin(ang))
					var end:=q+outward*.16-U*drop
					b.pipe(q,end,.026,"426442")
					for k in 8:
						var stem:=q.lerp(end,k/8.)
						var spin:=Basis(U,ang+k*2.375)*Basis(Vector3.RIGHT,.86+.41*sin(k*2.31))
						var len:=.48-.023*k
						b.add(stem+spin.z*len*.5,Vector3(.22,len,len),MOSS[(k+j)%6],"frond",spin,false,"frond")

static func _rotunda(b:Kit,p:Vector3,radius:float)->void:
	for i in 22:
		var phi:=i*TAU/22.
		var d:=Vector3(cos(phi),0,sin(phi))
		var d2:=Vector3(cos(phi+TAU/22.),0,sin(phi+TAU/22.))
		var ring:=p+U*7.
		b.pipe(ring+d*radius-U*13.,ring+d*radius,.23,COLOR)
		for j in 8:
			var a:=j*PI/16.
			var a2:=(j+1)*PI/16.
			var source:=ring+d*radius*cos(a)+U*radius*sin(a)
			var tip:=ring+d*radius*cos(a2)+U*radius*sin(a2)
			var other:=ring+d2*radius*cos(a)+U*radius*sin(a)
			b.pipe(source,tip,.155,"2a5f59")
			b.pipe(source,other,.095,"6f927e")
			if j==3: b.pipe(source+U*.13,other+U*.13,.08,"80dcad","accent")
	b.add(p+U*(radius+7.2),Vector3(5.,.73,5.),BRONZE,"alloy",Basis.IDENTITY,false,"o")
	b.pipe(p+U*(radius+7.2),p+U*(radius+11.3),.27,IVORY)
	_tree(b,p-U*5.,radius*1.12)

static func _tree(b:Kit,p:Vector3,h:float)->void:
	var top:=p+U*h
	b.pipe(p,top,.22+h*.043,"6c5441","stone","t")
	for j in 6:
		var phi:=j*2.41
		var tip:=top+Vector3(cos(phi)*.18,-.085*j,sin(phi)*.18)*h
		b.pipe(p+U*h*.44,tip,h*.024,"6a5238")
		b.add(tip,Vector3(.53,.39,.44)*h,MOSS[j],"canopy",Basis(U,phi),false,"crown")

static func _palm(b:Kit,p:Vector3,h:float)->void:
	var top:=p+U*h+Vector3.RIGHT*.36
	b.pipe(p,top,.42,"8b6947","stone","t")
	for j in 13:
		var phi:=j*2.407
		var d:=Vector3(cos(phi),0,sin(phi))
		var l:=b.rng.randf_range(2.95,4.3)
		var r:=Basis.looking_at(-d,U)*Basis(Vector3.RIGHT,b.rng.randf_range(-.45,.24))
		b.add(top+r.z*l*.5,Vector3(.88,l,l),MOSS[(j+1)%6],"frond",r,false,"frond")

static func _fan(b:Kit,p:Vector3,r:float)->void:
	for j in 24:
		var phi:=TAU*j/24.
		var other:=phi+TAU/24.
		b.pipe(p+Vector3(cos(phi),sin(phi),0)*r,p+Vector3(cos(other),sin(other),0)*r,.23,COLOR)
	b.add(p,Vector3(1.25,1.25,.79),BRONZE,"alloy",Basis.IDENTITY,false,"crown")
	b.add(p,Vector3.ONE*r,COLOR,"blades",Basis.IDENTITY,false,"wheel")
	b.pipe(p+Vector3.BACK*.26,p+Vector3.BACK*.59,.68,COLOR)
	for j in 4:
		var ang:=(j+.5)*PI*.5
		var edge:=Vector3(cos(ang),sin(ang),0)*r
		b.pipe(p+Vector3.BACK*.57,p+Vector3.BACK*.57+edge,.092,COLOR)
	# The motor grille sits in front of the swept, shader-driven blades.
	b.pipe(p+Vector3.BACK*.58,p+Vector3.BACK*.63,.49,BRONZE)

static func _tower(b:Kit,p:Vector3)->void:
	b.pipe(p-U*10,p+U*21,.42,COLOR)
	for i in 4:
		var y:=5.+i*4.5
		var q:=p+U*y
		b.add(q,Vector3(8.-i,.52,8.-i),BRONZE,"alloy",Basis.IDENTITY,false,"o")
		b.add(q+U*.6,Vector3(7.6-i,1.14,7.6-i),MOSS[i],"plant",Basis.IDENTITY,false,"o")
		for j in 12:
			var phi:=TAU*j/12.
			var d:=Vector3(cos(phi),0,sin(phi))
			b.add(q+d*(3.4-i*.5)+U*1.25,Vector3(.95,1.45,.92),MOSS[(j+i)%6],"plant",Basis.IDENTITY,false,"crown")
	b.add(p+U*22.,Vector3(2.,2.,2.),"bce1c2","glass",Basis.IDENTITY,false,"crown")

static func _weather(b:Kit,p:Vector3) -> void:
	b.add(p+U*1.5,Vector3(7.,3.,2.),COLOR,"alloy",Basis.IDENTITY,true)
	b.add(p+U*2.,Vector3(6.6,1.4,2.2),"acd8ce","glass")
	b.add(p+U*3.05,Vector3(7.6,.21,2.6),"e2dfbc","alloy")
	b.pipe(p+U*3.,p+U*10.,.17,IVORY)
	b.pipe(p+U*10.,p+U*10.+Vector3.RIGHT*3.,.16,BRONZE)
	b.add(p+U*10.+Vector3.RIGHT*3.,Vector3(1.7,1.7,1.7),"9bfcbe","accent",Basis.IDENTITY,false,"crown")
	b.plaque(p+U*2.1+Vector3.BACK*1.19,"METEO 07",Vector3.BACK,.41)


static func _localize_batches(b:Kit)->void:
	# A single conservatory spanning 300 m caused every twig to be submitted
	# to every shadow cascade. Tile only the heavy batches; keep trim combined.
	for key:String in ["alloy:o","canopy:crown","frond:frond"]:
		var regions:={}
		for entry:Array in b.batches[key]:
			var p:Vector3=entry[0].origin
			var region:=Vector2i(clampi(floori((p.x+80.)/73.),0,2),clampi(floori((40.-p.z)/72.),0,3))
			if not regions.has(region): regions[region]=[]
			regions[region].append(entry)
		b.batches.erase(key)
		var kind:=key.get_slice(":",0)
		var mesh:=key.get_slice(":",1)
		# The tube ends meet at nodes along the lattices, so their inner caps
		# are hidden. Keep the thicker terminals and open planter rims capped.
		if mesh=="o":
			var caps:Array=[]
			for group:Array in regions.values():
				for index in range(group.size()-1,-1,-1):
					var t:Transform3D=group[index][0]
					if t.basis.x.length()>.265:
						caps.append(group.pop_at(index))
			b.batches["alloy:o"]=caps
			mesh="tube"
		var i:=0
		for values:Array in regions.values():
			var tag:=kind+mesh+str(i)
			b.mat[tag]=b.mat[kind]
			b.batches[tag+":"+mesh]=values
			i+=1
