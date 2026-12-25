extends Node3D
## Three Horizons: deliberately free of quest, movement and collision logic.
## Mounted once after stage geography, repair state and weather are available.
const ServiceCages = preload("res://game/openstory/vista/service_lamp.gd")
const FilmStock = preload("res://game/openstory/vista/film_stock.gd")
const HarborGlass = preload("res://game/openstory/vista/harbor_glass.gd")
const NightShift = preload("res://game/openstory/vista/nightshift.gd")
const Joinery = preload("res://game/openstory/vista/joinery.gd")
const Perch = preload("res://game/openstory/vista/perch.gd")
const ASSETS := "res://assets/v64/vista/"
const RELIEF := "res://assets/cinema/terrain/"
const KNIFE := preload("res://game/openstory/vista/fold.gdshader")
const SKY := preload("res://game/openstory/vista/sky.gdshader")
const TIDE := preload("res://game/openstory/vista/tide.gdshader")
const FLIGHT := preload("res://game/openstory/vista/flight.gdshader")
const WIND := preload("res://game/openstory/vista/curl.gdshader")
const LINEN := preload("res://game/openstory/vista/linen.gdshader")
const INHABITANTS := preload("res://game/v7_inhabitants.gdshader")
const CLIFF := preload("res://assets/materials/cliff_side_diff.jpg")
const SHORES := preload("res://assets/cinema/terrain/skyline.png")
const WAVES := preload("res://assets/v64/vista/chop.png")
const ROLL := [preload("res://assets/sky/wasteland-clouds.hdr"),
	preload("res://assets/sky/industrial-sunset.hdr"),
	preload("res://assets/sky/qwantani-dusk.hdr")]
const DISTRICTS := ["market","harbor","station"]
const WATER_Y := [-4.,-2.10,-1.45]
# Morning through glass tiles; low copper tide; the evening train.
const STOCK := [
	{"az":33.,"alt":25.,"source":7.73,"offset":.600,"gain":.36,
		"key":"ffe3b8","key_e":1.27,"key_s":.255,"shade":"aeccdb","fill":.275,
		"ambient":"acbed1","amb":.355,"fog":"a4becc","fog_e":.71,
		"sky":"497ea8","cloud":"ffe1ba","water":"174052","shoal":"4c8b88",
		"exposure":.83,"white":1.18,"sat":1.04,"contrast":1.09},
	{"az":-17.,"alt":10.3,"source":4.22,"offset":.6012,"gain":.40,
		"key":"ffce92","key_e":1.31,"key_s":.16,"shade":"a0c5de","fill":.346,
		"ambient":"9bb3d2","amb":.389,"fog":"b49b96","fog_e":.73,
		"sky":"37547a","cloud":"ffb78a","water":"0e3046","shoal":"316d79",
		"exposure":.865,"white":1.18,"sat":1.045,"contrast":1.079},
	{"az":156.,"alt":23.,"source":18.,"offset":.592,"gain":.11,
		"key":"e7e6ed","key_e":.875,"key_s":.315,"shade":"a4cbee","fill":.31,
		"ambient":"a8bcdb","amb":.385,"fog":"918eac","fog_e":.624,
		"sky":"172848","cloud":"b88285","water":"10233d","shoal":"435679",
		"exposure":.85,"white":1.135,"sat":1.07,"contrast":1.075}
]
# Grazing light only. Each card is a bespoke "return" for existing lit
# windows and lamps; distance fade keeps them off unrelated streets.
const GRAZE := [
	[[Vector3(75.,22.,-98.),Vector3(72.,20.,-105.),"ffe4a2",1.46,10.5],
	 [Vector3(77.4,5.34,-18.63),Vector3(75.56,2.82,-19.64),"ffd89b",1.25,5.8],
	 [Vector3(82.6,5.34,-18.63),Vector3(84.44,2.82,-19.64),"ffddbf",1.24,5.8],
	 [Vector3(79.,24.,-157.),Vector3(80.,21.,-163.),"ffac64",1.68,12.]],
	[[Vector3(12.1,3.78,-101.36),Vector3(12.1,1.12,-103.14),"ffcd8e",1.88,5.9],
	 [Vector3(23.9,3.78,-101.36),Vector3(23.9,1.12,-103.14),"ffd4a6",1.76,5.9]],
	[[Vector3(5.,31.,-176.),Vector3(0.,28.,-181.),"e2f3ff",1.92,11.],
	 [Vector3(128.,15.,-23.),Vector3(132.,9.,-26.),"ffba78",1.62,12.],
	 [Vector3(6.7,3.97,20.2),Vector3(4.56,.9,18.4),"ffda9e",2.07,7.8],
	 [Vector3(-6.7,3.97,20.2),Vector3(-4.50,1.1,18.4),"ffd398",2.04,7.8]]
]
const WAYPOINTS := [
	[Vector3(96,25,81),Vector3(55,20,46),Vector3(12,19,13),Vector3(-3,18,-2),
	 Vector3(24,22,-23),Vector3(66,26,-54),Vector3(81,31,-86),Vector3(90,31,-120),
	 Vector3(98,34,-157),Vector3(83,36,-187),Vector3(55,34,-174),Vector3(43,33,-113),
	 Vector3(94,34,-54),Vector3(125,33,-11),Vector3(132,34,53),Vector3(122,31,92)],
	[Vector3(101,24,-121),Vector3(86,27,-151),Vector3(102,29,-181),Vector3(142,28,-179),
	 Vector3(157,23,-153),Vector3(147,22,-122),Vector3(143,29,-82),Vector3(99,33,-65),
	 Vector3(53,28,-91),Vector3(40,21,-109),Vector3(71,26,-114)]
]
const E_FIELDS := ["sky","fog_mode","fog_enabled","fog_density","fog_depth_begin","fog_depth_end",
	"fog_depth_curve","fog_light_color","fog_light_energy","fog_sun_scatter","fog_aerial_perspective",
	"ambient_light_energy","ambient_light_color","tonemap_exposure","tonemap_white",
	"adjustment_contrast","adjustment_saturation"]
const L_FIELDS := ["basis","light_color","light_energy","light_specular","shadow_opacity","visible"]

var _world
var _stage: Node3D
var _region := 0
var _snapshot: Array = []
var _grade: Dictionary
var _wake := .0
var _powered := false
var _reply := .0
var _relaying := false
var _pushed := -1.
var _star := Vector3.UP
var _active := false
var _economy := false
var _entry_economy := false
var _still := false
var _sky: Sky
var _initial_size := Sky.RADIANCE_SIZE_128
var _mountain := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _wind := ShaderMaterial.new()
var _sky_mat := ShaderMaterial.new()
var _return: Node3D
var _water_node: MeshInstance3D
var _shore: MeshInstance3D
var _lanterns: MeshInstance3D
var _flight: MultiMeshInstance3D
var _perch: Perch
var _checked_perch := false
var _joinery: Joinery
var _night_shift: NightShift
var _harbor_glass: HarborGlass
var _film: FilmStock
var _film_allowed := true
var _curls: MultiMeshInstance3D
var _sources: Array[Node3D] = []

# Per-visit override for comparison or a deliberately neutral shot. No
# graphics profile, accessibility setting or player save is changed here.
func set_film_enabled(allow:bool) -> void:
	if _film_allowed==allow: return
	_film_allowed=allow
	if _active and is_instance_valid(_world) and _wants_film()!=is_film_active():
		_relight()

func is_film_active() -> bool:
	return _film!=null

func _wants_film() -> bool:
	return _film_allowed and _world._quality==2 and not _world._low_spec and not _world._quiet

func _init() -> void:
	name = "ThreeHorizons"
	set_process(false)
	# Returned light is created by mount(), not here. Stages used in
	# headless collision probes need never mount the visual layer.

func _copy(object: Object, fields: Array) -> void:
	var values := {}
	for k in fields: values[k] = object.get(k)
	_snapshot.append([object,values])

func _restore() -> void:
	if is_instance_valid(_world) and _world.has_signal("visual_budget_changed") and _world.visual_budget_changed.is_connected(_sync_view):
		_world.visual_budget_changed.disconnect(_sync_view)
	if _film:
		_film.release()
		_film=null
	_film_allowed=true
	if _harbor_glass:
		_harbor_glass.finish(false,true,false)
		_harbor_glass=null
	if _night_shift:
		_night_shift.release()
		_night_shift=null
	if _joinery:
		_joinery.finish(false)
		_joinery = null
	_perch = null
	_checked_perch = false
	for entry in _snapshot:
		if not is_instance_valid(entry[0]): continue
		for k in entry[1]: entry[0].set(k,entry[1][k])
	_snapshot.clear()
	# Keep a quality change made in the district. Otherwise put back the
	# exact entry size (also handles a temporary low-spec -> high round trip).
	if is_instance_valid(_world) and _entry_economy!=bool(_world._low_spec):
		var base: Sky = _world.environment.sky
		base.sky_material = _world._lean if _world._low_spec else _world.film
		base.radiance_size = Sky.RADIANCE_SIZE_32 if _world._low_spec else Sky.RADIANCE_SIZE_128
		_world.bounce.visible = not _world._low_spec
		_world.apply_preset(_world.preset)
	elif _sky and _sky.radiance_size!=_initial_size:
		_sky.radiance_size = _initial_size
	_sky = null

func mount(stage: Node3D, world: WorldEnvironment, index: int) -> void:
	if _active: unmount()
	if index < 0 or index > 2 or not is_instance_valid(world) or world.environment == null or world.environment.sky == null: return
	if get_parent() == null: stage.add_child(self)
	if get_parent() != stage: return
	_active = true
	_stage = stage
	_world = world
	_region = index
	_grade = STOCK[index]
	_relaying = false
	_reply = 1. if _powered else 0.
	_pushed = -1.
	_entry_economy = bool(_world._low_spec)
	# The host builds a private Sky in VisualAtmosphere.prepare(). Keep
	# the resource and its two renderer-owned reflection textures alive
	# across districts. Only swap the plate; disposing a freshly resized
	# off-screen dome can strand its cubemap scratch buffers in GL 4.5.1.
	_sky = world.environment.sky
	_initial_size = _sky.radiance_size
	_copy(world.environment,E_FIELDS)
	_copy(_sky,["sky_material"])
	_copy(_world.sun,L_FIELDS)
	_copy(_world.bounce,L_FIELDS)
	_copy(_world.birds,["visible"])
	_sky_mat.shader = SKY
	_mountain.shader = KNIFE
	_water.shader = TIDE
	_wind.shader = WIND
	_mountain.set_shader_parameter("basalt",CLIFF)
	_mountain.set_shader_parameter("contour",load(RELIEF+DISTRICTS[index]+"_gradient.png"))
	_water.set_shader_parameter("coast",SHORES)
	_water.set_shader_parameter("slopes",WAVES)
	_sky_put("plate",ROLL[index])
	var far_scene := load(RELIEF+DISTRICTS[index]+".glb") as PackedScene
	if far_scene != null:
		var models := far_scene.instantiate()
		add_child(models)
		_shore = models.find_child("Faults",true,false) as MeshInstance3D
		_lanterns = models.find_child("Lanterns",true,false) as MeshInstance3D
		for n in [_shore,_lanterns]:
			if is_instance_valid(n):
				n.material_override = _mountain
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bind_water()
	_bind_wind()
	_bind_birds()
	if index==0:
		_joinery = Joinery.new()
		_joinery.bind(stage,self)

	_bounce_cards()
	_wake = .0
	_relight()
	_bind_residents()
	_apply_reply()
	if _world.has_signal("visual_budget_changed"):
		_world.visual_budget_changed.connect(_sync_view)
	set_process(true)

func _disconnect_sources() -> void:
	for i in _sources.size():
		var n := _sources[i]
		if not is_instance_valid(n): continue
		var cb := _refresh_column.bind(i)
		var off := _vanish.bind(i)
		if n.visibility_changed.is_connected(cb): n.visibility_changed.disconnect(cb)
		if n.tree_exiting.is_connected(off): n.tree_exiting.disconnect(off)
	_sources.clear()

func unmount() -> void:
	if not _active: return
	set_process(false)
	_active = false
	_disconnect_sources()
	_restore()
	for n in get_children(): n.free()
	_world = null
	_stage = null
	_flight = null
	_curls = null
	_water_node = null
	_return = null

func _exit_tree() -> void:
	if _active:
		_disconnect_sources()
		_restore()
		_active = false
		_world = null
		_stage = null

# apply_results is called before mount on every fresh visit, and after a
# confirmed story change. No save writes, timers or extra lamps are needed.
func reflect_results(flags: Array) -> void:
	if flags.is_empty(): return
	var confirmed := (int(flags[0]) & 4) != 0
	if confirmed == _powered: return
	_powered = confirmed
	_relaying = confirmed and _active and not _still and not _economy
	_reply = 1. if confirmed and not _relaying else .0
	if _active: _apply_reply()

func _apply_reply() -> void:
	_mountain.set_shader_parameter("response",_reply)
	_water.set_shader_parameter("response",_reply)
	_pushed = _reply

func _echo(dt: float) -> void:
	if not _relaying: return
	if _still or _economy or _world._quiet or _world._low_spec:
		_reply = 1.
	else:
		# If a hand-in is showing, wait for the player to regain control.
		var director := _stage.get_parent()
		if is_instance_valid(director) and director.has_method("travel") and director.get("flow") != "play":
			return
		var duration := 5.1 if _region==1 else 3.35
		_reply = minf(1.,_reply+dt/duration)
	if _reply>=1.: _relaying = false
	if not _relaying or _reply-_pushed>=.005: _apply_reply()

func _process(delta: float) -> void:
	if not _active or not is_instance_valid(_world): return
	# Input interpolation has already presented the runner's two shoe meshes.
	if _region==2 and _film:_film.wet_step()
	_echo(delta)
	if _perch and _perch.air >= .0: _perch.fly(delta)
	_wake -= delta
	if _wake > 0.: return
	var elapsed := .18-_wake
	_wake = .18
	if not is_instance_valid(_world): return
	_sync_view()

	if _region!=2:
		# Reuse the weather poll. No pier scenes for the economy tier
		# unless a player deliberately enables the higher quality later.
		var birds := _show_birds()
		if birds and not _checked_perch:
			_checked_perch = true
			var wildlife := Perch.new()
			if wildlife.bind(self,_stage,_region): _perch = wildlife
		if _perch: _perch.scan(birds,elapsed)

# Settings are applied synchronously, including when the F4 panel pauses
# the SceneTree. Keep the old poll for independent weather/preset writers.
func _sync_view()->void:
	if not _active or not is_instance_valid(_world):return
	var e: Environment = _world.environment
	if _wants_film()!=is_film_active() or _economy != _world._low_spec or _still != _world._quiet or e.sky != _sky or _sky.sky_material != _sky_mat or not is_equal_approx(e.fog_density,_depth()):
		_relight()
	else:
		if _film: _film.update(self)
		_world.birds.hide()
		if is_instance_valid(_flight): _flight.visible = _show_birds()

func _sky_put(key:StringName,value:Variant)->void:
	# Setting the same uniform still dirties the Compatibility cubemap.
	if _sky_mat.get_shader_parameter(key)!=value:
		_sky_mat.set_shader_parameter(key,value)

func _depth() -> float:
	if _region == 1: return .00245
	return .86 if not _economy else .82

func _show_birds() -> bool:
	return not _economy and not _still and bool(_world._birds_enabled)

func _tint(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r,c.g,c.b)

func _relight() -> void:
	_economy = _world._low_spec
	_still = _world._quiet
	if _wants_film():
		if not _film: _film=FilmStock.new()
	elif _film:
		_film.release()
		_film=null
	_grade=_film.negative(_region,STOCK[_region]) if _film else STOCK[_region]
	_world.birds.hide()
	var env: Environment = _world.environment
	var light: DirectionalLight3D = _world.sun
	var fill: DirectionalLight3D = _world.bounce
	var g := _grade
	var az := deg_to_rad(float(g.az))
	var elev := deg_to_rad(float(g.alt))
	var right := Vector3(cos(az),0.,sin(az))
	var front := Vector3(sin(az),0.,-cos(az))
	var tilt := elev-deg_to_rad(float(g.source))
	_star = front.rotated(right,elev)
	light.basis = Basis.looking_at(-_star,Vector3.UP)
	light.light_color = Color(g.key)
	light.light_energy = g.key_e
	light.light_specular = g.key_s
	light.shadow_opacity = .83 if _region == 2 else .91
	fill.light_color = Color(g.shade)
	fill.light_energy = g.fill
	fill.rotation_degrees = Vector3(-29.,-float(g.az),0.)
	fill.visible = not _economy
	env.ambient_light_color = Color(g.ambient).lerp(Color.WHITE,.185) if _economy else Color(g.ambient)
	env.ambient_light_energy = float(g.amb)+(.51 if _economy else .0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL if _region == 1 else Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 15.
	env.fog_depth_end = 425. if _region==0 else 458.
	env.fog_depth_curve = 1.17
	env.fog_density = _depth()
	env.fog_sun_scatter = 0. if _economy else .057
	env.fog_aerial_perspective = 0. if _economy else .145
	env.fog_light_color = Color(g.fog)
	env.fog_light_energy = g.fog_e
	env.tonemap_exposure = float(g.exposure)+(.025 if _economy else .0)
	env.tonemap_white = g.white
	env.adjustment_contrast = .994 if _economy else float(g.contrast)
	env.adjustment_saturation = g.sat
	if _sky.sky_material!=_sky_mat:_sky.sky_material=_sky_mat
	var size:=Sky.RADIANCE_SIZE_32 if _economy else Sky.RADIANCE_SIZE_128
	if _sky.radiance_size!=size:_sky.radiance_size=size
	if env.sky!=_sky: env.sky = _sky
	_sky_put("star",_star)
	_sky_put("key",_tint(g.key))
	_sky_put("region",_region)
	_sky_put("economy",_economy)
	_sky_put("zenith",_tint(g.sky))
	_sky_put("stratus",_tint(g.cloud))
	for mat in [_mountain,_water]:
		mat.set_shader_parameter("star",_star)
		mat.set_shader_parameter("key",_tint(g.key))
		mat.set_shader_parameter("region",_region)
		mat.set_shader_parameter("economy",_economy)
	_water.set_shader_parameter("zenith",_tint(g.sky))
	_water.set_shader_parameter("stratus",_tint(g.cloud))
	_sky_put("offset_u",g.offset)
	_sky_put("bias",g.gain)
	_sky_put("axes",Basis(right,Vector3.UP.rotated(right,tilt),front.rotated(right,tilt)))
	_mountain.set_shader_parameter("haze",_tint(g.fog))
	_water.set_shader_parameter("trough",_tint(g.water))
	_water.set_shader_parameter("shallows",_tint(g.shoal))
	_water.set_shader_parameter("still",_still)
	_wind.set_shader_parameter("still",_still)
	_wind.set_shader_parameter("economy",_economy)
	if is_instance_valid(_lanterns): _lanterns.visible = not _economy or _region!=1
	if is_instance_valid(_flight): _flight.visible = _show_birds()
	if is_instance_valid(_return):
		_return.visible = not _economy
		ServiceCages.fit(_stage,_return,_region,_economy)
	# The economy profile does not allocate these surface overrides on arrival.
	if _region==1 and not _economy and not _harbor_glass:
		_harbor_glass=HarborGlass.new()
		_harbor_glass.bind(_stage,self)
	if _region==2 and not _economy and not _night_shift:
		_night_shift=NightShift.new()
		_night_shift.bind(_stage)
	if _film:
		_film.expose(self)
	else:
		_sky_put("film_stock",false)
		_mountain.set_shader_parameter("film_stock",false)
	if _joinery: _joinery.finish(not _economy)
	if _harbor_glass: _harbor_glass.finish(not _economy,_still,is_film_active())
	if _night_shift: _night_shift.finish(not _economy,is_film_active())
	if _night_shift and _film:
		var director:=_stage.get_parent()
		if is_instance_valid(director) and "p" in director:
			_film.bind_bays(director.p,_night_shift.wet_slots)
			_film.wet_step()

# Every resident shares two copies of the local bounced light: textile
# and eyes/lip. Do not tint a custom actor, real texture, or held prop.
# The Blender AO and per-face colour remain in the vertex stream.
func _bind_residents() -> void:
	var residents: Variant = _stage.get("residents")
	if not residents is Dictionary or residents.is_empty(): return
	var layers: Array[ShaderMaterial] = []
	var dressed: Dictionary = {}
	var local_return := float([.228,.209,.248][_region])
	var local_plaster := _tint(["fff1df","ffebd7","ececff"][_region])
	for pigment: float in [1.,.28]:
		var mat := ShaderMaterial.new()
		mat.shader = LINEN
		mat.set_shader_parameter("sun",_star)
		mat.set_shader_parameter("surface",pigment)
		mat.set_shader_parameter("return_energy",local_return)
		mat.set_shader_parameter("plaster",local_plaster)
		layers.append(mat)
	for actor in residents.values():
		if not is_instance_valid(actor) or not actor is Node3D: continue
		for node in actor.find_children("*","MeshInstance3D",true,false):
			var piece := node as MeshInstance3D
			if piece.mesh==null: continue
			var label := String(piece.name)
			var detail := label.ends_with("_Eyes") or label.ends_with("_Lip")
			if piece.material_override!=null:
				var original_dress := piece.material_override as ShaderMaterial
				if not original_dress or original_dress.shader!=INHABITANTS or not original_dress.has_meta(&"v7_cast_base"): continue
				var variant_key:="%d/%d"%[original_dress.get_instance_id(),int(detail)]
				if not dressed.has(variant_key):
					var region_dress:=original_dress.duplicate() as ShaderMaterial
					region_dress.set_shader_parameter("resident_sun",_star)
					region_dress.set_shader_parameter("resident_ocular",.28 if detail else 1.)
					region_dress.set_shader_parameter("resident_return",local_return)
					region_dress.set_shader_parameter("resident_plaster",local_plaster)
					dressed[variant_key]=region_dress
				_copy(piece,["material_override"])
				piece.material_override=dressed[variant_key]
				continue
			if piece.mesh.get_surface_count()!=1 or piece.get_surface_override_material(0)!=null: continue
			var original := piece.mesh.surface_get_material(0) as StandardMaterial3D
			if not original or original.albedo_texture or not original.vertex_color_use_as_albedo: continue
			if not original.resource_name.begins_with("YH "): continue
			_copy(piece,["material_override"])
			piece.material_override = layers[1 if detail else 0]

func _bounce_cards() -> void:
	if GRAZE[_region].is_empty(): return
	_return = Node3D.new()
	_return.name = "GrazingLight"
	add_child(_return)
	for data in GRAZE[_region]:
		var lamp := SpotLight3D.new()
		_return.add_child(lamp)
		lamp.position = data[0]
		lamp.basis = Basis.looking_at(data[1]-data[0],Vector3.UP)
		lamp.light_color = Color(data[2])
		lamp.light_energy = data[3]
		lamp.light_specular = .70
		lamp.spot_range = data[4]
		lamp.spot_angle = 43.
		lamp.spot_attenuation = .71
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 17.
		lamp.distance_fade_length = 14.
		lamp.shadow_enabled = false

func _bind_water() -> void:
	# Do not mutate stage-owned Mesh or Material: swapping references is
	# reversible even when returning to a reused scene on a profile change.
	var old: Material = _stage.get("_water_mat")
	if old != null:
		for item in _stage.find_children("*","MeshInstance3D",true,false):
			if item.material_override == old and item.mesh is PlaneMesh:
				_water_node = item
				_copy(item,["mesh","material_override","cast_shadow"])
				break
	if _water_node==null:
		_water_node = MeshInstance3D.new()
		_water_node.name = "RingLake"
		add_child(_water_node)
		_water_node.position.y = WATER_Y[_region]
	var plane := PlaneMesh.new()
	plane.size = Vector2(2380.,2380.)
	_water_node.mesh = plane
	_water_node.material_override = _water
	_water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.set_shader_parameter("shelf",_foam_map(_stage.get("atlas")))

func _foam_map(panels: Array) -> Texture2D:
	# One-channel mask. Only low, static, axis-aligned slabs cause white water;
	# nobody sees the outline of a future span before repairing it.
	var sheet := Image.create(1024,1024,false,Image.FORMAT_R8)
	var page := Rect2i(0,0,1024,1024)
	var boxes: Array[Rect2i] = []
	for panel in panels:
		if panel.has("poly") or not bool(panel.get("show",true)): continue
		var y := float(panel.get("level",0.))
		if y>1.4 or y<float(WATER_Y[_region])-.3: continue
		var a: Vector2 = panel.a
		var b: Vector2 = panel.b
		var low := Vector2i((a*(1024./544.)+Vector2(512.,512.)).floor())
		var high := Vector2i((b*(1024./544.)+Vector2(512.,512.)).ceil())
		if high.x<=low.x or high.y<=low.y: continue
		boxes.append(Rect2i(low,high-low))
	for step in [5,3,2,1]:
		var ink := Color([.0,.96,.66,.38,.0,.17][step],0.,0.)
		for box in boxes:
			var paint := box.grow(step).intersection(page)
			if paint.has_area(): sheet.fill_rect(paint,ink)
	return ImageTexture.create_from_image(sheet)

func _bind_wind() -> void:
	if not is_inside_tree(): return
	for source in get_tree().get_nodes_in_group(&"v64_lift"):
		if source is Node3D and _stage.is_ancestor_of(source): _sources.append(source)
	if _sources.is_empty(): return
	var verts := PackedVector3Array()
	var first := PackedVector2Array()
	var second := PackedVector2Array()
	var indices := PackedInt32Array()
	# Eight rising leaves plus three open terminal arcs share one draw.
	# The upper lip is a height cue, never an arrow or a collision surface.
	for i in 11:
		for k in 13:
			var j := verts.size()
			var u := float(k)/12.
			for edge in [-1.,1.]:
				verts.append(Vector3(u,float(i)/8.,edge))
				first.append(Vector2(u,edge))
				second.append(Vector2((float(i)+.45)/8.,float(i)*2.399963))
			if k>0: indices.append_array(PackedInt32Array([j-2,j-1,j,j,j-1,j+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = first
	arrays[Mesh.ARRAY_TEX_UV2] = second
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(Vector3(-1.,-.1,-1.),Vector3(2.,1.2,2.))
	_curls = _instance("ThermalCurls",mesh,_wind,_sources.size())
	for i in _sources.size():
		var n := _sources[i]
		n.visibility_changed.connect(_refresh_column.bind(i))
		n.tree_exiting.connect(_vanish.bind(i))
		_refresh_column(i)

func _instance(label: String, mesh: Mesh, mat: Material, count: int) -> MultiMeshInstance3D:
	var group := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	group.name = label
	group.multimesh = mm
	group.material_override = mat
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)
	return group

func _vanish(i: int) -> void:
	if is_instance_valid(_curls):
		_curls.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),Vector3(0.,-250.,0.)))

func _refresh_column(i: int) -> void:
	if not is_instance_valid(_curls) or i>=_sources.size():return
	var n := _sources[i]
	if not is_instance_valid(n) or not n.is_visible_in_tree():
		_vanish(i)
		return
	var h := maxf(1.,float(n.get_meta("height",12.)))
	var radius := maxf(.4,float(n.get_meta("radius",5.)))
	var speed := clampf(float(n.get_meta("rise",5.5))/h*.64,.083,.42)
	var basis_column := Basis.IDENTITY.scaled(Vector3(radius,h,radius))
	_curls.multimesh.set_instance_transform(i,Transform3D(basis_column,to_local(n.global_position)))
	_curls.multimesh.set_instance_custom_data(i,Color(speed,fposmod(i*.618,1.),0.,1.))

static func _route(region: int) -> Curve3D:
	var course := Curve3D.new()
	course.bake_interval = .62
	var coords: Array = WAYPOINTS[region]
	for j in coords.size()+1:
		var after: Vector3 = coords[(j+1)%coords.size()]
		var before: Vector3 = coords[(j-1+coords.size())%coords.size()]
		var tangent := (after-before)/6.
		course.add_point(coords[j%coords.size()],-tangent,tangent)
	return course

func _bind_birds() -> void:
	if _region==2: return
	var gull := _region==1
	var model := "foam_gull" if gull else "needle_tail"
	var scene := load(ASSETS+model+".glb") as PackedScene
	if scene==null: return
	var tree := scene.instantiate()
	var wings := tree.find_child("Wings",true,false) as MeshInstance3D
	if tree is MeshInstance3D: wings=tree
	if wings==null:
		tree.free()
		return
	var mesh := wings.mesh
	tree.free()
	var route := _route(_region)
	var length := route.get_baked_length()
	var image := Image.create(512,2,false,Image.FORMAT_RGBAF)
	for j in 512:
		var s := length*(j+.5)/512.
		var p := route.sample_baked(s)
		var tangent := (route.sample_baked(fposmod(s+.77,length))-route.sample_baked(fposmod(s-.77,length))).normalized()
		image.set_pixel(j,0,Color(p.x,p.y,p.z,1.))
		image.set_pixel(j,1,Color(tangent.x,tangent.y,tangent.z,1.))
	var patina := ShaderMaterial.new()
	patina.shader = FLIGHT
	patina.set_shader_parameter("flight_curve",ImageTexture.create_from_image(image))
	patina.set_shader_parameter("silver",gull)
	patina.set_shader_parameter("period",length/(9.4 if gull else 13.2))
	var count := 10 if gull else 12
	_flight = _instance("FollowingWinds",mesh,patina,count)
	_flight.custom_aabb = AABB(Vector3(-35.,-5.,-210.),Vector3(230.,74.,340.))
	var rng := RandomNumberGenerator.new()
	rng.seed = 64+_region
	for i in count:
		var phase := (.20 if gull else .42)+float(i%3)*.007+floorf(float(i)/3.)*.277
		_flight.multimesh.set_instance_transform(i,Transform3D.IDENTITY)
		_flight.multimesh.set_instance_custom_data(i,Color(fposmod(phase,1.),rng.randf(),rng.randf(),rng.randf()))
