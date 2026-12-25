extends Node
## No process callback, signals, colliders, nav or changes to the original moving assemblies.
## North Works uses the V6.4 district as a read-only spatial survey.
const ART := "res://assets/v7/station/NorthWorks.glb"
const MAP := "res://assets/v7/station/NorthWorks_"
var _originals: Array[Node3D] = []
var _new_courts: Array[Node3D] = []
var _ranges: Array[Array] = []
var _alloy: ORMMaterial3D
var _cove: ORMMaterial3D
var _normal: Texture2D
var _old_spec := -1

static func install(w: Node3D) -> void:
    var art: Node3D = w.prop(ART, Vector3.ZERO)
    if not is_instance_valid(art) or not art.get_child_count(): return
    var overlay := new()
    overlay.name = &"NorthWorksDressing"
    w.add_child(overlay)
    overlay._fit(w, art, true)

func _fit(w: Node3D, art: Node3D, cinema := false) -> void:
    _alloy = ORMMaterial3D.new()
    _alloy.resource_name = &"North Works • Patinated steel"
    _alloy.vertex_color_use_as_albedo = true
    _alloy.albedo_texture = load(MAP + "Pigment.png") as Texture2D
    _alloy.orm_texture = load(MAP + "ORM.png") as Texture2D
    _alloy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    _alloy.emission_enabled = true
    _alloy.emission_energy_multiplier = .56
    _alloy.emission_texture = load(MAP + "Afterglow.png") as Texture2D
    _alloy.normal_scale = .74
    if not _alloy.albedo_texture or not _alloy.orm_texture or not _alloy.emission_texture:
        art.visible = false
        return
    # Keep the original salt-roof surface and UVs available to the existing
    # profile-owned wet shader. No extra animation or budget callback.
    var rain := art.find_child("NorthWorksSaltRoof",true,false) as MeshInstance3D
    var stock := w.find_child("Court_NorthWest_00",true,false) as MeshInstance3D
    var coated := false
    if rain and stock and stock.mesh and rain.mesh:
        for i in stock.mesh.get_surface_count():
            var base := stock.mesh.surface_get_material(i) as StandardMaterial3D
            if base and base.resource_name == "Pitted render" and base.albedo_texture and base.normal_texture:
                rain.mesh = rain.mesh.duplicate()
                rain.mesh.surface_set_material(0,base)
                coated = true
                break
    for node: Node3D in art.find_children("Recast_Court_*", "Node3D", true, false):
        var prior := w.find_child(String(node.name).trim_prefix("Recast_"), true, false) as MeshInstance3D
        if not prior or not node.find_child("CourtHouse_*",true,false) or (prior == stock and not coated):
            node.hide()
            continue
        _originals.append(prior)
        _new_courts.append(node)
    for m: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
        if m == rain: continue
        m.material_override = _alloy
        var key := String(m.name).get_slice("_",0)
        match key:
            "CourtHouse", "RoofCabin":
                # Fully solid replacements never fade into air.
                pass
            "Fine":
                _ranges.append([m, 76., 0.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            "Joint":
                _ranges.append([m, 93. if m.name == &"Joint_PlazaGrilles" else 65., 0.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            "Rivet":
                _ranges.append([m, 37., 0.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            "Sky":
                _ranges.append([m, 475., 310.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            "Signal":
                _ranges.append([m, 285., 158.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _:
                _ranges.append([m, 184., 85.])
                m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if cinema: preload("res://game/v7/chiming_hall.gd").install(w,self)
    add_to_group(&"roofline_detail_profile")
    var director := w.get_parent()
    var game: Object = director.get("game") if director and "game" in director else null
    set_low_spec(game != null and "_graphics_economy" in game and game.get("_graphics_economy") == true)

func set_low_spec(eco: bool) -> void:
    if _old_spec == int(eco): return
    _old_spec = int(eco)
    # Restore the original atlas-batched exterior on economy; no per-frame updates.
    for m in _originals: m.visible = eco
    for m in _new_courts: m.visible = not eco
    for tier in _ranges:
        var m := tier[0] as MeshInstance3D
        var far := float(tier[2 if eco else 1])
        m.visible = far > 0.
        if m.visible:
            m.visibility_range_end = far
            m.visibility_range_end_margin = clampf(far * .09, 2., 26.)
    if not eco and not _normal: _normal = load(MAP + "NormalGL.png") as Texture2D
    _alloy.normal_texture = null if eco else _normal
    _alloy.normal_enabled = not eco and _normal != null
    if _cove:
        _cove.normal_texture = _alloy.normal_texture
        _cove.normal_enabled = _alloy.normal_enabled
