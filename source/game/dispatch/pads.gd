extends Node3D
## Four corner inlays frame a walk-through exchange zone. All markings are
## instanced or batched and purely visual. Neither feet nor cameras hit them.
const FONT = preload("res://assets/ui-font.otf")
const CYAN := Color("5df0dc")
const AMBER := Color("ffb75d")
const DARK := Color("192f38")
const TAPE := Color("f6f3e8")
var _sites: Array = []
var _clock := 0.0

func _mat(tint: Color, strength: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.metallic = .19
	m.roughness = .51
	if strength > 0.0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = strength
	return m

func _boxes(node: Node3D, boxes: Array, mat: StandardMaterial3D) -> void:
	var mm := MultiMesh.new()
	mm.mesh = BoxMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = boxes.size()
	for i in boxes.size():
		var b: Array = boxes[i]
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(b[1]),b[0]))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.material_override = mat
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(batch)

func _build_site(tint: Color, delivery: bool) -> Node3D:
	var pad := Node3D.new()
	var pale := _mat(TAPE,.45)
	var bright := _mat(tint,1.62)
	var trim := _mat(DARK)
	var frame: Array = []
	var tape: Array = []
	var edge: Array = []
	for i in 4:
		var d := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i] as Vector3
		var across := d.cross(Vector3.UP)
		var major := d.abs()
		var minor := across.abs()
		for signum in [-1.0,1.0]:
			frame.append([d*1.68+across*1.14*signum+Vector3.UP*.031,major*.285+minor*1.27+Vector3.UP*.026])
			edge.append([d*1.68+across*1.14*signum+Vector3.UP*.054,major*.132+minor*1.12+Vector3.UP*.025])
			tape.append([d*1.68+across*.33*signum+Vector3.UP*.055,major*.12+minor*.126+Vector3.UP*.013])
		# Concentric segmented runway chevrons point inwards at the recipient.
		for x in 3:
			var r := .73+(.12*x if delivery else .12*(2-x))
			tape.append([d*r+Vector3.UP*.049,major*.075+minor*(.67-.16*x)+Vector3.UP*.016])
	_boxes(pad,frame,trim)
	_boxes(pad,edge,bright)
	_boxes(pad,tape,pale)
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	cargo.position = Vector3(.90,.90,-.89)
	pad.add_child(cargo)
	if delivery:
		var crate := [[Vector3(0,.23,0), Vector3(.87,.105,.70)]]
		for s in [-1.,1.]:
			crate.append([Vector3(s*.38,.38,0),Vector3(.11,.25,.70)])
			crate.append([Vector3(0,.38,s*.30),Vector3(.84,.25,.105)])
		_boxes(cargo,crate,trim)
		_boxes(cargo,[[Vector3(0,.32,0),Vector3(.74,.08,.53)],
			[Vector3(0,.67,0),Vector3(.19,.092,.18)],
			[Vector3(0,.78,0),Vector3(.41,.1,.18)],
			[Vector3(0,.89,0),Vector3(.63,.1,.18)],
			[Vector3(0,1.06,0),Vector3(.21,.36,.18)]],bright)
	else:
		_boxes(cargo,[[Vector3.ZERO,Vector3(.84,.53,.61)],
			[Vector3(0,.255,0),Vector3(.865,.126,.636)]],trim)
		var straps := []
		for x in [-.263,.263]:
			straps.append([Vector3(x,.031,0), Vector3(.091,.61,.651)])
		straps.append([Vector3(0,.388,0),Vector3(.3,.048,.064)])
		for s in [-1.,1.]:
			straps.append([Vector3(s*.122,.346,0),Vector3(.05,.098,.064)])
		_boxes(cargo,straps,bright)
		_boxes(cargo,[[Vector3(0,.046,.318),Vector3(.29,.18,.021)],
			[Vector3(0,.046,-.318),Vector3(.29,.18,.021)]],pale)
	var label := Label3D.new()
	label.name = "Label"
	label.font = FONT
	label.font_size = 64
	label.pixel_size = .008
	label.modulate = tint.lightened(.18)
	label.outline_modulate = Color("051117")
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.92
	label.no_depth_test = false
	pad.add_child(label)
	return pad

func setup(orders: Array) -> void:
	name = "CourierPads"
	var prototypes := [_build_site(CYAN,false),_build_site(AMBER,true)]
	for o in orders:
		var pair := []
		for j in 2:
			var pad := prototypes[j].duplicate() as Node3D
			pad.name = ("To_" if j else "From_")+o.tag
			pad.position = (o.dst if j else o.src)-Vector3.UP*.10
			var label := pad.get_node("Label") as Label3D
			label.text = ("送  " if j else "取  ")+o.tag
			var crate := pad.get_node("Cargo") as Node3D
			add_child(pad)
			pad.visible = j==0
			pair.append({"pad":pad,"crate":crate,"label":label})
		_sites.append(pair)
	for prototype in prototypes: prototype.free()

func update(run: RefCounted, pos: Vector3, dt: float, reduce: bool, clean: bool) -> void:
	_clock += dt
	for i in run.orders.size():
		var state: int = run.orders[i].state
		for j in 2:
			var s: Dictionary = _sites[i][j]
			var pad: Node3D = s.pad
			var hot: bool = i==int(run.track)
			var d := pad.position.distance_squared_to(pos)
			pad.visible = j==state and (hot or d<75.0*75.0)
			if not pad.visible: continue
			s.label.visible = not clean and not hot and d<37.0*37.0
			var crate: Node3D = s.crate
			# Avoid a box crossing the runner's face at the exact exchange point.
			crate.visible = Vector2(pos.x-pad.position.x-crate.position.x,pos.z-pad.position.z-crate.position.z).length_squared()>.79
			if crate.visible:
				crate.position.y = (.71 if j else 1.03)+(0.0 if reduce else sin(_clock*2.35+i)*.076)
				crate.rotation.y = (.35 if reduce else _clock*.84+i*.67)
