extends Node3D
## 旧港 / 码头工坊。安装在原 DistrictArt 下；不改碰撞、任务、视角或照明。
## Each object is an authored spatial cluster, not one draw / tick per window.
const SCENE := "res://assets/v7/harbor/Quayside.glb"
const GATE := "res://assets/cinema/harbor/TidalGate.glb"
const COATS := "res://assets/v7/harbor/HarbourCoats_"
const RANGES := {
	"H7":[120.,175.,223.,73.], # signal silhouettes
	"T7":[0.,110.,143.,0.],
	"M7":[65.,95.,114.,43.], # arcades, bay modules
	"N7":[0.,44.,65.,0.], # close-up fittings
	"D7":[26.,32.,40.,0.], # precision surface details
	"C8":[790.,790.,790.,790.], # fixed upper truss, leaf & towers
	"P8":[610.,735.,790.,0.], # portal filigree & districts
	"L8":[550.,664.,790.,0.], # original lens & work lights
	"W8":[0.,39.,54.,0.], # pier and gallery
	"E8":[0.,39.,54.,0.], # gallery lamps
	"V7":[290.,414.,505.,0.] # outer bay
}
const SIGNAL := preload("res://game/openstory/v7_harbor_signal.gdshader")
const MINERAL := preload("res://game/openstory/cinema_harbor_coats.gdshader")
const TIDE := preload("res://game/openstory/v7_tide.gdshader")
var _slabs:Array=[]
var _art:Array[MeshInstance3D]=[]
var _flags:ShaderMaterial
var _enamel:ORMMaterial3D
var _mineral:ShaderMaterial
var _grade:=-1

static func install(w:Node3D)->void:
	var geo:=w.get_node_or_null("DistrictArt")
	if geo==null or geo.has_node("V7PortWorks"):return
	var source:=load(SCENE) as PackedScene
	if source==null:return
	var hull:=source.instantiate() as Node3D
	if hull==null:return
	var holder:Node3D=load("res://game/openstory/v7_harbor.gd").new()
	holder.name="V7PortWorks"
	geo.add_child(holder)
	holder.add_child(hull)
	var source_gate:=load(GATE) as PackedScene
	if source_gate:
		hull.add_child(source_gate.instantiate())
	holder.call("_dress",w,hull)
	preload("res://game/openstory/cinema_harbor_climb.gd").install(w)
	preload("res://game/openstory/cinema_north_parade.gd").install(w)
	preload("res://game/openstory/cinema_ferry_front.gd").install(w)

func _dress(w:Node3D,hull:Node3D)->void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	_enamel=ORMMaterial3D.new()
	_enamel.resource_name="PORT 07 | Salt, glass and enamel"
	_enamel.vertex_color_use_as_albedo=true
	_enamel.vertex_color_is_srgb=false
	_enamel.albedo_texture=load(COATS+"Base.png")
	_enamel.orm_texture=load(COATS+"ORM.png")
	_enamel.normal_texture=load(COATS+"Normal.png")
	_enamel.normal_scale=.72
	_enamel.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mineral=ShaderMaterial.new()
	_mineral.resource_name="PORT 08 | Storm fronts"
	_mineral.shader=MINERAL
	_mineral.set_shader_parameter("base_map",_enamel.albedo_texture)
	_mineral.set_shader_parameter("orm_map",_enamel.orm_texture)
	_mineral.set_shader_parameter("normal_map",_enamel.normal_texture)
	_mineral.set_shader_parameter("weather",load("res://assets/materials/concrete_floor_02_diff.jpg"))
	_flags=ShaderMaterial.new()
	_flags.shader=SIGNAL
	_flags.set_shader_parameter("cloth",_enamel.albedo_texture)
	var gleam:=StandardMaterial3D.new()
	gleam.resource_name="HARBOUR | Distillery amber glazing"
	gleam.vertex_color_use_as_albedo=true
	gleam.vertex_color_is_srgb=false
	gleam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gleam.albedo_color=Color(1.8,1.51,1.2)
	for node in hull.find_children("*","MeshInstance3D",true,false):
		var part:=node as MeshInstance3D
		if not part or not part.mesh:continue
		if str(part.name).begins_with("T7_"):
			part.material_override=_flags
			part.extra_cull_margin=.26
		elif str(part.name).left(2) in ["L8","E8"]:
			part.material_override=gleam
		else:
			part.material_override=_enamel
		_art.append(part)
	_dress_quay(w)
	add_to_group(&"roofline_detail_profile")
	var host:=w.get_parent()
	var game=host.get("game") if is_instance_valid(host) and "game" in host else null
	var eco:=bool(game.get("_graphics_economy")) if is_instance_valid(game) and "_graphics_economy" in game else false
	set_low_spec(eco)

func set_low_spec(eco:bool)->void:
	# Reuse the existing stage's profile hook. No per-frame timer or signal listener.
	if not _enamel:return
	var w:=get_parent().get_parent()
	var host:=w.get_parent()
	var game=host.get("game") if is_instance_valid(host) and "game" in host else null
	var world=game.get("world") if is_instance_valid(game) and "world" in game else null
	var tier:=int(world.get("_quality")) if is_instance_valid(world) and "_quality" in world else 1
	tier=3 if eco else clampi(tier,0,3)
	_sync_flags(tier)
	if tier==_grade:return
	_grade=tier
	set_meta("tier",tier)
	_enamel.normal_enabled=tier!=3
	for slab in _slabs:
		var target:MeshInstance3D=slab[0]
		var i:int=slab[1]
		var live:=target.get_surface_override_material(i)
		if tier in [1,2] and live==null:
			target.set_surface_override_material(i,slab[2])
		elif not tier in [1,2] and live==slab[2]:
			target.set_surface_override_material(i,null)
	for part in _art:
		var family:=str(part.name).left(2)
		if family in ["H7","M7","N7","W8"]:
			part.material_override=_mineral if tier in [1,2] else _enamel
		var meters:float=RANGES.get(family,RANGES["N7"])[tier]
		part.visible=meters>0.
		if not part.visible:continue
		# Ranges are measured to a cluster's AABB centre. Keep the near end
		# of a wide deck visible, and clip millimetre trims before depth ties.
		if family=="D7":
			var near_pad:float=[10.,14.,18.,0.][tier]
			meters=maxf(meters,.5*part.get_aabb().size.length()+near_pad)
		elif family=="H7":
			if part.name==&"H7_IslandShops":meters=minf(meters,101.)
			if part.name==&"H7_TideClock":meters=minf(meters,135.)
			if part.name==&"H7_SignalMasonry":meters=minf(meters,166.)
		part.visibility_range_end=meters
		part.visibility_range_end_margin=1.5 if family=="D7" else 4.
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (family=="H7" or family in ["W8"] and part.name not in [&"W8_Spillway",&"W8_Grip"]) and tier==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _dress_quay(w:Node3D)->void:
	# Refinish existing mineral slots without editing scene resources. Do not
	# touch the V6.4 relay, film-only overlays, vitreous or generated markers.
	var pigment:=load("res://assets/v7/harbor/TideSlab.png") as Texture2D
	var coats:Dictionary={}
	for label in ["Quay grit","Pitted render"]:
		var wash:=ShaderMaterial.new()
		wash.shader=TIDE
		wash.set_shader_parameter("slab",pigment)
		wash.set_shader_parameter("asphalt",label=="Quay grit")
		coats[label]=wash
	for node in w.get_node("DistrictArt").find_children("*","MeshInstance3D",true,false):
		var piece:=node as MeshInstance3D
		if not piece or piece.material_override or not piece.mesh:continue
		if str(piece.name) in ["WaitingGallery","Sluice_Filter","Fresnel_Lantern","Power0_LastLight","TicketsAndTea","Extension_Catwalk"]:continue
		for slot in piece.mesh.get_surface_count():
			if piece.get_surface_override_material(slot):continue
			var raw:=piece.mesh.surface_get_material(slot) as StandardMaterial3D
			if raw and raw.albedo_texture and coats.has(raw.resource_name):
				_slabs.append([piece,slot,coats[raw.resource_name]])

func _sync_flags(tier:int)->void:
	if _flags==null or not is_inside_tree():return
	var host:=get_parent().get_parent().get_parent()
	var enabled:=is_instance_valid(host) and host.has_method("reduce_motion") and not bool(host.call("reduce_motion"))
	_flags.set_shader_parameter("moving",enabled and tier in [1,2])

func _notification(what:int)->void:
	if what==NOTIFICATION_UNPAUSED and is_inside_tree() and _flags:
		_sync_flags(_grade)
