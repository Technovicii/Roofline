extends Node3D
## R-03 昼燕。由背架、左右翼根、两片折梢和两片减速襟翼组成。
## 绑定脊柱，沿机翼局部铰链折叠。主体不参与碰撞判定。
const KIT := preload("res://assets/v64/flight/swallow.glb")
const TEXTILE := preload("res://game/v64_wings.gdshader")
const WAKE := preload("res://game/v64_wake.gdshader")
const MOUNT := Vector3(0,.284,.215)
const TIP := Vector3(.23,.128,.221)
static var _cuts := {}
var deployed := false
var extension := 0.
var _left: Node3D
var _right: Node3D
var _tips: Array[Node3D] = []
var _brakes: Array[Node3D] = []
var _cycle := 0.
var _runner: Node
var _spine_garment: Node3D
var _material := ShaderMaterial.new()
var _air := Vector3.ZERO
var _target := Vector3.ZERO
var _quiet := false
var _hold_light := false
var _signal := 0.
var _span := Vector2.ONE
var _clearance := Vector2.ONE
var _streak: MeshInstance3D
var _silk := ArrayMesh.new()
var _trail := PackedVector4Array()
var _age := 0.
var _streams := [[],[]]
var _colors := ShaderMaterial.new()

func _ready() -> void:
	name = "R03FlightRig"
	_runner = get_parent()
	while _runner and not _runner.has_method("set_flight_pose"):
		_runner = _runner.get_parent()
	position = MOUNT
	var rig := KIT.instantiate()
	add_child(rig)
	_spine_garment = get_parent().get_node_or_null("Garment")
	_left = rig.find_child("Port",true,false)
	_right = rig.find_child("Starboard",true,false)
	for side in ["Port","Starboard"]:
		_tips.append(rig.find_child(side+"Tip",true,false))
		_brakes.append(rig.find_child(side+"Brake",true,false))
	_material.shader = TEXTILE
	for n in rig.find_children("*","MeshInstance3D",true,false):
		if not _cuts.has(n.name) and is_instance_valid(_runner):
			_cuts[n.name] = _runner.call("_laminate",n.mesh,n.name)
		if _cuts.has(n.name): n.mesh = _cuts[n.name]
		n.material_override = _material
		n.extra_cull_margin = .03
	_colors.shader = WAKE
	_trail.resize(40)
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for ring in 40:
		vertices.append(Vector3(ring,-1.,0.))
		vertices.append(Vector3(ring,1.,0.))
		var j := ring*2
		if ring%20 != 19: indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	_silk.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_silk.surface_set_material(0,_colors)
	_streak = MeshInstance3D.new()
	_streak.name = "TipVortices"
	_streak.mesh = _silk
	_streak.custom_aabb = AABB(Vector3(-6,-6,-6),Vector3(12,12,12))
	_streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_streak)
	_streak.top_level = true
	_streak.global_transform = Transform3D.IDENTITY
	_streak.hide()
	extension = 0.
	hide()
	set_process(deployed)

func _exit_tree() -> void:
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",false)

## On chapter cuts do not carry half of the folding animation into
## the new location. Normal in-air release still folds over 0.24 s.
func stow() -> void:
	deployed = false
	extension = 0.
	_air = Vector3.ZERO
	_hold_light = false
	_signal = 0.
	_target = Vector3.ZERO
	_span = Vector2.ONE
	_clearance = Vector2.ONE
	transform = Transform3D(Basis.IDENTITY,MOUNT)
	_reset_streams()
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",false)
	hide()
	set_process(false)

func set_deployed(value: bool) -> void:
	if not value and is_inside_tree() and get_tree().paused:
		stow()
		return
	if deployed == value:
		return
	deployed = value
	if is_instance_valid(_runner) and _runner.has_method("set_flight_pose"):
		_runner.call("set_flight_pose",value)
	set_process(true)
	if value: show()

func set_airflow(bank: float, wind: bool, slow: bool, quiet: bool, hold_light := false) -> void:
	_hold_light = hold_light
	_target = Vector3(bank,1. if wind else 0.,1. if slow else 0.)
	_quiet = quiet
	if is_instance_valid(_runner): _runner.call("set_pilot_trim",bank,wind,slow)

func set_span(free: Vector2) -> void:
	_clearance = free.clamp(Vector2(.095,.095),Vector2.ONE)
	if is_instance_valid(_runner): _runner.call("set_pilot_span",_clearance)

func _reset_streams() -> void:
	_age = 0.
	for s in _streams: s.clear()
	if is_instance_valid(_streak): _streak.hide()

# Two strips in one draw call. Vertices are fixed; shader reads recent world
# positions relative to the mount to stay stable in long-distance districts.
func _draw_trails(delta: float) -> void:
	if _quiet or extension < .91 or not deployed or not is_visible_in_tree():
		_reset_streams()
		return
	_age += delta
	var center := global_position
	_streak.global_position = center
	var showing := false
	for i in 2:
		var points: Array = _streams[i]
		var tip := _tips[i].to_global(Vector3(TIP.x*(-1. if i==0 else 1.),TIP.y,TIP.z))
		if not points.is_empty() and tip.distance_squared_to(points[0][0]) > 2.25: points.clear()
		if _span[i] < .95: points.clear()
		elif points.is_empty() or tip.distance_squared_to(points[0][0])>.015: points.push_front([tip,_age])
		while not points.is_empty() and (points.size()>19 or _age-points.back()[1]>.42): points.pop_back()
		var along := 0.
		var here := tip
		for k in 20:
			var fade := 1.
			if k<points.size():
				along += here.distance_to(points[k][0])
				here = points[k][0]
				fade = minf(1.,maxf(smoothstep(.105,.42,_age-points[k][1]),along/2.03))
			var rel := here-center
			_trail[i*20+k] = Vector4(rel.x,rel.y,rel.z,fade)
		showing = showing or along>.05
	_streak.visible = showing
	if showing:
		_colors.set_shader_parameter("path",_trail)
		_colors.set_shader_parameter("pressure",Vector4(_air.x,_air.y,_air.z,(.27+.26*_air.y+.15*absf(_air.x))*(1.-_air.z*.78)))

# During free look a wall can squeeze the lens into a tip even though the
# feather itself has correct wall clearance. Telescope the nearest side in
# local rig space, after animation and camera interpolation. Never touch the
# lens, collision shape, pilot yaw, the other side or the flight simulation.
func _eye_limit() -> Vector2:
	var limit := Vector2.ONE
	if not is_visible_in_tree():return limit
	var lens := get_viewport().get_camera_3d()
	if not is_instance_valid(lens):return limit
	var eye := to_local(lens.global_position)
	var across := absf(eye.x)
	if across<.30 or across>2.35:return limit
	var clear := maxf(smoothstep(.64,1.13,absf(eye.y-.14)),smoothstep(.91,1.44,absf(eye.z-.44)))
	if clear>=1.:return limit
	var span := clampf((across-.62)/1.72,.115,1.)
	limit[0 if eye.x<0. else 1] = lerpf(span,1.,clear)
	return limit

func _process(delta: float) -> void:
	if not deployed and extension<=0.:
		stow()
		return
	if get_tree().paused: return
	show()
	if not _quiet: _cycle = fposmod(_cycle + delta*5.6,TAU)
	extension = move_toward(extension,1.0 if deployed else 0.0,delta*(4.5 if deployed else 6.5))
	var k := smoothstep(0.,1.,extension)
	_air = _air.lerp(_target if deployed else Vector3.ZERO,1.-exp(-delta*13.))
	var sway := 0. if _quiet else sin(_cycle)*.014*k
	var trim := _air.x*(.05 if _quiet else .135)*k
	var incidence: float = -.037+.34*(1.-k)-k*get_parent().rotation.x+k*(.115*_air.y+.145*_air.z)
	var skin := _spine_garment.transform if is_instance_valid(_spine_garment) else Transform3D.IDENTITY
	transform = skin*Transform3D(Basis.from_euler(Vector3(incidence,0.,-trim)),MOUNT)
	var clearance := _clearance.min(_eye_limit())
	for i in 2:
		var side := -1. if i==0 else 1.
		var leaf := _left if i==0 else _right
		_span[i] = minf(clearance[i],move_toward(_span[i],1.,delta*4.75))
		var open := k*_span[i]
		leaf.rotation = Vector3(sway,-side*.10*(1.-open),side*(.086*k-.90*(1.-open))+sway)
		leaf.scale = Vector3(.014+.986*open,.13+.87*k*(.54+.46*open),.12+.88*k*(.46+.54*open))
		var bias := _air.x*side
		_tips[i].rotation.z = side*k*(.12+_air.y*.56+bias*.17+_air.z*.13)
		_brakes[i].rotation.x = k*(.07+_air.z*.71+bias*.32)
	# Level the fabric and shoulders at rest. The edge stays cyan until the
	# pilot actually leaves the rising column, even after vertical speed dies.
	_signal = lerpf(_signal,1. if deployed and _hold_light else 0.,1.-exp(-delta*13.))
	_material.set_shader_parameter("flow",Vector4(_air.x,maxf(_air.y,_signal),_air.z,_cycle))
	visible = extension>0.
	_draw_trails(delta)
