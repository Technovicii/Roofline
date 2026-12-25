extends Node3D
## 固定种子场景；单位为米。主线黄/自由通道青。网格只是街区划分，不限制玩家动作。
## Steel and concrete are instanced by material and block to keep the city renderable offline.

const PITCH := 21.4
const FLOOR_Y := -27.0
const FACADE_TRIM := 183.0
const CORE := [
	Vector2i(0, 1), Vector2i(0, 0), Vector2i(0,-1), Vector2i(1,-1),
	Vector2i(2,-1), Vector2i(2,-2), Vector2i(2,-3), Vector2i(1,-3),
	Vector2i(0,-3), Vector2i(-1,-3), Vector2i(-1,-4), Vector2i(0,-4),
	Vector2i(1,-4), Vector2i(2,-4), Vector2i(3,-4)]
const LEVELS := [0.0,0.0,0.24,0.45,0.27,0.53,0.76,0.44,0.64,0.93,1.17,1.4,1.28,1.49,1.72]
const GATE_INDEX := [1, 2, 4, 6, 8, 9, 10, 12, 14]
const NAMES := ["暖身平台", "东转角", "热泵机房", "旧水塔", "天台花圃", "西侧连廊", "高线入口", "信标廊桥", "救援停机坪"]
const ROUTE_WIDTH := 19.15
const FWD := Vector3(0,0,-1)

var spawn_point := Vector3(0, 0.10, 26.1)
var checkpoint_positions: Array[Vector3] = []
var checkpoint_names: Array[String] = []
var route_points: Array[Vector3] = []
var route_length := 0.0
const Routes = preload("res://game/city_routes.gd")
const RADIUS := 10
const DISTRICTS := ["中央街区","北岸高地","东港船坞","南站新城","西山花园"]
var courses:Array[Dictionary]=[]
var pickups:Array[Vector3]=[]
var discoveries:Array[Dictionary]=[]
var bridges:Array[Dictionary]=[]
var playable_roof_count := (RADIUS*2+1)*(RADIUS*2+1)
var district_size := Vector2(447.0,447.0)
var _racing := {}
var _tints := {}
var _colors := {}
var _distance := 0.0

var _done := false
var _rand := RandomNumberGenerator.new()
var _materials := {}
var _batches := {}
# Visible slices share the original, full-detail geometry. Shadow slices
# regroup only opaque, static instances by footprint and mesh, never material.
# This lets each cascade reject distant blocks even for city-wide facades.
const CASTER_KIND := {"b": 0, "c6": 6, "c12": 12, "c28": 28}
var _casters := {}
var _near_zone := ""
var _keys := {}
var _base_mesh := {}
var _body: StaticBody3D
var _zone := ""
var _centers := {}
var _sizes := {}
var _low_spec := false
var _foundry:=preload("res://game/city_foundry.gd").new()
var _street := preload("res://game/city_life.gd").new()
var _press := preload("res://game/v7_works/rivets.gd").new()
var _economy_materials := {}
var _economy_meshes := {}
# Only the immutable city participates in swaps. Transient signs belong to
# the active route and are not retained after the next checkpoint.
var _profile_slots: Array[Array] = []
var _shadow_regions: Array[MultiMeshInstance3D] = []

func set_low_spec(enabled:bool) -> void:
	if _low_spec == enabled: return
	_low_spec = enabled
	_street.set_active(not enabled)
	_foundry.economical(enabled)
	_press.set_low_spec(enabled)
	for slot in _profile_slots:
		_apply_profile(slot)
	# The iGPU profile uses contact patches instead of shadow maps.
	# Remove the shadow-only proxies from the visibility tree entirely.
	for region in _shadow_regions:
		region.visible = not enabled

func _apply_profile(slot:Array) -> void:
	var node:MultiMeshInstance3D = slot[0]
	var mesh_id:String = slot[1]
	var surface:String = slot[2]
	var detail:float = slot[3]
	if _economy_meshes.has(mesh_id):
		node.multimesh.mesh = _economy_meshes[mesh_id] if _low_spec else _base_mesh[mesh_id]
	if _economy_materials.has(surface):
		node.material_override = _economy_materials[surface] if _low_spec else _materials[surface]
	if detail > 0.0:
		node.visibility_range_end = slot[4] if _low_spec else detail
		node.visibility_range_end_margin = 5.0 if _low_spec else 12.0

func _ready() -> void:
	build()
	# Weather is event-driven; the city has no process callback. Standalone
	# tests and user-created worlds may have no atmosphere node at all.
	var sky:=get_node_or_null("../Atmosphere")
	if sky and sky.has_signal("preset_changed"):
		sky.connect("preset_changed",_set_weather)
		_set_weather(sky.get("preset"))

func _set_weather(preset:int) -> void:
	_street.set_wetness([.51,.19,.86][wrapi(preset,0,3)])
	_foundry.wet([.51,.19,.86][wrapi(preset,0,3)])
	_press.wetness([.51,.19,.86][wrapi(preset,0,3)])
	_materials["foliage"].set_shader_parameter("wetness",[.51,.19,.86][wrapi(preset,0,3)])
	for surface in ["asphalt_scan","concrete_scan","concrete","trim"]:
		var mat:ShaderMaterial=_materials[surface]
		mat.set_shader_parameter("saturation",[.51,.19,.86][wrapi(preset,0,3)])
		if surface in ["asphalt_scan","concrete_scan"]:
			mat.set_shader_parameter("falling_rain",preset==2)

func build() -> void:
	if _done: return
	_done = true
	_rand.seed = 875921
	_init_materials()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	_base_mesh["b"] = cube
	# Window glass/mullions use outward-facing two-triangle cards rather than twelve-triangle boxes.
	var window := QuadMesh.new()
	window.size = Vector2.ONE
	_base_mesh["q"] = window
	for n in [6, 12, 28]:
		var cy := CylinderMesh.new()
		cy.radial_segments = n
		cy.rings = 0
		cy.top_radius = 0.5
		cy.bottom_radius = 0.5
		cy.height = 1.0
		_base_mesh["c" + str(n)] = cy
	_base_mesh["canopy"]=_crown_mesh()
	_base_mesh["flag"]=_make_fabric()
	_economy_meshes = {"c28":_base_mesh["c12"], "c12":_base_mesh["c6"], "canopy":_crown_mesh(6)}
	_define_roofs()
	_plan_routes()
	_reserve_highlines()
	for k in _centers:
		_block(k)
	_links()
	_rail_spurs()
	_backdrop()
	_flush()
	_foundry.finish()
	add_child(_foundry)
	_foundry.economical(_low_spec)
	_street.finish()
	add_child(_street)
	_street.set_active(not _low_spec)
	_press.finish()
	add_child(_press)
	_press.set_low_spec(_low_spec)

func roof_point(x:int, z:int) -> Vector3:
	return _centers[Vector2i(x,z)]+Vector3.UP*.1

func _district(k:Vector2i) -> int:
	if maxi(absi(k.x),absi(k.y))<=4: return 0
	if absi(k.x)>absi(k.y): return 2 if k.x>0 else 4
	return 1 if k.y<0 else 3

func district_name(at:Vector3) -> String:
	return DISTRICTS[_district(Vector2i(roundi(at.x/PITCH),roundi(at.z/PITCH)))]

func _define_roofs() -> void:
	# Terraces are projected against every immutable original roof. Adjacent
	# height changes are Lipschitz-limited so every city block stays reachable
	# from both directions. The east docks sit below the northern ridge.
	for line in Routes.LINES:
		for cell in Routes.cells(line.corners):
			_racing[cell]=true
	for z in range(-RADIUS,RADIUS+1):
		for x in range(-RADIUS,RADIUS+1):
			var k:=Vector2i(x,z)
			var ix:=CORE.find(k)
			var h:float=-x*.32-z*.45+sin(x*.28+z*.13)*1.45+cos(z*.31-x*.17)*1.16
			h+=_rand.randf_range(-.19,.19)
			for j in CORE.size():
				var d:Vector2i=k-CORE[j]
				var margin:float=(absi(d.x)+absi(d.y))*.91
				h=clampf(h,LEVELS[j]-margin,LEVELS[j]+margin)
			var sx:=_rand.randf_range(16.8,19.9)
			var sz:=_rand.randf_range(17.1,19.95)
			if _racing.has(k):
				sx=maxf(sx,18.65)
				sz=maxf(sz,18.65)
			if ix>=0:
				h=LEVELS[ix]
				sx=ROUTE_WIDTH
				sz=ROUTE_WIDTH
			_centers[k]=Vector3(x*PITCH,h,z*PITCH)
			_sizes[k]=Vector2(sx,sz)
	# Two directional relaxations preserve the core anchor heights and
	# bound adjacent differences, even where a random elevation is extreme.
	for reverse in [false,true]:
		var keys:=_centers.keys()
		if reverse: keys.reverse()
		for k in keys:
			if k in CORE: continue
			var p:Vector3=_centers[k]
			for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if _centers.has(k+d):
					var near:Vector3=_centers[k+d]
					p.y=minf(p.y,near.y+1.02)
			_centers[k]=p

func _plan_routes() -> void:
	for ix in range(CORE.size()):
		var pp:Vector3=_centers[CORE[ix]]
		route_points.append(pp+Vector3.UP*.10)
		if ix in GATE_INDEX:
			checkpoint_positions.append(pp+Vector3.UP*.10)
			checkpoint_names.append(NAMES[GATE_INDEX.find(ix)])
	courses.append(Routes.course("core","北环原线",spawn_point,route_points,checkpoint_positions,checkpoint_names))
	route_length=courses[0].length
	for line in Routes.LINES:
		courses.append(Routes.from_line(line,_centers))
	for k in Routes.PICKUP_CELLS:
		var p:Vector3=_centers[k]
		pickups.append(p)
		discoveries.append({"title":district_name(p),"point":p})


func _mat(k:String, color:String, rough:float=0.72, metal:float=0.0, energy:float=0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = rough
	m.metallic = metal
	if energy>0.0:
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = energy
	_materials[k] = m

func _init_materials() -> void:
	# All surfaces reuse the economy profile's existing seamless rain field.
	var rain_noise:=FastNoiseLite.new()
	rain_noise.seed=875921
	rain_noise.frequency=.068
	rain_noise.fractal_octaves=3
	var wet_field:=rain_noise.get_seamless_image(128,128)
	wet_field.generate_mipmaps()
	var rain_map:=ImageTexture.create_from_image(wet_field)
	_foundry.rain_texture(rain_map)
	var roof_cols := ["48525a","5e6366","404a50","63584f","435659"]
	# Two physical scan sets for five roof colors. Color and facade style are
	# instance data; changing districts no longer splits each material pass.
	for i in roof_cols.size():
		var surface:="asphalt_scan" if i in [2,4] else "concrete_scan"
		_tints["r"+str(i)] = [surface,Color(roof_cols[i])]
		if _materials.has(surface): continue
		var s:=ShaderMaterial.new()
		s.shader = preload("res://game/city_roof.gdshader")
		s.set_shader_parameter("felt",surface=="asphalt_scan")
		s.set_shader_parameter("rain_map",rain_map)
		var lite:=ShaderMaterial.new()
		lite.shader = preload("res://game/city_roof_economy.gdshader")
		lite.set_shader_parameter("rain_map",rain_map)
		var prefix: String = "res://assets/materials/" + ("asphalt_04" if i in [2,4] else "concrete_floor_02") + "_"
		if ResourceLoader.exists(prefix+"diff.jpg"):
			for target in [s,lite]:
				target.set_shader_parameter("scan_col",load(prefix+"diff.jpg"))
				target.set_shader_parameter("scanned",1.0)
			s.set_shader_parameter("scan_rgh",load(prefix+"rough.jpg"))
			s.set_shader_parameter("scan_nor",load(prefix+"nor_gl.jpg"))
		_materials[surface] = s
		_economy_materials[surface] = lite
	var wall:=ShaderMaterial.new()
	wall.shader = preload("res://game/city_cast.gdshader")
	wall.set_shader_parameter("rain_map",rain_map)
	var aggregate=preload("res://assets/materials/concrete_floor_02_diff.jpg")
	wall.set_shader_parameter("aggregate",aggregate)
	wall.set_shader_parameter("micro",preload("res://assets/materials/concrete_floor_02_nor_gl.jpg"))
	_materials["concrete"] = wall
	var flat_wall:=StandardMaterial3D.new()
	flat_wall.vertex_color_use_as_albedo = true
	flat_wall.vertex_color_is_srgb = true
	flat_wall.roughness = .86
	_economy_materials["concrete"] = flat_wall
	var skin:=ShaderMaterial.new()
	skin.shader = preload("res://game/city_facade.gdshader")
	skin.set_shader_parameter("aggregate",aggregate)
	skin.set_shader_parameter("rain_map",rain_map)
	_materials["facade"] = skin
	var lite_skin:=ShaderMaterial.new()
	lite_skin.shader = preload("res://game/city_facade_economy.gdshader")
	_economy_materials["facade"] = lite_skin
	var wall_cols := ["696d6c","485663","928572","8b6355","556964","5e6c7e"]
	for i in wall_cols.size():
		var wall_color:=Color(wall_cols[i])
		_tints["wall"+str(i)] = ["concrete",wall_color]
		wall_color.a = (i%3)*.5
		_tints["skin"+str(i)] = ["facade",wall_color]
	_mat("rim","a9aca4",.65,.16)
	_mat("soot","353e42",.79,.10)
	_mat("steel","75858a",.44,.54)
	_mat("tin","a0aaa8",.39,.63)
	_mat("vent","53616a",.49,.42)
	_mat("rust","a36e4d",.75,.31)
	_mat("dark","24323a",.61,.27)
	_mat("glass","3f5763",.23,.44)
	_mat("glow0","f8c28a",.46,0,.7)
	_mat("glow1","9fc5c7",.35,0,.46)
	_mat("glow2","d3baa3",.46,0,.4)
	_mat("amber","ffb254",.44,.16,.45)
	_mat("teal","62d4c9",.43,.16,.47)
	_mat("ivory","d2c8ab",.67,.1)
	_mat("paint","dd9e50",.71,.09,.09)
	_mat("leaf","526b50",.91,0)
	_mat("sage","678778",.83,0)
	_mat("soil","42423b",1,0)
	_mat("bitumen","333d43",.82,.08)
	_mat("far0","485860",.84,.06)
	_mat("far1","657277",.84,.05)
	_mat("far2","61646a",.84,.05)
	_mat("asphalt","30363b",.71,.03)
	_mat("signal","f88466",.49,.06,1.5)

	_mat("ochre","c78935",.56,.19)
	_mat("ceramic","d3d2c1",.57,.10)
	_mat("marine","275569",.48,.32)
	_mat("oxide","a84c37",.62,.24)
	_mat("patina","358783",.61,.29)
	_mat("spruce","20433e",.83,.01)
	_mat("moss","57733c",.82,.01)
	_mat("copper","93613f",.64,.23)
	_mat("bark","574338",.88,.0)
	_mat("lemon","abbc76",.75,.05)
	_mat("panel","233f5b",.17,.53)
	_mat("lamp","ffd0a1",.32,.05,1.34)
	# Keep the original physical finishes and emissive strengths. Opaque
	# hardware can share a draw even when neighbors are different colors.
	var finishes:=PackedVector3Array([Vector3(.78,.05,0),Vector3(.49,.40,0)])
	for k in _materials.keys():
		var st:=_materials[k] as StandardMaterial3D
		if not st: continue
		var slot:=1 if st.metallic>.24 else 0
		if st.emission_enabled or k in ["glass","panel"]:
			slot=finishes.size()
			finishes.append(Vector3(st.roughness,st.metallic,st.emission_energy_multiplier if st.emission_enabled else 0.0))
		var color:=st.albedo_color
		color.a = slot/15.0
		_tints[k]=["hardware",color]
		_materials.erase(k)
	# Reserve the last four finish IDs for the high-quality coating masks.
	# Duplicate the exact original coefficients (including matte oxide) so
	# the low profile needs neither a shader branch nor a visual compromise.
	const COATING_SLOT:={"oxide":12,"rim":13,"vent":14,"marine":15}
	assert(finishes.size()<=12)
	finishes.resize(16)
	for key in COATING_SLOT:
		var tint:Color=_tints[key][1]
		var coat:int=COATING_SLOT[key]
		finishes[coat]=finishes[roundi(tint.a*15.0)]
		tint.a=coat/15.0
		_tints[key][1]=tint
	var hardware:=ShaderMaterial.new()
	hardware.shader=preload("res://game/city_hardware.gdshader")
	hardware.set_shader_parameter("finishes",finishes)
	_materials["hardware"]=hardware
	var trim:=ShaderMaterial.new()
	trim.shader=preload("res://game/city_trim.gdshader")
	trim.set_shader_parameter("finishes",finishes)
	trim.set_shader_parameter("rain_map",rain_map)
	trim.set_shader_parameter("grain_map",aggregate)
	_materials["trim"]=trim
	_economy_materials["trim"]=hardware
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://game/city_fabric.gdshader")
	_materials["fabric"]=cloth
	var ao:=ShaderMaterial.new()
	ao.shader=preload("res://game/city_contact.gdshader")
	_materials["contact"]=ao
	var leaf:=ShaderMaterial.new()
	leaf.shader=preload("res://game/city_canopy.gdshader")
	leaf.set_shader_parameter("leaves",preload("res://assets/city-cluster.png"))
	var sparse:=ShaderMaterial.new()
	sparse.shader=preload("res://game/city_canopy_economy.gdshader")
	sparse.set_shader_parameter("leaves",_leaf_texture())
	_economy_materials["foliage"]=sparse
	_materials["foliage"]=leaf

func _part(p:Vector3,s:Vector3,m:String,mesh:String="b",rot:Basis=Basis.IDENTITY,solid:bool=false,shadow:bool=true) -> void:
	var tint:bool=_tints.has(m)
	var surface:String=_tints[m][0] if tint else m
	if mesh=="canopy": surface="foliage"
	# One-for-one replacement: same opaque batches, unchanged shadow proxies,
	# no new mesh, draw call or pass. Keep route boards on their simple shader.
	if mesh=="b" and surface=="hardware" and _zone!="live": surface="trim"
	# Collapse the always-visible shells into one batch per surface. Detail
	# tiers stay spatially grouped, allowing automatic range and frustum culling.
	var group:="shell" if _distance==0.0 else _zone
	if _zone.begins_with("horizon"):
		group = _zone
	var detail:=_distance
	if detail>0.0:
		detail=170.0
		# Keep silhouettes (including the tree trunks, planted crowns,
		# warehouse roofs and catwalks) visible from elevated paths.
		# Only small trim, contact shadows and fine pipes disappear.
		if mesh=="canopy":
			group = _zone
			detail = 0.0
		elif _distance==FACADE_TRIM or (mesh=="c28" and s.y<.15 and s.x<3.0):
			# Vertical drains, facade ribs and thin tank bands are trim,
			# not skyline masses. Keep the solid tank and helipad in shell.
			detail=118.0
			group=_near_zone
		elif (mesh=="b" and ((s.x>=1.2 and s.z>=1.18 and s.y>.32) or (s.z>3.0 and s.x>1.0) or s.y>3.0)) or (mesh.begins_with("c") and (s.x>=1.5 or s.y>2.05)):
			detail=0.0
			group="shell"
		elif tint and mesh in ["b","c6","c28"]:
			detail=118.0
			group=_near_zone
		# Avoid using hundreds of tiny fasteners in directional shadow maps.
		if minf(s.x,minf(s.y,s.z))<.11 and not mesh=="canopy":
			shadow=false
	var tr:=Transform3D(rot.scaled_local(s),p)
	if shadow and _zone!="live" and CASTER_KIND.has(mesh):
		var step := PITCH * (3.0 if mesh == "b" else 5.0)
		var cell := Vector3i(floori(p.x/step+.5), floori(p.z/step+.5), CASTER_KIND[mesh])
		if not _casters.has(cell): _casters[cell]=[]
		_casters[cell].append(tr)
		shadow=false
	var key:="%s|%s|%s|%s|%s" % [group,mesh,surface,1 if shadow else 0,detail]
	if not _batches.has(key):
		_batches[key]=[]
		_keys[key]=[mesh,surface,shadow,tint,detail]
		if tint: _colors[key]=[]
	if tint: _colors[key].append(_tints[m][1])
	_batches[key].append(tr)
	if solid: _solid(p,s,rot)


func _solid(p:Vector3,s:Vector3,orientation:Basis=Basis.IDENTITY) -> void:
	if not is_instance_valid(_body): return
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = s
	col.shape = box
	col.transform = Transform3D(orientation,p-_body.position)
	_body.add_child(col)

func _body_at(p:Vector3, description:String) -> void:
	_body = StaticBody3D.new()
	_body.name = description
	_body.collision_layer = 1
	_body.collision_mask = 1
	_body.position = p
	add_child(_body)

func _line(a:Vector3,b:Vector3,w:float,h:float,material:String,solid:bool=false,shadow:bool=true) -> void:
	var d := b-a
	if d.length()<0.001: return
	var axis := Vector3.UP if absf(d.normalized().y)<0.98 else Vector3.RIGHT
	var rot := Basis.looking_at(d.normalized(),axis)
	_part((a+b)*.5,Vector3(w,h,d.length()),material,"b",rot,solid,shadow)

func _post(p:Vector3, diameter:float,h:float,material:String,solid:bool=false,segments:int=12) -> void:
	_part(p,Vector3(diameter,h,diameter),material,"c"+str(segments),Basis.IDENTITY,solid)

func _flush(target:Node3D=null) -> void:
	for key in _batches:
		var entries: Array = _batches[key]
		var meta: Array = _keys[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _base_mesh[meta[0]]
		mm.use_colors=meta[3]
		mm.instance_count = entries.size()
		# Bounds are constant. Build them alongside the transform buffer;
		# do not ask the graphics server to read instance data back.
		var local_box:AABB=mm.mesh.get_aabb()
		if meta[0] == "flag": local_box=local_box.grow(.26)
		if meta[0] == "canopy":
			local_box=local_box.merge(_economy_meshes["canopy"].get_aabb()).grow(.05)
		var bounds:AABB=entries[0]*local_box
		for i in entries.size():
			var tr:Transform3D=entries[i]
			mm.set_instance_transform(i,tr)
			bounds=bounds.merge(tr*local_box)
			if meta[3]: mm.set_instance_color(i,_colors[key][i])
		mm.custom_aabb=bounds
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if meta[4]>0.0:
			node.visibility_range_end=meta[4]
			node.visibility_range_end_margin=12.0
		node.material_override = _materials[meta[1]]
		if not meta[2]: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if target:
			target.add_child(node)
		else:
			if meta[4]>0.0 or _economy_meshes.has(meta[0]) or _economy_materials.has(meta[1]):
				# Range culling uses the batch center. Include its actual half
				# diagonal in the limit, plus 33 m clearance and 5 m hysteresis.
				# Avoids losing nearby objects at the corner of a large cell.
				var radius:=bounds.size.length()*.5
				var slot:=[node,meta[0],meta[1],meta[4],minf(meta[4],ceilf(radius+38.0))]
				_profile_slots.append(slot)
				if _low_spec: _apply_profile(slot)
			add_child(node)
	for cell:Vector3i in _casters:
		var entries:Array=_casters[cell]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=_base_mesh["b" if cell.z==0 else "c"+str(cell.z)]
		mm.instance_count=entries.size()
		var local_box:AABB=mm.mesh.get_aabb()
		var bounds:AABB=entries[0]*local_box
		for i in entries.size():
			var tr:Transform3D=entries[i]
			mm.set_instance_transform(i,tr)
			bounds=bounds.merge(tr*local_box)
		mm.custom_aabb=bounds
		var layer:=MultiMeshInstance3D.new()
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		layer.multimesh=mm
		layer.visible=not _low_spec
		_shadow_regions.append(layer)
		add_child(layer)
	_casters.clear()
	_batches.clear()
	_keys.clear()
	_colors.clear()

func _use_zone(k:Vector2i) -> void:
	_zone = "city%d:%d" % [floori((k.x+RADIUS)/7.0), floori((k.y+RADIUS)/7.0)]
	# 3x3 cells for local trim, 7x7 for sparse layers. Keep the
	# 118 m full profile continuous near corners as the camera moves.
	_near_zone = "near%d:%d" % [floori((k.x+RADIUS)/3.0), floori((k.y+RADIUS)/3.0)]

func _block(k:Vector2i) -> void:
	var p:Vector3 = _centers[k]
	var sz:Vector2 = _sizes[k]
	var sx:=sz.x; var dz:=sz.y; var hx:=sx*.5; var hz:=dz*.5
	var ix := CORE.find(k)
	var style := posmod(k.x*19+k.y*13,6)
	var sid := posmod(k.x*7+k.y*17,5)
	var district:=_district(k)
	_street.begin_block(k,p,sz,district,ix)
	if district==1: style=[0,1,5][posmod(k.x+2*k.y,3)]
	elif district==2: style=[2,3,4][posmod(k.x+2*k.y,3)]
	elif district==3: style=[4,1,5][posmod(k.x+2*k.y,3)]
	elif district==4: style=[3,2,0][posmod(k.x+2*k.y,3)]
	_use_zone(k)
	_distance=0.0
	_body_at(p,"Roof_%02d_%02d" % [k.x+RADIUS,k.y+RADIUS])
	var depth:=p.y-FLOOR_Y
	# Roof shell is flush with its collision surface; painted skins do not affect physics.
	_part(Vector3(p.x,(FLOOR_Y+p.y)*.5-.12,p.z),Vector3(sx,depth-.24,dz),"skin"+str(style))
	_part(p-Vector3.UP*.12,Vector3(sx+.02,.24,dz+.02),"r"+str(sid))
	_solid(Vector3(p.x,(FLOOR_Y+p.y)*.5,p.z),Vector3(sx,depth,dz))
	_part(p-Vector3.UP*.36,Vector3(sx+.10,.16,dz+.10),"rim")
	_distance=FACADE_TRIM
	_facades(p,sz,style)
	# Copings on the exterior corners only leave all four centre-line approaches open.
	for sgx in [-1.0,1.0]:
		for sgz in [-1.0,1.0]:
			var c:= p+Vector3(sgx*(hx-.17),0,sgz*(hz-.17))
			var len1:=_rand.randf_range(2.9,4.8)
			var len2:=_rand.randf_range(2.0,4.0)
			var ht:=.30 if ix>=0 else _rand.randf_range(.27,.57)
			var c1:Vector3=c-Vector3.RIGHT*sgx*len1*.5
			var c2:Vector3=c-Vector3.BACK*sgz*len2*.5
			_press.corner(c1,c2,ht,len1,len2,p+Vector3(sgx*(hx-.86),0.,sgz*(hz-.73)))
			_part(c1+Vector3.UP*ht*.5,Vector3(len1,ht,.28),"rim","b",Basis.IDENTITY,true)
			_part(c2+Vector3.UP*ht*.5,Vector3(.28,ht,len2),"rim","b",Basis.IDENTITY,true)
			_part(c1+Vector3.UP*(ht+.025),Vector3(len1+.1,.05,.36),"rim")
			_part(c2+Vector3.UP*(ht+.025),Vector3(.36,.05,len2+.1),"rim")
	# Anchor props in quadrants, never on a centre-line used by the amber route.
	var flags:=posmod(k.x*41+k.y*23,8)
	var a:=p+Vector3(-6,0,-6)
	var b:=p+Vector3(6,0,6)
	var c:=p+Vector3(6,0,-6)
	var d:=p+Vector3(-6,0,6)
	_distance=235.0
	if ix==0:
		# Clear north-south practice wall and a low vault / high shimmy pair.
		_training_wall(p+Vector3(-6.8,0,-1.4))
		_takeoff_lane(p)
		_hurdle(p+Vector3(4,0,1.0),.75,2.4)
		_hurdle(p+Vector3(-3.74,0,-1.5),1.52,2.2)
		_hurdle(p+Vector3(-5.97,0,-7.96),1.60,2.15)
		_underpass(p+Vector3(4.4,0,-4.0))
		_pennant(p+Vector3(7.47,0,-7.57),3.87)
		_sign_text(self,"02   高墙抓攀",p+Vector3(-3.74,.91,-1.182),Basis.IDENTITY,.24,Color("fff2cf"))
		_sign_text(self,"01   低墙撑跃",p+Vector3(4.,.375,1.322),Basis.IDENTITY,.235,Color("fff2cf"))
		_sign_text(self,"03   滑铲穿越",p+Vector3(4.4,1.365,-3.561),Basis.IDENTITY,.215,Color("fff2cf"))
		_sign_text(self,"04    蹬墙跑    /    疾跑贴墙起跳",p+Vector3(-6.468,2.72,-.56),Basis(Vector3.UP,PI*.5),.36,Color("fff2cf"))
	elif ix==1:
		_hvac(b,1.03)
		_tree(a,3.26)
		_container(c,"oxide",.88)
		_pipes(d)
	elif k==CORE[14]:
		_helipad(p)
		_hvac(b,1.1)
		_pennant(d,3.45)
	elif k==CORE[8]:
		_garden(a)
		_tree(b,3.45)
		_pipes(c)
	elif k==CORE[6]:
		_tank(a)
		_hvac(b,1.15)
		_pipes(d)
	elif k in [Vector2i(-1,-2),Vector2i(-5,-8),Vector2i(5,7)]:
		_radio(a,31.5 if k.x==-1 else 43.0)
		_hvac(b,1.04)
		_pipes(c)
	elif k in [Vector2i(2,-1),Vector2i(7,-1),Vector2i(8,4),Vector2i(6,-7),Vector2i(-8,6)]:
		_crane(c, .38 if k.x>0 else 2.7)
		_container(d,"marine",.85)
		_hvac(b,1.12)
	elif _high_cells.has(k):
		_highline_detail(p,k)
	elif ix==-1 and not _racing.has(k) and flags in [2,6] and posmod(k.x*19+k.y*3,5)<2:
		_training_wall(p+Vector3(-6.28,0,-.8))
		_hurdle(p+Vector3(-5.6,0,-7.5),1.55,2.3)
		_underpass(p+Vector3(4.3,0,1.2))
		_hurdle(p+Vector3(4.3,0,-4.33),.83,2.33)
	elif district==4:
		_tree(a,_rand.randf_range(3.30,5.45))
		if flags%3==0: _greenhouse(b)
		elif flags%3==1: _garden(b)
		else: _tree(b,3.37)
		if flags%2==0: _pergola(c)
		else: _pipes(d)
	elif district==2:
		_container(a,"oxide" if flags%2 else "marine",1.)
		if flags%3==1: _tank(b)
		elif flags%3==2: _container(b,"ochre",.87)
		else: _shed(b,style)
		_pipes(d)
		if flags%3==0: _pennant(c,3.77)
	elif district==3:
		if flags%2==0: _solar_pair(a)
		else: _tree(a,4.18)
		if flags%3==1: _pergola(b)
		else: _hvac(b,1.17)
		if flags%3==0: _underpass(c)
		else: _solar_pair(c)
	elif district==1:
		_shed(a,style)
		if flags%3==0: _array(b)
		elif flags%3==1: _tank(b)
		else: _solar_pair(b)
		_hvac(c,.97)
		if flags%3==0: _pennant(d,4.73)
	elif flags in [0,3]:
		_shed(a,style)
		_hvac(b,1.05)
		_ventcap(c)
		_tree(d,3.27)
	elif flags in [4,7]:
		_hvac(a,1.15)
		_hvac(a+Vector3(2.65,0,0),.83)
		_pipes(b)
		_ventcap(d)
		_solar_pair(c)
	else:
		_hvac(a,.98)
		_pipes(d)
		_shed(b,style)
		_pennant(c,3.5)
	if ix<0 and not _high_cells.has(k) and posmod(k.x+k.y,6)==1:
		_mast(p+Vector3(7.7,0,2.83),4.5+randf_from_seed(k.x*17+k.y*61)*2.3)
	if k in [Vector2i(-3,4),Vector2i(-9,8),Vector2i(4,4)]:
		_start_mark(p)
	if ix<0 and _racing.has(k):
		# White dashes locate the four jump lanes, not an imposed route.
		for j in range(4):
			var d2:=Vector3.FORWARD.rotated(Vector3.UP,j*PI*.5)
			var side:=d2.cross(Vector3.UP)
			var edge:=hx if j%2==1 else hz
			var center:=p+d2*(edge-.22)+Vector3.UP*.016
			for sg2 in [-1.,1.]:
				_line(center+side*sg2*1.04,center+side*sg2*2.13,.105,.014,"ivory",false,false)
	_distance=175.0
	var station:=Routes.PICKUP_CELLS.find(k)
	if station>=0: _station_mark(p,k,station)
	if ix in [0,2,4,6,8,9,10,12,14]:
		var label:= "NORTHLINK  /  %02d" % (ix+1)
		if ix==14: label="RESCUE  /  H-03"
		_tag(p+Vector3(0,-1.64,hz+.038),label,.96,0)
		_tag(p+Vector3(-hx-.04,-1.58,0),"%02d / NL" % (ix+1),.70,-PI*.5)

# Pure stable unit hash for deterministic decoration.
func randf_from_seed(n:int) -> float:
	return fposmod(sin(float(n)*12.9898+37.71)*4385.5453,1.0)

func _facades(p:Vector3,sz:Vector2,style:int) -> void:
	# GPU window facades retain real cornices, downspouts and service balconies
	# close to the camera. Nothing here occupies the centre approach or roof.
	for side in range(4):
		var n:=Vector3.BACK.rotated(Vector3.UP,side*PI*.5)
		var u:=Vector3.RIGHT.rotated(Vector3.UP,side*PI*.5)
		var breadth:=sz.x if side%2==0 else sz.y
		var offset:float=(sz.y if side%2==0 else sz.x)*.5
		var rot:=Basis(Vector3.UP,side*PI*.5)
		var face:=p+n*(offset+.03)
		_press.panes(p+n*offset,rot,breadth,style)
		_part(face+Vector3.DOWN*1.24+n*.03,Vector3(breadth+.14,.135,.19),"dark","b",rot)
		if style%3==0:
			for sg in [-1.,1.]:
				_part(face+u*sg*(breadth*.5-.5)+Vector3.DOWN*11.5+n*.04,Vector3(.25,21.5,.21),"rim","b",rot)
		elif style%3==1:
			_part(face+Vector3.DOWN*4.84+n*.09,Vector3(breadth+.08,.22,.3),"marine","b",rot)
		else:
			_part(face+Vector3.DOWN*3.71+u*4.64+n*.29,Vector3(2.35,.5,.6),"tin","b",rot)
			_part(face+Vector3.DOWN*3.72+u*4.64+n*.60,Vector3(2.21,.4,.025),"soot","b",rot,false,false)
		var drain:=face+u*(breadth*.5-1.02)+Vector3.DOWN*10.8+n*.105
		_part(drain,Vector3(.095,20.0,.11),"rust","b",rot,false,false)


func _hvac(p:Vector3,sz:float) -> void:
	_contact(p,2.7*sz,2.3*sz)
	var s:=Vector3(2.05,1.22,1.72)*sz
	_foundry.place("Chiller",p+Vector3.UP*.12,Vector3.ONE*sz)
	_press.stamp(&"Service",p+Vector3.UP*.12,Vector3.ONE*sz)
	_art_hull(p+Vector3.UP*(s.y*.5+.12),s)

func _art_hull(p:Vector3,size:Vector3,solid:=true,kind:=0) -> void:
	# The art changes, but gameplay volumes and broad shadow proxies are
	# deliberately simple. No second copy of the original surface is drawn.
	if solid: _solid(p,size)
	var step:=PITCH*(3. if kind==0 else 5.)
	var cell:=Vector3i(floori(p.x/step+.5),floori(p.z/step+.5),kind)
	if not _casters.has(cell): _casters[cell]=[]
	_casters[cell].append(Transform3D(Basis.from_scale(size),p))

func _ventcap(p:Vector3) -> void:
	_post(p+Vector3.UP*.29,.52,.58,"steel",true)
	_post(p+Vector3.UP*.60,.85,.14,"dark")
	_post(p+Vector3.UP*.70,.91,.085,"tin")

func _pipes(p:Vector3) -> void:
	# Swept bending radii replace the old square visual pipes on the same supports.
	_press.stamp(&"Return",p)
	for z in [-1.17,.06,1.17]:
		_part(p+Vector3(.23,.24,z),Vector3(1.1,.46,.22),"soot","b",Basis.IDENTITY,true)

func _shed(p:Vector3,style:int) -> void:
	_street.utility(p)
	_press.stamp(&"DripEdge",p)
	_contact(p,4.4,4.25)
	_foundry.place("Annex",p,Vector3.ONE,_tints["wall"+str(style)][1])
	_art_hull(p+Vector3.UP*1.24,Vector3(3.5,2.48,3.35))

func _tank(p:Vector3) -> void:
	_street.tank(p)
	_contact(p,3.75,3.75)
	_foundry.place("Tank",p)
	for xx in [-.78,.78]:
		for zz in [-.78,.78]:
			_art_hull(p+Vector3(xx,.64,zz),Vector3(.17,1.28,.17))
	_art_hull(p+Vector3.UP*2.27,Vector3(2.55,2.5,2.55),false,28)
	_solid(p+Vector3.UP*2.27,Vector3(1.80,2.50,1.80))

func _garden(p:Vector3) -> void:
	_street.planter(p,1)
	_contact(p,4.3,3.7)
	for x in [-1.1,1.1]:
		var t:=p+Vector3(x,0,0)
		_part(t+Vector3.UP*.26,Vector3(1.38,.52,3.10),"rust","b",Basis.IDENTITY,true)
		_part(t+Vector3.UP*.53,Vector3(1.24,.07,2.95),"soil")
		for i in range(7):
			var g:=t+Vector3(_rand.randf_range(-.31,.31),.57,_rand.randf_range(-1.23,1.23))
			var ht:=_rand.randf_range(.26,.69)
			for a in range(3):
				var orient:=Basis(Vector3.UP,a*TAU/3.0)*Basis(Vector3.FORWARD,.28)
				_part(g+Vector3.UP*ht*.42,Vector3(.27,ht,.27),"sage" if i%3==0 else "leaf","c6",orient)

func _hurdle(p:Vector3,h:float,w:float) -> void:
	_street.hurdle(p,h,w)
	_contact(p,w+.85,1.22)
	_foundry.place("Vault",p,Vector3(w,h,1.))
	_press.stamp(&"VaultShoe",p,Vector3(w*.5,h,1.))
	_art_hull(p+Vector3.UP*(h*.5),Vector3(w,h,.52))

func _mast(p:Vector3,h:float) -> void:
	_part(p+Vector3.UP*.15,Vector3(.63,.30,.63),"rim","b",Basis.IDENTITY,true)
	_post(p+Vector3.UP*h*.5,.09,h,"steel")
	for i in range(3):
		_part(p+Vector3(0,h*.70+i*.47,0),Vector3(1.05-i*.11,.046,.05),"tin","b",Basis(Vector3.UP,.35))
	_post(p+Vector3.UP*h,.10,.12,"signal")
	for i in range(3):
		var foot:=p+Vector3(1.50,0,0).rotated(Vector3.UP,i*TAU/3.0)
		_line(foot,p+Vector3.UP*h*.63,.025,.025,"steel",false,false)

func _helipad(p:Vector3) -> void:
	_post(p+Vector3.UP*.008,11.7,.016,"bitumen",false,28)
	for i in range(32):
		var a:=float(i)*TAU/32.0
		var b:=float(i+1)*TAU/32.0
		var va:=Vector3(cos(a),0,sin(a))
		var vb:=Vector3(cos(b),0,sin(b))
		_line(p+va*5.1+Vector3.UP*.030,p+vb*5.1+Vector3.UP*.030,.19,.015,"ivory",false,false)
		if i%4==0:
			_post(p+va*5.63+Vector3.UP*.095,.16,.16,"teal")
	for x in [-1.08,1.08]:
		_part(p+Vector3(x,.038,0),Vector3(.52,.016,3.9),"ivory","b",Basis.IDENTITY,false,false)
	_part(p+Vector3.UP*.039,Vector3(2.1,.02,.51),"ivory","b",Basis.IDENTITY,false,false)

func _chevron(p:Vector3,d:Vector3,width:float) -> void:
	var right:=Vector3(-d.z,0,d.x)
	var peak:=p+d*.42
	_line(p-d*.37-right*width*.5,peak,.13,.017,"paint",false,false)
	_line(p-d*.37+right*width*.5,peak,.13,.017,"paint",false,false)

# Route boards and pavement markings are one transient, non-colliding layer.
# It is replaced only on a gate change, retry or view toggle, never per frame.
var _guidance:Node3D
var _bridge_keys:Dictionary={}
const SIGN_FONT=preload("res://assets/ui-font.otf")

func _sign_text(parent:Node3D, text:String, pos:Vector3, basis:Basis, h:float, color:Color, limit:float=40.0) -> Label3D:
	var sign:=Label3D.new()
	sign.font=SIGN_FONT
	sign.font_size=72
	sign.pixel_size=h/72.0
	sign.text=text
	sign.modulate=color
	sign.outline_size=4
	sign.outline_modulate=Color("14242b")
	sign.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign.double_sided=false
	sign.transform=Transform3D(basis,pos)
	sign.visibility_range_end=limit
	sign.visibility_range_end_margin=3.0
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sign)
	return sign

func _bridge_pair(a:Vector2i,b:Vector2i) -> Vector4i:
	return Vector4i(a.x,a.y,b.x,b.y)

func _cell_at(p:Vector3) -> Vector2i:
	return Vector2i(roundi(p.x/PITCH),roundi(p.z/PITCH))

func _course_board(anchor:Vector3,d:Vector3,tint:String,label:String,assist:bool=false) -> void:
	var basis:=Basis.looking_at(d)
	var span:=2.24 if assist else 2.08
	var face:=anchor+Vector3.UP*.92
	_part(anchor+Vector3.UP*.37,Vector3(.08,.76,.083),"steel","b",basis,false,false)
	_part(anchor+Vector3.UP*.085,Vector3(.56,.17,.42),"dark","b",basis,false,false)
	_part(face,Vector3(span,.58,.084),"dark","b",basis,false,false)
	_part(face+Vector3.UP*.30,Vector3(span+.02,.054,.098),tint,"b",basis,false,false)
	_part(face-Vector3.UP*.30,Vector3(span+.02,.029,.098),"steel","b",basis,false,false)
	_sign_text(_guidance,label,face-d*.062,basis,.322 if assist else .325,Color("fff1d7") if tint=="amber" else Color("c1fff1"),26.)

func _guide_arrow(p:Vector3,d:Vector3,w:float,color:String) -> void:
	var side:=Vector3(-d.z,0,d.x)
	for sg in [-1.,1.]:
		var q:Vector3=p+side*sg*(w*.50)-d*.36
		_line(q-Vector3.UP*.013,p+d*.34-Vector3.UP*.013,.235,.018,"dark",false,false)
		_line(q,p+d*.34,.145,.018,color,false,false)

func _crossing(a:Vector2i,b:Vector2i,assist:bool) -> void:
	var p:Vector3=_centers[a]
	var next:Vector3=_centers[b]
	var d:=Vector3(next.x-p.x,0,next.z-p.z).normalized()
	var right:=Vector3(-d.z,0,d.x)
	var is_bridge:=_bridge_keys.has(_bridge_pair(a,b))
	var tint:="teal" if is_bridge else "amber"
	var extent:float=(_sizes[a].x if absf(d.x)>.5 else _sizes[a].y)*.5
	var beyond:float=(_sizes[b].x if absf(d.x)>.5 else _sizes[b].y)*.5
	var edge:=p+d*extent+Vector3.UP*.043
	var landing:=next-d*beyond+Vector3.UP*.046
	# The painted band is centred 1.3 m before a real edge, not on its lip.
	# At normal sprint speed this leaves about 140 ms before leaving the roof.
	for j in range(2):
		_guide_arrow(edge-d*(2.18+j*.86),d,1.52,tint)
	if not is_bridge:
		var jump:=edge-d*1.3
		for sg in [-1.,1.]:
			_guide_arrow(edge-d*2.93+right*sg*1.23,d,.59,tint)
		_line(jump-right*1.53,jump+right*1.53,.53,.017,"dark",false,false)
		_line(jump-right*1.50+Vector3.UP*.012,jump+right*1.50+Vector3.UP*.012,.285,.024,tint,false,false)
		for side in [-1.,1.]:
			for j in range(3):
				var h:Vector3=jump+right*(1.76+j*.22)*side
				_line(h-d*.27,h+d*.27+right*.14*side,.104,.022,tint,false,false)
			var mark:Vector3=landing+right*1.31*side
			_line(mark,mark+d*1.72,.108,.020,tint,false,false)
			_line(mark+d*1.72,mark+d*1.72-right*.55*side,.113,.020,tint,false,false)
		# Reflective lip on the destination, also visible when looking straight ahead.
		_line(landing-right*1.48-Vector3.UP*.125,landing+right*1.48-Vector3.UP*.125,.081,.115,tint,false,false)
	else:
		for side in [-1.,1.]:
			var side_mark:Vector3=edge+right*1.02*side
			_line(side_mark-d*2.65,side_mark-d*1.17,.104,.025,"teal",false,false)
	var label:="直行过桥" if is_bridge else "黄线起跳"
	if assist:
		label="沿桥直行" if is_bridge else "踩黄线起跳"
	# A pair of cues: a slim instruction board and a contrasting boundary
	# marker. Readable in rain and from a running camera without floating UI.
	_course_board(p+d*(extent-1.13)+right*2.54,d,tint,label,assist)
	var pole:=p+d*(extent-.37)-right*1.85
	_part(pole+Vector3.UP*.39,Vector3(.103,.78,.103),"dark","b",Basis.IDENTITY,false,false)
	_part(pole+Vector3.UP*.70,Vector3(.119,.22,.119),tint,"b",Basis.IDENTITY,false,false)
	if assist and not is_bridge:
		for sg in [-1.,1.]:
			for j in range(5):
				var base:Vector3=p+d*(j*.93+.61)+Vector3.UP*.045+right*sg*1.17
				_line(base,base+d*.45,.11,.023,"amber",false,false)

func set_guidance(route:Dictionary,current:int,enabled:bool,falls:int=0) -> void:
	if is_instance_valid(_guidance):
		_guidance.hide()
		_guidance.queue_free()
		_guidance=null
	if not enabled or not route.has("gates") or current<0 or current>=route.gates.size(): return
	var from:Vector3=route.spawn if current==0 else route.gates[current-1]
	var a:=_cell_at(from)
	var b:=_cell_at(route.gates[current])
	if a==b or not _centers.has(a) or not _centers.has(b): return
	var step:=(b-a).sign()
	if step.x!=0 and step.y!=0: return
	_guidance=Node3D.new()
	_guidance.name="CourseMarking"
	add_child(_guidance)
	_zone="live"
	_distance=0.
	while a!=b:
		_crossing(a,a+step,falls>0)
		a+=step
	# Preview the next turn just outside the gate. Incoming and outgoing
	# axes remain clear; these are signs only, never invisible collision boxes.
	if current+1<route.gates.size():
		var out:=(_cell_at(route.gates[current+1])-b).sign()
		if step.x*out.x+step.y*out.y==0 and out.length_squared()==1:
			var d:=Vector3(step.x,0,step.y)
			var exit:=Vector3(out.x,0,out.y)
			var side:=Vector3(-d.z,0,d.x)
			var origin:Vector3=_centers[b]
			var anchor:=origin+d*.13-exit*3.52
			_course_board(anchor,d,"amber","向右转" if exit.dot(side)>0. else "向左转")
			_guide_arrow(origin+exit*2.91+Vector3.UP*.046,exit,1.42,"amber")
	_flush(_guidance)

func _station_mark(p:Vector3,k:Vector2i,index:int) -> void:
	# A permanently engraved survey station remains after collecting its
	# windmark. Colored notches identify the district, not a missing gate.
	var district:=_district(k)
	var ink:String=["ceramic","marine","oxide","ochre","patina"][district]
	var center:=p+Vector3.UP*.024
	for j in range(4):
		var d:=Vector3.FORWARD.rotated(Vector3.UP,j*PI*.5)
		var across:=d.cross(Vector3.UP)
		var pos:=center+d*1.51
		_line(pos-across*.76,pos+across*.76,.12,.016,ink,false,false)
		_line(pos+across*.50,pos+across*.50-d*.19,.08,.021,"ivory",false,false)
		_line(pos-across*.50,pos-across*.50-d*.19,.08,.021,"ivory",false,false)
	var rot:=Basis(Vector3.RIGHT,-PI*.5)
	_part(center+Vector3.BACK*2.12,Vector3(3.32,.028,.57),"dark","b",Basis.IDENTITY,false,false)
	_part(center+Vector3.BACK*2.12-Vector3.RIGHT*1.53,Vector3(.17,.038,.59),ink,"b",Basis.IDENTITY,false,false)
	_sign_text(self,"%s   /   %02d" % [DISTRICTS[district],index+1],center+Vector3.BACK*2.12+Vector3.UP*.030,rot,.32,Color("e7e2c3"),18.)

func _tag(p:Vector3,txt:String,h:float,angle:float) -> void:
	var t:=Label3D.new()
	t.text=txt
	t.font_size=64
	t.pixel_size=h/64.0
	t.outline_size=0
	t.modulate=Color("fff2cf")
	t.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.double_sided=false
	t.position=p
	t.rotation.y=angle
	t.visibility_range_end=85
	t.visibility_range_end_margin=12
	add_child(t)

func _links() -> void:
	# A few easy bridges alternate with real jumps. Cyan catwalks give the side roofs independent long routes.
	for z in range(-RADIUS,RADIUS+1):
		for x in range(-RADIUS,RADIUS+1):
			var k:=Vector2i(x,z)
			for delta in [Vector2i.RIGHT,Vector2i.DOWN]:
				var k2:Vector2i=k+delta
				if not _centers.has(k2): continue
				var ai:=CORE.find(k)
				var bi:=CORE.find(k2)
				var marked:=ai>=0 and bi>=0 and absi(ai-bi)==1
				var n:=mini(ai,bi)
				var val:=posmod(31*x+13*z+delta.x*7,11)
				if marked:
					if n in [0,5,10,12]: _bridge(k,k2,true,n==0)
				elif val<3 or absf(_centers[k].y-_centers[k2].y)>.92:
					_bridge(k,k2,false,false)

func _bridge(a:Vector2i,b:Vector2i,mainline:bool,starter:bool) -> void:
	var pa:Vector3=_centers[a]
	var pb:Vector3=_centers[b]
	var sa:Vector2=_sizes[a]
	var sb:Vector2=_sizes[b]
	var dd:=Vector3(pb.x-pa.x,0,pb.z-pa.z).normalized()
	var right:=Vector3(-dd.z,0,dd.x)
	var ha:float=(sa.x if absf(dd.x)>.5 else sa.y)*.5
	var hb:float=(sb.x if absf(dd.x)>.5 else sb.y)*.5
	# Extended anchors limit slope; top surface meets roof, even at a difference in height.
	var ea:=pa+dd*(ha-.85)
	var eb:=pb-dd*(hb-.85)
	var deck_width:=2.80 if starter else (2.16 if mainline else 1.4)
	_bridge_keys[_bridge_pair(a,b)]=true
	_bridge_keys[_bridge_pair(b,a)]=true
	bridges.append({"a":pa+Vector3.UP*.10,"b":pb+Vector3.UP*.10,"mainline":mainline})
	_distance=0.0
	_use_zone(a)
	_body_at((ea+eb)*.5,"Link_%d_%d_%d" % [a.x+4,a.y+5,b.x-a.x])
	_line(ea-Vector3.UP*.045,eb-Vector3.UP*.045,deck_width,.10,"vent",true)
	_press.beam(ea,eb,deck_width)
	for side in [-1,1]:
		var aa:Vector3=ea+right*side*(deck_width*.5-.07)
		var bb:Vector3=eb+right*side*(deck_width*.5-.07)
		_line(aa+Vector3.UP*.024,bb+Vector3.UP*.024,.085,.035,"teal",false,false)
	# Decks and their reflective borders remain visible at any distance.
	_distance=235.0
	for side in [-1,1]:
		var aa:Vector3=ea+right*side*(deck_width*.5-.07)
		var bb:Vector3=eb+right*side*(deck_width*.5-.07)
		_line(aa-Vector3.UP*.25,bb-Vector3.UP*.25,.11,.22,"steel")
		for i in range(4):
			var u:=i/3.0
			_post(aa.lerp(bb,u)+Vector3.UP*.055,.08,.035,"tin",false,6)
	for i in range(7):
		var p:=ea.lerp(eb,(i+.5)/7.)
		_line(p-right*(deck_width*.5-.18)+Vector3.UP*.022,p+right*(deck_width*.5-.18)+Vector3.UP*.022,.035,.022,"soot",false,false)

func _contact(p:Vector3,w:float,d:float) -> void:
	_part(p+Vector3.UP*.012,Vector3(w,d,1),"contact","q",Basis(Vector3.RIGHT,-PI*.5),false,false)

func _make_fabric() -> Mesh:
	var strip:=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(16):
		for corner in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			var u:float=(i+corner.x)/16.0
			strip.set_uv(Vector2(u,corner.y))
			strip.set_normal(Vector3.BACK)
			strip.add_vertex(Vector3(1.53*u,-corner.y*.56,0))
	return strip.commit()

func _pennant(p:Vector3,h:float) -> void:
	_part(p+Vector3.UP*.12,Vector3(.44,.24,.44),"rim","b",Basis.IDENTITY,true)
	_post(p+Vector3.UP*h*.5,.068,h,"steel",false,6)
	_part(p+Vector3.UP*(h-.13),Vector3.ONE,"fabric","flag",Basis(Vector3.UP,.33),false,false)
	_post(p+Vector3.UP*h,.085,.11,"lamp",false,6)

func _start_mark(p:Vector3) -> void:
	for i in range(-4,5):
		_part(p+Vector3(i*.44,.014,2.8+(i%2)*.22),Vector3(.42,.017,.205),"ivory","b",Basis.IDENTITY,false,false)
	for j in range(3):
		_chevron(p+Vector3(0,.021,-4.6-j*1.13),Vector3.FORWARD,1.50)

func _takeoff_lane(p:Vector3) -> void:
	_press.stamp(&"StartApron",p)
	# Short worn strips to frame the starting pad, leaving the sightline open.
	for side in [-1.,1.]:
		var q:=p+Vector3(side*1.44,.026,0)
		_line(q+Vector3.BACK*6.32,q+Vector3.BACK*4.43,.113,.020,"paint",false,false)
		_line(q+Vector3.BACK*6.32,q+Vector3.BACK*6.32+Vector3.LEFT*side*.57,.125,.021,"paint",false,false)
		for j in range(10):
			var a:=q+Vector3.FORWARD*(j*1.01-3.60)
			_line(a,a+Vector3.FORWARD*.42,.082,.021,"ivory" if j%3 else "paint",false,false)
		for j in range(4):
			var a:=p+Vector3(side*(1.13+j*.21),.036,1.)
			_part(a,Vector3(.112,.016,.70),"paint","b",Basis(Vector3.UP,-.52*side),false,false)
	_chevron(p+Vector3(0,.027,2.3),Vector3.FORWARD,1.06)
	_chevron(p+Vector3(0,.027,1.52),Vector3.FORWARD,1.06)

func _training_wall(p:Vector3) -> void:
	_contact(p,1.38,12.31)
	_foundry.place("BankWall",p)
	_press.stamp(&"LoadWall",p)
	_art_hull(p+Vector3.UP*2.3,Vector3(.5,4.6,11.50))

func _underpass(p:Vector3) -> void:
	_contact(p,3.29,1.25)
	_foundry.place("SlideGate",p)
	_press.stamp(&"TensionGate",p)
	for s in [-1.,1.]:
		_art_hull(p+Vector3(s*1.12,.73,0),Vector3(.21,1.46,.73))
	_art_hull(p+Vector3.UP*1.35,Vector3(2.58,.50,.75))

func _container(p:Vector3,coat:String,scale_factor:float) -> void:
	_street.freight(p,scale_factor,coat)
	var s:=scale_factor
	_contact(p,5.1*s,2.95*s)
	_foundry.place("Freight",p,Vector3.ONE*s,_tints[coat][1])
	_art_hull(p+Vector3.UP*1.03*s,Vector3(4.15,2.06,2.30)*s)

# A single generated leaf-cluster mask is shared by every planter. The tilted
# cards splay around branches rather than rotating to face the camera.

func _leaf_texture() -> ImageTexture:
	var image:=Image.create(192,192,false,Image.FORMAT_RGBA8)
	image.fill(Color(.80,.84,.77,0.0))
	var rng:=RandomNumberGenerator.new()
	rng.seed=211234
	for i in range(470):
		var angle:=rng.randf_range(-PI,PI)
		var center:=Vector2(96,96)+Vector2.from_angle(angle)*rng.randf_range(5.,82.)
		var axis:=Vector2.from_angle(angle+rng.randf_range(-1.1,1.1))
		var side:=axis.orthogonal()
		var extent:=rng.randf_range(5.3,14.0)
		var shade:=rng.randf_range(.54,1.)
		var pigment:=Color(shade,shade,.84*shade,1.)
		for y in range(-13,14):
			for x in range(-13,14):
				var d:=Vector2(x,y)/extent
				if absf(d.dot(side))*.98+pow(absf(d.dot(axis)),1.76)*.42<.42:
					image.set_pixel(int(center.x)+x,int(center.y)+y,pigment)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _crown_mesh(cards:int=15) -> Mesh:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(cards):
		var u:=float(i)/(cards-1)
		var pole:=Vector3(cos(i*2.4),.22+u*.56,sin(i*2.4)).normalized()
		var side:=pole.cross(Vector3.UP).normalized()
		var up:=side.cross(pole).normalized()
		var origin:=pole*sqrt(1.-u)*.43+Vector3.UP*(u-.47)*.74
		for st in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			mesh.set_uv(st)
			mesh.set_normal(pole)
			mesh.add_vertex(origin+side*(st.x-.50)*.74+up*(.5-st.y)*.87)
	mesh.index()
	return mesh.commit()

func _tree(p:Vector3,h:float) -> void:
	_street.planter(p,0)
	_contact(p,3.30,3.23)
	_part(p+Vector3.UP*.34,Vector3(2.27,.68,2.15),"wall2","b",Basis.IDENTITY,true)
	_part(p+Vector3.UP*.68,Vector3(2.04,.058,1.95),"soil")
	_post(p+Vector3.UP*h*.34,.235,h*.69,"bark",true,6)
	for j in range(7):
		var a:float=j*2.399
		var hand:=Vector3(cos(a),0,sin(a))
		var target:=p+hand*(1.-j/7.)*.32*h+Vector3.UP*(.60+.065*j)*h
		var start:=p+Vector3.UP*h*(.30+j*.04)
		_line(start,target,.088,.10,"bark")
		var mat:String=["spruce","moss","leaf","sage","moss","sage","lemon"][j]
		_part(target,Vector3(.46,.33,.51)*h,mat,"canopy",Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.07*j))

func _greenhouse(p:Vector3) -> void:
	_press.stamp(&"Orangery",p)
	_street.greenhouse(p)
	_contact(p,4.59,4.18)
	_part(p+Vector3.UP*1.05,Vector3(3.8,2.1,3.47),"glass","b",Basis.IDENTITY,true)
	for side in [-1.,1.]:
		_part(p+Vector3(0,2.45,.87*side),Vector3(4.07,.12,1.91),"glass","b",Basis(Vector3.RIGHT,.37*side),true)
		for j in range(5):
			var x:=j*.95-1.90
			_part(p+Vector3(x,1.04,1.76*side),Vector3(.088,2.1,.09),"ceramic")
			_line(p+Vector3(x,2.09,1.76*side),p+Vector3(x,2.81,0),.091,.109,"ceramic")
		for y in [.19,1.1,2.09]:
			_part(p+Vector3(0,y,1.755*side),Vector3(3.86,.075,.06),"ceramic")
	_part(p+Vector3.UP*2.86,Vector3(4.08,.12,.12),"ceramic")
	_part(p+Vector3.UP*2.08,Vector3(3.91,.091,3.6),"lamp")

func _pergola(p:Vector3) -> void:
	_street.planter(p,2)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			_part(p+Vector3(sx*1.60,1.24,sz*1.60),Vector3(.15,2.48,.15),"copper","b",Basis.IDENTITY,true)
		_part(p+Vector3(sx*1.60,2.46,0),Vector3(.20,.15,3.86),"bark")
	for i in range(9):
		_part(p+Vector3(0,2.63,(i-4)*.44),Vector3(3.98,.15,.28),"copper")
	_solid(p+Vector3.UP*2.61,Vector3(3.98,.21,3.80))
	_part(p+Vector3(0,.37,-1.50),Vector3(2.3,.74,.66),"bark","b",Basis.IDENTITY,true)
	_part(p+Vector3(0,.78,-1.50),Vector3(2.41,.09,.72),"sage")

func _solar_pair(p:Vector3) -> void:
	_contact(p,4.69,3.42)
	for j in range(2):
		var mid:=p+Vector3(0,.72,j*1.54-.77)
		var tilt:=Basis(Vector3.RIGHT,.34)
		_press.stamp(&"Silica",mid,Vector3.ONE,tilt)
		_part(mid,Vector3(3.69,.115,1.52),"panel","b",tilt,true)
		for i in range(7):
			_part(mid+Vector3((i-3)*.61,.063,0),Vector3(.038,.04,1.52),"tin","b",tilt)
		for side in [-1.,1.]:
			_part(mid+tilt*Vector3(0,.065,.741*side),Vector3(3.72,.054,.048),"tin","b",tilt)
			_part(mid+Vector3(1.43*side,-.35,0),Vector3(.099,.70,.10),"dark")

func _array(p:Vector3) -> void:
	_part(p+Vector3.UP*.64,Vector3(1.9,1.28,1.9),"wall1","b",Basis.IDENTITY,true)
	for i in range(4):
		var y:=i*1.08+1.2
		_post(p+Vector3.UP*y,.19,2.1,"steel")
		for side in [-1.,1.]:
			_part(p+Vector3(side*.53,y+.45,0),Vector3(.72,.88,.15),"ceramic","b",Basis(Vector3.UP,side*.45))
	_post(p+Vector3.UP*5.58,.15,.21,"signal",false,6)

func _radio(p:Vector3,h:float) -> void:
	_foundry.place("Relay",p,Vector3(1.,h/31.5,1.))
	_art_hull(p+Vector3.UP*.77,Vector3(3.65,1.54,3.65))
	_solid(p+Vector3.UP*h*.4,Vector3(2.42,h*.8,2.42))
	# Tapered mast shadow, preserving the hollow nature of the lattice.
	for i in 4:
		var spoke:=Vector3(1.0,0,1.0).rotated(Vector3.UP,PI*.5*i)
		_art_hull(p+spoke+Vector3.UP*(.398*h),Vector3(.19,.796*h,.19),false)

func _crane(p:Vector3,yaw:float) -> void:
	var prior:=_distance
	_distance=0.0
	_part(p+Vector3.UP*.60,Vector3(3.6,1.2,3.6),"wall0","b",Basis.IDENTITY,true)
	_solid(p+Vector3.UP*9.8,Vector3(1.74,19.6,1.74))
	var axis:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var across:=axis.cross(Vector3.UP)
	var rot:=Basis(Vector3.UP,yaw)
	for j in range(4):
		var a0:=Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5)
		var a1:=a0.cross(Vector3.UP)
		var u:Vector3=p+(a0+a1)*.86
		var v:Vector3=p+(a0-a1)*.86
		_line(u,u+Vector3.UP*20.,.23,.23,"ochre")
		for i in range(10):
			var h:=i*1.93
			_line(u+Vector3.UP*h,v+Vector3.UP*h,.14,.14,"ochre")
			if i%2==0: _line(u+Vector3.UP*h,v+Vector3.UP*(h+1.93),.14,.13,"ochre")
			else: _line(v+Vector3.UP*h,u+Vector3.UP*(h+1.93),.14,.13,"ochre")
	var cab:=p+Vector3.UP*19.7
	_press.stamp(&"Cabin",p,Vector3.ONE,rot)
	_part(cab,Vector3(4.67,.57,3.18),"dark","b",rot)
	_part(cab+axis*1.62+Vector3.UP*1.11,Vector3(1.78,1.79,2.38),"glass","b",rot)
	_part(cab+axis*1.62+Vector3.UP*2.03,Vector3(1.9,.12,2.5),"ochre","b",rot)
	var pivot:=cab+Vector3.UP*2.26
	var head:=pivot+Vector3.UP*5.9
	var front:=pivot+axis*18.0
	var rear:=pivot-axis*7.6
	for s in [-1.,1.]:
		var side:Vector3=across*s*.79
		_line(rear+side,front+side,.17,.17,"ochre")
		_line(pivot-axis*2.1+side,head,.24,.24,"ochre")
		_line(pivot+axis*1.5+side,head,.21,.21,"ochre")
		for j in range(16):
			var a:=rear+axis*(1.60*j)
			_line(a+side,a+axis*.80+Vector3.UP*1.28,.124,.13,"ochre")
			_line(a+axis*.80+Vector3.UP*1.28,a+axis*1.60+side,.124,.13,"ochre")
	_line(rear+Vector3.UP*1.28,front+Vector3.UP*1.28,.173,.173,"ochre")
	_line(head,front+Vector3.UP*1.27,.064,.064,"dark")
	_line(head,rear+Vector3.UP*1.27,.075,.075,"dark")
	_part(rear-Vector3.UP*.83,Vector3(3.09,1.64,2.01),"rim","b",rot)
	for i in range(2):
		var rope:=front-axis*(2.7+i*.56)
		_line(rope,rope-Vector3.UP*10.9,.047,.047,"soot")
	_part(front-axis*2.98-Vector3.UP*10.95,Vector3(.88,.81,.57),"ochre","b",rot)
	_post(head,.27,.28,"signal")
	_post(front+Vector3.UP*1.28,.24,.27,"signal")
	_distance=prior

func _backdrop() -> void:
	_zone="streets"
	_distance=0.
	_part(Vector3(0,FLOOR_Y-.61,0),Vector3(1250,1,1250),"asphalt","b",Basis.IDENTITY,false,false)
	for i in range(-11,11):
		var v:float=(i+.5)*PITCH
		for l in range(-27,28):
			_part(Vector3(v,FLOOR_Y-.091,l*8.),Vector3(.10,2.42,1.),"ivory","q",Basis(Vector3.RIGHT,-PI*.5),false,false)
			_part(Vector3(l*8.,FLOOR_Y-.09,v),Vector3(2.42,.10,1.),"ivory","q",Basis(Vector3.RIGHT,-PI*.5),false,false)
	# Silhouette remains outside playable limits; no distant scenery inside
	# the 447 m district. A belt of low buildings is backed by stepped towers.
	for iz in range(-17,18):
		for ix in range(-17,18):
			var ring:=maxi(absi(ix),absi(iz))
			if ring<10 or (ring>11 and _rand.randf()<.43): continue
			var x:=ix*25.0+_rand.randf_range(-3.1,3.1)
			var z:=iz*25.0+_rand.randf_range(-3.1,3.1)
			var sx:=_rand.randf_range(13.7,22.0)
			var sz:=_rand.randf_range(14.7,21.0)
			var h:=_rand.randf_range(-4.2,13.0+(ring-10)*12.2)
			if z<0. and x>0. and absf(x/(-z)-.43)<.23: h*=.34
			if (ix==0 and iz==-12) or (ix==9 and iz==-11) or (ix==-9 and iz==-11) or (ix==-11 and iz==-5): h=120.0
			if (ix==3 and iz==-10) or (ix==4 and iz==-10): h=21.
			# The four sides of the ring have separate bounds; a view towards
			# one district never submits the opposite skyline behind the camera.
			_zone="horizon"+str(signi(ix)*2 if absi(ix)>absi(iz) else signi(iz))
			var index:=_rand.randi_range(0,5)
			var base:=Vector3(x,(h+FLOOR_Y)*.5,z)
			_part(base,Vector3(sx,h-FLOOR_Y,sz),"skin"+str(index),"b",Basis.IDENTITY,false,false)
			var top:=Vector3(x,h,z)
			_part(top+Vector3.UP*.21,Vector3(sx+.36,.48,sz+.36),"soot","b",Basis.IDENTITY,false,false)
			if h>41.:
				for y in [.44,.75,.94]:
					_part(Vector3(x,y*h,z),Vector3(sx+.47,.66,sz+.47),"dark","b",Basis.IDENTITY,false,false)
				var kit:="Shale"
				if h>=119.: kit="Lantern"
				elif h>66.: kit="Spire" if posmod(ix*7+iz*31,3)!=0 else "Lantern"
				_foundry.place(kit,top+Vector3.UP*.454,Vector3(sx/20.,1.,sz/20.))
				_press.skyline(top,sx,sz,ix,iz)
				if h>66.0:
					for d in [-1.,1.]:
						_part(Vector3(x+d*sx*.48,h*.64,z),Vector3(.63,h*.72,sz+.58),"marine","b",Basis.IDENTITY,false,false)
			elif _rand.randf()>.37:
				_part(top+Vector3.UP*1.46,Vector3(sx*.51,3.0,sz*.54),"far"+str(index%3),"b",Basis.IDENTITY,false,false)

# Four disused elevated rail spurs. Clear the two central approaches to each
# roof, support every span physically and keep the routes open at street level.
const HIGH_LINES := [
	[Vector2i(-2,3),Vector2i(-2,-3)],
	[Vector2i(5,3),Vector2i(5,-3)],
	[Vector2i(-9,3),Vector2i(-5,3)],
	[Vector2i(-3,6),Vector2i(4,6)]
]
var highlines:Array[Dictionary]=[]
var _high_cells:Dictionary={}

func _reserve_highlines() -> void:
	for i in HIGH_LINES.size():
		var cells:=Routes.cells(HIGH_LINES[i])
		var first:Vector3=_centers[cells.front()]
		var last:Vector3=_centers[cells.back()]
		var d:=(last-first)
		d.y=0.
		d=d.normalized()
		var across:=Vector3(-d.z,0,d.x)
		var level:float=maxf(first.y,last.y)
		for k in cells:
			_high_cells[k]=across
			level=maxf(level,_centers[k].y)
		level+=5.62
		var entry:=first+across*4.5-d*6.70
		var exit:=last+across*4.5+d*6.70
		var a:=first+across*4.5+d*6.62
		var b:=last+across*4.5-d*6.62
		a.y=level
		b.y=level
		highlines.append({"entry":entry,"exit":exit,"a":a,"b":b,"axis":d,"across":across,"cells":cells,"gap":i%2==1})

func _highline_detail(p:Vector3,k:Vector2i) -> void:
	var across:Vector3=_high_cells[k]
	var d:=Vector3(across.z,0,-across.x)
	var q:=p-across*5.63
	_hvac(q+d*5.4,.96)
	if posmod(k.x+k.y,3)==1:
		_tree(q-d*5.5,3.84)
	else:
		_ventcap(q-d*5.8)
		_ventcap(q-d*4.44)

func _rail_spurs() -> void:
	_distance=0.
	_zone="transit"
	for index in highlines.size():
		var rail:=highlines[index]
		var a:Vector3=rail.a
		var b:Vector3=rail.b
		var d:Vector3=rail.axis
		var across:Vector3=rail.across
		_body_at(a,"HighLine%02d"%index)
		_rail_span(rail.entry,a,2.63)
		_rail_span(b,rail.exit,2.63)
		var mid:=(a+b)*.5
		if rail.gap:
			_rail_span(a,mid-d*1.52,2.16)
			_rail_span(mid+d*1.52,b,2.16)
			for side in [-1.,1.]:
				var edge:Vector3=mid+d*(side*1.70)+Vector3.UP*.014
				_line(edge-across*1.04,edge+across*1.04,.22,.024,"amber",false,false)
				_chevron(edge+d*side*1.05,-d*side,1.21)
		else:
			_rail_span(a,b,2.20)
		for k in rail.cells:
			var p:Vector3=_centers[k]
			for side in [-1.,1.]:
				var anchor:Vector3=p+across*4.5+d*(side*4.3)
				if k==rail.cells.front() or k==rail.cells.back():
					continue
				if rail.gap and absf((anchor-mid).dot(d))<2.1: continue
				var top:=anchor
				top.y=a.y-.11
				_line(anchor,top,.55,.55,"wall4",true)
				_line(top-across*1.26,top+across*1.26,.65,.49,"ochre")
				_line(top-Vector3.UP*1.60,top+d*1.75,.21,.21,"steel")
				_line(top-Vector3.UP*1.60,top-d*1.75,.21,.21,"steel")
				_contact(anchor,1.55,1.55)
				for sg in [-1.,1.]:
					var mark:Vector3=top+across*sg*1.2
					_post(mark+Vector3.UP*.57,.08,1.20,"dark",false,6)
					_post(mark+Vector3.UP*1.22,.09,.25,"teal",false,6)
		for end in [rail.entry,rail.exit]:
			var inward:=d if end==rail.entry else -d
			for side in [-1.,1.]:
				var foot:Vector3=end+across*side*1.29
				_post(foot+Vector3.UP*.62,.14,1.24,"oxide",false,6)
				_post(foot+Vector3.UP*1.30,.16,.17,"teal",false,6)
			_chevron(end-inward*.91+Vector3.UP*.024,inward,1.37)

func _rail_span(a:Vector3,b:Vector3,w:float) -> void:
	var axis:=(b-a).normalized()
	var across:=Vector3(-axis.z,0,axis.x).normalized()
	var down:=axis.cross(across).normalized()
	_line(a+down*.091,b+down*.091,w,.19,"vent",true)
	_press.beam(a,b,w)
	for side in [-1.,1.]:
		var offset:Vector3=across*side*(w*.5-.07)
		_line(a+offset-down*.019,b+offset-down*.019,.111,.029,"teal",false,false)
		_line(a+offset+down*.24,b+offset+down*.24,.145,.31,"dark")
	var n:=ceili(a.distance_to(b)/2.5)
	for i in range(n):
		var q:=a.lerp(b,(i+.5)/float(n))-down*.013
		_line(q-across*(w*.5-.18),q+across*(w*.5-.18),.071,.016,"soot",false,false)
