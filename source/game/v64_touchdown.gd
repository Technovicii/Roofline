extends MeshInstance3D
## A three-petal advisory mark only within a short, stable and visible descent.
## An orange notch replaces the front petal for a likely flat-deck overrun.
## Never points through a vent, shows through scenery or adjusts player aim.
const MAX_SECONDS := 1.95
const MIN_SECONDS := .22
const UPDATE := .073
const HEIGHT := 1.78
const INSET := .48
const DECK_DWELL := .20
const INK := Color("#262736")
const PAINT := Color("#ffad60")
const LENS := Color("#fff1b2")
var reserved: Array[Vector3] = []
var _material := StandardMaterial3D.new()
var _timer := 0.
var _alpha := 0.
var _show := 0.
var _last_heading := Vector3.ZERO
var _fast := false
var _slow := false
var eta := -1.0
var aim := Vector3.ZERO
# Two immutable versions, one draw. The notch means that the first step
# is real but neutral braking carries through the opposite edge.
const BRAKE := Color("#ff5c23")
const DRAG := 40.0 # player._ground_drive; no input after touchdown.
var _normal_mark: ImmediateMesh
var _brake_mark: ImmediateMesh
var _warning := false
var _pending := false
var _sweep := KinematicCollision3D.new()

func _ready() -> void:
	name = "DaySwallowTouchdown"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.albedo_color = Color(1,1,1,0)
	material_override = _material
	_normal_mark = _paint(false)
	_brake_mark = _paint(true)
	mesh = _normal_mark
	hide()

func _paint(warn: bool) -> ImmediateMesh:
	var paint := ImmediateMesh.new()
	paint.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in range(3):
		if warn and side == 0:
			# A compact backward chevron, legible without color.
			_edge(paint,0.,.26,.00,.038,INK)
			_edge(paint,0.,.26,.038,.175,BRAKE)
			_edge(paint,0.,.26,.175,.21,INK)
			_edge(paint,.26,.30,.00,.21,INK)
			continue
		var angle := side*TAU/3.
		_arc(paint,angle,.233,.276,INK)
		_arc(paint,angle,.276,.344,LENS)
		_arc(paint,angle,.344,.426,PAINT)
		_arc(paint,angle,.426,.473,INK)
	paint.surface_end()
	return paint

# Rise just the lip (at most 11 cm) so the shape reads at a shallow
# approach angle. Shared edges, no depth overlap and no extra draw pass.
func _edge(m: ImmediateMesh, x0: float, x1: float, d0: float, d1: float, color: Color) -> void:
	var a := Vector2(x0,d0)
	var b := Vector2(x0,d1)
	var c := Vector2(x1,d0)
	var d := Vector2(x1,d1)
	for side in [-1.,1.]:
		for point: Vector2 in [a,b,c,c,b,d]:
			var dist := point.y + point.x*.5
			m.surface_set_color(color)
			m.surface_add_vertex(Vector3(side*point.x,dist*.30,-dist))

func _arc(m: ImmediateMesh, center: float, r0: float, r1: float, col: Color) -> void:
	var before := Vector3(sin(center-.78),0.,-cos(center-.78))
	for k in range(1,14):
		var a := center + lerpf(-.78,.78,float(k)/13.)
		var radial := Vector3(sin(a),0.,-cos(a))
		for point in [before*r0,before*r1,radial*r1,radial*r1,radial*r0,before*r0]:
			m.surface_set_color(col)
			m.surface_add_vertex(point)
		before=radial

func clear() -> void:
	_timer = 0.
	_alpha = 0.
	_pending = false
	if _warning:
		_warning = false
		mesh = _normal_mark
	_show = 0.
	eta = -1.
	hide()

func refresh(p: CharacterBody3D, dt: float, heading: Vector3, speed: float, sink: float, slow: bool, valid: bool) -> void:
	if not valid or p.velocity.y > -1.94 or p.velocity.y < -4.4:
		if visible or _show>0. or _pending:clear()
		_timer = 0.
		return
	_timer -= dt
	var fast := speed>10.
	if _timer<=0. or _slow!=slow or _fast!=fast or heading.dot(_last_heading)<.997:
		_timer = UPDATE
		_last_heading = heading
		_slow = slow
		_fast = fast
		_show = 0.
		eta = -1.
		_query(p,heading,speed,sink,slow)
		if eta<0. and _timer>0.:_pending = false
	_alpha = move_toward(_alpha,_show,dt*(11. if _show>0. else 17.))
	if _alpha<.015:
		hide()
		return
	_material.albedo_color = Color(1.,1.,1.,_alpha)
	show()

# A deck may be under the probe now and gone by touchdown. When a motion
# controller cannot guarantee dwell, leave the ring off rather than inviting
# a jump into empty air. This filter never changes collisions or momentum.
func _stable(body: Object, seconds: float) -> bool:
	if body is AnimatableBody3D:
		return body.has_method("safe_touchdown") and bool(body.call("safe_touchdown",seconds+DECK_DWELL))
	return body is StaticBody3D and body.constant_linear_velocity.is_zero_approx() and body.constant_angular_velocity.is_zero_approx()

# Inspect the stopping strip only after the existing support, camera,
# fit and wind checks. An uphill step or wall is ambiguous, not an edge.
func _runout(p: CharacterBody3D, feet: Vector3, direction: Vector3, speed: float, seconds: float) -> int:
	var stop := speed*speed/(2.*DRAG)+.10 # Feet, not just the capsule axis.
	# Capsule sweeps dither by a few centimetres at short range. Stay
	# cautious near the same lip but do not bias a newly chosen roof.
	if _warning and _alpha>.02 and aim.distance_squared_to(feet)<.16:stop+=.10
	if stop<=INSET:return 0
	var ahead := feet + direction*stop
	var lift := Vector3.UP*.41
	if not p.call("_ray",feet+lift,ahead+lift).is_empty():return -1
	var count := clampi(ceili((stop-INSET)/.42),1,3)
	for i in count:
		var sample := feet + direction*lerpf(INSET,stop,float(i+1)/count)
		var at: Dictionary = p.call("_ray",sample+lift,sample-Vector3.UP*.41)
		if at.is_empty():return 1
		# A rider moves WITH the deck after the (already checked)
		# wait. Only crossing onto a second deck needs a later ETA.
		var horizon := seconds
		if at.collider!=_sweep.get_collider():horizon+=speed/DRAG
		if not _stable(at.collider,horizon):return -1
		if at.position.y<sample.y-.075:return 1
		if at.position.y>sample.y+.075 or (at.normal.y<.92 and at.position.y>=sample.y):return -1
	return 0

func _query(p: CharacterBody3D, heading: Vector3, target: float, sink: float, slow: bool) -> void:
	var origin := p.global_position
	var speed := Vector2(p.velocity.x,p.velocity.z).length()
	var active_v := p.velocity.y
	var acc := 17. if slow else 6.50
	var finish := origin
	var elapsed := 0.
	var found := false
	for i in 12:
		var steady := absf(speed-target)<.035 and absf(active_v-sink)<.04
		var step := minf(MAX_SECONDS-elapsed,MAX_SECONDS if steady else .107)
		if step<.0001:break
		var next := move_toward(speed,target,acc*step)
		var drop := move_toward(active_v,sink,23.*step)
		var step_v := heading*((speed+next)*.5) + Vector3.UP*((active_v+drop)*.5)
		var motion := step_v*step
		if p.test_move(Transform3D(Basis.IDENTITY,finish),motion,_sweep,p.safe_margin):
			if _sweep.get_normal().y<.92:return
			var carry := _sweep.get_travel()
			var remain := step*clampf(carry.length()/motion.length(),.0,1.)
			speed = move_toward(speed,target,acc*remain)
			elapsed += remain
			finish += carry
			found = true
			break
		finish += motion
		elapsed += step
		speed = next
		active_v = drop
	if not found or elapsed<MIN_SECONDS or not _stable(_sweep.get_collider(),elapsed):return
	for vent in p.get_tree().get_nodes_in_group(&"v64_lift"):
		if not vent is Node3D or not vent.is_visible_in_tree():continue
		var bottom: Vector3 = vent.global_position
		if origin.y < bottom.y-.10 or finish.y > bottom.y+float(vent.get_meta("height",12.))+.15:continue
		var r := float(vent.get_meta("radius",5.0))
		var a := Vector2(origin.x,origin.z)
		var b := Vector2(finish.x,finish.z)
		var v := Vector2(bottom.x,bottom.z)
		if v.distance_squared_to(Geometry2D.get_closest_point_to_segment(v,a,b))<r*r:return
	var down: Dictionary = p.call("_ray",finish+Vector3.UP*.22,finish-Vector3.UP*.30)
	if down.is_empty() or down.normal.y<.92 or not _stable(down.collider,elapsed):return
	var feet: Vector3 = down.position
	for marker in reserved:
		if marker.distance_squared_to(feet)<2.25:return
	var up: Vector3 = down.normal
	var side := heading.cross(up).normalized()
	var back := side.cross(up).normalized()
	for shift in [side,-side,back,-back]:
		var sample: Vector3 = feet + shift*INSET
		var hit: Dictionary = p.call("_ray",sample+Vector3.UP*.17,sample-Vector3.UP*.17)
		if hit.is_empty() or hit.normal.y<.92 or absf(hit.position.y-sample.y)>.055 or not _stable(hit.collider,elapsed):return
	if not p.call("_can_fit",feet+Vector3.UP*.018,HEIGHT):return
	var lens: Camera3D = p.get("camera")
	if not is_instance_valid(lens) or not lens.current or lens.is_position_behind(feet):return
	var visible_line: Dictionary = p.call("_ray",lens.global_position,feet+up*.09)
	if not visible_line.is_empty():return
	var zone := _runout(p,feet,-back,speed,elapsed)
	if zone<0:return
	if aim.distance_squared_to(feet)>1.:_alpha = 0.
	var alert := zone>0
	if alert!=_warning:
		if not _pending:
			# Confirm the change on the very next physics frame, not a
			# delayed sample. Never flash a wrong icon at a fresh point.
			_timer = 0.
			_pending = true
			return
		_warning = alert
		mesh = _brake_mark if alert else _normal_mark
	_pending = false
	aim = feet
	eta = elapsed
	global_transform = Transform3D(Basis(side,up,back),feet+up*.033)
	_show = .90*smoothstep(MIN_SECONDS,.40,eta)*(1.-smoothstep(1.64,MAX_SECONDS,eta))
