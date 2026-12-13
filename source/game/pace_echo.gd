extends Node3D
## Replay only the player's on-device best city race. The cosmetic V5 motion
## hints survive; there's no second racer, share menu, or import/export port.
const RATE := 12.0
const SAMPLE_LIMIT := 21600
const HINT := 10 # Action phase, wall bias, lean, landing, grip offset XYZ.
const STATES := ["idle","walk","run","sprint","jump","fall","roll","slide","crouch","hang","climb","vault","wallrun","walljump","shimmy","wall_run","wall_jump","wallkick","charge","dive"]
const RunnerArt = preload("res://game/runner.gd")
var enabled := true
var best_samples := PackedVector3Array()
var best_angles := PackedFloat32Array()
var best_moves := PackedByteArray()
var _best_hints := PackedByteArray()
var _samples := PackedVector3Array()
var _angles := PackedFloat32Array()
var _moves := PackedByteArray()
var _hints := PackedByteArray()
var _model: Node3D
var _file := ""
var _hologram: ShaderMaterial
var _marker: Label3D
var _last_idx := -2

func prepare(path: String, seconds: float) -> void:
	_file = path
	best_samples.clear()
	best_angles.clear()
	best_moves.clear()
	_best_hints.clear()
	_last_idx = -2
	hide()
	if seconds <= 0.0 or not FileAccess.file_exists(_file): return
	var fp := FileAccess.open(_file, FileAccess.READ)
	if not fp or fp.get_length() >= 1024*1024: return
	var data: Variant = fp.get_var(false)
	if not data is Dictionary or data.get("format") != 2: return
	var recorded: Variant = data.get("time")
	if (not recorded is float and not recorded is int) or not is_equal_approx(float(recorded),seconds): return
	var points: Variant = data.get("path")
	var angles: Variant = data.get("facing")
	var moves: Variant = data.get("actions")
	if not (points is PackedVector3Array and angles is PackedFloat32Array and moves is PackedByteArray): return
	var n: int = points.size()
	if n < 2 or n > SAMPLE_LIMIT or n != angles.size() or n != moves.size(): return
	for i in n:
		if not points[i].is_finite() or not is_finite(angles[i]) or moves[i] >= STATES.size(): return
	best_samples = points
	best_angles = angles
	best_moves = moves
	var extra: Variant = data.get("hints")
	# V4 saved only positions/actions; V5 formatted these ten bytes locally.
	if extra is PackedByteArray and extra.size() == n * HINT:
		_best_hints = extra

func begin(actor: CharacterBody3D) -> void:
	_samples = PackedVector3Array()
	_angles = PackedFloat32Array()
	_moves = PackedByteArray()
	_hints = PackedByteArray()
	_last_idx = -2
	_capture(actor)
	hide()

func _capture(actor: CharacterBody3D) -> void:
	_samples.append(actor.global_position)
	var pivot: Node3D = actor.get("avatar_pivot")
	_angles.append(pivot.rotation.y)
	var state: String = str(actor.get("state"))
	_moves.append(maxi(0,STATES.find(state)))
	var j := _hints.size()
	_hints.resize(j + HINT)
	if not actor.has_method("_action_phase"):
		_hints[j] = 255
		return
	_hints[j] = clampi(roundi(float(actor.call("_action_phase")) * 254.0),0,254)
	_hints.encode_s8(j+1,clampi(roundi(float(actor.get("_wall_side")) * 127.0),-127,127))
	_hints.encode_s8(j+2,clampi(roundi(float(actor.get("_turn_lean")) * 127.0),-127,127))
	_hints[j+3] = clampi(roundi(float(actor.get("_anticipate")) * 255.0),0,255)
	if state in ["hang","climb","vault"]:
		var offset: Vector3 = actor.get("_lip") - actor.global_position
		for axis in 3: _hints.encode_s16(j+4+axis*2,clampi(roundi(offset[axis]*100.0),-600,600))

func _grip(hints: PackedByteArray, off: int) -> Vector3:
	return Vector3(hints.decode_s16(off+4),hints.decode_s16(off+6),hints.decode_s16(off+8)) * .01

func advance(seconds: float, dt: float, actor: CharacterBody3D) -> void:
	var cursor := seconds * RATE
	if cursor >= _samples.size() and _samples.size() < SAMPLE_LIMIT:
		_capture(actor)
	var i := floori(cursor)
	if not enabled or i < 0 or i+1 >= best_samples.size():
		hide()
		return
	var a := best_samples[i]
	var b := best_samples[i+1]
	var warp := a.distance_squared_to(b)>10.24
	var f := 0.0 if warp else cursor - i
	global_position = a.lerp(b,f)
	var distance := actor.global_position.distance_to(global_position)
	var cam: Camera3D = actor.get("camera")
	var near := cam.global_position.distance_to(global_position + Vector3.UP) if cam else distance
	# Keep the runner and the view unobscured, even on the same racing line.
	if distance < 1.05 or distance > 77.0 or near < 1.35:
		hide()
		return
	if not _model: _build_echo()
	if _last_idx < i-1 or _last_idx > i: _model.call("reset_motion")
	_last_idx = i
	show()
	var fade := smoothstep(1.05,1.65,distance) * (1.0 - smoothstep(62.0,77.0,distance)) * smoothstep(1.35,2.2,near)
	_hologram.set_shader_parameter("coverage",fade)
	_marker.visible = distance > 4.0 and fade > .60
	_marker.pixel_size = clampf(.00040*distance,.004,.016)
	rotation.y = lerp_angle(best_angles[i],best_angles[i+1],f)
	var velocity := Vector3.ZERO if warp else (b-a)*RATE
	var action: int = best_moves[i]
	var state: String = STATES[action]
	var wall := 0.0
	var lean := 0.0
	if _best_hints.size() == best_samples.size()*HINT:
		var j := i*HINT
		var k := j+HINT
		var same := f if action == best_moves[i+1] else 0.0
		wall = clampf(float(_best_hints.decode_s8(j+1))/127.0,-1.0,1.0)
		lean = clampf(lerpf(_best_hints.decode_s8(j+2), _best_hints.decode_s8(k+2), f)/127.0,-1.0,1.0)
		if _best_hints[j] != 255:
			var phase := lerpf(_best_hints[j],_best_hints[k] if _best_hints[k] != 255 else _best_hints[j],same)/254.0
			_model.call("set_traversal_phase",phase)
			_model.call("set_contact_hint",lerpf(_best_hints[j+3],_best_hints[k+3],f)/255.0,Vector3.UP,Vector3.ZERO,-1.0)
			if state in ["hang","vault","climb"]:
				_model.call("set_grip_target",(a+_grip(_best_hints,j)).lerp(b+_grip(_best_hints,k),same))
	_model.call("set_motion_hint",global_basis.transposed()*velocity,wall,lean)
	_model.call("set_pose",state,Vector2(velocity.x,velocity.z).length(),velocity,dt)

func save_best(seconds: float) -> void:
	if _samples.size() >= SAMPLE_LIMIT or _samples.size() < 2:
		best_samples.clear()
		_best_hints.clear()
		return
	best_samples = _samples
	best_angles = _angles
	best_moves = _moves
	_best_hints = _hints
	var fp := FileAccess.open(_file,FileAccess.WRITE)
	if fp:
		fp.store_var({"format":2,"time":seconds,"path":best_samples,
			"facing":best_angles,"actions":best_moves,"hints":_best_hints})
		fp.close()

func _build_echo() -> void:
	_model = RunnerArt.new()
	add_child(_model)
	_hologram = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, depth_prepass_alpha, cull_back, shadows_disabled;
uniform float coverage = 1.0;
void fragment() {
	float fresnel = pow(1.0 - clamp(dot(NORMAL,VIEW), 0.0, 1.0), 1.6);
	float thread = smoothstep(0.10, 0.78, sin(FRAGCOORD.y * 1.92));
	float lightness = dot(COLOR.rgb, vec3(.24,.64,.12));
	vec3 dye = vec3(.129,.867,.757);
	ALBEDO = mix(dye * (0.62 + 0.65 * lightness), mix(dye,vec3(1.),.68), fresnel);
	ALPHA = coverage * (0.31 + 0.11 * thread + 0.40 * fresnel + 0.11 * lightness);
}
"""
	_hologram.shader = shader
	for n in _model.find_children("*","MeshInstance3D",true,false):
		var mesh := n as MeshInstance3D
		mesh.material_override = _hologram
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker = Label3D.new()
	_marker.text = "PB"
	_marker.font_size = 40
	_marker.pixel_size = .005
	_marker.modulate = Color("93ffe8")
	_marker.outline_size = 9
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.position.y = 2.09
	add_child(_marker)
