extends RefCounted
## CUTWATER — the skyscape surrounding the escape route.
## All Blender originals are in assets/beta3/escape/source/Cutwater.blend.
## Only rendering data lives here. No process callback, collisions or RNG.
const KIT = preload("res://assets/beta3/escape/Cutwater.glb")
const FINISH = preload("res://game/escape/beta3_cutwater.gdshader")
const WEATHER = preload("res://assets/materials/concrete_floor_02_diff.jpg")
const QUARTERS := [&"Shipwright",&"Apogee",&"Oxide",&"Conservatory"]
const BAYS := [&"Switchyard",&"Exchanger",&"Shipwright",&"Skyline",&"Dripline"]
const CAPACITY := [4,4,4,8,8]
const INBOARD := AABB(Vector3(-34,-32,-33),Vector3(68,58,34))
const OUTBOARD := AABB(Vector3(-78,-18,-33),Vector3(156,75,34))
static var catalogue := {}
static var finish: ShaderMaterial
var draw: Array[MultiMeshInstance3D] = []
var batches: Array[MultiMesh] = []
var counters := PackedInt32Array([0,0,0,0,0])
var arch: MeshInstance3D
var district := -1
var press := preload("res://game/v7_works/stream.gd").new()

static func _prepare() -> void:
    if not catalogue.is_empty(): return
    # The authored catalogue is a contact sheet; transforms arrange objects
    # for editing in Blender. Copy the mesh references alone, not the scene.
    var scene := KIT.instantiate()
    for part in scene.get_children():
        if part is MeshInstance3D:
            catalogue[part.name] = part.mesh
    scene.free()
    finish = ShaderMaterial.new()
    finish.shader = FINISH
    finish.set_shader_parameter(&"weather",WEATHER)

func setup(roof: Node3D) -> void:
    _prepare()
    press.setup(roof)
    for i in BAYS.size():
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = catalogue[BAYS[i]]
        mm.instance_count = CAPACITY[i]
        mm.visible_instance_count = 0
        mm.custom_aabb = OUTBOARD if i==3 else INBOARD
        if i==4: mm.custom_aabb = AABB(Vector3(-14,-1.55,-32.2),Vector3(28,1.57,32.4))
        batches.append(mm)
        var node := MultiMeshInstance3D.new()
        node.name = [&"CopperDeck",&"PumpRoom",&"Landmark",&"Horizon",&"Soffit"][i]
        node.multimesh = mm
        node.material_override = finish
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        draw.append(node)
        roof.add_child(node)
    arch = MeshInstance3D.new()
    arch.name = &"Gantry"
    arch.mesh = catalogue[&"Threshold"]
    arch.material_override = finish
    arch.hide()
    roof.add_child(arch)

func set_economy(economy: bool) -> void:
    press.set_economy(economy)
    # The same large silhouettes are preserved even on an iGPU. Fall back
    # only on the distant mid-ring crown and close hardware cast shadows.
    for i in draw.size():
        draw[i].visibility_range_end = (116. if i!=3 else 88.) if economy else 0.
        draw[i].lod_bias = .28 if economy else 1.
    arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if economy else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func begin(zone: int,floors: Array=[]) -> void:
    press.begin(zone,floors)
    counters.fill(0)
    for f: Vector4 in floors:
        var t := Transform3D(Basis.from_scale(Vector3(f.w/8.6,1.,(f.z-f.y)/8.)),Vector3(f.x,0,-(f.y+f.z)*.5))
        _stamp(4,t)
    if district!=zone:
        district = zone
        batches[2].mesh = catalogue[QUARTERS[zone]]
    arch.hide()

func _stamp(i: int,t: Transform3D) -> void:
    var slot := counters[i]
    batches[i].set_instance_transform(slot,t)
    counters[i] = slot+1

func building(x: float,z: float,alt: float,w: float,d: float,side: float,ring: int,featured: bool) -> void:
    var basis := Basis(Vector3(side,0,0),Vector3.UP,Vector3(0,0,side))
    var origin := Vector3(x,alt,z)
    press.building(x,z,alt,w,d,side,ring)
    if ring==0:
        # Fixed facade registration, separate scale for the equipment above
        # it so cylinders stay round on near-square commercial buildings.
        _stamp(0,Transform3D(basis.scaled_local(Vector3(w/12.,1.,d/12.38)),origin))
        var k := clampf(minf(w,d)/12.,.82,1.09)
        var variant := posmod(roundi(x*71.+alt*43.),17)/16.
        var turn := .0
        var rise := .97
        if featured:
            rise = .82+variant*.32
            if district==0:
                turn = (variant-.5)*.77
                origin.x -= side*.48
        origin.y += .239*(1.-rise)
        var transform := basis.rotated(Vector3.UP,turn).scaled_local(Vector3(k,rise,k))
        _stamp(2 if featured else 1,Transform3D(transform,origin))
    elif posmod(roundi(x*17.+alt*37.),5)<(3 if ring==1 else 2):
        var rise := clampf(.60+absf(alt)*.024,.62,1.41)
        _stamp(3,Transform3D(basis.scaled_local(Vector3(w/12.,rise,d/12.1)),origin))

func gate(x: float) -> void:
    arch.position = Vector3(x,0,-2)
    arch.show()

func seal() -> void:
    press.seal()
    for i in batches.size():
        batches[i].visible_instance_count = counters[i]
        draw[i].visible = counters[i]>0
