extends RefCounted
## Lighting lives independently of the route, player and game clock.
## The photographed sun, its specular reflection and the shadow caster share
## one azimuth/elevation. Bright HDR texels are rolled off before sky filtering.
const CHAPTER_GRADES = preload("res://game/campaign/grade.gd")
# Directional colours rather than panorama sampling, inverse trig, stars or
# noise. The sun stays aligned with the rooftop key when the camera turns.
const LIGHT_SKY := """
shader_type sky;
uniform vec3 zenith;
uniform vec3 horizon;
uniform vec3 disc;
uniform vec3 sun;
void sky() {
	float h = clamp(EYEDIR.y * 1.55, 0.0, 1.0);
	vec3 tint = mix(horizon, zenith, h * (2.0 - h));
	float d = max(dot(EYEDIR, sun), 0.0);
	float halo = d*d;
	halo *= halo;
	halo *= halo;
	float core = smoothstep(.99982, .99995, d);
	COLOR = tint + disc * (.25 * halo * halo + core);
}
"""
const CITY_TONES := [
	["385679", "eeb592", "ffb475"], ["437eac", "bdd5e4", "fff3cf"], ["243851", "658097", "000000"]
]
const CHAPTER_TONES := [
	["49749b", "e8bc9d", "ffc393"], ["5490b5", "cbe0d6", "fff3d4"], ["15242c", "15242c", "000000"],
	["4f7bac", "e4ae91", "ffc891"], ["4b84b4", "bed6ef", "fff0d1"], ["6288a9", "bed5e0", "ffebd2"],
	["192338", "974c35", "000000"], ["425a6b", "98afb7", "000000"], ["111c33", "407c83", "c3daff"],
	["3d6d95", "eec18e", "ffde9d"], ["263f55", "a37b63", "ffd0a0"], ["1b2d43", "8aa6c6", "cadbf4"]
]
# Additional diffuse return for the low-spec path with sky reflections
# disabled. The pump gallery has a solid background already; the enamel
# terminal, foundry and wet roofs lose more indirect light than dry brick.
const CITY_RETURN := [.075, .105, .125]
const CHAPTER_RETURN := [.065, .115, 0.0, .095, .11, .15, .14, .07, .075, .10, .14, .135]
const SKY_SHADER := """
shader_type sky;
uniform sampler2D panorama : filter_linear, repeat_enable;
uniform vec3 sun;
uniform vec3 camera_up;
uniform vec3 camera_right;
uniform vec3 camera_forward;
uniform float offset_u;
uniform float daylight;
uniform float shower;
uniform float gain;
uniform int chapter = -1;
// Direction-space, not screen-space: the ribbons stay fixed to the skyline as
// the runner looks around. No TIME uniform: the radiance map stays cached.
vec3 polar_sky(vec3 ray, vec3 clouds) {
	float y = max(0.,ray.y);
	vec2 around = normalize(ray.xz + vec2(.00001));
	float arc = around.x*4.0 + around.y*1.8;
	float edge = .235 + .095*sin(arc) + .052*sin(3.3*arc + around.y*7.);
	float peak = y - edge;
	float curtain = smoothstep(-.01,.035,peak) * exp(-max(peak,0.)*8.);
	float thread = .76 + .14*sin(arc*57. + sin(arc*24.)*5.) + .10*sin(arc*125.);
	float spread = .65 + .35*sin(arc*2.-1.);
	vec3 hue = mix(vec3(.018,.57,.35),vec3(.16,.065,.43),smoothstep(.03,.23,peak));
	vec3 band = hue * curtain * spread * thread;
	float second = y - (.46 + .14*sin(1.9*arc+around.x*8.));
	band += vec3(.035,.17,.24)*smoothstep(-.04,.025,second)*exp(-max(second,0.)*6.)*thread;
	vec3 night = mix(vec3(.047,.087,.16),vec3(.006,.010,.034),smoothstep(0.,.57,y));
	night += min(clouds, vec3(.19)) * vec3(.12,.21,.40);
	// Stereographic point field with jitter, continuous at the panorama seam.
	vec2 p = ray.xz / (1.+y) * 248.;
	vec3 serial = fract(floor(p).xyx * vec3(.1031,.1030,.0973));
	serial += dot(serial, serial.yzx+33.33);
	vec3 seed = fract((serial.xxy+serial.yzz)*serial.zyx);
	float pin = 1.-smoothstep(.005,.26,length(fract(p)-(.23+.54*seed.xy)));
	night += pin*smoothstep(.959,.998,seed.z)*.79*smoothstep(.05,.40,y);
	float disc = length(ray - sun);
	night += vec3(.70,.87,1.) * (1.8*(1.-smoothstep(.016,.019,disc)) + .39*exp(-disc*21.));
	return mix(vec3(.021,.037,.069),night+band,smoothstep(-.04,.09,ray.y));
}
// A pair of distant foothills joins the open stretches between blocks. These
// are angular silhouettes beneath the HDR plate, not unreachable collision
// meshes. The basis is continuous around the panorama seam.
vec3 headland(vec3 ray, vec3 backdrop, float wet, bool dock) {
	if (ray.y<-.075 || ray.y>.205) return backdrop;
	vec2 dir=normalize(ray.xz);
	float az=dir.x*4.63+dir.y*2.47;
	float broken=sin(az*6.4-dir.y)*.009+sin(dir.y*96.+dir.x*73.)*.004;
	broken+=sin(dir.x*247.+dir.y*142.)*.0017+sin(dir.x*831.-dir.y*936.)*.00052;
	float far=.099+.038*sin(az*1.73)+.018*sin(az*3.08)+broken;
	float mid=.057+.028*sin(az*1.39+1.)+broken*.62+.009*sin(dir.y*27.);
	if(dock){
		far*=.47;
		mid*=.32;
	}
	float band=.26+.11*sin(az*2.3);
	float shore=smoothstep(-.058,.016,ray.y);
	float glow=pow(max(0.,dot(sun,ray)),5.);
	vec3 low=mix(vec3(.145,.16,.235),vec3(.136,.218,.278),daylight);
	low=mix(low,vec3(.042,.087,.149),wet);
	low+=vec3(.35,.124,.036)*glow*(1.-wet);
	vec3 haze=mix(backdrop,low,.59);
	float behind=1.-smoothstep(far-.002,far+.002,ray.y);
	float near_hill=1.-smoothstep(mid-.0015,mid+.0015,ray.y);
	vec3 hill=mix(backdrop,haze,behind*shore*(.35+band));
	return mix(hill,low,near_hill*shore*.55);
}
void sky(){
	vec3 ray = normalize(EYEDIR);
	vec3 d = vec3(dot(ray, camera_right), dot(ray, camera_up), dot(ray, camera_forward));
	vec2 uv = vec2(atan(d.x, d.z) / 6.28318531 + offset_u, acos(clamp(d.y,-1.0,1.0)) / 3.14159265);
	// Pure-sky HDRs repeat the sun below the seam. Roll the last strip
	// into marine haze instead of reflecting a second sun over the horizon.
	uv.y = min(uv.y,.497);
	vec3 raw = max(texture(panorama, uv).rgb,vec3(0.0));
	// Isolate the night and storm paths: they do not need the daylight sun
	// lobe or disc. All branches use the same one filtered HDR panorama.
	float horizon = exp(-4.6*max(ray.y,0.0));
	vec3 col;
	if (chapter==8) {
		col = polar_sky(ray,raw*gain);
	} else if (chapter==6) {
		// The cloud plate breaks up the orange glow of the lower smoke bank.
		float density = min(dot(raw,vec3(.25,.65,.10))*gain,.48);
		col = mix(vec3(.012,.020,.043),vec3(.31,.065,.022),horizon*(.51+density));
		col += density*vec3(.36,.23,.24);
	} else if (shower > .5) {
		// A bright marine cloud shelf and a darker storm ceiling. Treat
		// cloud brightness separately from colour so no blue sun peeks out.
		float cloud = dot(raw,vec3(.23,.67,.10))*gain;
		cloud /= (1.0 + cloud);
		if (chapter==7) {
			col = mix(vec3(.038,.079,.120),vec3(.29,.42,.48),horizon);
			col += cloud*vec3(.38,.44,.45);
		} else {
			// Sodium light from the western district, blue steel under the
			// cloud shelf. A squall stays readable without any flash effects.
			float sector=.5+.5*dot(ray.xz,vec2(-.87,-.49));
			float shelf=exp(-abs(ray.y-.058)*13.);
			col = mix(vec3(.007,.011,.033),vec3(.044,.091,.148),horizon);
			col += cloud*vec3(.15,.23,.37);
			col += vec3(.17,.059,.038)*sector*sector*shelf;
			col += vec3(.018,.019,.057)*exp(-abs(ray.y-.23)*6.);
		}
	} else {
		float mu = clamp(dot(ray, sun),0.,1.);
		float near_sun = pow(mu,6.0);
		vec3 upper = mix(vec3(.29,.53,.85),vec3(.48,.74,1.01),daylight);
		vec3 lower = mix(vec3(1.36,.76,.50),vec3(.91,.99,1.02),daylight);
		vec3 exposed = raw * mix(upper,lower,min(1.,horizon*.64+near_sun*.50)) * gain;
		// Preserve the hue of copper cloud edges while easing into white.
		float peak = max(exposed.r,max(exposed.g,exposed.b));
		col = exposed / (1.0 + .56*mix(exposed,vec3(peak),.36));
		vec3 tint = mix(vec3(1.,.43,.14),vec3(1.,.91,.79),daylight);
		float core = 1.0-smoothstep(.006,.010,length(ray-sun));
		if (chapter<0 && daylight<.5) {
			// Late sun above an apricot inversion, slate blue above it.
			float band=exp(-abs(ray.y-.152)*6.2);
			vec3 dusk=mix(vec3(.49,.68,.98),vec3(1.42,.82,.65),band);
			col*=dusk;
			col+=vec3(.145,.031,.014)*band*(.27+.73*mu);
			core=1.-smoothstep(.011,.015,length(ray-sun));
		} else if(chapter<0) {
			float high=smoothstep(.06,.67,ray.y);
			col*=mix(vec3(.97,1.,1.01),vec3(.63,.89,1.05),high);
		}
		if (chapter==9) {
			// The solar district catches a warm inversion below its dry, blue sky.
			float shelf=exp(-abs(ray.y-.078)*7.6);
			col*=mix(vec3(.63,.67,1.035),vec3(1.32,.82,.79),shelf);
			col+=vec3(.39,.087,.025)*shelf*(.32+.68*mu);
			tint=vec3(1.,.39,.11);
			core=1.-smoothstep(.018,.021,length(ray-sun));
		}
		col += tint * (.19*near_sun*near_sun*near_sun + .34*pow(mu,210.0) + 3.0*core);
		vec3 mist = mix(vec3(.61,.39,.32),vec3(.47,.61,.73),daylight);
		col = mix(mist,col,smoothstep(-.045,.045,ray.y));
	}
	if(chapter<0 || chapter==9 || chapter==0) col=headland(ray,col,shower,chapter>=0);
	// Shared lower hemisphere means a smooth transition in wet reflections.
	col = mix(vec3(.057,.078,.102),col,smoothstep(-.38,-.015,ray.y));
	if (AT_CUBEMAP_PASS) {
		col = min(col,vec3(1.10));
	}
	COLOR = sqrt(max(col,vec3(0.0)));
}
"""
static func install(host: Node3D) -> WorldEnvironment:
	var world := Lighting.new()
	world.name = "Atmosphere"
	world.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(world)
	world.prepare()
	return world

class Lighting extends WorldEnvironment:
	signal preset_changed(index: int)
	# A mounted story owns the district view, even while F4 pauses play.
	signal visual_budget_changed

	# Graphics quality only changes rendering costs. It must not change
	# the route, weather selection, sound level or any accessibility toggle.
	const COUNT_RAIN := [640, 1480, 2700]
	const COUNT_BIRDS := [3, 6, 9]
	var _quality: int = 2
	var _shadow_atlas_size := 0
	var _rain_particles: bool = true
	var _birds_enabled: bool = true
	var _shadows_enabled: bool = true
	var sun := DirectionalLight3D.new()
	var bounce := DirectionalLight3D.new()
	var film := ShaderMaterial.new()
	var _lean := ShaderMaterial.new()
	var _forced_low := false
	var _profile_low := false
	var _low_spec := false
	var preset: int = 0
	var chapter_profile: int = -1
	const PLATES := [
		preload("res://assets/sky/industrial-sunset.hdr"),
		preload("res://assets/sky/wasteland-clouds.hdr"),
		preload("res://assets/sky/qwantani-dusk.hdr"),
	]
	const NAMES := ["暮金", "晴空", "夜雨"]
	var cinema := preload("res://game/cinema/cinema.gd").new()
	var _quiet := false
	var birds := Node3D.new()
	var shower := MultiMeshInstance3D.new()
	var clock := 0.0

	func prepare() -> void:
		var env := Environment.new()
		environment = env
		env.background_mode = Environment.BG_SKY
		var dome := Sky.new()
		film.shader = Shader.new()
		film.shader.code = SKY_SHADER
		_lean.shader = Shader.new()
		_lean.shader.code = LIGHT_SKY
		dome.sky_material = film
		dome.radiance_size = Sky.RADIANCE_SIZE_128
		env.sky = dome
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_sky_contribution = 0.0
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.fog_enabled = true
		env.fog_sky_affect = 0.0
		env.adjustment_enabled = true
		env.glow_hdr_threshold = .94
		env.glow_hdr_scale = 1.2
		env.glow_intensity = .24
		sun.name = "GrazingSun"
		sun.directional_shadow_split_2 = .25
		sun.directional_shadow_split_3 = .53
		sun.directional_shadow_fade_start = .72
		add_child(sun)
		bounce.name = "Skylight"
		bounce.light_specular = .2
		add_child(bounce)
		add_child(cinema)
		_build_flocks()
		_build_drizzle()
		set_effects(2, true, true, true)
		apply_preset(0)

	func get_effects() -> Dictionary:
		if _low_spec:
			return {"quality": 3, "rain_particles": false, "birds": false, "shadows": false}
		return {"quality": _quality, "rain_particles": _rain_particles,
			"birds": _birds_enabled, "shadows": _shadows_enabled}

	func set_low_spec(enabled: bool) -> void:
		_forced_low = enabled
		_sync_budget()

	func set_effects(quality: int, rain_particles: bool, show_birds: bool, shadows: bool) -> void:
		_profile_low = quality == 3
		_quality = 0 if _profile_low else clampi(quality, 0, 2)
		_rain_particles = rain_particles
		_birds_enabled = show_birds
		_shadows_enabled = shadows
		_sync_budget()

	func _sync_budget() -> void:
		var changed := _low_spec != (_forced_low or _profile_low)
		_low_spec = _forced_low or _profile_low
		if changed:
			environment.sky.sky_material = _lean if _low_spec else film
			environment.sky.radiance_size = Sky.RADIANCE_SIZE_32 if _low_spec else Sky.RADIANCE_SIZE_128
			environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if _low_spec else Environment.REFLECTION_SOURCE_BG
			bounce.visible = not _low_spec
			apply_preset(preset)
		environment.glow_enabled = not _low_spec and _quality != 0
		sun.shadow_enabled = not _low_spec and _shadows_enabled
		# Keep the fine atlas opt-in to the fine preset. The sharper near
		# cascades make the runner and rooftop railings read in third person.
		var atlas := 4096 if sun.shadow_enabled and _quality == 2 else 2048
		if atlas != _shadow_atlas_size and DisplayServer.get_name() != "headless":
			_shadow_atlas_size = atlas
			RenderingServer.directional_shadow_atlas_set_size(atlas, false)
		# Sunlight grazes the roof; the wider texel footprint of a two-split
		# atlas needs a different bias to avoid striping the run-up lanes.
		sun.shadow_bias = [.047, .103, .035][_quality]
		sun.shadow_normal_bias = [1.21, 1.69, 1.15][_quality]
		match _quality:
			0:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				sun.directional_shadow_max_distance = 31.0
			1:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				sun.directional_shadow_split_1 = .17
				sun.directional_shadow_max_distance = 52.0
			_:
				sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
				sun.directional_shadow_split_1 = .103
				sun.directional_shadow_max_distance = 77.0
		# Keep the seed and full buffer intact, even when settings change mid-run.
		shower.multimesh.visible_instance_count = COUNT_RAIN[_quality]
		for group in birds.get_children():
			var flight: MultiMeshInstance3D = group.get_child(0)
			flight.multimesh.visible_instance_count = mini(COUNT_BIRDS[_quality], flight.multimesh.instance_count)
			flight.visibility_range_end = [100.0, 160.0, 230.0][_quality]
		_refresh_weather()
		visual_budget_changed.emit()

	func set_reduced_motion(value: bool) -> void:
		if _quiet == value: return
		_quiet = value
		_refresh_weather()
		visual_budget_changed.emit()

	func _refresh_weather() -> void:
		cinema.configure(3 if _low_spec else _quality, chapter_profile, preset, sun.basis.z, _rain_particles, _quiet)
		birds.visible = not _low_spec and _birds_enabled and ((chapter_profile < 0 and preset != 2) or chapter_profile in [0, 3, 9])
		shower.visible = not _low_spec and _rain_particles and ((preset == 2 and chapter_profile < 0) or chapter_profile in [7, 11])
		set_process(birds.visible)

	func apply_preset(index: int) -> void:
		var previous := preset
		preset = wrapi(index,0,PLATES.size())
		var env := environment
		film.set_shader_parameter("chapter", chapter_profile)
		env.background_mode = Environment.BG_SKY
		var rain := preset == 2
		var daytime := preset == 1
		var lat := deg_to_rad([12.0, 25.0, 38.0][preset])
		var az := deg_to_rad([26.5, -115.0, 69.0][preset])
		var photo_lat := deg_to_rad([4.22, 7.73, 18.0][preset])
		var tilt := 0.0 if rain else lat - photo_lat
		var right := Vector3(cos(az),0.0,sin(az))
		var base := Vector3(sin(az),0.0,-cos(az))
		var dir := base.rotated(right,lat)
		sun.basis = Basis.looking_at(-dir,Vector3.UP)
		film.set_shader_parameter("panorama",PLATES[preset])
		film.set_shader_parameter("sun",dir)
		film.set_shader_parameter("camera_up",Vector3.UP.rotated(right,tilt))
		film.set_shader_parameter("camera_right",right)
		film.set_shader_parameter("camera_forward",base.rotated(right,tilt))
		film.set_shader_parameter("offset_u",[.6012,.6000,.592][preset])
		film.set_shader_parameter("gain",[.39,.36,.18][preset])
		film.set_shader_parameter("daylight",1.0 if daytime else 0.0)
		film.set_shader_parameter("shower",1.0 if rain else 0.0)
		sun.light_color = Color(["ffd0a2","fff1de","c6d9f1"][preset])
		sun.light_energy = [1.27,1.12,.24][preset]
		# Low sun otherwise blows out wet roof markings at first-person height.
		sun.light_specular = [.11,.23,.25][preset]
		sun.shadow_opacity = 0.35 if rain else 1.0
		bounce.light_color = Color(["a4c9e6","b9d1ed","a2c9e1"][preset])
		bounce.light_energy = [.35,.255,.245][preset]
		# A broad sky return opposite the key, not a second hard sun.
		# Its direction follows the key rather than facing the same way
		# on every map. This also resets it after a chapter ends.
		bounce.rotation_degrees = Vector3(-[25.0,32.0,36.0][preset], -rad_to_deg(az), 0.0)
		env.ambient_light_color = Color(["90afce","9cbbd2","83a5cb"][preset])
		env.ambient_light_energy = [.375,.37,.32][preset]
		env.tonemap_exposure = [.86,.82,.81][preset]
		env.tonemap_white = [1.17,1.18,1.09][preset]
		env.fog_light_color = Color(["bb968c","9dbbd1","536788"][preset])
		env.fog_light_energy = [.69,.77,.59][preset]
		env.fog_density = [.00265,.00175,.00332][preset]
		env.fog_sun_scatter = [.048,.036,.0][preset]
		env.fog_aerial_perspective = [.14,.16,.11][preset]
		env.adjustment_saturation = [1.015,.97,.975][preset]
		env.adjustment_contrast = [1.095,1.075,1.085][preset]
		if chapter_profile >= 0:
			_apply_chapter_grade()
		if _low_spec:
			var tones: Array = CITY_TONES[preset] if chapter_profile < 0 else CHAPTER_TONES[chapter_profile]
			for i in 3:
				var tone := Color(tones[i])
				_lean.set_shader_parameter(["zenith","horizon","disc"][i], Vector3(tone.r,tone.g,tone.b))
			_lean.set_shader_parameter("sun", sun.basis.z)
			# The base grade above is reapplied before this compensation;
			# repeated preset switches cannot ratchet up the brightness.
			var reflected: float = CITY_RETURN[preset] if chapter_profile < 0 else CHAPTER_RETURN[chapter_profile]
			env.ambient_light_energy += .55 * bounce.light_energy + reflected
			env.adjustment_contrast -= reflected * .10
			env.fog_aerial_perspective = 0.0
			env.fog_sun_scatter = 0.0
		_refresh_weather()
		if previous != preset:
			preset_changed.emit(preset)


	func set_chapter_profile(index: int) -> void:
		chapter_profile = clampi(index, -1, CHAPTER_GRADES.GRADES.size() - 1)
		apply_preset(preset)

	func _apply_chapter_grade() -> void:
		var g: Dictionary = CHAPTER_GRADES.GRADES[chapter_profile]
		var p: int = g.plate
		var alt := deg_to_rad(float(g.alt))
		var az := deg_to_rad(float(g.az))
		var right := Vector3(cos(az), 0.0, sin(az))
		var base := Vector3(sin(az), 0.0, -cos(az))
		var dir := base.rotated(right, alt)
		var tilt := alt - deg_to_rad([4.22, 7.73, 18.0][p])
		sun.basis = Basis.looking_at(-dir, Vector3.UP)
		film.set_shader_parameter("panorama", PLATES[p])
		film.set_shader_parameter("sun", dir)
		film.set_shader_parameter("camera_up", Vector3.UP.rotated(right, tilt))
		film.set_shader_parameter("camera_right", right)
		film.set_shader_parameter("camera_forward", base.rotated(right, tilt))
		film.set_shader_parameter("offset_u", [.6012, .6000, .592][p])
		film.set_shader_parameter("gain", g.gain)
		film.set_shader_parameter("daylight", g.day)
		film.set_shader_parameter("shower", 1.0 if chapter_profile in [7, 11] else 0.0)
		sun.light_color = Color(g.key)
		sun.light_energy = g.key_e
		sun.light_specular = g.spec
		sun.shadow_opacity = .48 if chapter_profile in [7, 11] else .92
		bounce.light_color = Color(g.fill)
		bounce.light_energy = g.fill_e
		bounce.rotation_degrees = Vector3(-float(g.fill_alt), -float(g.az), 0.0)
		environment.ambient_light_color = Color(g.ambient)
		environment.ambient_light_energy = g.amb_e
		environment.fog_light_color = Color(g.fog)
		environment.fog_light_energy = g.fog_e
		environment.fog_density = g.density
		environment.fog_sun_scatter = g.scatter
		environment.fog_aerial_perspective = g.aerial
		environment.tonemap_exposure = g.exposure
		environment.tonemap_white = g.white
		environment.adjustment_saturation = g.sat
		environment.adjustment_contrast = g.contrast
		if chapter_profile == 2:
			environment.background_mode = Environment.BG_COLOR
			environment.background_color = Color("#15242c")

	func _unhandled_input(event: InputEvent) -> void:
		if not event is InputEventKey or not event.pressed or event.echo:
			return
		if event.physical_keycode != KEY_F6 and event.keycode != KEY_F6:
			return
		if chapter_profile >= 0:
			get_viewport().set_input_as_handled()
			return
		apply_preset(preset+1)
		get_viewport().set_input_as_handled()
		var hud := get_parent().get_node_or_null("Interface")
		if hud != null and hud.has_method("notify"):
			hud.call("notify","天色 · " + NAMES[preset])

	# Seabirds coast in staggered arcs. One instanced draw per flock; the
	# shader handles asymmetrical wingbeats, rest periods and vertical drift.
	func _build_flocks() -> void:
		birds.name = "Terns"
		add_child(birds)
		var model := ArrayMesh.new()
		var arrays := []
		var verts := PackedVector3Array()
		for direction in [-1.0,1.0]:
			var a := Vector3(0,0,-.29)
			var b := Vector3(.09*direction,.05,-.05)
			var c := Vector3(.065*direction,0,.28)
			var d := Vector3(.40*direction,.10,-.075)
			var e := Vector3(.45*direction,.11,.070)
			var f := Vector3(.84*direction,.01,.25)
			verts.append_array(PackedVector3Array([a,b,c,b,d,e,e,c,b,d,e,f,a,Vector3(0,-.075,.12),c]))
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var feather := ShaderMaterial.new()
		feather.shader = Shader.new()
		feather.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex(){
	float phase = INSTANCE_CUSTOM.r * 6.283;
	float time = TIME * (.87 + INSTANCE_CUSTOM.g*.28);
	float span = abs(VERTEX.x);
	float beat = sin(time*13. + phase - span*.65) * smoothstep(-.1,.78,sin(time*1.98+phase));
	VERTEX.y += span*(beat*.50+.09) + sin(time+phase)*.45 + VERTEX.x*sin(time*.87+phase)*.14;
	VERTEX.x *= 1.0-.12*beat*beat;
}
void fragment(){
	ALBEDO = vec3(.115,.142,.174);
}
"""
		model.surface_set_material(0,feather)
		var seed_gen := RandomNumberGenerator.new()
		seed_gen.seed = 1978
		for i in range(9):
			var group := Node3D.new()
			group.position = Vector3((i%3 - 1)*135, 18.0+float(i%4)*3.7, (floori(i/3.0) - 1)*131)
			birds.add_child(group)
			var mesh := MultiMesh.new()
			mesh.transform_format = MultiMesh.TRANSFORM_3D
			mesh.use_custom_data = true
			mesh.mesh = model
			mesh.instance_count = seed_gen.randi_range(5,9)
			for j in range(mesh.instance_count):
				var skew := (1.0 if j%2 == 0 else -1.0) * float(j+1)
				var origin := Vector3(skew*1.95,seed_gen.randf_range(-2.,2.),float(j)*1.73)
				mesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,seed_gen.randf_range(-.14,.14)),origin))
				mesh.set_instance_custom_data(j,Color(seed_gen.randf(),seed_gen.randf(),.0))
			var flight := MultiMeshInstance3D.new()
			flight.multimesh = mesh
			flight.position = Vector3(63.0+float(i%3)*8.,0,0)
			flight.extra_cull_margin = 2.0
			flight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(flight)

	func _process(dt:float) -> void:
		if not birds.visible: return
		clock += dt
		for i in range(birds.get_child_count()):
			var group: Node3D = birds.get_child(i)
			group.rotation.y = (1.67 if i==4 else 2.81*i) + clock*(.095+.007*(i%5))

	# Camera-centered wrapping volume. Drops are advected in world space,
	# not painted on the display, so they parallax and disappear behind walls.
	func _build_drizzle() -> void:
		var drops := MultiMesh.new()
		drops.transform_format = MultiMesh.TRANSFORM_3D
		drops.use_custom_data = true
		drops.mesh = QuadMesh.new()
		drops.instance_count = COUNT_RAIN[2]
		var seed_gen := RandomNumberGenerator.new()
		seed_gen.seed = 7901
		for i in range(drops.instance_count):
			drops.set_instance_transform(i, Transform3D.IDENTITY)
			drops.set_instance_custom_data(i,Color(seed_gen.randf(),seed_gen.randf(),seed_gen.randf(),seed_gen.randf()))
		var mist := ShaderMaterial.new()
		mist.shader = Shader.new()
		mist.shader.code = """
shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, depth_draw_never, fog_disabled;
varying float coverage;
void vertex() {
	vec3 span = vec3(17.,14.,17.);
	float t = TIME * (.86 + INSTANCE_CUSTOM.w*.24);
	vec3 wind = vec3(2.2,-13.,.87);
	vec3 rel = mod(INSTANCE_CUSTOM.xyz*span + t*wind - CAMERA_POSITION_WORLD + .5*span,span) - .5*span;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	VERTEX = CAMERA_POSITION_WORLD + rel + side*(UV.x-.5)*.014 + wind*(UV.y-.5)*.018;
	float dist = length(rel);
	coverage = smoothstep(.80,2.5,dist)*(1.-smoothstep(5.,7.,dist))*(.13+.14*INSTANCE_CUSTOM.w);
}
void fragment() {
	ALBEDO = vec3(.74,.86,.98);
	ALPHA = coverage * (1.-abs(UV.y-.5)*2.);
}
"""
		shower.name = "FineRain"
		shower.multimesh = drops
		shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shower.material_override = mist
		# The shader moves a single drop volume with the camera; a city-sized
		# AABB would otherwise cull the whole storm on the long sea crossing.
		shower.custom_aabb = AABB(Vector3(-1250,-250,-1250),Vector3(2500,500,2500))
		add_child(shower)
