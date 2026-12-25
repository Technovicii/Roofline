extends MeshInstance3D
## An unrigged origami double. Nine baked folds on one tiny mesh. Its
## animation samples the delivery clock; it never simulates movement.
const Tape = preload("res://game/openstory/paper_log.gd")
const INK = preload("res://game/openstory/paper_skin.gdshader")
const BODY := "res://assets/v64/post/PaperCourier.glb"
const POSES := ["StrideL","StrideR","Leap","Tuck","Hold","Mantle","Glide","Brake","Slide"]
static var _paper: ArrayMesh
var _mat: ShaderMaterial
var _stamp := -1.
var _cloth := PackedFloat32Array()
var _prior := PackedFloat32Array()
var _player: Node3D
var _landing: Node3D
var _running: Tape
var _from := .0
var _to := .0
var _permitted := false

func make() -> bool:
	if _paper==null:
		if not ResourceLoader.exists(BODY): return false
		var stock := load(BODY) as PackedScene
		if not stock: return false
		var source := stock.instantiate()
		var part := source as MeshInstance3D
		if not part:
			var found := source.find_children("*","MeshInstance3D",true,false)
			if found.size(): part = found.front() as MeshInstance3D
		if part:
			var candidate := part.mesh as ArrayMesh
			if candidate and candidate.get_blend_shape_count()==POSES.size():
				var match_all := true
				for i in POSES.size():
					if str(candidate.get_blend_shape_name(i))!=POSES[i]: match_all = false
				if match_all: _paper = candidate
		source.free()
	if _paper==null: return false
	name = "PracticeOnly"
	mesh = _paper
	_mat = ShaderMaterial.new()
	_mat.shader = INK
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3(-1.22,-.1,-.85),Vector3(2.44,2.07,1.72))
	_cloth.resize(POSES.size())
	_prior.resize(POSES.size())
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_priority = 20
	hide()
	return true

func begin(owner_player: Node3D, record: Tape, assist: Node3D = null) -> void:
	_player = owner_player
	_landing = assist
	_running = record
	_from = .0
	_to = .0
	_permitted = false
	hide()

func conceal() -> void:
	_permitted = false
	hide()

func clock(at: float, allow: bool) -> void:
	_from = _to if _to>0. and at-_to<.18 else at
	_to = at
	_permitted = allow
	if not allow: hide()

func _process(_dt: float) -> void:
	if not _permitted or not is_instance_valid(_player) or _running==null or not _running.valid: return
	var eye := get_viewport().get_camera_3d()
	if not eye:
		hide()
		return
	var q := clampf(Engine.get_physics_interpolation_fraction(),0.,1.)
	var now := lerpf(_from,_to,q)
	draw_at(_running,now,_player.global_position,eye.global_position)

func draw_at(tape: Tape, t: float, player: Vector3, eye: Vector3) -> void:
	var end := float(tape.ms)*.001
	if not tape.valid or t<=.0 or t>=end:
		hide()
		return
	var n := tape.base_index(t)
	var ratio := tape.blend(n,t)
	var at := tape.position_at(n).lerp(tape.position_at(n+1),ratio)
	var gap := player.distance_to(at)
	var lens := eye.distance_to(at+Vector3.UP)
	# Disappear, rather than surround the runner or the lens at an overtake.
	var weight := smoothstep(3.5,5.5,gap)*smoothstep(2.3,4.1,lens)*(1.-smoothstep(55.,73.,gap))
	# Always keep the landing lens clear: even a transparent wing can make
	# the edge of a dark roof look solid. Cover the full ring and the largest
	# folded pose even at low frame rates. No raycasts or player feedback.
	if weight>.015 and is_instance_valid(_landing) and _landing.visible:
		var centre := at+Vector3.UP*.94
		var near_ring := Geometry3D.get_closest_point_to_segment(centre,eye,_landing.global_position)
		weight *= smoothstep(2.34,3.40,centre.distance_to(near_ring))
	weight *= smoothstep(.04,.31,t)*smoothstep(.0,.24,end-t)
	if weight<=.015:
		hide()
		return
	global_position = at
	rotation.y = lerp_angle(tape.angle_at(n),tape.angle_at(n+1),ratio)
	if absf(_stamp-weight)>.002:
		_mat.set_shader_parameter("density",weight)
		_stamp = weight
	set_fold(tape.code_at(n),tape.code_at(n+1),ratio)
	show()

func set_fold(a: int, b: int, ratio: float) -> void:
	_cloth.fill(.0)
	_mix_pose(a,1.-ratio)
	_mix_pose(b,ratio)
	for i in POSES.size():
		if absf(_cloth[i]-_prior[i])>.0005:
			set_blend_shape_value(i,_cloth[i])
			_prior[i] = _cloth[i]

func _mix_pose(code: int, amount: float) -> void:
	var action := code>>4
	if action==Tape.Action.STILL: return
	if action==Tape.Action.STRIDE_RUN:
		var half := .5+.5*sin(float(code&15)*TAU/16.)
		_cloth[0] += (1.-half)*amount
		_cloth[1] += half*amount
	elif action<POSES.size():
		_cloth[action] += amount
