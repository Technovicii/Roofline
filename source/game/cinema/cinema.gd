extends Node3D
## Original ROOFLINE V5 art pass. This branch is visual-only: it never touches
## the runner, the simulation clock, map data, collision masks or route logic.
const LENS = preload("res://game/cinema/lens.gdshader")
const FIELD := AABB(Vector3(-2048,-512,-2048),Vector3(4096,1024,4096))
const COLOR := ["ffc080", "fff0c4", "000000", "ffce99", "ffe4bc", "fff3d3",
	"000000", "000000", "afd8ff", "f7bc72", "ffb883", "bdcdf3", "ffab57", "fff5cf", "000000"]
const GAIN := [.93,.68,0.,.94,.88,.60,0.,0.,.34,.78,.72,.18,.95,.69,0.]
var footfall := preload("res://game/cinema/contact.gd").new()
var lens := MeshInstance3D.new()
var glass := ShaderMaterial.new()
var _want_lens := false
var _want_veil := false
var _scaled_target := false

## On Compatibility, a scaled viewport plus a depth-reading material can
## repeatedly fail back-buffer allocation. Skip only the two depth consumers
## while scaled; keep sunlight, meshes, particles and shadow detail intact.
func set_scaled_target(scaled: bool) -> void:
	_scaled_target = scaled
	lens.visible = _want_lens and not scaled
	veil.visible = _want_veil and not scaled

func _init() -> void:
	name = "Cinema"
	lens.name = "Lens"
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	lens.mesh = quad
	glass.shader = LENS
	glass.render_priority = 105
	lens.material_override = glass
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.custom_aabb = FIELD
	lens.ignore_occlusion_culling = true
	add_child(lens)
	_make_air()
	add_child(footfall)

func configure(quality: int, chapter: int, preset: int, direction: Vector3, effects: bool, quiet: bool) -> void:
	var idx := chapter if chapter >= 0 else 12 + preset
	var hue := Color(COLOR[idx])
	_want_lens = quality == 2
	lens.visible = _want_lens and not _scaled_target
	glass.set_shader_parameter("sun_direction",direction)
	glass.set_shader_parameter("quiet",quiet)
	glass.set_shader_parameter("scatter_color",Vector3(hue.r,hue.g,hue.b))
	glass.set_shader_parameter("scatter",float(GAIN[idx])*(.63 if quiet else 1.))
	_air(quality,idx,direction,effects and not quiet)
	footfall.configure(quality == 2 and effects and not quiet,idx)

# Independent art direction for all twelve chapters and the three
# city skies. Wind is metres/second. Each air volume is a single draw call.
# [family, count, colour, diameter, opacity, wind, haze colour, opacity]
const AIR := [
	[0,340,"ffdbab",.043,.53,Vector3(.74,-.3,.31),"ffdbbc",.09],
	[1,235,"ee9297",.084,.91,Vector3(.38,-.46,.15),"dff1bf",.07],
	[0,470,"abecf0",.034,.58,Vector3(.14,-.18,-.1),"86d0d2",.17],
	[0,590,"ffb378",.049,.56,Vector3(-1.13,.03,.32),"ffb78a",.27],
	[2,1910,"f0fbff",.055,.92,Vector3(1.64,-1.31,.42),"ddedff",.21],
	[0,308,"ffedcf",.034,.49,Vector3(.07,-.06,.14),"a5c6dd",.09],
	[3,487,"ffc550",.041,.98,Vector3(.49,1.48,-.23),"bb765f",.25],
	[4,530,"c1e4f8",.046,.54,Vector3(3.64,-.79,1.),"daf3f8",.24],
	[2,1610,"c4e7ff",.047,.85,Vector3(-1.,-1.01,.62),"91b4ef",.14],
	[0,419,"f9c684",.048,.67,Vector3(1.31,-.29,.37),"ebbc8a",.10],
	[3,445,"ffd291",.034,.55,Vector3(-.58,1.34,.41),"886d61",.13],
	[4,490,"cae2ff",.056,.48,Vector3(2.23,-1.29,.73),"7b99b7",.17],
	[0,485,"ffdf9f",.045,.67,Vector3(.46,-.15,.41),"f7b783",.10],
	[0,242,"fff7ce",.038,.49,Vector3(-.46,-.17,.42),"aac7e4",.05],
	[4,406,"c1dbff",.04,.44,Vector3(2.2,-.82,.87),"a7bdf6",.17]
]
var drift := MultiMeshInstance3D.new()
var veil := MultiMeshInstance3D.new()
var specks := ShaderMaterial.new()
var mist := ShaderMaterial.new()

static func _field(node: MultiMeshInstance3D, material: ShaderMaterial, count: int, seed_no: int) -> void:
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.use_custom_data = true
	bank.mesh = QuadMesh.new()
	bank.instance_count = count
	var gen := RandomNumberGenerator.new()
	gen.seed = seed_no
	for i in count:
		bank.set_instance_transform(i,Transform3D.IDENTITY)
		bank.set_instance_custom_data(i,Color(gen.randf(),gen.randf(),gen.randf(),gen.randf()))
	node.multimesh = bank
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = FIELD

func _make_air() -> void:
	drift.name = "Airborne"
	veil.name = "SaltHaze"
	specks.shader = preload("res://game/cinema/drift.gdshader")
	mist.shader = preload("res://game/cinema/veil.gdshader")
	mist.render_priority = -4
	var noise := FastNoiseLite.new()
	noise.seed = 497041
	noise.frequency = .038
	noise.fractal_octaves = 5
	var cloud := noise.get_seamless_image(128,128)
	cloud.generate_mipmaps()
	mist.set_shader_parameter("cloud",ImageTexture.create_from_image(cloud))
	_field(drift,specks,1910,281046)
	_field(veil,mist,126,461999)
	add_child(drift)
	add_child(veil)

func _air(quality: int, idx: int, direction: Vector3, enabled: bool) -> void:
	drift.visible = enabled and quality in [1,2]
	_want_veil = enabled and quality == 2
	veil.visible = _want_veil and not _scaled_target
	if not drift.visible: return
	var a: Array = AIR[idx]
	var tint := Color(a[2])
	var fog := Color(a[6])
	drift.multimesh.visible_instance_count = int(a[1]) if quality == 2 else int(float(a[1])*.48)
	specks.set_shader_parameter("family",a[0])
	specks.set_shader_parameter("hue",Vector3(tint.r,tint.g,tint.b))
	specks.set_shader_parameter("radius",a[3])
	specks.set_shader_parameter("density",a[4])
	specks.set_shader_parameter("wind",a[5])
	specks.set_shader_parameter("light",direction)
	mist.set_shader_parameter("wind",a[5])
	mist.set_shader_parameter("hue",Vector3(fog.r,fog.g,fog.b))
	mist.set_shader_parameter("density",a[7])
