extends MultiMeshInstance3D
## Read-only listener for landing events and animated shoe contacts. Boot marks
## belong only to snow and rain. No scene node is created while the runner
## moves: the same 20 small groups of quads are reused even in long sessions.
const QUADS := 16
const SLOTS := 20
const DUST := ["edcf9c","dcc193","adbcc1","dd9158","d8eeff","aab2c0",
	"df8754","caeafb","acd6fa","dcb987","cda68b","bad8e4","d4ad84","cfb58c","b8dfff"]
const SURFACE := [0,0,1,0,2,0,0,1,2,0,0,1,0,0,1]
var _runner: CharacterBody3D
var _visual: Node3D
var _paint := ShaderMaterial.new()
var _active := false
var _surface := 0
var _t := 0.
var _born := -10.
var _slot := 0
var _last := Vector3.ZERO
var _down := [false,false]
var _next := 0.
var _cool := 0.
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	name = "Footfall"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	process_physics_priority = 15
	set_physics_process(false)
	_rng.seed = 42706142
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.use_custom_data = true
	bank.mesh = QuadMesh.new()
	bank.instance_count = QUADS*SLOTS
	multimesh = bank
	_paint.shader = preload("res://game/cinema/contact.gdshader")
	_paint.render_priority = 1
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2048,-512,-2048),Vector3(4096,1024,4096))
	hide()

func _ready() -> void:
	set_physics_process(false)
	call_deferred("_listen")

func _listen() -> void:
	# Runner is instantiated after the WorldEnvironment. Standalone sky and
	# map viewers are valid too, but need no observer or physics processing.
	if not is_inside_tree(): return
	_runner = get_node_or_null("../../../Runner") as CharacterBody3D
	if _runner == null or not _runner.has_signal("action_performed"): return
	_visual = _runner.get("visual") as Node3D
	if _visual == null or not "ankles" in _visual or not "_foot_down" in _visual: return
	_runner.connect("action_performed",_action)
	_last = _runner.global_position
	set_physics_process(_active)

func configure(enabled: bool, idx: int) -> void:
	_active = enabled
	_clear()
	_surface = SURFACE[idx]
	var hue := Color(DUST[idx])
	_paint.set_shader_parameter("surface",_surface)
	_paint.set_shader_parameter("hue",Vector3(hue.r,hue.g,hue.b))
	set_physics_process(enabled and is_instance_valid(_visual))

func _clear() -> void:
	hide()
	# Advancing past the maximum lifetime retires the whole previous route
	# without walking the pool or releasing GPU buffers on a restart.
	_t += 5.
	_slot = 0
	_cool = 0.
	_next = 0.
	_down.fill(false)

func _action(label: String) -> void:
	if not _active or not is_instance_valid(_runner): return
	if label not in ["落地","落地翻滚","蓄力远跳","滑铲"]: return
	if label in ["滑铲","蓄力远跳"] and not _runner.is_on_floor(): return
	var f := -_runner.velocity
	f.y = 0.
	if f.length_squared() < .001: f = Vector3.BACK
	var right := Vector3.UP.cross(f.normalized())
	_spawn(_runner.global_position,right,1.35 if label == "落地翻滚" else 1.10)
	_cool = _t+.105

func _physics_process(dt: float) -> void:
	if not is_instance_valid(_runner) or not is_instance_valid(_visual):
		hide()
		set_physics_process(false)
		return
	_t += dt
	if _last.distance_squared_to(_runner.global_position) > 9.: _clear()
	_last = _runner.global_position
	if visible:
		_paint.set_shader_parameter("clock",_t)
		if _t > _born + (.47 if _surface == 0 else 3.81): hide()
	if not _runner.is_on_floor():
		_down.fill(false)
		return
	var state: String = _runner.get("state")
	var speed := Vector2(_runner.velocity.x,_runner.velocity.z).length()
	if state in ["slide","roll"] and speed > 3. and _next <= _t and _cool <= _t:
		_spawn(_last,_visual.global_basis.x,1.)
		_next = _t+.115
	if not state in ["walk","run","sprint"] or speed < (4.6 if _surface == 0 else 2.6):
		_down.fill(false)
		return
	var contact: Array = _visual.get("_foot_down")
	var feet: Array = _visual.get("ankles")
	if contact.size() != 2 or feet.size() != 2: return
	for i in 2:
		if contact[i] and not _down[i] and _cool <= _t and _next <= _t:
			var foot: Node3D = feet[i]
			var point := foot.to_global(Vector3(0.,-.081,-.065))
			var side := -1. if i == 0 else 1.
			_spawn(point,foot.global_basis.x,side*clampf(.39+speed*.055,.45,.93))
			_next = _t+.072
		_down[i] = contact[i]

func _spawn(at: Vector3, right: Vector3, force: float) -> void:
	# Reject an unsupported foot at roof edges and never project through
	# down onto the street. Stage collision geometry is only queried.
	var s := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.23,at-Vector3.UP*.26,1)
	var hit := s.intersect_ray(q)
	if hit.is_empty(): return
	var floor_n: Vector3 = hit.normal
	if floor_n.y < .59: return
	var across := right.slide(floor_n)
	if across.length_squared() < .1: return
	across = across.normalized()
	var back := across.cross(floor_n)
	var pivot: Vector3 = hit.position
	var frame := Transform3D(Basis(across,floor_n,back),pivot)
	# No trailing footprint across an open lip or moving platform.
	var full := _surface != 0 and absf(force) < .95 and hit.collider is StaticBody3D
	if full:
		for end in [1.,-1.]:
			var p := pivot + back*(.139*float(end))
			q.from = p + floor_n*.053
			q.to = p - floor_n*.053
			var contact := s.intersect_ray(q)
			if contact.is_empty() or p.distance_squared_to(contact.position) > .0003:
				full = false
				break
	for part in QUADS:
		var k := _slot*QUADS+part
		multimesh.set_instance_transform(k,frame)
		var strength := 0. if part == 0 and not full else force
		multimesh.set_instance_custom_data(k,Color(_t,_rng.randf(),_rng.randf(),strength))
	_slot = (_slot+1)%SLOTS
	_born = _t
	_paint.set_shader_parameter("clock",_t)
	show()
