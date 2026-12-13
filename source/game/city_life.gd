extends Node3D
## V5 • City field dressing / 山海线
## This section has no collision, ray queries or global random calls. It
## mounts trim only on existing equipment or outside the original routes.
## One opaque and one cutout draw at most per visible near-detail cell.
const PRINTS = preload("res://assets/city-prints.png")
const GRIT = preload("res://assets/materials/concrete_floor_02_diff.jpg")
const PLATE_SHADER = preload("res://game/city_prints.gdshader")
const METAL_SHADER = preload("res://game/city_metal.gdshader")
const ACCENTS := ["eeb667", "518d9c", "bb4e32", "cd8c38", "499481"]
const INK := "192a34"
const GRAY := "59686b"
const LIGHT := "cccfbf"
const GOLD := "e9a146"
const JADE := "439488"
const LAMP := "ffc994"
const JADE_LAMP := "79efe2"
const GLAZE := "193545"
const FLOOR := -27.0
const PITCH := 21.4
const HUB := Vector3(52.0,52.0,-231.8)
const RIM := 44.0
const SPOKES := 32
const WEST := Vector3(-248.0,45.0,-9.0)
const EAST := Vector3(248.0,45.0,-118.0)
const COMMUTE := 81.0
const SPAN_DEPTH := 15.0
const HALF_WIDTH := 3.55

var _box := BoxMesh.new()
var _quad := QuadMesh.new()
var _ink := ShaderMaterial.new()
var _metal := ShaderMaterial.new()
var _near:Dictionary = {}
var _cell := Vector2i.ZERO
var _district := 0
var _lot := 0
var _series := 0
var _anchors: Array[Node3D] = []
var _wheel := Node3D.new()
var _cars: Array[Node3D] = []
var _clock := 0.0
var _enabled := true
var _lift_angle := 0.0

func _init() -> void:
	name = "NorthBankSkylift"
	_ink.shader = PLATE_SHADER
	_ink.set_shader_parameter("prints",PRINTS)
	_ink.set_shader_parameter("grit",GRIT)
	_metal.shader = METAL_SHADER
	_wheel.name = "NorthBankObservationWheel"

func set_wetness(value:float) -> void:
	_ink.set_shader_parameter("wetness",value)

func set_active(enabled:bool) -> void:
	_enabled = enabled
	visible = enabled
	set_process(enabled and is_visible_in_tree())

func _notification(what:int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		set_process(_enabled and is_visible_in_tree())

func _queue(kind:int, at:Vector3, dim:Vector3, basis:Basis, tint:Color, data:Color) -> void:
	var key:=Vector3i(_cell.x,_cell.y,kind)
	if not _near.has(key): _near[key]=[]
	_near[key].append([Transform3D(basis.scaled_local(dim),at),tint,data])

func _piece(at:Vector3,dim:Vector3,colour:String,basis:=Basis.IDENTITY,
		light:=0.,glaze:=.26) -> void:
	_queue(0,at,dim,basis,Color(colour),Color(light,glaze,0,1))

func _beam(a:Vector3,b:Vector3,w:float,h:float,c:String,light:=0.) -> void:
	var d:=b-a
	var vertical:=absf(d.normalized().y)>.979
	var rot:=Basis.looking_at(d,Vector3.FORWARD if vertical else Vector3.UP)
	_piece((a+b)*.5,Vector3(w,h,d.length()),c,rot,light)

func _print(id:int,at:Vector3,w:float,h:float,orientation:=Basis.IDENTITY,light:=0.) -> void:
	_queue(1,at,Vector3(w,h,1.),orientation,Color.WHITE,Color(id,light,0,1))

func _paint(id:int,at:Vector3,w:float,h:float,yaw:=0.) -> void:
	_print(id,at+Vector3.UP*.009,w,h,Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-PI*.5))

func _flush(target:Node3D,cull:=true) -> void:
	for key:Vector3i in _near:
		var group:Array=_near[key]
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=_box if key.z==0 else _quad
		mesh.use_colors=true
		mesh.use_custom_data=true
		mesh.instance_count=group.size()
		var local:AABB=mesh.mesh.get_aabb()
		var bounds:AABB=group[0][0]*local
		for i in group.size():
			var entry:Array=group[i]
			mesh.set_instance_transform(i,entry[0])
			mesh.set_instance_color(i,entry[1])
			mesh.set_instance_custom_data(i,entry[2])
			bounds=bounds.merge(entry[0]*local)
		mesh.custom_aabb=bounds.grow(.17)
		var node:=MultiMeshInstance3D.new()
		node.name="Studio_%d_%d_%d"%[key.x,key.y,key.z]
		node.multimesh=mesh
		node.material_override=_metal if key.z==0 else _ink
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if cull:
			node.visibility_range_end=bounds.size.length()*.5+63.
			node.visibility_range_end_margin=9.
		target.add_child(node)
	_near.clear()

# Near roof details. Each atlas plate is keyed to a specific district,
# represented in Chinese and English, not random placeholder lettering.
func begin_block(k:Vector2i,p:Vector3,sz:Vector2,district:int,ix:int) -> void:
	_cell=Vector2i(floori((k.x+10)/4.),floori((k.y+10)/4.))
	_district=district
	_lot=posmod(k.x*29+k.y*17+k.x*k.y*5,109)
	_series=posmod(k.x*41-k.y*11,13)
	var angle:=float(_lot%4)*PI*.5
	var axis:=Basis(Vector3.UP,angle)
	var side:=sz.y*.5 if _lot%2==0 else sz.x*.5
	if ix==0:
		_paint(10,p+Vector3(0,0,3.59),2.51,.97)
		_paint(12,p+Vector3(4.,0,2.35),2.12,.83)
		_paint(12,p+Vector3(-3.74,0,-.36),2.04,.79)
		_paint(31,p+Vector3(4.4,0,-2.81),1.86,.50)
		# Wall mural is mounted below the existing teaching text.
		_print(11,p+Vector3(-6.526,.969,-1.4),10.94,1.39,Basis(Vector3.UP,PI*.5),.12)
		_print(13,p+Vector3(-6.524,3.386,-1.4),4.02,.681,Basis(Vector3.UP,PI*.5),.11)
		# Narrow reflective edge trims, not extra platforms or route cues.
		for sg in [-1.,1.]:
			var mark:=p+Vector3(1.45*sg,.016,3.64)
			_piece(mark,Vector3(.052,.006,1.1),LIGHT)
			_piece(p+Vector3(4.4+sg*1.12,.84,-3.627),Vector3(.14,.094,.011),LAMP,Basis.IDENTITY,.65)
		return
	if ix==14:
		_paint(26,p+Vector3(0,0,6.87),3.53,1.14)
		return
	if ix==1:
		_paint(5,p+Vector3(3.9,0,1.8),3.02,1.41)
	if _series in [1,3,7,8] and ix!=1:
		_paint(5+district,p+axis*Vector3(3.95,0,2.22),3.21,1.59,angle)
	if _series%3!=0:
		_paint(24,p+axis*Vector3(3.16,0,side-1.25),1.16,.77,angle)
	# Rooftop utility cabinets and brackets are bolted just below the cornice.
	if _lot%3==0:
		var point:=p+axis*Vector3(-4.2,-.816,side+.061)
		_piece(point,Vector3(2.31,.71,.09),INK,axis)
		_print(19,point+axis.z*.061,2.27,.70,axis)
		for x in [-.93,.93]:
			_piece(point+axis*Vector3(x,-.20,.026),Vector3(.092,.42,.085),LIGHT,axis)
	# There is one accessible roof number plate near the parapet on exposed
	# corners, never standing in the open lanes between roofs.
	if _lot%5==1:
		var corner:=p+axis*Vector3(-sz.x*.5+1.6,-.835,side+.105)
		_piece(corner,Vector3(1.71,.72,.086),INK,axis)
		_print(district,corner+axis.z*.057,1.68,.71,axis,.28)
	if _district==2 and _lot%2==0:
		_paint(31,p+axis*Vector3(-2.98,0,side-1.12),2.59,.7,angle)

func hurdle(p:Vector3,h:float,w:float) -> void:
	# Bare concrete gets rubber corner guards, toe kick, reflector and hardware.
	for side in [-1.,1.]:
		var anchor:=p+Vector3(side*(w*.5-.068),h*.5,0)
		_piece(anchor,Vector3(.115,h,.539),INK)
		for y in [.13,.81]:
			_piece(anchor+Vector3(0,(y-.5)*h,0),Vector3(.074,.066,.551),LIGHT)
		_piece(anchor+Vector3(0,.43*h,0),Vector3(.116,.06,.551),GOLD,Basis.IDENTITY,.12)
	_piece(p+Vector3(0,.069,0),Vector3(w-.16,.113,.532),GRAY)
	_print(25,p+Vector3(0,h+.058,0),w-.07,.47,Basis(Vector3.RIGHT,-PI*.5))

func compressor(p:Vector3,s:float) -> void:
	# The fan graphic sits between the old axial intake and its protective cage.
	var top:=p+Vector3(-.26*s,1.22*s+.216,.02*s)
	_print(18,top,1.086*s,1.086*s,Basis(Vector3.RIGHT,-PI*.5))
	_print(19,p+Vector3(-1.036,.757,0)*s,1.35*s,.82*s,Basis(Vector3.UP,-PI*.5))
	_print(16,p+Vector3(.63,1.08,-.87)*s,.47*s,.212*s,Basis(Vector3.UP,PI))
	# External condenser lines loop back into the footprint, never across a lane.
	for j in [0,1]:
		var start:=p+Vector3(1.053,.65,-.4-.127*j)*s
		_piece(start,Vector3(.057,.95,.048)*s,"97583c" if j else INK)
		_piece(start+Vector3(0,.308,0)*s,Vector3(.074,.096,.074)*s,LIGHT)

func utility(p:Vector3) -> void:
	var side:=Basis(Vector3.UP,PI*.5)
	_print(_district,p+Vector3(1.759,1.536,-.022),2.45,1.10,side,.21)
	_print(16,p+Vector3(-.65,1.47,1.777),.614,.307)
	_print(17,p+Vector3(.82,.797,1.697),.81,.387)
	_print(19,p+Vector3(-.702,1.57,-1.687),1.48,.75,Basis(Vector3.UP,PI))
	var origin:=p+Vector3(1.14,0,-1.694)
	_piece(origin+Vector3.UP*1.23,Vector3(.135,2.46,.125),GRAY)
	for y in [.31,1.15,2.03]:
		_piece(origin+Vector3.UP*y,Vector3(.16,.077,.16),LIGHT)
	_piece(p+Vector3(0.,2.45,0),Vector3(3.55,.133,3.42),ACCENTS[_district])
	_paint(24,p+Vector3(.64,2.57,-.51),1.22,.78)
	if _district==4:
		_print(21,p+Vector3(.83,2.04,1.817),1.91,.91)

func freight(p:Vector3,s:float,coat:String) -> void:
	# Painted logos on both long faces, plus an end placard and corner casts.
	var id:=14 if coat=="oxide" else 15
	for sg in [-1.,1.]:
		var rot:=Basis(Vector3.UP,PI if sg<0. else 0.)
		_print(id,p+Vector3(-.30,1.14,sg*1.209)*s,2.57*s,1.16*s,rot,.08)
		for x in [-2.028,2.028]:
			_piece(p+Vector3(x,1.048,sg*1.138)*s,Vector3(.102,1.92,.118)*s,GRAY)
	_print(30,p+Vector3(-2.08,1.32,0)*s,1.18*s,.586*s,Basis(Vector3.UP,-PI*.5))
	_print(16,p+Vector3(2.115,1.49,.255)*s,.42*s,.204*s,Basis(Vector3.UP,PI*.5))
	_paint(31,p+Vector3(0,2.06,.765)*s,3.66*s,.37*s)

func tank(p:Vector3) -> void:
	# Slim sight glass, with marks and a splash of safety colour.
	var point:=p+Vector3(-1.292,2.225,0.)
	_piece(point,Vector3(.073,2.10,.204),INK)
	_piece(point+Vector3.LEFT*.042,Vector3(.023,2.07,.14),LIGHT)
	_piece(point+Vector3(-.059,-.302,0),Vector3(.019,1.44,.094),JADE)
	for i in 8:
		_piece(point+Vector3(-.076,i*.251-.87,.044),Vector3(.017,.031,.12),INK)
	_piece(p+Vector3(1.29,1.45,.2),Vector3(.127,2.89,.127),"9e553f")
	_piece(p+Vector3(1.26,2.85,.2),Vector3(.24,.1,.1),GRAY)

func planter(p:Vector3,type:int) -> void:
	if type==0:
		for i in range(4):
			var basis:=Basis(Vector3.UP,i*PI*.5)
			var yaw:=.079*(i%2)-.039
			var spot:=p+basis*Vector3(0,.936,.907 if i%2==0 else .965)
			_print(22+(_lot+i)%2,spot,1.91,.52,basis*Basis(Vector3.RIGHT,yaw))
		_paint(28+(_lot%2),p+Vector3(.24,0,1.65),3.35,1.13,float(_series-4)*.09)
		if _district==4:
			_print(21,p+Vector3(0,.45,1.092),2.08,.48)
	elif type==1:
		for sg in [-1.,1.]:
			for dx in [-.56,.56]:
				_print(22+(_lot%2),p+Vector3(sg*1.1+dx,.84,0),2.93,.62,Basis(Vector3.UP,PI*.5))
	else:
		for sg in [-1.,1.]:
			_print(21,p+Vector3(1.66*sg,2.066,0),3.28,1.04,Basis(Vector3.UP,sg*PI*.5))
		_paint(29,p+Vector3(.2,0,1.16),3.56,1.48)

func greenhouse(p:Vector3) -> void:
	for side in [-1.,1.]:
		for row in [.602,1.586]:
			_print(20,p+Vector3(0,row,1.744*side),3.79,.922,Basis(Vector3.UP,PI if side<0 else 0.),.12)
		var rot:=Basis(Vector3.UP,PI*.5*side)
		_print(20,p+Vector3(1.908*side,1.057,0),3.41,1.98,rot,.10)
		_print(21,p+Vector3(1.922*side,1.669,0),3.42,.893,rot)
		for z in [-.916,0,.916]:
			_piece(p+Vector3(1.921*side,1.039,z),Vector3(.05,2.07,.055),LIGHT)

func finish() -> void:
	_flush(self)
	_cell=Vector2i.ZERO
	_build_wheel()
	_build_lift()
	_update_rides()

func _build_wheel() -> void:
	# Edge of the North Bank. The deck is separated from the last playable
	# rooftop; its rear stops short of the first row of procedural towers.
	var base:=Node3D.new()
	base.name="NorthBankPier"
	base.position=HUB
	add_child(base)
	for s in [-1.,1.]:
		for x in [-1.,1.]:
			var foot:=Vector3(18.*x,-51.,4.09*s)
			var pin:=Vector3(0,0,3.11*s)
			_beam(foot,pin,1.08,1.67,LIGHT)
			_beam(foot+Vector3(0,0,.62*s),pin+Vector3(0,0,.62*s),.53,.58,"b2553c")
			_piece(foot+Vector3.DOWN*14.,Vector3(2.33,28.,1.21),GRAY)
			for j in 5:
				var q:=foot.lerp(pin,j*.17)
				_piece(q+Vector3(0,0,.68*s),Vector3(1.19,.42,.28),LAMP,Basis.IDENTITY,1.31)
		_piece(Vector3(0,-49.,s*3.88),Vector3(42.,3.94,1.09),GLAZE)
		_piece(Vector3(0,-46.91,s*3.88),Vector3(42.,.26,1.11),LAMP,Basis.IDENTITY,.88)
		_piece(Vector3(0,-54.,s*3.88),Vector3(42.,7.2,1.09),GRAY)
		_piece(Vector3(0,-56.,s*3.88),Vector3(42.17,.68,1.34),JADE_LAMP,Basis.IDENTITY,.69)
		for j in 19:
			_piece(Vector3(j*2.11-19.,-49.,s*4.41),Vector3(.15,3.9,.21),LIGHT)
	# Two careening A-frames on each side carry one steel axle.
	_piece(Vector3.ZERO,Vector3(4.,4.,7.4),INK)
	_piece(Vector3(0,-52.,0),Vector3(44.,2.1,9.23),GRAY)
	for j in 16:
		var a:=TAU*j/16.
		_piece(Vector3(2.11*cos(a),2.11*sin(a),3.87),Vector3(.42,.868,.20),GOLD,Basis(Vector3.BACK,a),1.54)
	_flush(base,false)
	base.add_child(_wheel)
	# Each segment bridges two real suspension points. Both outer rings,
	# lattice braces, tension cables and hub rotate in a single draw.
	for j in SPOKES:
		var a:=TAU*j/SPOKES
		var b:=TAU*(j+1)/SPOKES
		var mid:=(a+b)*.5
		var axis:=Vector3(cos(a),sin(a),0)
		var next:=Vector3(cos(b),sin(b),0)
		var half:=Vector3(cos(mid),sin(mid),0)
		for sg in [-1.,1.]:
			var side:=Vector3(0,0,sg*1.63)
			var near:=axis*RIM+side
			var far:=next*RIM+side
			var loop:=half*(RIM-2.89)+side
			var light:=LAMP if j%4!=0 else JADE_LAMP
			_beam(near,far,.51,.56,GRAY)
			_beam(near+side*.20,far+side*.20,.21,.21,light,1.44)
			_beam(axis*(RIM-2.89)+side,next*(RIM-2.89)+side,.31,.34,"bb6135")
			_beam(near,loop,.20,.23,LIGHT)
			_beam(loop,far,.20,.23,LIGHT)
			var hub:=half*3.95+side*.63
			_beam(near,hub,.127,.127,INK)
			_beam(loop,hub,.123,.123,LIGHT)
			_beam(axis*4.+side*.63,next*4.+side*.63,.50,.51,light,1.03)
		_beam(axis*RIM+Vector3.FORWARD*1.82,axis*RIM+Vector3.BACK*1.82,.43,.44,INK)
	_flush(_wheel,false)
	# The gondolas orbit but stay level. The GPU translates their individual
	# subparts by a shared rotating offset, retaining one instanced draw.
	var pods:=Node3D.new()
	pods.name="SuspendedCabins"
	base.add_child(pods)
	for j in SPOKES:
		var a:=TAU*j/SPOKES
		var axle:=Vector3(cos(a)*RIM,sin(a)*RIM,0)
		var paint:=["ba533a","dd9d3b","317b86","db7848"][j%4] as String
		var first:int=0 if _near.is_empty() else _near[Vector3i.ZERO].size()
		_piece(axle+Vector3.DOWN*.39,Vector3(.34,.75,.34),INK)
		_piece(axle+Vector3.DOWN*1.79,Vector3(2.97,1.87,2.43),GLAZE,Basis.IDENTITY,0.,.84)
		_piece(axle+Vector3.DOWN*2.688,Vector3(3.18,.76,2.52),paint)
		_piece(axle+Vector3.DOWN*.856,Vector3(3.18,.38,2.51),LIGHT)
		for x in [-1.,0.,1.]:
			_piece(axle+Vector3(x*1.38,-1.628,1.222),Vector3(.16,1.32,.085),paint)
		_piece(axle+Vector3(0,-2.44,1.268),Vector3(2.90,.14,.05),LAMP,Basis.IDENTITY,1.1)
		var bins:Array=_near[Vector3i.ZERO]
		for k in range(first,bins.size()):
			var cfg:Color=bins[k][2]
			cfg.b=axle.x
			cfg.a=axle.y
			bins[k][2]=cfg
	_flush(pods,false)
	var pod_layer:=pods.get_child(0) as MultiMeshInstance3D
	pod_layer.multimesh.custom_aabb=AABB(Vector3(-50,-50,-4),Vector3(100,100,8))
	_ride_metal.shader=METAL_SHADER
	_ride_metal.set_shader_parameter("wheel",true)
	pod_layer.material_override=_ride_metal

func _path(v:float,side:float) -> Vector3:
	var point:=WEST.lerp(EAST,v)
	point.y-=4.*SPAN_DEPTH*v*(1.-v)
	point+=Basis(Vector3.UP,_lift_angle).z*side*HALF_WIDTH
	return point

func _build_lift() -> void:
	var path:=Node3D.new()
	path.name="GardensQuayAerialTram"
	add_child(path)
	_lift_angle=atan2(WEST.z-EAST.z,EAST.x-WEST.x)
	var rot:=Basis(Vector3.UP,_lift_angle)
	# Distant pylons and covered terminals are placed beyond the outer
	# parapet. No supports or wires cross the playable head space.
	for s in [-1.,1.]:
		var station:=WEST if s<0 else EAST
		var coat:=JADE if s<0 else "be5138"
		_piece(station+Vector3.DOWN*6.0,Vector3(17.,2.24,15.),GRAY,rot)
		_piece(station+Vector3.UP*1.05,Vector3(17.,1.7,15.),coat,rot)
		_piece(station+Vector3.UP*.084,Vector3(17.14,.26,15.13),LAMP,rot,.93)
		_piece(station+rot*Vector3(s*6.3,-2.56,0),Vector3(4.41,5.13,14.85),GLAZE,rot)
		_piece(station+Vector3.DOWN*9.78,Vector3(16.6,5.5,14.75),GLAZE,rot)
		_piece(station+Vector3.DOWN*12.55,Vector3(16.9,.28,14.91),JADE_LAMP,rot,.86)
		# Full-height steel shaft down to the street.
		var shaft_h:=station.y-12.76-FLOOR
		_piece(station+Vector3.DOWN*(12.76+shaft_h*.5),Vector3(12.46,shaft_h,10.4),GRAY,rot)
		for z in [-1.,1.]:
			for i in 8:
				_piece(station+rot*Vector3(i*2.18-7.63,-9.79,z*7.42),Vector3(.21,5.56,.22),LIGHT,rot)
			_piece(station+rot*Vector3(0,-2.4,z*6.95),Vector3(16.84,4.91,.69),GLAZE,rot)
			for x in [-1.,1.]:
				_piece(station+rot*Vector3(7.75*x,-2.46,z*7.08),Vector3(.67,5.,.73),LIGHT,rot)
				_piece(station+rot*Vector3(5.53*x,-40.,z*5.31),Vector3(.64,59.,.38),coat,rot)
		var face:=rot*Basis(Vector3.UP,-s*PI*.5)
		_print(27,station-rot.x*8.39*s+Vector3.DOWN*9.8,10.18,4.86,face,.41)
		for j in 48:
			var start:=_path(j/48.,s)
			var stop:=_path((j+1)/48.,s)
			_beam(start,stop,.092,.102,INK)
			_beam(start+Vector3.UP*.46,stop+Vector3.UP*.46,.069,.074,INK)
			if j%6==3:
				_piece(start+Vector3.UP*.225,Vector3(.48,.52,.48),"d05a3a",rot,.21)
	_flush(path,false)
	for i in 2:
		var car:=Node3D.new()
		car.name="UpperCabin" if i==0 else "LowerCabin"
		path.add_child(car)
		_cars.append(car)
		var coat:="c7502d" if i==0 else JADE
		_piece(Vector3(0,.142,0),Vector3(2.84,.47,.54),INK)
		_piece(Vector3(0,-.70,0),Vector3(.41,1.42,.38),GRAY)
		for s in [-1.,1.]:
			_beam(Vector3(0,-.55,0),Vector3(s*1.64,-1.49,0),.143,.143,GRAY)
		_piece(Vector3(0,-1.529,0),Vector3(6.45,.28,2.65),LIGHT)
		_piece(Vector3(0,-2.88,0),Vector3(6.08,2.42,2.42),GLAZE,Basis.IDENTITY,.06,.84)
		_piece(Vector3(0,-3.77,0),Vector3(6.31,.975,2.56),coat)
		_piece(Vector3(0,-3.27,0),Vector3(6.32,.11,2.58),LAMP,Basis.IDENTITY,.94)
		_piece(Vector3(0,-4.27,0),Vector3(6.24,.16,2.54),INK)
		for s in [-1.,1.]:
			_piece(Vector3(0,-1.76,s*1.215),Vector3(6.21,.16,.095),LAMP,Basis.IDENTITY,.56)
			for j in 6:
				_piece(Vector3(-3.02+j*1.208,-2.46,s*1.224),Vector3(.104,1.624,.154),coat)
			_piece(Vector3(3.09*s,-2.55,0),Vector3(.12,1.59,.116),INK)
			_piece(Vector3(3.172*s,-3.68,0),Vector3(.049,.19,1.84),LAMP,Basis.IDENTITY,1.17)
			_print(13,Vector3(0,-3.76,1.3*s),2.04,.72,Basis(Vector3.UP,0. if s>0. else PI))
		_flush(car,false)

var _ride_metal:=ShaderMaterial.new()
func _update_rides() -> void:
	var theta:=_clock*TAU/149.
	_wheel.rotation.z=theta
	_ride_metal.set_shader_parameter("spin",Vector2(cos(theta),sin(theta)))
	# Reversible cable tram: decelerate into the bay, dwell for loading, return.
	var trip:=fposmod(_clock+38.7,COMMUTE*2.)
	var u:=clampf(minf(trip,2.*COMMUTE-trip)/(COMMUTE-7.),0.,1.)
	var f:=(1.-cos(PI*u))*.5
	for i in _cars.size():
		var side:=float(i*2-1)
		var car:=_cars[i]
		car.position=_path(f if i==0 else 1.-f,side)
		car.basis=Basis(Vector3.UP,_lift_angle)*Basis(Vector3.RIGHT,.024*sin(_clock*1.48+side)*sin(PI*u))

func _process(delta:float) -> void:
	_clock=fposmod(_clock+delta,149.*COMMUTE*2.)
	_update_rides()
