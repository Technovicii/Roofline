extends RefCounted
## 云端信标 / Chapter V. The ridge doubles back above its own approach.
## Coordinates are feet at the centre of each landing, NOT meter-high path markers.
## Every jump has a solid takeoff, a recognisable landing and a standing restart.
const PATH := [
	Vector3(0,0,0), Vector3(0,.65,-16), Vector3(0,1.40,-32),
	Vector3(17,2.0,-32), Vector3(35,7.5,-32), Vector3(35,8.1,-48),
	Vector3(35,9.0,-64), Vector3(35,10.0,-82), Vector3(18,11.0,-82),
	Vector3(0,11,-82), Vector3(-17,13,-82), Vector3(-36,18,-82),
	Vector3(-36,18.65,-64), Vector3(-42,19.45,-47), Vector3(-36,20.25,-30),
	Vector3(-36,26.30,-12), Vector3(-19,27.1,-12), Vector3(-1,28.0,-12),
	Vector3(-1,28.7,-28), Vector3(-1,29.55,-45), Vector3(-1,30.45,-62),
	Vector3(-1,30.45,-76)]
const EXTENTS := [
	Vector2(7,6.75),Vector2(4.6,6.05),Vector2(6.45,6.05),
	Vector2(6.35,4.1),Vector2(6.5,6.3),Vector2(3.3,5.55),
	Vector2(3.4,6.2),Vector2(6.75,7.05),Vector2(5.7,4.3),
	Vector2(6.5,4.25),Vector2(6.6,4.4),Vector2(6.4,6.45),
	Vector2(5.5,6.55),Vector2(5.2,6.7),Vector2(5.5,6.3),
	Vector2(6.5,6.45),Vector2(6.10,3.35),Vector2(7.3,6.55),
	Vector2(3.1,5.5),Vector2(3.45,6.55),Vector2(5,6.2),Vector2(7.3,7.85)]
const GATE_INDEX := [2,4,6,7,9,11,14,15,17,21]
const NAMES := ["冰脊入口","转换坡道","测风台","北侧桁架","检修廊","继电器","东风轨","霜架","天顶通道","天线阵"]
const HINTS := [
	"沿橙色箭头冲刺，在黄线前起跳。",
	"向右跃过断桥，沿双灯坡道向上。",
	"连续两跳，第二块平台别急着转向。",
	"对准北侧平台，冲刺到边沿再跳。",
	"左转后跨过断面，在检修门前按住 Ctrl 滑过。",
	"走近高台按住 E，挂住后按空格攀上。",
	"先向右前方的外侧平台借道，再向左跳回主线。",
	"沿灯带向上，别跳下斜坡。",
	"向左转，沿着空中钢梁连续冲刺。",
	"左转对准信标，保持冲刺，连续三跳后穿过圆环。"]
const U := Vector3.UP
const CACHE := [Vector3(12,.85,-16),Vector3(-52,18.85,-64),Vector3(11,29.9,-45)]
const DEG := PI/180.
const STEPS := {3:true,8:true,9:true,10:true,14:true,20:true}

var anchor:Node3D
var world_body:StaticBody3D
var materials := {}
var mesh_pool := {}
var buckets := {}
var rng := RandomNumberGenerator.new()

class Rotation extends Node3D:
	var rpm := .4
	var axis := Vector3.FORWARD
	func _process(dt:float) -> void:
		rotate_object_local(axis,dt*rpm)

class Ferry extends AnimatableBody3D:
	## Optional shortcut. The outside two-leap route remains open at EVERY phase.
	var time := 0.
	func _physics_process(dt:float) -> void:
		time += dt
		var t := (.5-.5*cos(time*1.27))
		position = Vector3(-33.6,18.65+1.6*t,-54.7+t*15.25)

static func build(stage:Node3D) -> Dictionary:
	var maker = new()
	return maker._construct(stage)

func _construct(stage:Node3D) -> Dictionary:
	anchor=stage
	rng.seed=952047
	world_body=StaticBody3D.new()
	world_body.name="SummitWalkways"
	anchor.add_child(world_body)
	_init_materials()
	_landscape()
	var route:Array[Vector3]=[]
	var gates:Array[Vector3]=[]
	var secrets:Array[Vector3]=[]
	var names:Array[String]=[]
	var hints:Array[String]=[]
	for i in PATH.size():
		route.append(PATH[i]+U*.1)
		_platform(i)
		if GATE_INDEX.has(i):
			gates.append(route[-1])
		if i+1<PATH.size():
			_leg(i)
	for i in CACHE.size():
		_cache(i)
		secrets.append(CACHE[i]+U*.1)
	_aperture()
	_station()
	_transit()
	_flush()
	preload("res://game/campaign/rift_surfaces.gd").install(stage, materials, "summit")
	names.assign(NAMES)
	hints.assign(HINTS)
	return {"spawn":route[0],"look":Vector3.FORWARD,"gates":gates,"route":route,
		"secrets":secrets,"death_y":-7.0,"gate_names":names,"hints":hints}

func _init_materials() -> void:
	for desc in [
		["frame","405269",.59,.37],["black","152539",.72,.22],["shadow","091829",.69,.05],
		["snow","e2f0f5",.68,.05],["shell","d1d8db",.36,.42],["glacier","839eaa",.52,.22],
		["wrapper","869498",.53,.28],["rescue","df4925",.48,.15],
		["signal","ffc25b",.5,.25,1.1],["ice","7ff4eb",.45,.2,1.08],
		["lamp","ecffff",.35,.25,2.1],["alert","ff5b32",.26,.13,1.35],
		["wire","1b2734",.53,.6],["rivet","b6c5d2",.54,.6],
		["blue","16364d",.34,.39],["bronze","c06c37",.56,.54],["ink","13384b",.54,.03],
		["window","3a5e72",.13,.63],["beam","ec8e27",.54,.15],
	]:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(desc[1])
		m.roughness=desc[2]
		m.metallic=desc[3]
		if desc.size()>4:
			m.emission_enabled=true
			m.emission=m.albedo_color
			m.emission_energy_multiplier=desc[4]
		materials[desc[0]]=m
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
uniform sampler2D detail : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 local;
void vertex() {local = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float line(float t,float f){return 1.-smoothstep(.013,.013+min(.06,fwidth(t)),abs(fract(t/f)-.5));}
float hash(vec2 p){return fract(sin(dot(p,vec2(45.96,71.03)))*16402.05);}
void fragment(){
	vec2 p=local.xz;
	float n=hash(floor(p*77.0));
	float seam=max(line(p.x,1.75),line(p.y,1.55));
	float wet=sin(local.x*1.85+sin(local.z*1.5))+sin(local.z*1.0);
	float d=length(VERTEX);
	float grain=mix(.035,.001,smoothstep(4.0,18.0,d));
	vec3 base=mix(vec3(.23,.271,.305),vec3(.31,.34,.38),.5+wet*.25);
	float texture_value=texture(detail,p*.20).r;
	ALBEDO=base*(1.0-.18*seam)*(.71+.79*texture_value)+(n-.5)*grain;
	METALLIC=.27;ROUGHNESS=.54+n*.08;
}
"""
	mat.set_shader_parameter("detail",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	materials["deck"]=mat
	mesh_pool["b"]=BoxMesh.new()
	var cylinder:=CylinderMesh.new()
	cylinder.radial_segments=24
	cylinder.rings=0
	cylinder.top_radius=.5
	cylinder.bottom_radius=.5
	cylinder.height=1.
	mesh_pool["c"]=cylinder
	var sphere:=SphereMesh.new()
	sphere.radial_segments=20
	sphere.rings=11
	sphere.radius=.5
	sphere.height=1
	mesh_pool["s"]=sphere

func _part(p:Vector3,s:Vector3,mat:String,rot:=Basis.IDENTITY,kind:="b",shadows:=true) -> void:
	var key:=mat+"|"+kind+("|1" if shadows else "|0")
	if not buckets.has(key): buckets[key]=[]
	buckets[key].append(Transform3D(rot.scaled_local(s),p))

func _collision(p:Vector3,s:Vector3,rot:=Basis.IDENTITY) -> void:
	var c:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=s
	c.shape=b
	c.transform=Transform3D(rot,p)
	world_body.add_child(c)

func _box(p:Vector3,s:Vector3,mat:String,solid:=false,rot:=Basis.IDENTITY,shadow:=true) -> void:
	_part(p,s,mat,rot,"b",shadow)
	if solid: _collision(p,s,rot)

func _rod(a:Vector3,b:Vector3,r:float,mat:String,shadow:=true) -> void:
	var axis:=b-a
	if axis.length()<.01: return
	var scale:=Vector3(r,r,axis.length()+.001)
	var up:=Vector3.RIGHT if absf(axis.normalized().y)>.98 else U
	_part((a+b)*.5,scale,mat,Basis.looking_at(axis,up),"b",shadow)

func _cyl(p:Vector3,w:float,h:float,mat:String,rot:=Basis.IDENTITY) -> void:
	_part(p,Vector3(w,h,w),mat,rot,"c")

func _flush() -> void:
	for key:String in buckets:
		var spec:=key.split("|")
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh_pool[spec[1]]
		mm.instance_count=buckets[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,buckets[key][i])
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=materials[spec[0]]
		mi.name="Summit_"+spec[0]
		if spec[2]=="0": mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anchor.add_child(mi)

func _text(p:Vector3,d:Vector3,txt:String,size:float,clr:="f5f6ec") -> void:
	var t:=Label3D.new()
	t.font=preload("res://assets/ui-font.otf")
	t.text=txt
	t.modulate=Color(clr)
	t.font_size=72
	t.outline_size=0
	t.pixel_size=size/72.0
	t.double_sided=false
	t.position=p
	t.rotation.y=atan2(-d.x,-d.z)
	t.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.visibility_range_end=48.
	t.visibility_range_end_margin=6.
	t.no_depth_test=false
	anchor.add_child(t)

func _platform(i:int) -> void:
	var p:Vector3=PATH[i]
	var e:Vector2=EXTENTS[i]
	var wide:=Vector3(e.x*2.,.40,e.y*2.)
	var tone:="rescue" if i<8 else ("bronze" if i<15 else "shell")
	_box(p-U*.2,wide,"deck",true)
	_box(p-U*.55,wide+Vector3(-.02,0,-.02),tone)
	_box(p-U*1.05,wide+Vector3(-.35,.25,-.35),"blue")
	_box(p-U*1.55,wide+Vector3(-1.18,.24,-1.18),"black")
	# Deep pillars carry intermediate landings; avoid columns in the open lower route.
	if i<16 or i>=20:
		var end_y:= -21.0
		if i==19 or i==20 or i==21: end_y= -17.0
		var h:=p.y-end_y
		var w:=minf(e.x,e.y)*.8
		if i>=19:w*=.62
		_cyl(p-U*(h*.5+1.),w,h,"glacier")
		_cyl(p-U*2.05,w*1.40,.74,"frame")
		_cyl(p-U*2.85,w*1.35,.48,tone)
		for side:float in [-1.,1.]:
			for sx:float in [-1.,1.]:
				var sleeve:=Vector3(sx*(e.x-.8),0.,side*(e.y-.8))
				var foot:=Vector3(sx*w*.28,-6.,side*w*.28)
				_rod(p+sleeve-U*1.10,p+foot,.25,"frame")
				_rod(p+sleeve-U*.25,p+Vector3(sx*(e.x-.8),-.25,-side*(e.y-.8)),.09,"black")
	# Red/white corner bands read cleanly against the sky and dark rock.
	for sx:float in [-1.,1.]:
		for sz:float in [-1.,1.]:
			var c:=p+Vector3(sx*(e.x-.07),.012,sz*(e.y-.07))
			_box(c-Vector3(.78*sx,0,0),Vector3(1.5,.020,.11),"snow")
			_box(c-Vector3(0,0,.78*sz),Vector3(.11,.020,1.5),"snow")
			_box(c-U*.45,Vector3(.175,.82,.185),"shell")
			_box(c-U*.24,Vector3(.205,.20,.205),"ice")
			for k in 2:
				var q:=c-Vector3(.2+.34*k,0,.2)*Vector3(sx,0,sz)
				_cyl(q,.09,.03,"rivet")
	# Edge light under the rolled lower lip seen when jumping a gap.
	for side:float in [-1.,1.]:
		_box(p+Vector3(0,-.43,side*e.y),Vector3(e.x*1.55,.095,.045),"ice",false,Basis.IDENTITY,false)
		_box(p+Vector3(side*e.x,-.43,0),Vector3(.045,.095,e.y*1.55),"ice",false,Basis.IDENTITY,false)
		for k in [-.64,0.,.64]:
			_box(p+Vector3(e.x*float(k),-.9,e.y*side),Vector3(.18,1.03,.12),"glacier")
			_box(p+Vector3(e.x*side,-.9,e.y*float(k)),Vector3(.12,1.03,.18),"glacier")

func _leg(i:int) -> void:
	var a:Vector3=PATH[i]
	var b:Vector3=PATH[i+1]
	var d:=Vector3(b.x-a.x,0,b.z-a.z).normalized()
	var right:=d.cross(U)
	var ea:Vector2=EXTENTS[i]
	var eb:Vector2=EXTENTS[i+1]
	var span_a:=minf(ea.x/maxf(.001,absf(d.x)),ea.y/maxf(.001,absf(d.z)))
	var span_b:=minf(eb.x/maxf(.001,absf(d.x)),eb.y/maxf(.001,absf(d.z)))
	# Centreline insets leave room for camera yaw after each change of direction.
	var rot:=Basis.looking_at(d,U)
	var tint:="ice" if STEPS.has(i) else "signal"
	var threshold:=a+d*(span_a-.64)+U*.018
	var landing:=b-d*(span_b-.21)+U*.018
	if not STEPS.has(i):
		_box(threshold,Vector3(3.85,.028,.19),"beam",false,rot,false)
		_box(threshold+d*.21,Vector3(3.85,.028,.06),"signal",false,rot,false)
		for j in range(-2,3):
			_box(threshold+right*float(j)*.86-d*.31,Vector3(.36,.028,.19),"signal",false,rot,false)
		for side:float in [-1.,1.]:
			_box(landing+right*1.45*side,Vector3(.75,.028,.135),"ice",false,rot,false)
			_box(landing+right*1.78*side+d*.45,Vector3(.08,.028,.82),"ice",false,rot,false)
		# Near slope left and right: step lies at the same grade and has room to turn.
		if GATE_INDEX.has(i) or i==0 or i in [5,13,18]:
			_post( a+d*(span_a-1.4)+right*2.47,d,"SHIFT  /  SPACE" if i!=12 else "SPACE",.22)
	for j in 2:
		var center:=a+d*(1.58+j*.72)+U*.022
		_arrow(center,d,tint,1.20)
	if i in [3,10,14]:
		_slope(a+d*1.15,b-d*(span_b+.60),d,4.10)
		_box(b-d*(span_b+.29)-U*.18,Vector3(4.10,.36,.60),"deck",true,rot)
	elif i==8:
		# An open aperture under a fixed cooling beam. The deck is continuous.
		var p:=(a+b)*.5
		_box(p-U*.22,Vector3(6.,.44,5.4),"deck",true)
		_box(p+U*2.025,Vector3(1.34,1.66,5.4),"rescue",true)
		_box(p+U*1.285,Vector3(1.40,.14,5.37),"signal")
		for side:float in [-1.,1.]:
			_box(p+Vector3(0,1.95,side*2.63),Vector3(1.3,4.0,.22),"frame",true)
			_box(p+Vector3(0,2.85,side*2.30),Vector3(1.32,.16,.28),"lamp")
		_text(p+Vector3(.69,2.03,0),d,"CTRL   /   滑铲",.46)
		for k in 4:
			_arrow(p-d*(3.18-.61*k)+U*.02,d,"ice",.90)
	elif i==9:
		var p:=b-d*span_b
		_box(p-d*2.54-U*2.23,Vector3(5.22,.46,5.3),"deck",true)
		_box(p+d*1.4-U*1.27,Vector3(2.8,2.53,8.8),"frame",true)
		_box(p+d*.03-U*.45,Vector3(.09,.66,7.6),"rescue")
		_box(p+d*.03-U*.085,Vector3(.12,.085,6.0),"ice")
		_text(p-d*.05-U*.55,d,"E   /   SPACE",.37)
		_post(a+d*4+right*2.45,d,"E    抓攀",.31)
	elif i==20:
		_box((a+b)*.5-U*.22,Vector3(5.5,.44,4.),"deck",true)
		_box((a+b)*.5+U*.02,Vector3(.26,.03,3.0),"ice")

func _post(p:Vector3,d:Vector3,text:String,h:float) -> void:
	var rot:=Basis.looking_at(d,U)
	_box(p+U*.59,Vector3(.10,1.22,.10),"frame",false,rot)
	_box(p+U*1.20,Vector3(2.23,.57,.053),"black",false,rot)
	_box(p+U*1.485,Vector3(2.23,.044,.053),"signal",false,rot)
	_text(p+U*1.218-d*.032,d,text,h)

func _arrow(p:Vector3,d:Vector3,mat:String,w:float) -> void:
	var right:=d.cross(U)
	for side:float in [-1.,1.]:
		_rod(p+d*.24,p-d*.14+right*side*.47*w,.091,mat,false)

func _slope(a:Vector3,b:Vector3,d:Vector3,width:float) -> void:
	var slope:=(b-a).normalized()
	var rot:=Basis.looking_at(slope,U)
	var side:=d.cross(U)
	var n:=rot.y
	var length:=a.distance_to(b)
	_box((a+b)*.5-n*.18,Vector3(width,.36,length+.08),"deck",true,rot)
	for sign_x:float in [-1.,1.]:
		var edge:=side*sign_x*(width*.5-.08)
		_rod(a+edge+n*.04,b+edge+n*.04,.08,"ice")
		_rod(a+edge-n*.35,b+edge-n*.35,.27,"frame")
		_rod(a+edge+U*1.0,b+edge+U*1.0,.062,"shell")
		for j in range(10):
			var p:=a.lerp(b,float(j)/9.)+edge
			if j%3==0:
				_rod(p,p+U,.065,"shell")
			_box(p+n*.01-edge*.29,Vector3(.5,.027,.12),"snow",false,rot)
		_box((a+b)*.5+edge+U*.55,Vector3(.10,.97,length-.3),"frame",true,rot)

func _cache(index:int) -> void:
	var p:Vector3=CACHE[index]
	var i:int=[1,12,19][index]
	var a:Vector3=PATH[i]
	var d:=Vector3(p.x-a.x,0,p.z-a.z).normalized()
	var rot:=Basis.looking_at(d,U)
	var edge:float=EXTENTS[i].x
	var gap:=absf(p.x-a.x)-edge-3.75
	_box(p-U*.25,Vector3(7.5,.5,6.),"deck",true)
	_box(p-U*1.06,Vector3(7.1,1.15,5.78),"rescue")
	_cyl(p-U*4.5,2.85,7.0,"black")
	_cyl(p-U*7.6,3.2,.5,"ice")
	_rod(p-U*7.6,a-U*3.1,.85,"frame")
	# Third cache has just enough runway; add a cantilever for a safe return.
	if gap>4.8:
		var extra:=gap-4.1
		var lip:=p-d*3.75
		_box(lip-d*extra*.5-U*.14,Vector3(4.2,.28,extra+.01),"deck",true,rot)
		for side:float in [-1.,1.]:
			_box(lip-d*extra*.5+d.cross(U)*side*1.96,Vector3(.08,.04,extra),"ice",false,rot)
	for side:float in [-1.,1.]:
		_box(p+Vector3(side*3.62,0,0),Vector3(.08,.035,5.7),"ice")
	for j in range(3):
		var mark:=a+d*(edge-1.3+.42*j)+U*.025
		_box(mark,Vector3(.32,.036,.16),"ice",false,rot)
	_post(p+d*2.74,d,"RX    /    0%d"%(index+1),.22)

func _transit() -> void:
	var car:=Ferry.new()
	car.name="WindRailShortcut"
	car.position=Vector3(-33.6,18.65,-54.7)
	car.collision_layer=1
	car.collision_mask=0
	anchor.add_child(car)
	var solid:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(3.7,.38,4.6)
	solid.shape=shape
	solid.position.y=-.19
	car.add_child(solid)
	_child_box(car,Vector3(0,-.19,0),shape.size,"rescue")
	for side:float in [-1.,1.]:
		_child_box(car,Vector3(1.7*side,.01,0),Vector3(.11,.035,4.5),"ice")
		_child_box(car,Vector3(0,.01,1.92*side),Vector3(3.53,.027,.22),"shell")
		_child_box(car,Vector3(.83*side,-.54,0),Vector3(.28,.7,3.6),"black")
		_rod(Vector3(-33.6+side*.83,17.95,-58.2),Vector3(-33.6+side*.83,19.65,-35.55),.15,"rivet")
	_post(Vector3(-31.80,18.65,-61.50),Vector3.BACK,"快线  /  等候",.24)

func _child_box(node:Node3D,p:Vector3,size:Vector3,mat:String) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	m.mesh=box
	m.material_override=materials[mat]
	m.position=p
	node.add_child(m)
	return m

func _station() -> void:
	# Angular glazed airlock marks the edge of the old service lift.
	var cabin:=Vector3(-10,0,2)
	_box(cabin+U*1.16,Vector3(5.3,5.8,13),"shell")
	_box(cabin+U*3.99,Vector3(5.65,.35,13.45),"snow")
	_box(cabin+U*1.9+Vector3(2.65,0,0),Vector3(.08,2.3,12.25),"window")
	_box(cabin+U*2.9+Vector3(2.72,0,0),Vector3(.095,.12,12.45),"lamp")
	_box(cabin+U*3.65+Vector3(2.68,0,0),Vector3(.22,.48,12.65),"rescue")
	for i in range(-5,6):
		_box(cabin+Vector3(2.74,1.96,i*1.07),Vector3(.17,2.24,.062),"frame")
		_box(cabin+Vector3(.8,4.53,i*1.1),Vector3(2.3,.91,.8),"frame")
	_box(Vector3(5.29,1.78,-4.04),Vector3(2.4,3.5,1.06),"rescue",true)
	_box(Vector3(5.29,2.8,-3.49),Vector3(2.10,.99,.05),"black")
	_text(Vector3(5.29,2.80,-3.45),Vector3.FORWARD,"05",.79)
	_text(Vector3(5.29,1.78,-3.46),Vector3.FORWARD,"SUMMIT  /  RX",.26)
	# Two-way diagonal tension stays suspend the last ribbon over the lower one.
	for side:float in [-1.,1.]:
		var foot:=Vector3(-1+side*8.,-19,-16)
		var head:=Vector3(-1+side*8.,42,-16)
		_rod(foot,head,1.32,"glacier")
		_rod(head-U*11.,head,1.42,"shell")
		_rod(head-U*2.,head,1.46,"rescue")
		_cyl(head+U*.31,.56,.45,"alert")
		for i in [15,16,17,18,19]:
			var q:Vector3=PATH[i]
			var e:Vector2=EXTENTS[i]
			if i<=16 and side>0: continue
			if i in [15,16]:
				q+=Vector3(0,0,-e.y)
			else:
				q+=Vector3((e.x+.22)*side,0,0)
			_rod(head-U*.79,q-U*.74,.104,"wire")
			_rod(head-U*1.34,q-U*1.45,.103,"wire")
	# Cavernous north weather gantry above the down-slope inspection bays.
	for x in [31.,18.,4.,-14.,-37.]:
		var point:=Vector3(x,10.,-96.)
		_box(point-U*11.5,Vector3(7.4,27.,5.8),"frame")
		_box(point+U*.6,Vector3(7.9,2.9,5.6),"rescue")
		_box(point+U*2.7,Vector3(8.31,1.82,6.0),"glacier")
		for j in 5:
			_box(point+Vector3(-2.97+j*1.45,.6,2.85),Vector3(1.19,1.75,.07),"window")
			_box(point+Vector3(-2.97+j*1.45,1.13,2.90),Vector3(.92,.15,.05),"ice")
		for j in 3:
			var ventilator:=point+Vector3(-2.86+j*2.85,4.83,0)
			_cyl(ventilator,1.77,2.68,"shell")
			_cyl(ventilator+U*.65,1.92,.4,"rescue")
			_cyl(ventilator+U*1.4,2.,.2,"frame")
	for i in range(4):
		var left:float=[-37.,-14.,4.,18.][i]
		var right:float=[-14.,4.,18.,31.][i]
		for j in 2:
			var loc:=Vector3((right+left)*.5,8.7+j*1.65,-96.)
			_cyl(loc,.91,right-left,"bronze" if j==0 else "glacier",Basis(Vector3.FORWARD,PI*.5))
	# Lattice-supported industrial satellite reflectors, with rotating feeds.
	_dish(Vector3(15,-.2,-3),5.15,28.)
	_dish(Vector3(17,3.1,-49),6.25,-49.)
	_dish(Vector3(-18,16.,-48),5.3,85.)
	_dish(Vector3(55,16.,-94),9.1,-27.)
	_dish(Vector3(-61,21.,-17),6.3,61.)
	for i in 11:
		var angle:=TAU*(i+.11)/11.
		var p:= Vector3(cos(angle)*rng.randf_range(70,112),rng.randf_range(1,15),sin(angle)*rng.randf_range(88,128)-44.)
		_rotor(p,rng.randf_range(8,15))

func _dish(at:Vector3,r:float,angle:float) -> void:
	var rot:=Basis(U,angle*DEG)*Basis(Vector3.RIGHT,-38.*DEG)
	var back:=at+U*5.
	_cyl(at-U*19.,r*.52,48.,"frame")
	_cyl(at+U*1.75,r*.98,1.75,"rescue")
	_cyl(at+U*2.8,r*.82,.59,"shell")
	for s:float in [-1.,1.]:
		_rod(at+Vector3(s*r*.37,1.6,0),back,.79,"wrapper")
	var arrays:=[]
	var verts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var segs:=32
	for j in 7:
		var t:=float(j)/6.
		for k in segs:
			var az:=TAU*k/segs
			var rim:=Vector3(cos(az),sin(az),0)
			var p:=back+rot*(rim*r*t+Vector3.BACK*r*t*t*.32)
			verts.append(p)
			normals.append(rot*(Vector3.BACK-rim*t*.64).normalized())
			if j>0:
				var i0:=(j-1)*segs+k
				var i1:=(j-1)*segs+(k+1)%segs
				indices.append_array(PackedInt32Array([i0,i1,i1+segs,i0,i1+segs,i0+segs]))
			if j==6:
				var next:=back+rot*(Vector3(cos(az+TAU/segs),sin(az+TAU/segs),.32)*r)
				_rod(p,next,r*.031,"snow")
				if k%8==0:
					_rod(p,back+rot*(Vector3.BACK*r*1.22),.074,"black")
			elif j>1 and k%4==0:
				_rod(back,p-U*.06,.084,"glacier")
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var dish:=ArrayMesh.new()
	dish.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mi:=MeshInstance3D.new()
	mi.mesh=dish
	var surface:=materials.shell.duplicate() as StandardMaterial3D
	surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	mi.material_override=surface
	anchor.add_child(mi)
	_cyl(back+rot*(Vector3.BACK*r*1.20),r*.21,r*.39,"rescue",rot*Basis(Vector3.RIGHT,PI*.5))
	_cyl(back+rot*(Vector3.BACK*r*1.40),r*.20,r*.055,"lamp",rot*Basis(Vector3.RIGHT,PI*.5))

func _rotor(p:Vector3,r:float) -> void:
	_cyl(p-U*26.,r*.115,52.,"shell")
	_cyl(p-U*(r*.75),r*.125,r*.22,"rescue")
	_box(p,Vector3(r*.14,r*.14,r*.31),"snow")
	var spinner:=Rotation.new()
	spinner.position=p+Vector3.BACK*r*.185
	spinner.name="WindTurbine"
	spinner.rpm=rng.randf_range(.42,.88)
	spinner.rotation.z=rng.randf_range(-PI,PI)
	anchor.add_child(spinner)
	_part(spinner.position,Vector3.ONE*r*.18,"glacier",Basis.IDENTITY,"s")
	for i in 3:
		var ang:=TAU*i/3.
		var t:=Basis(Vector3.BACK,ang)
		var blade:=_child_box(spinner,t*(U*r*.5),Vector3(.060*r,r*.91,r*.028),"snow")
		blade.basis=t
		var tip:=_child_box(spinner,t*(U*r*.95),Vector3(.060*r,r*.115,r*.028),"rescue")
		tip.basis=t

func _aperture() -> void:
	# The array appears at the horizon on launch, then fills the last approach.
	var p:Vector3=PATH[-1]
	var center:=p+Vector3(0,4.7,-3.35)
	for s:float in [-1.,1.]:
		_rod(center+Vector3(s*10.,-24.,0),center+Vector3(s*8.9,-.4,0),1.25,"shell")
		_rod(center+Vector3(s*7.2,-5.45,-1.1),center+Vector3(s*12.,7.,-1.85),.87,"rescue")
		_rod(center+Vector3(s*12.,7.,-1.85),center+Vector3(s*12.,19.,-1.85),.16,"rivet")
		_cyl(center+Vector3(s*12.,19.3,-1.85),.27,.40,"alert")
		_rod(center+Vector3(s*13.,-19.,3),center+Vector3(s*10.,.4,-.9),.29,"wire")
	for k in 3:
		var n:=52
		var r:=8.7-k*1.06
		for i in n:
			var t:=TAU*i/n
			var t2:=TAU*(i+1)/n
			var a:=Vector3(cos(t)*r,sin(t)*r,k*.33)
			var b:=Vector3(cos(t2)*r,sin(t2)*r,k*.33)
			var tone:="shell" if k==0 else ("black" if k==1 else "ice")
			_rod(center+a,center+b,.82 if k==0 else (.67 if k==1 else .20),tone)
			if k==0 and i%2==0:
				_rod(center+a+Vector3.BACK*.94,center+a+Vector3.FORWARD*1.10,.42,"rescue" if i%4==0 else "glacier")
				_rod(center+a,center+a*.75+Vector3.BACK*.67,.38,"frame")
				_rod(center+a+Vector3.BACK*1.18,center+a+Vector3.BACK*1.28,.32,"lamp")
				_rod(center+a*.88+Vector3.BACK*.67,center+a*.88+Vector3.BACK*.99,.30,"signal")
	var sweep:=Rotation.new()
	sweep.name="PhaseLock"
	sweep.position=center+Vector3.BACK*1.12
	sweep.rpm=.27
	anchor.add_child(sweep)
	for j in 3:
		for k in 8:
			var t:=TAU*(j/3.+float(k)/96.)
			var bit:=_child_box(sweep,Vector3(cos(t)*6.23,sin(t)*6.23,0),Vector3(.18,.30,.20),"signal")
			bit.rotation.z=t
	# Last sightline terminates in the split mast, framing the player on the pad.
	_box(p+Vector3(0,3.77,-3.25),Vector3(6.65,1.16,.24),"black")
	_text(p+Vector3(0,3.81,-3.11),Vector3.FORWARD,"RX  /  05    •    LINK",.51)
	for s:float in [-1.,1.]:
		_box(p+Vector3(3.16*s,1.82,-3.25),Vector3(.28,3.7,.29),"rescue",true)
		_box(p+Vector3(3.15*s,1.94,-3.065),Vector3(.065,2.8,.07),"lamp")
	for i in 24:
		var t:=TAU*i/24.
		var t2:=TAU*(i+1)/24.
		var a:=p+Vector3(cos(t)*2.61,.02,sin(t)*2.61)
		var b:=p+Vector3(cos(t2)*2.61,.02,sin(t2)*2.61)
		_rod(a,b,.092,"lamp")

func _landscape() -> void:
	# Polar, indexed height field. A broad glacial valley opens behind the last
	# transmission ring. The coarse ridge and sharp cut have independent scales.
	var noise:=FastNoiseLite.new()
	noise.seed=831
	noise.frequency=.0053
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves=5
	noise.fractal_gain=.42
	var count:=340
	var rings:=49
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var idx:=PackedInt32Array()
	for i in rings:
		for j in count:
			var angle:=j*TAU/count
			var rad:=71.+i*7.21+i*i*.095+rng.randf_range(-1.1,1.1)
			var x:=cos(angle)*rad
			var z:=sin(angle)*rad
			var n:=noise.get_noise_2d(x,z)
			var r:=noise.get_noise_2d(x*.90+134.,z*.76)
			var rim:=smoothstep(93.,250.,rad)
			var y:= -39.+rim*(66.+23.*cos(angle*7.))+n*127.*rim+absf(r)*52.*rim
			y+=rim*(1.-absf(n+.3*r))*43.
			# Relieve the horizon behind the antenna. Do not bury the sun.
			y-=78.*smoothstep(.87,.995,-sin(angle))*rim
			y+=rim*noise.get_noise_2d(x*2.86+3.,z*2.41)*18.
			verts.append(Vector3(x,y,z-43.))
	for i in rings:
		for j in count:
			var a:=i*count+j
			var b:=i*count+(j+1)%count
			var b0:=i*count+(j+count-1)%count
			var c:=mini(rings-1,i+1)*count+j
			var c0:=maxi(0,i-1)*count+j
			var normal:=((verts[b]-verts[b0]).cross(verts[c]-verts[c0])).normalized()
			norms.append(normal if normal.y>0 else -normal)
			if i<rings-1:
				idx.append_array(PackedInt32Array([a,c,b,b,c,b+count]))
	var terrain:=[]
	terrain.resize(Mesh.ARRAY_MAX)
	terrain[Mesh.ARRAY_VERTEX]=verts
	terrain[Mesh.ARRAY_NORMAL]=norms
	terrain[Mesh.ARRAY_INDEX]=idx
	var geo:=MeshInstance3D.new()
	geo.name="AlpineMassif"
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,terrain)
	geo.mesh=mesh
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX; n=NORMAL;}
void fragment(){
	vec2 tex=vec2(p.x*.68+p.z*.63,p.y*.9-.22*p.x+.08*p.z);
	float grain=texture(rock,tex*.016).r;
	float rough=texture(rock,tex*.091).r;
	float cold=smoothstep(.22,.69,n.y+(grain-.39)*.76+p.y*.0036+(rough-.42)*.35);
	vec3 slate=vec3(.215,.275,.32)*(.72+grain*.5+rough*.4);
	vec3 snow=vec3(.69,.774,.82)*(.84+grain*.38);
	float ridge=smoothstep(-14.,117.,p.y+grain*38.);
	float mist=1.-smoothstep(-11.,38.,p.y);
	ALBEDO=mix(slate,snow,cold*ridge);
	EMISSION=vec3(.26,.33,.40)*mist+vec3(.037,.05,.075);
	ROUGHNESS=.93;
}
"""
	m.set_shader_parameter("rock",preload("res://assets/materials/concrete_floor_02_diff.jpg"))
	geo.material_override=m
	geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(geo)
	var cloud:=MeshInstance3D.new()
	cloud.name="MarineLayer"
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1200,1200)
	cloud.position.y=-15.5
	cloud.mesh=plane
	var fog:=ShaderMaterial.new()
	fog.shader=Shader.new()
	fog.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 at;
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float n2(vec2 x){
	vec2 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p=at.xz*.031+vec2(TIME*.020,TIME*.005);
	float f=n2(p)*.51+n2(p*2.84)*.25+n2(p*6.9)*.15+n2(p*16.72)*.09;
	vec3 col=mix(vec3(.235,.32,.41),vec3(.70,.795,.83),smoothstep(.13,.83,f));
	ALBEDO=col;
}
"""
	cloud.material_override=fog
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(cloud)

