extends RefCounted
## Two optional, quiet edges. No actor bodies or input polling. One matrix
## batch only near each pier. The same idle budget as the weather handles
## scans, then only a departure updates the material on every game frame.
const DOVE = preload("res://game/openstory/vista/perch.gdshader")
const SHORE := [
	[Vector3(-178.94,-.011,-62.39),Vector3(-177.84,-.011,-61.42),Vector3(-178.46,-.011,-60.08)],
	[Vector3(45.38,-.364,-122.02),Vector3(46.49,-.364,-123.715),Vector3(49.04,-.364,-122.06)]
]
const TYPE := ["bank_swallow","quay_gull"]
const SIDE := [Vector3.LEFT,Vector3.FORWARD]
const ZONE := [5.9,7.1]
const LIMIT := 7.28
var group: MultiMeshInstance3D
var host: Node
var runner: CharacterBody3D
var index := 0
var center := Vector3.ZERO
var outward := Vector3.FORWARD
var shader := ShaderMaterial.new()
var air := -1.
var quiet := 0.
var armed := false
var departed := 0
var rest_bounds: AABB
var flight_bounds: AABB

func bind(vista: Node3D, stage: Node3D, district: int) -> bool:
	if district<0 or district>=SHORE.size():return false
	host=stage.get_parent()
	if not is_instance_valid(host) or not host.has_method("job_step_complete"):return false
	runner=host.get("p") as CharacterBody3D
	if not is_instance_valid(runner):return false
	index=district
	var path: String="res://assets/v64/vista/"+TYPE[index]+".glb"
	var scene:=load(path) as PackedScene
	if scene==null:return false
	var source:=scene.instantiate()
	var obj:=source.find_child("Shorebird",true,false) as MeshInstance3D
	if source is MeshInstance3D:obj=source
	var mesh:=obj.mesh if is_instance_valid(obj) else null
	source.free()
	if mesh==null:return false
	shader.shader=DOVE
	shader.set_shader_parameter("silver",index==1)
	group=vista.call("_instance","ShoreLeave",mesh,shader,3)
	group.hide()
	outward=SIDE[index]
	for i in 3:
		var at: Vector3=SHORE[index][i]
		center+=at/3.
		group.multimesh.set_instance_transform(i,Transform3D(Basis.looking_at(outward,Vector3.UP),at))
		group.multimesh.set_instance_custom_data(i,Color([.125,.0,.302][i],[.27,.74,.5][i],[-1.13,.88,1.52][i],[.97,1.045,.926][i]))
	rest_bounds=AABB(center-Vector3(3.,.1,3.),Vector3(6.,.7,6.))
	flight_bounds=rest_bounds.grow(61.)
	group.custom_aabb=rest_bounds
	return true

func fly(dt:float) -> void:
	if air<.0 or host.get("flow")!="play":return
	air+=dt
	if air>=LIMIT:_clear()
	else:shader.set_shader_parameter("age",air)

func _clear() -> void:
	air=-1.
	armed=false
	group.hide()
	group.custom_aabb=rest_bounds
	shader.set_shader_parameter("age",-1.)

func scan(enabled: bool, elapsed: float) -> void:
	if not enabled or not is_instance_valid(runner) or not is_instance_valid(host):
		if air>=.0 or group.visible:_clear()
		armed=false
		return
	if host.get("flow")!="play" or air>=.0:return
	var eye:=runner.get_viewport().get_camera_3d()
	var delta:=runner.global_position-center
	var near_sq:=delta.length_squared()
	if quiet>0.:
		quiet=maxf(.001,quiet-elapsed)
		# Never restore in front of the player, or while they loiter.
		if quiet>.001 or near_sq<29.*29. or (near_sq<62.*62. and is_instance_valid(eye) and eye.is_position_in_frustum(center)):return
		quiet=.0
	if near_sq>=63.*63.:
		if group.visible:group.hide()
		armed=false
		return
	if not group.visible:group.show()
	# Locals approach from the lane, never from the water or the air.
	# In particular, a precision landing on the herring pier must not
	# cause a plume of birds when the runner unfolds a wing or touches down.
	var right:=outward.cross(Vector3.UP)
	var from_land:=-delta.dot(outward)
	var width:=absf(delta.dot(right))
	if not runner.is_on_floor() or absf(delta.y)>1.7 or width>(2.86 if index==1 else 4.32) or from_land<.1:
		armed=false
		return
	if from_land>8.56:
		armed=from_land<18.5
		return
	if not armed or near_sq>ZONE[index]*ZONE[index] or runner.velocity.length_squared()<.36:return
	# Fly to the nearer edge of the frame, never toward the runner.
	var sign_side:=signf(-delta.dot(right))
	if is_instance_valid(eye):
		var lateral:=eye.global_basis.x
		var side_score:=lateral.dot(right)*lateral.dot(center-eye.global_position)
		if absf(side_score)>.175:sign_side=signf(side_score)
	if sign_side==.0:sign_side=1. if departed%2==0 else -1.
	departed+=1
	quiet=53.+fposmod(float(17*departed+11*index),31.)
	air=.0
	armed=false
	group.custom_aabb=flight_bounds
	shader.set_shader_parameter("away",sign_side)
	shader.set_shader_parameter("quick",.934+.049*((departed+index)%4))
	shader.set_shader_parameter("age",air)
