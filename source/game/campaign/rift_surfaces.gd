extends Node3D
## Reversible render-only layer for the three ridge chapters. The original
## V4.1 materials, mesh transforms, shadow batches and physics are left intact.
## Materials load on demand: launching directly in iGPU mode does not upload
## the new scanned cliff / board textures, even on the GL renderer.
const ROOT := "res://game/campaign/"
const IMAGES := "res://assets/materials/"
var _climate: String
var _base: Dictionary
var _timbers: Array
var _slots: Array = []
var _cascade: MultiMesh
var _outfall: Mesh
var _jet: Mesh

static func install(stage: Node3D, palette: Dictionary, climate: String, timbers: Array = []) -> void:
	var skin = new()
	skin.name = "RiftSurfaces"
	skin._base = palette
	skin._climate = climate
	skin._timbers = timbers
	stage.add_child(skin)
	skin.add_to_group(&"roofline_detail_profile")
	var parent := stage.get_parent()
	skin.set_low_spec(parent != null and parent.get("_graphics_economy") == true)

func set_low_spec(economy: bool) -> void:
	if not economy and _slots.is_empty():
		_bind()
	visible = not economy
	for entry in _slots:
		entry[0].material_override = entry[1] if economy else entry[2]
	if _cascade:
		_cascade.mesh = _outfall if economy else _jet

func _surface(shader_name: String, textures := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(ROOT + "rift_" + shader_name + ".gdshader")
	for param: String in textures:
		m.set_shader_parameter(param, load(IMAGES + textures[param] + ".jpg"))
	return m

func _bind() -> void:
	var changes := {}
	var rock: ShaderMaterial
	if _climate == "summit" or _climate == "gorge":
		rock = _surface("massif", {"stone":"cliff_side_diff","relief":"cliff_side_nor_gl"})
		rock.set_shader_parameter("frost", _climate == "summit")
	if _climate == "summit":
		changes[_base.deck] = _surface("ice_deck", {
			"grain":"concrete_floor_02_diff", "relief":"concrete_floor_02_nor_gl"})
	else:
		for name_key in ["floor", "slab", "concrete"]:
			var mix_mat := _surface("cast", {"grain":"concrete_floor_02_diff",
				"relief":"concrete_floor_02_nor_gl", "rough_map":"concrete_floor_02_rough"})
			mix_mat.set_shader_parameter("damp", _climate == "sluice")
			mix_mat.set_shader_parameter("pavement", name_key == "floor")
			mix_mat.set_shader_parameter("ledge", name_key == "slab")
			changes[_base[name_key]] = mix_mat
		if _climate == "gorge":
			changes[_base.wood] = _surface("sleepers", {
				"boards":"weathered_planks_diff", "relief":"weathered_planks_nor_gl"})
		else:
			for slot in ["cascade", "water"]:
				var jet := _surface("spill", {"foam_map":"cliff_side_diff"})
				jet.set_shader_parameter("cascade", slot == "cascade")
				changes[_base[slot]] = jet
	# No changes to emissive markers, signs, avatars, or dynamic parts.
	for tag in ["rust","steel","teal","dark","tank","band","glacier","frame","rescue","bronze","blue","shell","bare"]:
		if not _base.has(tag): continue
		var plain: StandardMaterial3D = _base[tag]
		var metal := _surface("enamel", {"grain":"cliff_side_diff"})
		metal.set_shader_parameter("paint", plain.albedo_color)
		metal.set_shader_parameter("climate", ["sluice","gorge","summit"].find(_climate))
		metal.set_shader_parameter("bare", tag in ["bare","steel","shell"])
		changes[plain] = metal
	for part in get_parent().get_children():
		if part is MultiMeshInstance3D and changes.has(part.material_override):
			_slots.append([part,part.material_override,changes[part.material_override]])
			if part.material_override == _base.get("cascade"):
				_cascade = part.multimesh
				_outfall = _cascade.mesh
				var jet := CylinderMesh.new()
				jet.height = 1.0
				jet.top_radius = .47
				jet.bottom_radius = .59
				jet.radial_segments = 10
				jet.rings = 4
				_jet = jet
		elif part is MeshInstance3D and part.name in [&"SedimentaryBasin", &"AlpineMassif"]:
			_slots.append([part,part.material_override,rock])
	preload("res://game/campaign/rift_hardware.gd").new().populate(self, _climate, _timbers)
