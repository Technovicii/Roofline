extends RefCounted
## Single, actor-only bounce for close conversation. No glow on the
## scenery or adjacent roles; silent on economy machines. Shader effects,
## shadows, animated lights and idle scripts are deliberately unnecessary.
const RECEIVER := 1<<19
var lamp: OmniLight3D
var receiving:Array[GeometryInstance3D]=[]

func clear() -> void:
	if is_instance_valid(lamp):lamp.hide()
	for cloth:GeometryInstance3D in receiving:
		if is_instance_valid(cloth):cloth.layers &= ~RECEIVER
	receiving.clear()

func open(st,actor:Node3D,eye:Vector3,front:Vector3) -> void:
	clear()
	if not is_instance_valid(actor) or actor.get_child_count()==0:return
	var vista=st.vista
	if not is_instance_valid(vista) or not vista._active or vista._economy:return
	var sky:Vector3=vista._star
	if front.dot(sky)>.31:
		# A sunlit face already has a key. Retain the district's time of
		# day, except when a railway canopy or stall roof masks that light.
		var ray:=PhysicsRayQueryParameters3D.create(eye,eye+sky*30.,1)
		if actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return
	if not is_instance_valid(lamp):
		lamp=OmniLight3D.new()
		lamp.name="SpeakerBounce"
		lamp.light_cull_mask=RECEIVER
		lamp.shadow_enabled=false
		lamp.light_color=Color("#fff0de")
		lamp.light_specular=.1
		lamp.light_energy=1.18
		lamp.omni_range=2.3
		lamp.omni_attenuation=1.55
		lamp.hide()
		st.add_child(lamp)
	for cloth:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if not cloth.layers&RECEIVER:
			receiving.append(cloth)
			cloth.layers |= RECEIVER
	if receiving.is_empty():return
	lamp.global_position=eye+front*.94+Vector3.UP.cross(front)*.34+Vector3.UP*.28
	lamp.show()
