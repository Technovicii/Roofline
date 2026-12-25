extends Node3D
## Shared language for three independently authored neighborhoods. Map data is
## geography only; there is no checkpoint graph, auto-routing, or race spline.
const BoxBatches = preload("res://game/openstory/box_batches.gd")
const Cast = preload("res://game/v6_cast.gd")
const FONT = preload("res://assets/ui-font.otf")
const WaterSurface = preload("res://game/openstory/water.gdshader")
const MODELS := [
	["boss","florist","zhou","xuyao","aqi","gubo"],
	["worker","father","mother","zhou","boss","gubo"],
	["gubo","shenheng","xuyao","linran","mother","worker"]
]
# Occupation-specific Blender wardrobe, still keyed to the original face
# and rig. Cast.make falls back to the original if a variant is missing.
const WORKWEAR := [
	{"optional_npc2":"Tao","local2":"Guo"},
	{"local1":"Meng","local2":"Bao"},
	{"optional_npc":"Fang","optional_npc2":"Su","local1":"Deng","local2":"Yi"}
]
const NPC_IDS := ["coordinator","contact","optional_npc","optional_npc2","local1","local2"]
# Surveyed street-facing headings, clockwise from north. In NPC_IDS
# order: welcome the arrival, face the square, watch the local work lanes.
# Meng faces the west aisle rather than the cabinet beside his stall.
const STREET_BEARINGS := [
	[215.,225.,146.,281.,90.,268.],
	[185.,101.,103.,270.,248.,56.],
	[169.,180.,125.,215.,183.,168.]
]
const POINT_IDS := [["task_a","task_b"],["optional_a","optional_b"],["optional2_a","optional2_b"]]
const COLORS := [Color("#ffc78c"), Color("#88dfda"), Color("#c8bbff")]

var location := 0
var bounds := Vector2(75.0,75.0)
var fall_y := -7.0
var spawn_heading := Vector3.ZERO
var view_heading := Vector3(.55,0,1.)
var anchors: Dictionary = {}
var residents: Dictionary = {}
var portrait_light=preload("res://game/openstory/speaker_fill.gd").new()
var _return_to_work: Dictionary[String,float] = {}
var marks: Dictionary = {}
var equipment: Dictionary = {}
var counter=preload("res://game/openstory/counter_pair.gd").new()
var atlas: Array[Dictionary] = []
var outcomes := [[],[],[]]
var _atlas_repairs := [[],[],[]]
var _materials: Dictionary = {}
var _cube := BoxMesh.new()
var _water_mat := ShaderMaterial.new()
var _static: StaticBody3D
var _geo: Node3D
var _static_shape_pool := {}
var _pool_static_shapes := true
var vista: Node3D
var box_batch_stats: Dictionary = {}

func build(index: int, data: Dictionary) -> bool:
	if not build_geography(index): return false
	build_people(data)
	finish_build()
	return true

func build_geography(index: int) -> bool:
	location = index
	_pool_static_shapes = OS.get_environment("ROOFLINE_UNIQUE_STATIC_SHAPES")!="1"
	name = "OpenDistrict_%02d" % index
	_static = StaticBody3D.new()
	_static.name = "DistrictCollision"
	add_child(_static)
	_geo = Node3D.new()
	_geo.name = "DistrictArt"
	add_child(_geo)
	_water_mat.shader = WaterSurface
	var path: String = ["market","harbor","station"][index]
	var scene_script := load("res://game/openstory/%s.gd" % path) as Script
	if scene_script == null or not scene_script.can_instantiate(): return false
	var builder: Object=scene_script.new()
	builder.build(self)
	if builder.has_method("guidebook"): set_meta("v64_guidebook",builder.guidebook())
	if ResourceLoader.exists("res://game/openstory/vista.gd"):
		vista=load("res://game/openstory/vista.gd").new()
		if is_instance_valid(vista): add_child(vista)
	return anchors.has("spawn") and anchors.has("coordinator")

func build_people(data: Dictionary) -> void:
	_actors(data)
	_objectives(data)
	if anchors.has("lookout"):
		var at: Vector3 = anchors.lookout
		_mesh(at+Vector3.UP*.010,Vector3(.79,.023,.40),Color("#393536"))
		_mesh(at+Vector3.UP*.027,Vector3(.69,.018,.30),Color("#b69c74"))
		_mesh(at+Vector3.UP*.039,Vector3(.26,.013,.056),Color("#e5c68c"),Basis.IDENTITY,true)


func finish_build() -> void:
	if OS.get_environment("ROOFLINE_NO_BOX_BATCH")!="1":
		box_batch_stats=BoxBatches.compact(_geo,_cube)

func anchor(id: String, point: Vector3) -> void:
	anchors[id] = point

func ground(point: Vector3) -> Vector3:
	return point + Vector3.UP * 0.055

func _mat(tint: Color, glow := false) -> StandardMaterial3D:
	var key := tint.to_html() + str(glow)
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = .79
		if glow:
			m.emission_enabled = true
			m.emission = tint
			m.emission_energy_multiplier = .68
		_materials[key] = m
	return _materials[key]

func collider(at: Vector3, size: Vector3, orientation := Basis.IDENTITY) -> CollisionShape3D:
	# Every owner still has its own transform and disabled state. Only
	# exactly-sized immutable resources are shared; no quantizing ledges or
	# ramps. Moving lifts and baskets own their shapes separately.
	var shape: BoxShape3D = _static_shape_pool.get(size)
	if shape==null:
		shape = BoxShape3D.new()
		shape.size = size
		if _pool_static_shapes: _static_shape_pool[size] = shape
	var n := CollisionShape3D.new()
	n.shape = shape
	n.transform = Transform3D(orientation,at)
	_static.add_child(n)
	return n

func _mesh(at: Vector3, size: Vector3, tint: Color, orientation := Basis.IDENTITY, glow := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _cube
	n.material_override = _mat(tint,glow)
	n.transform = Transform3D(orientation.scaled_local(size),at)
	if glow or minf(size.x,minf(size.y,size.z)) < .13:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geo.add_child(n)
	return n

func block(at: Vector3, size: Vector3, tint: Color, solid := true) -> MeshInstance3D:
	if solid:
		collider(at,size)
		if size.x > 1.35 and size.z > 1.35:
			atlas.append({"a":Vector2(at.x-size.x*.5,at.z-size.z*.5),"b":Vector2(at.x+size.x*.5,at.z+size.z*.5),"level":at.y+size.y*.5})
	return _mesh(at,size,tint)

func _ramp_data(a: Vector3, b: Vector3, width: float, thickness: float) -> Dictionary:
	var z := (b-a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	if x.length_squared() < .5: x = Vector3.RIGHT
	var y := z.cross(x).normalized()
	return {"center":(a+b)*.5-y*thickness*.5,"size":Vector3(width,thickness,a.distance_to(b)),"basis":Basis(x,y,z)}

func _surface_mark(a: Vector3, b: Vector3, width: float, kind: String, show_now := true) -> Dictionary:
	var from := Vector2(a.x,a.z)
	var to := Vector2(b.x,b.z)
	var side := (to-from).normalized().orthogonal() * width * .5
	var panel := {
		"a": Vector2(minf(from.x,to.x)-width*.5,minf(from.y,to.y)-width*.5),
		"b": Vector2(maxf(from.x,to.x)+width*.5,maxf(from.y,to.y)+width*.5),
		"poly": PackedVector2Array([from-side,from+side,to+side,to-side]),
		"level":maxf(a.y,b.y)-.02,
		"kind":kind,
		"show":show_now
	}
	atlas.append(panel)
	return panel

func ramp(a: Vector3, b: Vector3, width: float, tint: Color) -> MeshInstance3D:
	var d := _ramp_data(a,b,width,.25)
	collider(d.center,d.size,d.basis)
	_surface_mark(a,b,width,"rise")
	return _mesh(d.center,d.size,tint,d.basis)

func rail(a: Vector3, b: Vector3, tint: Color) -> MeshInstance3D:
	var d := _ramp_data(a,b,.055,.055)
	return _mesh(d.center,d.size,tint,d.basis)

func prop(path: String, at: Vector3, stretch := Vector3.ONE, angle := 0.0) -> Node3D:
	var n: Node3D
	if ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null: n = scene.instantiate() as Node3D
	if not is_instance_valid(n): n = Node3D.new()
	n.position = at
	n.scale = stretch
	n.rotation.y = angle
	_geo.add_child(n)
	return n

func sign(caption: String, at: Vector3, tint := Color.WHITE, size := 32) -> Label3D:
	var n := Label3D.new()
	n.position = at
	n.text = caption
	n.font = FONT
	n.font_size = size
	n.pixel_size = .0065
	n.modulate = tint
	n.outline_size = 7
	n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	n.double_sided = true
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_geo.add_child(n)
	return n

func water(at: Vector3, size: Vector2) -> MeshInstance3D:
	var m := PlaneMesh.new()
	m.size = size
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = _water_mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	_geo.add_child(n)
	return n

func outcome(task: int, n: Node3D) -> void:
	if task not in [0,1,2]: return
	n.set_meta("v64_mutable",true)
	n.hide()
	outcomes[task].append(n)

func repair_bridge(task: int, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	if task not in [0,1,2]: return
	var d := _ramp_data(a,b,width,.28)
	var c := collider(d.center,d.size,d.basis)
	c.disabled = true
	_atlas_repairs[task].append(_surface_mark(a,b,width,"restored",false))
	var n := _mesh(d.center,d.size,tint,d.basis)
	outcome(task,n)
	outcomes[task].append(c)
	for s in [-1.,1.]:
		var side: Vector3 = (d.basis as Basis).x * (width * .46 * s)
		outcome(task,rail(a+side+Vector3.UP*.68,b+side+Vector3.UP*.68,tint.lightened(.33)))

func apply_results(flags: Array) -> void:
	for i in range(3):
		var done := int(flags[i]) & 4 != 0
		for symbol in _atlas_repairs[i]: symbol.show = done
		for node in outcomes[i]:
			if node is CollisionShape3D:
				node.set_deferred("disabled",not done)
			else:
				(node as Node3D).visible = done
		for id in POINT_IDS[i]:
			if equipment.has(id):
				(equipment[id] as MeshInstance3D).material_override = _mat(Color("#65d7ac") if done else COLORS[i], true)
	if is_instance_valid(vista) and vista.has_method("reflect_results"):
		vista.call("reflect_results",flags)

func _actors(data: Dictionary) -> void:
	for i in NPC_IDS.size():
		var id: String = NPC_IDS[i]
		if not anchors.has(id): continue
		var npc: Dictionary = data.get("npcs",{}).get(id,{})
		if npc.is_empty(): continue
		var nameplate := str(WORKWEAR[location].get(id,""))
		var uniform := "res://assets/v64/workers/%s.glb"%nameplate if nameplate!="" else ""
		var figure := Cast.make(str(npc.get("model",MODELS[location][i])),uniform)
		figure.position = anchors[id]
		figure.rotation.y = -deg_to_rad(STREET_BEARINGS[location][i])
		_geo.add_child(figure)
		residents[id] = figure
		var n := self.sign(npc.name, figure.position+Vector3.UP*(float(figure.get("height_m"))+.22),Color("#f9f5e9"),31)
		n.hide()
		marks[id] = n

func _objectives(data: Dictionary) -> void:
	# Distinct landmark silhouettes, no extra physics volume at a precision
	# landing. The small lamp is separately addressable after box batching.
	var devices := [
		[["Ledger","Receiver"],["Valve","Valve"],["Parasol","Dock"]],
		[["Ledger","Fresnel"],["Rescue","Dock"],["Fuse","Switch"]],
		[["Switch","Switch"],["Pharmacy","Dock"],["Receiver","Switch"]]
	]
	var lamp_at := {
		"Ledger":Vector3(0,.645,.186),"Receiver":Vector3(0,.862,.128),
		"Switch":Vector3(0,.863,.128),"Valve":Vector3(0,.087,.203),
		"Parasol":Vector3(0,.087,.203),"Dock":Vector3(0,.087,.203),
		"Fresnel":Vector3(0,.451,.18),"Fuse":Vector3(0,.087,.203),
		"Pharmacy":Vector3(0,.087,.203),"Rescue":Vector3(0,.087,.203)}
	for i in mini(data.get("tasks",[]).size(),3):
		var source: Node3D
		for j in 2:
			var id: String = POINT_IDS[i][j]
			if not anchors.has(id): continue
			# Keep interaction point and its walkable footprint separate from the prop.
			var offset: Vector3 = get_meta("v64_device_offsets",{}).get(id,Vector3.ZERO)
			var at: Vector3 = anchors[id] + offset
			var model: String = devices[location][i][j]
			var path := "res://assets/v64/post/%s.glb"%model
			if ResourceLoader.exists(path):
				var object := prop(path,at)
				object.name = "Post_%s_%s"%[id,model]
				if j==0: source = object
				elif model=="Dock": counter.bind(i,source,object)
			else:
				_mesh(at+Vector3.UP*.24,Vector3(.47,.48,.34),Color("#414853"))
			var strip := _mesh(at+lamp_at[model],Vector3(.264,.039,.039),COLORS[i],Basis.IDENTITY,true)
			strip.set_meta("v64_mutable",true)
			equipment[id] = strip


func face_resident(id: String, target: Vector3) -> void:
	if not residents.has(id): return
	var resident: Node3D = residents[id]
	if id in NPC_IDS and not _return_to_work.has(id):
		_return_to_work[id]=resident.rotation.y
	var diff := target-resident.global_position
	resident.rotation.y = atan2(-diff.x,-diff.z)
	if marks.has(id): (marks[id] as Label3D).hide()
	resident.call("speak",true)

func mute_residents() -> void:
	portrait_light.clear()
	for resident in residents.values(): resident.call("speak",false)

func mark_near(at: Vector3, hide_all: bool, dt := .01667) -> void:
	# Names belong over an approaching neighbour, never across their face.
	# Camera falloff handles both shoulders and first-person; street-space
	# falloff also catches a player walking directly through a seated figure.
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if is_instance_valid(cam) else at+Vector3.UP*1.62
	for id in marks:
		# Once the runner leaves, turn back to the street. No extra process
		# or per-frame list of every actor while someone stays and talks.
		if not _return_to_work.is_empty() and _return_to_work.has(id):
			var actor:Node3D=residents[id]
			if actor.global_position.distance_squared_to(at)>=10.:
				var bearing:float=_return_to_work[id]
				actor.rotation.y=rotate_toward(actor.rotation.y,bearing,clampf(dt,0.,.05)*4.)
				if absf(angle_difference(actor.rotation.y,bearing))<.001:
					_return_to_work.erase(id)
		var mark: Label3D = marks[id]
		var delta := mark.global_position-at
		if hide_all or (not mark.visible and delta.length_squared()>100.):
			if mark.visible: mark.hide()
			continue
		var range_m := delta.length()
		var lens_m := mark.global_position.distance_to(eye)
		var horizontal := Vector2(delta.x,delta.z).length()
		var desired := (1.-smoothstep(8.25,9.91,range_m))*smoothstep(.86,1.93,horizontal)*smoothstep(.8,1.76,lens_m)
		var old := mark.modulate.a if mark.visible else 0.
		var alpha := move_toward(old,desired,clampf(dt,0.,.05)*6.5)
		if alpha<=.001:
			if mark.visible: mark.hide()
			continue
		var scale_px := minf(.0065,.00107*lens_m)
		if absf(mark.pixel_size-scale_px)>.00002: mark.pixel_size = scale_px
		if absf(mark.modulate.a-alpha)>.001:
			mark.modulate.a = alpha
			mark.outline_modulate.a = alpha
		if not mark.visible: mark.show()
