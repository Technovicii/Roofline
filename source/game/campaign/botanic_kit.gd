extends RefCounted
## Reusable geometry for the estuary and conservatory. All geometry is local
## to the active scene. Repeated fine detail is rendered in tinted batches.
const U := Vector3.UP
var root: Node3D
var mat := {}
var batches := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var body: StaticBody3D
var sign_font: Font
var route: Array[Vector3] = []
var extents: Array[Vector2] = []
var gaps: Array[float] = []
var lips: Array[float] = []

func _init(parent:Node3D, run_seed:int) -> void:
	root=parent
	rng.seed=run_seed
	body=StaticBody3D.new()
	body.name="Platforms"
	body.collision_layer=1
	body.collision_mask=2
	parent.add_child(body)
	sign_font=load("res://assets/ui-font.otf")
	for key in ["stone","alloy","signal","glass","accent","plant"]:
		var m:=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=.78
		if key=="alloy":
			m.metallic=.28
			m.roughness=.48
		if key in ["signal","accent"]:
			m.emission_enabled=true
			m.emission=Color("ffc468" if key=="signal" else "62e6cf")
			m.emission_energy_multiplier=.62 if key=="signal" else .48
		if key=="glass":
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a=.20
			m.metallic=.19
			m.roughness=.24
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
		if key=="plant":
			m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat[key]=m
	# Fine, low-contrast texture over larger seams: reliable at shallow
	# grazing angles, even on devices with no anisotropic texture filtering.
	var deck_shader:=Shader.new()
	deck_shader.code="""
shader_type spatial;
varying vec3 p;
varying vec3 side;
uniform sampler2D scan : source_color, repeat_enable, filter_linear;
uniform float greenhouse;
float rnd(vec2 c){return fract(sin(dot(c, vec2(23.14,97.23)))*32185.19);}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	side=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=abs(side.y)>.5 ? p.xz : (abs(side.x)>.5 ? p.zy : p.xy);
	float width = mix(2.6,1.32,greenhouse);
	vec2 q=uv/vec2(width,width*.71)+vec2(.16,.3);
	vec2 seam=abs(fract(q+.5)-.5);
	float dist=min(seam.x,seam.y);
	float falloff=1.-smoothstep(.004,.006+max(.0005,fwidth(dist)),dist);
	falloff*=1.-smoothstep(.024,.17,length(fwidth(q)));
	vec3 col=mix(vec3(.34,.38,.39),vec3(.44,.49,.415),greenhouse);
	float tint=.935+.07*rnd(floor(q));
	vec3 sample_col=texture(scan,uv*.175).rgb;
	col*=tint*(.95+sample_col*.085);
	col*=1.-.36*falloff;
	ALBEDO=col;ROUGHNESS=.64+.14*falloff;
	METALLIC=.10;
}
"""
	var plank:=ShaderMaterial.new()
	plank.shader=deck_shader
	plank.set_shader_parameter("scan",load("res://assets/materials/concrete_floor_02_diff.jpg"))
	plank.set_shader_parameter("greenhouse",1.0 if run_seed==24019 else 0.0)
	mat["plank"]=plank
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	shapes["b"]=box
	var cyl:=CylinderMesh.new()
	cyl.height=1.0
	cyl.top_radius=.5
	cyl.bottom_radius=.5
	cyl.radial_segments=12
	cyl.rings=1
	shapes["o"]=cyl
	var crown:=SphereMesh.new()
	crown.radius=.5
	crown.height=1.
	crown.radial_segments=9
	crown.rings=5
	shapes["leaf"]=crown
	var cone:=CylinderMesh.new()
	cone.top_radius=.08
	cone.bottom_radius=.5
	cone.height=1.
	cone.radial_segments=9
	cone.rings=1
	shapes["t"]=cone

func add(p:Vector3,s:Vector3,c:String,m:String="stone",r:Basis=Basis.IDENTITY,solid:bool=false,mesh:String="b") -> void:
	var key:=m+":"+mesh
	if not batches.has(key):
		batches[key]=[]
	batches[key].append([Transform3D(r*Basis.from_scale(s),p),Color(c)])
	if solid: collision(p,s,r)

func collision(p:Vector3,s:Vector3,r:Basis=Basis.IDENTITY) -> void:
	var cs:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=s
	cs.shape=box
	cs.transform=Transform3D(r,p)
	body.add_child(cs)

func pipe(a:Vector3,b:Vector3,d:float,c:String,m:String="alloy",shape:String="o") -> void:
	var v:Vector3=b-a
	if v.length_squared()<.00001: return
	var up:=v.normalized()
	var across:=up.cross(Vector3.RIGHT if absf(up.x)<.95 else Vector3.FORWARD).normalized()
	var r:=Basis(across,up,across.cross(up))
	add((a+b)*.5,Vector3(d,v.length(),d),c,m,r,false,shape)

func link(a:Vector3,b:Vector3,w:float,h:float,c:String,m:String="alloy",solid:bool=false) -> void:
	var f:=(b-a).normalized()
	var right:=f.cross(U).normalized()
	var r:=Basis(right,right.cross(f),-f)
	add((a+b)*.5,Vector3(w,h,a.distance_to(b)),c,m,r,solid)

func plaque(p:Vector3,text:String,dir:Vector3,scale:float,color:String="fff2ce",panel:bool=true) -> void:
	var r:=Basis.looking_at(-dir,U)
	if panel:
		add(p-dir*.046,Vector3(maxf(scale*2.25,scale*(text.length()*.7+1.05)),scale*1.63,.075),"182f37","alloy",r)
	var t:=Label3D.new()
	t.font=sign_font
	t.font_size=70
	t.pixel_size=scale/70.
	t.outline_size=5
	t.outline_modulate=Color("243139")
	t.modulate=Color(color)
	t.text=text
	t.transform=Transform3D(r,p)
	t.visibility_range_end=clampf(scale*137.,54.,190.)
	t.double_sided=false
	t.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	t.alpha_scissor_threshold=.4
	root.add_child(t)

func finish() -> void:
	for key in batches:
		var fields:=str(key).split(":")
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=shapes[fields[1]]
		m.instance_count=batches[key].size()
		for i in m.instance_count:
			var v:Array=batches[key][i]
			m.set_instance_transform(i,v[0])
			m.set_instance_color(i,v[1])
		var mesh:=MultiMeshInstance3D.new()
		mesh.name="Batch_"+fields[0]+"_"+fields[1]
		mesh.multimesh=m
		mesh.material_override=mat[fields[0]]
		if fields[0] in ["signal","accent","glass","mist","pane"]:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	batches.clear()

func water(center:Vector3,size:Vector2,delta:float=1.0) -> void:
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode cull_disabled;
uniform float speed;
varying vec2 coords;
void vertex(){
	coords = VERTEX.xz;
	VERTEX.y += speed*(.075*sin(coords.x*.41+TIME*1.5)+.08*cos(coords.y*.52+coords.x*.12+TIME));
}
void fragment(){
	vec2 p=coords;
	float a=sin(p.x*2.7+sin(p.y*.7+TIME*speed*.8)+TIME*speed*2.);
	float b=cos(p.y*4.7+p.x*.8+sin(p.x*.56)-TIME*speed*2.);
	float s=sin((p.y+p.x*.25)*20.+b*2.1+TIME*speed*3.);
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 depth=vec3(.018,.115,.135);
	ALBEDO=mix(depth,vec3(.21,.41,.48),f*.74+.12*(a+b));
	ALBEDO += vec3(.42,.56,.57)*smoothstep(2.58,2.89,a+b+s);
	ROUGHNESS=.185+.055*a;
	METALLIC=.21;
	NORMAL=normalize(NORMAL+vec3(a*.029,b*.014,s*.031));
}
"""
	var material:=ShaderMaterial.new()
	material.shader=shader
	material.set_shader_parameter("speed",delta)
	var plane:=PlaneMesh.new()
	plane.size=size
	plane.subdivide_width=72
	plane.subdivide_depth=84
	var surface:=MeshInstance3D.new()
	surface.mesh=plane
	surface.name="Estuary"
	surface.position=center
	surface.material_override=material
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(surface)

func extent(i:int,d:Vector3) -> float:
	return .5*(absf(d.x)*extents[i].x+absf(d.z)*extents[i].y)

func arrow(p:Vector3,d:Vector3,color:String="ffc265",mat_key:String="signal",width:float=.85) -> void:
	var right:=d.cross(U)
	for side in [-1,1]:
		link(p-right*side*width*.57-d*width*.26,p+d*width*.31,.135,.015,color,mat_key)

func stripe(p:Vector3,d:Vector3,w:float,c:String,key:String) -> void:
	var r:=d.cross(U)
	link(p-r*w*.5, p+r*w*.5, .18,.018,c,key)
	for n in range(-2,3):
		var off:Vector3=r*.42*n
		link(p+off-d*.45,p+off-d*.17,.135,.017,c,key)

func path_markings(connected:Array,slender:Array=[]) -> void:
	for i in route.size()-1:
		var other:Vector3=route[i+1]
		var d:=other-route[i]
		d.y=0
		var dist:=d.length()
		d=d.normalized()
		var start:=route[i]-U*.085
		var lip:=extent(i,d)
		var r:=d.cross(U)
		var large:bool=not i in connected
		var color:="ffb749" if large else "67e5cb"
		var key:="signal" if large else "accent"
		lips.append(lip)
		gaps.append(dist-lip-extent(i+1,d) if large else 0.)
		var exit_p:=start+d*(lip-.57)
		var arrival:=other-U*.085-d*(extent(i+1,d)-.37)
		var w:=minf(2.8,extent(i,r)*1.27)
		arrow(start+d*(lip-2.05),d,color,key,1.23)
		arrow(start+d*(lip-2.78),d,color,key,.83)
		if i==0 or (route[i]-route[i-1]).normalized().dot(d)<.8:
			arrow(start+d*1.53,d,color,key,1.45)
		if large:
			stripe(exit_p,d,w,color,key)
			for side in [-1,1]:
				var edge:Vector3=arrival+r*side*minf(1.65,extent(i+1,r)*.72)
				link(edge,edge+d*1.9,.105,.02,"85ffe1","accent")
				link(edge,edge-r*.39*side,.11,.02,"85ffe1","accent")
		else:
			var path_width:=1.65 if i in slender else 3.45
			bridge(start+d*(lip-.1)-U*.015,arrival-d*.45-U*.015,path_width,"5c7472")
		for side in [-1,1]:
			var v:Vector3=exit_p+r*side*(w*.5+.16)
			add(v+U*.086,Vector3(.095,.16,.095),color,key)

func bridge(a:Vector3,b:Vector3,w:float,color:String) -> void:
	var d:=(b-a).normalized()
	var right:=d.cross(U).normalized()
	var p:=(a+b)*.5
	link(a-U*.128,b-U*.128,w,.256,color,"alloy",true)
	for side in [-1,1]:
		var off:Vector3=right*(w*.47)*side
		link(a+off+U*.018,b+off+U*.018,.085,.022,"84eacd","accent")
		link(a+off-U*.4,b+off-U*.4,.12,.37,"213f43")
	pipe(p-U*.36-right*w*.5,p-U*.36+right*w*.5,.12,"b4d8d4")

func hurdle(p:Vector3,d:Vector3,w:float,low:bool=false) -> void:
	var r:=Basis.looking_at(d,U)
	var side:=d.cross(U)
	var ht:=1.85 if low else .435
	var bar_h:=1.42 if low else .87
	add(p+U*ht,Vector3(w,bar_h,.49),"32535b","alloy",r,true)
	add(p+U*(ht+bar_h*.45),Vector3(w+.03,.065,.53),"ffd489","signal",r)
	for s in [-1,1]:
		var edge:Vector3=p+side*(w*.5-.1)*s
		if low:
			add(edge+U*1.24,Vector3(.24,2.48,.65),"15353a","alloy",r,true)
		for j in 3:
			add(p+side*(w*.46-.32*j)*s+U*ht-d*.263,Vector3(.13,.46,.03),"f1a555","signal",r*Basis(Vector3.BACK,-.34))
	if low:
		add(p+U*1.18,Vector3(w,.065,.525),"71f8cf","accent",r)
	plaque(p-d*.279+U*ht,"CTRL · 滑铲" if low else "E · 撑跃",-d,.27,"fff3bb",false)

func record(path:Array, sizes:Array, gates:Array, names:Array[String], hints:Array[String], secret:Array[Vector3],death:float) -> Dictionary:
	var points:Array[Vector3]=[]
	for row in path:
		var p:=Vector3(row[0],row[1]+.10,row[2])
		route.append(p)
	for s in sizes: extents.append(Vector2(s[0],s[1]))
	for g in gates: points.append(route[g])
	return {"spawn":route[0],"look":Vector3.FORWARD,"gates":points,"route":route,
		"gate_names":names,"hints":hints,"death_y":death,"secrets":secret,
		"gate_indices":gates,"lip_distances":lips,"gap_lengths":gaps}
