extends RefCounted
## Sub-metre, unlit-by-shadow detail. One opaque instance draw per chapter.
## No collider, timer, light or extra shadow caster is introduced.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const STEEL := Color("858e95")
const IRON := Color("33404b")
const COPPER := Color("e68048")
const OXIDE := Color("863f2b")
const BLACK := Color("142532")
const SNOW := Color("d3e0e3")
var parts: Array[Transform3D] = []
var shades := PackedColorArray()

func populate(parent: Node3D, climate: String, timbers: Array) -> void:
	match climate:
		"sluice":
			_gallery(Vector3(0,0,7), 56., 10.6)
			_gallery(Vector3(-42,3.45,-120), 62., 11.6)
			_valves()
		"gorge":
			_track(timbers)
			_portals()
		"summit":
			_receivers()
			_instrument()
	var batch := MultiMesh.new()
	var model := BoxMesh.new()
	model.size = Vector3.ONE
	batch.mesh = model
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = parts.size()
	for i in parts.size():
		batch.set_instance_transform(i,parts[i])
		batch.set_instance_color(i,shades[i])
	var detail := MultiMeshInstance3D.new()
	detail.name = "FieldHardware"
	detail.multimesh = batch
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = .23
	mat.roughness = .59
	detail.material_override = mat
	parent.add_child(detail)

func _part(p: Vector3, size: Vector3, color: Color, rot := Basis.IDENTITY) -> void:
	parts.append(Transform3D(rot.scaled_local(size),p))
	shades.append(color)

func _rod(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var along := b-a
	var normal := X if absf(along.normalized().y)>.99 else Y
	_part((a+b)*.5,Vector3(width,width,along.length()+width*.24),color,Basis.looking_at(along,normal))

func _rim(p: Vector3, axis: Vector3, r: float, w: float, color: Color, count: int) -> void:
	var a := p+axis*r
	for j in count:
		var theta := TAU*(j+1)/count
		var b := p+(axis*cos(theta)+Y*sin(theta))*r
		_rod(a,b,w,color)
		a=b

func _gallery(origin: Vector3,length: float,radius: float) -> void:
	var n := ceili(length/6.4)
	for sign_x: int in [-1,1]:
		var outside := X*sign_x
		for j in n+1:
			var bay := origin-Z*length*j/n
			# Flanged end caps on the pressure outlets; each second one has
			# a handwheel with a spindle from the top of the feed pipe.
			var lip := bay+outside*(.66*radius)+Y*.27
			_rim(lip,Z,.681,.104,STEEL,12)
			if j%2 == 0: continue
			var stem := lip+outside*.83
			var hub := stem+Y*1.35
			_rod(stem+Y*.55,hub,.129,IRON)
			_part(hub,Vector3(.58,.46,.37),OXIDE)
			_rod(hub,hub+Z*.48,.12,STEEL)
			_rim(hub+Z*.47,X,.62,.072,COPPER,14)
			for spoke in 3:
				var theta := spoke*TAU/3.
				_rod(hub+Z*.47,hub+Z*.47+(X*cos(theta)+Y*sin(theta))*.60,.052,COPPER)
			_part(hub+Z*.5,Vector3(.16,.16,.13),STEEL)
			# Bolt groups on the end flange, kept well outside the lane.
			for k in 6:
				var a := TAU*k/6.
				_part(lip-outside*.069+(Z*cos(a)+Y*sin(a))*.62,Vector3(.095,.091,.091),IRON)

func _valves() -> void:
	for i in 5:
		var drum := Vector3(-38.+i*20.55,0,-83.)
		for side: int in [-1,1]:
			var column := drum+Z*side*5.79+X*2.3
			for j in 2:
				var edge := column+X*.68*j
				_rod(edge+Y*.12,edge+Y*10.6,.083,STEEL)
			for j in 21:
				_rod(column+Y*(.39+j*.49),column+X*.68+Y*(.39+j*.49),.049,COPPER if j%5==0 else IRON)
			for j in 5:
				var r := column+Y*(.41+j*2.28)
				_rod(r,r-Z*side*1.31,.076,IRON)
				_rod(r+X*.68,r+X*.68-Z*side*1.31,.076,IRON)

func _track(timbers: Array) -> void:
	# Read the builder's transforms directly, never synchronise with the GPU.
	for support: Transform3D in timbers:
		var length := support.basis.z.length()
		var width := support.basis.x.length()
		if width < 2.6 or absf(support.basis.y.length()-.53)>.01: continue
		var basis := support.basis.orthonormalized()
		var spans := maxi(1,floori((length-.01)/.56))
		for j in range(0,spans,2):
			var loc := support.origin+Y*.285+basis.z*length*((float(j)+.5)/spans-.5)
			for side: int in [-1,1]:
				var point := loc+basis.x*side*(width*.5+.003)*.53
				_part(point,Vector3(.335,.03,.18),IRON,basis)
				_part(point+basis.x*side*.116+Y*.026,Vector3(.061,.041,.094),STEEL,basis)
				_part(point-basis.x*side*.117+Y*.026,Vector3(.050,.044,.09),OXIDE,basis)

func _portals() -> void:
	var piers := [
		Vector3(0,0,-4),Vector3(0,-2.4,-86),Vector3(54,-.5,-161),
		Vector3(108.9,-3.6,-161),Vector3(66,-1.65,-207),Vector3(66,-1.65,-251)]
	for i in piers.size():
		var side := Z if i in [2,3] else X
		var dir := X if i in [2,3] else -Z
		var rot := Basis.looking_at(dir,Y)
		for s: int in [-1,1]:
			var pier: Vector3 = piers[i]+side*s*3.65
			for j in 3:
				var seam := pier+Y*(.65+j*3.35)
				_part(seam,Vector3(.86,.46,.95),OXIDE,rot)
				for px: int in [-1,1]:
					for py: int in [-1,1]:
						var stud := seam+side*px*.293+Y*py*.135
						_part(stud,Vector3(.080,.08,1.008),STEEL,rot)
				_part(seam+Y*.242,Vector3(.89,.047,.98),IRON,rot)
			_part(pier+Y*1.42,Vector3(.841,.14,.86),COPPER,rot)
			_part(pier+Y*1.18,Vector3(.841,.085,.86),SNOW,rot)

func _instrument() -> void:
	var p := Vector3(5.29,0,-3.51)
	_part(p+Y*.11-Z*.51,Vector3(2.50,.22,1.15),IRON)
	_part(p+Y*3.57-Z*.51,Vector3(2.53,.12,1.14),SNOW)
	_part(p+Y*.83+Z*.03,Vector3(1.85,.76,.041),BLACK)
	for j in 7:
		_part(p+Y*(.54+.094*j)+Z*.07,Vector3(1.70,.038,.065),STEEL,Basis(X,-.38))
	for s: int in [-1,1]:
		_part(p+X*1.12*s+Y*1.81+Z*.027,Vector3(.067,3.26,.061),IRON)
		for j in 5:
			_part(p+X*1.12*s+Y*(.38+.72*j)+Z*.072,Vector3(.048,.043,.058),SNOW)
		_part(p+X*1.202*s+Y*1.56-Z*.47,Vector3(.04,1.78,.63),OXIDE)
		for j in 6:
			_part(p+X*1.231*s+Y*(.91+.25*j)-Z*.47,Vector3(.035,.034,.50),IRON)

func _receivers() -> void:
	# Mast collars and surface conduit break the 60-metre bare support shafts.
	for sign_x: int in [-1,1]:
		var mast := Vector3(-1.+8.*sign_x,0,-16.)
		_rod(mast+Y*(-9.)+Z*.705-X*.24,mast+Y*31.+Z*.705-X*.24,.104,IRON)
		_rod(mast+Y*(-9.)+Z*.705-X*.41,mast+Y*31.+Z*.705-X*.41,.067,COPPER)
		for j in range(-2,8):
			var lock := mast+Y*(j*4.88+1.46)
			_part(lock,Vector3(1.52,.28,1.52),IRON)
			_part(lock+Y*.121,Vector3(1.55,.079,1.55),SNOW)
			_part(lock-Y*.29,Vector3(1.41,.116,1.42),OXIDE)
			for s: int in [-1,1]:
				_part(lock+X*.52*s+Z*.769,Vector3(.125,.11,.084),STEEL)
	for x: float in [31.,18.,4.,-14.,-37.]:
		var block := Vector3(x,10,-96)
		for s: int in [-1,1]:
			var ladder := block+X*3.45*s+Z*3.15
			for k in 2:
				_rod(ladder+X*.60*k-Y*8.6,ladder+X*.6*k+Y*4.14,.07,IRON)
			for k in 24:
				var rung := ladder+Y*(k*.52-8.31)
				_rod(rung,rung+X*.6,.056,COPPER)
		for j in 3:
			var spire := block+X*(-2.86+j*2.85)+Y*4.83
			for k in 4:
				_part(spire+Y*(k*.16-.54)+Z*.877,Vector3(.73,.092,.10),IRON)
