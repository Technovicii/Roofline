extends RefCounted
## Local finishes on four landmarks and two film-only reliefs. The binder neither owns nor
## changes gameplay. In particular the lighthouse relay and fish counter
## still own their power, position and visibility.
const Lacquer = preload("res://game/openstory/vista/harbor_lacquer.gdshader")
const PileRecipe = preload("res://game/openstory/vista/harbor_piles.gdshader")
const RampRecipe=preload("res://game/openstory/vista/harbor_timber.gdshader")
const NAMES := ["WaitingGallery","Sluice_Filter","Fresnel_Lantern","Power0_LastLight"]
const PACK := "共岸 | enamel / wet metal / navigation filaments"
var _slots:Array=[]
var _host:Node3D
var _stage:Node3D
var _pier:MeshInstance3D
var _pier_slot:=-1
var _steel:ShaderMaterial
var _larch:MeshInstance3D
var _larch_slot:=-1
var _grain:ShaderMaterial
var _sources:Node3D
var _lit:=false
var _film:=false
var _still:=true

func bind(stage:Node3D, host:Node3D)->void:
	_host=host
	_stage=stage
	for j in NAMES.size():
		var n=stage.find_child(NAMES[j],true,false) as MeshInstance3D
		if n==null or n.mesh==null or n.material_override!=null:continue
		for slot in n.mesh.get_surface_count():
			if n.get_surface_override_material(slot)!=null:continue
			var raw=n.mesh.surface_get_material(slot) as StandardMaterial3D
			if raw==null or raw.resource_name!=PACK:continue
			if not raw.albedo_texture or not raw.emission_texture or not raw.metallic_texture:continue
			var coat:=_finish_material(raw,Lacquer)
			coat.set_shader_parameter("place",j)
			_slots.append([n,slot,coat,j])

func _finish_material(raw:StandardMaterial3D,recipe:Shader)->ShaderMaterial:
	var coat:=ShaderMaterial.new()
	coat.shader=recipe
	coat.set_shader_parameter("pigments",raw.albedo_texture)
	coat.set_shader_parameter("lamps",raw.emission_texture)
	coat.set_shader_parameter("response",raw.metallic_texture)
	coat.set_shader_parameter("patina",load("res://assets/materials/concrete_floor_02_diff.jpg"))
	return coat

# The support batch is separate from the four landmarks. Acquire it only
# for a film visit, restore our own slot without erasing any later override.
func _piles(enabled:bool)->void:
	if not enabled:
		if is_instance_valid(_pier) and _pier.get_surface_override_material(_pier_slot)==_steel:
			_pier.set_surface_override_material(_pier_slot,null)
		_steel=null
		_pier=null
		_pier_slot=-1
		return
	if is_instance_valid(_pier) or not is_instance_valid(_stage):return
	var n=_stage.find_child("Extension_Catwalk",true,false) as MeshInstance3D
	if not n or not n.mesh or n.material_override!=null:return
	for i in n.mesh.get_surface_count():
		if n.get_surface_override_material(i)!=null:continue
		var raw=n.mesh.surface_get_material(i) as StandardMaterial3D
		if not raw or raw.resource_name!=PACK:continue
		if not raw.albedo_texture or not raw.emission_texture or not raw.metallic_texture:continue
		_pier=n
		_pier_slot=i
		_steel=_finish_material(raw,PileRecipe)
		n.set_surface_override_material(i,_steel)
		break

# Only the film grade allocates these two existing larch maps.
# Per-vertex selection leaves the dock, roof, steps and rails unchanged.
func _gangboard(enabled:bool)->void:
	if not enabled:
		if is_instance_valid(_larch) and _larch.get_surface_override_material(_larch_slot)==_grain:
			_larch.set_surface_override_material(_larch_slot,null)
		_grain=null
		_larch=null
		_larch_slot=-1
		return
	if is_instance_valid(_larch) or not is_instance_valid(_stage):return
	var n=_stage.find_child("TicketsAndTea",true,false) as MeshInstance3D
	if not n or not n.mesh or n.material_override!=null:return
	for i in n.mesh.get_surface_count():
		if n.get_surface_override_material(i)!=null:continue
		var raw=n.mesh.surface_get_material(i) as StandardMaterial3D
		if not raw or raw.resource_name!="Weathered larch" or not raw.albedo_texture or not raw.normal_texture:continue
		_larch=n
		_larch_slot=i
		_grain=ShaderMaterial.new()
		_grain.shader=RampRecipe
		_grain.set_shader_parameter("boards",raw.albedo_texture)
		_grain.set_shader_parameter("ribs",raw.normal_texture)
		n.set_surface_override_material(i,_grain)
		break

func finish(lit:bool,still:bool,film:bool=false)->void:
	film=film and lit
	if lit==_lit and _still==still and film==_film:return
	for row in _slots:
		var n:MeshInstance3D=row[0]
		if not is_instance_valid(n):continue
		var slot:int=row[1]
		var overlay:ShaderMaterial=row[2]
		var present=n.get_surface_override_material(slot)
		if lit:
			if row[3]==3:overlay.set_shader_parameter("spin",not still and film)
			if present==null:n.set_surface_override_material(slot,overlay)
		elif present==overlay:n.set_surface_override_material(slot,null)
	if film!=_film:
		_piles(film)
		_gangboard(film)
	if film and not is_instance_valid(_sources) and is_instance_valid(_host):_reflect()
	if is_instance_valid(_sources):_sources.visible=film
	_lit=lit
	_film=film
	_still=still

func _reflect()->void:
	# Both sources are existing luminous trim. A dark signal office still
	# has its porch light. The optical drum itself remains dark until the
	# in-game handwheel is turned. Neither pool reaches the water.
	_sources=Node3D.new()
	_sources.name="PierPractical"
	_host.add_child(_sources)
	for row in _slots:
		match int(row[3]):
			1:_spot(Vector3(9.61,1.579,-14.88),Vector3(9.61,.0,-13.29),"89eaff",2.72,4.24,53.,.88)
			2:_spot(Vector3(117.,17.025,-154.313),Vector3(117.,14.35,-154.82),"ffbd78",2.87,5.84,56.,.86)

func _spot(at:Vector3,toward:Vector3,colour:String,power:float,reach:float,angle:float,attenuation:float)->void:
	var lamp:=SpotLight3D.new()
	lamp.position=at
	lamp.basis=Basis.looking_at(toward-at,Vector3.UP)
	lamp.light_color=Color(colour)
	lamp.light_energy=power
	lamp.light_specular=.63
	lamp.spot_range=reach
	lamp.spot_angle=angle
	lamp.spot_attenuation=attenuation
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=14.
	lamp.distance_fade_length=11.
	lamp.shadow_enabled=false
	_sources.add_child(lamp)
